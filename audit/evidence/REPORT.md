# Rapport d'audit EtherShield

## Périmètre
Contrats de laboratoire déployés sur réseau local (Anvil / Forge). Aucun actif réel.

## Synthèse

| ID | Vulnérabilité | Sévérité | Statut |
|----|---------------|----------|--------|
| V-01 | Reentrancy | High | Corrigée |
| V-02 | Access Control | High | Corrigée |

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


---

## V-02 : Access Control

**Contrat concerné** : `src/vulnerable/VulnerableTreasury.sol` (fonctions `setOwner` et `setFeeRate`)

**Description**
Les fonctions `setOwner` et `setFeeRate` n'ont aucune vérification de l'appelant.
N'importe quelle adresse peut modifier le propriétaire et les frais. La fonction
`withdrawAll` est protégée par `owner`, mais cette protection est contournable
puisque `owner` peut être modifié par tout le monde.

**Sévérité** : High

**Impact**
Prise de contrôle complète du contrat et vol de tous les fonds
(10 ether dans le scénario de test).

**Cause racine**
Absence de contrôle d'accès sur des fonctions qui modifient des paramètres critiques.

**Preuve**
- Test : `test/exploits/AccessControl.t.sol` (`testAnyoneCanTakeOver`)
- Sortie : `audit/evidence/access-control-exploit.txt`
- Résultat : le pirate devient propriétaire, change les frais et récupère 10 ether.

**Correctif** (`src/fixed/FixedTreasury.sol`)
Utilisation de `Ownable` d'OpenZeppelin et du modificateur `onlyOwner` sur les
fonctions sensibles. La fonction `setOwner` est supprimée : le transfert de
propriété passe par `transferOwnership`, elle-même réservée au propriétaire.

**Validation**
`test/fixed/AccessControlFixed.t.sol` :
- `testHackerCannotChangeFee` : un tiers ne peut pas modifier les frais.
- `testHackerCannotTakeOwnership` : un tiers ne peut pas prendre la propriété.
- `testHackerCannotWithdraw` : un tiers ne peut pas retirer, les fonds restent intacts.
- `testAdminStillWorks` : le propriétaire légitime conserve ses droits.

**Limites résiduelles**
Un propriétaire unique reste un point de défaillance : une clé volée donne
tout le contrôle. Un multisig ou des rôles séparés (`AccessControl`)
réduiraient ce risque.