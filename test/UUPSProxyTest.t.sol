// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ERC1967Proxy} from "../src/ERC1967Proxy.sol";
import {ImplementationV1} from "../src/ImplementationV1.sol";
import {ImplementationV2} from "../src/ImplementationV2.sol";
import {UUPSUpgradeable} from "../src/UUPSUpgradeable.sol";

/// @notice Minimal cheatcode interface — forge-std use nahi kiya.
interface Vm {
    function prank(address) external;
    function startPrank(address) external;
    function stopPrank() external;
    function deal(address, uint256) external;
    function expectRevert(bytes4) external;
    function expectRevert(bytes calldata) external;
    function warp(uint256) external;
    function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32);
    function addr(uint256) external returns (address);
}

/// @title UUPSProxyTest
/// @notice Initialize, upgrade authorization aur state preservation ke tests.
contract UUPSProxyTest {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    ImplementationV1 internal v1;
    ERC1967Proxy internal proxy;
    ImplementationV1 internal proxiedV1;

    address internal owner = address(0xA11CE);
    address internal alice = address(0xB0B);

    function setUp() public {
        v1 = new ImplementationV1();
        bytes memory data = abi.encodeCall(ImplementationV1.initialize, (owner, 42));
        proxy = new ERC1967Proxy(address(v1), data);
        proxiedV1 = ImplementationV1(address(proxy));
    }

    /*//////////////////////////////////////////////////////////////
                              ASSERTIONS
    //////////////////////////////////////////////////////////////*/
    function assertEq(uint256 a, uint256 b) internal pure {
        require(a == b, "assertEq uint failed");
    }

    function assertEq(address a, address b) internal pure {
        require(a == b, "assertEq address failed");
    }

    /*//////////////////////////////////////////////////////////////
                                 TESTS
    //////////////////////////////////////////////////////////////*/

    /// Proxy ban-te hi initialize chala: owner, value, version set hain.
    function testInitializeSetsState() public view {
        assertEq(proxiedV1.owner(), owner);
        assertEq(proxiedV1.value(), 42);
        assertEq(proxiedV1.version(), 1);
        assertEq(proxy.implementation(), address(v1));
        assertEq(proxiedV1.getImplementation(), address(v1));
    }

    /// Initialize doosri dafa nahi chal sakta.
    function testCannotInitializeTwice() public {
        vm.expectRevert(ImplementationV1.Implementation__AlreadyInitialized.selector);
        proxiedV1.initialize(alice, 1);
        assertEq(proxiedV1.owner(), owner);
    }

    /// Implementation ko seedha initialize karna band hai (constructor ne lock kiya).
    function testDirectImplementationCannotInitialize() public {
        ImplementationV1 fresh = new ImplementationV1();
        vm.expectRevert(ImplementationV1.Implementation__AlreadyInitialized.selector);
        fresh.initialize(alice, 1);
    }

    /// setValue proxy ki storage badalta hai, implementation ki nahi.
    function testSetValueWritesToProxyStorage() public {
        proxiedV1.setValue(100);
        assertEq(proxiedV1.value(), 100);
        assertEq(v1.value(), 0);
        assertEq(v1.owner(), address(0));
    }

    /// Ghair-owner upgrade nahi kar sakta.
    function testNonOwnerCannotUpgrade() public {
        ImplementationV2 v2 = new ImplementationV2();
        vm.prank(alice);
        vm.expectRevert(ImplementationV1.Implementation__NotOwner.selector);
        proxiedV1.upgradeToAndCall(address(v2), "");
        assertEq(proxy.implementation(), address(v1));
        assertEq(proxiedV1.version(), 1);
    }

    /// Owner upgrade kare to state (owner, value) mehfooz, V2 ke naye
    /// functions chalte hain aur version 2 ho jata hai.
    function testUpgradePreservesStateAndAddsV2Functions() public {
        proxiedV1.setValue(7);

        ImplementationV2 v2 = new ImplementationV2();
        vm.prank(owner);
        proxiedV1.upgradeToAndCall(address(v2), "");

        ImplementationV2 proxiedV2 = ImplementationV2(address(proxy));
        assertEq(proxy.implementation(), address(v2));
        assertEq(proxiedV2.owner(), owner); // state mehfooz
        assertEq(proxiedV2.value(), 7); // state mehfooz
        assertEq(proxiedV2.version(), 2);

        proxiedV2.increment(); // V2 ka naya function
        assertEq(proxiedV2.value(), 8);
        assertEq(proxiedV2.incrementCount(), 1);

        proxiedV2.doubleValue();
        assertEq(proxiedV2.value(), 16);
    }

    /// upgradeToAndCall data ke saath: upgrade ke foran baad increment bhi chala.
    function testUpgradeToAndCallExecutesData() public {
        ImplementationV2 v2 = new ImplementationV2();
        bytes memory data = abi.encodeCall(ImplementationV2.increment, ());

        vm.prank(owner);
        proxiedV1.upgradeToAndCall(address(v2), data);

        ImplementationV2 proxiedV2 = ImplementationV2(address(proxy));
        assertEq(proxiedV2.value(), 43); // 42 + increment
        assertEq(proxiedV2.incrementCount(), 1);
        assertEq(proxiedV2.version(), 2);
    }

    /// Zero address ya EOA (bina code wala address) par upgrade revert hota hai.
    function testUpgradeToInvalidImplementationReverts() public {
        vm.startPrank(owner);

        vm.expectRevert(UUPSUpgradeable.UUPSUpgradeable__ZeroAddress.selector);
        proxiedV1.upgradeToAndCall(address(0), "");

        vm.expectRevert(UUPSUpgradeable.UUPSUpgradeable__NotAContract.selector);
        proxiedV1.upgradeToAndCall(alice, ""); // alice EOA hai, code nahi

        vm.stopPrank();
        assertEq(proxy.implementation(), address(v1));
    }
}
