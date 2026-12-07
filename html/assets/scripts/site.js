/**
 * Kleine Helfer für suska.info:
 * - Kopier-Button an jedem Code-Block
 * - Markierung des aktuellen Abschnitts im Inhaltsverzeichnis
 */
document.addEventListener('DOMContentLoaded', function () {

    // Kopier-Buttons für <pre>-Blöcke
    if (navigator.clipboard) {
        document.querySelectorAll('#content-text-body pre').forEach(function (pre) {
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'copy-btn';
            btn.title = 'In die Zwischenablage kopieren';
            btn.setAttribute('aria-label', 'Code kopieren');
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
});
