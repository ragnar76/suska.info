<?php
// ----------------------------------------------------
// Zweisprachigkeit (de/en)
//
// Deutsch ist die Hauptsprache: Die Dateien in pages/, blogs/ und assets/templates/
// bestimmen, welche Seiten es gibt. Die englischen Fassungen liegen mit demselben
// Dateinamen in en/pages/, en/blogs/ und en/templates/. Fehlt eine Übersetzung,
// erscheint die deutsche Seite mit einem Hinweis.
// Englisch wird über ?lang=en&p=... aufgerufen.
// ----------------------------------------------------

define('LANG', ($_GET['lang'] ?? '') === 'en' ? 'en' : 'de');

/** Pfad der englischen Fassung einer Inhaltsdatei */
function translated_path($path) {
    return 'en/' . preg_replace('#^assets/#', '', $path);
}

/** Pfad in der aktuellen Sprache, ohne Übersetzung der deutsche */
function localized_path($path) {
    return LANG === 'en' && is_file(translated_path($path)) ? translated_path($path) : $path;
}

/** Adresse einer Seite relativ zur Startseite, z. B. "?lang=en&p=Games/pong" */
function page_url($path, $lang) {
    $query = ($lang === 'en' ? ['lang=en'] : []);
    if ($path !== '') {
        $query[] = 'p=' . implode('/', array_map('rawurlencode', explode('/', $path)));
    }
    return $query ? '?' . implode('&', $query) : '';
}

/**
 * Hält die Sprache beim Klicken: ergänzt auf englischen Seiten lang=en in allen
 * internen Links. In den Markdown-Dateien steht deshalb immer nur ?p=...
 */
function keep_language($html) {
    return str_replace(['href="?p=', 'href="index.php"'], ['href="?lang=en&amp;p=', 'href="?lang=en"'], $html);
}

/** Übersetzt einen festen Text der Oberfläche. Unbekannte Texte bleiben deutsch. */
function t($text) {
    return LANG === 'en' ? (UI_EN[$text] ?? $text) : $text;
}

