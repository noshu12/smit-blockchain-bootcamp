// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// Doosra contract — is ko call() se bulaya jayega
contract CallReceiver {
    uint256 public number;
    uint256 public receivedEth;

    event NumberSet(uint256 newNumber);
    event EthReceived(address sender, uint256 amount);

    function setNumber(uint256 _num) external {
        number = _num;
        emit NumberSet(_num);
    }

    receive() external payable {
        receivedEth += msg.value;
        emit EthReceived(msg.sender, msg.value);
    }
}

// Pehla contract — ye call() use karta hai
contract CallDemo {
    // call() se doosre contract ka function call karna
    function callSetNumber(address _target, uint256 _num) external returns (bool) {
        (bool success, ) = _target.call(
            abi.encodeWithSignature("setNumber(uint256)", _num)
        );
        require(success, "call failed");
        return success;
    }

    // call() se ETH bhejna (receiver ka receive() trigger hoga)
    function callSendEth(address payable _to) external payable returns (bool) {
        (bool success, ) = _to.call{value: msg.value}("");
        require(success, "ETH send failed");
        return success;
    }

    // call() ka return data parhna
    function callGetNumber(address _target) external returns (uint256) {
        (bool success, bytes memory data) = _target.call(
            abi.encodeWithSignature("number()")
        );
        require(success, "call failed");
        return abi.decode(data, (uint256));
    }

    receive() external payable {}
}
