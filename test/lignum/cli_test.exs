defmodule Lignum.CLITest do
  use ExUnit.Case, async: true

  alias Lignum.CLI
  alias LignumTest.Support.Fixture

  describe "parse/1" do
    test "accepts a path" do
      assert CLI.parse(["src"]) == {:ok, [], ["src"]}
    end

    test "accepts options" do
      assert {:ok, opts, []} = CLI.parse(["--tree", "--no-color"])
      assert opts[:tree] == true
      assert opts[:color] == false
    end

    test "rejects unknown options" do
      assert {:error, errors} = CLI.parse(["--bogus"])
      assert Enum.any?(errors, &(&1 =~ "unknown option --bogus"))
    end

    test "rejects bad flag values" do
      assert {:error, errors} = CLI.parse(["--top", "abc"])
      assert Enum.any?(errors, &(&1 =~ "invalid option --top"))
    end
  end

  describe "run/2" do
    test "help prints usage and exits 0" do
      assert {:ok, output, 0} = CLI.run([help: true], [])
      assert output =~ "Usage: lignum"
      assert output =~ "--gitignore"
    end

    test "version prints a version string" do
      assert {:ok, output, 0} = CLI.run([version: true], [])
      assert output =~ "lignum"
    end

    test "more than one path is an error" do
      assert {:error, message, 2} = CLI.run([], ["a", "b"])
      assert message =~ "expected one path"
    end

    test "invalid sort key is an error" do
      assert {:error, message, 2} = CLI.run([sort_by: "nope"], ["."])
      assert message =~ "--sort-by accepts"
    end

    test "nonexistent path returns exit 1" do
      assert {:error, message, 1} = CLI.run([], ["/nonexistent/lignum_xyz"])
      assert message =~ "cannot read"
    end

    test "counts a directory and prints summary and table" do
      root = Fixture.create(%{"lib/a.ex" => "x = 1\n", "README.md" => "hello\n"})

      assert {:ok, output, 0} = CLI.run([color: false], [root])
      assert output =~ "Summary"
      assert output =~ "Total"
      assert output =~ "Elixir"
    end

    test "verbose mode lists files" do
      root = Fixture.create(%{"lib/a.ex" => "x = 1\n"})

      assert {:ok, output, 0} = CLI.run([color: false, verbose: true], [root])
      assert output =~ "a.ex"
    end

    test "tree mode renders the directory tree" do
      root = Fixture.create(%{"lib/a.ex" => "x = 1\n"})

      assert {:ok, output, 0} = CLI.run([color: false, tree: true], [root])
      assert output =~ "lib"
      assert output =~ "a.ex"
    end

    test "quiet mode prints the summary only" do
      root = Fixture.create(%{"lib/a.ex" => "x = 1\n"})

      assert {:ok, output, 0} = CLI.run([color: false, quiet: true], [root])
      assert output =~ "Summary"
      assert output =~ "Files"
      refute output =~ "Language"
    end
  end

  describe "gitignore support" do
    test "--gitignore excludes ignored files" do
      root =
        Fixture.create(%{
          "a.ex" => "x\n",
          "b.log" => "y\n",
          ".gitignore" => "*.log\n"
        })

      assert {:ok, no_gitignore, 0} = CLI.run([color: false], [root])
      assert no_gitignore =~ "2"

      assert {:ok, with_gitignore, 0} = CLI.run([color: false, gitignore: true], [root])
      assert with_gitignore =~ "1"
    end
  end
end
