// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// Doosra contract — is ko call() se bulaya jayega
// Note: ye ek demo receiver hai — ETH jama karna hi is ka kaam hai
// (receivedEth ginna), is liye is mein ETH nikaalne ka function nahi hai.
// forge-lint: disable-next-line(locked-ether)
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
        require(_target != address(0), "zero address");
        (bool success, ) = _target.call(
            abi.encodeWithSignature("setNumber(uint256)", _num)
        );
        require(success, "call failed");
        return success;
    }

    // call() se ETH bhejna (receiver ka receive() trigger hoga)
    // Note: ETH kisi bhi address par bhejna hi is function ka kaam hai
    // (low-level call demo), is liye ye lint warning yahan disable hai.
    function callSendEth(address payable _to) external payable returns (bool) {
        require(_to != address(0), "zero address");
        // forge-lint: disable-next-line(arbitrary-send-eth)
        (bool success, ) = _to.call{value: msg.value}("");
        require(success, "ETH send failed");
        return success;
    }

    // call() ka return data parhna
    function callGetNumber(address _target) external returns (uint256) {
        require(_target != address(0), "zero address");
        (bool success, bytes memory data) = _target.call(
            abi.encodeWithSignature("number()")
        );
        require(success, "call failed");
        return abi.decode(data, (uint256));
    }

    receive() external payable {}
}
