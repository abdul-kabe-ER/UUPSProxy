// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title UUPSUpgradeable
/// @notice UUPS (Universal Upgradeable Proxy Standard, ERC1822) ka base.
///         Transparent proxy ke bar-aks, UUPS mein upgrade ka function
///         proxy mein nahi balkay implementation ke andar hota hai.
///         Is se proxy chhota/sasta rehta hai, lekin khayal rakhna parta
///         hai ke har nayi implementation mein bhi upgrade function ho,
///         warna contract hamesha ke liye upgrade honay se reh jayega.
/// @dev OpenZeppelin use nahi kiya — ye usi pattern ki minimal apni
///      implementation hai, seekhne ke liye.
abstract contract UUPSUpgradeable {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error UUPSUpgradeable__ZeroAddress();
    error UUPSUpgradeable__NotAContract();

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event Upgraded(address indexed implementation);

    /*//////////////////////////////////////////////////////////////
                               CONSTANTS
    //////////////////////////////////////////////////////////////*/
    /// @dev Wahi ERC1967 slot jo proxy parhta hai:
    ///      bytes32(uint256(keccak256("eip1967.proxy.implementation")) - 1)
    ///      Assembly mein sirf literal constants chalte hain, is liye
    ///      hisaab ki hui value seedhi likhi hai.
    bytes32 internal constant IMPLEMENTATION_SLOT =
        0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Implementation ko nayi implementation se badalta hai, aur
    ///         chaaho to saath mein ek call bhi chala deta hai (misal
    ///         nayi implementation ka initialize/migration function).
    /// @dev Ye function proxy ke through delegatecall se chalta hai, is
    ///      liye `sstore` proxy ke ERC1967 slot par likhta hai.
    ///      Authorization `_authorizeUpgrade` mein hoti hai jo har
    ///      implementation khud define karti hai (yahan: sirf owner).
    /// @param newImplementation Nayi implementation ka address.
    /// @param data Upgrade ke baad delegatecall se chalane wala data
    ///        (khali ho to koi call nahi hoti).
    function upgradeToAndCall(address newImplementation, bytes calldata data) external payable virtual {
        _authorizeUpgrade(newImplementation);

        if (newImplementation == address(0)) revert UUPSUpgradeable__ZeroAddress();
        if (newImplementation.code.length == 0) revert UUPSUpgradeable__NotAContract();

        assembly {
            sstore(IMPLEMENTATION_SLOT, newImplementation)
        }
        emit Upgraded(newImplementation);

        if (data.length > 0) {
            (bool success, bytes memory returnData) = newImplementation.delegatecall(data);
            if (!success) {
                assembly {
                    revert(add(returnData, 0x20), mload(returnData))
                }
            }
        }
    }

    /// @notice Maujooda implementation ka address.
    /// @dev Proxy ke through call ho to ERC1967 slot ki value milegi;
    ///      implementation ko seedha call karo to 0 milega, kyunki us ki
    ///      apni storage mein wo slot khaali hai.
    function getImplementation() public view returns (address impl) {
        assembly {
            impl := sload(IMPLEMENTATION_SLOT)
        }
    }

    /// @notice Upgrade ki ijazat check karna implementation ki zimmedari hai.
    /// @dev ImplementationV1 mein ye sirf owner ko ijazat deta hai.
    function _authorizeUpgrade(address newImplementation) internal virtual;
}
