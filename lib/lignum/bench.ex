defmodule Lignum.Bench do
  alias Lignum.Counter

  def run(path) do
    path = path || "."

    {lignum_ms, stats} = time(fn -> Counter.walk(path) end)
    total = Enum.sum_by(stats, & &1.total)
    memory = div(:erlang.memory(:total), 1024 * 1024)

    IO.puts("path:    #{path}")
    IO.puts("lignum:  #{fmt(lignum_ms)}  #{total} lines  (#{memory} MB)")
    IO.puts("tokei:   #{fmt_tool("tokei", path)}")
    IO.puts("scc:     #{fmt_tool("scc", path)}")
  end

  defp fmt_tool(name, path) do
    case System.find_executable(name) do
      nil ->
        "not installed"

      _exe ->
        try do
          {ms, total} = measure_tool(name, path)
          "#{fmt(ms)}  #{total} lines"
        rescue
          _ -> "failed"
        end
    end
  end

  defp measure_tool(name, path) do
    {ms, output} = time(fn -> System.cmd(name, [path]) |> elem(0) end)
    {ms, parse_total(output, name)}
  end

  defp parse_total(output, name) do
    lines = output |> String.split("\n") |> Enum.map(&String.trim/1)

    line =
      if name == "tokei" do
        Enum.find(lines, fn l -> String.starts_with?(l, "Total") end) ||
          Enum.at(lines, -2, "")
      else
        List.last(lines)
      end

    line
    |> String.split(~r/\s+/)
    |> List.last()
    |> String.replace(~r/\D/, "")
    |> String.to_integer()
  rescue
    _ -> 0
  end

  defp time(fun) do
    start = System.monotonic_time(:millisecond)
    result = fun.()
    {System.monotonic_time(:millisecond) - start, result}
  end

  defp fmt(ms) when ms < 1000, do: "#{ms} ms"
  defp fmt(ms), do: "#{Float.round(ms / 1000, 1)} s"
end
