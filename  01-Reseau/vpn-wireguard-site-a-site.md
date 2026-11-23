# VPN site-à-site WireGuard entre OPN-SITE1 et OPN-SITE2

**Statut :** fonctionnel. Accès à l'interface web d'OPN-SITE2 depuis le PC admin du site 1 validé le 2026-11-23.
**Objectif :** relier les deux sites par un tunnel chiffré, sans NAT entre les réseaux privés, afin d'administrer OPN-SITE2 depuis la zone Administration IT du siège.

> Avant de publier, vérifie que les tableaux ci-dessous correspondent bien à tes règles et à tes réglages réels.

![Trajet d'un paquet à travers le tunnel](../architecture/trajet-paquet-tunnel-regles.png)

## 1. Les trois couches

| Couche | Rôle | Réseau | Adresses |
|---|---|---|---|
| Liaison | La « route » entre les deux pare-feux (VMnet11) | 10.0.0.0/29 | OPN-SITE1 10.0.0.1, OPN-SITE2 10.0.0.2 |
| Tunnel | Convoi chiffré qui roule sur la liaison | 10.0.1.0/30 | OPN-SITE1 10.0.1.1, OPN-SITE2 10.0.1.2 |
| Trafic réel | Les flux entre les machines des deux sites | 10.1.x.x et 10.2.x.x | ex. PC admin 10.1.40.10 vers 10.2.10.1 |

Le tunnel passe par-dessus la liaison, il ne la remplace pas. Entre `10.1.x.x` et `10.2.x.x`, il n'y a pas de NAT : les adresses restent celles d'origine (nécessaire à Active Directory et au DNS).

## 2. Configuration WireGuard

| Paramètre | OPN-SITE1 | OPN-SITE2 |
|---|---|---|
| Instance | `wg-site1` | `wg-site2` |
| Adresse du tunnel | 10.0.1.1/30 | 10.0.1.2/30 |
| Port d'écoute | 51820 | 51820 |
| Pair | `peer-site2` | `peer-site1` |
| Adresse du pair (endpoint) | 10.0.0.2 | 10.0.0.1 |
| Port du pair | 51820 | 51820 |
| Allowed IPs | 10.0.1.2/32, 10.2.0.0/16 | 10.0.1.1/32, 10.1.0.0/16 |
| Keepalive | 25 s | 25 s |

Points clés :
- Chaque pare-feu reçoit la clé publique de **l'autre**. Les clés privées ne quittent jamais leur pare-feu et ne figurent dans aucune capture.
- Les Allowed IPs servent à la fois de **routage** (quelles destinations passent par le tunnel) et de **filtre** (quelles sources sont acceptées). Elles créent les routes automatiquement : aucune route statique n'est nécessaire.
- Un `/16` par site suffit grâce à la convention d'adressage `10.<site>.<zone>.0/24`.

## 3. Règles de pare-feu

| N° | Pare-feu | Interface | Direction | Ce qu'elle laisse passer |
|---|---|---|---|---|
| 1 | OPN-SITE1 | ADMINISTRATION_IT | in | **Contenu** : TCP, 10.1.40.10 vers 10.2.10.1, port 443 |
| 2 | OPN-SITE1 et OPN-SITE2 | LIAISON_SITE | in | **Enveloppe** : UDP, de l'autre pare-feu vers This Firewall, port 51820 |
| 3 | OPN-SITE2 | WireGuard | in | **Contenu déchiffré** : TCP, 10.1.40.10 vers This Firewall, port 443 |

Principe : une règle se place sur l'interface **par laquelle le paquet entre**. La sortie n'est pas filtrée, et la réponse revient grâce à la mémoire des connexions.

- Règle 2 : concerne l'**enveloppe** (adresses 10.0.0.x). Écrite une seule fois par pare-feu.
- Règles 1 et 3 : concernent le **contenu** (adresses des zones). Une paire de règles par flux.

## 4. Flux validé : interface web d'OPN-SITE2 depuis le PC admin

Trajet : PC admin, règle 1 sur OPN-SITE1, route vers `wg0`, chiffrement, liaison avec la règle 2 sur OPN-SITE2, déchiffrement, règle 3 sur l'interface WireGuard, `lighttpd` écoute sur `*:443`. La réponse suit le chemin inverse sans règle supplémentaire. Adresse à ouvrir : `https://10.2.10.1` (avec `https://`).

## 5. Procédure de montage

1. Créer les instances sur chaque pare-feu (clés générées sur place, port 51820, adresse du tunnel).
2. Copier la clé publique de chaque pare-feu avec le bouton de copie (ne pas la retaper).
3. Créer le pair de l'autre côté : clé, endpoint, Allowed IPs, keepalive 25, instance.
4. Activer WireGuard (onglet General) sur les deux pare-feux, puis `Apply`.
5. Ouvrir UDP 51820 sur l'interface de liaison des deux pare-feux.
6. Ajouter les règles de contenu (1 et 3) et vérifier.

## 6. Vérifications

```
wg show                              # handshake récent, octets reçus et envoyés
ping -c3 10.0.1.2                    # depuis OPN-SITE1 : le tunnel répond
route -n get 10.2.10.1               # interface: wg0 (route créée par les Allowed IPs)
route -n get 10.1.40.10              # sur OPN-SITE2 : interface: wg0, sans BLACKHOLE
tcpdump -ni wg0 host 10.1.40.10      # voir les paquets arriver dans le tunnel
pfctl -ss | grep 10.1.40.10          # session créée si le paquet est accepté
```

## 7. À faire (points ouverts)

- [ ] Supprimer les règles de test trop larges (source `any`, ICMP de test) sur les deux pare-feux.
- [ ] Vérifier qu'il ne reste aucune route statique provisoire vers `10.0.0.x`.
- [ ] Resserrer les règles avec la matrice de flux, avec des alias.
- [ ] Monter un second tunnel en IPsec pour comparer.

## 8. Pannes rencontrées

Voir [`../pannes/`](../pannes/README.md) :
- Port WireGuard erroné, paquets bloqués par « Default deny » sur la liaison.
- Pair absent et clé publique incomplète.
- Route statique en blackhole sur OPN-SITE2 : la réponse est jetée.

## 9. Captures (dossier `screenshots/01-reseau/`)

- [ ] `wg show` avec « latest handshake » sur les deux pare-feux (clé privée masquée)
- [ ] Règle UDP 51820 sur la liaison
- [ ] Règles 1 et 3
- [ ] Page de connexion d'OPN-SITE2 ouverte depuis le PC admin
