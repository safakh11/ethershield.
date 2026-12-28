// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../../src/fixed/FixedAuction.sol";
import "../exploits/DoSAttacker.sol";

contract DoSFixedTest is Test {
    FixedAuction auction;
    DoSAttacker attackerContract;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address hacker = makeAddr("hacker");

    function setUp() public {
        auction = new FixedAuction();
        attackerContract = new DoSAttacker();
        vm.deal(alice, 5 ether);
        vm.deal(bob, 5 ether);
        vm.deal(hacker, 5 ether);
    }

    function testAuctionContinuesDespiteAttacker() public {
        vm.prank(alice);
        auction.bid{value: 1 ether}();

        vm.prank(hacker);
        attackerContract.attack{value: 2 ether}(address(auction));

        // Bob peut maintenant dépasser l'attaquant
        vm.prank(bob);
        auction.bid{value: 3 ether}();

        assertEq(auction.highestBidder(), bob);
        assertEq(auction.highestBid(), 3 ether);
    }

    function testOutbidUserCanWithdraw() public {
        vm.prank(alice);
        auction.bid{value: 1 ether}();

        vm.prank(bob);
        auction.bid{value: 2 ether}();

        assertEq(auction.pendingReturns(alice), 1 ether);

        vm.prank(alice);
        auction.withdraw();

        assertEq(alice.balance, 5 ether);
        assertEq(auction.pendingReturns(alice), 0);
    }
}
