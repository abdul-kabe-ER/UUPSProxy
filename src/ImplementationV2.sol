// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ImplementationV1} from "./ImplementationV1.sol";

/// @title ImplementationV2
/// @notice Doosra version: V1 ki saari functionality + naye functions.
/// @dev Storage layout ka usool: V1 ke variables ki tartib bilkul waisi
///      hi rakho (inheritance se ye khud ho jata hai), naye variables
///      sirf aakhir mein add karo. `incrementCount` slot 3 par jata hai,
///      purane slots ko haath nahi lagta, is liye upgrade par owner aur
///      value mehfooz rehte hain.
contract ImplementationV2 is ImplementationV1 {
    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event Incremented(uint256 indexed newValue, uint256 incrementCount);

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    // slot 3 — V2 mein naya variable, sirf aakhir mein add kiya gaya
    uint256 public incrementCount;

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice V2 ka naya function: value ek barhata hai aur count rakhta hai.
    function increment() external {
        value += 1;
        incrementCount += 1;
        emit Incremented(value, incrementCount);
    }

    /// @notice V2 ka doosra naya function: value double karta hai.
    function doubleValue() external {
        value *= 2;
    }

    /// @notice Ab version 2 hai.
    function version() public pure override returns (uint256) {
        return 2;
    }
}
