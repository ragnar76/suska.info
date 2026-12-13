#!/bin/sh
# Spielt den committeten Stand von html/ auf den Webserver.
#
# Aufruf:
#   ./deploy.sh          hochladen
#   ./deploy.sh -n       nur anzeigen, was sich ändern würde (Probelauf)
#
# Das Ziel steht in deploy.local (nicht im Repo), z. B.:
#   DEPLOY_TARGET=root@suska.info
# Optional, wenn man sich nicht als root anmeldet und auf dem Server
# sudo ohne Passwort für rsync erlaubt ist:
#   DEPLOY_RSYNC_PATH="sudo rsync"
#
# Hochgeladen wird genau das, was in HEAD:html steht, also derselbe Stand
# wie im Release-Zip. Dateien, die es im Repo nicht mehr gibt, werden auf dem
# Server gelöscht. Eigentümer auf dem Server wird www-data:www-data.

set -eu
cd "$(dirname "$0")"

DEST=/var/www/007-suska.info/html/
DRY=
[ "${1:-}" = "-n" ] && DRY=--dry-run

[ -f deploy.local ] || { echo "deploy.local fehlt (DEPLOY_TARGET=benutzer@host)" >&2; exit 1; }
. ./deploy.local
: "${DEPLOY_TARGET:?DEPLOY_TARGET fehlt in deploy.local}"
RSYNC_PATH="${DEPLOY_RSYNC_PATH:-rsync}"

if [ -n "$(git status --porcelain -- html)" ]; then
    if [ -n "$DRY" ]; then
        echo "Hinweis: html/ hat nicht committete Änderungen, verglichen wird trotzdem nur HEAD." >&2
    else
        echo "In html/ gibt es nicht committete Änderungen. Erst committen." >&2
        exit 1
    fi
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
git archive HEAD:html | tar -x -C "$TMP"

echo "Stand $(git log -1 --format='%h %s') nach $DEPLOY_TARGET:$DEST"
rsync -rlc --delete --itemize-changes $DRY \
    --chmod=D755,F644 --chown=www-data:www-data \
    --rsync-path="$RSYNC_PATH" \
    "$TMP/" "$DEPLOY_TARGET:$DEST"
