# Plan d'adressage (version temporaire)

Statut : provisoire, à ajuster pendant la construction du lab.
Domaine Active Directory : `mdl.sa`
Convention : `10.<site>.<zone>.0/24`. Le site et la zone se lisent dans l'adresse.

## Réseaux

| Site | Zone | Réseau | Passerelle | VMnet (suggestion) |
|---|---|---|---|---|
| 1 | Serveurs | 10.1.10.0/24 | 10.1.10.1 | VMnet2 |
| 1 | Direction et finance | 10.1.20.0/24 | 10.1.20.1 | VMnet3 |
| 1 | Personnel | 10.1.30.0/24 | 10.1.30.1 | VMnet4 |
| 1 | Administration IT | 10.1.40.0/24 | 10.1.40.1 | VMnet5 |
| 1 | DMZ | 10.1.50.0/24 | 10.1.50.1 | VMnet6 |
| 1 | Supervision et sécurité | 10.1.60.0/24 | 10.1.60.1 | VMnet7 |
| 2 | Serveurs | 10.2.10.0/24 | 10.2.10.1 | VMnet9 |
| 2 | Logistique | 10.2.80.0/24 | 10.2.80.1 | VMnet10 |
| WAN | Lien entre les pare-feux | 10.0.0.0/29 | OPN-SITE1 .1 / OPN-SITE2 .2 | VMnet11 |
| VPN | Tunnel site-à-site | 10.0.1.0/30 | OPN-SITE1 .1 / OPN-SITE2 .2 | (virtuel) |
| Réservé | Invités Wi-Fi (plus tard) | 10.1.70.0/24 | 10.1.70.1 | non créé |

Chaque zone est un VMnet en mode host-only, avec le DHCP de VMware désactivé. VMnet8 (NAT) sert seulement aux mises à jour des machines.

## Règles de numérotation

- `.1` : passerelle (pare-feu OPNsense)
- `.2` à `.9` : équipements réseau
- `.10` à `.99` : serveurs et machines à adresse fixe
- `.100` à `.200` : plage DHCP des postes utilisateurs

## Adresses fixes

| Machine | Rôle | Adresse |
|---|---|---|
| OPN-SITE1 | Pare-feu et routeur, site 1 | 10.1.x.1 (une par zone), WAN 10.0.0.1 |
| OPN-SITE2 | Pare-feu et routeur, site 2 | 10.2.x.1 (une par zone), WAN 10.0.0.2 |
| SRV-DC1 | Contrôleur de domaine | 10.1.10.10 |
| SRV-DC2 | Contrôleur de domaine | 10.1.10.11 |
| FS1 | Serveur de fichiers | 10.1.10.20 |
| VEEAM1 | Sauvegarde | 10.1.10.30 |
| ADM-PC | Poste d'administration IT | 10.1.40.10 |
| WEB1 | Serveur web (DMZ) | 10.1.50.10 |
| ZBX1 | Zabbix | 10.1.60.10 |
| WZH1 | Wazuh | 10.1.60.11 |
| GLPI1 | GLPI | 10.1.60.12 |
| SRV-RODC1 | Contrôleur de domaine en lecture seule | 10.2.10.10 |
| KALI | Machine d'attaque (sur le WAN) | 10.0.0.3 |

## DHCP et DNS

- DHCP : assuré par OPNsense dans chaque zone utilisateur (plage `.100` à `.200`).
- DNS des clients du site 1 : 10.1.10.10, puis 10.1.10.11.
- DNS des clients du site 2 : 10.2.10.10 (RODC), puis 10.1.10.10.

## Points à vérifier

- Nombre de cartes réseau par VM dans ta version de VMware Workstation : OPN-SITE1 en demande une par zone (6), plus le WAN et le NAT, soit environ 8.
- Les zones Direction/finance, Personnel et IT n'auront chacune qu'une petite VM cliente pour économiser la RAM.
- Les règles de filtrage entre zones sont à définir dans une matrice de flux séparée.
