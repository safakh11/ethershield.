// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// VULNERABLE (usage laboratoire uniquement)
contract VulnerableRewardPuzzle {
    bytes32 public immutable solutionHash;
    bool public solved;

    constructor(bytes32 _solutionHash) payable {
        solutionHash = _solutionHash;
    }

    // ERREUR : la solution est envoyee en clair, donc visible avant inclusion
    function claim(string calldata solution) external {
        require(!solved, "Deja resolu");
        require(keccak256(abi.encodePacked(solution)) == solutionHash, "Mauvaise solution");

        solved = true;
        (bool ok,) = msg.sender.call{value: address(this).balance}("");
        require(ok, "Transfert echoue");
    }
}
