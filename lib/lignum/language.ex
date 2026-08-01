defmodule Lignum.Language do
  @languages [
    %{
      name: "Elixir",
      exts: [".ex", ".exs", ".exs.ex"],
      line: "#",
      block: [{"\"\"\"", "\"\"\""}]
    },
    %{name: "Erlang", exts: [".erl", ".hrl"], line: "%"},
    %{
      name: "JavaScript",
      exts: [".js", ".mjs", ".cjs", ".jsx"],
      line: "//",
      block: [{"/*", "*/"}]
    },
    %{name: "TypeScript", exts: [".ts", ".tsx"], line: "//", block: [{"/*", "*/"}]},
    %{
      name: "Python",
      exts: [".py", ".pyi"],
      line: "#",
      block: [{"\"\"\"", "\"\"\""}, {"'''", "'''"}]
    },
    %{
      name: "Ruby",
      exts: [".rb", ".rake"],
      names: ["Gemfile", "Rakefile"],
      line: "#",
      block: [{"=begin", "=end"}]
    },
    %{name: "Java", exts: [".java"], line: "//", block: [{"/*", "*/"}]},
    %{name: "C", exts: [".c", ".h"], line: "//", block: [{"/*", "*/"}]},
    %{
      name: "C++",
      exts: [".cc", ".cpp", ".cxx", ".hpp", ".hh"],
      line: "//",
      block: [{"/*", "*/"}]
    },
    %{name: "C#", exts: [".cs"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Kotlin", exts: [".kt", ".kts"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Swift", exts: [".swift"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Go", exts: [".go"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Rust", exts: [".rs"], line: "//", block: [{"/*", "*/"}]},
    %{name: "PHP", exts: [".php"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Shell", exts: [".sh", ".bash", ".zsh"], line: "#"},
    %{name: "Haskell", exts: [".hs"], line: "--", block: [{"{-", "-}"}]},
    %{name: "SQL", exts: [".sql"], line: "--", block: [{"/*", "*/"}]},
    %{name: "Lua", exts: [".lua"], line: "--", block: [{"--[[", "]]"}]},
    %{name: "Clojure", exts: [".clj", ".cljs", ".cljc"], line: ";", block: [{"#|", "|#"}]},
    %{name: "Lisp", exts: [".lisp", ".el"], line: ";"},
    %{name: "HTML", exts: [".html", ".htm"], block: [{"<!--", "-->"}]},
    %{name: "XML", exts: [".xml", ".svg", ".xsd"], block: [{"<!--", "-->"}]},
    %{name: "CSS", exts: [".css"], block: [{"/*", "*/"}]},
    %{name: "SCSS", exts: [".scss", ".sass"], line: "//", block: [{"/*", "*/"}]},
    %{name: "Markdown", exts: [".md", ".markdown"], block: [{"<!--", "-->"}]},
    %{name: "YAML", exts: [".yml", ".yaml"], line: "#"},
    %{name: "TOML", exts: [".toml"], line: "#"},
    %{name: "Dockerfile", names: ["Dockerfile"], line: "#"},
    %{name: "Makefile", names: ["Makefile", "makefile"], line: "#"},
    %{name: "Vim script", exts: [".vim"], line: "\""}
  ]

  def all, do: @languages

  def detect(filename) do
    ext = Path.extname(filename) |> String.downcase()

    case Enum.find(@languages, fn lang -> ext in (lang[:exts] || []) end) do
      nil ->
        base = Path.basename(filename)

        Enum.find_value(@languages, fn lang ->
          if base in (lang[:names] || []), do: lang[:name]
        end)

      lang ->
        lang[:name]
    end
  end

  def rules(name) do
    Enum.find(@languages, fn lang -> lang[:name] == name end)
  end
end
