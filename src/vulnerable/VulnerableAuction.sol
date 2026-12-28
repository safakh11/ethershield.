// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// VULNERABLE (usage laboratoire uniquement)
contract VulnerableAuction {
    address public highestBidder;
    uint256 public highestBid;

    function bid() external payable {
        require(msg.value > highestBid, "Offre trop basse");

        // ERREUR : remboursement "push" dans la meme transaction.
        // Si l'ancien meilleur enchérisseur refuse l'ETH, tout est bloque.
        if (highestBidder != address(0)) {
            (bool ok,) = highestBidder.call{value: highestBid}("");
            require(ok, "Remboursement echoue");
        }

        highestBidder = msg.sender;
        highestBid = msg.value;
    }
}
