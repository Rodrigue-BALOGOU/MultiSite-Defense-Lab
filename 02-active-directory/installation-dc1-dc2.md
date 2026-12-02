# Active Directory : domaine `mdl.sa`, DC1 et DC2

**Statut au 2026-12-02 :** domaine créé, deux contrôleurs de domaine répliqués, DNS croisés configurés, sites AD, sous-réseaux et lien de sites en place. Il reste le RODC du site 2.
**Objectif :** disposer d'un annuaire redondant au siège (deux contrôleurs), base du futur RODC de l'entrepôt.

> Vérifie les noms de machines et les captures avant de publier.

## 1. Machines

| Machine | Rôle | Système | Adresse | Réseau |
|---|---|---|---|---|
| SRV-DC1 | Premier contrôleur de domaine, DNS, rôles FSMO | Windows Server 2022 | 10.1.10.10/24 | SERVEURS, site 1 |
| SRV-DC2 | Second contrôleur de domaine, DNS | Windows Server 2022 **Server Core** (sans interface) | 10.1.10.11/24 | SERVEURS, site 1 |

- Passerelle des deux : `10.1.10.1` (OPN-SITE1).
- Domaine : `mdl.sa`, nom NetBIOS `MDL`.
- **Licence :** version d'évaluation Microsoft pour le lab (vérifiable avec `slmgr /dlv`). En production : licences serveur par cœur plus CALs.
- DC1 et DC2 sont dans le même réseau : aucune règle de pare-feu n'est nécessaire entre eux.

## 2. Déroulé

### 2.1 Préparer DC1
Nom de la machine, adresse fixe, DNS pointant sur lui-même, snapshot avant la promotion.

### 2.2 Créer le domaine
```powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Install-ADDSForest -DomainName "mdl.sa" -DomainNetbiosName "MDL" -InstallDns
```
Vérifications : `Get-ADDomain` (domaine `mdl`, `SRV-DC1.mdl.sa` porte les rôles PDCEmulator et RIDMaster, aucun RODC listé), `dcdiag /q` sans erreur, `nslookup mdl.sa 10.1.10.10` répond.

### 2.3 Zone de recherche inversée
Observation : `nslookup` affichait « DNS request timed out » avant la réponse, parce que la zone inverse n'existait pas (le serveur cherchait le nom de `10.1.10.10`). Zone créée pour `10.1.10.0/24` avec le PTR de DC1.

### 2.4 Préparer DC2 (avant la promotion)
```powershell
hostname
ping 10.1.10.10
Resolve-DnsName mdl.sa
Test-NetConnection 10.1.10.10 -Port 389
```
Résultats : `SRV-DC2`, ping de DC1 sans perte, `mdl.sa` résolu en `10.1.10.10` (DC2 trouve le domaine via le DNS de DC1).

### 2.5 Promouvoir DC2
```powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Install-ADDSDomainController -DomainName "mdl.sa" -InstallDns -Credential (Get-Credential)
```
Compte saisi : `MDL\Administrateur`. Le mot de passe DSRM (restauration) est stocké dans un gestionnaire de mots de passe.

### 2.6 Vérifications après promotion
```powershell
Get-ADDomainController -Filter * | Select Name, IPv4Address, Site
repadmin /replsummary
net share
```
Résultats :
- `SRV-DC1` et `SRV-DC2` listés, dans `Default-First-Site-Name`.
- Réplication : **0 échec sur 5**, dans les deux sens.
- `SYSVOL` et `NETLOGON` présents sur DC2.

### 2.7 DNS croisés (2026-11-30)
Principe : chaque contrôleur interroge d'abord son partenaire, puis lui-même.

```powershell
Get-NetAdapter
Get-DnsClientServerAddress -AddressFamily IPv4
# Sur SRV-DC1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet0" -ServerAddresses 10.1.10.11,10.1.10.10
# Sur SRV-DC2
Set-DnsClientServerAddress -InterfaceAlias "Ethernet0" -ServerAddresses 10.1.10.10,10.1.10.11
```

Résultats :
- **SRV-DC1** : avant, `{127.0.0.1}` seul (réglé par la promotion). Après : `{10.1.10.11, 10.1.10.10}`.
- **SRV-DC2** : `{10.1.10.10, 10.1.10.11, 127.0.0.1}` (la boucle locale en troisième position).
- `Resolve-DnsName SRV-DC1` depuis DC2 renvoie `10.1.10.10` ; `Resolve-DnsName SRV-DC2` depuis DC1 renvoie `10.1.10.11`.
- `dcdiag /test:dns /q` sans sortie sur les deux contrôleurs (aucun échec).

Remarque : les noms des machines virtuelles dans VMware (`SRV-DC01`, `SRV02-AD`) diffèrent des noms d'hôte Windows (`SRV-DC1`, `SRV-DC2`). Les harmoniser, ou noter la correspondance, facilite la documentation.

### 2.8 Sites AD, sous-réseaux et lien de sites (2026-12-02)
Objectif : décrire la vraie topologie dans l'annuaire, pour que les postes trouvent le contrôleur le plus proche et que la réplication entre bâtiments soit réglée.

