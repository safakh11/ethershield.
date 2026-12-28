# Rapport d'audit EtherShield

## Périmètre
Contrats de laboratoire déployés sur réseau local (Anvil / Forge). Aucun actif réel.

## Synthèse

| ID | Vulnérabilité | Sévérité | Statut |
|----|---------------|----------|--------|
| V-01 | Reentrancy | High | Corrigée |
| V-02 | Access Control | High | Corrigée |
| V-03 | tx.origin | High | Corrigée |
| V-04 | Signature Replay | High | Corrigée |
| V-05 | Front-running / MEV | Medium | Corrigée |
| V-06 | Denial of Service | Medium | Corrigée |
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


---

## V-03 : Authentification par tx.origin

**Contrat concerné** : `src/vulnerable/VulnerableWallet.sol` (fonction `transferTo`)

**Description**
La fonction vérifie `tx.origin == owner`. `tx.origin` est l'adresse qui a signé
la transaction d'origine, même si l'appel passe par d'autres contrats. Un
contrat malveillant appelé par le propriétaire peut donc agir en son nom.

**Sévérité** : High

**Impact**
Si le propriétaire interagit avec un contrat piégé (hameçonnage), tous les
fonds du portefeuille sont transférés à l'attaquant (10 ether dans le test).

**Cause racine**
Utilisation de `tx.origin` pour l'authentification au lieu de `msg.sender`.

**Preuve**
- Test : `test/exploits/TxOrigin.t.sol` (`testTxOriginPhishing`)
- Sortie : `audit/evidence/tx-origin-exploit.txt`
- Résultat : portefeuille à 0 ether, attaquant à 10 ether.

**Correctif** (`src/fixed/FixedWallet.sol`)
Remplacement par `require(msg.sender == owner)`.

**Validation**
`test/fixed/TxOriginFixed.t.sol` :
- `testPhishingIsBlocked` : le contrat piégé est rejeté, les fonds restent intacts.
- `testOwnerStillWorks` : le propriétaire peut toujours transférer directement.

**Limites résiduelles**
Le propriétaire peut toujours signer lui-même un transfert malveillant s'il
est trompé directement. Un multisig ou des limites de retrait réduiraient
ce risque.


---

## V-04 : Signature Replay

**Contrat concerné** : `src/vulnerable/VulnerableSigVault.sol` (fonction `withdraw`)

**Description**
Le contrat accepte un retrait si la signature est valide. Le message signé ne
contient que le destinataire et le montant : ni nonce, ni expiration, ni
information sur le contrat ou la chaîne. Une même signature est donc
réutilisable indéfiniment.

**Sévérité** : High

**Impact**
Une seule autorisation de 1 ether permet de vider tout le vault
(10 ether dans le test) en rejouant la signature.

**Cause racine**
Absence de mécanisme d'unicité (nonce), de validité temporelle (deadline)
et de séparation de domaine (chainId, adresse du contrat).

**Preuve**
- Test : `test/exploits/SignatureReplay.t.sol` (`testSignatureReplayDrainsVault`)
- Sortie : `audit/evidence/signature-replay-exploit.txt`
- Résultat : vault à 0 ether, bénéficiaire à 10 ether.

**Correctif** (`src/fixed/FixedSigVault.sol`)
1. Nonce incrémenté à chaque retrait, inclus dans le message signé.
2. Date d'expiration (`deadline`) vérifiée.
3. Signature structurée EIP-712 (domaine : nom, version, chainId, adresse du contrat).

**Validation**
`test/fixed/SignatureReplayFixed.t.sol` :
- `testLegitWithdrawWorks` : un retrait légitime fonctionne.
- `testReplayIsBlocked` : la même signature est refusée la deuxième fois.
- `testExpiredSignatureIsRejected` : une signature expirée est refusée.
- `testSignatureCannotBeUsedOnAnotherContract` : une signature ne vaut que pour son contrat.

**Limites résiduelles**
Le nonce est global : les signatures doivent être utilisées dans l'ordre.
Une clé de signature compromise reste un risque total. Il faudrait aussi
prévoir un mécanisme de révocation ou de rotation de la clé.


---

## V-05 : Front-running / MEV

**Contrat concerné** : `src/vulnerable/VulnerableRewardPuzzle.sol` (fonction `claim`)

**Description**
La solution est transmise en clair dans la transaction. Tant que la transaction
est en attente, n'importe qui peut lire la solution, la réutiliser et faire
inclure sa propre transaction avant celle de l'utilisateur légitime
(en payant plus de gas).

**Sévérité** : Medium

**Impact**
L'attaquant récupère la récompense (10 ether dans le test) à la place de
l'utilisateur honnête, qui voit sa transaction échouer.

**Cause racine**
Le résultat dépend de l'ordre des transactions, et les données sensibles
sont publiques avant l'inclusion dans un bloc.

**Preuve**
- Test : `test/exploits/FrontRunning.t.sol` (`testFrontRunnerStealsReward`)
- Sortie : `audit/evidence/front-running-exploit.txt`
- Résultat : attaquant à 10 ether, Alice à 0.

**Correctif** (`src/fixed/FixedRewardPuzzle.sol`)
Schéma commit-reveal : engagement lié à l'adresse (`msg.sender`), solution et
sel secret, puis révélation au moins un bloc plus tard.

