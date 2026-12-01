all:
	cd fig && python3 cost_chart.py
	pdflatex -interaction=nonstopmode report.tex >/dev/null
	pdflatex -interaction=nonstopmode report.tex >/dev/null
	rm -f report.aux report.log report.out

.PHONY: all
