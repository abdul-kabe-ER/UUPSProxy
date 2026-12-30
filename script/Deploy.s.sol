// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ERC1967Proxy} from "../src/ERC1967Proxy.sol";
import {ImplementationV1} from "../src/ImplementationV1.sol";

/// @notice Minimal broadcast cheatcodes — forge-std use nahi kiya.
interface Vm {
    function startBroadcast() external;
    function stopBroadcast() external;
}

/// @title Deploy
/// @notice ImplementationV1 deploy karke ERC1967 proxy lagata hai aur
///         initialize ko proxy ban-te hi chala deta hai.
/// @dev Chalana: forge script script/Deploy.s.sol:Deploy --broadcast --rpc-url <RPC>
///      Owner script chalane wala (msg.sender) banta hai, initial value 42.
contract Deploy {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    function run() external returns (ImplementationV1 implementation, ERC1967Proxy proxy) {
        vm.startBroadcast();
        implementation = new ImplementationV1();
        bytes memory data = abi.encodeCall(ImplementationV1.initialize, (msg.sender, 42));
        proxy = new ERC1967Proxy(address(implementation), data);
        vm.stopBroadcast();
    }
}
