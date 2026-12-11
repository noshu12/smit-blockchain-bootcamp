// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {SimpleStorage} from "../src/SimpleStorage.sol";
import {AddFiveStorage} from "../src/AddFiveStorage.sol";
import {StorageFactory} from "../src/StorageFactory.sol";

contract SimpleStorageTest is Test {
    SimpleStorage simpleStorage;
    AddFiveStorage addFiveStorage;
    StorageFactory storageFactory;

    event FavoriteNumberUpdated(uint256 newFavoriteNumber);

    function setUp() external {
        simpleStorage = new SimpleStorage();
        addFiveStorage = new AddFiveStorage();
        storageFactory = new StorageFactory();
    }

    function testStoreUpdatesValue() public {
        simpleStorage.store(7);
        assertEq(simpleStorage.retrieve(), 7);
    }

    function testStoreEmitsEvent() public {
        vm.expectEmit(true, false, false, true, address(simpleStorage));
        emit FavoriteNumberUpdated(42);
        simpleStorage.store(42);
    }

    function testAddFiveStorage() public {
        addFiveStorage.store(10);
        assertEq(addFiveStorage.retrieve(), 15);
    }

    function testStorageFactory() public {
        storageFactory.createSimpleStorageContract();
        storageFactory.sfStore(0, 99);
        assertEq(storageFactory.sfGet(0), 99);
    }

    function testAddPerson() public {
        simpleStorage.addPerson("Noushad", 7);
        assertEq(simpleStorage.nameToFavoriteNumber("Noushad"), 7);
        (uint256 favNumber, string memory name) = simpleStorage.listofPeople(0);
        assertEq(favNumber, 7);
        assertEq(name, "Noushad");
    }
}
