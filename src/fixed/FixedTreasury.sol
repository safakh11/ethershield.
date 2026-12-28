// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract FixedTreasury is Ownable {
    uint256 public feeRate;

    constructor() Ownable(msg.sender) {
        feeRate = 1;
    }

    function deposit() external payable {}

    function setFeeRate(uint256 newRate) external onlyOwner {
        feeRate = newRate;
    }

    function withdrawAll() external onlyOwner {
        (bool ok,) = owner().call{value: address(this).balance}("");
        require(ok, "Transfert echoue");
    }
}