const UI_EN = [
    // Menü und Kopf
    'Dokumentation' => 'Documentation',
    'Kuriositäten' => 'Curiosities',
    'Direkt zum Inhalt springen' => 'Skip to content',
    'Hauptnavigation des Blogs' => 'Main navigation',
    'Navigation umschalten' => 'Toggle navigation',
    'Neu!' => 'New!',
    'Neuester Beitrag:' => 'Latest post:',
    'Theme wechseln (Hell/Dunkel)' => 'Switch theme (light/dark)',
    'Willkommen' => 'Welcome',
    'Unabhängige Dokumentation der Suska-Computer' => 'Independent documentation of the Suska computers',
    'Suska-Blog' => 'Suska blog',
    'Aktuelle Beiträge über meine Suska-Reise' => 'The latest posts from my Suska journey',
    // Beschreibungen für Suchmaschinen
    'Private Dokumentationsseite zu den Atari-kompatiblen Suska-Computern. Anleitungen, Hardwareinformationen und Erfahrungsberichte. Das originale Suska-Projekt stammt von Wolfgang Förster (experiment-S).'
        => 'Private documentation site about the Atari-compatible Suska computers. Guides, hardware information and first-hand experience. The original Suska project is by Wolfgang Förster (experiment-S).',
    'Blog-Übersicht' => 'Blog overview',
    'Blog rund um die Suskas: Neuigkeiten, Basteleien und alles, was sich auf suska.info tut.'
        => 'A blog about the Suskas: news, tinkering and everything that happens on suska.info.',
    // Blog-Schlagwörter (nur die, die auf Englisch anders heißen)
    'Spiele' => 'Games',
    'Webseite' => 'Website',
    'Schlagwörter' => 'Tags',
    'Beiträge zum Thema' => 'Posts about',
    'Alle Beiträge' => 'All posts',
    // Seite und Seitenleiste
    'Weiterlesen' => 'Read more',
    'System' => 'System',
    'Linux und Windows' => 'Linux and Windows',
    'kein Quartus für macOS/*BSD' => 'no Quartus for macOS/*BSD',
    '*BSD/macOS mit Anpassungen, kein Windows' => '*BSD/macOS with changes, no Windows',
    'Hinweis' => 'Note',
    'Siehe auch' => 'See also',
    'Inhalt' => 'Contents',
    'Seitenleiste' => 'Sidebar',
    'Inhaltsverzeichnis' => 'Table of contents',
    'nach oben' => 'back to top',
    '← Zurück zur Blog-Übersicht' => '← Back to the blog overview',
    '<strong>Geschrieben für Linux.</strong> Unter *BSD und macOS klappt es mit etwas Gebastel: andere Gerätenamen (z.&nbsp;B. <code>/dev/cu.usbserial-…</code> statt <code>/dev/ttyUSB0</code>) und eine andere Paketverwaltung. Windows wird hier nicht beschrieben.'
        => '<strong>Written for Linux.</strong> On *BSD and macOS it works with some tinkering: different device names (e.g. <code>/dev/cu.usbserial-…</code> instead of <code>/dev/ttyUSB0</code>) and a different package manager. Windows is not covered here.',
    '<strong>Quartus gibt es nur für Linux und Windows.</strong> Unter macOS und *BSD läuft es nicht. Dort tauscht man den Core über die <a href="?p=Dokumentation/fpga-shell">FPGA-Shell</a> oder nimmt eine virtuelle Maschine mit Linux oder Windows.'
        => '<strong>Quartus is only available for Linux and Windows.</strong> It does not run on macOS or *BSD. There you swap the core via the <a href="?p=Dokumentation/fpga-shell">FPGA shell</a> or use a virtual machine with Linux or Windows.',
    // Blog-Kommentare
    'Kommentare' => 'Comments',
    'Kommentar' => 'Comment',
    'Anonym' => 'Anonymous',
    'Danke! Dein Kommentar ist angekommen und erscheint, sobald ich ihn freigeschaltet habe.' => 'Thank you! Your comment has arrived and will appear once I have approved it.',
    'Noch keine Kommentare. Schreib doch den ersten!' => 'No comments yet. Why not write the first one?',
    'Name oder Spitzname (freiwillig)' => 'Name or nickname (optional)',
    'Spamschutz:' => 'Spam protection:',
    'Bitte als Zahl eingeben' => 'Please enter a number',
    'Kommentar abschicken' => 'Send comment',
    'Wie viel ist %s plus %s?' => 'What is %s plus %s?',
    'Wie viel ist %s minus %s?' => 'What is %s minus %s?',
    '<strong>Datenschutz:</strong> Gespeichert werden Name, Kommentar, Zeitpunkt, Sprache und der Beitrag. Name, Kommentar und Datum erscheinen öffentlich, aber erst nach meiner Freischaltung. Abgelehnte Kommentare lösche ich. Deine IP-Adresse wird nicht beim Kommentar gespeichert, sie steht wie bei jedem Seitenaufruf im Protokoll des Webservers. Soll ein Kommentar wieder weg, schreib mir auf <a href="https://mastodon.social/@zwangseinweisung" target="_blank" rel="noopener noreferrer">Mastodon</a>.' => '<strong>Privacy:</strong> Your name, comment, the time, the language and the post are stored. Name, comment and date are shown publicly, but only after I have approved them. I delete rejected comments. Your IP address is not stored with the comment; as with every page view, it is recorded in the web server log. If you want a comment removed, write to me on <a href="https://mastodon.social/@zwangseinweisung" target="_blank" rel="noopener noreferrer">Mastodon</a>.',
    'Das Formular ist ungültig. Bitte versuche es noch einmal.' => 'The form is invalid. Please try again.',
    'Das Formular ist abgelaufen. Bitte löse die neue Aufgabe.' => 'The form has expired. Please solve the new question.',
    'Das Formular wurde schon abgeschickt. Bitte löse die neue Aufgabe.' => 'This form has already been sent. Please solve the new question.',
    'Das ging sehr schnell. Bitte löse die neue Aufgabe.' => 'That was very quick. Please solve the new question.',
    'Die Antwort auf die Rechenaufgabe stimmt nicht. Bitte löse die neue Aufgabe.' => 'The answer to the sum is wrong. Please solve the new question.',
    'Bitte schreib noch einen Kommentar.' => 'Please write a comment.',
    'Der Name oder der Kommentar ist zu lang.' => 'The name or the comment is too long.',
    'Bitte höchstens zwei Links pro Kommentar.' => 'Please use no more than two links per comment.',
    'Gerade warten zu viele Kommentare auf Freischaltung. Bitte versuche es später noch einmal.' => 'Too many comments are waiting for approval right now. Please try again later.',
    'Der Kommentar konnte nicht gespeichert werden. Bitte versuche es später noch einmal.' => 'The comment could not be saved. Please try again later.',
    // Fußzeile
    'Folge mir auf Mastodon' => 'Follow me on Mastodon',
    'Mastodon Profil (öffnet in neuem Fenster)' => 'Mastodon profile (opens in a new window)',
    'Quellcode (Git Repository)' => 'Source code (Git repository)',
    'Git Repository (öffnet in neuem Fenster)' => 'Git repository (opens in a new window)',
    'Unabhängiges, privates Hobbyprojekt. Das originale Suska-Projekt stammt von Wolfgang Förster: <a class="link-light" href="https://experiment-s.de/de/" target="_blank" rel="noopener">experiment-S</a>'
        => 'Independent, private hobby project. The original Suska project is by Wolfgang Förster: <a class="link-light" href="https://experiment-s.de/en/" target="_blank" rel="noopener">experiment-S</a>',
    'Minimalistisches PHP CMS.' => 'Minimalist PHP CMS.',
];
