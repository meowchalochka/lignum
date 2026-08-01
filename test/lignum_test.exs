defmodule LignumTest do
  use ExUnit.Case

  alias LignumTest.Support.Fixture

  test "count/2 walks a project" do
    root =
      Fixture.create(%{
        "lib/a.ex" => "defmodule A do\nend\n",
        "_build/x.ex" => "x\n"
      })

    stats = Lignum.count(root)
    assert [%Lignum.Counter{language: "Elixir", total: 2, files: 1}] = stats
  end

  test "summarize/1 and totals/1" do
    root = Fixture.create(%{"a.ex" => "x\n"})
    stats = Lignum.count(root)

    assert Lignum.summarize(stats) == [
             %{language: "Elixir", files: 1, code: 1, blank: 0, comment: 0, total: 1}
           ]

    assert Lignum.totals(stats) == %{files: 1, code: 1, blank: 0, comment: 0, total: 1}
  end
end
