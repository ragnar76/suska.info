<?php
// Verwaltung der Blog-Kommentare. Wird von comments.sh per SSH auf dem Server ausgeführt.
$dir = getenv('SUSKA_COMMENTS_DIR') ?: '/var/www/007-suska.info/comments';
[$cmd, $ids] = [$argv[1] ?? 'list', array_slice($argv, 2)];

/** Steuerzeichen entfernen, damit ein Kommentar im Terminal nichts anstellen kann */
function clean($text) {
    return preg_replace('/[^\P{C}\n\t]/u', '?', (string)$text);
}

function show($dir, $ids) {
    $files = glob("$dir/*.json");
    if ($ids) {
        $files = array_filter($files, fn($file) => in_array(basename($file, '.json'), $ids, true));
    }
    foreach ($files as $file) {
        $c = json_decode(file_get_contents($file), true);
        if (!is_array($c)) {
            echo basename($file, '.json'), "  (nicht lesbar)\n\n";
            continue;
        }
        echo basename($file, '.json'), "  ", date('d.m.Y H:i', $c['time']), "  ", clean($c['post']), " [", clean($c['lang']), "]\n";
        echo "  von: ", $c['name'] !== '' ? clean($c['name']) : '(anonym)', "\n";
        echo '  | ', str_replace("\n", "\n  | ", clean($c['text'])), "\n\n";
    }
    return count($files);
}

if (!is_dir("$dir/pending") || !is_readable("$dir/pending")) {
    fwrite(STDERR, "Kein Zugriff auf $dir. Zuerst ./comments.sh setup aufrufen.\n");
    exit(1);
}
// Nur die IDs, für die Benachrichtigung auf dem Desktop
if ($cmd === 'ids') {
    foreach (glob("$dir/pending/*.json") as $file) {
        echo basename($file, '.json'), "\n";
    }
    exit(0);
}
if ($cmd === 'list' || $cmd === 'online') {
    $n = show($dir . ($cmd === 'list' ? '/pending' : '/approved'), $ids);
    echo $n, $cmd === 'list' ? " wartend\n" : " online\n";
    exit(0);
}

$failed = 0;
foreach ($ids as $id) {
    $pending = "$dir/pending/$id.json";
    $approved = "$dir/approved/$id.json";
    if (!preg_match('/^\d{8}-\d{6}-[0-9a-f]{6}$/D', $id)) {
        $ok = false;
    } elseif ($cmd === 'ok') {
        $ok = is_file($pending) && rename($pending, $approved);
    } elseif ($cmd === 'del') {
        $ok = (is_file($pending) && unlink($pending)) || (is_file($approved) && unlink($approved));
    } else {
        $ok = false;
    }
    echo $id, $ok ? ($cmd === 'ok' ? " freigeschaltet\n" : " gelöscht\n") : " FEHLER: nicht gefunden oder nicht erlaubt\n";
    $failed += !$ok;
}
exit($failed ? 1 : 0);
