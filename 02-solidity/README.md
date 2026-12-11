# Solidity Programming — SimpleStorage

Assignment 2: write a contract that stores a value, lets a user update it, and emits an event when it changes.

## Contracts

- **SimpleStorage.sol** — stores a favourite number (`myfavoriteNumber`). `store()` updates it and emits `FavoriteNumberUpdated`. `retrieve()` reads it. Also keeps a list of people (`listofPeople`) and a name-to-number mapping (`nameToFavoriteNumber`) via `addPerson()`.
- **StorageFactory.sol** — deploys new `SimpleStorage` contracts. `createSimpleStorageContract()` deploys one, `sfStore()` updates a chosen one, `sfGet()` reads a chosen one.
- **AddFiveStorage.sol** — inherits `SimpleStorage` and overrides `store()` so it stores the given number plus 5.

## Reading state vs sending a transaction

This is the main lesson of this assignment.

**Reading state (`retrieve()`)**
- `retrieve()` is marked `view`. It only reads state, it never changes anything.
- Reading costs **no gas** and needs **no transaction**. You just call it and get the answer at once.
- No signature, no waiting for a block. It is a free `eth_call`.

**Sending a transaction (`store()`)**
- `store()` changes state (`myfavoriteNumber = ...`). A state change always needs a **signed transaction**.
- A transaction costs **gas**, and you wait until it is mined in a block.
- Because it is a transaction, it can **emit an event** (`FavoriteNumberUpdated`). Events are the contract's way of announcing "this changed" — anyone listening (a frontend, a test) can see it.
- `addPerson()` and the factory functions are transactions too, for the same reason: they change state.

In short: **view = read, free, instant. State change = transaction, costs gas, waits for a block, can emit an event.**

## Tests

```bash
forge test -vv
```

- `testStoreUpdatesValue` — `store(7)` then `retrieve()` is 7.
- `testStoreEmitsEvent` — `store(42)` emits `FavoriteNumberUpdated(42)`.
- `testAddFiveStorage` — `store(10)` stores 15.
- `testStorageFactory` — factory deploys a contract, `sfStore(0, 99)` then `sfGet(0)` is 99.
- `testAddPerson` — `addPerson("Noushad", 7)` records the name and the list entry.
