defmodule Lignum.CLI do
  alias Lignum.{Counter, Report, Tree}

  @switches [
    ignore: :keep,
    verbose: :boolean,
    quiet: :boolean,
    tree: :boolean,
    top: :integer,
    max_depth: :integer,
    hidden: :boolean,
    follow_symlinks: :boolean,
    gitignore: :boolean,
    bar_width: :integer,
    sort_by: :string,
    color: :boolean,
    no_color: :boolean,
    help: :boolean,
    version: :boolean
  ]

  @aliases [i: :ignore, v: :verbose, q: :quiet, h: :help]
  @sort_keys ~w(total name files code)

  @spec main([String.t()]) :: no_return()
  def main(args) do
    case parse(args) do
      {:ok, opts, positionals} ->
        case run(opts, positionals) do
          {:ok, output, code} ->
            out(output)
            System.halt(code)

          {:error, message, code} ->
            IO.puts(:stderr, message)
            System.halt(code)
        end

      {:error, errors} ->
        Enum.each(errors, &IO.puts(:stderr, "lignum: #{&1}"))
        IO.puts(:stderr, usage())
        System.halt(2)
    end
  end

  def parse(args) do
    case OptionParser.parse(args, strict: @switches, aliases: @aliases) do
      {opts, positionals, []} -> {:ok, opts, positionals}
      {_opts, _positionals, errors} -> {:error, Enum.map(errors, &format_parse_error/1)}
    end
  end

  def run(opts, positionals) do
    cond do
      opts[:help] ->
        {:ok, usage(), 0}

      opts[:version] ->
        {:ok, "lignum #{version()}", 0}

      length(positionals) > 1 ->
        {:error, "lignum: expected one path, got: #{Enum.join(positionals, ", ")}", 2}

      invalid_sort?(opts) ->
        {:error, "lignum: --sort-by accepts one of: #{Enum.join(@sort_keys, ", ")}", 2}

      true ->
        count(List.first(positionals) || ".", opts)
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
          |> maybe_put(:gitignore, opts[:gitignore])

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
          cond do
            opts[:tree] ->
              Tree.render(stats, [root: path] ++ report_opts)

            opts[:verbose] ->
              Report.verbose(stats, path)

            opts[:quiet] ->
              Report.summary(stats, [root: path] ++ report_opts)

            true ->
              Report.summary(stats, [root: path] ++ report_opts) <>
                "\n\n" <> Report.table(Report.summarize(stats), report_opts)
          end

        {:ok, output, 0}

      {:error, reason} ->
        {:error, "lignum: cannot read #{path}: #{:file.format_error(reason)}", 1}
    end
  end

  defp format_parse_error({flag, value}) when is_binary(value),
    do: "invalid option #{flag} #{value}"

  defp format_parse_error({flag, nil}), do: "unknown option #{flag}"
  defp format_parse_error({flag, _value}), do: "invalid option #{flag}"

  defp maybe_put(opts, _key, nil), do: opts
  defp maybe_put(opts, key, value), do: Keyword.put(opts, key, value)

  defp color?(opts) do
    cond do
      opts[:no_color] -> false
      opts[:color] == false -> false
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
    IO.puts(str)
  rescue
    _ -> :ok
  end

  defp usage do
    """
    lignum — count lines of code in a project

    Usage: lignum [PATH] [options]

    Modes:
          --tree           show a directory tree of where code lives
      -v, --verbose        per-file listing
      -q, --quiet          summary card only

    Options:
      -i, --ignore DIR     additionally ignore a directory (repeatable)
          --top N          show only the top-N languages
          --max-depth N    do not descend deeper than N levels (in the tree)
          --hidden         include hidden files and directories
          --follow-symlinks   follow symbolic links
          --gitignore      respect the project's .gitignore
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
