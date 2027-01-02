<?php
// ----------------------------------------------------
// Blog-Kommentare mit Freischaltung
//
// Jeder Kommentar ist eine JSON-Datei. Die Ordner liegen bewusst NEBEN html/, damit
// sie nicht über das Web abrufbar sind und deploy.sh sie nicht löscht:
//   comments/pending/   wartet auf Freischaltung
//   comments/approved/  ist online
//   comments/used/      verbrauchte Captchas (leere Dateien, werden nach Ablauf gelöscht)
//   comments/secret     Schlüssel für das Captcha, entsteht von selbst
// Angelegt werden die Ordner mit "./comments.sh setup". Fehlen sie, gibt es keine Kommentare.
// Freigeschaltet und gelöscht wird mit ./comments.sh, es gibt keine Verwaltung im Web.
//
// Gespeichert werden nur Name (freiwillig), Text, Zeitpunkt, Sprache und Beitrag,
// keine IP-Adresse, keine E-Mail-Adresse und kein Cookie.
// ----------------------------------------------------

define('COMMENTS_DIR', getenv('SUSKA_COMMENTS_DIR') ?: dirname(__DIR__, 3) . '/comments');
const COMMENT_MAX_NAME = 60;
const COMMENT_MAX_TEXT = 4000;
const COMMENT_MAX_LINKS = 2;
const COMMENT_MAX_PENDING = 200;   // Schutz vor Spamwellen: danach ist das Formular zu
const CAPTCHA_MIN_SECONDS = 4;     // schneller füllt kein Mensch das Formular aus
const CAPTCHA_MAX_SECONDS = 7200;

function comments_enabled() {
    foreach (['pending', 'approved', 'used'] as $dir) {
        if (!is_dir(COMMENTS_DIR . "/$dir") || !is_writable(COMMENTS_DIR . "/$dir")) {
            return false;
        }
    }
    return comments_secret() !== '';
}

/** Schlüssel für die Captcha-Signatur, wird beim ersten Aufruf erzeugt */
function comments_secret() {
    static $secret = null;
    if ($secret === null) {
        $file = COMMENTS_DIR . '/secret';
        if (!is_file($file) && is_writable(COMMENTS_DIR) && ($handle = @fopen($file, 'x'))) {
            chmod($file, 0600);
            fwrite($handle, bin2hex(random_bytes(32)));
            fclose($handle);
        }
        $secret = (string)@file_get_contents($file);
        $secret = strlen($secret) === 64 ? $secret : '';
    }
    return $secret;
}

function comments_sign(...$parts) {
    return hash_hmac('sha256', implode('|', $parts), comments_secret());
}

/**
 * Rechenaufgabe in Worten. Das Token enthält Zeit, Zufallswert und zwei Signaturen:
 * eine beweist, dass es von hier stammt, die andere enthält die richtige Antwort.
 */
