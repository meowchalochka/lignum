defmodule Lignum.CounterTest do
  use ExUnit.Case, async: true

  alias Lignum.Counter
  alias LignumTest.Support.Fixture

  describe "count_lines/2" do
    test "empty file counts zero lines" do
      assert Counter.count_lines("", "Elixir") == %{code: 0, blank: 0, comment: 0, total: 0}
    end

    test "line without a trailing newline" do
      assert Counter.count_lines("a\nb", "Elixir") == %{code: 2, blank: 0, comment: 0, total: 2}
    end

    test "CRLF line endings" do
      assert Counter.count_lines("a\r\nb\r\n", "Elixir") == %{
               code: 2,
               blank: 0,
               comment: 0,
               total: 2
             }
    end

    test "code, comments and blank lines (Elixir)" do
      content = """
      # comment
      x = 1 # trailing
      y = 2

      """

      assert Counter.count_lines(content, "Elixir") == %{code: 2, blank: 1, comment: 1, total: 4}
    end

    test "single-line block comment" do
      assert Counter.count_lines("/* c */\nx", "JavaScript") == %{
               code: 1,
               blank: 0,
               comment: 1,
               total: 2
             }
    end

    test "multiline block comment" do
      content = "/* first\nsecond\n*/\ncode();"

      assert Counter.count_lines(content, "JavaScript") == %{
               code: 1,
               blank: 0,
               comment: 3,
               total: 4
             }
    end

    test "block comment inline with code" do
      content = "x = /* mid */ 1;"

      assert Counter.count_lines(content, "JavaScript") == %{
               code: 1,
               blank: 0,
               comment: 0,
               total: 1
             }
    end

    test "Elixir heredocs count as comments" do
      content = """
      defmodule A do
        @doc \"""
        Documentation.
        \"""
        def x, do: 1
      end
      """

      assert Counter.count_lines(content, "Elixir") == %{code: 4, blank: 0, comment: 2, total: 6}
    end

    test "trailing comment does not flip a line to comment" do
      assert Counter.count_lines("x = 1 // note", "JavaScript") == %{
               code: 1,
               blank: 0,
               comment: 0,
               total: 1
             }
    end

    test "blank lines inside a block stay blank" do
      content = "/* a\n\n b */\nx"

      assert Counter.count_lines(content, "JavaScript") == %{
               code: 1,
               blank: 1,
               comment: 2,
               total: 4
             }
    end

    test "without known rules everything counts as code" do
      content = "one\n\ntwo\n"

      assert Counter.count_lines(content, nil) == %{code: 2, blank: 1, comment: 0, total: 3}
    end

    test "URL with // does not break a code line" do
      content = "url = \"http://example.com\""

      assert Counter.count_lines(content, "JavaScript") == %{
               code: 1,
               blank: 0,
               comment: 0,
               total: 1
             }
    end

    test "split strings with // stay code when not at line start" do
      content = "a//b"

      assert Counter.count_lines(content, "C") == %{code: 1, blank: 0, comment: 0, total: 1}
    end
  end

  describe "walk/2" do
    test "counts only text files, ignoring standard directories" do
      root =
        Fixture.create(%{
          "lib/a.ex" => "defmodule A do\nend\n",
          "lib/b.exs" => "# hi\nx\n",
          "node_modules/pkg/index.js" => "console.log(1)\n",
          "_build/dev/x.ex" => "x\n",
          "deps/foo/lib/foo.ex" => "y\n",
          "README.md" => "hello\n"
        })

      stats = Counter.walk(root)
      assert Enum.map(stats, & &1.language) |> Enum.sort() == ["Elixir", "Elixir", "Markdown"]

      assert Enum.map(stats, &Path.basename(&1.path)) |> Enum.sort() == [
               "README.md",
               "a.ex",
               "b.exs"
             ]
    end

    test "additional ignore list" do
      root =
        Fixture.create(%{
          "src/a.ex" => "a\n",
          "generated/b.ex" => "b\n"
        })

      stats = Counter.walk(root, ignore: ["generated"])
      assert Enum.map(stats, &Path.basename(&1.path)) == ["a.ex"]
    end

    test "binary files are not counted" do
      root = Fixture.create(%{"img.bin" => <<0, 255, 1, 2>>})

      stats = Counter.walk(root)
      assert [%{language: "Other", total: 0}] = stats
    end

    test "junk files are ignored" do
      root =
        Fixture.create(%{
          "code.ex" => "x\n",
          ".DS_Store" => "x\n",
          "lib.o" => "x\n"
        })

      stats = Counter.walk(root)
      assert [%{language: "Elixir"}] = stats
    end

    test "a file as root" do
      root = Fixture.create(%{"a.ex" => "x\n"})
      stats = Counter.walk("#{root}/a.ex")
      assert [%{language: "Elixir", total: 1}] = stats
    end

    test "nonexistent path returns an empty list" do
      assert Counter.walk("/nonexistent/xyz") == []
    end
  end

  describe "walk/2 with gitignore" do
    test "skips files matched by .gitignore" do
      root =
        Fixture.create(%{
          "a.ex" => "x\n",
          "b.log" => "y\n",
          ".gitignore" => "*.log\n"
        })

      stats = Counter.walk(root, gitignore: true)
      assert Enum.map(stats, &Path.basename(&1.path)) == ["a.ex"]
    end

    test "handles negation" do
      root =
        Fixture.create(%{
          "keep.ex" => "x\n",
          "drop.ex" => "y\n",
          ".gitignore" => "*.ex\n!keep.ex\n"
        })

      stats = Counter.walk(root, gitignore: true)
      assert Enum.map(stats, &Path.basename(&1.path)) == ["keep.ex"]
    end
  end
end
