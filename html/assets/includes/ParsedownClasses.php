<?php

class ParsedownClasses extends Parsedown
{
    /** Gesammelte h2/h3-Überschriften für das Inhaltsverzeichnis */
    public $toc = [];

    /** Bereits vergebene Anker-IDs (für eindeutige IDs) */
    private $usedIds = [];

    /** Zitate, deren erstes fettes Wort hiermit beginnt, werden zu Hinweis-Boxen */
    private const CALLOUTS = [
        'achtung'   => 'danger',
        'warnung'   => 'danger',
        'wichtig'   => 'warning',
        'hinweis'   => 'info',
        'info'      => 'info',
        'tipp'      => 'tip',
        // Englische Seiten
        'danger'    => 'danger',
        'warning'   => 'danger',
        'caution'   => 'danger',
        'important' => 'warning',
        'note'      => 'info',
        'tip'       => 'tip',
    ];

    public function text($text)
    {
        $this->toc = [];
        $this->usedIds = [];
        return parent::text($text);
    }

    /**
     * Fügt allen Header-Tags (h1 bis h6) die Klasse mrkdwn-h[level] und eine Anker-ID hinzu.
     * h2 und h3 landen zusätzlich im Inhaltsverzeichnis.
     */
    protected function blockHeader($Line)
    {
        $Block = parent::blockHeader($Line);

        if ($Block) {
            // Extrahiert die Header-Ebene (1 bis 6)
            $level = (int) $Block['element']['name'][1];

            // Setzt die Klasse z.B. mrkdwn-h1
            $Block['element']['attributes']['class'] = 'mrkdwn-h' . $level;

            $raw = $Block['element']['handler']['argument'] ?? '';
            $label = $this->plainText($raw);
            $id = $this->uniqueId($label);
            $Block['element']['attributes']['id'] = $id;

            if ($level === 2 || $level === 3) {
                $this->toc[] = ['level' => $level, 'id' => $id, 'label' => $label];
            }
        }
        return $Block;
    }

    /**
     * Tabellen bekommen einen Wrapper, damit sie auf schmalen Bildschirmen horizontal scrollen.
     */
    protected function blockTableComplete($Block)
    {
        $Block['element']['attributes']['class'] = 'table table-sm table-striped table-hover align-top mb-0';
        $Block['element'] = [
            'name' => 'div',
            'attributes' => ['class' => 'table-wrap'],
            'elements' => [$Block['element']],
        ];
        return $Block;
    }

    /**
     * Zitate wie "> **Achtung:** ..." werden zu farbigen Hinweis-Boxen.
     */
    protected function blockQuoteComplete($Block)
    {
        $first = $Block['element']['handler']['argument'][0] ?? '';
        if (preg_match('/^\*\*([^*:]+)/u', $first, $m)) {
            $word = mb_strtolower(strtok(trim($m[1]), ' '));
            $type = self::CALLOUTS[$word] ?? 'note';
            $Block['element']['attributes']['class'] = 'callout callout-' . $type;
        }
        return $Block;
    }

    /** Entfernt Markdown-Auszeichnung für TOC-Text und Anker */
    private function plainText($markdown)
    {
        $text = preg_replace('/\[([^\]]*)\]\([^)]*\)/', '$1', $markdown);
        $text = str_replace(['`', '**', '__', '*'], '', $text);
        return trim($text);
    }

    private function uniqueId($label)
    {
        $slug = mb_strtolower($label);
        $slug = strtr($slug, ['ä' => 'ae', 'ö' => 'oe', 'ü' => 'ue', 'ß' => 'ss']);
        $slug = trim(preg_replace('/[^a-z0-9]+/', '-', $slug), '-');
        if ($slug === '') {
            $slug = 'abschnitt';
        }
        $id = $slug;
        $n = 2;
        while (isset($this->usedIds[$id])) {
            $id = $slug . '-' . $n++;
        }
        $this->usedIds[$id] = true;
        return $id;
    }

    /**
     * Externe Links (http/https auf fremde Hosts) öffnen in einem neuen Tab.
     * Interne Links wie ?p=... oder #anker bleiben unverändert.
     */
    protected function inlineLink($Excerpt)
    {
        return $this->markExternalLink(parent::inlineLink($Excerpt));
    }

    protected function inlineUrl($Excerpt)
    {
        return $this->markExternalLink(parent::inlineUrl($Excerpt));
    }

    protected function inlineUrlTag($Excerpt)
    {
        return $this->markExternalLink(parent::inlineUrlTag($Excerpt));
    }

    private function markExternalLink($Inline)
    {
        if (!isset($Inline['element']['attributes']['href'])) {
            return $Inline;
        }

        $href = $Inline['element']['attributes']['href'];
        $host = parse_url($href, PHP_URL_HOST);
        // HTTP_HOST kann eine Portnummer enthalten (z. B. localhost:8088), parse_url-Host nicht
        $own_host = parse_url('http://' . ($_SERVER['HTTP_HOST'] ?? ''), PHP_URL_HOST) ?: '';

        if (preg_match('#^https?://#i', $href) && $host && strcasecmp($host, $own_host) !== 0) {
            $Inline['element']['attributes']['target'] = '_blank';
            $Inline['element']['attributes']['rel'] = 'noopener noreferrer';
        }

        return $Inline;
    }
}
?>