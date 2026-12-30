# 16 — UUPS Proxy (ERC1967 + Upgradeable V1/V2)

## What Is This Topic?

Smart contracts are normally immutable — once deployed, their code cannot
be changed. **UUPS (Universal Upgradeable Proxy Standard, ERC1822)** is the
solution:

- The user always talks to a **Proxy** contract, whose address never
  changes and where the state also lives.
- The actual logic lives in an **Implementation** contract. The Proxy
  forwards every call to the implementation via `delegatecall`.
- Upgrading means pointing the proxy at a new implementation (V2). Same
  address and state, new code.
- The defining feature of UUPS: the upgrade function lives not in the
  proxy but **inside the implementation** (`upgradeToAndCall`). This keeps
  the proxy small and cheap — but if you forget the upgrade function in a
  new implementation, the contract can never be upgraded again.

The implementation address is stored in the special **ERC1967** slot:

```
bytes32(uint256(keccak256("eip1967.proxy.implementation")) - 1)
= 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc
```

This pseudo-random slot never collides with the implementation's ordinary
variables (slots 0, 1, 2, ...), so the storage collision problem from the
previous assignment disappears here. (The `-1` ensures nobody can find a
preimage of this slot and use it to attack the contract.)

## How Do the Contracts Work?

### `src/ERC1967Proxy.sol`
The proxy has no state variables. The constructor stores the
implementation address in the ERC1967 slot with `sstore` and runs the
supplied data (the initialize call) via `delegatecall`. `fallback()`
delegates every call to the implementation. `implementation()` returns
the current implementation.

### `src/UUPSUpgradeable.sol`
An abstract base containing `upgradeToAndCall(newImpl, data)`: first,
authorization is checked through `_authorizeUpgrade`; then the new
implementation is written to the ERC1967 slot; and if `data` is supplied,
it is also executed via `delegatecall` (for example, a migration or
initialize call). A zero address or an address with no code (an EOA)
reverts.

### `src/ImplementationV1.sol`
The first version: `owner`, `value`, `setValue`, and `version()` = 1.
- **Instead of a constructor, there is `initialize(owner, initialValue)`**,
  because the implementation's constructor does not touch the proxy's
  storage. Initialization can run only once.
- The constructor only prevents the implementation itself from being
  initialized directly (`s_initialized = true` in its own storage).
- `_authorizeUpgrade` allows only the owner to upgrade.

### `src/ImplementationV2.sol`
It inherits from V1 (so the storage layout is preserved automatically),
adds the new functions `increment()` and `doubleValue()`, adds the new
variable `incrementCount` **at the end** (slot 3), and sets `version()` =
2. The order of the old variables must never change, otherwise state would
be read from the wrong slots after an upgrade.

## How to Run the Forge Tests

```bash
cd 16-uups-proxy
export PATH="$HOME/.foundry/bin:$PATH"   # if forge is not on PATH
forge test            # all tests
forge test -vvv       # with full detail
```

Deploy script (simulation): `forge script script/Deploy.s.sol:Deploy`

## Viva / Testing Questions and Answers

**1. Why `initialize` instead of a constructor?**
The implementation's constructor runs against its own storage at deploy
time, leaving the proxy's storage empty. Initialization therefore happens
through an ordinary function (`initialize`) that is executed via
`delegatecall` as soon as the proxy is created, and a flag
(`s_initialized`) prevents it from running a second time.

**2. What is the ERC1967 slot, and why is it used?**
It is the standard slot for storing the implementation address:
`keccak256("eip1967.proxy.implementation") - 1`. It is random enough that
it never collides with the implementation's ordinary variables (slots 0,
1, 2, ...), so no storage collision occurs. Tools such as Etherscan also
read this slot to identify a proxy's implementation.

**3. What is the difference between UUPS and a Transparent Proxy?**
In a transparent proxy, the upgrade logic lives inside the proxy and
there is a separate path for the admin (making the proxy larger and more
expensive). In UUPS, the upgrade function lives in the implementation and
the proxy stays lightweight — but every new implementation must include
the upgrade function, otherwise further upgrades become impossible.

**4. Why is state preserved across an upgrade?**
The state (owner, value) lives in the proxy's storage; an upgrade changes
only the implementation address in the ERC1967 slot. The condition is
that V2's storage layout matches V1's — new variables may only be added
at the end. In the test
`testUpgradePreservesStateAndAddsV2Functions`, the value 7 is still 7
after the upgrade, and V2's `increment()` works.

**5. What is `data` used for in `upgradeToAndCall`, and who can upgrade?**
`data` is a call executed via `delegatecall` immediately after the
upgrade, for example a migration for the new implementation or
`increment()` — in the test, the value goes from 42 to 43 along with the
upgrade. Only the owner can upgrade, because V1's `_authorizeUpgrade`
checks `msg.sender == owner`; an attempt by a non-owner reverts.
