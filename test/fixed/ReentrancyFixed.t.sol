// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../../src/fixed/FixedVault.sol";
import "../exploits/ReentrancyAttacker.sol";

contract ReentrancyFixedTest is Test {
    FixedVault vault;
    ReentrancyAttacker attacker;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address hacker = makeAddr("hacker");

    function setUp() public {
        vault = new FixedVault();
        vm.deal(alice, 5 ether);
        vm.deal(bob, 5 ether);
        vm.deal(hacker, 1 ether);

        vm.prank(alice);
        vault.deposit{value: 5 ether}();
        vm.prank(bob);
        vault.deposit{value: 5 ether}();

        vm.prank(hacker);
        attacker = new ReentrancyAttacker(address(vault));
    }

    function testAttackIsBlocked() public {
        vm.prank(hacker);
        vm.expectRevert();
        attacker.attack{value: 1 ether}();

        // Les fonds des utilisateurs sont intacts
        assertEq(address(vault).balance, 10 ether);
    }

    function testHonestWithdrawStillWorks() public {
        vm.prank(alice);
        vault.withdraw(5 ether);
        assertEq(alice.balance, 5 ether);
        assertEq(vault.balances(alice), 0);
    }
}
