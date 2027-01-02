#!/bin/sh
# Blog-Kommentare freischalten und löschen.
#
# Aufruf:
#   ./comments.sh              wartende Kommentare anzeigen
#   ./comments.sh ok ID...     freischalten
#   ./comments.sh del ID...    löschen (wartende und schon veröffentlichte)
#   ./comments.sh online       veröffentlichte Kommentare anzeigen
#   ./comments.sh setup        einmalig: Ordner auf dem Server anlegen
#
# Das Ziel steht in deploy.local, siehe deploy.sh.

set -eu
cd "$(dirname "$0")"
DIR=/var/www/007-suska.info/comments

[ -f deploy.local ] || { echo "deploy.local fehlt (DEPLOY_TARGET=benutzer@host)" >&2; exit 1; }
. ./deploy.local
: "${DEPLOY_TARGET:?DEPLOY_TARGET fehlt in deploy.local}"

CMD="${1:-list}"
[ $# -gt 0 ] && shift
case "$CMD" in
    list|online) [ $# -eq 0 ] || { echo "$CMD braucht keine weiteren Angaben" >&2; exit 1; } ;;
    ok|del) [ $# -gt 0 ] || { echo "Welcher Kommentar? ./comments.sh $CMD ID" >&2; exit 1; } ;;
    setup)
        # Der Webserver schreibt (www-data), die eigene Gruppe darf freischalten und löschen.
        # Das s-Bit sorgt dafür, dass neue Dateien dieselbe Gruppe bekommen. Löscht nichts.
        GROUP=$(ssh "$DEPLOY_TARGET" id -gn)
        TMP=$(mktemp -d)
        trap 'rm -rf "$TMP"' EXIT
        mkdir "$TMP/pending" "$TMP/approved" "$TMP/used"
        rsync -rpog --chmod=D2770 --chown="www-data:$GROUP" \
            --rsync-path="${DEPLOY_RSYNC_PATH:-rsync}" "$TMP/" "$DEPLOY_TARGET:$DIR/"
        ssh "$DEPLOY_TARGET" ls -la "$DIR"
        exit ;;
    *) sed -n '2,11s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
for ID in "$@"; do
    case "$ID" in *[!0-9a-f-]*|'') echo "Ungültige ID: $ID" >&2; exit 1 ;; esac
done
ssh "$DEPLOY_TARGET" php -- "$CMD" "$@" < comments-admin.php
