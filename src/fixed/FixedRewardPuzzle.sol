// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract FixedRewardPuzzle {
    struct Commitment {
        bytes32 hash;
        uint256 blockNumber;
    }

    bytes32 public immutable solutionHash;
    bool public solved;
    mapping(address => Commitment) public commitments;

    constructor(bytes32 _solutionHash) payable {
        solutionHash = _solutionHash;
    }

    // Phase 1 : on envoie une empreinte liee a l'adresse, a la solution et a un sel secret
    function commit(bytes32 commitment) external {
        commitments[msg.sender] = Commitment(commitment, block.number);
    }

    // Phase 2 : revelation dans un bloc ulterieur
    function reveal(string calldata solution, bytes32 salt) external {
        Commitment memory c = commitments[msg.sender];
        require(c.hash != bytes32(0), "Pas d'engagement");
        require(block.number > c.blockNumber, "Reveler plus tard");
        require(keccak256(abi.encodePacked(msg.sender, solution, salt)) == c.hash, "Engagement invalide");
        require(!solved, "Deja resolu");
        require(keccak256(abi.encodePacked(solution)) == solutionHash, "Mauvaise solution");

        solved = true;
        delete commitments[msg.sender];
        (bool ok,) = msg.sender.call{value: address(this).balance}("");
        require(ok, "Transfert echoue");
    }
}
