# Tome

Tome is a local SBCL notebook framework for writing papers and running
Common Lisp code in the same document. It includes:

- a `.page` file format for papers, code cells, outputs, metadata, and tags
- a Jupyter-style web interface served by Common Lisp
- English and Brazilian Portuguese localization
- Markdown, raw, section, bibliography, image, plot, and code cells
- export paths for HTML, Markdown, LaTeX, and a small dependency-free PDF preview
- optional Quicklisp loading when Quicklisp is available
- example scientific pages in English and Portuguese

This root `README.md` is the documentation hub.

## Documentation

- English: [doc-en/README.md](doc-en/README.md)
- Português (Brasil): [doc-ptbr/README.md](doc-ptbr/README.md)

## Quick Links

- System definition: [tome.asd](tome.asd)
- Package definitions: [package.lisp](package.lisp)
- Source modules: [src/](src/)
- Language files: [src/languages/](src/languages/)
- English examples: [pages/examples/en/](pages/examples/en/)
- Portuguese examples: [pages/examples/pt-br/](pages/examples/pt-br/)
- Test suite: [tests/run.lisp](tests/run.lisp)
- Linux/macOS entry point: [run.lisp](run.lisp)
- Windows wrapper: [run.bat](run.bat)

## What Tome Targets Today

Tome currently targets local notebook and paper workflows on SBCL. It is
intended for reproducible Common Lisp notes, scientific drafts, teaching
materials, and small programmable papers that should remain readable as Lisp
data.

It runs on Linux and Windows. Save and Open page actions use native file
dialogs when `zenity`, `kdialog`, or PowerShell/.NET dialogs are available.

## Run

```bash
sbcl --script run.lisp -- --port 4242 --language en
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

Start with an example page:

```bash
sbcl --script run.lisp -- --notebook pages/examples/en/synthetic-thermal-cooling.page
```

## Test

```bash
XDG_CACHE_HOME=/tmp/tome-cache sbcl --script tests/run.lisp
```

## Current Limitations

Tome evaluates Common Lisp inside the running SBCL image. The default sandbox
blocks common file, process, dynamic evaluation, and function-dispatch
primitives, but it is not a VM boundary. Keep Tome bound to `127.0.0.1` unless
token authentication is enabled.

The PDF exporter is intentionally small and dependency-free. Use LaTeX export
for publication-quality PDF workflows. Plot cells currently render simple
inline SVG line plots from `x,y` rows.
