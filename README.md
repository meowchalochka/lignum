# Lignum

A fast, dependency-free code counter for your terminal. It scans a directory tree, classifies each
line as **code**, **comment**, or **blank**, and renders a clean, colorized
report with per-language breakdowns.

## Features

- **Zero dependencies** - a single self-contained escript, no runtime install.
- **Language-aware counting** - 90+ languages with line and block comment
  rules (heredocs, `/* */`, `#`, `//`, `--`, `(* *)`, `<!-- -->`, and more).
  React/Next stay under `JavaScript`/`TypeScript` (`.jsx`/`.tsx`); Vue, Svelte,
  Astro, and HEEx are detected separately.
- **Fast** - single-pass binary scanning with `:binary.match`, plus parallel
  file counting on large projects.
- **Sane defaults** - build artifacts, dependency dirs, VCS metadata, and junk
  files are ignored automatically; hidden files are skipped by default.
- **Color output** - Tokyo Night palette; auto-disables when piped.
- **Multiple views** - summary card, per-language table, directory tree, and a
  per-file listing.

## Installation

Requires [Elixir](https://elixir-lang.org) ≥ 1.18 to build.

```sh
mix escript.build        # produces ./lignum
mix install              # copies it to ~/.local/bin/lignum
```

## Usage

```sh
lignum [PATH] [options]
```

With no path, the current directory is scanned.

```text
╭─Summary─────────────────────────────────────────────╮
│  Files                             146              │
│  Lines                           9,053              │
│  Code                            7,217        79.7% │
│  Comments                          220         2.4% │
│  Blanks                          1,616        17.9% │
╰─────────────────────────────────────────────────────╯

╭───────────────────────────────────────────────────────────────╮
│  Language    Files   Code  Comment  Blank  Total  Size        │
├───────────────────────────────────────────────────────────────┤
│  TypeScript     88  2,799        2    359  3,160  █████████░  │
│  Markdown        8  1,480       12    684  2,176  █████░░     │
│  YAML            2  1,419        0    334  1,753  █████░      │
│  Elixir         37  1,216      195    201  1,612  ████▓       │
├───────────────────────────────────────────────────────────────┤
│  Total         146  7,217      220  1,616  9,053  ████████░░  │
╰───────────────────────────────────────────────────────────────╯
  146 files · 9,053 lines · 49 ms
  █ code   ▓ comment   ░ blank
```

### Modes

| Command | Description |
| --- | --- |
| `lignum` | Summary card + per-language table |
| `lignum --tree` | Directory tree showing where code lives |
| `lignum -v` | Per-file listing, largest first |
| `lignum --top 5` | Only the top-5 languages |
| `lignum -q` | Summary card only |

## Options

| Option | Description |
| --- | --- |
| `-i, --ignore DIR` | Additionally ignore a directory (repeatable) |
| `-v, --verbose` | Per-file listing |
| `-q, --quiet` | Summary card only |
| `--tree` | Render the directory tree |
| `--top N` | Show only the top-N languages |
| `--max-depth N` | Do not descend deeper than N levels in the tree |
| `--hidden` | Include hidden files and directories |
| `--follow-symlinks` | Follow symbolic links (cycle-safe) |
| `--gitignore` | Respect the project's `.gitignore` |
| `--sort-by KEY` | Sort by `total` (default), `name`, `files`, or `code` |
| `--bar-width N` | Width of the bar in the Size column |
| `--color` | Force colors on |
| `--no-color` | Disable colors |
| `-h, --help` | Show help |
| `--version` | Show the version |

## What is ignored

By default these directories are skipped: `_build`, `deps`, `.git`, `.hg`,
`.svn`, `node_modules`, `dist`, `build`, `out`, `target`, `coverage`, `cover`,
`doc`, `.cache`, `.next`, `.nuxt`, `vendor`, `.idea`, `.vscode`,
`__pycache__`, `.venv`, `venv`, `.terraform`, `tmp`, `logs`, `.dart_tool`,
`Pods`, `.gradle`, `.stack-work`, `.opam`, `_opam`, `.tox`, `.bundle`,
`.turbo`, `.vercel`, `.expo`, `.elm-stuff`, and more.

Files are also filtered: hidden files/directories, binary blobs (non-UTF-8),
build junk (`.pyc`, `.o`, `.beam`, `.hi`, `.vo`, `.olean`, `.wasm`, `.min.js`,
`.map`, and similar), and known junk files (`.DS_Store`, `Thumbs.db`,
`erl_crash.dump`).

## Counting rules

Each line is classified by the detected language:

- **Code** - anything that is not blank or a comment.
- **Comment** - full-line comments (e.g. `#`, `//`, `--`) and block comments
  (`/* */`, `""" """`, `<!-- -->`, `{- -}`, …). Trailing comments after code
  do not flip the line to a comment.
- **Blank** - lines with only whitespace (including CRLF endings).

Languages are detected by extension or file name (`Dockerfile`,
`Containerfile`, `Makefile`, `CMakeLists.txt`, `Jenkinsfile`, `Gemfile`,
`Rakefile`, `BUILD`/`WORKSPACE`, `justfile`/`Justfile`, `go.mod`).

Known ambiguities by design: `.jsx` → JavaScript and `.tsx` → TypeScript
(React/Next are frameworks, not separate languages); `.m` → MATLAB (also
covers Objective-C `//` comments); `.v` → Coq (Verilog still covers
`.sv`/`.svh`); `.pl` → Perl (Prolog uses `.pro`). Nested block comments
(`(* *)`, `{- -}`, `/+ +/`) are closed at the first terminator.

## Development

```sh
mix test
mix format --check-formatted
mix compile --warnings-as-errors
```