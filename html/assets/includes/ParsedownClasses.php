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
}
?>