/**
 * Theme Switcher Logic
 * Manages the persistent switching between dark and light themes using LocalStorage.
 */

document.addEventListener('DOMContentLoaded', function () {
    const themeSwitcher = document.getElementById('theme-switcher');
    const htmlElement = document.documentElement; // Das <html> Element

    // 1. Definiere die Theme-Schlüssel
    const DARK_THEME = 'dark';
    const LIGHT_THEME = 'light';
    const THEME_STORAGE_KEY = 'cms_theme';

    /**
     * Setzt das data-bs-theme Attribut auf dem <html> Element und speichert den Wert.
     * @param {string} theme - 'dark' oder 'light'
     */
    function setTheme(theme) {
        // Setze das Attribut für Bootstrap-Styling
        htmlElement.setAttribute('data-bs-theme', theme);
        // Speichere die Auswahl persistent
        localStorage.setItem(THEME_STORAGE_KEY, theme);
    }

    /**
     * Lade den gespeicherten Theme-Zustand.
     * Wenn nichts gespeichert ist, verwende den aktuellen Zustand der HTML-Tag (standardmäßig 'dark').
     * @returns {string} Das aktuelle Theme ('dark' oder 'light').
     */
    function loadTheme() {
        const storedTheme = localStorage.getItem(THEME_STORAGE_KEY);
        if (storedTheme) {
            return storedTheme;
        }
        // Falls kein Wert gespeichert ist, verwende den Bootstrap-Standard im HTML-Tag
        return htmlElement.getAttribute('data-bs-theme') || DARK_THEME;
    }
    
    // -----------------------------------------------------------------------
    // START: Lade gespeichertes Theme und wende es an
    // -----------------------------------------------------------------------
    const currentTheme = loadTheme();
    setTheme(currentTheme); // Setzt das <html> Attribut
    
    // Synchronisiere den Schalter mit dem aktuellen Theme
    // Wenn currentTheme 'light' ist, soll der Schalter 'checked' sein
    if (currentTheme === LIGHT_THEME) {
        themeSwitcher.checked = true;
    } else {
        themeSwitcher.checked = false;
    }


    // -----------------------------------------------------------------------
    // EVENT LISTENER: Beim Umschalten
    // -----------------------------------------------------------------------
    themeSwitcher.addEventListener('change', function () {
        // Wenn der Schalter AKTIVIERT (checked) ist, wechsle zum Light Theme
        if (themeSwitcher.checked) {
            setTheme(LIGHT_THEME);
        } else {
            // Sonst (DEAKTIVIERT) wechsle zum Dark Theme
            setTheme(DARK_THEME);
        }
    });
});