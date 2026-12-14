# Makefile for bilingual Sphinx documentation (English + Arabic).

SPHINXBUILD = python -m sphinx
SPHINXINTL  = python -m sphinx_intl
SOURCEDIR   = source
BUILDDIR    = build

# ── English build ────────────────────────────────────────────────────────────

html:
	$(SPHINXBUILD) -b html $(SOURCEDIR) $(BUILDDIR)/html
	@echo ""
	@echo "English docs: $(BUILDDIR)/html/index.html"

# ── Arabic build ─────────────────────────────────────────────────────────────

html-ar:
	SPHINX_LANG=ar $(SPHINXBUILD) -b html -D language=ar \
		$(SOURCEDIR) $(BUILDDIR)/html/ar
	@echo ""
	@echo "Arabic docs: $(BUILDDIR)/html/ar/index.html"

# ── Translation pipeline ─────────────────────────────────────────────────────

gettext:
	$(SPHINXBUILD) -b gettext $(SOURCEDIR) $(BUILDDIR)/gettext

update-ar: gettext
	$(SPHINXINTL) update -p $(BUILDDIR)/gettext -l ar
	@echo ""
	@echo "Arabic .po files updated. Edit source/locale/ar/LC_MESSAGES/*.po to translate."

# ── PDF ──────────────────────────────────────────────────────────────────────

latexpdf:
	$(SPHINXBUILD) -b latex $(SOURCEDIR) $(BUILDDIR)/latex
	cd $(BUILDDIR)/latex && make all-pdf

# ── Utilities ────────────────────────────────────────────────────────────────

clean:
	rm -rf $(BUILDDIR)

rebuild:    clean html
rebuild-ar: clean html-ar
all:        clean html html-ar

.PHONY: html html-ar gettext update-ar latexpdf clean rebuild rebuild-ar all
