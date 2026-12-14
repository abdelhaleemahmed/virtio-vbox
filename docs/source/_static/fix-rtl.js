/**
 * RTL post-processing for Arabic Sphinx docs.
 * Replaces RTD theme strings that have no Arabic translation.
 */
document.addEventListener('DOMContentLoaded', function () {

    /* ── Footer prev/next buttons ─────────────────────────────── */
    document.querySelectorAll('.rst-footer-buttons a').forEach(function (btn) {
        btn.childNodes.forEach(function (node) {
            if (node.nodeType === Node.TEXT_NODE) {
                var t = node.textContent.trim();
                if (t === 'Previous') node.textContent = ' السابق';
                if (t === 'Next')     node.textContent = 'التالي ';
            }
        });
    });

    /* ── Breadcrumbs / nav ────────────────────────────────────── */
    document.querySelectorAll('a, span, li').forEach(function (el) {
        if (el.childNodes.length === 1 &&
            el.childNodes[0].nodeType === Node.TEXT_NODE) {
            var t = el.childNodes[0].textContent.trim();
            var map = {
                'View page source': 'عرض المصدر',
                'About these documents': 'حول هذه الوثائق',
                'Index':    'الفهرس',
                'Search':   'بحث',
                'Copyright': 'حقوق النشر',
            };
            if (map[t]) el.childNodes[0].textContent = map[t];
        }
    });

    /* ── Search box placeholder ───────────────────────────────── */
    var sb = document.querySelector('.wy-side-nav-search input[type="text"]');
    if (sb) sb.placeholder = 'ابحث في التوثيق';

    /* ── Search results page ──────────────────────────────────── */
    var sr = document.querySelector('h2#search-results');
    if (sr) sr.textContent = 'نتائج البحث';

    /* ── Breadcrumb bidi isolation ──────────────────────────── */
    /* Wrap each breadcrumb text node in a <bdi> element so LTR
       page titles don't merge with RTL "عرض المصدر" link.
       Also remove the original "/" separator text nodes — CSS ::after
       handles the separator in the correct RTL position. */
    document.querySelectorAll('.wy-breadcrumbs > li').forEach(function (li) {
        /* Remove "/" separator text nodes inside li */
        li.childNodes.forEach(function (node) {
            if (node.nodeType === Node.TEXT_NODE) {
                var t = node.textContent.trim();
                if (t === '/' || t === '') {
                    node.textContent = '';
                    return;
                }
                var bdi = document.createElement('bdi');
                bdi.textContent = node.textContent;
                li.replaceChild(bdi, node);
            }
        });
        li.querySelectorAll('a').forEach(function (a) {
            if (!a.querySelector('bdi')) {
                var bdi = document.createElement('bdi');
                bdi.textContent = a.textContent;
                a.textContent = '';
                a.appendChild(bdi);
            }
        });
    });
    /* Also remove "/" text nodes that are direct children of the breadcrumb ul */
    document.querySelectorAll('.wy-breadcrumbs').forEach(function (ul) {
        ul.childNodes.forEach(function (node) {
            if (node.nodeType === Node.TEXT_NODE && node.textContent.trim() === '/') {
                node.textContent = '';
            }
        });
    });

});
