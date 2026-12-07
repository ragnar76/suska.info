<?php

class ParsedownClasses extends Parsedown
{
    /**
     * Fügt allen Header-Tags (h1 bis h6) die Klasse mrkdwn-h[level] hinzu.
     */
    protected function blockHeader($Line)
    {
        $Block = parent::blockHeader($Line);
        
        if ($Block) {
            // Extrahiert die Header-Ebene (1 bis 6)
            $level = $Block['element']['name'][1]; 
            
            // Setzt die Klasse z.B. mrkdwn-h1
            $Block['element']['attributes']['class'] = 'mrkdwn-h' . $level;
        }
        return $Block;
    }

    /**
     * Fügt allen Paragraphen-Tags (<p>) die Klasse mrkdwn-p hinzu.
     * * HINWEIS: Wir verwenden hier einen leicht angepassten Weg, um sicherzustellen,
     * dass wir das Element wirklich als Paragraphen identifizieren und modifizieren.
     */
    protected function blockParagraph($Line)
    {
        $Block = parent::blockParagraph($Line);
        
        // 1. Wenn der Block erfolgreich erstellt wurde
        if ($Block) {
            
            // 2. Prüfen, ob es sich um ein 'element' handelt, dessen Name 'p' ist
            if (isset($Block['element']) && $Block['element']['name'] === 'p') {
                
                // 3. Fügt die Klasse hinzu oder ersetzt sie (wenn bereits vorhanden)
                if (!isset($Block['element']['attributes'])) {
                    $Block['element']['attributes'] = [];
                }
                
                // Setzt die gewünschte Klasse für <p>
                $Block['element']['attributes']['class'] = 'mrkdwn-p';

            } else if (isset($Block['handler'])) {
                // Manchmal gibt Parsedown eine 'handler'-Struktur zurück, die später zu <p> wird.
                // In diesem Fall ist eine direkte Modifikation auf Block-Ebene nicht möglich
                // ohne tiefer in die Parsedown-Quellen einzusteigen. 
                // Wir setzen daher nur die 'element'-Modifikation fort.
            }
        }
        
        return $Block;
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
        $own_host = $_SERVER['HTTP_HOST'] ?? '';

        if (preg_match('#^https?://#i', $href) && $host && strcasecmp($host, $own_host) !== 0) {
            $Inline['element']['attributes']['target'] = '_blank';
            $Inline['element']['attributes']['rel'] = 'noopener noreferrer';
        }

        return $Inline;
    }
}
?>