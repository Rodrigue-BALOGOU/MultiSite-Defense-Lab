# MultiSite-Defense-Lab

Lab d'entreprise virtualisé sur deux sites : construit, supervisé, attaqué puis défendu. Projet personnel d'apprentissage en administration systèmes et détection d'incidents, qui prolonge mon premier lab, SecureTech.

## Entreprise fictive

Entreprise de vente de noix d'anacarde (cajou), avec deux sites reliés par VPN :

- **Siège** : direction, finance, commercial, RH, administration IT.
- **Site secondaire** : entrepôt et unité de transformation. Il est moins protégé, d'où un contrôleur de domaine en lecture seule (RODC).

Le réseau est segmenté par politique (sensibilité des données, rôle, niveau de confiance, exposition) avec une matrice de flux en moindre privilège.

## Compétences visées

- **Réseau et pare-feu** : OPNsense sur deux sites, VPN site-à-site, DHCP,segmentation et règles de filtrage
- **Active Directory** : 2 DC, RODC, GPO, DNS
- **Exploitation** : PowerShell, GLPI, sauvegarde et restauration (Veeam)
- **Linux** : Debian en profondeur, services, durcissement
- **Supervision** : Zabbix, Prometheus, Grafana
- **Détection** : Wazuh, Suricata, attaques contrôlées avec Kali, rapports d'incident
- **Dépannage** : pannes provoquées volontairement, diagnostic et réparation documentés

## Technologies

OPNsense · Windows Server 2022 · Active Directory · Debian · Zabbix · Prometheus · Grafana · Wazuh · Suricata · Kali Linux · VMware Workstation

## Avancement

- [ ] 01 Réseau et pare-feu (plan d'adressage, VPN)
- [ ] 02 Active Directory multi-site
- [ ] 03 Automatisation PowerShell, GLPI, sauvegarde
- [ ] 04 Linux
- [ ] 05 Supervision
- [ ] 06 Détection et rapports d'incident

Les fiches détaillées et les captures d'écran sont dans les dossiers du dépôt.

