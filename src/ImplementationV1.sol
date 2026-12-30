// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {UUPSUpgradeable} from "./UUPSUpgradeable.sol";

/// @title ImplementationV1
/// @notice UUPS upgradeable contract ka pehla version.
/// @dev Constructor ki jagah `initialize` use hota hai, kyunki proxy
///      pattern mein implementation ka constructor proxy ki storage ko
///      nahi chhoota. Constructor yahan sirf is liye hai ke seedhi
///      implementation par initialize band kar diya jaye (warna koi bhi
///      implementation ko apna bana kar nuqsan pohncha sakta hai).
///      Storage layout (proxy ki storage mein):
///        slot 0: owner
///        slot 1: value
///        slot 2: s_initialized
///      V2 ko yehi layout barqarar rakhna hoga, naye variables sirf
///      aakhir mein add ho sakte hain.
contract ImplementationV1 is UUPSUpgradeable {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error Implementation__AlreadyInitialized();
    error Implementation__NotOwner();
    error Implementation__ZeroAddress();

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event Initialized(address indexed owner, uint256 initialValue);
    event ValueSet(uint256 indexed newValue, address indexed caller);

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    address public owner; // slot 0
    uint256 public value; // slot 1
    bool private s_initialized; // slot 2

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/
    /// @dev Implementation ko seedha initialize honay se rokta hai.
    ///      Proxy ki storage mein s_initialized phir bhi false rehta hai,
    ///      is liye proxy ke through initialize ek dafa chal sakta hai.
    constructor() {
        s_initialized = true;
    }

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Constructor ka badal — proxy ban-te waqt ek hi dafa chalta hai.
    function initialize(address owner_, uint256 initialValue) external {
        if (s_initialized) revert Implementation__AlreadyInitialized();
        if (owner_ == address(0)) revert Implementation__ZeroAddress();
        s_initialized = true;
        owner = owner_;
        value = initialValue;
        emit Initialized(owner_, initialValue);
    }

    /// @notice Value set karta hai.
    function setValue(uint256 newValue) external {
        value = newValue;
        emit ValueSet(newValue, msg.sender);
    }

    /// @notice Version number, upgrade ke baad farq dekhne ke liye.
    function version() public pure virtual returns (uint256) {
        return 1;
    }

    /// @dev UUPS authorization: upgrade sirf owner kar sakta hai.
    function _authorizeUpgrade(address) internal view override {
        if (msg.sender != owner) revert Implementation__NotOwner();
    }
}
