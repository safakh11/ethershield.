# EtherShield

Laboratoire de sécurité des smart contracts Ethereum : développement,
exploitation contrôlée, audit et correction de six vulnérabilités.
Toutes les expériences se déroulent sur un réseau local (Anvil) avec des
comptes et fonds fictifs.

## Prérequis
- Git Bash (Windows) ou terminal Linux/macOS
- Foundry (`forge`, `anvil`, `cast`)
- Python 3 et Slither (`python -m pip install slither-analyzer`)

## Installation
git clone https://github.com/safakh11/ethershield..git
cd ethershield
forge install
forge build

## Structure
| Dossier | Contenu |
|---|---|
| `src/vulnerable/` | Contrats volontairement vulnérables |
| `src/fixed/` | Contrats corrigés |
| `test/exploits/` | Tests qui reproduisent chaque attaque |
| `test/fixed/` | Tests de protection et fuzzing |
| `test/invariant/` | Invariants |
| `script/` | Script de déploiement et démonstration sur Anvil |
| `audit/` | Rapport, sorties Slither, preuves |
| `docs/` | Notes sur les fondamentaux Ethereum |

## Vulnérabilités étudiées
| ID | Faille | Exploit | Correction |
|---|---|---|---|
| V-01 | Reentrancy | `test/exploits/Reentrancy.t.sol` | `FixedVault` |
| V-02 | Access Control | `test/exploits/AccessControl.t.sol` | `FixedTreasury` |
| V-03 | tx.origin | `test/exploits/TxOrigin.t.sol` | `FixedWallet` |
| V-04 | Signature Replay | `test/exploits/SignatureReplay.t.sol` | `FixedSigVault` |
| V-05 | Front-running / MEV | `test/exploits/FrontRunning.t.sol` | `FixedRewardPuzzle` |
| V-06 | Denial of Service | `test/exploits/DoS.t.sol` | `FixedAuction` |

## Reproduire
Tous les tests : `forge test -vv`

Un test d'exploitation qui passe signifie que l'attaque a réussi sur le
contrat vulnérable ; un test de `test/fixed/` qui passe signifie que la
protection fonctionne.

Démonstration en direct sur Anvil :
1. Terminal 1 : `anvil`
2. Terminal 2 : `forge script script/DemoReentrancy.s.sol --rpc-url http://127.0.0.1:8545 --broadcast -vv`
3. Correction : `forge test --match-contract ReentrancyFixedTest -vv`

Audit : `slither . --filter-paths "lib|test|src/fixed"`

## Rapport
Voir `audit/REPORT.md`.

## Périmètre de sécurité
Contrats et nœuds de laboratoire uniquement. Aucune clé privée réelle,
aucun actif de valeur, aucun contrat tiers.