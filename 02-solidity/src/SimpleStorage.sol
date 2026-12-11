// EVM : Etherium Virtual Machine

// Etherium, Polygon, Arbitum, Optimisim

// SPDX-License-Identifier: MIT 

pragma solidity ^0.8.18; // this is the solidity bversion


contract SimpleStorage{


    uint256  myfavoriteNumber; //  if numb not set then favorite number will be zero,  

    // and if we write a variable in a contract it will be the permenent variable

    //public means you favnumber is in public

    //uint256 [] listiffavoriteNumber; 

    // [0, 77, 777, 7777]

    //  0, 1,  2,   3    <---- index

    struct Person {

        uint256 favoriteNumber;

        string name;

    }

    // Dynamic Array 

    Person[] public listofPeople;

    // Person public myFriend = Person (7 , "Pet");
    // Person public myFriend1 = Person (10 , "Leo");
    // Person public myFriend2 = Person (71 , "Petoes"); dont hard coded like this 
    // Person public myFriend3 = Person (72 , "Petoooes");


    // Noushad -> 1 if i put name it will give number of what noushad's fav number  

    mapping(string => uint256 )public nameToFavoriteNumber ;

    event FavoriteNumberUpdated(uint256 newFavoriteNumber);

    function store(uint256 _myfavoriteNumber) public virtual {

    myfavoriteNumber = _myfavoriteNumber;

    emit FavoriteNumberUpdated(_myfavoriteNumber);

    }
    
    // view, pure: view means just read, 

    function retrieve() public view returns(uint256){

        return myfavoriteNumber; 

    }


    // call data , memory, storage; in call data you cannot modified it,  but in "memory" it isnt like this you can modify
    // same as storage it can not be modified because it permenent variable 

    function addPerson(string memory  _name, uint256 _favoriteNumber ) public {

        listofPeople.push( Person(_favoriteNumber, _name) );

        nameToFavoriteNumber[_name] = _favoriteNumber;

    }



}
