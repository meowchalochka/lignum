defmodule Lignum.Language do
  @languages [
    %{name: "Elixir", exts: [".ex", ".exs"], line: "#", block: [{"\"\"\"", "\"\"\""}]},
    %{name: "Erlang", exts: [".erl", ".hrl"], line: "%"},
    %{
      name: "JavaScript",
      exts: [".js", ".mjs", ".cjs", ".jsx"],
      line: "//",
      block: [{"/*", "*/"}]
    },
    %{
      name: "TypeScript",
      exts: [".ts", ".tsx", ".mts", ".cts"],
      line: "//",
      block: [{"/*", "*/"}]
    },
    %{
      name: "Python",
      exts: [".py", ".pyi", ".pyw"],
      line: "#",
      block: [{"\"\"\"", "\"\"\""}, {"'''", "'''"}]
    },
    %{
      name: "Ruby",
      exts: [".rb", ".rake", ".gemspec"],
      names: [
        "Gemfile",
        "Rakefile",
        "Brewfile",
        "Vagrantfile",
        "Podfile",
        "Fastfile",
        "Appfile",
        "Berksfile",
        "Guardfile"
      ],
      line: "#",
      block: [{"=begin", "=end"}]
    },
    %{name: "Java", exts: [".java"], line: "//", block: [{"/*", "*/"}]},
    %{name: "C", exts: [".c", ".h"], line: "//", block: [{"/*", "*/"}]},
    %{
      name: "C++",
      exts: [".cc", ".cpp", ".cxx", ".hpp", ".hh", ".hxx", ".c++", ".h++", ".ipp"],
      line: "//",
      block: [{"/*", "*/"}]
    },
    %{name: "C#", exts: [".cs", ".csx"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Kotlin", exts: [".kt", ".kts"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Swift", exts: [".swift"], line: "//", block: [{"/*", "*/"}]},
    %{
      name: "Go",
      exts: [".go"],
      names: ["go.mod"],
      line: "//",
      block: [{"/*", "*/"}]
    },
    %{name: "Rust", exts: [".rs"], line: "//", block: [{"/*", "*/"}]},
    %{name: "PHP", exts: [".php", ".phtml"], line: ["//", "#"], block: [{"/*", "*/"}]},
    %{
      name: "Shell",
      exts: [".sh", ".bash", ".zsh", ".fish", ".ksh", ".csh", ".dash"],
      names: ["PKGBUILD"],
      line: "#"
    },
    %{name: "Haskell", exts: [".hs", ".lhs"], line: "--", block: [{"{-", "-}"}]},
    %{name: "SQL", exts: [".sql"], line: "--", block: [{"/*", "*/"}]},
    %{name: "Lua", exts: [".lua"], line: "--", block: [{"--[[", "]]"}]},
    %{
      name: "Clojure",
      exts: [".clj", ".cljs", ".cljc", ".edn"],
      line: ";",
      block: [{"#|", "|#"}]
    },
    %{name: "Lisp", exts: [".lisp", ".el", ".lsp"], line: ";"},
    %{name: "HTML", exts: [".html", ".htm", ".xhtml"], block: [{"<!--", "-->"}]},
    %{
      name: "XML",
      exts: [".xml", ".svg", ".xsd", ".xsl", ".plist", ".dtd"],
      block: [{"<!--", "-->"}]
    },
    %{name: "CSS", exts: [".css"], block: [{"/*", "*/"}]},
    %{name: "SCSS", exts: [".scss", ".sass"], line: "//", block: [{"/*", "*/"}]},
    %{
      name: "Markdown",
      exts: [".md", ".markdown", ".mdown", ".mkd"],
      block: [{"<!--", "-->"}]
    },
    %{name: "YAML", exts: [".yml", ".yaml"], line: "#"},
    %{name: "TOML", exts: [".toml"], line: "#"},
    %{
      name: "Dockerfile",
      exts: [".dockerfile"],
      names: ["Dockerfile", "Containerfile", "dockerfile"],
      line: "#"
    },
    %{
      name: "Makefile",
      exts: [".mk", ".mak"],
      names: ["Makefile", "makefile", "GNUmakefile"],
      line: "#"
    },
    %{
      name: "Vim script",
      exts: [".vim"],
      names: [".vimrc", "_vimrc", ".gvimrc", "vimrc"],
      line: "\""
    },
    %{
      name: "Vue",
      exts: [".vue"],
      line: "//",
      block: [{"/*", "*/"}, {"<!--", "-->"}]
    },
    %{
      name: "Svelte",
      exts: [".svelte"],
      line: "//",
      block: [{"/*", "*/"}, {"<!--", "-->"}]
    },
    %{
      name: "Astro",
      exts: [".astro"],
      line: "//",
      block: [{"/*", "*/"}, {"<!--", "-->"}]
    },
    %{
      name: "HEEx",
      exts: [".heex", ".eex", ".leex"],
      block: [{"<!--", "-->"}, {"<%#", "%>"}]
    },
    %{name: "JSON", exts: [".json", ".jsonl", ".geojson"]},
    %{name: "JSONC", exts: [".jsonc", ".json5"], line: "//", block: [{"/*", "*/"}]},
    %{name: "GraphQL", exts: [".graphql", ".gql"], line: "#"},
    %{name: "Protobuf", exts: [".proto"], line: "//", block: [{"/*", "*/"}]},
    %{
      name: "Handlebars",
      exts: [".hbs", ".handlebars", ".mustache"],
      block: [{"{{!--", "--}}"}, {"{{!", "}}"}, {"<!--", "-->"}]
    },
    %{name: "Less", exts: [".less"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Stylus", exts: [".styl"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Pug", exts: [".pug", ".jade"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Haml", exts: [".haml"], line: ["-#", "/"]},
    %{name: "ERB", exts: [".erb", ".rhtml"], block: [{"<%#", "%>"}, {"<!--", "-->"}]},
    %{name: "OCaml", exts: [".ml", ".mli"], block: [{"(*", "*)"}]},
    %{name: "F#", exts: [".fs", ".fsi", ".fsx"], line: "//", block: [{"(*", "*)"}]},
    %{name: "Dart", exts: [".dart"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Scala", exts: [".scala", ".sc"], line: "//", block: [{"/*", "*/"}]},
    %{
      name: "Groovy",
      exts: [".groovy", ".gvy", ".gradle"],
      names: ["Jenkinsfile"],
      line: "//",
      block: [{"/*", "*/"}]
    },
    %{
      name: "Perl",
      exts: [".pl", ".pm", ".t", ".pod"],
      line: "#",
      block: [
        {"=pod", "=cut"},
        {"=head1", "=cut"},
        {"=head2", "=cut"},
        {"=head3", "=cut"},
        {"=head4", "=cut"},
        {"=over", "=back"}
      ]
    },
    %{name: "R", exts: [".r"], line: "#"},
    %{name: "Julia", exts: [".jl"], line: "#", block: [{"#=", "=#"}]},
    %{
      name: "MATLAB",
      exts: [".m"],
      line: ["%", "//"],
      block: [{"%{", "%}"}, {"/*", "*/"}]
    },
    %{name: "Objective-C", exts: [".mm"], line: "//", block: [{"/*", "*/"}]},
    %{name: "PowerShell", exts: [".ps1", ".psm1", ".psd1"], line: "#", block: [{"<#", "#>"}]},
    %{name: "Batch", exts: [".bat", ".cmd"], line: ["::", "REM", "rem"]},
    %{name: "Zig", exts: [".zig"], line: "//"},
    %{name: "Nim", exts: [".nim", ".nims", ".nimble"], line: "#", block: [{"#[", "]#"}]},
    %{name: "Crystal", exts: [".cr"], line: "#"},
    %{name: "D", exts: [".d"], line: "//", block: [{"/*", "*/"}, {"/+", "+/"}]},
    %{name: "Fortran", exts: [".f", ".f90", ".f95", ".for", ".f03"], line: "!"},
    %{name: "Ada", exts: [".adb", ".ads"], line: "--"},
    %{
      name: "Pascal",
      exts: [".pas", ".pp", ".dpr"],
      line: "//",
      block: [{"(*", "*)"}, {"{", "}"}]
    },
    %{name: "Assembly", exts: [".s", ".asm", ".nasm"], line: [";", "#", "//"]},
    %{name: "COBOL", exts: [".cbl", ".cob", ".cpy"], line: "*>"},
    %{name: "TeX", exts: [".tex", ".sty", ".cls", ".bib"], line: "%"},
    %{name: "CoffeeScript", exts: [".coffee"], line: "#", block: [{"###", "###"}]},
    %{name: "Elm", exts: [".elm"], line: "--", block: [{"{-", "-}"}]},
    %{name: "Gleam", exts: [".gleam"], line: "//"},
    %{name: "Reason", exts: [".re"], line: "//", block: [{"/*", "*/"}]},
    %{name: "ReScript", exts: [".res", ".resi"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Racket", exts: [".rkt"], line: ";", block: [{"#|", "|#"}]},
    %{name: "Scheme", exts: [".scm", ".ss"], line: ";"},
    %{name: "Idris", exts: [".idr"], line: "--", block: [{"{-", "-}"}]},
    %{name: "Agda", exts: [".agda", ".lagda"], line: "--", block: [{"{-", "-}"}]},
    %{name: "Lean", exts: [".lean"], line: "--", block: [{"/-", "-/"}]},
    %{name: "Coq", exts: [".v"], block: [{"(*", "*)"}]},
    %{name: "Verilog", exts: [".sv", ".svh"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Prolog", exts: [".pro", ".p"], line: "%", block: [{"/*", "*/"}]},
    %{name: "PureScript", exts: [".purs"], line: "--", block: [{"{-", "-}"}]},
    %{name: "Forth", exts: [".fth", ".forth"], line: "\\"},
    %{name: "Solidity", exts: [".sol"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Terraform", exts: [".tf", ".tfvars"], line: ["#", "//"], block: [{"/*", "*/"}]},
    %{name: "HCL", exts: [".hcl"], line: ["#", "//"], block: [{"/*", "*/"}]},
    %{name: "Nix", exts: [".nix"], line: "#", block: [{"/*", "*/"}]},
    %{name: "CMake", exts: [".cmake"], names: ["CMakeLists.txt"], line: "#"},
    %{
      name: "Starlark",
      exts: [".bzl", ".bazel"],
      names: ["BUILD", "BUILD.bazel", "WORKSPACE", "BUCK", "BUILD.buck"],
      line: "#"
    },
    %{name: "Just", names: ["justfile", "Justfile", ".justfile"], line: "#"},
    %{
      name: "INI",
      exts: [".ini", ".cfg", ".conf", ".properties", ".editorconfig"],
      line: ["#", ";"]
    },
    %{name: "Visual Basic", exts: [".vb", ".vbs"], line: "'"},
    %{name: "RestructuredText", exts: [".rst"], line: ".."},
    %{name: "AsciiDoc", exts: [".adoc", ".asciidoc"], line: "//", block: [{"////", "////"}]},
    %{name: "Org", exts: [".org"], line: "#"}
  ]

  @ext_map for lang <- @languages, ext <- lang[:exts] || [], into: %{}, do: {ext, lang[:name]}
  @name_map for lang <- @languages, name <- lang[:names] || [], into: %{}, do: {name, lang[:name]}
  @rules_map Map.new(@languages, fn lang -> {lang[:name], lang} end)

  def all, do: @languages

  def detect(filename) do
    ext = Path.extname(filename) |> String.downcase()
    @ext_map[ext] || @name_map[Path.basename(filename)]
  end

  def rules(name), do: @rules_map[name]
end
