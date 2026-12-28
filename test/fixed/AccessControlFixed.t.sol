// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../../src/fixed/FixedTreasury.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract AccessControlFixedTest is Test {
    FixedTreasury treasury;
    address admin = makeAddr("admin");
    address hacker = makeAddr("hacker");

    function setUp() public {
        vm.prank(admin);
        treasury = new FixedTreasury();
        vm.deal(admin, 10 ether);
        vm.prank(admin);
        treasury.deposit{value: 10 ether}();
    }

    function testHackerCannotChangeFee() public {
        vm.prank(hacker);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, hacker));
        treasury.setFeeRate(100);
    }

    function testHackerCannotTakeOwnership() public {
        vm.prank(hacker);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, hacker));
        treasury.transferOwnership(hacker);
    }

    function testHackerCannotWithdraw() public {
        vm.prank(hacker);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, hacker));
        treasury.withdrawAll();
        assertEq(address(treasury).balance, 10 ether);
    }

    function testAdminStillWorks() public {
        vm.startPrank(admin);
        treasury.setFeeRate(5);
        treasury.withdrawAll();
        vm.stopPrank();
        assertEq(treasury.feeRate(), 5);
        assertEq(admin.balance, 10 ether);
    }
}
