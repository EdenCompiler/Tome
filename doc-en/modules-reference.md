# Modules Reference

Tome is organized as small Common Lisp modules loaded by `tome.asd`.

## Root Files

- `tome.asd`: ASDF system definition
- `package.lisp`: package exports and imports
- `run.lisp`: script entry point
- `run.bat`: Windows wrapper

## Source Modules

- `src/util.lisp`: shared string and file helpers
- `src/i18n.lisp`: language registry and text lookup
- `src/languages/en.lisp`: English UI text
- `src/languages/pt-br.lisp`: Brazilian Portuguese UI text
- `src/quicklisp.lisp`: optional Quicklisp discovery and quickload support
- `src/notebook.lisp`: notebook model, cell model, save/load, and `.page`
  compatibility
- `src/analysis.lisp`: table of contents, search, and statistics
- `src/evaluator.lisp`: SBCL evaluation, sandbox checks, and backtrace output
- `src/http.lisp`: minimal local HTTP server
- `src/markdown.lisp`: Markdown and LaTeX fragment rendering
- `src/media.lisp`: image rendering and SVG plot rendering
- `src/plugins.lisp`: custom cell type registry
- `src/dialogs.lisp`: Linux and Windows native file picker integration
- `src/render.lisp`: HTML and CSS rendering
- `src/export.lisp`: HTML, Markdown, LaTeX, and PDF exports
- `src/server.lisp`: routes, notebook actions, sessions, uploads, and startup

## Runtime Directories

- `pages/`: default saved page location
- `pages/examples/en/`: English example pages
- `pages/examples/pt-br/`: Portuguese example pages
- `uploads/`: uploaded files
- `sessions/`: saved multi-page sessions
