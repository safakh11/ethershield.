// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../../src/fixed/FixedVault.sol";

contract FixedVaultFuzzTest is Test {
    FixedVault vault;
    address alice = makeAddr("alice");

    function setUp() public {
        vault = new FixedVault();
    }

    // Pour n'importe quel montant : deposer puis retirer rend exactement la somme
    function testFuzz_DepositThenWithdraw(uint96 amount) public {
        vm.deal(alice, amount);
        vm.startPrank(alice);
        vault.deposit{value: amount}();
        assertEq(vault.balances(alice), amount);
        vault.withdraw(amount);
        vm.stopPrank();

        assertEq(vault.balances(alice), 0);
        assertEq(alice.balance, amount);
    }

    // Retirer plus que ce qu'on a depose echoue toujours
    function testFuzz_CannotWithdrawMoreThanDeposited(uint96 deposited, uint96 requested) public {
        vm.assume(requested > deposited);
        vm.deal(alice, deposited);

        vm.startPrank(alice);
        vault.deposit{value: deposited}();
        vm.expectRevert("Solde insuffisant");
        vault.withdraw(requested);
        vm.stopPrank();
    }
}
