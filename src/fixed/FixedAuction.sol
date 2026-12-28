// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract FixedAuction {
    address public highestBidder;
    uint256 public highestBid;
    mapping(address => uint256) public pendingReturns;

    function bid() external payable {
        require(msg.value > highestBid, "Offre trop basse");

        // Le remboursement est mis de cote, pas envoye
        if (highestBidder != address(0)) {
            pendingReturns[highestBidder] += highestBid;
        }

        highestBidder = msg.sender;
        highestBid = msg.value;
    }

    // Chacun retire lui-meme son remboursement
    function withdraw() external {
        uint256 amount = pendingReturns[msg.sender];
        require(amount > 0, "Rien a retirer");

        pendingReturns[msg.sender] = 0;
        (bool ok,) = msg.sender.call{value: amount}("");
        require(ok, "Transfert echoue");
    }
}
