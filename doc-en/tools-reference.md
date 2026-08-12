# Tools Reference

Tome ships as a local SBCL application. The main tools are scripts, menu
actions, and HTTP routes provided by the server.

## Scripts

```bash
sbcl --script run.lisp -- --port 4242 --language en
sbcl --script tests/run.lisp
```

Windows:

```bat
run.bat --port 4242 --language en
```

## Command Options

- `--host`: bind host, defaults to `127.0.0.1`
- `--port`: bind port, defaults to `4242`
- `--language`: initial UI language, `en` or `pt-br`
- `--notebook`: page path to open at startup
- `--auth-token`: token required for browser access

## Menus

- File: new page, new tab, save, save as, checkpoint, open, session save/load
- Edit: paste, clear outputs, hide outputs, show outputs
- View: jump to paper, files, table of contents, search, statistics, cells
- Insert: add built-in cell types or paste a cell
- Cell: run all and output visibility actions
- Kernel: restart or restart and run all
- Export: HTML, Markdown, LaTeX, and PDF

## Quicklisp

Tome does not require Quicklisp. On startup it tries to load
`~/quicklisp/setup.lisp`, or the path in `TOME_QUICKLISP_SETUP`. When available,
the toolbar can quickload systems.

## Authentication

Set `--auth-token TOKEN` or `TOME_AUTH_TOKEN=TOKEN` before binding beyond
localhost. Tome refuses non-localhost binding without authentication.