function captcha_create($post) {
    $numbers = LANG === 'en'
        ? ['', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine']
        : ['', 'eins', 'zwei', 'drei', 'vier', 'fünf', 'sechs', 'sieben', 'acht', 'neun'];
    $a = random_int(1, 9);
    $b = random_int(1, 9);
    $plus = $a <= $b || random_int(0, 1);
    $time = time();
    $nonce = bin2hex(random_bytes(12));
    return [
        'question' => sprintf(t($plus ? 'Wie viel ist %s plus %s?' : 'Wie viel ist %s minus %s?'), $numbers[$a], $numbers[$b]),
        'token' => implode('-', [$time, $nonce, comments_sign('token', $time, $nonce, $post),
            comments_sign('answer', $time, $nonce, $post, $plus ? $a + $b : $a - $b)])
    ];
}

/** Prüft die Antwort. Jedes Token gilt nur für einen einzigen Versuch. Rückgabe: Fehlertext oder '' */
function captcha_check($post, $token, $answer) {
    if (!preg_match('/^(\d{1,12})-([0-9a-f]{24})-([0-9a-f]{64})-([0-9a-f]{64})$/D', $token, $m)
        || !hash_equals(comments_sign('token', $m[1], $m[2], $post), $m[3])) {
        return 'Das Formular ist ungültig. Bitte versuche es noch einmal.';
    }
    $age = time() - (int)$m[1];
    if ($age > CAPTCHA_MAX_SECONDS) {
        return 'Das Formular ist abgelaufen. Bitte löse die neue Aufgabe.';
    }
    foreach (glob(COMMENTS_DIR . '/used/*') as $file) {
        if (@filemtime($file) < time() - CAPTCHA_MAX_SECONDS - 60) {
            @unlink($file);
        }
    }
    $handle = @fopen(COMMENTS_DIR . '/used/' . $m[2], 'x');
    if (!$handle) {
        return 'Das Formular wurde schon abgeschickt. Bitte löse die neue Aufgabe.';
    }
    fclose($handle);
    if ($age < CAPTCHA_MIN_SECONDS) {
        return 'Das ging sehr schnell. Bitte löse die neue Aufgabe.';
    }
    if (!preg_match('/^\d{1,2}$/D', $answer) || !hash_equals(comments_sign('answer', $m[1], $m[2], $post, (int)$answer), $m[4])) {
        return 'Die Antwort auf die Rechenaufgabe stimmt nicht. Bitte löse die neue Aufgabe.';
    }
    return '';
}

/** Textfeld aus dem Formular, ohne Steuer- und unsichtbare Richtungszeichen */
function comment_input($key) {
    $value = $_POST[$key] ?? '';
    if (!is_string($value) || !mb_check_encoding($value, 'UTF-8')) {
        return '';
    }
    $value = str_replace(["\r\n", "\r"], "\n", $value);
    return trim(preg_replace('/[^\P{C}\n\t\x{200D}]/u', '', $value));
}

/** Nimmt einen Kommentar an. Rückgabe: Fehlertext oder '' */
function comment_submit($post) {
    $name = preg_replace('/\s+/u', ' ', comment_input('name'));
    $text = preg_replace("/\n{3,}/", "\n\n", comment_input('text'));

    $error = captcha_check($post, comment_input('token'), comment_input('answer'));
    if ($error !== '') {
        return $error;
    }
    // Für Menschen unsichtbares Feld, das nur Bots ausfüllen
    if (comment_input('homepage') !== '') {
        return 'Das Formular ist ungültig. Bitte versuche es noch einmal.';
    }
    if ($text === '') {
        return 'Bitte schreib noch einen Kommentar.';
    }
    if (mb_strlen($text) > COMMENT_MAX_TEXT || mb_strlen($name) > COMMENT_MAX_NAME) {
        return 'Der Name oder der Kommentar ist zu lang.';
    }
    if (preg_match_all('#https?://|www\.#i', $text . ' ' . $name) > COMMENT_MAX_LINKS) {
        return 'Bitte höchstens zwei Links pro Kommentar.';
    }
    if (count(glob(COMMENTS_DIR . '/pending/*.json')) >= COMMENT_MAX_PENDING) {
        return 'Gerade warten zu viele Kommentare auf Freischaltung. Bitte versuche es später noch einmal.';
    }

    $id = gmdate('Ymd-His') . '-' . bin2hex(random_bytes(3));
    $json = json_encode(['post' => $post, 'time' => time(), 'lang' => LANG, 'name' => $name, 'text' => $text],
        JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRETTY_PRINT);
    // Erst unter anderem Namen schreiben, damit nie eine halbe Datei sichtbar ist
    $file = COMMENTS_DIR . "/pending/$id.json";
    if (@file_put_contents("$file.tmp", $json) !== strlen($json) || !@rename("$file.tmp", $file)) {
        @unlink("$file.tmp");
        return 'Der Kommentar konnte nicht gespeichert werden. Bitte versuche es später noch einmal.';
    }
    return '';
}

/** Freigeschaltete Kommentare eines Beitrags, ältester zuerst */
function comments_approved($post) {
    $comments = [];
    foreach (glob(COMMENTS_DIR . '/approved/*.json') as $file) {
        $comment = json_decode((string)@file_get_contents($file), true);
        if (is_array($comment) && ($comment['post'] ?? '') === $post) {
            $comments[basename($file, '.json')] = $comment;
        }
    }
    ksort($comments);
    return $comments;
}

/** Kommentare und Formular unter einem Beitrag. Alles von Besuchern läuft durch htmlspecialchars. */
function render_comments($post, $error) {
    $comments = comments_approved($post);
    $captcha = captcha_create($post);
    $action = htmlspecialchars(page_url("blog/$post", LANG)) . '#comments';
    $sent = ($_GET['comment'] ?? '') === 'sent';
    ob_start(); ?>
    <section class="comments mt-4 pt-3 border-top" id="comments" aria-labelledby="comments-title">
        <h2 class="h4" id="comments-title"><?= t('Kommentare') ?><?= $comments ? ' (' . count($comments) . ')' : '' ?></h2>
        <?php foreach ($comments as $id => $comment): ?>
            <article class="comment" id="comment-<?= htmlspecialchars($id) ?>">
                <div class="comment-head">
                    <strong><?= htmlspecialchars($comment['name'] !== '' ? $comment['name'] : t('Anonym')) ?></strong>
                    <time datetime="<?= gmdate('Y-m-d', $comment['time']) ?>"><?= gmdate('Y-m-d', $comment['time']) ?></time>
                </div>
                <div class="comment-text"><?= nl2br(htmlspecialchars($comment['text'])) ?></div>
            </article>
        <?php endforeach; ?>
        <?php if ($sent): ?>
            <div class="alert alert-success" role="status"><?= t('Danke! Dein Kommentar ist angekommen und erscheint, sobald ich ihn freigeschaltet habe.') ?></div>
        <?php else: ?>
            <?php if ($error !== ''): ?>
                <div class="alert alert-warning" role="alert"><?= t($error) ?></div>
            <?php elseif (!$comments): ?>
                <p><?= t('Noch keine Kommentare. Schreib doch den ersten!') ?></p>
            <?php endif; ?>
            <form method="post" action="<?= $action ?>" class="comment-form" id="comment-form">
                <input type="hidden" name="token" value="<?= $captcha['token'] ?>">
                <div class="comment-trap" aria-hidden="true">
                    <label>Homepage <input type="text" name="homepage" tabindex="-1" autocomplete="off"></label>
                </div>
                <div class="mb-3">
                    <label class="form-label" for="comment-name"><?= t('Name oder Spitzname (freiwillig)') ?></label>
                    <input class="form-control" id="comment-name" name="name" maxlength="<?= COMMENT_MAX_NAME ?>" autocomplete="nickname" value="<?= htmlspecialchars(comment_input('name')) ?>">
                </div>
                <div class="mb-3">
                    <label class="form-label" for="comment-text"><?= t('Kommentar') ?></label>
                    <textarea class="form-control" id="comment-text" name="text" rows="5" maxlength="<?= COMMENT_MAX_TEXT ?>" required><?= htmlspecialchars(comment_input('text')) ?></textarea>
                </div>
                <div class="mb-3">
                    <label class="form-label" for="comment-answer"><?= t('Spamschutz:') ?> <?= $captcha['question'] ?></label>
                    <input class="form-control comment-answer" id="comment-answer" name="answer" inputmode="numeric" pattern="[0-9]{1,2}" maxlength="2" autocomplete="off" required title="<?= t('Bitte als Zahl eingeben') ?>">
                </div>
                <p class="small" id="comment-privacy"><?= t('<strong>Datenschutz:</strong> Gespeichert werden Name, Kommentar, Zeitpunkt, Sprache und der Beitrag. Name, Kommentar und Datum erscheinen öffentlich, aber erst nach meiner Freischaltung. Abgelehnte Kommentare lösche ich. Deine IP-Adresse wird nicht beim Kommentar gespeichert, sie steht wie bei jedem Seitenaufruf im Protokoll des Webservers. Soll ein Kommentar wieder weg, schreib mir auf <a href="https://mastodon.social/@zwangseinweisung" target="_blank" rel="noopener noreferrer">Mastodon</a>.') ?></p>
                <button type="submit" class="btn btn-primary" aria-describedby="comment-privacy"><?= t('Kommentar abschicken') ?></button>
            </form>
        <?php endif; ?>
    </section>
    <?php return ob_get_clean();
}
