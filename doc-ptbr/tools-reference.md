# Referência das Ferramentas

Tome é uma aplicação local em SBCL. As ferramentas principais são scripts,
ações de menu e rotas HTTP fornecidas pelo servidor.

## Scripts

```bash
sbcl --script run.lisp -- --port 4242 --language pt-br
sbcl --script tests/run.lisp
```

Windows:

```bat
run.bat --port 4242 --language pt-br
```

## Opções de Comando

- `--host`: host de bind, padrão `127.0.0.1`
- `--port`: porta de bind, padrão `4242`
- `--language`: idioma inicial da interface, `en` ou `pt-br`
- `--notebook`: caminho da página aberta ao iniciar
- `--auth-token`: token exigido para acesso pelo navegador

## Menus

- Arquivo: nova página, nova aba, salvar, salvar como, checkpoint, abrir,
  salvar/carregar sessão
- Editar: colar, limpar saídas, ocultar saídas, mostrar saídas
- Ver: ir para artigo, arquivos, sumário, busca, estatísticas, células
- Inserir: adicionar tipos de célula integrados ou colar célula
- Célula: executar tudo e ações de visibilidade de saída
- Kernel: reiniciar ou reiniciar e executar tudo
- Exportar: HTML, Markdown, LaTeX e PDF

## Quicklisp

Tome não exige Quicklisp. Ao iniciar, ele tenta carregar
`~/quicklisp/setup.lisp`, ou o caminho em `TOME_QUICKLISP_SETUP`. Quando
disponível, a barra de ferramentas pode carregar sistemas via quickload.

## Autenticação

Defina `--auth-token TOKEN` ou `TOME_AUTH_TOKEN=TOKEN` antes de expor o Tome
fora de localhost. Tome recusa bind não-local sem autenticação.
