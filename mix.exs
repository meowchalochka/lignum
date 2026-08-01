defmodule Lignum.MixProject do
  use Mix.Project

  def project do
    [
      app: :lignum,
      version: "0.1.0",
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      elixirc_paths: elixirc_paths(Mix.env()),
      deps: deps(),
      escript: [main_module: Lignum.CLI],
      aliases: aliases()
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    []
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp aliases do
    [
      install: ["escript.build", "cmd mkdir -p ~/.local/bin && cp -f lignum ~/.local/bin/lignum"]
    ]
  end
end
