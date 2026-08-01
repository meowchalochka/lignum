defmodule Lignum.Ignored do
  @ignored_dirs [
    "_build",
    "deps",
    ".git",
    ".hg",
    ".svn",
    "node_modules",
    "dist",
    "build",
    "out",
    "target",
    "coverage",
    "cover",
    "doc",
    ".cache",
    ".next",
    ".nuxt",
    "vendor",
    ".idea",
    ".vscode",
    ".mypy_cache",
    "__pycache__",
    ".pytest_cache",
    ".venv",
    "venv",
    "env",
    ".terraform",
    "tmp"
  ]

  @ignored_files [
    ".DS_Store",
    "Thumbs.db",
    "erl_crash.dump",
    ".env"
  ]

  @junk_exts [
    ".pyc",
    ".pyo",
    ".o",
    ".obj",
    ".a",
    ".so",
    ".dylib",
    ".dll",
    ".exe",
    ".class",
    ".jar",
    ".min.js",
    ".min.css",
    ".map"
  ]

  def ignored_dirs, do: @ignored_dirs

  def dir?(basename, extra \\ []) do
    basename in @ignored_dirs or basename in extra
  end

  def file?(basename) do
    basename in @ignored_files or Path.extname(basename) in @junk_exts
  end

  def binary?(content) do
    not String.valid?(content)
  end
end
