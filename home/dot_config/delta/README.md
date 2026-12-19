Delta theme config for this repo.

chezmoi links this directory to `~/.config/delta`. Global git config (not
managed here) needs:

`[include] path = ~/.config/delta/themes.gitconfig`

Active delta theme feature:

`[delta] features = lain`

Syntax colors come from the `Lain` bat theme (`bat cache --build` after
changing it). `themes.gitconfig` also sets git's own color slots in the
same palette for what delta passes through: `--stat`, `range-diff`,
`log --oneline`, `status`, `branch`.
