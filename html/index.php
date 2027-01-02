<?php
// Caching: Browser dürfen Seiten 5 Minuten zwischenspeichern. Änderungen
// sind damit spätestens nach 5 Minuten sichtbar (sofort mit Strg+F5).
// ------------------------------------------------------------------
header("Cache-Control: public, max-age=300");
// ------------------------------------------------------------------

// ----------------------------------------------------
// ⚙️ KONFIGURATION (Hier können Sie die Werte ändern!)
// ----------------------------------------------------
define('SITE_TITLE', 'suska.info'); // Wird im Browser-Tab verwendet (Standardtitel)
define('SITE_BRAND', 'suska.info'); // Wird in der Navbar als Name/Logo verwendet
define('SITE_URL', 'https://suska.info'); // Öffentliche Adresse, für Canonical- und Open-Graph-URLs (ohne / am Ende)
define('SITE_IMAGE', 'assets/images/og-default.jpg'); // Vorschaubild für Seiten ohne eigenes Bild (1200x630)
// GitHub-Repository der Suska-IV-Doku. In den Markdown-Seiten steht dafür der Platzhalter {SUSKA4}.
// Die Dateinamen auf den Seiten (Documents/*.md) sind die des Originals.
define('SUSKA4_REPO', 'umatthe/suska4');
// Release dieser Seite auf GitHub mit den Spiele-Zips. In den Markdown-Seiten steht dafür der
// Platzhalter {RELEASE}. Bei jedem neuen Release vorher hochzählen, die Spiele-Zips gehören
// immer mit ins Release (GitHubs „latest“-Link funktioniert bei Pre-Releases nicht).
define('RELEASE_TAG', 'v0.0.40-alpha');
// ----------------------------------------------------


// Sprache (de/en) und Texte der Oberfläche
require __DIR__ . '/assets/includes/lang.php';
if (LANG === 'en') {
    ob_start('keep_language');
}

// Blog-Kommentare mit Freischaltung
require __DIR__ . '/assets/includes/comments.php';

// 1. Parsedown einbinden (Pfad: assets/includes/Parsedown.php)
require __DIR__ . '/assets/includes/Parsedown.php';
// Die erweiterte Klasse (CSS-Klassen für Überschriften, externe Links im neuen Tab)
require __DIR__ . '/assets/includes/ParsedownClasses.php';

// Instanziieren Sie ParsedownClasses statt Parsedown
$Parsedown = new ParsedownClasses(); 

// Safe Mode bewusst AUS: Die Markdown-Dateien stammen nur vom Seitenbetreiber
// und enthalten eigenes HTML (Hinweisboxen, Bilder). Niemals Fremdinhalte
// (z. B. Kommentare) durch diesen Parser schicken!
$Parsedown->setSafeMode(false);

// ----------------------------------------------------
// KONFIGURATION UND PFADE
// ----------------------------------------------------
$blog_dir = 'blogs/';
$pages_dir = 'pages/';
$leadin_file = 'assets/templates/index_leadin.md';
$home_file = 'assets/templates/index.md';
$not_found_file = 'assets/templates/404.md'; // 404-Datei

$posts    = [];
$pages_menu = [];
$leadin_content = '';

// Dynamische Variablen für den Request und Metadaten
// Nur Strings akzeptieren (?p[]=x würde sonst einen Fehler auslösen)
$requested_path = is_string($_GET['p'] ?? null) ? trim($_GET['p'], '/') : '';
// Leere Elemente entfernen und neu durchnummerieren
$path_parts = array_values(array_filter(explode('/', $requested_path), 'strlen'));
$base_segment = $path_parts[0] ?? '';
$slug = $path_parts[1] ?? '';

// Variablen für Content und Metadaten
$is_untranslated = false; // Englisch gewünscht, aber es gibt nur die deutsche Fassung
$current_content = null; // Enthält Page, Post oder Home-Content
$meta = [
    // Standardtitel wird von der SITE_TITLE Konstante geladen
    'title' => SITE_TITLE,
    'description' => t('Private Dokumentationsseite zu den Atari-kompatiblen Suska-Computern. Anleitungen, Hardwareinformationen und Erfahrungsberichte. Das originale Suska-Projekt stammt von Wolfgang Förster (experiment-S).'),
    'status' => 200 // HTTP Status
];

// ----------------------------------------------------
// PHP HILFSFUNKTIONEN
// ----------------------------------------------------

/**
 * Erzeugt einen reinen Text-Auszug aus HTML, gekürzt auf $length Zeichen (nicht Bytes,
 * damit Umlaute nicht zerschnitten werden). "…" nur, wenn wirklich gekürzt wurde.
 */
function make_excerpt($html, $length) {
    $text = trim(preg_replace('/\s+/u', ' ', html_entity_decode(strip_tags($html), ENT_QUOTES | ENT_HTML5, 'UTF-8')));
    if (mb_strlen($text) <= $length) {
        return $text;
    }
    return rtrim(mb_substr($text, 0, $length)) . ' …';
}

/**
 * Kürzt einen Seitentitel fürs Menü um den Kategorienamen,
 * z. B. "Suska III-B flashen" in Kategorie "Suska_III-B" -> "Flashen".
 */
function menu_title($title, $category_name) {
    $prefix = str_replace('_', ' ', $category_name) . ' ';
    if (mb_stripos($title, $prefix) !== 0 || mb_strlen($title) <= mb_strlen($prefix)) {
        return $title;
    }
    $rest = mb_substr($title, mb_strlen($prefix));
    return mb_strtoupper(mb_substr($rest, 0, 1)) . mb_substr($rest, 1);
}

/**
 * Anzeigename einer Kategorie. Verzeichnisnamen bleiben ohne Umlaute,
 * damit Zip-Archive und Hoster keine Probleme machen.
 */
const CATEGORY_LABELS = ['Kuriositaeten' => 'Kuriositäten'];
// Diese Kategorien stehen im Menü ganz hinten
const CATEGORIES_LAST = ['Games', 'Kuriositaeten'];

