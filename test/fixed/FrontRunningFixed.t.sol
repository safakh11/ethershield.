// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../../src/fixed/FixedRewardPuzzle.sol";

contract FrontRunningFixedTest is Test {
    FixedRewardPuzzle puzzle;
    address alice = makeAddr("alice");
    address attacker = makeAddr("attacker");
    string constant SOLUTION = "ethershield-secret";
    bytes32 constant SALT = keccak256("sel-secret-d-alice");

    function setUp() public {
        vm.deal(address(this), 10 ether);
        puzzle = new FixedRewardPuzzle{value: 10 ether}(keccak256(abi.encodePacked(SOLUTION)));
    }

    function testHonestUserWins() public {
        vm.prank(alice);
        puzzle.commit(keccak256(abi.encodePacked(alice, SOLUTION, SALT)));

        vm.roll(block.number + 1);

        vm.prank(alice);
        puzzle.reveal(SOLUTION, SALT);

        assertEq(alice.balance, 10 ether);
    }

    function testFrontRunnerCannotStealReveal() public {
        vm.prank(alice);
        puzzle.commit(keccak256(abi.encodePacked(alice, SOLUTION, SALT)));
        vm.roll(block.number + 1);

        // L'attaquant voit la revelation d'Alice dans le mempool (solution et sel)
        // Tentative 1 : reveler directement, sans engagement
        vm.prank(attacker);
        vm.expectRevert("Pas d'engagement");
        puzzle.reveal(SOLUTION, SALT);

        // Tentative 2 : s'engager puis reveler dans le meme bloc
        vm.startPrank(attacker);
        puzzle.commit(keccak256(abi.encodePacked(attacker, SOLUTION, SALT)));
        vm.expectRevert("Reveler plus tard");
        puzzle.reveal(SOLUTION, SALT);
        vm.stopPrank();

        // La transaction d'Alice est incluse dans ce bloc : elle gagne
        vm.prank(alice);
        puzzle.reveal(SOLUTION, SALT);

        assertEq(alice.balance, 10 ether);
        assertEq(attacker.balance, 0);
    }
}
