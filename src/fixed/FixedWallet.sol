// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract FixedWallet {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {}

    function transferTo(address payable to, uint256 amount) external {
        // CORRECTION : msg.sender est l'appelant direct
        require(msg.sender == owner, "Not owner");
        (bool ok,) = to.call{value: amount}("");
        require(ok, "Transfert echoue");
    }
}
