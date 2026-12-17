_:

{
  xdg.configFile = {
    "television/cable/dirs-sorted.toml".text = ''
      [metadata]
      name = "dirs-sorted"
      description = "Directories sorted alphabetically, substring matching"
      requirements = ["fd"]

      [source]
      command = [
        { name = "Sorted", run = 'fd -t d . -E .cache -E .local -E .git -E target -E node_modules 2>/dev/null | sort' },
      ]

      [preview]
      command = 'eza --tree --color=always "{}"'
    '';
  };
}
