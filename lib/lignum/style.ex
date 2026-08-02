defmodule Lignum.Style do
  @blue 111
  @cyan 117
  @green 114
  @yellow 179
  @orange 209
  @red 204
  @purple 141
  @teal 80
  @comment 60
  @fg 189

  @lang_palette [
    @purple,
    @green,
    @yellow,
    @orange,
    @blue,
    @cyan,
    @teal,
    @red,
    173,
    135,
    175,
    @fg
  ]

  def color?(opts), do: Keyword.get(opts, :color, IO.ANSI.enabled?())

  def code_color, do: @green
  def comment_color, do: @yellow
  def blank_color, do: @comment

  def dim(str), do: IO.ANSI.color(@comment) <> str <> reset()

  def bold(str, true), do: IO.ANSI.bright() <> str <> reset()
  def bold(str, false), do: str

  def colorize(str, code), do: IO.ANSI.color(code) <> str <> reset()

  def lang_color(name), do: Enum.at(@lang_palette, :erlang.phash2(name, length(@lang_palette)))

  def reset, do: IO.ANSI.reset()

  def pad_left(str, w), do: String.pad_leading(str, w)
  def pad_right(str, w), do: String.pad_trailing(str, w)

  def style_pad_left(str, width, style) do
    pad = width - String.length(str)
    if pad > 0, do: String.duplicate(" ", pad) <> style.(str), else: style.(str)
  end

  def style_pad_right(str, width, style) do
    pad = width - String.length(str)
    if pad > 0, do: style.(str) <> String.duplicate(" ", pad), else: style.(str)
  end

  def thousands(n) when n >= 1000 do
    n
    |> Integer.to_string()
    |> String.reverse()
    |> String.graphemes()
    |> Enum.chunk_every(3)
    |> Enum.map_join(",", &Enum.join/1)
    |> String.reverse()
  end

  def thousands(n), do: Integer.to_string(n)

  def stacked_bar(counts, max_total, width, color?) do
    max_total = max(max_total, 1)
    filled = min(round(counts.total / max_total * width), width)
    total = counts.total

    code =
      if total > 0, do: min(round(counts.code / total * filled), filled), else: 0

    comment =
      if total > 0, do: min(round(counts.comment / total * filled), filled - code), else: 0

    blank = max(filled - code - comment, 0)

    seg(code, :code, color?) <>
      seg(comment, :comment, color?) <>
      seg(blank, :blank, color?) <> String.duplicate(" ", width - filled)
  end

  def legend(true), do: "  " <> dim("█ code   ▓ comment   ░ blank")
  def legend(false), do: "  " <> "█ code   ▓ comment   ░ blank"

  def card(title, rows, color?) do
    label_w = rows |> Enum.map(fn r -> elem(r, 0) |> String.length() end) |> Enum.max()
    value_w = rows |> Enum.map(fn r -> elem(r, 1) |> String.length() end) |> Enum.max()

    right_w =
      rows
      |> Enum.map(fn r ->
        case elem(r, 2) do
          nil -> 0
          right -> String.length(right)
        end
      end)
      |> Enum.max()

    inner_w = 7 + label_w + value_w + right_w

    content =
      Enum.map(rows, fn row ->
        label = elem(row, 0)
        value = elem(row, 1)
        right = elem(row, 2)

        right_color =
          case row do
            {_, _, _, color} -> color
            _ -> nil
          end

        r = if right, do: pad_left(right, right_w), else: String.duplicate(" ", right_w)

        r =
          if right && right_color && color? do
            colorize(r, right_color)
          else
            r
          end

        box(
          "  " <>
            bold_pad(label, label_w, color?) <>
            "  " <>
            pad_left(value, value_w) <> "  " <> r <> " ",
          color?
        )
      end)

    dashes = String.duplicate("─", inner_w)
    title_dashes = String.duplicate("─", inner_w - String.length(title) - 1)

    top =
      border_corner("╭─", color?) <>
        bold(title, color?) <> border_corner(title_dashes <> "╮", color?)

    bottom = border_corner("╰" <> dashes <> "╯", color?)

    ([top] ++ content ++ [bottom]) |> Enum.join("\n")
  end

  def truncate(str, max) do
    if String.length(str) > max, do: String.slice(str, 0, max - 3) <> "...", else: str
  end

  defp seg(0, _kind, _color?), do: ""
  defp seg(n, :code, true), do: IO.ANSI.color(@green) <> String.duplicate("█", n) <> reset()
  defp seg(n, :comment, true), do: IO.ANSI.color(@yellow) <> String.duplicate("▓", n) <> reset()
  defp seg(n, :blank, true), do: IO.ANSI.color(@comment) <> String.duplicate("░", n) <> reset()
  defp seg(n, :code, false), do: String.duplicate("█", n)
  defp seg(n, :comment, false), do: String.duplicate("▓", n)
  defp seg(n, :blank, false), do: String.duplicate("░", n)

  defp bold_pad(str, w, true), do: bold(pad_right(str, w), true)
  defp bold_pad(str, w, false), do: pad_right(str, w)

  defp box(line, true), do: dim("│") <> line <> dim("│")
  defp box(line, false), do: "│" <> line <> "│"

  defp border_corner(str, true), do: dim(str)
  defp border_corner(str, false), do: str
end
