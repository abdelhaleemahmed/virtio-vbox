/**
 * lang-switch.js — Language switcher for bilingual Sphinx builds.
 *
 * Detects the current build language from <html lang="...">, then injects
 * a switcher button into the RTD sidebar that takes the user to the same
 * page in the other language build.
 *
 * Assumes the Arabic build sits in an "ar/" folder inside the English build,
 * which is how the site is published:
 *   https://abdelhaleemahmed.github.io/virtio-vbox/      ← English
 *   https://abdelhaleemahmed.github.io/virtio-vbox/ar/   ← Arabic
 * and how the local builds are laid out (build/html/ and build/html/ar/).
 *
 * Works with both file:// and http:// serving because it uses URLs derived
 * from Sphinx's own data-content_root attribute.
 */
document.addEventListener('DOMContentLoaded', function () {

    var lang        = (document.documentElement.lang || 'en').toLowerCase();  // 'ar' or 'en'
    var isArabic    = lang.indexOf('ar') === 0;
    var contentRoot = document.documentElement.getAttribute('data-content_root') || './';

    /*
     * contentRoot is the relative path from the current page back to the
     * docs root of THIS build (e.g. './' for root pages, '../' for one level
     * deep). Strip it to get the page path relative to the build root.
     */
    var href     = window.location.href.split('#')[0].split('?')[0];
    var rootUrl  = resolveUrl(href, contentRoot);       // abs URL of this build's root
    var pageRel  = href.slice(rootUrl.length) || 'index.html';  // page path from root

    // English root = parent of the Arabic root; Arabic root = English root + 'ar/'
    var otherRoot = isArabic ? resolveUrl(rootUrl, '../') : rootUrl + 'ar/';
    var otherUrl  = otherRoot + pageRel;

    var linkText = isArabic ? 'English' : 'العربية';
    var label    = isArabic ? 'Switch to English' : 'التبديل إلى العربية';

    /* Build the switcher element */
    var switcher = document.createElement('div');
    switcher.className = 'lang-switcher';
    switcher.innerHTML =
        '<a href="' + otherUrl + '" title="' + label + '">' +
        '<span class="lang-switcher-icon">🌐</span> ' + linkText +
        '</a>';

    /* Inject below the project title in the RTD sidebar */
    var sideSearch = document.querySelector('.wy-side-nav-search');
    if (sideSearch) {
        sideSearch.appendChild(switcher);
    }
});

/**
 * Resolve a relative URL against a base URL (minimal implementation).
 * e.g. resolveUrl('http://x/a/b/c.html', '../') → 'http://x/a/'
 */
function resolveUrl(base, relative) {
    var a = document.createElement('a');
    a.href = base;
    var b = document.createElement('a');
    b.href = a.href;          // normalise
    /* Navigate relative to the base */
    var parts = b.href.split('/');
    parts.pop();              // remove filename
    relative.split('/').forEach(function (part) {
        if (part === '..') { parts.pop(); }
        else if (part && part !== '.') { parts.push(part); }
    });
    return parts.join('/') + '/';
}
