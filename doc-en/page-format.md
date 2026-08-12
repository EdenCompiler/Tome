# Page Format

Tome pages use a Lisp-native `.page` format. The root form starts with `:page`
and stores versioned metadata, execution information, and cells.

## Minimal Shape

```lisp
(:page
 :format-version 4
 :application (:name "Tome" :implementation "SBCL")
 :metadata (:title "Paper Title"
            :authors "Author One"
            :abstract "Short summary."
            :keywords "lisp, notebook"
            :language :en
            :created-at "2026-05-25T00:00:00Z"
            :updated-at "2026-05-25T00:00:00Z")
 :execution (:package "TOME-USER" :language "common-lisp")
 :execution-count 0
 :next-cell-id 2
 :cells ((:id 1
          :type :markdown
          :language "common-lisp"
          :content "# Introduction"
          :tags ("draft")
          :output ""
          :error nil
          :status :idle
          :execution-count nil
          :output-hidden-p nil)))
```

## Metadata

The `:metadata` plist stores the title, authors, abstract, keywords, UI
language, and timestamps. The language value is normally `:en` or `:pt-br`.

## Cells

Each cell stores:

- `:id`: stable numeric identifier used by the UI
- `:type`: cell type keyword
- `:content`: source text
- `:tags`: list of strings
- `:output`: captured output text
- `:error`: error or warning text, if any
- `:status`: `:idle`, `:ok`, or `:error`
- `:execution-count`: code execution counter
- `:output-hidden-p`: output visibility flag

## Compatibility

Tome writes `:page` files. It can still load earlier development formats with
`:tome`, `:pages`, `:tomebook`, and a minimal `(:version ...)` root.