function category_label($category_name) {
    return t(CATEGORY_LABELS[$category_name] ?? ucwords(str_replace('_', ' ', $category_name)));
}

/**
 * Schlagwörter eines Beitrags aus dem Frontmatter: "tags: [Doom, Spiele]".
 * Ergebnis: Adresse (slug) => deutscher Name.
 */
function parse_tags($value) {
    $tags = [];
    foreach (explode(',', trim($value, "[] \t\r")) as $name) {
        $name = trim($name);
        $slug = strtr(mb_strtolower($name), ['ä' => 'ae', 'ö' => 'oe', 'ü' => 'ue', 'ß' => 'ss']);
        $slug = trim(preg_replace('/[^a-z0-9]+/', '-', $slug), '-');
        if ($slug !== '') {
            $tags[$slug] = $name;
        }
    }
    return $tags;
}

/** Bunte Pillen mit Link auf die gefilterte Blog-Übersicht. $active: gerade gewähltes Schlagwort */
function render_tags($tags, $all_tags, $show_count = false, $active = '') {
    $html = '';
    foreach ($tags as $slug => $name) {
        $html .= '<a class="tag-pill' . ($slug === $active ? ' active" aria-current="page' : '') . '"'
            . ' style="--tag-hue: ' . $all_tags[$slug]['hue'] . '" href="?p=blog/tag/' . $slug . '">'
            . htmlspecialchars(t($name))
            . ($show_count ? ' <span class="tag-count">' . $all_tags[$slug]['count'] . '</span>' : '')
            . '</a>';
    }
    return $html;
}

/**
 * Scannt das Pages-Verzeichnis und erstellt die Menüstruktur.
 */
function get_page_data($pages_dir) {
    $menu = [];
    $subdirs = glob($pages_dir . '*', GLOB_ONLYDIR);

    foreach ($subdirs as $dir_path) {
        $category_name = basename($dir_path);
        $menu_items = [];
        
        $files = glob($dir_path . '/*.md');
        
        foreach ($files as $file_path) {
            $filename_no_ext = pathinfo($file_path, PATHINFO_FILENAME);
            $data = extract_frontmatter_and_body(file_get_contents(localized_path($file_path)));

            $title = $data['title'] !== '' ? $data['title'] : $filename_no_ext;
            $menu_items[] = [
                'title' => $title,
                // Im Menü ohne Board-Präfix: "Suska III-B Hardware" -> "Hardware"
                'menu_title' => menu_title($title, $category_name),
                // Slug für Pages folgt der Konvention p=category/file
                'slug'  => $category_name . '/' . $filename_no_ext,
                // Reihenfolge im Menü: "order: 1" im Frontmatter, sonst alphabetisch dahinter
                'order' => isset($data['meta']['order']) ? (int)$data['meta']['order'] : 100
            ];
        }

        usort($menu_items, function ($a, $b) {
            return [$a['order'], $a['slug']] <=> [$b['order'], $b['slug']];
        });

        $menu[$category_name] = $menu_items;
    }
    foreach (CATEGORIES_LAST as $last) {
        if (isset($menu[$last])) {
            $items = $menu[$last];
            unset($menu[$last]);
            $menu[$last] = $items;
        }
    }
    return $menu;
}

/**
 * Extrahiert Metadaten (Frontmatter) und Body aus Markdown.
 * Erwartet: # Titel \n Datum \n --- \n key: value \n ... \n --- \n Body
 */
function extract_frontmatter_and_body($content) {
    $content = str_replace(['{SUSKA4}', '{RELEASE}'], [SUSKA4_REPO, RELEASE_TAG], $content);
    $lines = explode("\n", $content);
    $meta = [];
    $body_lines = $lines;
    $date_line = null;
    $title_line = null;
    
    // Findet den ersten Frontmatter-Trenner (---) nach Titel und Datum
    $first_separator_index = -1;
    for ($i = 0; $i < count($lines); $i++) {
        if (trim($lines[$i] ?? '') === '---') {
            $first_separator_index = $i;
            break;
        }
    }
    
    if ($first_separator_index > 0) {
        $title_line = trim($lines[0] ?? '');
        $date_line = trim($lines[1] ?? ''); 

        // Suche nach dem zweiten Trenner (Ende des Frontmatters)
        $second_separator_index = -1;
        for ($i = $first_separator_index + 1; $i < count($lines); $i++) {
            if (trim($lines[$i] ?? '') === '---') {
                $second_separator_index = $i;
                break;
            }
        }
        
        if ($second_separator_index > $first_separator_index) {
            // Frontmatter parsen
            $frontmatter_lines = array_slice($lines, $first_separator_index + 1, $second_separator_index - $first_separator_index - 1);
            foreach ($frontmatter_lines as $line) {
                if (preg_match('/^(\w+):\s*(.*)/', $line, $matches)) {
                    $meta[trim($matches[1])] = trim($matches[2]);
                }
            }
            // Body beginnt nach dem zweiten Trenner
            $body_lines = array_slice($lines, $second_separator_index + 1);
        } else {
            // Kein Frontmatter gefunden, body beginnt nach Titel/Datum/erstem Trenner
            $body_lines = array_slice($lines, $first_separator_index + 1);
        }
    } else {
        // Keinen Trenner gefunden (z.B. bei index.md ohne Datum/Trennung)
        $title_line = trim($lines[0] ?? '');
        $body_lines = array_slice($lines, 1);
    }

    return [
        'title' => ltrim($title_line, '# '),
        'date' => $date_line,
        'meta' => $meta,
        'body_markdown' => implode("\n", $body_lines)
    ];
}


// ----------------------------------------------------
// INHALT VERARBEITUNG & ROUTING
// ----------------------------------------------------

// 1. Pages Menü erstellen
$pages_menu = get_page_data($pages_dir);

