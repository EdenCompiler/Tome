# Core Concepts

Tome combines a paper document, a Lisp program, and the execution state needed
to reproduce results.

## Page

A page is a `.page` file. It stores metadata, cells, outputs, execution counts,
tags, and the next cell identifier as one readable Lisp s-expression.

## Notebook

The in-memory notebook object mirrors the `.page` file. It tracks title,
authors, abstract, keywords, language, cells, and execution metadata.

## Cells

Tome supports these built-in cell types:

- `:markdown` for prose rendered with Tome Markdown
- `:code` for runnable Common Lisp
- `:raw` for plain text that exports without Markdown rendering
- `:section` for paper section headings
- `:bibliography` for reference lists
- `:image` for image paths, URLs, uploaded files, or data image URIs
- `:plot` for simple inline SVG plots from `x,y` rows

Plugins can register additional cell types at runtime.

## Evaluation

Code cells run in the `TOME-USER` package. Kernel restart deletes and recreates
that package, clears outputs, and resets execution counts.

The default sandbox rejects common file, process, dynamic evaluation, and
function-dispatch primitives. This is a guardrail for local use, not a full
security container.

## Localization

UI text is registered through language modules in `src/languages/`. Tome ships:

- `src/languages/en.lisp`
- `src/languages/pt-br.lisp`

Each language is a separate Lisp file.

## Files and Sessions

Pages are saved under `pages/` by default. Uploaded files are stored under
`uploads/`. Session save/load stores the open notebook set under `sessions/`.

## Exports

Exports are generated from the current notebook:

- HTML for standalone readable output
- Markdown for portable paper drafts
- LaTeX for richer PDF workflows
- PDF for a small dependency-free preview
