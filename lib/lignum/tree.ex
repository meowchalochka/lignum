defmodule Lignum.Tree do
  alias Lignum.{Counter, Style}

  defp empty_node,
    do: %{
      counts: %{code: 0, blank: 0, comment: 0, total: 0, files: 0},
      children: %{},
      file: false
    }

  @spec render([Counter.stat()], keyword()) :: String.t()
  def render(stats, opts \\ []) do
    color? = Style.color?(opts)
    root = Keyword.get(opts, :root, ".")
    max_depth = opts[:max_depth] || 100
    bar_w = opts[:bar_width] || 10

    tree = build(stats, root)
    max_total = tree.counts.total

    lines =
      tree.children
      |> Enum.sort_by(fn {_name, node} -> node.counts.total end, :desc)
      |> Enum.map(fn {name, node} ->
        render_node(name, node, "", true, 1, max_total, bar_w, color?, max_depth)
      end)

    (["." |> header(tree.counts.total, bar_w, color?)] ++ lines)
    |> List.flatten()
    |> Enum.join("\n")
  end

  defp build(stats, root) do
    Enum.reduce(stats, empty_node(), fn s, tree ->
      parts = Path.relative_to(s.path, root) |> Path.split()
      insert(tree, parts, s)
    end)
  end

  defp insert(tree, [file], s) do
    leaf = %{
      counts: counts_of(s),
      children: %{},
      file: true
    }

    %{tree | counts: add(tree.counts, s), children: Map.put(tree.children, file, leaf)}
  end

  defp insert(tree, [name | rest], s) do
    child = Map.get(tree.children, name, empty_node())
    new_child = insert(child, rest, s)

    %{
      tree
      | counts: add(tree.counts, s),
        children: Map.put(tree.children, name, new_child)
    }
  end

  defp counts_of(s),
    do: %{code: s.code, blank: s.blank, comment: s.comment, total: s.total, files: 1}

  defp add(counts, s) do
    %{
      code: counts.code + s.code,
      blank: counts.blank + s.blank,
      comment: counts.comment + s.comment,
      total: counts.total + s.total,
      files: counts.files + 1
    }
  end

  defp header(root, total, bar_w, color?) do
    root_bar =
      Style.stacked_bar(
        %{code: 0, blank: 0, comment: 0, total: total},
        max(total, 1),
        bar_w,
        color?
      )

    pad_right(Style.bold(root, color?), 3) <>
      pad_left(Style.thousands(total), 8) <> "  " <> root_bar
  end

  defp render_node(name, node, prefix, is_last, depth, max_total, bar_w, color?, max_depth) do
    bar = Style.stacked_bar(node.counts, max_total, bar_w, color?)
    name_col = Style.style_pad_right(name, 28, &name_style(&1, color?, node.file))

    line =
      prefix <>
        tree_char(is_last, color?) <>
        " " <> name_col <> pad_left(Style.thousands(node.counts.total), 8) <> "  " <> bar

    if node.file || depth >= max_depth do
      [line]
    else
      children_list = Enum.sort_by(node.children, fn {_n, c} -> c.counts.total end, :desc)
      count = length(children_list)

      children =
        children_list
        |> Enum.with_index(1)
        |> Enum.map(fn {{n, c}, i} ->
          child_prefix = prefix <> if(is_last, do: "   ", else: "│  ")

          render_node(
            n,
            c,
            child_prefix,
            i == count,
            depth + 1,
            max_total,
            bar_w,
            color?,
            max_depth
          )
        end)

      [line | children]
    end
  end

  defp tree_char(true, color?),
    do: if(color?, do: Style.dim("└─"), else: "└─")

  defp tree_char(false, color?),
    do: if(color?, do: Style.dim("├─"), else: "├─")

  defp name_style(name, true, file), do: Style.colorize(name, file_color(file, name))
  defp name_style(name, false, _file), do: name

  defp file_color(true, _name), do: 250
  defp file_color(false, name), do: Style.lang_color(name)

  defp pad_left(str, w), do: String.pad_leading(str, w)
  defp pad_right(str, w), do: String.pad_trailing(str, w)
end
