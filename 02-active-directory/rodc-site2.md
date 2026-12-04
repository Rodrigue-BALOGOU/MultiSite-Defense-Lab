# RODC du site 2 : SRV-RODC1

**Statut au 2026-12-03 :** RODC promu dans `SITE2-ENTREPOT` à travers le tunnel WireGuard, flux AD ouverts dans les deux sens. La politique de mots de passe et les tests tunnel coupé restent à faire.
**Objectif :** placer à l'entrepôt un contrôleur de domaine **en lecture seule**, adapté à un site moins protégé physiquement.

> Les résultats des vérifications de la section 5 sont à compléter avec tes captures avant de publier.

## 1. Pourquoi un RODC

- Copie de l'annuaire **en lecture seule** : les modifications passent par un contrôleur normal (SRV-DC1 ou SRV-DC2) et se répliquent vers lui.
- Ne stocke que les mots de passe des comptes explicitement autorisés (politique de réplication des mots de passe). Si le serveur est volé ou compromis, seuls les comptes mis en cache sont exposés.
- Une authentification d'un compte non mis en cache est transmise au siège **à travers le tunnel**. Tunnel coupé : seuls les comptes en cache peuvent se connecter.

## 2. Machine

| Machine | Rôle | Système | Adresse | Réseau |
|---|---|---|---|---|
| SRV-RODC1 | Contrôleur de domaine en lecture seule, DNS | Windows Server 2022 Server Core | 10.2.10.10/24 | SERVEURS, site 2 |

- Passerelle : `10.2.10.1` (OPN-SITE2).
- DNS : `10.1.10.10` puis `10.1.10.11` (les contrôleurs du siège, à travers le tunnel).
- Site AD : `SITE2-ENTREPOT` (son adresse tombe dans le sous-réseau `10.2.0.0/16`).

## 3. Flux de pare-feu

Principe : une règle à l'entrée de chaque pare-feu traversé. Chaque sens traverse deux pare-feux, donc quatre règles. La sortie n'est jamais filtrée et les réponses reviennent grâce à la mémoire des connexions.

**Alias (sur les deux pare-feux)**

| Alias | Type | Contenu |
|---|---|---|
| `RODC` | Host | 10.2.10.10 |
| `DCS` | Host | 10.1.10.10, 10.1.10.11 |
| `AD_PORTS` | Port | 53, 88, 123, 135, 389, 445, 464, 636, 3268, 3269, 49152:65535 |

> Liste de ports à confirmer avec la documentation Microsoft sur les ports Active Directory, et à comparer avec ton alias réel.

**Règles**

| N° | Pare-feu | Interface d'entrée | Source | Destination | Ports |
|---|---|---|---|---|---|
| 1 | OPN-SITE2 | SERVEURS | RODC | DCS | AD_PORTS |
| 2 | OPN-SITE1 | WireGuard | RODC | DCS | AD_PORTS |
| 3 | OPN-SITE1 | SERVEURS | DCS | RODC | AD_PORTS |
| 4 | OPN-SITE2 | WireGuard | DCS | RODC | AD_PORTS |

Le Live View des deux pare-feux montre les lignes en vert avec les étiquettes de ces règles.

**Observations**
- Le ping de DC2 vers le RODC est bloqué (« Default deny », ICMP) : l'ICMP n'est pas un port et n'est donc pas couvert par l'alias. Choix : ne pas l'ouvrir, ou ajouter une règle ICMP source `DCS`, destination `RODC`.
- Avant la promotion, les tests de DC1 vers le RODC échouaient alors que les pare-feux laissaient passer : le RODC n'était pas encore contrôleur de domaine et son propre pare-feu Windows fermait les ports.

## 4. Promotion

```powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Install-ADDSDomainController -DomainName "mdl.sa" -ReadOnlyReplica -SiteName "SITE2-ENTREPOT" -InstallDns -ReplicationSourceDC "SRV-DC1.mdl.sa" -Credential (Get-Credential)
```

| Option | Rôle |
|---|---|
| `-ReadOnlyReplica` | Le contrôleur est en lecture seule |
| `-SiteName` | Il est rangé directement dans le bon site |
| `-InstallDns` | DNS en lecture seule |
| `-ReplicationSourceDC` | Source de la copie : SRV-DC1, à travers le tunnel |
| `-Credential` | Compte administrateur du domaine (`MDL\Administrateur`) |

Le mot de passe DSRM est stocké dans un gestionnaire de mots de passe.

## 5. Vérifications

```powershell
Get-ADDomainController -Filter * | Select Name, Site, IsReadOnly
repadmin /replsummary
Get-ADDomain | Select ReadOnlyReplicaDirectoryServers
nltest /dsgetsite          # sur le RODC : SITE2-ENTREPOT
net share                  # sur le RODC : SYSVOL et NETLOGON
Test-NetConnection 10.2.10.10 -Port 389   # depuis DC1, après promotion
```

À contrôler :
- [ ] `SRV-RODC1` dans `SITE2-ENTREPOT` avec `IsReadOnly = True`
- [ ] Réplication sans échec
- [ ] `ReadOnlyReplicaDirectoryServers` contient `SRV-RODC1` (il était vide avant)
- [ ] `nltest /dsgetsite` répond `SITE2-ENTREPOT`
- [ ] Tests de DC1 vers le RODC réussis sur 389, 88, 445

## 6. Notions à retenir

**Politique de réplication des mots de passe**
- Groupe « Allowed RODC Password Replication Group » : comptes dont le mot de passe peut être mis en cache (vide par défaut).
- Groupe « Denied RODC Password Replication Group » : comptes jamais mis en cache (administrateurs, par exemple). Un refus l'emporte sur une autorisation.
- Un mot de passe n'est mis en cache qu'après une connexion réussie d'un compte autorisé, ou par préchargement.

**Pare-feu**
- Une règle se place à l'entrée du pare-feu par laquelle le paquet arrive.
- Un alias regroupe plusieurs adresses ou ports : une règle couvre alors plusieurs machines ou services.
- Les règles sur l'interface WireGuard contrôlent le **contenu** du tunnel ; la règle UDP 51820 de la liaison contrôle l'**enveloppe**.

## 7. À faire

- [ ] Régler la politique de mots de passe : groupe `GG-LOGISTIQUE` autorisé, comptes sensibles refusés.
- [ ] Créer les OU, groupes et utilisateurs.
- [ ] Rattacher un poste du site 2 et tester la connexion, tunnel monté puis **tunnel coupé** (vidéo).
- [ ] Décider du ping (ICMP) entre DC et RODC.
- [ ] Resserrer les règles de test restantes.

## 8. Captures (dossier `screenshots/02-active-directory/`)

- [ ] Paramètres VMware de SRV-RODC1 (VMnet de SERVEURS site 2)
- [ ] Alias sur les deux pare-feux
- [ ] Règles sur les quatre points (alias visibles)
- [ ] Live View des deux pare-feux, lignes vertes
- [ ] Ligne rouge ICMP (observation)
- [ ] `Get-ADDomainController` avec `IsReadOnly`
- [ ] `nltest /dsgetsite` sur le RODC
