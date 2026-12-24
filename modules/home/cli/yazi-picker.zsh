function yazi-files-widget() {
  local chooser
  local -a files
  chooser=$(mktemp) || return 1
  {
    yazi --chooser-file="$chooser" || return 1
    if [[ -s $chooser ]]; then
      # Yazi writes one path per line. Quote each argument before joining them.
      files=("${(@f)$(<"$chooser")}")
      LBUFFER+="${(j: :)${(@q)files}}"
    fi
  } always {
    rm -f -- "$chooser"
    zle reset-prompt
  }
}
zle -N yazi-files-widget
bindkey '^F' yazi-files-widget
