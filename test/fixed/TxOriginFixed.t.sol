// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../../src/fixed/FixedWallet.sol";
import "../exploits/TxOriginAttacker.sol";

contract TxOriginFixedTest is Test {
    FixedWallet wallet;
    address admin = makeAddr("admin");
    address hacker = makeAddr("hacker");

    function setUp() public {
        vm.deal(admin, 10 ether);
        vm.prank(admin);
        wallet = new FixedWallet();
        vm.prank(admin);
        wallet.deposit{value: 10 ether}();
    }

    function testPhishingIsBlocked() public {
        vm.prank(hacker);
        TxOriginAttacker evil = new TxOriginAttacker(address(wallet));

        vm.prank(admin, admin);
        vm.expectRevert("Not owner");
        evil.claimAirdrop();

        assertEq(address(wallet).balance, 10 ether);
    }

    function testOwnerStillWorks() public {
        vm.prank(admin);
        wallet.transferTo(payable(admin), 1 ether);
        assertEq(admin.balance, 1 ether);
        assertEq(address(wallet).balance, 9 ether);
    }
}
