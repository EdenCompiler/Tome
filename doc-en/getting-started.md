# Getting Started

This guide starts Tome locally, opens an example page, and shows the normal
paper-and-program workflow.

## Requirements

- SBCL
- ASDF, included with SBCL in common installations
- Optional Quicklisp at `~/quicklisp/setup.lisp` or `TOME_QUICKLISP_SETUP`
- Optional native file dialog helpers:
  - Linux: `zenity` or `kdialog`
  - Windows: PowerShell with .NET dialogs

## Run Tome

From the repository root:

```bash
sbcl --script run.lisp -- --port 4242 --language en
```

For Brazilian Portuguese:

```bash
sbcl --script run.lisp -- --port 4242 --language pt-br
```

On Windows:

```bat
run.bat --port 4242 --language en
```

Then open:

```text
http://127.0.0.1:4242/
```

## Open an Example

Use File -> Open page in the interface, or start Tome with a page path:

```bash
sbcl --script run.lisp -- --notebook pages/examples/en/synthetic-thermal-cooling.page
```

Portuguese examples live under:

```text
pages/examples/pt-br/
```

## Basic Workflow

1. Edit paper metadata in the Paper panel.
2. Add Markdown cells for prose.
3. Add Code cells for executable Common Lisp.
4. Add Plot or Image cells for figures.
5. Add Raw cells for appendices or plain export text.
6. Use tags to organize cells.
7. Run cells or use Cell -> Run all.
8. Export as HTML, Markdown, LaTeX, or PDF.

## Test

```bash
XDG_CACHE_HOME=/tmp/tome-cache sbcl --script tests/run.lisp
```

The tests load every example, export every example, and run every example code
cell twice without warnings.