```powershell
Get-ADReplicationSite "Default-First-Site-Name" | Rename-ADObject -NewName "SITE1-SIEGE"
New-ADReplicationSite -Name "SITE2-ENTREPOT"
New-ADReplicationSubnet -Name "10.1.0.0/16" -Site "SITE1-SIEGE" -Location "Siège"
# Sous-réseau 10.2.0.0/16 rattaché à SITE2-ENTREPOT : créé dans l'interface graphique (dssite.msc)
New-ADReplicationSiteLink -Name "LIEN-SIEGE-ENTREPOT" -SitesIncluded "SITE1-SIEGE","SITE2-ENTREPOT" -Cost 100 -ReplicationFrequencyInMinutes 15 -InterSiteTransportProtocol IP
```

Résultats (console « Sites et services Active Directory ») :
- Sites : `SITE1-SIEGE` (avec les serveurs) et `SITE2-ENTREPOT` (vide pour l'instant).
- Sous-réseaux : `10.1.0.0/16` et `10.2.0.0/16`, chacun rattaché à son site.
- Liens de sites : `LIEN-SIEGE-ENTREPOT` (coût 100, intervalle 15 minutes) et `DEFAULTIPSITELINK` (coût 100, intervalle 180).

Remarques :
- Le sous-réseau a été créé une fois en ligne de commande et une fois en interface graphique : le résultat est le même objet dans l'annuaire.
- Intervalle de 15 minutes choisi pour accélérer les tests du lab. En entreprise, il dépend de la bande passante du lien.
- Le lien de sites représente le tunnel WireGuard.
- À vérifier : `DEFAULTIPSITELINK` ne doit pas relier les deux sites en même temps que le lien créé (`Get-ADReplicationSiteLink -Filter * | Select Name, SitesIncluded`).

## 3. Notions à retenir

**Zone directe et zone inverse**
- Directe (`mdl.sa`) : du nom vers l'adresse (enregistrement A).
- Inverse : de l'adresse vers le nom (enregistrement PTR). Le nom de la zone est le réseau **retourné** plus `.in-addr.arpa` : `10.1.10.0/24` donne `10.1.10.in-addr.arpa`, `10.1.40.0/24` donne `40.1.10.in-addr.arpa`, `10.2.80.0/24` donne `80.2.10.in-addr.arpa`. Dans la zone, seul le dernier nombre de l'adresse sert de nom d'enregistrement.

**DNS préféré et auxiliaire**
- La machine interroge toujours le préféré. L'auxiliaire n'est utilisé que si le préféré ne répond pas du tout (redondance, pas partage de charge).
- Pour deux contrôleurs, chacun interroge d'abord son partenaire, puis lui-même.
- Ne jamais mettre un DNS public en auxiliaire sur une machine du domaine.

**Pourquoi `-Credential` pour DC2**
La première promotion créait un domaine : aucun droit à prouver. DC2 rejoint un domaine existant et recevra une copie de tous les comptes : le domaine exige un compte membre de Domain Admins. Le compte local de DC2 n'existe pas dans l'annuaire.

**Sites, sous-réseaux et liens de sites**
- Un site est un emplacement physique, un groupe de réseaux bien connectés.
- Un sous-réseau AD rattache une plage d'adresses à un site : l'annuaire place une machine d'après son adresse IP.
- Un lien de sites dit que deux sites peuvent échanger, avec un coût et un intervalle de réplication. Sans lien, un site est isolé.
- À l'intérieur d'un site, la réplication est rapide ; entre sites, elle suit l'intervalle du lien.

**Snapshots**
Une fois la réplication en route, ne pas restaurer le snapshot d'un seul contrôleur sans restaurer l'autre.

## 4. À faire (points ouverts)

- [x] **DNS croisés** : DC1 préféré `10.1.10.11`, auxiliaire `10.1.10.10` ; DC2 préféré `10.1.10.10`, auxiliaire `10.1.10.11` (fait le 2026-11-30, voir 2.7).
- [x] Sites AD : `SITE1-SIEGE`, `SITE2-ENTREPOT`, sous-réseaux `10.1.0.0/16` et `10.2.0.0/16`, lien `LIEN-SIEGE-ENTREPOT` (fait le 2026-12-02, voir 2.8).
- [ ] RODC1 sur le site 2, à travers le tunnel (règles de pare-feu à écrire).
- [ ] Règles de pare-feu de la zone SERVEURS (DNS, Kerberos, LDAP) pour les autres zones.
- [ ] Mettre à jour `plan-adressage.md` et les schémas avec les noms `SRV-DC1` et `SRV-DC2`.

## 5. Captures (dossier `screenshots/02-active-directory/`)

- [ ] Paramètres VMware de SRV-DC1 et de SRV-DC2 (VMnet de la zone SERVEURS visible)
- [ ] `Get-ADDomain`
- [ ] `dcdiag /q`
- [ ] Console DNS avec la zone `mdl.sa` et la zone inverse
- [ ] Résolution de `mdl.sa` depuis DC2 et test du port 389
- [ ] `Get-ADDomainController` avec les deux contrôleurs
- [ ] `repadmin /replsummary` avec 0 échec
- [ ] `net share` sur DC2 (SYSVOL et NETLOGON)
- [ ] `Get-DnsClientServerAddress` des deux contrôleurs, `Resolve-DnsName` croisés et `dcdiag /test:dns /q`
- [ ] Console « Sites et services Active Directory » : sites, sous-réseaux et liens de sites
