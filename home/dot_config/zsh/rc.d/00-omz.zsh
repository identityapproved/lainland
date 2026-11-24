# oh-my-zsh core. Everything OMZ reads at load time (update mode, HIST_STAMPS,
# plugins) must be set BEFORE sourcing oh-my-zsh.sh — hence it all lives here.
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME=""                       # prompt is Starship, configured in 50-tools.zsh

zstyle ':omz:update' mode auto
HIST_STAMPS="dd.mm.yyyy"

# extract (x <archive>), history (h/hs/hsi) and zsh-completions are OMZ-side
# additions; zsh-completions extends fpath before OMZ's own compinit, so it does
# not clash with 10-completion.zsh, which runs after.
#
# Deliberately NOT here: the `fzf` plugin. It sources
# /usr/share/fzf/key-bindings.zsh at plugin-load time, and 40-keybindings.zsh
# already sources it after switching to vi mode; loading both double-binds.
#
# Also dropped: zsh-vi-mode (40-keybindings.zsh uses zsh's built-in vi mode)
# and zsh-git-fzf; together ~270 ms of every shell's startup.
plugins=(
  git
  gitignore
  web-search
  pip
  python
  extract
  history
  zsh-completions
  zsh-syntax-highlighting
  zsh-autosuggestions
  alias-tips
)

# History. OMZ's lib/history.zsh runs inside oh-my-zsh.sh below and caps SAVEHIST
# at 10000 (`[ "$SAVEHIST" -lt 10000 ] && SAVEHIST=10000` -- a floor, not a
# ceiling, so a larger value set here survives). It sets extended_history,
# hist_expire_dups_first, hist_ignore_dups, hist_ignore_space, hist_verify and
# share_history; the four below are the ones it does not.
HISTSIZE=50000
SAVEHIST=50000
setopt HIST_IGNORE_ALL_DUPS   # not just consecutive duplicates
setopt HIST_REDUCE_BLANKS
setopt APPEND_HISTORY
setopt HIST_FCNTL_LOCK        # fcntl locking so concurrent shells don't corrupt HISTFILE

# Completion functions shipped with the rice (_nb). They go on fpath
# here, before oh-my-zsh.sh runs compinit: a directory added after compinit is
# still searched when a function autoloads, but its #compdef lines are never
# read, so a completion only it provides is never bound to its command. _nb got
# away with the late add because OMZ ships its own _nb. 10-completion.zsh moves
# the dir back to the front once OMZ has prepended its own.
fpath=("${${(%):-%x}:A:h:h}/completions" $fpath)

source "$ZSH/oh-my-zsh.sh"