// 2. Blog-Posts sammeln (für Übersichten)
$files = glob($blog_dir . '*.md');
if ($files) {
    // Sortierung der Dateinamen (z.z. 001-titel, 002-titel, ...) **aufsteigend**.
    sort($files); 
}
foreach ($files as $file) {
    $filename_no_ext = pathinfo($file, PATHINFO_FILENAME);
    $content = file_get_contents(localized_path($file));
    
    $data = extract_frontmatter_and_body($content); 
    
    $posts[] = [
        'title' => $data['title'],
        'date'  => $data['date'],
        // Markdown wird erst bei Bedarf (Blog-Übersicht) in HTML umgewandelt
        'body_markdown' => $data['body_markdown'],
        'slug'  => $filename_no_ext,
        'meta'  => $data['meta'],
        // Immer aus der deutschen Datei, damit die Adressen in beiden Sprachen gleich sind.
        // Übersetzt werden die Namen in lang.php.
        'tags'  => parse_tags(extract_frontmatter_and_body(file_get_contents($file))['meta']['tags'] ?? '')
    ];
}

// Alle Schlagwörter mit Anzahl und Farbe. Der goldene Winkel (137,5°) verteilt die Farbtöne
// gleichmäßig. Gezählt wird ab dem ältesten Beitrag, so behalten Schlagwörter ihre Farbe.
$all_tags = [];
foreach ($posts as $post) {
    foreach ($post['tags'] as $tag_slug => $name) {
        $all_tags[$tag_slug] ??= ['name' => $name, 'count' => 0, 'hue' => (int)round(count($all_tags) * 137.5) % 360];
        $all_tags[$tag_slug]['count']++;
    }
}

// Array umkehren, sodass der neueste (höchste Nummer) oben steht.
$posts = array_reverse($posts);

// Neuesten Blogeintrag für die Navbar ermitteln
$last_post = !empty($posts) ? $posts[0] : null;

// 3. Routing (zentrale Logik zur Inhaltsbestimmung)
if (!empty($requested_path) && $base_segment === 'blog') {
    // A) BLOG-POST ODER BLOG-ÜBERSICHT
    
    $active_tag = $slug === 'tag' ? ($path_parts[2] ?? '') : '';

    if ($slug === 'tag' && (!isset($all_tags[$active_tag]) || count($path_parts) > 3)) {
        $meta['status'] = 404;
    } elseif (!empty($slug) && $slug !== 'tag') {
        // Einzelpost: ?p=blog/post-slug
        $clean_slug = basename($slug); 
        $file_path = $blog_dir . $clean_slug . '.md';
        
        if (file_exists($file_path)) {
            $content = file_get_contents(localized_path($file_path));
            $is_untranslated = LANG === 'en' && localized_path($file_path) === $file_path;
            $data = extract_frontmatter_and_body($content);
            
            $current_content = [
                'type' => 'post',
                'title' => $data['title'],
                'date' => $data['date'],
                // Parsing ohne Modifikation
                'body' => $Parsedown->text($data['body_markdown']), 
                'tags' => array_column($posts, 'tags', 'slug')[$clean_slug] ?? [],
                'meta' => $data['meta']
            ];
            $meta['title'] = $data['title'] ? $data['title'] . ' | ' . SITE_TITLE : SITE_TITLE;
            $meta['description'] = $data['meta']['description'] ?? $meta['description'];

            if (comments_enabled()) {
                // Das Captcha gilt nur einmal, die Seite darf deshalb nicht aus dem Cache kommen
                header('Cache-Control: no-store');
                $comment_error = '';
                if ($_SERVER['REQUEST_METHOD'] === 'POST') {
                    $comment_error = comment_submit($clean_slug);
                    if ($comment_error === '') {
                        // Weiterleiten, damit Neuladen den Kommentar nicht noch einmal schickt
                        header('Location: ' . page_url("blog/$clean_slug", LANG) . '&comment=sent#comments', true, 303);
                        exit;
                    }
                }
                $current_content['comments'] = render_comments($clean_slug, $comment_error);
            }

        } else {
            $meta['status'] = 404;
        }

    } else {
        // Blog-Übersicht: ?p=blog, nach Schlagwort gefiltert: ?p=blog/tag/doom
        if ($active_tag !== '') {
            $posts = array_filter($posts, fn($post) => isset($post['tags'][$active_tag]));
        }
        foreach ($posts as &$post) {
            $post['excerpt'] = make_excerpt($Parsedown->text($post['body_markdown']), 300);
        }
        unset($post);
        $current_content = ['type' => 'blog_overview', 'posts' => $posts];
        $meta['title'] = t('Blog-Übersicht') . ' | ' . SITE_TITLE;
        $meta['description'] = t('Blog rund um die Suskas: Neuigkeiten, Basteleien und alles, was sich auf suska.info tut.');
        if ($active_tag !== '') {
            $current_content['tag'] = $active_tag;
            $current_content['title'] = t('Beiträge zum Thema') . ' ' . t($all_tags[$active_tag]['name']);
            $meta['title'] = $current_content['title'] . ' | ' . SITE_TITLE;
        }
    }

} elseif (!empty($requested_path)) {
    // B) STATISCHE PAGE: ?p=category/file-slug
    if (strpos($requested_path, '..') !== false) {
        $meta['status'] = 404;
    } else {
        $file_path = $pages_dir . $requested_path . '.md';
    
        if (!file_exists($file_path)) {
            $meta['status'] = 404;
        } else {
            $content = file_get_contents(localized_path($file_path));
            $is_untranslated = LANG === 'en' && localized_path($file_path) === $file_path;
            $data = extract_frontmatter_and_body($content);
            
            $current_content = [
                'type' => 'page',
                'title' => $data['title'],
                // Parsing ohne Modifikation
                'body' => $Parsedown->text($data['body_markdown']),
                'toc' => $Parsedown->toc,
                'category' => $path_parts[0] ?? '',
                'meta' => $data['meta']
            ];
            $meta['title'] = $data['title'] ? $data['title'] . ' | ' . SITE_TITLE : SITE_TITLE;
            $meta['description'] = $data['meta']['description'] ?? $meta['description'];
        }
    }

} else {
    // C) HOMEPAGE: index.php (oder ?p=)
    if (file_exists($home_file)) {
        $content = file_get_contents(localized_path($home_file));
        $data = extract_frontmatter_and_body($content); 
        
        // Parsing ohne Modifikation
        $body_content = $Parsedown->text($data['body_markdown']); 
        $current_content = [
            'type' => 'home',
            'title' => $data['title'],
            'body' => $body_content,
            'meta' => $data['meta']
        ];
        // Der Browser-Titel der Startseite ist der Seitenname, nicht die erste Überschrift
        $meta['title'] = SITE_TITLE;
        $meta['description'] = $data['meta']['description'] ?? $meta['description'];
    } else {
        $meta['title'] = 'Fehler';
        $current_content = ['type' => 'error', 'body' => '<div class="alert alert-warning">Startseite (assets/templates/index.md) nicht gefunden.</div>'];
    }
}


