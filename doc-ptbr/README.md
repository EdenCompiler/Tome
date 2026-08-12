# Documentação Tome

Tome é um framework local de notebooks em SBCL para escrever artigos e
executar código Common Lisp em um único arquivo versionado `.page`. A
documentação descreve como iniciar o servidor, organizar páginas, usar o modelo
de notebooks, exportar artigos e estender o Tome com células customizadas.

## Capacidades Principais

Tome oferece um notebook web em Common Lisp com interface no estilo Jupyter,
formato de página nativo em Lisp, textos de interface em inglês e português
brasileiro, renderização Markdown, execução de código, células raw, etiquetas,
busca, sumário, estatísticas, saída de imagem e gráfico, upload e download de
arquivos, sessões com múltiplas páginas, checkpoints, suporte opcional ao
Quicklisp, autenticação para servidores expostos e exportação para HTML,
Markdown, LaTeX e prévia em PDF.

## Estrutura da Documentação

O guia é organizado como um percurso curto. Comece por Primeiros Passos, depois
leia Conceitos Fundamentais e Formato de Página. As referências de módulos,
ferramentas e exemplos servem para manutenção e implementação.

- [Primeiros Passos](getting-started.md)
- [Conceitos Fundamentais](core-concepts.md)
- [Formato de Página](page-format.md)
- [Referência dos Módulos](modules-reference.md)
- [Referência das Ferramentas](tools-reference.md)
- [Guia dos Exemplos](examples-guide.md)

## Limitações Atuais

Tome é local-first e focado em SBCL. O sandbox padrão ajuda a bloquear formas
arriscadas comuns, mas não é uma barreira de isolamento de sistema operacional.
O exportador PDF é propositalmente mínimo; a exportação LaTeX é o caminho mais
rico para fluxos de publicação. Células de gráfico atualmente cobrem linhas SVG
simples geradas a partir de linhas `x,y`.
