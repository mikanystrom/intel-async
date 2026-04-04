all: csp.pdf decomposition-plan.pdf

csp.pdf: csp.tex dist/*.tex
	pdflatex csp.tex
	pdflatex csp.tex
	pdflatex csp.tex

decomposition-plan.pdf: decomposition-plan.tex
	pdflatex decomposition-plan.tex
	pdflatex decomposition-plan.tex

clean:
	/bin/rm -f *~ *.aux *.log *.out *.toc *.log *.pdf
