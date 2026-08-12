# Guia dos Exemplos

As páginas de exemplo são separadas por idioma.

## Exemplos em Inglês

Caminho: `pages/examples/en/`

- `synthetic-thermal-cooling.page`: modelo de resfriamento térmico
- `enzyme-rate-study.page`: estimativa de cinética enzimática
- `urban-heat-island.page`: análise de clima urbano
- `sir-outbreak-model.page`: modelo epidemiológico SIR discreto
- `exoplanet-transit-depth.page`: estimativa de trânsito de exoplaneta
- `material-stress-strain.page`: estimativa de módulo elástico
- `rainfall-runoff-hydrology.page`: razões chuva-vazão
- `text-frequency-linguistics.page`: estudo de frequência de palavras

## Exemplos em Português

Caminho: `pages/examples/pt-br/`

- `urban-heat-island-pt-br.page`: análise de ilha de calor urbana
- `resfriamento-termico-pt-br.page`: modelo de resfriamento térmico
- `cinetica-enzimatica-pt-br.page`: estimativa de cinética enzimática
- `chuva-vazao-hidrologia-pt-br.page`: razões chuva-vazão
- `frequencia-textual-linguistica-pt-br.page`: estudo de frequência textual

## Abrir um Exemplo

Pela interface, use Arquivo -> Abrir página.

Pela linha de comando:

```bash
sbcl --script run.lisp -- --notebook pages/examples/pt-br/urban-heat-island-pt-br.page
```

## Validação

A suíte de testes valida todas as páginas de exemplo carregando o arquivo,
exportando para HTML e Markdown e executando todas as células de código duas
vezes sem avisos.
