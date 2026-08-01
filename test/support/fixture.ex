defmodule LignumTest.Support.Fixture do
  def create(tree) do
    root = Path.join(System.tmp_dir!(), "lignum_test_#{System.unique_integer([:positive])}")
    File.rm_rf!(root)
    File.mkdir_p!(root)

    Enum.each(tree, fn {path, content} ->
      full = Path.join(root, path)
      File.mkdir_p!(Path.dirname(full))
      File.write!(full, content)
    end)

    root
  end
end
