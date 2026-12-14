# Configuration file for the Sphinx documentation builder.

import os
import sys

# ---------------------------------------------------------------------------
# Detect build language
# ---------------------------------------------------------------------------

# Set by the Makefile as:  SPHINX_LANG=ar python -m sphinx -D language=ar ...
# Do NOT read 'language' directly — conf.py runs before -D overrides apply.
_build_lang = os.environ.get('SPHINX_LANG', 'en')

# -- Project information -----------------------------------------------------

project = 'virtio-vbox'
copyright = '2026, Ahmed Abdelhaleem'
author = 'Ahmed Abdelhaleem'
version = '1.0'
release = '1.0'

language = _build_lang   # do not change — driven by SPHINX_LANG env var

# Published at https://abdelhaleemahmed.github.io/virtio-vbox/ (English) and
# https://abdelhaleemahmed.github.io/virtio-vbox/ar/ (Arabic).
html_baseurl = 'https://abdelhaleemahmed.github.io/virtio-vbox/' + ('ar/' if _build_lang == 'ar' else '')

# -- General configuration ---------------------------------------------------

extensions = [
    'sphinx.ext.todo',
    'sphinx.ext.intersphinx',
    'sphinx.ext.viewcode',
    'sphinx.ext.graphviz',
    'sphinx.ext.ifconfig',
]

source_suffix = '.rst'
master_doc = 'index'

templates_path = ['_templates']
exclude_patterns = []

# -- Internationalization — gettext pipeline ---------------------------------

locale_dirs = ['locale/']
gettext_compact = False
gettext_uuid = True          # stable paragraph UUIDs (survives reordering)
gettext_location = True      # include source:line in .po files

# -- Options for HTML output -------------------------------------------------

html_theme = 'sphinx_rtd_theme'       # Read the Docs theme
html_static_path = ['_static']
html_extra_path = ['_extra']
html_theme_options = {
    'navigation_depth': 4,
    'collapse_navigation': False,
    'sticky_navigation': True,
    'includehidden': True,
    'titles_only': False,
}

html_title = f'virtio-vbox {release}'

# -- Language-conditional static files ---------------------------------------

# lang-switch.js / lang-switch.css: loaded for ALL builds.
# Adds a language switcher button in the sidebar.
html_css_files = ['lang-switch.css']
html_js_files  = ['lang-switch.js']

# rtl.css:    fixes sphinx-rtd-theme layout for RTL (sidebar, margins, arrows).
# fix-rtl.js: replaces hardcoded English UI strings (Previous, Next, Search...).
# Loaded ONLY for Arabic builds — English build is unaffected.
if _build_lang == 'ar':
    html_css_files = ['lang-switch.css', 'rtl.css']
    html_js_files  = ['lang-switch.js', 'fix-rtl.js']
    html_title     = f'virtio-vbox {release} — التوثيق العربي'

# -- Options for code highlighting -------------------------------------------

highlight_language = 'bash'           # Default language for code blocks
pygments_style = 'monokai'

# -- Options for todo extension ----------------------------------------------

todo_include_todos = True

# -- Options for intersphinx extension ---------------------------------------

intersphinx_mapping = {}

# -- Options for LaTeX / PDF output ------------------------------------------

latex_elements = {
    'papersize': 'a4paper',
    'pointsize': '11pt',
    'preamble': r'\usepackage{arabtex}\setcode{utf8}',
}

latex_documents = [
    (master_doc, 'virtio-vbox.tex', project, author, 'manual'),
]
