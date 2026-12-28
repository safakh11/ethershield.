// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../../src/fixed/FixedVault.sol";

// Simule plusieurs utilisateurs qui deposent et retirent au hasard
contract VaultHandler is Test {
    FixedVault public vault;
    address[] public actors;
    uint256 public totalDeposited;
    uint256 public totalWithdrawn;

    constructor(FixedVault _vault) {
        vault = _vault;
        actors.push(makeAddr("actor1"));
        actors.push(makeAddr("actor2"));
        actors.push(makeAddr("actor3"));
    }

    function deposit(uint256 actorSeed, uint96 amount) public {
        address actor = actors[actorSeed % actors.length];
        vm.deal(actor, actor.balance + amount);

        vm.prank(actor);
        vault.deposit{value: amount}();
        totalDeposited += amount;
    }

    function withdraw(uint256 actorSeed, uint256 amount) public {
        address actor = actors[actorSeed % actors.length];
        amount = bound(amount, 0, vault.balances(actor));

        vm.prank(actor);
        vault.withdraw(amount);
        totalWithdrawn += amount;
    }

    function sumBalances() public view returns (uint256 sum) {
        for (uint256 i = 0; i < actors.length; i++) {
            sum += vault.balances(actors[i]);
        }
    }
}

contract FixedVaultInvariantTest is Test {
    FixedVault vault;
    VaultHandler handler;

    function setUp() public {
        vault = new FixedVault();
        handler = new VaultHandler(vault);
        targetContract(address(handler));
    }

    // Regle 1 : l'ETH detenu = total depose - total retire
    function invariant_BalanceMatchesHistory() public view {
        assertEq(address(vault).balance, handler.totalDeposited() - handler.totalWithdrawn());
    }

    // Regle 2 : l'ETH detenu = somme des soldes enregistres (le vault est solvable)
    function invariant_VaultIsSolvent() public view {
        assertEq(address(vault).balance, handler.sumBalances());
    }
}
