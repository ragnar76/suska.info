#!/usr/bin/env python3
"""Prüft die zweisprachige Webseite vor einem Release.

- Gibt es zu jeder deutschen Seite eine englische (und keine verwaisten)?
- Ist die deutsche Seite neuer als die englische (letzter Commit)?
- Stimmen Codeblöcke, Tabellenzeilen, Bilder, Zahlen in Code und externe Links überein?
- Gehen alle internen Links und Sprungmarken in beiden Sprachen?

Aufruf: ./check_lang.py      (startet kurz einen lokalen PHP-Server)
"""
import html, pathlib, re, socket, subprocess, sys, time, urllib.parse, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent
WEB = ROOT / 'html'
problems = []


def pairs():
    for de in sorted([*WEB.glob('pages/*/*.md'), *WEB.glob('blogs/*.md'), *WEB.glob('assets/templates/*.md')]):
        rel = de.relative_to(WEB).as_posix()
        yield rel, de, WEB / 'en' / re.sub('^assets/', '', rel)


def commit_time(path):
    """Zeit des letzten Commits, bei offenen Änderungen jetzt."""
    rel = path.relative_to(ROOT).as_posix()
    if subprocess.run(['git', 'status', '--porcelain', '--', rel], cwd=ROOT, capture_output=True, text=True).stdout:
        return time.time()
    out = subprocess.run(['git', 'log', '-1', '--format=%ct', '--', rel], cwd=ROOT, capture_output=True, text=True).stdout
    return int(out or 0)


def facts(text):
    """Was in beiden Sprachen gleich sein muss."""
    return {
        'Überschriften': len(re.findall(r'^#+ ', text, re.M)),
        'Tabellenzeilen': len(re.findall(r'^\s*\|', text, re.M)),
        'Codeblöcke': len(re.findall(r'^\s*```', text, re.M)),
        'Bilder': sorted(re.findall(r'src="([^"]+)"', text)),
        'externe Links': sorted(set(re.findall(r'https?://[^\s)"<>]+',
                                               # experiment-S ist zweisprachig: /en/ zählt wie /de/
                                               text.replace('experiment-s.de/en/', 'experiment-s.de/de/')))),
        'Hexwerte': sorted(re.findall(r'\b0x[0-9A-Fa-f]+', text)),
        'interne Links': sorted(re.findall(r'\?p=([^)"#\s]+)', text)),
        'Frontmatter': re.findall(r'^(?:status|order|os|siehe|tags): .*$', text, re.M),
    }


expected = set()
for rel, de, en in pairs():
    expected.add(en)
    if not en.exists():
        problems.append(f'{rel}: englische Fassung fehlt')
        continue
    # Eine Minute Toleranz für gleichzeitig geänderte Dateien
    if commit_time(de) > commit_time(en) + 60:
        problems.append(f'{rel}: deutsche Seite ist neuer als die englische')
    a, b = facts(de.read_text()), facts(en.read_text())
    for key in a:
        if a[key] != b[key]:
            detail = f'{a[key]} / {b[key]}'
            if isinstance(a[key], list):
                detail = f'nur de {[x for x in a[key] if x not in b[key]]}, nur en {[x for x in b[key] if x not in a[key]]}'
            problems.append(f'{rel}: {key} verschieden: {detail}')
for en in (WEB / 'en').rglob('*.md'):
    if en not in expected:
        problems.append(f'{en.relative_to(WEB)}: kein deutsches Gegenstück')

with socket.socket() as s:
    s.bind(('127.0.0.1', 0))
    port = s.getsockname()[1]
server = subprocess.Popen(['php', '-S', f'127.0.0.1:{port}', '-t', str(WEB)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
base = f'http://127.0.0.1:{port}/'
cache = {}


def fetch(url):
    if url not in cache:
        try:
            with urllib.request.urlopen(base + url) as r:
                cache[url] = (r.status, r.read().decode())
        except urllib.error.HTTPError as e:
            cache[url] = (e.code, e.read().decode())
    return cache[url]


try:
    for _ in range(50):
        try:
            socket.create_connection(('127.0.0.1', port), 0.2).close()
            break
        except OSError:
            time.sleep(0.1)
    todo, seen = ['', '?lang=en'], set()
    while todo:
        url = todo.pop()
        if url in seen:
            continue
        seen.add(url)
        status, body = fetch(url)
        if status != 200:
            problems.append(f'{url}: HTTP {status}')
            continue
        if re.search(r'<b>(Warning|Notice|Deprecated|Fatal error)</b>', body):
            problems.append(f'{url}: PHP-Meldung')
        if 'id="untranslated-banner"' in body:
            problems.append(f'{url}: nicht übersetzt')
        for a in re.findall(r'<a\b[^>]*>', body):
            m = re.search(r'href="([^"]*)"', a)
            href = html.unescape(m[1]) if m else ''
            if not href or re.match(r'https?:|mailto:', href) or href == '#':
                continue
            path, _, frag = href.partition('#')
            path = path.removeprefix('./').removeprefix('index.php')
            if href.startswith('#'):
                path = url
            path = urllib.parse.quote(path, safe='?=&/%')
            if ('lang=en' in url) != ('lang=en' in path) and 'hreflang' not in a:
                problems.append(f'{url}: Link {href} verlässt die Sprache')
            st, target = fetch(path)
            if st != 200:
                problems.append(f'{url}: toter Link {href}')
            elif frag and f'id="{frag}"' not in target:
                problems.append(f'{url}: Sprungmarke fehlt: {href}')
            todo.append(path)
finally:
    server.terminate()

print('\n'.join(dict.fromkeys(problems)) or 'Alles in Ordnung.')
print(f'{len(expected)} Dateien, {len(seen)} Adressen geprüft.')
sys.exit(bool(problems))
