#!/bin/sh
# Blog-Kommentare freischalten und löschen.
#
# Aufruf:
#   ./comments.sh              wartende Kommentare anzeigen
#   ./comments.sh ok ID...     freischalten
#   ./comments.sh del ID...    löschen (wartende und schon veröffentlichte)
#   ./comments.sh online       veröffentlichte Kommentare anzeigen
#   ./comments.sh notify       auf dem Desktop melden, wenn neue Kommentare warten
#   ./comments.sh timer on     alle 15 Minuten von selbst nachsehen (timer off: abschalten)
#   ./comments.sh setup        einmalig: Ordner auf dem Server anlegen
#
# Das Ziel steht in deploy.local, siehe deploy.sh.

set -eu
cd "$(dirname "$0")"
DIR=/var/www/007-suska.info/comments

[ -f deploy.local ] || { echo "deploy.local fehlt (DEPLOY_TARGET=benutzer@host)" >&2; exit 1; }
. ./deploy.local
: "${DEPLOY_TARGET:?DEPLOY_TARGET fehlt in deploy.local}"

# Führt comments-admin.php auf dem Server aus
remote() {
    ssh -o ConnectTimeout=15 "$DEPLOY_TARGET" php -- "$@" < comments-admin.php
}

# Meldet neue Kommentare. Erst ein Klick auf die Meldung öffnet das Fenster, damit man
# nicht beim Tippen aus Versehen etwas freischaltet. Jeder Kommentar wird nur einmal
# gemeldet. Die Merkliste verschwindet beim Abmelden, danach wird noch einmal erinnert.
notify() {
    SEEN="${XDG_RUNTIME_DIR:?}/suska-comments-seen"
    touch "$SEEN"
    RC=0
    IDS=$(remote ids) || RC=$?
    if [ "$RC" -eq 255 ]; then
        echo "Server nicht erreichbar, nächster Versuch beim nächsten Mal."
        return 0
    fi
    [ "$RC" -eq 0 ] || return "$RC"
    NEW=$(printf '%s\n' "$IDS" | grep -xE '[0-9a-f-]+' | grep -vxFf "$SEEN" || true)
    [ -n "$NEW" ] || { echo "Nichts Neues."; return 0; }
    COUNT=$(printf '%s\n' "$NEW" | wc -l)
    TEXT="$COUNT neue Kommentare warten auf Freischaltung."
    [ "$COUNT" -gt 1 ] || TEXT="Ein neuer Kommentar wartet auf Freischaltung."
    # Wartet, bis die Meldung angeklickt oder geschlossen wird
    CLICK=$(notify-send --app-name=suska.info --icon=mail-unread --urgency=critical \
        --action=default=Ansehen --action=show=Ansehen suska.info "$TEXT")
    printf '%s\n' "$NEW" >> "$SEEN"
    [ -n "$CLICK" ] || return 0
    for ID in $NEW; do
        # --text-info zeigt reinen Text, Markup in einem Kommentar bleibt also wirkungslos
        COMMENT=$(remote list "$ID") || continue
        RC=0
        ANSWER=$(printf '%s\n' "$COMMENT" | zenity --text-info --title="Kommentar freischalten?" \
            --width=640 --height=400 --ok-label=Freischalten --cancel-label=Später \
            --extra-button=Löschen 2>/dev/null) || RC=$?
        if [ "$ANSWER" = "Löschen" ]; then
            RESULT=$(remote del "$ID" 2>&1) || true
        elif [ "$RC" -eq 0 ]; then
            RESULT=$(remote ok "$ID" 2>&1) || true
        else
            continue
        fi
        echo "$RESULT"
        notify-send --app-name=suska.info suska.info "$RESULT"
    done
}

# Zeitgeber für den angemeldeten Benutzer (systemd --user)
timer_on() {
    UNITS="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
    mkdir -p "$UNITS"
    cat > "$UNITS/suska-comments.service" <<UNIT
[Unit]
Description=Neue Blog-Kommentare auf suska.info melden

[Service]
Type=oneshot
ExecStart="$PWD/comments.sh" notify
UNIT
    cat > "$UNITS/suska-comments.timer" <<UNIT
[Unit]
Description=Alle 15 Minuten nach neuen Blog-Kommentaren sehen

[Timer]
OnActiveSec=1min
OnUnitInactiveSec=15min

[Install]
WantedBy=timers.target
UNIT
    systemctl --user daemon-reload
    systemctl --user enable --now suska-comments.timer
    echo "Eingeschaltet. Protokoll: journalctl --user -u suska-comments"
}

timer_off() {
    UNITS="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
    systemctl --user disable --now suska-comments.timer
    rm -f "$UNITS/suska-comments.timer" "$UNITS/suska-comments.service"
    systemctl --user daemon-reload
    echo "Abgeschaltet."
}

setup() {
    # Der Webserver schreibt (www-data), die eigene Gruppe darf freischalten und löschen.
    # Das s-Bit sorgt dafür, dass neue Dateien dieselbe Gruppe bekommen. Löscht nichts.
    GROUP=$(ssh "$DEPLOY_TARGET" id -gn)
    TMP=$(mktemp -d)
    trap 'rm -rf "$TMP"' EXIT
    mkdir "$TMP/pending" "$TMP/approved" "$TMP/used"
    rsync -rpog --chmod=D2770 --chown="www-data:$GROUP" \
        --rsync-path="${DEPLOY_RSYNC_PATH:-rsync}" "$TMP/" "$DEPLOY_TARGET:$DIR/"
    ssh "$DEPLOY_TARGET" ls -la "$DIR"
}

usage() {
    sed -n '2,11s/^# \{0,1\}//p' "$0" >&2
    exit 1
}

CMD="${1:-list}"
[ $# -eq 0 ] || shift
case "$CMD" in
    list|online)
        [ $# -eq 0 ] || usage
        remote "$CMD" ;;
    ok|del)
        [ $# -gt 0 ] || { echo "Welcher Kommentar? ./comments.sh $CMD ID" >&2; exit 1; }
        for ID in "$@"; do
            case "$ID" in *[!0-9a-f-]*|'') echo "Ungültige ID: $ID" >&2; exit 1 ;; esac
        done
        remote "$CMD" "$@" ;;
    notify) notify ;;
    timer)
        case "${1:-}" in on) timer_on ;; off) timer_off ;; *) usage ;; esac ;;
    setup) setup ;;
    *) usage ;;
esac
