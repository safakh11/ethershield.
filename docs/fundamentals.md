# Fondamentaux Ethereum

## EVM (Ethereum Virtual Machine)
Machine virtuelle qui exécute les smart contracts. Chaque nœud l'exécute
de la même façon, ce qui garantit que tout le monde obtient le même résultat.

## Gas
Unité qui mesure le coût de calcul. Chaque opération consomme du gas, payé
en ETH. Il empêche les boucles infinies et rémunère le réseau.

## Storage
Mémoire persistante d'un contrat (ex. le mapping `balances` du Vault).
C'est la partie la plus chère en gas, car elle reste sur la blockchain.

## Événement (event)
Journal émis par un contrat (ex. `Deposited`). Il est lisible hors chaîne
(interfaces, scripts) et moins coûteux que le storage.

## msg.sender
Adresse qui appelle la fonction en cours. Dans `deposit()`, c'est l'utilisateur
dont on crédite le solde.

## payable
Mot-clé qui autorise une fonction à recevoir de l'ETH. Sans lui, un envoi
d'ETH à cette fonction échoue.

## Application au Vault
- `deposit()` est `payable` : elle reçoit l'ETH et met à jour `balances[msg.sender]`.
- `withdraw()` modifie le storage puis envoie l'ETH avec `call`.
- Les événements `Deposited` et `Withdrawn` tracent les opérations.