**Validation**
`test/fixed/FrontRunningFixed.t.sol` :
- `testHonestUserWins` : l'utilisateur honnête gagne.
- `testFrontRunnerCannotStealReveal` : la révélation sans engagement ou dans
  le même bloc est refusée.

**Limites résiduelles**
Le commit-reveal ne protège pas contre un validateur qui retarde ou censure
la transaction. Si la solution est faible, elle peut être devinée à partir
de `solutionHash` public (attaque par dictionnaire). Pour les échanges de
tokens, il faut d'autres défenses (limite de slippage, mempool privé).


---

## V-06 : Denial of Service (échec d'appel externe)

**Contrat concerné** : `src/vulnerable/VulnerableAuction.sol` (fonction `bid`)

**Description**
Chaque nouvelle offre déclenche le remboursement immédiat de l'ancien meilleur
enchérisseur par un appel externe, avec `require` sur son succès. Si l'ancien
enchérisseur est un contrat qui refuse l'ETH, le remboursement échoue et la
nouvelle offre est annulée.

**Sévérité** : Medium

**Impact**
Un attaquant bloque définitivement l'enchère et la remporte avec une offre
inférieure à celles des autres participants (2 ether contre 3 ether dans le test).

**Cause racine**
Dépendance du fonctionnement du contrat au succès d'un appel externe vers
une adresse contrôlée par un tiers (remboursement « push »).

**Preuve**
- Test : `test/exploits/DoS.t.sol` (`testAuctionIsBlocked`)
- Sortie : `audit/evidence/dos-exploit.txt`
- Résultat : l'offre de 3 ether est rejetée, l'attaquant reste gagnant à 2 ether.

**Correctif** (`src/fixed/FixedAuction.sol`)
Modèle « pull payment » : les remboursements sont enregistrés dans
`pendingReturns` et chaque utilisateur les retire lui-même avec `withdraw()`.

**Validation**
`test/fixed/DoSFixed.t.sol` :
- `testAuctionContinuesDespiteAttacker` : l'enchère continue malgré l'attaquant.
- `testOutbidUserCanWithdraw` : un enchérisseur dépassé récupère ses fonds.

**Limites résiduelles**
L'attaquant ne peut plus bloquer les autres, mais ses propres fonds restent
bloqués s'il refuse de les retirer. Les boucles non bornées sur de grands
tableaux sont une autre forme de DoS (limite de gas) qu'il faudrait traiter
séparément.


---

## Analyse statique (Slither)

**Commandes**
- `slither . --filter-paths "lib|test|src/fixed"` (sortie : `audit/slither-vulnerable.txt`)
- `slither . --filter-paths "lib|test|src/vulnerable"` (sortie : `audit/slither-fixed.txt`)

### Classification des résultats (contrats vulnérables)

| Détecteur Slither | Contrat | Classement | Justification |
|---|---|---|---|
| reentrancy-eth | VulnerableVault | Faille confirmée (V-01) | Exploitée par le test de reentrancy |
| tx-origin | VulnerableWallet | Faille confirmée (V-03) | Exploitée par le test d'hameçonnage |
| (à compléter) | ... | Faux positif | (raison) |

### Failles prouvées mais non détectées par Slither

| Faille | Contrat | Pourquoi Slither ne la voit pas |
|---|---|---|
| V-02 Access Control | VulnerableTreasury | Absence de vérification : il n'y a pas de schéma syntaxique à repérer |
| V-04 Signature Replay | VulnerableSigVault | Erreur de conception du message signé |
| V-05 Front-running | VulnerableRewardPuzzle | Dépend de l'ordre des transactions, hors du code |
| V-06 Denial of Service | VulnerableAuction | Dépend du comportement d'un contrat tiers |

### Résultat sur les contrats corrigés
(Décrivez ce que Slither signale encore sur `src/fixed/` et pourquoi
c'est acceptable ou non.)

### Limites de l'analyse statique
Slither ne remplace ni les tests d'exploitation, ni le fuzzing, ni un audit
manuel. Il produit des faux positifs et manque les failles de logique.


---

## Fuzzing et invariants (module M5)

**Configuration** (`foundry.toml`) : 1000 essais de fuzzing, 256 séries
d'invariants de profondeur 50.

### Fuzzing

| Test | Propriété vérifiée |
|---|---|
| `testFuzz_DepositThenWithdraw` | Pour tout montant, dépôt puis retrait rend exactement la somme |
| `testFuzz_CannotWithdrawMoreThanDeposited` | Retirer plus que le dépôt échoue toujours |
| `testFuzz_OnlyOwnerCanSetFee` | Aucune adresse tierce ne modifie les frais |
| `testFuzz_OnlyOwnerCanTransferOwnership` | Aucune adresse tierce ne prend la propriété |

### Invariants (`FixedVault`)

| Invariant | Signification |
|---|---|
| `invariant_BalanceMatchesHistory` | ETH détenu = total déposé - total retiré |
| `invariant_VaultIsSolvent` | ETH détenu = somme des soldes enregistrés |

**Preuves** : `audit/evidence/fuzzing.txt`, `audit/evidence/invariants.txt`.

**Limites**
Le fuzzing explore un grand nombre de cas sans prouver l'absence de faille.
Les invariants testés se limitent au vault ; les autres contrats corrigés
pourraient recevoir les leurs (par exemple, pour l'enchère : somme des
remboursements en attente + meilleure offre = ETH détenu).