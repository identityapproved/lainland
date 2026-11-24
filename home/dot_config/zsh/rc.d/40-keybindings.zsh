# zsh's built-in vi mode, in place of the zsh-vi-mode plugin (~200 ms per shell
# on the Bay Trail laptop, and its first-prompt init dropped typed-ahead keys).
# After oh-my-zsh.sh (00), whose lib/key-bindings.zsh selects emacs; everything
# below binds into the vi keymaps this selects.
bindkey -v
# 10 ms Esc-to-normal. Safe: no vicmd binding below is a multi-key sequence
# that would need a longer wait.
KEYTIMEOUT=1

# Insert-mode editing keys that vi-backward-* would stop at the insert point.
bindkey -M viins '^?' backward-delete-char
bindkey -M viins '^H' backward-delete-char
bindkey -M viins '^W' backward-kill-word
bindkey -M viins '^U' backward-kill-line

# Text objects: ci" da( yi{ and friends, in operator-pending and visual mode.
autoload -Uz select-bracketed select-quoted
zle -N select-bracketed
zle -N select-quoted
for km in viopp visual; do
  for c in {a,i}${(s..)^:-'()[]{}<>bB'}; do
    bindkey -M $km -- $c select-bracketed
  done
  for c in {a,i}${(s..)^:-\'\"\`\|,./:\;=+@}; do
    bindkey -M $km -- $c select-quoted
  done
done
unset km c

# Surround on a visual selection only (v ... S"). cs/ds/ys are left out: as
# vicmd sequences they would make c, d and y wait out KEYTIMEOUT.
autoload -Uz surround
zle -N add-surround surround
bindkey -M visual S add-surround

# fzf key-bindings: CTRL-R history, CTRL-T files, CTRL-O / ALT-C cd.
# Completions (_fzf) come from /usr/share/zsh/site-functions via compinit.
source /usr/share/fzf/key-bindings.zsh

# The cd widget also on CTRL-O, so the pair is the same on every machine here:
# ^G is navi (45-navi.zsh), ^O is fzf's cd. On the boxes whose WM takes Alt as
# its mod key (dwm on bootxnix, i3/vxwm on pentoo) ALT-C never reaches the shell
# at all; mango and sway use SUPER, so here ALT-C keeps working alongside it.
# After the source above, so the widget exists by the time this runs.
if (( $+widgets[fzf-cd-widget] )); then
  bindkey -M viins '^O' fzf-cd-widget
  bindkey -M vicmd '^O' fzf-cd-widget
fi

autoload -Uz edit-command-line
zle -N edit-command-line
bindkey -M viins '^E' edit-command-line
bindkey -M vicmd '^E' edit-command-line

# fzf colors and preview-scroll keys -- Lain -- live in ~/.config/fzf/lain.fzfrc,
# shared with scripts/tmux-pick, whose popup never sees this shell's exports.
# fzf reads that file first, then the options below. No default --preview: it
# reaches every script's fzf, where {} is a menu row, not a file.
export FZF_DEFAULT_OPTS_FILE="$HOME/.config/fzf/lain.fzfrc"
export FZF_DEFAULT_OPTS='--reverse --info=inline'
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --line-range :100 {}'"
export FZF_ALT_C_OPTS="--preview 'ls -1 {}'"

# Cursor shape per vi mode: beam in insert, block in command. Inside tmux the
# escape is sent plain, not via DCS passthrough: tmux (cstyle feature,
# tmux.conf) then keeps the shape per pane and restores it on pane switch,
# where passthrough leaked one pane's shape into the others.
#
# echoti is avoided deliberately -- terminfo has no Ss/Se capability on either
# terminal here, so the sequence is written raw.
_zsh_vi_cursor() {
  local shape
  case "$KEYMAP" in
    vicmd) shape=2 ;;  # block
    *)     shape=6 ;;  # beam: viins/main, or empty under precmd
  esac
  printf '\e[%d q' "$shape"
}

zle -N zle-keymap-select _zsh_vi_cursor
zle -N zle-line-init     _zsh_vi_cursor

autoload -Uz add-zsh-hook
add-zsh-hook precmd _zsh_vi_cursor
