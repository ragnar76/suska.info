/**
 * Kleine Helfer für suska.info:
 * - Kopier-Button an jedem Code-Block
 * - Markierung des aktuellen Abschnitts im Inhaltsverzeichnis
 * - Lightbox: Bilder im Inhalt per Klick groß anzeigen
 */
document.addEventListener('DOMContentLoaded', function () {
    const en = document.documentElement.lang === 'en';

    // Kopier-Buttons für <pre>-Blöcke
    if (navigator.clipboard) {
        document.querySelectorAll('#content-text-body pre').forEach(function (pre) {
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'copy-btn';
            btn.title = en ? 'Copy to clipboard' : 'In die Zwischenablage kopieren';
            btn.setAttribute('aria-label', en ? 'Copy code' : 'Code kopieren');
            btn.innerHTML = '<i class="bi bi-clipboard" aria-hidden="true"></i>';
            btn.addEventListener('click', function () {
                const code = pre.querySelector('code') || pre;
                navigator.clipboard.writeText(code.innerText.replace(/\n$/, '')).then(function () {
                    btn.classList.add('copied');
                    btn.innerHTML = '<i class="bi bi-check2" aria-hidden="true"></i>';
                    setTimeout(function () {
                        btn.classList.remove('copied');
                        btn.innerHTML = '<i class="bi bi-clipboard" aria-hidden="true"></i>';
                    }, 1500);
                });
            });
            pre.appendChild(btn);
        });
    }

    // Aktuellen Abschnitt im Inhaltsverzeichnis hervorheben
    const toc = document.getElementById('toc-nav');
    if (toc && 'IntersectionObserver' in window) {
        const links = {};
        toc.querySelectorAll('a.toc-link[href^="#"]').forEach(function (a) {
            links[a.getAttribute('href').slice(1)] = a;
        });
        const headings = Array.from(document.querySelectorAll('#content-text-body h2[id], #content-text-body h3[id]'));
        const visible = new Set();

        const observer = new IntersectionObserver(function (entries) {
            entries.forEach(function (e) {
                if (e.isIntersecting) { visible.add(e.target); } else { visible.delete(e.target); }
            });
            // Erste sichtbare Überschrift, sonst die letzte oberhalb des Viewports
            let current = headings.find(function (h) { return visible.has(h); });
            if (!current) {
                current = headings.filter(function (h) { return h.getBoundingClientRect().top < 0; }).pop();
            }
            Object.values(links).forEach(function (a) { a.classList.remove('active'); });
            if (current && links[current.id]) {
                links[current.id].classList.add('active');
            }
        }, { rootMargin: '-70px 0px -55% 0px' });

        headings.forEach(function (h) { observer.observe(h); });
    }

    // Lightbox: Bilder im Inhalt anklicken, um sie groß zu sehen.
    // Ohne Bibliothek, mit <dialog>. Pfeiltasten blättern, Esc schließt.
    const images = Array.from(document.querySelectorAll('#content-text-body img'))
        .filter(function (img) { return !img.closest('a'); });
    if (images.length && typeof HTMLDialogElement === 'function') {
        const dlg = document.createElement('dialog');
        dlg.className = 'lightbox';
        dlg.setAttribute('aria-label', en ? 'Image viewer' : 'Bildansicht');
        dlg.innerHTML =
            '<figure class="lightbox-figure">' +
                '<img class="lightbox-img" alt="">' +
                '<figcaption class="lightbox-caption"></figcaption>' +
            '</figure>' +
            '<button type="button" class="lightbox-btn lightbox-close" aria-label="' + (en ? 'Close' : 'Schließen') + '" title="' + (en ? 'Close' : 'Schließen') + ' (Esc)"><i class="bi bi-x-lg" aria-hidden="true"></i></button>' +
            '<button type="button" class="lightbox-btn lightbox-prev" aria-label="' + (en ? 'Previous image' : 'Vorheriges Bild') + '" title="' + (en ? 'Previous image' : 'Vorheriges Bild') + ' (←)"><i class="bi bi-chevron-left" aria-hidden="true"></i></button>' +
            '<button type="button" class="lightbox-btn lightbox-next" aria-label="' + (en ? 'Next image' : 'Nächstes Bild') + '" title="' + (en ? 'Next image' : 'Nächstes Bild') + ' (→)"><i class="bi bi-chevron-right" aria-hidden="true"></i></button>' +
            '<span class="lightbox-count" aria-live="polite"></span>';
        document.body.appendChild(dlg);

        const big = dlg.querySelector('.lightbox-img');
        const caption = dlg.querySelector('.lightbox-caption');
        const count = dlg.querySelector('.lightbox-count');
        let current = 0;
        let opener = null;

        if (images.length < 2) { dlg.classList.add('lightbox-single'); }

        function show(i) {
            current = (i + images.length) % images.length;
            const img = images[current];
            const fig = img.closest('figure');
            const cap = fig && fig.querySelector('figcaption');
            big.src = img.currentSrc || img.src;
            big.alt = img.alt;
            // Strichzeichnungen im dunklen Theme genauso invertieren wie auf der Seite
            big.classList.toggle('lightbox-plan', !!img.closest('.page-figure-plan'));
            caption.innerHTML = cap ? cap.innerHTML : (img.title || '');
            caption.hidden = !caption.innerHTML;
            count.textContent = images.length > 1 ? (current + 1) + ' / ' + images.length : '';
        }

        images.forEach(function (img, i) {
            img.classList.add('lightbox-trigger');
            img.tabIndex = 0;
            img.setAttribute('role', 'button');
            img.setAttribute('aria-label', (en ? 'Enlarge image: ' : 'Bild vergrößern: ') + (img.title || img.alt || ''));
            function open() { opener = img; show(i); dlg.showModal(); }
            img.addEventListener('click', open);
            img.addEventListener('keydown', function (e) {
                if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); open(); }
            });
        });

        dlg.querySelector('.lightbox-close').addEventListener('click', function () { dlg.close(); });
        dlg.querySelector('.lightbox-prev').addEventListener('click', function () { show(current - 1); });
        dlg.querySelector('.lightbox-next').addEventListener('click', function () { show(current + 1); });
        // Klick neben das Bild schließt
        dlg.addEventListener('click', function (e) {
            if (e.target === dlg || e.target.classList.contains('lightbox-figure')) { dlg.close(); }
        });
        dlg.addEventListener('keydown', function (e) {
            if (images.length > 1 && e.key === 'ArrowLeft') { show(current - 1); }
            if (images.length > 1 && e.key === 'ArrowRight') { show(current + 1); }
        });
        // Wischgesten auf dem Handy
        let touchX = null;
        dlg.addEventListener('touchstart', function (e) { touchX = e.touches[0].clientX; }, { passive: true });
        dlg.addEventListener('touchend', function (e) {
            if (touchX === null || images.length < 2) { return; }
            const dx = e.changedTouches[0].clientX - touchX;
            if (Math.abs(dx) > 50) { show(current + (dx < 0 ? 1 : -1)); }
            touchX = null;
        });
        dlg.addEventListener('close', function () {
            big.removeAttribute('src');
            if (opener) { opener.focus(); }
        });
    }
});