// 4. 404-Behandlung
if ($meta['status'] === 404) {
    http_response_code(404);
    $content = file_exists($not_found_file) 
        ? file_get_contents(localized_path($not_found_file))
        : "# 404 Seite nicht gefunden\n\nDer angeforderte Inhalt existiert nicht.";
        
    $data = extract_frontmatter_and_body($content);
    $current_content = [
        'type' => '404',
        'title' => $data['title'] ?? '404',
        // Parsing ohne Modifikation
        'body' => $Parsedown->text($data['body_markdown']), 
        'meta' => $data['meta']
    ];
    $meta['title'] = $current_content['title'] . ' | ' . SITE_TITLE;
}


// 5. Lead-In Verarbeitung (nur für Home)
if (file_exists($leadin_file)) {
    $leadin_markdown = file_get_contents(localized_path($leadin_file));
    $lines = explode("\n", $leadin_markdown);
    if (trim($lines[2] ?? '') === '---') { 
        $body_lines = array_slice($lines, 3);
        $leadin_markdown = implode("\n", $body_lines);
    }
    
    // Parsedown verwenden, um Markdown in HTML umzuwandeln
    $leadin_html = $Parsedown->text($leadin_markdown); 
    
    // Erlaubt sind nur Absätze und grundlegende Inline-Tags.
    $allowed_leadin_tags = '<p><a><b><i><strong><em><br>';
    $leadin_content = str_replace('<p>', '<p class="lead">', strip_tags($leadin_html, $allowed_leadin_tags));
}

// ----------------------------------------------------
?>
<?php
// 6. SEO: Canonical-URL, Open-Graph-Typ und Vorschaubild
//    Frontmatter "image: assets/images/xyz.jpg" überschreibt das Bild einer Seite oder eines Beitrags.
$board_images = [
    'Suska_III-B' => 'assets/images/og-suska3b.jpg',
    'Suska_III-C' => 'assets/images/og-suska3c.jpg',
    'Suska_IV-B'  => 'assets/images/og-suska4b.jpg',
];
$content_meta = $current_content['meta'] ?? [];
$content_type = $current_content['type'] ?? '';

$meta['og_type'] = $content_type === 'post' ? 'article' : 'website';
$meta['robots'] = in_array($content_type, ['404', 'error'], true) ? 'noindex, follow' : 'index, follow';
$meta['canonical'] = '';
if ($meta['robots'] === 'index, follow') {
    // Nicht übersetzte Seiten verweisen auf das deutsche Original
    $meta['canonical'] = SITE_URL . '/' . page_url(implode('/', $path_parts), $is_untranslated ? 'de' : LANG);
}

$image = $content_meta['image']
    ?? $board_images[$current_content['category'] ?? '']
    ?? SITE_IMAGE;
$meta['image'] = SITE_URL . '/' . ltrim($image, '/');
// Größe nur angeben, wenn es eines der vorbereiteten 1200x630-Bilder ist
$meta['image_sized'] = !isset($content_meta['image']);
// Für Vorschaukarten den reinen Titel ohne " | suska.info"
$meta['og_title'] = !empty($current_content['title']) && $content_type !== 'home'
    ? $current_content['title']
    : ($content_type === 'blog_overview' ? t('Suska-Blog') : SITE_TITLE);
