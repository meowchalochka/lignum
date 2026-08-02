defmodule Lignum.Report do
  alias Lignum.{Counter, Style}

  @type entry :: %{
          language: String.t(),
          files: non_neg_integer(),
          code: non_neg_integer(),
          blank: non_neg_integer(),
          comment: non_neg_integer(),
          total: non_neg_integer()
        }

  @num_cols [:files, :code, :comment, :blank, :total]
  @num_headers ["Files", "Code", "Comment", "Blank", "Total"]

  @spec summarize([Counter.stat()]) :: [entry()]
  def summarize(stats) do
    stats
    |> Enum.group_by(& &1.language)
    |> Enum.map(fn {language, files} ->
      %{
        language: language,
        files: length(files),
        code: files |> Enum.sum_by(& &1.code),
        blank: files |> Enum.sum_by(& &1.blank),
        comment: files |> Enum.sum_by(& &1.comment),
        total: files |> Enum.sum_by(& &1.total)
      }
    end)
    |> Enum.sort_by(& &1.total, :desc)
  end

  @spec totals([entry()]) :: %{
          files: non_neg_integer(),
          code: non_neg_integer(),
          blank: non_neg_integer(),
          comment: non_neg_integer(),
          total: non_neg_integer()
        }
  def totals(entries) do
    sum = fn key -> entries |> Enum.map(&Map.fetch!(&1, key)) |> Enum.sum() end

    %{
      files: sum.(:files),
      code: sum.(:code),
      blank: sum.(:blank),
      comment: sum.(:comment),
      total: sum.(:total)
    }
  end

  @spec table([entry()], keyword()) :: String.t()
  def table(entries, opts \\ []) do
    color? = Style.color?(opts)
    entries = sort_entries(entries, Keyword.get(opts, :sort_by, :total))
    t = totals(entries)

    visible =
      case Keyword.get(opts, :limit) do
        nil -> entries
        n -> Enum.take(entries, max(n, 0))
      end

    total_row = %{
      language: "Total",
      files: t.files,
      code: t.code,
      comment: t.comment,
      blank: t.blank,
      total: t.total
    }

    rows = visible ++ [total_row]

    lang_w =
      [String.length("Language") | Enum.map(rows, &String.length(&1.language))]
      |> Enum.max()

    widths =
      Enum.zip(@num_cols, @num_headers)
      |> Map.new(fn {col, header} -> {col, col_width(rows, col, header)} end)

    base = lang_w + Enum.sum_by(@num_cols, &Map.fetch!(widths, &1)) + 16
    bar_w = bar_width(base, opts)

    width = lang_w + Enum.sum_by(@num_cols, &Map.fetch!(widths, &1)) + bar_w + 16
    max_total = max_total(visible)

    header = row_line(header_parts(lang_w, widths, bar_w, color?))
    total_bar = Style.stacked_bar(total_row, max_total, bar_w, color?)
    total = row_line(total_parts(total_row, lang_w, widths, total_bar, color?))

    body =
      Enum.map(visible, fn entry ->
        bar = Style.stacked_bar(entry, max_total, bar_w, color?)
        row_line(lang_parts(entry, lang_w, widths, bar, color?))
      end)

    frame =
      [
        border_line("╭", "╮", width, color?),
        header,
        border_line("├", "┤", width, color?)
      ] ++
        body ++
        [
          if(body == [], do: nil, else: border_line("├", "┤", width, color?)),
          total,
          border_line("╰", "╯", width, color?),
          footer(t, opts),
          Style.legend(color?)
        ]

    frame |> Enum.reject(&is_nil/1) |> Enum.join("\n")
  end

  @spec verbose([Counter.stat()], Path.t()) :: String.t()
  def verbose(stats, root) do
    stats
    |> Enum.sort_by(& &1.total, :desc)
    |> Enum.map_join("\n", fn s ->
      rel = Path.relative_to(s.path, root)
      Style.pad_right(rel, 60) <> Style.pad_left(Style.thousands(s.total), 8)
    end)
  end

  @spec summary([Counter.stat()], keyword()) :: String.t()
  def summary(stats, opts \\ []) do
    color? = Style.color?(opts)
    root = Keyword.get(opts, :root, ".")
    entries = summarize(stats)
    t = totals(entries)
    files = length(stats)

    pct = fn n ->
      if t.total > 0, do: "#{Float.round(n / t.total * 100, 1)}%", else: "0%"
    end

    biggest =
      if files > 0 do
        s = Enum.max_by(stats, & &1.total)

        {"Biggest file", Style.truncate(Path.relative_to(s.path, root), 30),
         "#{Style.thousands(s.total)} lines"}
      end

    top =
      case List.first(entries) do
        nil -> nil
        e -> {"Top language", e.language, "(#{pluralize(e.files, "file")})"}
      end

    rows =
      [
        {"Files", Style.thousands(files), nil},
        {"Lines", Style.thousands(t.total), nil},
        {"Code", Style.thousands(t.code), pct.(t.code), Style.code_color()},
        {"Comments", Style.thousands(t.comment), pct.(t.comment), Style.comment_color()},
        {"Blanks", Style.thousands(t.blank), pct.(t.blank), Style.blank_color()}
      ] ++
        List.flatten([biggest || [], top || []]) ++
        [
          {"Avg file",
           if(files > 0, do: "#{Style.thousands(div(t.total, files))} lines", else: "—"), nil}
        ]

    Style.card("Summary", rows, color?)
  end

  defp sort_entries(entries, :name), do: Enum.sort_by(entries, & &1.language)
  defp sort_entries(entries, key), do: Enum.sort_by(entries, &Map.get(&1, key), :desc)

  defp max_total([]), do: 1
  defp max_total(entries), do: entries |> Enum.map(& &1.total) |> Enum.max()

  defp col_width(rows, col, header) do
    lengths =
      Enum.map(rows, fn row ->
        row |> Map.fetch!(col) |> Style.thousands() |> String.length()
      end)

    Enum.max(lengths ++ [String.length(header)])
  end

  defp bar_width(base, opts) do
    terminal =
      case :io.columns(:standard_io) do
        {:ok, n} -> n
        _ -> 120
      end

    default = Keyword.get(opts, :bar_width) || 10
    avail = terminal - base
    min(default, max(avail, 4))
  end

  defp header_parts(lang_w, widths, bar_w, color?) do
    lang = Style.style_pad_right("Language", lang_w, &Style.bold(&1, color?))

    nums =
      Enum.zip(@num_cols, @num_headers)
      |> Enum.map(fn {col, header} ->
        Style.style_pad_left(header, Map.fetch!(widths, col), &Style.bold(&1, color?))
      end)
      |> Enum.intersperse("  ")

    bar = Style.style_pad_right("Size", bar_w, &Style.bold(&1, color?))
    [lang, nums, bar]
  end

  defp lang_parts(entry, lang_w, widths, bar, color?) do
    lang =
      Style.style_pad_right(entry.language, lang_w, fn name ->
        if color?, do: Style.colorize(name, Style.lang_color(name)), else: name
      end)

    nums =
      Enum.zip(@num_cols, @num_headers)
      |> Enum.map(fn {col, _header} ->
        Style.style_pad_left(
          Style.thousands(Map.fetch!(entry, col)),
          Map.fetch!(widths, col),
          & &1
        )
      end)
      |> Enum.intersperse("  ")

    [lang, nums, bar]
  end

  defp total_parts(row, lang_w, widths, bar, color?) do
    lang = Style.style_pad_right("Total", lang_w, &Style.bold(&1, color?))

    nums =
      Enum.zip(@num_cols, @num_headers)
      |> Enum.map(fn {col, _header} ->
        Style.style_pad_left(
          Style.thousands(Map.fetch!(row, col)),
          Map.fetch!(widths, col),
          &Style.bold(&1, color?)
        )
      end)
      |> Enum.intersperse("  ")

    [lang, nums, bar]
  end

  defp row_line(parts) do
    inner = ["  ", Enum.intersperse(parts, "  "), "  "] |> IO.iodata_to_binary()
    "│" <> inner <> "│"
  end

  defp border_line(left, right, w, true),
    do: Style.dim(left) <> Style.dim(String.duplicate("─", w)) <> Style.dim(right)

  defp border_line(left, right, w, false), do: left <> String.duplicate("─", w) <> right

  defp footer(%{files: files, total: total}, opts) do
    parts =
      ["#{pluralize(files, "file")}", "#{pluralize(total, "line")}"] ++
        case Keyword.fetch(opts, :elapsed_ms) do
          {:ok, ms} -> ["#{ms} ms"]
          :error -> []
        end

    color? = Style.color?(opts)

    if color? do
      "  " <> Style.dim(Enum.join(parts, " · "))
    else
      "  " <> Enum.join(parts, " · ")
    end
  end

  defp pluralize(1, noun), do: "1 #{noun}"
  defp pluralize(n, noun), do: "#{Style.thousands(n)} #{noun}s"
end
