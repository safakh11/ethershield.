// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";

// VULNERABLE (usage laboratoire uniquement)
contract VulnerableSigVault {
    address public immutable signer;

    constructor(address _signer) {
        signer = _signer;
    }

    function deposit() external payable {}

    function withdraw(address payable to, uint256 amount, bytes calldata signature) external {
        // ERREUR : le message signe ne contient ni nonce, ni expiration, ni domaine
        bytes32 hash = keccak256(abi.encodePacked(to, amount));
        bytes32 ethHash = MessageHashUtils.toEthSignedMessageHash(hash);
        require(ECDSA.recover(ethHash, signature) == signer, "Bad signature");

        (bool ok,) = to.call{value: amount}("");
        require(ok, "Transfert echoue");
    }
}
