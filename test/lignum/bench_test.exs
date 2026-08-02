defmodule Lignum.BenchTest do
  use ExUnit.Case, async: true

  alias Lignum.Bench

  test "run/1 prints lignum timing and tool availability" do
    output = ExUnit.CaptureIO.capture_io(fn -> Bench.run(".") end)

    assert output =~ "path:"
    assert output =~ "lignum:"
    assert output =~ "lines"
  end
end
