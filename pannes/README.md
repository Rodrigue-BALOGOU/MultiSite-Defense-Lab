# Journal des pannes

Une ligne par panne rencontrée dans le lab. Les fiches détaillées sont liées ; les autres sont à rédiger.

| Date | Panne | Cause | Fiche |
|---|---|---|---|
| 2026-11-12 | Ping vers la passerelle OPNsense sans réponse depuis la zone Admin | Aucune règle de pass sur la nouvelle interface | à rédiger |
| 2026-11-12 | Interface web inaccessible alors que le ping marche | Règle avec un port **source** renseigné au lieu de `any` | à rédiger |
| 2026-11-12 | Accès web perdu après le passage en HTTPS | Règle sur le port 80 alors que l'interface écoute en 443 | à rédiger |
| 2026-11-16 | Connexion `installer` refusée sur l'ISO OPNsense | Mot de passe / mode de l'ISO ; contournement par `root` | à rédiger |
| 2026-11-16 | Ping entre les deux pare-feux sans réponse | Règle ICMP manquante sur le pare-feu qui reçoit | à rédiger |
| 2026-11-19 | Paquets WireGuard bloqués, aucun handshake | Port erroné dans la règle de la liaison | [fiche](2026-11-19-port-wireguard-bloque-liaison.md) |
| 2026-11-19 | `wg show` sans pair, « Network is unreachable » | Pair non enregistré, clé publique incomplète, WireGuard non activé | [fiche](2026-11-19-pair-wireguard-absent-cle-incomplete.md) |
| 2026-11-20 | Page web du pare-feu 2 inaccessible (blocage sur le port 80) | `http://` utilisé au lieu de `https://` | à rédiger |
| 2026-11-23 | Page web du pare-feu 2 inaccessible malgré le tunnel et les règles | Route statique en blackhole : la réponse est jetée | [fiche](2026-11-23-route-blackhole-retour-bloque.md) |
| 2026-12-03 | Tests de DC1 vers le RODC en échec avant la promotion | Le RODC n'écoute pas encore (pas de rôle, pare-feu Windows) alors que les pare-feux laissent passer | à rédiger |
| 2026-12-03 | Ping de DC2 vers le RODC bloqué (« Default deny », ICMP) | L'alias de ports ne couvre pas l'ICMP | à rédiger |
