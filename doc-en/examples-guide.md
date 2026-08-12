# Examples Guide

Example pages are stored by language.

## English Examples

Path: `pages/examples/en/`

- `synthetic-thermal-cooling.page`: thermal cooling model
- `enzyme-rate-study.page`: enzyme kinetics estimate
- `urban-heat-island.page`: urban climate analysis
- `sir-outbreak-model.page`: discrete SIR outbreak model
- `exoplanet-transit-depth.page`: exoplanet transit depth estimate
- `material-stress-strain.page`: elastic modulus estimate
- `rainfall-runoff-hydrology.page`: rainfall-runoff ratios
- `text-frequency-linguistics.page`: word frequency study

## Portuguese Examples

Path: `pages/examples/pt-br/`

- `urban-heat-island-pt-br.page`: urban heat island analysis
- `resfriamento-termico-pt-br.page`: thermal cooling model
- `cinetica-enzimatica-pt-br.page`: enzyme kinetics estimate
- `chuva-vazao-hidrologia-pt-br.page`: rainfall-runoff ratios
- `frequencia-textual-linguistica-pt-br.page`: word frequency study

## Open an Example

From the interface, use File -> Open page.

From the command line:

```bash
sbcl --script run.lisp -- --notebook pages/examples/en/urban-heat-island.page
```

## Validation

The test suite validates every example page by loading it, exporting it to HTML
and Markdown, and running all code cells twice without warnings.
