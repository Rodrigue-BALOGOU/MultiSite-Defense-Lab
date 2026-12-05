# Structure du parc : OU, groupes et utilisateurs

**Statut au 2026-12-04 :** unités d'organisation, groupes globaux et 200 utilisateurs fictifs créés par scripts PowerShell. Les groupes locaux de domaine (DL) viendront avec le serveur de fichiers.
**Objectif :** donner à l'annuaire la structure d'une vraie entreprise, avant de régler la politique de mots de passe du RODC, les GPO et les partages.

> Les vérifications de la section 5 sont à compléter avec tes captures avant de publier. Tous les utilisateurs sont **fictifs** et aucun mot de passe n'est stocké dans le dépôt.

## 1. Structure des OU

```
mdl.sa
├── Domain Controllers       (existante, intacte)
└── MDL
    ├── Utilisateurs
    │   ├── Direction-Finance
    │   ├── Commercial-Export
    │   ├── RH
    │   ├── IT
    │   └── Logistique
    ├── Ordinateurs
    │   ├── Siege
    │   └── Entrepot
    ├── Groupes
    │   ├── DomainLocal
    │   └── GroupeGlobaux
    └── Serveurs
        ├── Fichiers
        ├── Sauvegarde
      
```

Choix de conception :
- Une OU est un dossier d'**administration** (GPO, délégation), pas une protection des données : l'accès aux données se règle avec les groupes.
- Utilisateurs rangés **par service**, ordinateurs **par site** (les GPO du siège et de l'entrepôt pourront différer).
- Commercial-Export et RH sont deux OU séparées (les données RH sont plus sensibles). Au niveau réseau, ils restent dans la même zone « Personnel » : le grain du réseau peut être plus gros que celui de l'annuaire.
- La Logistique reste une seule OU, y compris pour le personnel de production.
- Noms sans accent ni espace, au pluriel, pour que les scripts n'aient pas de surprise.
- Les OU sont protégées contre la suppression accidentelle.
- Les sous-OU `Supervision` et `Web` resteront probablement vides : ces serveurs ne rejoignent en général pas le domaine Windows.

## 2. Groupes : la méthode AGDLP

```
Comptes (A)  →  groupe Global (G) par service  →  groupe Domain Local (DL) par ressource  →  Permission (P)
```

- Un **groupe global (GG)** rassemble les personnes d'un service : `GG-Logistique`.
- Un **groupe local de domaine (DL)** représente une ressource avec un niveau d'accès, par exemple « modification du partage Logistique ». Il sera créé avec le serveur de fichiers.
- Les permissions sont données aux DL, jamais aux personnes : un changement de service revient à déplacer la personne d'un GG à l'autre.
- Exemple déjà prévu pour le RODC : `GG-Logistique` deviendra membre du groupe intégré `Allowed RODC Password Replication Group`.

Groupes créés : `GG-Direction-Finance`, `GG-Commercial-Export`, `GG-RH`, `GG-IT`, `GG-Logistique`, dans `MDL\Groupes\GroupeGlobaux`.

## 3. Utilisateurs

200 comptes fictifs, répartis selon l'activité de l'entreprise (transformation et export de noix de cajou) :

| Service | Comptes |
|---|---|
| Logistique (entrepôt et production) | 120 |
| Commercial-Export | 40 |
| Direction-Finance | 20 |
| RH | 12 |
| IT | 8 |

- Hypothèse de répartition : une entreprise agro-industrielle emploie surtout du personnel de terrain ; la majorité des comptes sont donc à l'entrepôt. Cela justifie le RODC et donne à la politique de mots de passe une vraie échelle.
- Un **compte** n'est pas un **poste** : les 120 employés de la logistique ne disposent pas chacun d'un ordinateur. À préciser quand la zone LOGISTIQUE aura ses postes (la plage DHCP prévoit environ 100 adresses).
- Nom de connexion : première lettre du prénom plus nom, en minuscules, sans accent. Les doublons reçoivent un numéro (`aagbo`, `aagbo2`...) : le fichier de 200 en comporte 9.
- Chaque compte est activé, doit changer son mot de passe à la première connexion, et rejoint le groupe `GG-<Service>`.

## 4. Scripts

Dossier [`scripts/`](scripts/) :

| Script | Rôle |
|---|---|
| `New-OUStructure.ps1` | Crée l'OU racine et toute l'arborescence |
| `New-SecurityGroups.ps1` | Crée les groupes globaux par service |
| `New-ADUsers.ps1` | Crée les utilisateurs depuis un CSV et les place dans leur groupe |
| `users.csv` | Échantillon de 11 personnes pour un premier essai |
| `users-200.csv` | Jeu complet de 200 personnes fictives |

Ordre d'exécution (sur SRV-DC1, en administrateur du domaine) :
```powershell
.\New-OUStructure.ps1 -WhatIf          # simulation, puis sans -WhatIf
.\New-SecurityGroups.ps1 -WhatIf
.\New-ADUsers.ps1 -CsvPath .\users.csv -WhatIf
.\New-ADUsers.ps1 -CsvPath .\users-200.csv
```

Caractéristiques communes :
- **Idempotents** : relançables sans créer de doublons.
- **`-WhatIf`** : simulation avant toute modification.
- Le mot de passe initial est demandé à l'exécution (jamais écrit dans un fichier). Un même mot de passe initial convient à un lab ; en production, il serait différent par compte et remis de manière sécurisée.
- Les scripts sont en ASCII pur pour éviter les caractères abîmés dans PowerShell.

## 5. Vérifications

```powershell
(Get-ADUser -Filter * -SearchBase "OU=Utilisateurs,OU=MDL,DC=mdl,DC=sa").Count    # 200
(Get-ADGroupMember GG-Logistique).Count                                            # 120
Get-ADGroup -Filter * -SearchBase "OU=GG,OU=Groupes,OU=MDL,DC=mdl,DC=sa" | Select Name, GroupScope
```

- [ *] 200 utilisateurs créés
- [ *] Effectifs par OU conformes au tableau de la section 3
- [ *] `GG-Logistique` contient 120 membres
- [* ] Les 5 groupes globaux existent
- [ *] Arborescence visible dans `dsa.msc`

## 6. À faire

- [ ] Régler la politique de mots de passe du RODC : `GG-Logistique` autorisé ; IT, direction et finance refusés.
- [ ] Rattacher un poste du site 2 et tester la connexion, tunnel monté puis coupé.
- [ ] Créer les groupes locaux de domaine (DL) avec le serveur de fichiers.
- [ ] Appliquer des GPO par OU.

## 7. Captures (dossier `screenshots/02-active-directory/`)

- [* ] Arborescence des OU dans `dsa.msc`
- [ *] Résultat de `-WhatIf` puis de l'exécution des scripts
- [* ] Tableau des effectifs par OU
- [ *] Contenu de `GG-Logistique`
