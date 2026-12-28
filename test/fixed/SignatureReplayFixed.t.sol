// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../../src/fixed/FixedSigVault.sol";

contract SignatureReplayFixedTest is Test {
    FixedSigVault vault;
    address signer;
    uint256 signerKey;
    address bob = makeAddr("bob");

    function setUp() public {
        (signer, signerKey) = makeAddrAndKey("signer");
        vault = new FixedSigVault(signer);
        vm.deal(address(this), 10 ether);
        vault.deposit{value: 10 ether}();
    }

    // Signe un retrait pour un vault donne
    function _sign(address vaultAddr, address to, uint256 amount, uint256 nonce, uint256 deadline)
        internal
        view
        returns (bytes memory)
    {
        bytes32 structHash = keccak256(
            abi.encode(
                keccak256("Withdraw(address to,uint256 amount,uint256 nonce,uint256 deadline)"),
                to,
                amount,
                nonce,
                deadline
            )
        );
        bytes32 domainSeparator = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256("FixedSigVault"),
                keccak256("1"),
                block.chainid,
                vaultAddr
            )
        );
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(signerKey, digest);
        return abi.encodePacked(r, s, v);
    }

    function testLegitWithdrawWorks() public {
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _sign(address(vault), bob, 1 ether, 0, deadline);

        vault.withdraw(payable(bob), 1 ether, deadline, sig);

        assertEq(bob.balance, 1 ether);
        assertEq(vault.nonce(), 1);
    }

    function testReplayIsBlocked() public {
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _sign(address(vault), bob, 1 ether, 0, deadline);

        vault.withdraw(payable(bob), 1 ether, deadline, sig);

        // Meme signature une deuxieme fois : refusee (le nonce a change)
        vm.expectRevert();
        vault.withdraw(payable(bob), 1 ether, deadline, sig);

        assertEq(bob.balance, 1 ether);
        assertEq(address(vault).balance, 9 ether);
    }

    function testExpiredSignatureIsRejected() public {
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _sign(address(vault), bob, 1 ether, 0, deadline);

        vm.warp(block.timestamp + 2 hours);

        vm.expectRevert("Signature expiree");
        vault.withdraw(payable(bob), 1 ether, deadline, sig);
    }

    function testSignatureCannotBeUsedOnAnotherContract() public {
        FixedSigVault other = new FixedSigVault(signer);
        vm.deal(address(this), 10 ether);
        other.deposit{value: 10 ether}();

        uint256 deadline = block.timestamp + 1 hours;
        // Signature produite pour "vault", presentee a "other"
        bytes memory sig = _sign(address(vault), bob, 1 ether, 0, deadline);

        vm.expectRevert();
        other.withdraw(payable(bob), 1 ether, deadline, sig);
    }
}
