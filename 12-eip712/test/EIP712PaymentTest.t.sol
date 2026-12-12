// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EIP712Payment} from "../src/EIP712Payment.sol";

contract EIP712PaymentTest is Test {
    EIP712Payment public payment;

    uint256 private constant OWNER_KEY = 0xA11CE;
    uint256 private constant OTHER_KEY = 0xB0B;
    address public owner;
    address public other;
    address public recipient = address(0x1234);

    uint256 public constant AMOUNT = 1 ether;

    function setUp() public {
        owner = vm.addr(OWNER_KEY);
        other = vm.addr(OTHER_KEY);
        payment = new EIP712Payment(owner);
        // Fund the contract so executePayment can pay out.
        vm.deal(address(payment), 10 ether);
    }

    /// @notice Signs a payment message the way a wallet would: sign the
    /// @notice EIP-712 digest returned by getPaymentHash.
    function _signPayment(address to, uint256 amount, uint256 key)
        internal
        view
        returns (bytes memory)
    {
        bytes32 digest = payment.getPaymentHash(to, amount);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(key, digest);
        return abi.encodePacked(r, s, v);
    }

    function testVerifyPaymentReturnsCorrectSigner() public view {
        bytes memory sig = _signPayment(recipient, AMOUNT, OWNER_KEY);
        address signer = payment.verifyPayment(recipient, AMOUNT, sig);
        assertEq(signer, owner);
    }

    function testExecutePaymentSendsEthToRecipient() public {
        bytes memory sig = _signPayment(recipient, AMOUNT, OWNER_KEY);
        uint256 before = recipient.balance;
        vm.expectEmit(true, false, false, true);
        emit EIP712Payment.PaymentExecuted(recipient, AMOUNT, owner);
        payment.executePayment(recipient, AMOUNT, sig);
        assertEq(recipient.balance, before + AMOUNT);
        assertEq(address(payment).balance, 10 ether - AMOUNT);
    }

    function testExecutePaymentRevertsWithWrongSigner() public {
        // Signed by someone who is not the owner.
        bytes memory sig = _signPayment(recipient, AMOUNT, OTHER_KEY);
        vm.expectRevert(EIP712Payment.EIP712Payment__NotOwner.selector);
        payment.executePayment(recipient, AMOUNT, sig);
    }

    function testTamperedAmountFailsVerification() public view {
        // Signed for 1 ether, but verified against 2 ether — the recovered
        // signer is a random address, not the owner.
        bytes memory sig = _signPayment(recipient, AMOUNT, OWNER_KEY);
        address signer = payment.verifyPayment(recipient, 2 ether, sig);
        assertTrue(signer != owner);
    }

    function testDomainIdentifiesChainAndContract() public view {
        (
            bytes1 fields,
            string memory name,
            string memory version,
            uint256 chainId,
            address verifyingContract,
            ,
        ) = payment.eip712Domain();
        assertEq(name, "EIP712Payment");
        assertEq(version, "1");
        // The domain binds the signature to this chain and this contract.
        assertEq(chainId, block.chainid);
        assertEq(verifyingContract, address(payment));
        assertEq(fields, bytes1(0x0f));
    }
}
