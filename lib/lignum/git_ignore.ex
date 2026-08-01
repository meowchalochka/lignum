defmodule Lignum.GitIgnore do
  @spec parse(String.t()) :: [{boolean(), Regex.t(), boolean()}]
  def parse(content) do
    content
    |> String.split("\n")
    |> Enum.map(&String.trim_trailing(&1, "\r"))
    |> Enum.reduce([], fn line, acc ->
      line = String.trim_trailing(line)

      cond do
        line == "" ->
          acc

        String.starts_with?(line, "#") ->
          acc

        true ->
          {negated, pattern} =
            if String.starts_with?(line, "!"),
              do: {true, String.trim_leading(String.slice(line, 1..-1//1), "!")},
              else: {false, line}

          case compile(pattern) do
            nil -> acc
            compiled -> [{negated, compiled} | acc]
          end
      end
    end)
    |> Enum.reverse()
  end

  @spec ignored?([{boolean(), Regex.t(), boolean()}], String.t(), boolean()) :: boolean()
  def ignored?(patterns, rel_path, is_dir) do
    Enum.reduce(patterns, false, fn {negated, compiled}, acc ->
      if match?(compiled, rel_path, is_dir), do: not negated, else: acc
    end)
  end

  def match?({regex, dir_only?}, rel_path, is_dir) do
    not dir_only? or (is_dir && Regex.match?(regex, rel_path))
  end

  defp compile(raw) do
    dir_only = String.ends_with?(raw, "/")
    raw = String.trim_trailing(raw, "/")
    anchored = String.starts_with?(raw, "/")
    raw = String.trim_leading(raw, "/")

    if raw == "" do
      nil
    else
      src = build(raw)

      regex =
        if anchored or String.contains?(raw, "/") do
          Regex.compile!("^" <> src <> "$")
        else
          Regex.compile!("(^|/)" <> src <> "(/|$)")
        end

      {regex, dir_only}
    end
  end

  defp build(pattern) do
    pattern
    |> escape_metachars()
    |> replace_wildcards()
  end

  defp escape_metachars(pattern) do
    for <<ch <- pattern>>, into: "" do
      if ch in ~c"\\+().[]{}^$|." do
        <<?\\, ch>>
      else
        <<ch>>
      end
    end
  end

  defp replace_wildcards(pattern) do
    pattern
    |> String.replace("**/", "(?:.*/)?")
    |> String.replace("/**", "/.*")
    |> String.replace("**", ".*")
    |> String.replace("*", "[^/]*")
    |> String.replace("?", "[^/]")
  end
end
