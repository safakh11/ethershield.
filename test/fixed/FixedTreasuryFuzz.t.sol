// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../../src/fixed/FixedTreasury.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract FixedTreasuryFuzzTest is Test {
    FixedTreasury treasury;
    address admin = makeAddr("admin");

    function setUp() public {
        vm.prank(admin);
        treasury = new FixedTreasury();
        vm.deal(address(this), 10 ether);
        treasury.deposit{value: 10 ether}();
    }

    // Aucune adresse autre que l'admin ne peut modifier les frais
    function testFuzz_OnlyOwnerCanSetFee(address caller, uint256 rate) public {
        vm.assume(caller != admin);

        vm.prank(caller);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, caller));
        treasury.setFeeRate(rate);
    }

    // Aucune adresse autre que l'admin ne peut prendre la propriete
    function testFuzz_OnlyOwnerCanTransferOwnership(address caller, address newOwner) public {
        vm.assume(caller != admin);

        vm.prank(caller);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, caller));
        treasury.transferOwnership(newOwner);

        assertEq(treasury.owner(), admin);
    }
}
