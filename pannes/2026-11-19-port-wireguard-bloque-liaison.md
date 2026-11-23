# Panne : paquets WireGuard bloqués sur la liaison

**Date :** 2026-11-19 · **Phase :** 01 Réseau, VPN site-à-site

## Symptôme
Les deux pare-feux ont WireGuard activé, mais `wg show` n'affiche aucun « latest handshake » et le compteur reçu reste à 0 octet. Le ping vers l'adresse du tunnel `10.0.1.2` ne répond pas.

## Contexte
Liaison `10.0.0.0/29` entre OPN-SITE1 (10.0.0.1) et OPN-SITE2 (10.0.0.2). Clés comparées et validées des deux côtés.

## Diagnostic
1. `wg show` des deux côtés : le pair existe, le trafic envoyé augmente (keepalive), rien n'est reçu.
2. `Firewall > Log Files > Live View` sur le pare-feu qui reçoit : lignes **rouges** en `In` sur l'interface de liaison, UDP de `10.0.0.1` vers `10.0.0.2`, étiquette « Default deny / state violation rule ».
3. Comparaison du journal et de la règle : le port du journal (`51280`) n'était pas celui de la règle et du pair (`51820`).

## Cause
Un numéro de port erroné (deux chiffres inversés) dans la configuration. La règle UDP de la liaison ne correspondait donc pas au trafic réel, et le pare-feu appliquait le blocage par défaut.

## Correction
Port remis à `51820` dans la règle de la liaison et dans le champ « Endpoint port » du pair, identique des deux côtés. `Apply changes`.

## Vérification
Le Live View passe au vert sur le port 51820, `wg show` affiche un « latest handshake » de quelques secondes et des octets reçus.

## Leçon
- Le journal du pare-feu donne l'interface, la source, la destination et le port réels : on écrit la règle d'après lui.
- Le port d'écoute d'un côté doit égaler le port de l'endpoint configuré chez l'autre.
- « Default deny » signifie qu'aucune règle ne correspond, pas qu'il faut supprimer une règle.

## Preuves
- [ ] `screenshots/01-reseau/AAAA-MM-JJ-live-view-default-deny-liaison.png`
- [ ] `screenshots/01-reseau/AAAA-MM-JJ-wg-show-handshake.png`
