# Formato de Página

Páginas Tome usam o formato nativo em Lisp `.page`. A forma raiz começa com
`:page` e armazena metadados versionados, informações de execução e células.

## Estrutura Mínima

```lisp
(:page
 :format-version 4
 :application (:name "Tome" :implementation "SBCL")
 :metadata (:title "Título do Artigo"
            :authors "Autora Um"
            :abstract "Resumo curto."
            :keywords "lisp, notebook"
            :language :pt-br
            :created-at "2026-05-25T00:00:00Z"
            :updated-at "2026-05-25T00:00:00Z")
 :execution (:package "TOME-USER" :language "common-lisp")
 :execution-count 0
 :next-cell-id 2
 :cells ((:id 1
          :type :markdown
          :language "common-lisp"
          :content "# Introdução"
          :tags ("rascunho")
          :output ""
          :error nil
          :status :idle
          :execution-count nil
          :output-hidden-p nil)))
```

## Metadados

A plist `:metadata` armazena título, autores, resumo, palavras-chave, idioma da
interface e timestamps. O valor de idioma normalmente é `:en` ou `:pt-br`.

## Células

Cada célula armazena:

- `:id`: identificador numérico estável usado pela interface
- `:type`: keyword do tipo de célula
- `:content`: texto fonte
- `:tags`: lista de strings
- `:output`: texto de saída capturado
- `:error`: texto de erro ou aviso, se houver
- `:status`: `:idle`, `:ok` ou `:error`
- `:execution-count`: contador de execução de código
- `:output-hidden-p`: flag de visibilidade da saída

## Compatibilidade

Tome escreve arquivos `:page`. Ele ainda carrega formatos anteriores de
desenvolvimento com raiz `:tome`, `:pages`, `:tomebook` e o formato mínimo
`(:version ...)`.
