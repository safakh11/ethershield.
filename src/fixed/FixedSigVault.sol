// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";

contract FixedSigVault is EIP712 {
    bytes32 private constant WITHDRAW_TYPEHASH =
        keccak256("Withdraw(address to,uint256 amount,uint256 nonce,uint256 deadline)");

    address public immutable signer;
    uint256 public nonce;

    constructor(address _signer) EIP712("FixedSigVault", "1") {
        signer = _signer;
    }

    function deposit() external payable {}

    function withdraw(address payable to, uint256 amount, uint256 deadline, bytes calldata signature) external {
        // 1. Expiration
        require(block.timestamp <= deadline, "Signature expiree");

        // 2. Nonce + 3. Domaine (EIP-712 : chainId + adresse du contrat)
        bytes32 structHash = keccak256(abi.encode(WITHDRAW_TYPEHASH, to, amount, nonce, deadline));
        bytes32 digest = _hashTypedDataV4(structHash);
        require(ECDSA.recover(digest, signature) == signer, "Bad signature");

        // Le nonce est consomme AVANT l'envoi de l'ETH
        nonce++;

        (bool ok,) = to.call{value: amount}("");
        require(ok, "Transfert echoue");
    }
}
