# Primeiros Passos

Este guia inicia o Tome localmente, abre uma página de exemplo e mostra o fluxo
normal de artigo com programa.

## Requisitos

- SBCL
- ASDF, normalmente incluído com SBCL
- Quicklisp opcional em `~/quicklisp/setup.lisp` ou `TOME_QUICKLISP_SETUP`
- Auxiliares opcionais para seletor nativo de arquivos:
  - Linux: `zenity` ou `kdialog`
  - Windows: PowerShell com diálogos .NET

## Executar o Tome

A partir da raiz do repositório:

```bash
sbcl --script run.lisp -- --port 4242 --language en
```

Para português brasileiro:

```bash
sbcl --script run.lisp -- --port 4242 --language pt-br
```

No Windows:

```bat
run.bat --port 4242 --language pt-br
```

Abra:

```text
http://127.0.0.1:4242/
```

## Abrir um Exemplo

Use Arquivo -> Abrir página na interface, ou inicie o Tome com o caminho:

```bash
sbcl --script run.lisp -- --notebook pages/examples/pt-br/urban-heat-island-pt-br.page
```

Exemplos em inglês ficam em:

```text
pages/examples/en/
```

## Fluxo Básico

1. Edite os metadados no painel Artigo.
2. Adicione células Markdown para texto.
3. Adicione células Código para Common Lisp executável.
4. Adicione células Gráfico ou Imagem para figuras.
5. Adicione células Raw para apêndices ou texto bruto de exportação.
6. Use etiquetas para organizar células.
7. Execute células ou use Célula -> Executar tudo.
8. Exporte como HTML, Markdown, LaTeX ou PDF.

## Testar

```bash
XDG_CACHE_HOME=/tmp/tome-cache sbcl --script tests/run.lisp
```

Os testes carregam todos os exemplos, exportam todos os exemplos e executam
cada célula de código de exemplo duas vezes sem avisos.
