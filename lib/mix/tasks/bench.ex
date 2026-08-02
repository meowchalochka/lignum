defmodule Mix.Tasks.Bench do
  use Mix.Task

  @shortdoc "Measure lignum scanning time, memory and compare with tokei/scc"

  @impl Mix.Task
  def run(args) do
    Lignum.Bench.run(List.first(args))
  end
end
