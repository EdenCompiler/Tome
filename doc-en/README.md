# Tome Documentation

Tome is a local SBCL notebook framework for writing papers and running
Common Lisp code in one versioned `.page` file. The documentation describes how
to run the server, organize pages, use the notebook model, export papers, and
extend Tome with custom cells.

## Key Capabilities

Tome provides a Common Lisp web notebook with a Jupyter-style interface, a
readable Lisp-native page format, English and Brazilian Portuguese UI text,
Markdown rendering, code execution, raw cells, tags, search, table of contents,
statistics, image and plot output, file upload and download, multi-page
sessions, checkpoints, optional Quicklisp support, authentication for exposed
servers, and exports to HTML, Markdown, LaTeX, and PDF preview output.

## Documentation Structure

The guide is organized as a short learning path. Start with Getting Started,
then read the Core Concepts and Page Format guides. The module, tool, and
example references are designed for implementation and maintenance work.

- [Getting Started](getting-started.md)
- [Core Concepts](core-concepts.md)
- [Page Format](page-format.md)
- [Modules Reference](modules-reference.md)
- [Tools Reference](tools-reference.md)
- [Examples Guide](examples-guide.md)

## Current Limitations

Tome is local-first and SBCL-focused. The default sandbox is useful for blocking
common risky forms, but it is not an operating-system isolation boundary. The
PDF exporter is intentionally minimal; LaTeX export is the richer route for
publication workflows. Plot cells currently cover simple SVG line charts from
plain `x,y` rows.
