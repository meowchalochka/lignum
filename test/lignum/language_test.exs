defmodule Lignum.LanguageTest do
  use ExUnit.Case, async: true

  alias Lignum.Language

  describe "detect/1" do
    test "detects by extension" do
      assert Language.detect("foo.ex") == "Elixir"
      assert Language.detect("foo.exs") == "Elixir"
      assert Language.detect("app.js") == "JavaScript"
      assert Language.detect("main.tsx") == "TypeScript"
      assert Language.detect("app.py") == "Python"
      assert Language.detect("main.go") == "Go"
      assert Language.detect("main.rs") == "Rust"
    end

    test "extension matching is case-insensitive" do
      assert Language.detect("FOO.EX") == "Elixir"
    end

    test "detects by file name" do
      assert Language.detect("Dockerfile") == "Dockerfile"
      assert Language.detect("Makefile") == "Makefile"
      assert Language.detect("Gemfile") == "Ruby"
    end

    test "unknown files return nil" do
      assert Language.detect(".gitignore") == nil
      assert Language.detect("data.bin") == nil
    end

    test "a dot in the name does not interfere" do
      assert Language.detect("README.md") == "Markdown"
    end
  end
end
