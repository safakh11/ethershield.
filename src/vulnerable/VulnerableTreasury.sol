// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// VULNERABLE (usage laboratoire uniquement)
contract VulnerableTreasury {
    address public owner;
    uint256 public feeRate;

    constructor() {
        owner = msg.sender;
        feeRate = 1;
    }

    function deposit() external payable {}

    // ERREUR : aucune verification de l'appelant
    function setFeeRate(uint256 newRate) external {
        feeRate = newRate;
    }

    // ERREUR : n'importe qui peut devenir proprietaire
    function setOwner(address newOwner) external {
        owner = newOwner;
    }

    function withdrawAll() external {
        require(msg.sender == owner, "Not owner");
        (bool ok,) = owner.call{value: address(this).balance}("");
        require(ok, "Transfert echoue");
    }
}
