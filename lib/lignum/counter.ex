defmodule Lignum.Counter do
  alias Lignum.{GitIgnore, Ignored, Language}

  defstruct [:language, :path, code: 0, blank: 0, comment: 0, total: 0, files: 1]

  @type stat :: %__MODULE__{}

  @parallel_threshold 32
  @max_file_size 50 * 1024 * 1024

  @spec walk(Path.t(), keyword()) :: [stat()]
  def walk(root, opts \\ []) do
    ctx = %{
      extra: Keyword.get(opts, :ignore, []),
      max_depth: opts[:max_depth],
      hidden: opts[:hidden] || false,
      follow: opts[:follow_symlinks] || false,
      gitignore: opts[:gitignore] || false,
      patterns: [],
      visited: MapSet.new([canon(Path.expand(root))])
    }

    walk_lstat(root, ctx)
  end

  defp walk_lstat(path, ctx) do
    case File.lstat(path) do
      {:ok, %File.Stat{type: :directory}} ->
        path |> collect_dir(0, ctx, []) |> count_files()

      {:ok, %File.Stat{type: :regular} = stat} ->
        [stat_file(path, Path.basename(path), stat)]

      {:ok, %File.Stat{type: :symlink}} ->
        follow_symlink(path, ctx)

      _ ->
        []
    end
  end

  defp follow_symlink(path, ctx) do
    case File.stat(path) do
      {:ok, %File.Stat{type: :directory}} ->
        path |> collect_dir(0, ctx, []) |> count_files()

      {:ok, %File.Stat{type: :regular} = stat} ->
        [stat_file(path, Path.basename(path), stat)]

      _ ->
        []
    end
  end

  defp collect_dir(dir, depth, ctx, acc) do
    ctx = maybe_load_gitignore(dir, ctx)

    case File.ls(dir) do
      {:ok, entries} ->
        entries
        |> Enum.sort()
        |> Enum.reduce(acc, fn entry, acc ->
          process_entry(Path.join(dir, entry), entry, depth, ctx, acc)
        end)

      {:error, _} ->
        acc
    end
  end

  defp process_entry(path, entry, depth, ctx, acc) do
    case File.lstat(path) do
      {:ok, %File.Stat{type: :directory}} ->
        if skip?(entry, path, ctx, :dir), do: acc, else: recurse_dir(path, depth, ctx, acc)

      {:ok, %File.Stat{type: :regular} = stat} ->
        if skip?(entry, path, ctx, :file), do: acc, else: [{path, entry, stat} | acc]

      {:ok, %File.Stat{type: :symlink}} ->
        if ctx.follow and not skip?(entry, path, ctx, :file),
          do: handle_symlink(path, entry, depth, ctx, acc),
          else: acc

      _ ->
        acc
    end
  end

  defp recurse_dir(path, depth, ctx, acc) do
    if ctx.max_depth && depth + 1 > ctx.max_depth do
      acc
    else
      canonical = canon(path)

      if MapSet.member?(ctx.visited, canonical) do
        acc
      else
        walk_ctx = %{ctx | visited: MapSet.put(ctx.visited, canonical)}
        collect_dir(path, depth + 1, walk_ctx, acc)
      end
    end
  end

  defp handle_symlink(path, entry, depth, ctx, acc) do
    case File.stat(path) do
      {:ok, %File.Stat{type: :directory}} -> recurse_dir(path, depth, ctx, acc)
      {:ok, %File.Stat{type: :regular} = stat} -> [{path, entry, stat} | acc]
      _ -> acc
    end
  end

  defp skip?(entry, path, ctx, type) do
    (not ctx.hidden and hidden?(entry)) or
      (type == :dir and Ignored.dir?(entry, ctx.extra)) or
      (type == :file and Ignored.file?(entry)) or
      (ctx.gitignore and gitignored?(ctx.patterns, path, type))
  end

  defp hidden?(entry), do: String.starts_with?(entry, ".")

  defp gitignored?(patterns, path, type) do
    Enum.reduce(patterns, false, fn {negated, base, compiled}, acc ->
      rel = Path.relative_to(path, base)

      if GitIgnore.match?(compiled, rel, type == :dir), do: not negated, else: acc
    end)
  end

  defp maybe_load_gitignore(dir, ctx) do
    if ctx.gitignore do
      case File.read(Path.join(dir, ".gitignore")) do
        {:ok, content} -> %{ctx | patterns: load_patterns(content, dir, ctx.patterns)}
        {:error, _} -> ctx
      end
    else
      ctx
    end
  end

  defp load_patterns(content, dir, acc) do
    patterns =
      GitIgnore.parse(content)
      |> Enum.map(fn {negated, compiled} -> {negated, dir, compiled} end)

    acc ++ patterns
  end

  defp canon(path) do
    path
    |> String.split("/")
    |> Enum.reduce([], fn
      "..", acc -> Enum.drop(acc, 1)
      ".", acc -> acc
      part, acc -> [part | acc]
    end)
    |> Enum.reverse()
    |> Enum.join("/")
  end

  defp count_files(files) do
    if length(files) < @parallel_threshold do
      Enum.map(files, fn {path, basename, stat} -> stat_file(path, basename, stat) end)
    else
      files
      |> Task.async_stream(
        fn {path, basename, stat} -> stat_file(path, basename, stat) end,
        max_concurrency: System.schedulers_online() * 2,
        ordered: false,
        timeout: :infinity
      )
      |> Enum.map(fn {:ok, stat} -> stat end)
    end
  end

  defp stat_file(path, basename, stat) do
    language = Language.detect(basename)
    lang = language || "Other"

    if stat.size > @max_file_size do
      %__MODULE__{language: lang, path: path}
    else
      case File.read(path) do
        {:ok, content} ->
          %__MODULE__{language: lang, path: path}
          |> Map.merge(count_or_skip(content, language))

        {:error, _} ->
          %__MODULE__{language: lang, path: path}
      end
    end
  end

  defp count_or_skip(content, language) do
    if Ignored.binary?(content) do
      %{}
    else
      count_lines(content, language)
    end
  end

  def count_lines(content, language) do
    rules =
      case language && Language.rules(language) do
        nil -> nil
        lang -> %{line: normalize_line(lang[:line]), block: lang[:block] || []}
      end

    scan_lines(content, rules, %{code: 0, blank: 0, comment: 0, total: 0, state: :code})
    |> Map.take([:code, :blank, :comment, :total])
  end

  defp normalize_line(nil), do: []
  defp normalize_line(marker) when is_binary(marker), do: [marker]
  defp normalize_line(markers) when is_list(markers), do: markers

  defp scan_lines(content, rules, acc) do
    case :binary.match(content, "\n") do
      :nomatch ->
        if content == "" or content == "\r" do
          acc
        else
          acc |> process_line(strip_cr(content), rules)
        end

      {pos, 1} ->
        line = binary_part(content, 0, pos)
        rest = binary_part(content, pos + 1, byte_size(content) - pos - 1)
        scan_lines(rest, rules, process_line(acc, strip_cr(line), rules))
    end
  end

  defp process_line(acc, line, rules) do
    {kind, state} = classify(line, acc.state, rules)
    acc = %{acc | state: state, total: acc.total + 1}

    case kind do
      :blank -> %{acc | blank: acc.blank + 1}
      :comment -> %{acc | comment: acc.comment + 1}
      :code -> %{acc | code: acc.code + 1}
    end
  end

  defp strip_cr(line) do
    size = byte_size(line)

    if size > 0 and :binary.at(line, size - 1) == ?\r,
      do: binary_part(line, 0, size - 1),
      else: line
  end

  defp classify(line, state, rules) do
    if blank?(line) do
      {:blank, state}
    else
      fast_path(line, state, rules)
    end
  end

  defp blank?(line) do
    all_ws?(line, 0, byte_size(line))
  end

  defp all_ws?(_line, i, size) when i >= size, do: true

  defp all_ws?(line, i, size) do
    case :binary.at(line, i) do
      ch when ch in [?\s, ?\t, ?\r, ?\v, ?\f, 0xA0] -> all_ws?(line, i + 1, size)
      _ -> false
    end
  end

  defp fast_path(line, state, nil) do
    _ = line
    {:code, state}
  end

  defp fast_path(line, {:block, close}, rules) do
    if String.contains?(line, close) do
      scan(line, {:block, close}, rules, false, nil)
    else
      {:comment, {:block, close}}
    end
  end

  defp fast_path(line, :code, rules) do
    markers = rules.line ++ Enum.map(rules.block, &elem(&1, 0))

    if markers != [] and String.contains?(line, markers) do
      scan(line, :code, rules, false, nil)
    else
      {:code, :code}
    end
  end

  defp scan("", state, _rules, has_code, _prev) do
    {if(has_code, do: :code, else: :comment), state}
  end

  defp scan(line, {:block, close}, rules, has_code, prev) do
    case :binary.match(line, close) do
      :nomatch ->
        {if(has_code, do: :code, else: :comment), {:block, close}}

      {pos, len} ->
        before = binary_part(line, 0, pos)
        tail = binary_part(line, pos + len, byte_size(line) - pos - len)
        prev = if before == "", do: prev, else: String.last(before)
        scan(tail, :code, rules, has_code, prev)
    end
  end

  defp scan(line, :code, rules, has_code, prev) do
    case block_open(line, rules) do
      {open, close} -> scan_block_open(line, open, close, rules, has_code)
      nil -> scan_plain(line, rules, has_code, prev)
    end
  end

  defp scan_block_open(line, open, close, rules, has_code) do
    after_open = binary_part(line, byte_size(open), byte_size(line) - byte_size(open))

    case :binary.match(after_open, close) do
      :nomatch ->
        {if(has_code, do: :code, else: :comment), {:block, close}}

      {pos, len} ->
        tail = binary_part(after_open, pos + len, byte_size(after_open) - pos - len)
        scan(tail, :code, rules, has_code, nil)
    end
  end

  defp scan_plain(line, rules, has_code, prev) do
    if line_comment?(line, rules, prev) do
      {if(has_code, do: :code, else: :comment), :code}
    else
      {ch, tail} = String.split_at(line, 1)
      has_code = if ch in [" ", "\t"], do: has_code, else: true
      scan(tail, :code, rules, has_code, ch)
    end
  end

  defp block_open(line, rules) do
    Enum.find_value(rules.block, fn {open, close} ->
      if starts_with?(line, open), do: {open, close}
    end)
  end

  defp line_comment?(line, rules, prev) do
    Enum.any?(rules.line, fn marker ->
      starts_with?(line, marker) and not word_char?(prev)
    end)
  end

  defp starts_with?(binary, prefix) do
    :binary.match(binary, prefix) == {0, byte_size(prefix)}
  end

  defp word_char?(nil), do: false

  defp word_char?(<<ch>>) do
    ch in ?a..?z or ch in ?A..?Z or ch in ?0..?9 or ch == ?_
  end

  defp word_char?(_), do: false
end
