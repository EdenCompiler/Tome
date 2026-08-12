# Conceitos Fundamentais

Tome combina um artigo, um programa Lisp e o estado de execução necessário para
reproduzir resultados.

## Página

Uma página é um arquivo `.page`. Ela armazena metadados, células, saídas,
contadores de execução, etiquetas e o próximo identificador de célula em uma
s-expression Lisp legível.

## Notebook

O objeto notebook em memória espelha o arquivo `.page`. Ele rastreia título,
autores, resumo, palavras-chave, idioma, células e metadados de execução.

## Células

Tome inclui estes tipos de célula:

- `:markdown` para texto renderizado com o Markdown do Tome
- `:code` para Common Lisp executável
- `:raw` para texto bruto exportado sem renderização Markdown
- `:section` para títulos de seção do artigo
- `:bibliography` para listas de referências
- `:image` para caminhos de imagem, URLs, arquivos enviados ou URIs de imagem
- `:plot` para gráficos SVG simples a partir de linhas `x,y`

Plugins podem registrar tipos adicionais de célula em tempo de execução.

## Execução

Células de código executam no pacote `TOME-USER`. Reiniciar o kernel apaga e
recria esse pacote, limpa saídas e reinicia contadores de execução.

O sandbox padrão rejeita primitivas comuns de arquivo, processo, avaliação
dinâmica e despacho de função. Isso é uma proteção para uso local, não um
contêiner de segurança completo.

## Localização

Textos da interface são registrados por módulos de idioma em `src/languages/`.
Tome inclui:

- `src/languages/en.lisp`
- `src/languages/pt-br.lisp`

Cada idioma fica em um arquivo Lisp separado.

## Arquivos e Sessões

Páginas são salvas em `pages/` por padrão. Arquivos enviados ficam em
`uploads/`. O salvamento de sessão guarda o conjunto de páginas abertas em
`sessions/`.

## Exportações

As exportações são geradas a partir do notebook atual:

- HTML para saída legível independente
- Markdown para rascunhos portáveis
- LaTeX para fluxos mais ricos de PDF
- PDF para uma prévia pequena sem dependências
