# Technical Documentation (`docs/`)

This directory contains the LaTeX source and editable diagram files for **`fpga-high-speed-comms.pdf`**.

## Directory Structure
* **`fpga-high-speed-comms.tex`**: Master LaTeX book file.
* **`chapters/`**: Modular chapter files covering development methodology, UVM VIP datasheets, PG047 KCU105 bring-up, `axis_gmii_bridge`, and `axis_sgmii_bridge`.
* **`diagrams/`**: Plain-text source files for timing and block diagrams (`wavedrom/*.json`, `drawio/*.drawio`, `inkscape/*.svg`).
* **`figures/`**: Exported vector PDF/PNG figures included by LaTeX.

## Building the PDF
Requires a standard LaTeX distribution (**MiKTeX** or **TeX Live**) with `pdflatex`:
```bash
cd docs
make && make clean
```
