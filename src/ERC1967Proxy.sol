// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title ERC1967Proxy
/// @notice ERC1967 standard wala proxy. Implementation ka address aam
///         storage slot (0, 1, 2...) mein nahi, balkay ek khaas
///         pseudo-random slot mein rakha jata hai:
///           bytes32(uint256(keccak256("eip1967.proxy.implementation")) - 1)
///           = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc
/// @dev Is slot ki wajah se implementation address kabhi implementation
///      ke state variables se takrata (collide) nahi — pichle assignment
///      (15-delegatecall) wali storage layout pareshani yahan khatam ho
///      jati hai. Proxy ke paas apna koi state variable nahi hai; saari
///      calls fallback se implementation ko delegatecall hoti hain.
///      Upgrade ka function proxy mein nahi, implementation mein hai
///      (UUPS pattern) — dekho UUPSUpgradeable.sol.
contract ERC1967Proxy {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error ERC1967Proxy__ZeroAddress();
    error ERC1967Proxy__NotAContract();

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event Upgraded(address indexed implementation);

    /*//////////////////////////////////////////////////////////////
                               CONSTANTS
    //////////////////////////////////////////////////////////////*/
    /// @dev ERC1967 implementation slot:
    ///      bytes32(uint256(keccak256("eip1967.proxy.implementation")) - 1)
    ///      Assembly mein sirf literal constants chalte hain, is liye
    ///      hisaab ki hui value seedhi likhi hai.
    bytes32 private constant IMPLEMENTATION_SLOT =
        0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/
    /// @param implementation_ Pehli implementation (V1) ka address.
    /// @param data Initialize call ka encoded data (khali bhi ho sakta hai).
    /// @dev Constructor ki jagah initialize is liye, kyunki implementation
    ///      ka constructor us ki apni storage par chalta hai, proxy ki par
    ///      nahi. Is liye proxy ban-te hi delegatecall se initialize chalaya
    ///      jata hai taake state proxy ki storage mein set ho.
    constructor(address implementation_, bytes memory data) {
        if (implementation_ == address(0)) revert ERC1967Proxy__ZeroAddress();
        if (implementation_.code.length == 0) revert ERC1967Proxy__NotAContract();

        assembly {
            sstore(IMPLEMENTATION_SLOT, implementation_)
        }
        emit Upgraded(implementation_);

        if (data.length > 0) {
            (bool success, bytes memory returnData) = implementation_.delegatecall(data);
            if (!success) {
                assembly {
                    revert(add(returnData, 0x20), mload(returnData))
                }
            }
        }
    }

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Maujooda implementation ka address (ERC1967 slot se parha jata hai).
    function implementation() external view returns (address impl) {
        assembly {
            impl := sload(IMPLEMENTATION_SLOT)
        }
    }

    /// @notice Har call implementation ko delegatecall ho jati hai.
    fallback() external payable {
        assembly {
            let impl := sload(IMPLEMENTATION_SLOT)
            calldatacopy(0, 0, calldatasize())
            let result := delegatecall(gas(), impl, 0, calldatasize(), 0, 0)
            returndatacopy(0, 0, returndatasize())
            switch result
            case 0 {
                revert(0, returndatasize())
            }
            default {
                return(0, returndatasize())
            }
        }
    }

    /// @notice Plain ETH transfer qabool karne ke liye.
    receive() external payable {}
}
