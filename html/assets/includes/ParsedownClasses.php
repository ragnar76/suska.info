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