# Build the L16a Fig-Hidden-Attention figure: a PDF from the TikZ source (for the deck), then the notebook SVG with its
# dark screen palette, and a PNG preview. Requires LaTeX, pdf2svg, pdftoppm, and Python 3 (standard library).

STEM := Fig-Hidden-Attention

LATEX ?= xelatex
PDF2SVG ?= pdf2svg
PDFTOPPM ?= pdftoppm
PYTHON ?= python3
LATEX_FLAGS ?= -interaction=nonstopmode -halt-on-error

.PHONY: all clean
.DEFAULT_GOAL := all

all: $(STEM).pdf $(STEM).svg $(STEM).png

$(STEM).pdf: $(STEM).tex $(wildcard schematic-style.tex) Makefile
	$(LATEX) $(LATEX_FLAGS) $<

# PDF conversion traces glyphs to paths, so the notebook SVG needs no fonts. theme_svg.py then adds the dark
# screen palette; the PDF keeps the light palette for the deck.
$(STEM).svg: $(STEM).pdf theme_svg.py
	$(PDF2SVG) $< $@
	$(PYTHON) theme_svg.py $@

$(STEM).png: $(STEM).pdf
	$(PDFTOPPM) -png -r 200 -singlefile $< $(STEM)

clean:
	$(RM) *.aux *.log *.xdv *.fls *.fdb_latexmk *.out

# A failed theme step must not leave an unthemed SVG that later looks current.
.DELETE_ON_ERROR:
