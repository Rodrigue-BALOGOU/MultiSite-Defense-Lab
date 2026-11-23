# Panne : pair WireGuard absent et clé publique incomplète

**Date :** 2026-11-19 · **Phase :** 01 Réseau, VPN site-à-site

## Symptôme
Sur OPN-SITE1, `ping 10.0.1.2` répond « Network is unreachable ». `wg show` affiche l'interface `wg0` (clé publique, port d'écoute) mais **aucun bloc `peer`**.

## Diagnostic
1. `wg show` sans pair : le pare-feu ne connaît aucun correspondant.
2. `netstat -rn | grep 10.0.1` ne montre aucune route vers le tunnel : les Allowed IPs, qui créent les routes, n'étaient pas appliquées.
3. À l'enregistrement du pair, un message « please specify a valid network segment IP address » était apparu sur le champ Allowed IPs.
4. La clé publique saisie dans le pair était tronquée : il manquait ses quatre premiers caractères.
5. WireGuard n'avait pas encore été activé (onglet General) sur OPN-SITE1.

## Causes
- Le pair n'a pas été enregistré à cause d'une saisie invalide dans les Allowed IPs (texte restant dans le champ de saisie).
- La clé publique collée était incomplète. WireGuard ne signale aucune erreur dans ce cas : il ignore simplement l'expéditeur.
- WireGuard n'était pas activé.

## Correction
1. Allowed IPs saisies **une par une** : taper l'adresse, valider avec Entrée, vérifier qu'il ne reste aucun texte dans le champ.
2. Clé publique copiée avec le bouton de copie de l'interface, jamais retapée.
3. « Enable WireGuard » coché, `Save` puis `Apply`, sur les deux pare-feux.

## Vérification
`wg show` affiche le pair (clé, endpoint, allowed ips), puis un « latest handshake ». `netstat -rn | grep 10.0.1` montre la route sur `wg0`.

## Leçon
- Une clé est un texte de 44 caractères qui finit par `=` : toute différence casse le tunnel sans message d'erreur.
- Pour comparer deux clés : `wg show wg0 public-key` sur un pare-feu, et la ligne `peer:` de l'autre.
- `wg show` sans pair se lit comme « enregistrement raté » : on vérifie la liste des pairs dans l'interface.

## Preuves
- [ ] `screenshots/01-reseau/AAAA-MM-JJ-wg-show-sans-pair.png`
- [ ] `screenshots/01-reseau/AAAA-MM-JJ-pair-allowed-ips.png`
