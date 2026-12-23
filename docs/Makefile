DOC = fpga-high-speed-comms
TEX = pdflatex -interaction=nonstopmode -halt-on-error

.PHONY: all pdf clean distclean

all: pdf

pdf: $(DOC).tex chapters/*.tex
	$(TEX) $(DOC).tex
	$(TEX) $(DOC).tex

# Clean intermediate LaTeX files in docs/ and chapters/ while keeping the PDF intact
clean:
	rm -f *.aux *.bbl *.blg *.fdb_latexmk *.fls *.lof *.lot *.log *.out *.synctex.gz *.toc chapters/*.aux

# Remove intermediate files AND the generated PDF
distclean: clean
	rm -f $(DOC).pdf
