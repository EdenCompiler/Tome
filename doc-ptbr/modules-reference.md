# Referência dos Módulos

Tome é organizado em pequenos módulos Common Lisp carregados por `tome.asd`.

## Arquivos da Raiz

- `tome.asd`: definição do sistema ASDF
- `package.lisp`: exports e imports dos pacotes
- `run.lisp`: ponto de entrada via script
- `run.bat`: wrapper para Windows

## Módulos Fonte

- `src/util.lisp`: helpers compartilhados de string e arquivo
- `src/i18n.lisp`: registro de idiomas e busca de texto
- `src/languages/en.lisp`: textos de interface em inglês
- `src/languages/pt-br.lisp`: textos de interface em português brasileiro
- `src/quicklisp.lisp`: descoberta opcional do Quicklisp e quickload
- `src/notebook.lisp`: modelo de notebook, modelo de célula, save/load e
  compatibilidade `.page`
- `src/analysis.lisp`: sumário, busca e estatísticas
- `src/evaluator.lisp`: avaliação SBCL, verificações de sandbox e backtrace
- `src/http.lisp`: servidor HTTP local mínimo
- `src/markdown.lisp`: renderização de Markdown e fragmentos LaTeX
- `src/media.lisp`: renderização de imagem e gráficos SVG
- `src/plugins.lisp`: registro de tipos customizados de célula
- `src/dialogs.lisp`: integração com seletores nativos de arquivo no Linux e
  Windows
- `src/render.lisp`: renderização de HTML e CSS
- `src/export.lisp`: exportações HTML, Markdown, LaTeX e PDF
- `src/server.lisp`: rotas, ações de notebook, sessões, uploads e inicialização

## Diretórios de Runtime

- `pages/`: local padrão de páginas salvas
- `pages/examples/en/`: exemplos em inglês
- `pages/examples/pt-br/`: exemplos em português
- `uploads/`: arquivos enviados
- `sessions/`: sessões com múltiplas páginas salvas