$meta['published'] = '';
if ($content_type === 'post' && preg_match('/^\d{4}-\d{2}-\d{2}/', $current_content['date'] ?? '', $m)) {
    $meta['published'] = $m[0];
}
?>
<!DOCTYPE html>
<html lang="<?= LANG ?>" data-bs-theme="dark" id="html-root">
<head id="head-element">
    <meta charset="UTF-8" id="meta-charset">
    <meta name="viewport" content="width=device-width, initial-scale=1.0" id="meta-viewport">
    <title id="page-title"><?= htmlspecialchars($meta['title']) ?></title>
    <meta name="description" content="<?= htmlspecialchars($meta['description']) ?>" id="meta-description">
    <meta name="robots" content="<?= $meta['robots'] ?>">
    <meta name="author" content="ragnar">
    <meta name="theme-color" content="#17191a">
    <?php if ($meta['canonical'] !== ''): ?>
    <link rel="canonical" href="<?= htmlspecialchars($meta['canonical']) ?>">
    <?php if (!$is_untranslated): ?>
    <link rel="alternate" hreflang="de" href="<?= htmlspecialchars(SITE_URL . '/' . page_url(implode('/', $path_parts), 'de')) ?>">
    <link rel="alternate" hreflang="en" href="<?= htmlspecialchars(SITE_URL . '/' . page_url(implode('/', $path_parts), 'en')) ?>">
    <?php endif; ?>
    <?php endif; ?>

    <!-- Open Graph (Mastodon, Facebook, Messenger, ...) -->
    <meta property="og:site_name" content="<?= htmlspecialchars(SITE_TITLE) ?>">
    <meta property="og:locale" content="<?= LANG === 'en' ? 'en_US' : 'de_DE' ?>">
    <meta property="og:type" content="<?= $meta['og_type'] ?>">
    <meta property="og:title" content="<?= htmlspecialchars($meta['og_title']) ?>">
    <meta property="og:description" content="<?= htmlspecialchars($meta['description']) ?>">
    <?php if ($meta['canonical'] !== ''): ?>
    <meta property="og:url" content="<?= htmlspecialchars($meta['canonical']) ?>">
    <?php endif; ?>
    <meta property="og:image" content="<?= htmlspecialchars($meta['image']) ?>">
    <?php if ($meta['image_sized']): ?>
    <meta property="og:image:width" content="1200">
    <meta property="og:image:height" content="630">
    <?php endif; ?>
    <?php if ($meta['published'] !== ''): ?>
    <meta property="article:published_time" content="<?= $meta['published'] ?>">
    <?php endif; ?>

    <!-- Twitter/X und Co. -->
    <meta name="twitter:card" content="summary_large_image">
    <meta name="twitter:title" content="<?= htmlspecialchars($meta['og_title']) ?>">
    <meta name="twitter:description" content="<?= htmlspecialchars($meta['description']) ?>">
    <meta name="twitter:image" content="<?= htmlspecialchars($meta['image']) ?>">

    <!-- Mastodon: Profil-Verknüpfung (verified link) -->
    <link rel="me" href="https://mastodon.social/@zwangseinweisung">

    <link rel="apple-touch-icon" sizes="180x180" href="/apple-touch-icon.png">
    <link rel="icon" type="image/svg+xml" href="data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 16 16'><path fill='currentColor' d='M5 5.5a.5.5 0 0 1 .5-.5h5a.5.5 0 0 1 .5.5v5a.5.5 0 0 1-.5.5h-5a.5.5 0 0 1-.5-.5z'/><path fill='currentColor' d='M8 1a7 7 0 1 0 0 14A7 7 0 0 0 8 1m1 3.5H7.5A1.5 1.5 0 0 0 6 5.5v5A1.5 1.5 0 0 0 7.5 12H9z'/></svg>" id="favicon-link">


    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" integrity="sha384-QWTKZyjpPEjISv5WaRU9OFeRpok6YctnYmDr5pNlyT2bRjXh0JMhjY6hW+ALEwIH" crossorigin="anonymous" id="link-bootstrap-css">
    
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" id="link-bootstrap-icons">
    
    <link rel="stylesheet" href="assets/styles/styles.css?v=<?= filemtime(__DIR__ . '/assets/styles/styles.css') ?>" id="link-custom-styles"> 

