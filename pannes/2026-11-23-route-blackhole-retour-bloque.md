# Panne : route statique en blackhole, la réponse est jetée

**Date :** 2026-11-23 · **Phase :** 01 Réseau, VPN site-à-site

## Symptôme
Depuis le PC admin (10.1.40.10), `https://10.2.10.1` ne s'ouvre pas. Le tunnel est monté, la règle d'entrée sur OPN-SITE1 est en vert, `lighttpd` écoute sur `*:443` sur OPN-SITE2. Le navigateur retente sans fin.

## Diagnostic (en suivant le paquet porte par porte)
1. Live View d'OPN-SITE1 : lignes vertes, le paquet est autorisé à partir.
2. `route -n get 10.2.10.1` sur OPN-SITE1 : `interface: wg0`, la route aller est correcte.
3. `tcpdump -ni wg0 host 10.1.40.10` sur OPN-SITE2 : des **SYN** arrivent, répétés avec le même numéro de séquence. Aucune réponse ne repart.
4. `pfctl -ss | grep 10.1.40.10` : session `CLOSED:SYN_SENT`. Le paquet a donc été **accepté** par le pare-feu 2, l'absence de réponse n'est pas un blocage de règle.
5. `route -n get 10.1.40.10` sur OPN-SITE2 : `interface: lo0`, drapeau **`BLACKHOLE`**.

## Cause
Une route statique provisoire vers `10.1.40.0/24` existait sur OPN-SITE2. Plus précise que le `/16` des Allowed IPs, elle l'emportait, et la réponse partait à la poubelle (`lo0` en blackhole).

## Correction
Suppression de la route statique dans `System > Routes > Configuration` (et de la passerelle associée si elle subsistait), puis `Apply`.

## Vérification
`route -n get 10.1.40.10` indique `wg0`, sans `BLACKHOLE`. La page de connexion d'OPN-SITE2 s'ouvre depuis le PC admin.

## Leçon
- Une panne qui ne marche que dans un seul sens se cherche souvent dans le **routage du retour**.
- La route la plus précise l'emporte : un `/24` passe avant un `/16`.
- `tcpdump` voit le paquet avant le filtrage ; `pfctl -ss` prouve qu'il a été accepté.
- Les routes provisoires sont à supprimer dès que le VPN prend le relais.

## Preuves
- [*] `screenshots/01-reseau/tcpdump-syn-wg0.png`
- [*] `screenshots/01-reseau/pfctl-syn-sent-route-blackhole.png`
- [*] `screenshots/01-reseau/page-web-pare-feu-2.png`
