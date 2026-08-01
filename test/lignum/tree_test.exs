defmodule Lignum.TreeTest do
  use ExUnit.Case, async: true

  alias Lignum.{Counter, Tree}

  defp stat(path, code) do
    %Counter{language: "Elixir", path: path, code: code, blank: 0, comment: 0, total: code}
  end

  describe "render/2" do
    test "collects rows by directories" do
      stats = [
        stat("lib/lignum/cli.ex", 10),
        stat("lib/lignum/counter.ex", 20),
        stat("test/lignum_test.exs", 5)
      ]

      tree = Tree.render(stats, root: ".", color: false)

      assert tree =~ "lib"
      assert tree =~ "lignum"
      assert tree =~ "test"
      assert tree =~ "30"
    end

    test "root total sums all lines" do
      stats = [stat("a.ex", 10), stat("b.ex", 20)]
      tree = Tree.render(stats, root: ".", color: false)
      assert tree =~ "30"
    end

    test "max_depth truncates depth" do
      stats = [stat("a/b/c/deep.ex", 10)]
      tree = Tree.render(stats, root: ".", color: false, max_depth: 3)

      assert tree =~ "c"
      refute tree =~ "deep"
    end

    test "files are shown as leaves" do
      stats = [stat("lib/a.ex", 5), stat("lib/b.ex", 10)]
      tree = Tree.render(stats, root: ".", color: false)

      assert tree =~ "a.ex"
      assert tree =~ "b.ex"
    end

    test "last child is marked with └─" do
      stats = [stat("lib/a.ex", 5), stat("lib/b.ex", 10), stat("lib/c.ex", 1)]
      tree = Tree.render(stats, root: ".", color: false)

      assert index_of(tree, "└─ c.ex") > index_of(tree, "├─ b.ex")
      refute tree =~ "├─ c.ex"
    end
  end

  defp index_of(string, needle) do
    case :binary.match(string, needle) do
      {pos, _} -> pos
      :nomatch -> -1
    end
  end
end