</head>
<body id="body-root">
    <a href="#main-content" class="skip-link visually-hidden-focusable" id="skip-to-content-link"><?= t('Direkt zum Inhalt springen') ?></a>
    
    <nav class="navbar navbar-expand-lg sticky-top navbar-glass shadow container" data-bs-theme="dark" id="site-navigation" aria-label="<?= t('Hauptnavigation des Blogs') ?>">
        <div class="container" id="nav-container"> 
            <a class="navbar-brand text-white brand-retro" href="index.php" id="site-brand">
                <i class="bi bi-cpu" id="brand-icon"></i> 
                <?= SITE_BRAND ?>
            </a>
            <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#main-menu" aria-controls="main-menu" aria-expanded="false" aria-label="<?= t('Navigation umschalten') ?>" id="nav-toggler-button">
                <span class="navbar-toggler-icon" id="nav-toggler-icon"></span>
            </button>
            <div class="collapse navbar-collapse" id="main-menu">
                <ul class="navbar-nav me-auto" id="nav-links-left">
                    
                    <li class="nav-item" id="nav-link-blog">
                        <a class="nav-link text-light<?= ($path_parts[0] ?? '') === 'blog' ? ' active' : '' ?>" href="?p=blog" id="link-blog">Blog</a>
                    </li>
                    
                    <?php foreach ($pages_menu as $category => $items): ?>
                        <li class="nav-item dropdown" id="nav-dropdown-<?= htmlspecialchars($category) ?>">
                            <a class="nav-link dropdown-toggle text-light<?= ($path_parts[0] ?? '') === $category ? ' active' : '' ?>" href="#" role="button" data-bs-toggle="dropdown" aria-expanded="false" id="dropdown-toggle-<?= htmlspecialchars($category) ?>">
                                <?= htmlspecialchars(category_label($category)) ?>
                            </a>
                            <ul class="dropdown-menu" id="dropdown-menu-<?= htmlspecialchars($category) ?>">
                                <?php foreach ($items as $item): ?>
                                    <li id="dropdown-item-<?= htmlspecialchars($item['slug']) ?>"><a class="dropdown-item" href="?p=<?= htmlspecialchars($item['slug']) ?>">
                                        <?= htmlspecialchars($item['menu_title']) ?>
                                    </a></li>
                                <?php endforeach; ?>
                            </ul>
                        </li>
                    <?php endforeach; ?>
                </ul>
                
                <ul class="navbar-nav ms-auto align-items-center" id="nav-links-right">
                    <?php // Sprachumschalter: dieselbe Seite in der anderen Sprache ?>
                    <?php $other_lang = LANG === 'en' ? 'de' : 'en'; ?>
                    <li class="nav-item me-2" id="language-switcher">
                        <a class="nav-link text-light text-nowrap" hreflang="<?= $other_lang ?>" lang="<?= $other_lang ?>"
                           href="./<?= htmlspecialchars(page_url($meta['status'] === 404 ? '' : implode('/', $path_parts), $other_lang)) ?>"
                           title="<?= LANG === 'en' ? 'Diese Seite auf Deutsch' : 'This page in English' ?>"><i class="bi bi-translate" aria-hidden="true"></i> <?= strtoupper($other_lang) ?></a>
                    </li>
                    
                    <?php if ($last_post): ?>
                        <li class="nav-item d-flex align-items-center me-3" id="last-post-link">
                            <span class="badge text-bg-warning me-2 small" id="badge-new-post"><?= t('Neu!') ?></span>
                            <a class="nav-link text-light p-0" href="?p=blog/<?= htmlspecialchars($last_post['slug']) ?>" 
                               title="<?= t('Neuester Beitrag:') ?> <?= htmlspecialchars($last_post['title']) ?>" id="link-last-post">
                                <?= htmlspecialchars(mb_strimwidth($last_post['title'], 0, 30, '...')) ?>
                            </a>
                        </li>
                    <?php endif; ?>
                    
                    <li class="nav-item" data-bs-toggle="tooltip" data-bs-placement="bottom" title="<?= t('Theme wechseln (Hell/Dunkel)') ?>" id="theme-control">
                        <div class="form-check form-switch" id="theme-switcher-wrapper">
                            <input class="form-check-input" type="checkbox" id="theme-switcher">
                            <label class="form-check-label" for="theme-switcher" id="theme-switcher-label"></label>
                        </div>
                    </li>
                </ul>
            </div>
        </div>
    </nav>
    <?php if (isset($current_content['type']) && ($current_content['type'] === 'home' || $current_content['type'] === 'blog_overview')): ?>
        <header class="container-no-padding" id="site-header">
            <?php // Das ganze Headerbild führt zur Startseite ?>
            <a class="header-jumbotron mt-3 mb-3" href="<?= LANG === 'en' ? '/?lang=en' : '/' ?>" id="jumbotron-wrapper">
                <div class="header-content" id="jumbotron-text-wrapper"> 
                    <div class="header-kicker" id="jumbotron-kicker">FPGA · Atari · Open Source</div>
                    <h1 class="display-4 fw-bold text-retro-cursor" id="jumbotron-title">
                        <?= $current_content['type'] === 'blog_overview' ? t('Suska-Blog') : t('Willkommen') ?>
                    </h1>
                    <p class="lead text-shadow-sm" id="jumbotron-subtitle">
                        <?= $current_content['type'] === 'blog_overview' ? t('Aktuelle Beiträge über meine Suska-Reise') : t('Unabhängige Dokumentation der Suska-Computer') ?>
                    </p>
                </div>
            </a>
        </header>
        
        <?php if ($current_content['type'] === 'home' && !empty($leadin_content)): ?>
            <section class="container-no-padding mt-4 mb-4" id="leadin-section">
                <div class="col-12 p-3 bg-body-tertiary rounded-3 shadow-sm leadin-text-justify" id="leadin-wrapper">
                    <?= $leadin_content ?>
                </div>
            </section>
        <?php endif; ?>
        
    <?php endif; ?>


    <main class="container-no-padding content" id="main-content"> 
        
        <?php if ($current_content): ?>
            <div class="mt-3 mb-4 col-12" id="content-wrapper">
                
                <?php if ($current_content['type'] === 'blog_overview'): ?>
                    <?php $active_tag = $current_content['tag'] ?? ''; ?>
                    <?php if ($active_tag !== ''): ?>
                        <div class="d-flex flex-wrap justify-content-between align-items-center gap-2 mb-3" id="tag-filter">
                            <h2 class="h4 mb-0" id="tag-filter-title"><?= htmlspecialchars($current_content['title']) ?></h2>
                            <a href="?p=blog" class="btn btn-sm btn-outline-secondary" id="button-clear-tag"><i class="bi bi-x-lg" aria-hidden="true"></i> <?= t('Alle Beiträge') ?></a>
                        </div>
                    <?php endif; ?>
                    <section class="row gx-0" id="post-list">
                        <?php foreach ($posts as $index => $post): ?>
                            <article class="col-12 mb-4" id="post-<?= htmlspecialchars($post['slug']) ?>">
                                <div class="card shadow-sm" id="card-<?= htmlspecialchars($post['slug']) ?>">
                                    <div class="card-body d-flex flex-column" id="post-card-body-<?= htmlspecialchars($post['slug']) ?>"> 
                                        
                                        <h2 class="card-title" id="post-title-<?= htmlspecialchars($post['slug']) ?>">
                                            <a href="?p=blog/<?= htmlspecialchars($post['slug']) ?>" class="post-title-link" id="link-post-<?= htmlspecialchars($post['slug']) ?>">
                                                <?= htmlspecialchars($post['title']) ?>
                                            </a>
                                        </h2>
                                        <h6 class="card-subtitle mb-2 text-muted" id="post-date-<?= htmlspecialchars($post['slug']) ?>"><?= htmlspecialchars($post['date']) ?></h6>
                                        <hr id="post-hr-<?= htmlspecialchars($post['slug']) ?>">
                                        <div class="card-text flex-grow-1" id="post-excerpt-<?= htmlspecialchars($post['slug']) ?>">
                                            <?= htmlspecialchars($post['excerpt']) ?>
                                        </div>
                                        
                                        <div class="mt-3 d-flex justify-content-between align-items-end gap-3" id="read-more-wrapper-<?= htmlspecialchars($post['slug']) ?>">
                                            <div class="tag-list"><?= render_tags($post['tags'], $all_tags, false, $active_tag) ?></div>
                                            <a href="?p=blog/<?= htmlspecialchars($post['slug']) ?>" class="btn btn-sm btn-primary flex-shrink-0" aria-label="<?= t('Weiterlesen') ?>: <?= htmlspecialchars($post['title']) ?>" id="button-read-more-<?= htmlspecialchars($post['slug']) ?>"><?= t('Weiterlesen') ?></a>
                                        </div>
                                        
                                    </div>
                                </div>
                            </article>
                        <?php endforeach; ?>
                    </section> <?php else: ?>
                    <?php
                        $toc = $current_content['toc'] ?? [];
                        $show_toc = count(array_filter($toc, function ($t) { return $t['level'] === 2; })) >= 3;
                        $category_label = !empty($current_content['category'])
                            ? category_label($current_content['category']) : '';

                        // Seitenleisten-Widgets aus dem Frontmatter:
                        //   siehe: Kategorie/seite, Kategorie/seite   (Linktitel kommen aus dem Menü)
                        //   hinweis: Text, Markdown-Links erlaubt
                        $page_meta = $current_content['meta'] ?? [];
                        $os_hint = $page_meta['os'] ?? '';
                        $see_also = [];
                        foreach (array_filter(array_map('trim', explode(',', $page_meta['siehe'] ?? ''))) as $slug) {
                            $label = $slug;
                            foreach ($pages_menu as $items) {
                                foreach ($items as $item) {
                                    if ($item['slug'] === $slug) { $label = $item['title']; }
                                }
                            }
                            $see_also[] = ['slug' => $slug, 'title' => $label];
                        }
                        $page_note = isset($page_meta['hinweis']) ? $Parsedown->line($page_meta['hinweis']) : '';
                        $has_widgets = $see_also || $page_note !== '';
                        $has_sidebar = $show_toc || $has_widgets;

                        $render_widgets = function ($with_os) use ($os_hint, $see_also, $page_note) {
                            ob_start(); ?>
                            <?php if ($with_os && $os_hint !== ''): ?>
                                <section class="widget widget-os">
                                    <div class="widget-title"><i class="bi bi-display" aria-hidden="true"></i> System</div>
                                    <?php if ($os_hint === 'quartus'): ?>
                                        <div class="widget-os-row"><span class="os-icons" aria-hidden="true"><i class="bi bi-ubuntu"></i><i class="bi bi-windows"></i></span> <?= t('Linux und Windows') ?></div>
                                        <div class="widget-muted"><?= t('kein Quartus für macOS/*BSD') ?></div>
                                    <?php else: ?>
                                        <div class="widget-os-row"><span class="os-icons" aria-hidden="true"><i class="bi bi-ubuntu"></i><i class="bi bi-apple"></i></span> Linux</div>
                                        <div class="widget-muted"><?= t('*BSD/macOS mit Anpassungen, kein Windows') ?></div>
                                    <?php endif; ?>
                                </section>
                            <?php endif; ?>
                            <?php if ($page_note !== ''): ?>
                                <section class="widget widget-note">
                                    <div class="widget-title"><i class="bi bi-info-circle" aria-hidden="true"></i> <?= t('Hinweis') ?></div>
                                    <div><?= $page_note ?></div>
                                </section>
                            <?php endif; ?>
                            <?php if ($see_also): ?>
                                <section class="widget">
                                    <div class="widget-title"><i class="bi bi-link-45deg" aria-hidden="true"></i> <?= t('Siehe auch') ?></div>
                                    <ul class="widget-links">
                                        <?php foreach ($see_also as $link): ?>
                                            <li><a href="?p=<?= htmlspecialchars($link['slug']) ?>"><?= htmlspecialchars($link['title']) ?></a></li>
                                        <?php endforeach; ?>
                                    </ul>
                                </section>
                            <?php endif; ?>
                            <?php return ob_get_clean();
                        };
                    ?>
                    <div class="card shadow-sm content-card" id="single-content-card">
                    <div class="row gx-0" id="content-row">
                    <article class="<?= $has_sidebar ? 'col-lg-9' : 'col-12' ?>" id="single-content">
                        <div class="card-body" id="single-content-body">
                            
                            <?php if (!empty($current_content['title'])): ?>
                                <header class="page-header" id="content-header">
                                    <?php if ($category_label !== ''): ?>
                                        <div class="page-kicker" id="content-category">
                                            <i class="bi bi-<?= strpos($current_content['category'], 'Suska') === 0 ? 'cpu' : 'journal-text' ?>" aria-hidden="true"></i>
                                            <?= htmlspecialchars($category_label) ?>
                                        </div>
                                    <?php elseif ($current_content['type'] === 'post'): ?>
                                        <div class="page-kicker" id="content-category"><i class="bi bi-pencil-square" aria-hidden="true"></i> Blog</div>
                                    <?php endif; ?>
                                    <h1 class="card-title page-title" id="content-title"><?= htmlspecialchars($current_content['title']) ?></h1>
                                    <?php if ($current_content['type'] === 'post'): ?>
                                        <div class="page-subtitle" id="content-date"><i class="bi bi-calendar3" aria-hidden="true"></i> <?= htmlspecialchars($current_content['date']) ?></div>
                                    <?php elseif (!empty($current_content['meta']['description'])): ?>
                                        <p class="page-subtitle" id="content-description"><?= htmlspecialchars($current_content['meta']['description']) ?></p>
                                    <?php endif; ?>
                                </header>
                            <?php endif; ?>

                            <?php // Betriebssystem-Hinweis, per Frontmatter "os: linux" oder "os: quartus" ?>
                            <?php if ($os_hint === 'linux'): ?>
                                <div class="os-banner" role="note" id="os-banner">
                                    <div class="os-icons" aria-hidden="true"><i class="bi bi-ubuntu"></i><i class="bi bi-apple"></i></div>
                                    <div><?= t('<strong>Geschrieben für Linux.</strong> Unter *BSD und macOS klappt es mit etwas Gebastel: andere Gerätenamen (z.&nbsp;B. <code>/dev/cu.usbserial-…</code> statt <code>/dev/ttyUSB0</code>) und eine andere Paketverwaltung. Windows wird hier nicht beschrieben.') ?></div>
                                </div>
                            <?php elseif ($os_hint === 'quartus'): ?>
                                <div class="os-banner" role="note" id="os-banner">
                                    <div class="os-icons" aria-hidden="true"><i class="bi bi-ubuntu"></i><i class="bi bi-windows"></i></div>
                                    <div><?= t('<strong>Quartus gibt es nur für Linux und Windows.</strong> Unter macOS und *BSD läuft es nicht. Dort tauscht man den Core über die <a href="?p=Dokumentation/fpga-shell">FPGA-Shell</a> oder nimmt eine virtuelle Maschine mit Linux oder Windows.') ?></div>
                                </div>
                            <?php endif; ?>

                            <?php if ($has_widgets): ?>
                                <div class="widgets-inline d-lg-none" id="widgets-inline"><?= $render_widgets(false) ?></div>
                            <?php endif; ?>

                            <?php if ($show_toc): ?>
                                <details class="toc-inline d-lg-none" id="toc-inline">
                                    <summary><i class="bi bi-list-ul" aria-hidden="true"></i> <?= t('Inhalt') ?></summary>
                                    <ul>
                                        <?php foreach ($toc as $t): if ($t['level'] !== 2) continue; ?>
                                            <li><a href="#<?= htmlspecialchars($t['id']) ?>"><?= htmlspecialchars($t['label']) ?></a></li>
                                        <?php endforeach; ?>
                                    </ul>
                                </details>
                            <?php endif; ?>
                            
                            <?php if ($is_untranslated): ?>
                                <div class="os-banner" role="note" id="untranslated-banner">
                                    <div class="os-icons" aria-hidden="true"><i class="bi bi-translate"></i></div>
                                    <div><strong>Not translated yet.</strong> This page is only available in German so far.</div>
                                </div>
                            <?php endif; ?>

                            <div<?= $is_untranslated ? ' lang="de"' : '' ?> class="card-text<?= $current_content['type'] === 'home' ? ' home-section' : '' ?>" id="content-text-body">
                                <?= $current_content['body'] ?>
                            </div>
                            <?php if (!empty($current_content['tags'])): ?>
                                <nav class="tag-list mt-4 pt-3 border-top" id="post-tags" aria-label="<?= t('Schlagwörter') ?>">
                                    <i class="bi bi-tags" aria-hidden="true"></i>
                                    <?= render_tags($current_content['tags'], $all_tags) ?>
                                </nav>
                            <?php endif; ?>
                            <?php if ($current_content['type'] === 'post'): ?>
                                <a href="?p=blog" class="btn btn-sm btn-outline-secondary mt-3" id="button-back-to-blog"><?= t('← Zurück zur Blog-Übersicht') ?></a>
                            <?= $current_content['comments'] ?? '' ?>
                            <?php endif; ?>

                        </div>
                    </article>
                    <?php if ($has_sidebar): ?>
                        <aside class="col-lg-3 d-none d-lg-block toc-col" id="toc-sidebar" aria-label="<?= t('Seitenleiste') ?>">
                            <?php if ($has_widgets || $os_hint !== ''): ?>
                                <div class="sidebar-widgets"><?= $render_widgets(true) ?></div>
                            <?php endif; ?>
                            <?php if ($show_toc): ?>
                            <nav class="toc" id="toc-nav" aria-label="<?= t('Inhaltsverzeichnis') ?>">
                                <div class="toc-title"><?= t('Inhalt') ?></div>
                                <?php foreach ($toc as $t): ?>
                                    <a class="toc-link toc-h<?= $t['level'] ?>" href="#<?= htmlspecialchars($t['id']) ?>"><?= htmlspecialchars($t['label']) ?></a>
                                <?php endforeach; ?>
                                <a class="toc-link toc-top" href="#body-root"><i class="bi bi-arrow-up" aria-hidden="true"></i> <?= t('nach oben') ?></a>
                            </nav>
                            <?php endif; ?>
                        </aside>
                    <?php endif; ?>
                    </div>
                    </div>
                <?php endif; ?>

            </div>
        <?php endif; ?>
    </main>
    <footer class="footer mt-auto py-3 bg-dark bg-gradient border-top container" id="site-footer">
        <div class="container text-light" id="footer-container">
            <div class="row d-flex align-items-center" id="footer-content-row">
                
                <div class="col-4 text-start small d-flex" id="footer-social-col">
                    
                    <a href="https://mastodon.social/@zwangseinweisung" target="_blank" rel="noopener noreferrer" 
                       class="text-decoration-none text-light border border-1 border-light-subtle rounded-3 p-1 me-2 footer-social-button" 
                       data-bs-toggle="tooltip" data-bs-placement="top" title="<?= t('Folge mir auf Mastodon') ?>"
                       aria-label="<?= t('Mastodon Profil (öffnet in neuem Fenster)') ?>" id="link-mastodon">
                        <i class="bi bi-mastodon fs-5" id="icon-mastodon"></i>
                    </a>
                    
                    <a href="https://git.theragnarbay.org/explore/repos" target="_blank" rel="noopener noreferrer" 
                       class="text-decoration-none text-light border border-1 border-light-subtle rounded-3 p-1 footer-social-button" 
                       data-bs-toggle="tooltip" data-bs-placement="top" title="<?= t('Quellcode (Git Repository)') ?>"
                       aria-label="<?= t('Git Repository (öffnet in neuem Fenster)') ?>" id="link-git">
                        <i class="bi bi-git fs-5" id="icon-git"></i>
                    </a>
                    
                </div>
                
                <div class="col-4 text-center" id="footer-motto-col">
                    <h4 class="colorcycle mb-0" id="footer-motto-text">
                        !!! Have Fun !!!
                    </h4>
                </div>
                
                <div class="col-4 text-end small" id="footer-copyright-col">
                    &copy; <span id="copyright-year"><?= date("Y") ?></span> <?= t('Minimalistisches PHP CMS.') ?>
                </div>
                
            </div>
            <p class="text-center small mt-3 mb-0" id="footer-origin"><?= t('Unabhängiges, privates Hobbyprojekt. Das originale Suska-Projekt stammt von Wolfgang Förster: <a class="link-light" href="https://experiment-s.de/de/" target="_blank" rel="noopener">experiment-S</a>') ?></p>
        </div>
    </footer>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js" integrity="sha384-YvpcrYf0tY3lHB60NNkmXc5s9fDVZLESaAA55NDzOxhy9GkcIdslK1eN7N6jIeHz" crossorigin="anonymous" id="script-bootstrap-js"></script>
    
    <script src="assets/scripts/theme-switcher.js" id="script-theme-switcher"></script>
    <script src="assets/scripts/site.js?v=<?= filemtime(__DIR__ . '/assets/scripts/site.js') ?>" id="script-site"></script>
    
    <script id="script-tooltip-init">
        document.addEventListener('DOMContentLoaded', function () {
            // Wählt alle Elemente aus, die Tooltips verwenden
            var tooltipTriggerList = [].slice.call(document.querySelectorAll('[data-bs-toggle="tooltip"]'));
            
            // Initialisiert die Tooltips
            var tooltipList = tooltipTriggerList.map(function (tooltipTriggerEl) {
                return new bootstrap.Tooltip(tooltipTriggerEl);
            });
        });
    </script>

</body>
</html>