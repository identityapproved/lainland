# navi -- CTRL-G opens the cheatsheet picker and replaces the current line with
# the chosen snippet, prompting for each <placeholder> on the way.
#
# Cheats are not configured here and are not in this repo. They live in
# $XDG_DATA_HOME/navi/cheats, populated per host with `navi repo add <url>`;
# which repos a machine has is what decides what its picker offers.
#
# Guarded on the binary, same as starship in 50-tools.zsh and zoxide in 99:
# navi comes from the guru overlay on Gentoo and from `cargo install` everywhere
# else, so a host is easily one shell restart ahead of its install, and an
# unguarded eval would abort the rest of rc.d.
if command -v navi >/dev/null 2>&1; then
  export NAVI_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/navi/config.yaml"

  # After 40-keybindings.zsh's `bindkey -v`, so the `bindkey '^g'
  # _navi_widget` this ends in lands in the vi insert keymap.
  #
  # ^G was zsh's default send-break; CTRL-C covers that, and ^G is navi's
  # upstream binding.
  eval "$(navi widget zsh)"
fi
