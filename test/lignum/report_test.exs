defmodule Lignum.ReportTest do
  use ExUnit.Case, async: true

  alias Lignum.Counter
  alias Lignum.Report
  alias Lignum.Style

  defp stat(language, code, blank, comment, files \\ 1) do
    %Counter{
      language: language,
      path: "x",
      files: files,
      code: code,
      blank: blank,
      comment: comment,
      total: code + blank + comment
    }
  end

  describe "summarize/1" do
    test "groups by language and sums" do
      stats = [
        stat("Elixir", 10, 2, 1),
        stat("Elixir", 5, 1, 0),
        stat("JavaScript", 3, 0, 1)
      ]

      assert Report.summarize(stats) == [
               %{language: "Elixir", files: 2, code: 15, blank: 3, comment: 1, total: 19},
               %{language: "JavaScript", files: 1, code: 3, blank: 0, comment: 1, total: 4}
             ]
    end

    test "empty list" do
      assert Report.summarize([]) == []
    end
  end

  describe "totals/1" do
    test "sums all fields" do
      entries = Report.summarize([stat("Elixir", 10, 2, 1), stat("JS", 3, 0, 1)])

      assert Report.totals(entries) == %{files: 2, code: 13, blank: 2, comment: 2, total: 17}
    end
  end

  describe "table/2" do
    test "contains language rows and a total row" do
      table =
        [stat("Elixir", 10, 2, 1)]
        |> Report.summarize()
        |> Report.table(color: false)

      assert table =~ "Elixir"
      assert table =~ "Total"
      assert table =~ "Comment"
      assert table =~ "Code"
      assert table =~ "Size"
      assert table =~ "╭"
      assert table =~ "╰"
    end

    test "empty result shows only header and zero totals" do
      table = Report.table([], color: false)

      assert table =~ "Total"
      assert table =~ "0"
      assert table =~ "Language"
    end

    test "sorts by name" do
      stats = [stat("Zeta", 1, 0, 0), stat("Alpha", 2, 0, 0)]

      table = Report.table(Report.summarize(stats), color: false, sort_by: :name)

      assert index_of(table, "Alpha") < index_of(table, "Zeta")
    end

    test "sorts by file count" do
      stats = [stat("A", 100, 0, 0, 1), stat("B", 1, 0, 0, 5)]
      table = Report.table(Report.summarize(stats), color: false, sort_by: :files)

      assert index_of(table, "B") < index_of(table, "A")
    end
  end

  defp index_of(string, needle) do
    case :binary.match(string, needle) do
      {pos, _} -> pos
      :nomatch -> -1
    end
  end

  describe "thousands/1" do
    test "adds separators" do
      assert Style.thousands(0) == "0"
      assert Style.thousands(999) == "999"
      assert Style.thousands(1000) == "1,000"
      assert Style.thousands(2799) == "2,799"
      assert Style.thousands(9164) == "9,164"
      assert Style.thousands(1_234_567) == "1,234,567"
    end
  end

  describe "summary/2" do
    test "contains key fields" do
      s = Report.summary([stat("Elixir", 10, 2, 1)], color: false)

      assert s =~ "Summary"
      assert s =~ "Files"
      assert s =~ "Lines"
      assert s =~ "Code"
      assert s =~ "Avg file"
    end
  end

  describe "table/2 with :limit" do
    test "shows only top-N but keeps full totals" do
      stats = [stat("A", 100, 0, 0), stat("B", 50, 0, 0), stat("C", 10, 0, 0)]

      table = Report.table(Report.summarize(stats), color: false, limit: 2)

      assert table =~ "A"
      assert table =~ "B"
      refute table =~ "│  C"
      assert table =~ "Total"
      assert table =~ "160"
    end
  end
end
