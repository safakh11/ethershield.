// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// VULNERABLE (usage laboratoire uniquement)
contract VulnerableWallet {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {}

    function transferTo(address payable to, uint256 amount) external {
        // ERREUR : tx.origin au lieu de msg.sender
        require(tx.origin == owner, "Not owner");
        (bool ok,) = to.call{value: amount}("");
        require(ok, "Transfert echoue");
    }
}
