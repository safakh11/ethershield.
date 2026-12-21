// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// VULNERABLE (usage laboratoire uniquement)
contract VulnerableVault {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw(uint256 amount) external {
        require(balances[msg.sender] >= amount, "Solde insuffisant");

        // ERREUR : interaction AVANT la mise a jour du solde
        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "Transfert echoue");

        // "unchecked" reproduit le comportement des anciens contrats (< 0.8).
        // Sans lui, Solidity 0.8 annule la transaction au depassement.
        unchecked {
            balances[msg.sender] -= amount;
        }
    }
}