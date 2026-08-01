defmodule Lignum.CLI do
  alias Lignum.{Counter, Report, Tree}

  @switches [
    ignore: :keep,
    verbose: :boolean,
    tree: :boolean,
    top: :integer,
    max_depth: :integer,
    hidden: :boolean,
    follow_symlinks: :boolean,
    bar_width: :integer,
    sort_by: :string,
    color: :boolean,
    no_color: :boolean,
    help: :boolean,
    version: :boolean
  ]

  @aliases [i: :ignore, v: :verbose, h: :help]
  @sort_keys ~w(total name files code)

  @spec main([String.t()]) :: no_return()
  def main(args) do
    case OptionParser.parse(args, switches: @switches, aliases: @aliases) do
      {opts, positionals, []} ->
        run(opts, positionals)

      {_opts, _positionals, errors} ->
        Enum.each(errors, &IO.puts(:stderr, "lignum: #{elem(&1, 0)} #{elem(&1, 1)}"))
        IO.puts(:stderr, usage())
        System.halt(2)
    end
  end

  defp run(opts, positionals) do
    cond do
      opts[:help] ->
        IO.puts(usage())
        System.halt(0)

      opts[:version] ->
        IO.puts("lignum #{version()}")
        System.halt(0)

      length(positionals) > 1 ->
        IO.puts(:stderr, "lignum: expected one path, got: #{Enum.join(positionals, ", ")}")
        IO.puts(:stderr, usage())
        System.halt(2)

      invalid_sort?(opts) ->
        IO.puts(:stderr, "lignum: --sort-by accepts one of: #{Enum.join(@sort_keys, ", ")}")
        System.halt(2)

      true ->
        path = List.first(positionals) || "."
        count(path, opts)
    end
  end

  defp count(path, opts) do
    case File.lstat(path) do
      {:ok, _} ->
        start = System.monotonic_time(:millisecond)

        walk_opts =
          [ignore: opts[:ignore] || []]
          |> maybe_put(:max_depth, opts[:max_depth])
          |> maybe_put(:hidden, opts[:hidden])
          |> maybe_put(:follow_symlinks, opts[:follow_symlinks])

        stats = Counter.walk(path, walk_opts)
        elapsed = System.monotonic_time(:millisecond) - start

        report_opts = [
          sort_by: String.to_atom(opts[:sort_by] || "total"),
          color: color?(opts),
          elapsed_ms: elapsed,
          limit: opts[:top],
          bar_width: opts[:bar_width]
        ]

        output =
          case {opts[:tree], opts[:verbose]} do
            {true, _} ->
              Tree.render(stats, [root: path] ++ report_opts)

            {_, true} ->
              Report.verbose(stats, path)

            _ ->
              Report.summary(stats, [root: path] ++ report_opts) <>
                "\n\n" <>
                Report.table(Report.summarize(stats), report_opts)
          end

        out(output)
        System.halt(0)

      {:error, reason} ->
        IO.puts(:stderr, "lignum: cannot read #{path}: #{:file.format_error(reason)}")
        System.halt(1)
    end
  end

  defp maybe_put(opts, _key, nil), do: opts
  defp maybe_put(opts, key, value), do: Keyword.put(opts, key, value)

  defp color?(opts) do
    cond do
      opts[:no_color] -> false
      opts[:color] -> true
      true -> IO.ANSI.enabled?()
    end
  end

  defp invalid_sort?(opts) do
    case opts[:sort_by] do
      nil -> false
      value -> value not in @sort_keys
    end
  end

  defp version do
    case Application.spec(:lignum, :vsn) do
      [vsn] -> List.to_string(vsn)
      _ -> "0.1.0"
    end
  end

  defp out(str) do
    try do
      IO.puts(str)
    rescue
      _ -> :ok
    end
  end

  defp usage do
    """
    lignum — count lines of code in a project

    Usage: lignum [PATH] [options]

    Modes:
          --tree           show a directory tree of where code lives
      -v, --verbose        per-file listing

    Options:
      -i, --ignore DIR     additionally ignore a directory (repeatable)
          --top N          show only the top-N languages
          --max-depth N    do not descend deeper than N levels (in the tree)
          --hidden         include hidden files and directories
          --follow-symlinks   follow symbolic links
          --sort-by KEY    sort by: total (default), name, files, code
          --bar-width N    width of the bar in the Size column
          --color          force colors on
          --no-color       disable colors
      -h, --help           show this help
          --version        show the version

    Ignored by default: #{inspect(Lignum.Ignored.ignored_dirs())}
    """
  end
end
