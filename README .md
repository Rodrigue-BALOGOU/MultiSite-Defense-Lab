# MultiSite-Defense-Lab

Lab d'entreprise virtualisé sur deux sites : construit, supervisé, attaqué puis défendu. Projet personnel d'apprentissage en administration systèmes et détection d'incidents, qui prolonge mon premier lab, SecureTech.

![Architecture générale](architecture/architecture-generale-mdl-sa.png)

## Entreprise fictive

Entreprise de vente de noix d'anacarde (cajou), avec deux sites reliés par un tunnel VPN :

- **Siège** : direction, finance, commercial, RH, administration IT.
- **Entrepôt et transformation** : site moins protégé, d'où un contrôleur de domaine en lecture seule (RODC).

Le réseau est segmenté par politique (sensibilité des données, rôle, niveau de confiance, exposition), avec une logique de moindre privilège entre les zones. Domaine Active Directory : `mdl.sa`.

## Avancement

| Phase | Statut | Documentation |
|---|---|---|
| 01 Réseau, pare-feu et VPN | Fait (règles de test à resserrer) | [VPN WireGuard](01-reseau/vpn-wireguard-site-a-site.md), [plan d'adressage](architecture/plan-adressage.md) |
| 02 Active Directory | En cours : domaine, 2 DC, sites, RODC, OU, groupes et 200 utilisateurs en place | [DC1 et DC2](02-active-directory/installation-dc1-dc2.md), [RODC](02-active-directory/rodc-site2.md), [OU, groupes, utilisateurs](02-active-directory/structure-ou-groupes-utilisateurs.md) |
| 03 Automatisation PowerShell, GLPI, sauvegarde | Commencé : scripts AD faits ; GLPI et Veeam prévus | [Scripts](02-active-directory/scripts/) |
| 04 Linux | Prévu | |
| 05 Supervision | Prévu | |
| 06 Détection et rapports d'incident | Prévu | |

## Ce qui est en place

- Deux pare-feux **OPNsense** (un par site), avec une zone par segment et des règles par interface.
- Un tunnel **WireGuard** entre les sites ; l'interface du pare-feu distant est administrée depuis la zone Admin IT du siège à travers le tunnel.
- Un domaine **Active Directory** `mdl.sa` avec deux contrôleurs répliqués au siège, un DNS croisé, une zone inverse.
- Des **sites AD**, des sous-réseaux et un lien de sites qui représente le tunnel.
- Un **RODC** à l'entrepôt, atteint à travers le tunnel, avec des flux AD ouverts par alias.
- Une structure de parc créée **par scripts PowerShell** : OU, groupes de sécurité par service (méthode AGDLP) et 200 utilisateurs fictifs.

## Technologies

| Technologie | Statut |
|---|---|
| VMware Workstation, OPNsense, WireGuard | En place |
| Windows Server 2022, Active Directory, DNS | En place |
| PowerShell (scripts Active Directory) | En place |
| GLPI, Veeam | Prévu |
| Debian, Nginx | Prévu |
| Zabbix, Prometheus, Grafana | Prévu |
| Wazuh, Suricata, Kali Linux | Prévu |

## Démarche

- Le but est d'acquérir de vraies compétences : je provoque volontairement des pannes réalistes d'entreprise, puis je diagnostique et je répare.
- Les pannes rencontrées sont consignées dans le [journal des pannes](pannes/README.md).
- Chaque étape a sa fiche, ses captures d'écran (dossier `screenshots/`) et, à terme, un court tutoriel vidéo.

## Compétences visées

Réseau et pare-feu, VPN, Active Directory, PowerShell, Linux, supervision, détection d'incidents, sauvegarde et restauration, dépannage.

## Avertissement

Environnement de lab isolé. Aucune donnée réelle. Les attaques seront réalisées uniquement contre ce lab.
