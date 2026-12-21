# Rapport d'audit EtherShield

## Périmètre
Contrats de laboratoire déployés sur réseau local (Anvil / Forge). Aucun actif réel.

## Synthèse

| ID | Vulnérabilité | Sévérité | Statut |
|----|---------------|----------|--------|
| V-01 | Reentrancy | High | Corrigée |

---

## V-01 : Reentrancy

**Contrat concerné** : `src/vulnerable/VulnerableVault.sol` (fonction `withdraw`)

**Description**
La fonction `withdraw` envoie l'ETH à l'appelant avant de mettre à jour son
solde. Si l'appelant est un contrat, sa fonction `receive()` peut rappeler
`withdraw` pendant l'envoi, alors que le solde n'a pas encore été diminué.

**Sévérité** : High

**Impact**
Un attaquant qui dépose 1 ether peut vider l'intégralité des fonds du vault
(10 ether dans le scénario de test). Les dépôts des autres utilisateurs sont perdus.

**Cause racine**
Non-respect du schéma Checks-Effects-Interactions : l'interaction externe
(`call`) a lieu avant l'effet (mise à jour de `balances`).

**Preuve**
- Test : `test/exploits/Reentrancy.t.sol` (`testReentrancyDrainsVault`)
- Sortie : `audit/evidence/reentrancy-exploit.txt`
- Résultat : vault à 0 ether, attaquant à 11 ether.

**Correctif** (`src/fixed/FixedVault.sol`)
1. Schéma Checks-Effects-Interactions : le solde est mis à jour avant l'envoi.
2. Verrou `nonReentrant` d'OpenZeppelin (`ReentrancyGuard`).

**Validation**
- `test/fixed/ReentrancyFixedTest.t.sol` :
  - `testAttackIsBlocked` : l'attaque échoue, les fonds restent intacts.
  - `testHonestWithdrawStillWorks` : un retrait légitime fonctionne toujours.

**Limites résiduelles**
Le verrou protège contre la reentrancy sur ce contrat. Les appels entre
plusieurs contrats (reentrancy inter-contrats ou en lecture seule) demandent
une analyse séparée.