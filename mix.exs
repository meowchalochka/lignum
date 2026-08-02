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
      aliases: aliases(),
      dialyzer: dialyzer()
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp dialyzer do
    [plt_add_apps: [:mix]]
  end

  defp aliases do
    [
      install: ["escript.build", "cmd mkdir -p ~/.local/bin && cp -f lignum ~/.local/bin/lignum"]
    ]
  end
end
