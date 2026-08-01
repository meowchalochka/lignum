defmodule Lignum do
  alias Lignum.{Counter, Report}

  @spec count(Path.t(), keyword()) :: [Counter.stat()]
  def count(path, opts \\ []) do
    Counter.walk(path, opts)
  end

  @spec summarize([Counter.stat()]) :: [Report.entry()]
  def summarize(stats), do: Report.summarize(stats)

  def totals(stats), do: stats |> Report.summarize() |> Report.totals()
end
