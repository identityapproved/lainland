# Lainland Dotfiles

> *Let's all love Lain.*

One dotfiles repo for every machine, themed on a cohesive Serial Experiments
Lain palette. Configuration is applied by [chezmoi](https://chezmoi.io); the
only thing that varies per host is which window manager tree gets installed.

Currently: sway on both machines, a Gentoo desktop and a Void laptop. The
Gentoo box ran [mango](https://github.com/DreamMaoMao/mango) until December
2026 and moved to sway fully; the mango tree stays as a parked target
(`wm=mango` still applies it), not in daily use. Hyprland used to be a third
target; see [Why not Hyprland](#why-not-hyprland).

> [!WARNING]
> These dotfiles are still in progress. Use at your own risk.

---

## Screenshots

<p align="center">
  <img src="assets/05-26-2026-4113ec7_full.png" width="49%">
  <img src="assets/05-26-2026-bc8b0e3_full.png" width="49%">
  <img src="assets/05-26-2026-f995975_full.png" width="49%">
  <img src="assets/05-26-2026-05e1ccc_full.png" width="49%">
</p>

---

## Layout

```
.chezmoiroot            -> "home"; everything else here is not $HOME material
home/                   chezmoi source root
  .chezmoi.toml.tmpl    prompts once for wm + host at `chezmoi init`
  .chezmoiignore        template; the per-WM and per-daemon switches
  .chezmoiexternal.toml git repos chezmoi clones: zsh plugins, TPM, lain.tmux
  .chezmoiscripts/      run during apply, never installed: bat cache, GSettings,
                        and the dependency report
  dot_config/...        -> ~/.config/...
  dot_local/share/...   -> ~/.local/share/... (wallpapers, liferea plugins)
  dot_themes/lain/      -> ~/.themes/lain      GTK2/3/4 theme
  dot_icons/lainicons/  -> ~/.icons/lainicons  icon + cursor theme
  dot_zshrc  dot_zshenv  dot_zprofile.tmpl  dot_aliases  dot_gtkrc-2.0
scripts/                GSettings helpers (gtk theme, liferea); dconf is not a file
grub/lain/              GRUB theme; installed by hand into /boot, not by chezmoi
greetd/lain-greet       tuigreet wrapper (unused: no host runs greetd, see below)
greetd/mango-session    mango session with output in a log (unused, same)
assets/                 README screenshots
```

## Install

Clone this repo somewhere you want to keep it -- it is the live source tree,
not a staging copy, so `~/github/lainland` rather than chezmoi's default
`~/.local/share/chezmoi`:

```bash
git clone https://github.com/<you>/lainland.git ~/github/lainland
chezmoi init --source ~/github/lainland
chezmoi apply --dry-run --verbose   # read it before the next line
chezmoi apply
```

That is the whole install. There is no post-apply checklist and no linking
script: `.chezmoiexternal.toml` clones the oh-my-zsh plugins, TPM and
`lain.tmux`, and `home/.chezmoiscripts/` handles the steps that are caches or
dconf rather than files --

| Script | Does | Re-runs when |
|---|---|---|
| `10-bat-cache` | `bat cache --build`, registering `bat/themes/Lain.tmTheme` | the theme changes |
| `20-gtk-qt` | runs `scripts/setup-gtk-qt.sh` (GSettings; see Toolkits) | `gtk-3.0/settings.ini` changes |
| `90-deps` | prints a grouped report of anything missing, with the exact install command for this host | every apply |

`90-deps` always exits 0 -- a missing optional tool never fails an apply. It is
the only thing that still asks you to run a command, and it hands you that
command rather than a list of names.

The one thing chezmoi does *not* do for you is yazi's plugins. They are tracked
in this repo and symlinked in like any other config, so a fresh apply already
has them -- there is nothing to run to make yazi work. But `ya pkg` writes real
files where chezmoi wants symlinks, so letting it run on every apply would leave
`chezmoi status` permanently dirty. Updating a plugin is therefore deliberate
and manual:

```bash
ya pkg upgrade                        # rewrites the symlinks as real files
chezmoi re-add ~/.config/yazi/plugins # fold the new content back into the repo
chezmoi apply                         # restore the symlinks
```

Adding one is the same shape, with `ya pkg add <owner>/<repo>` first. Note that
`yazi/package.toml` lists only what `ya` installed; `full-border.yazi` predates
it and lives in the repo alone, which is why the repo -- not `package.toml` --
is the source of truth here.

`--source` is recorded in the generated config, so later `chezmoi` commands
need no flags. To answer the prompts non-interactively, note that
`--promptString` is keyed by the prompt *text*, not the variable name:

```bash
chezmoi init --source ~/github/lainland \
  --promptString "Window manager (mango/sway)=sway" \
  --promptString "Short host name=$(hostname)"
```

`chezmoi init` asks these once and stores the answers in
`~/.config/chezmoi/chezmoi.toml`:

| Prompt | Values | Effect |
|---|---|---|
| `wm` | `mango`, `sway` | selects which WM tree is applied |
| `host` | short hostname | reserved for per-host rules |
| `musicDir` | path, default `~/Music` | mpd `music_directory` and rmpc `lyrics_dir` |
| `lat` / `lon` | decimal degrees, or empty | gammastep's manual location; empty leaves it to gammastep |

Everything else is applied on every machine. Configs for tools that are not
installed are inert, and are there ready for the machine that does have them —
one branch, true on every host. Only the three
window-manager trees are mutually exclusive, so only they are switched.

chezmoi runs in **symlink mode**: it links managed *files* back into this repo,
so editing `~/.config/mango/config.conf` edits the repo. Two consequences:

- `~/.config/liferea` and `~/.config/vesktop` stay real directories holding
  their own live state (feed lists, session data), with only the themed files
  linked in. That is deliberate. Vesktop's `settings.json` and the desktop's
  `mimeapps.list` are live state too and are not managed at all -- enable the
  Lain theme once from Vesktop's Themes pane.
- Templates cannot be symlinked. `waybar/config.jsonc.tmpl` is written out as a
  real file — edit the `.tmpl` in the repo and `chezmoi apply`.

Package installation and system config (`/etc`, udev, services) are not part
of this repo; the rice only reports what it needs, via
`.chezmoiscripts/run_after_90-deps.sh.tmpl` on every apply.

### Local overrides

Machine-specific settings stay out of this repo. These hooks are read if
present and never managed by it:

| Path | Read by | For |
|---|---|---|
| `~/.config/zsh/env.d/*.zsh` | `~/.zshenv` | exports for every zsh (e.g. `XDG_PICTURES_DIR`) |
| `~/.config/zsh/profile.d/*.zsh` | `~/.zprofile` | PATH additions; env.d runs too early on Gentoo |
| `~/.aliases.local` | `~/.aliases` | personal aliases and functions |
| `~/.config/sway/config.d/*` | `sway/config` | outputs, lid switch |
| `~/.local/share/task/local.taskrc` | `task/taskrc` | `data.location`, `sync.*`, secrets; created empty once |

Screenshots go to `$XDG_PICTURES_DIR/screenshots` (default `~/Pictures`).

To keep these in git too, use a second chezmoi source with its own config, so
its state never mixes with this one's. Give it only files this repo does not
manage, or the two applies will fight:

```bash
chezmoi -c ~/.config/chezmoi-private/chezmoi.toml init --source <path>
chezmoi -c ~/.config/chezmoi-private/chezmoi.toml apply
```

---

## The WM switch

Three modules have no portable name across compositors, so `waybar` is a
template:

| Module | mango | sway |
|---|---|---|
| workspaces | `ext/workspaces` | `sway/workspaces` |
| window title | `custom/window` | `sway/window` |
| keyboard layout | `custom/language` | `sway/language` |

mango implements `ext-workspace`, so waybar's generic `ext/workspaces` module
works. It has no window-title or layout module at all, so
`~/.config/scripts/mango-ipc.py` feeds both over `mmsg`.

Two other things vary, and each is switched a different way:

| What | How |
|---|---|
| the compositor tree | `.chezmoiignore` installs one of `.config/{mango,sway}` |
| the tty1 autostart | `dot_zprofile.tmpl` runs `start-<wm>` |

The notification daemon used to be a third: sway ran `swaync` and mango
`mako`, and shipping both to one host would have been ambiguous rather than
merely inert. sway has since moved to `mako` as well, so one daemon now applies
everywhere and nothing is switched. Contrast the launcher configs
(`tofi`/`wofi`/`walker`), which stay installed everywhere and simply do nothing
without their binary.

### Starting a session

`dot_zprofile` defines two launchers for a tty login, `start-sway` and
`start-mango`. Session output goes to `/dev/null` rather than the tty, and the
launcher drops back to the shell when the compositor exits. To debug a session
that will not start, swap `/dev/null` in `dot_zprofile.tmpl` for
`~/.local/state/<wm>.log`, `chezmoi apply` and retry. tty1 starts the host's
`wm` by itself; any other tty logs in to a plain shell, from which either
launcher still works.

mango sets its session environment in its own config (`env=` lines in
`mango/config.conf`), so `start-mango` runs it directly under
`dbus-run-session`. Sway has no
equivalent: its `exec` runs *after* the compositor is already up, which is too
late for `XDG_CURRENT_DESKTOP` (the portal matches it against `UseIn=` in
`wlr.portal`) and too late for the Electron/Qt/Firefox Wayland hints. So sway
goes through `~/.config/sway/start-sway`, which is the sway analogue of those
`env=` blocks and also carries the Bay Trail `LIBVA_DRIVER_NAME=i965` workaround.

### The terminal

The terminal used to be hardcoded seven times over — `kitty` in
the old Hyprland config, `mango/config.conf` and `tofi/config`, `foot` in
`sway/config` — so a host without that one binary had a rice with no terminal.
They all now call `~/.config/scripts/term`, a small generated script that
chezmoi resolves at apply time with `lookPath`, picking the first installed of
foot, kitty, ghostty, alacritty.

On sway, foot runs as a server: `sway/config` starts `foot --server` and `term`
opens `footclient` windows against its socket, so fonts and fallback glyphs
load once per session rather than per window. Without the socket (mango)
`term` runs plain `foot`.

It also normalises the float flag, which each terminal spells differently
(`--app-id`, `--class`) and each compositor matches differently (mango
on `title:termfloat`, sway on `app_id="termfloat"`). `term --float` sets *both*
identities, so one window rule per compositor holds whichever terminal is
installed. ghostty is the exception: its `--class` must be a GTK application ID,
which needs a dot, so it gets `lain.termfloat` and sway's rules match the
suffix.

### Why not Hyprland

Hyprland was the planned next WM for the Gentoo box (its per-app permissions
looked nice), and got dropped before it was even installed. It wants a lot of
depth this rice does not need: it left `::gentoo` for a community overlay, and
pulls a dozen of its own libraries with it (aquamarine, hyprutils, hyprlang,
hyprgraphics, hyprwire, hyprtoolkit, ...). It threw out wlroots and rebuilt the
backend and the protocols itself, basically reinventing the wheel that mango and
sway share. The old configs live on the
[`archive/hyprland`](../../tree/archive/hyprland) branch.

---

## Themed Tools (Lain palette)

Every themed config resolves its colors through one palette (rose and ochre
ramps on black) and its semantic roles rather than picking hexes by eye.

### WM / desktop

| Tool | Notes |
|---|---|
| `mango` | Border, focus, urgent and window-state colors |
| `sway` | Border colors, keybinds kept in step with mango, `start-sway` session launcher |
| `waybar` | Full bar: workspaces, taskwarrior, nb, weather, storage; pomodoro/media/cava/power parked in the config |
| `walker` | Launcher; hand-written `themes/lain.{css,toml}` |
| `mako` | Notification daemon on every host, per-urgency colors |
| `swayosd` | Volume and brightness OSD (mango, sway); shared `style.css` |
| `wlogout` | Logout/power menu |
| `awww` | Wallpaper randomizer over the Lain set (mango) |
| `swaybg` | Wallpaper setter on sway, via `sway/scripts/set-wallpaper.sh` |
| `gtk` / `qt` | Full Lain GTK2/3/4 theme, icon and cursor set, and Qt palette — see below |

### Toolkits

The desktop is themed at the toolkit level, not just per-app, so GTK and Qt
dialogs, file pickers and menus match the rest of the rice.

| Piece | Target | Notes |
|---|---|---|
| `lain` GTK theme | `~/.themes/lain` | libadwaita recolor; GTK2, GTK3 and GTK4 |
| `lainicons` | `~/.icons/lainicons` | icon overlay on AdwaitaLegacy, plus a full cursor set |
| `gtk-3.0` / `gtk-4.0` / `.gtkrc-2.0` | `~/.config`, `~` | select the theme, icons, cursors, Iosevka |
| `qt5ct` / `qt6ct` | `~/.config` | `colors/Lain.conf` palette, Iosevka, `lainicons` |
| `xsettingsd` | `~/.config` | carries the theme to X11 clients under XWayland |
| `nwg-look` | `~/.config` | GTK settings editor; its exports write back into this repo |
| `xdg-desktop-portal` | `~/.config` | per-WM backend choice; `gtk` first so the Settings portal reaches Flatpak and Electron apps |

One step is not a file. GTK3 apps prefer `org.gnome.desktop.interface`
GSettings keys over `settings.ini` whenever a dconf backend is present, so a
theme set only in `settings.ini` is silently ignored and the old one keeps
rendering. dconf cannot be checked in; `scripts/setup-gtk-qt.sh` is the
reproducible record of those keys. The `20-gtk-qt` hook runs it on apply; to
run it by hand:

```bash
sh scripts/setup-gtk-qt.sh
```

Two more details worth knowing. libadwaita ignores `gtk-theme-name` entirely, so
`~/.config/gtk-4.0/gtk.css` is a one-line `@import` of the theme's own sheet —
edit the theme, not that file. And Qt reads none of the GTK settings: the
palette only applies with `QT_QPA_PLATFORMTHEME=qt6ct`, which `mango/config.conf`
sets (sway does not set it yet).

### Terminal / shell

| Tool | Notes |
|---|---|
| `foot` | Primary terminal, full 16-color ANSI mapping; server mode on sway, explicit font fallbacks |
| `kitty` | Second choice, same 16-color mapping |
| `ghostty` | Third choice, same mapping; kept for trying newer releases |
| `scripts/term` | Resolves whichever terminal is installed — see The WM switch |
| `tmux` | Multiplexer; `lain.tmux` status line, plus resurrect/continuum via TPM |
| `zsh` | Thin `.zshrc` loader over `~/.config/zsh/rc.d/*.zsh`; Lain fzf colors |
| `fish` | Kept for other machines; colorscheme now on-palette |
| `starship` | Powerline gradient down the Fore ramp |
| `dircolors` | `ls` colors, index-based; `EZA_COLORS` layers truecolor over it |

Two tmux pickers, both `scripts/tmux-pick` in a popup that starts in the
current pane's directory, open what you choose next to the pane:

| Key | Picks | Opens |
|---|---|---|
| prefix + `g` | file(s), tab to mark several | nvim |
| prefix + `G` | a directory | a shell |

In the popup, enter opens a new window, ctrl-v a pane to the right and ctrl-s a
pane below; ctrl-p, ctrl-h and ctrl-r switch the list between the pane's
directory, `~` and `/`, and ctrl-z
lists zoxide's directories in the directory picker. The preview renders markdown
through glow, other files through bat and directories as an eza tree. The popup
is drawn like nvim's fzf-lua: a Files box with key hints and a preview box, same
colors, same file icons. The icons are exported from nvim's mini.icons into
`fzf/icons.tsv`; after changing icons or the colorscheme, regenerate it with
`tmux-pick --gen-icons > ~/.config/fzf/icons.tsv`.

ctrl-j / ctrl-k move the list in every picker. tmux's no-prefix C-h/j/k/l pane
switching steps aside for panes running nvim or fzf, so those keys reach them;
vim-tmux-navigator in nvim still moves on to the next tmux pane at the edge.

Scrolling is the same in every picker, shell, tmux and nvim alike: ctrl-f /
ctrl-b half a page, alt-j / alt-k a line, shift-down / shift-up a page, f3 wrap,
f4 hide the preview; ctrl-u clears the query. fzf's colors and those keys live
in `fzf/lain.fzfrc`, read through `FZF_DEFAULT_OPTS_FILE` by the zsh fzf
bindings and the pickers alike, and copied from what lain.nvim gives fzf-lua. tmux sets
`COLORTERM=truecolor` for every pane, without which bat, delta, eza and glow fall
back to 256 colours and the palette collapses.

### Dev / CLI

| Tool | Notes |
|---|---|
| `delta` | Diff pager; three profiles, diffs encoded on the ramps not red/green |
| `lazygit` | Git TUI styled to match |
| `bat` | Custom `Lain.tmTheme` |
| `yazi` | File manager, `flavors/lain.yazi` plus plugins |
| `opencode` | TUI theme, `opencode/themes/lain.json` — see its README |
| `claude code` | Status line `~/.claude/statusline.sh` and theme `~/.claude/themes/lain.json` — see below |
| `glow` | Markdown renderer, `glow/themes/lain.json` — see below |
| `btop` | Resource monitor, `themes/lain.theme` |
| `htop` | Resource monitor; colors come from the terminal ANSI palette, see below |

glow takes its style as a glamour JSON file, and it will not expand `~` in the
path -- `style: "~/.config/glow/themes/lain.json"` fails to open. `glow.yml` is
therefore a chezmoi template that writes the absolute path at apply time; edit
`glow/glow.yml.tmpl`, not the generated `~/.config/glow/glow.yml`. Only rendered
markdown follows the style. glow's own TUI chrome -- the file browser under
`glow -t` -- is hardcoded in the binary and stays Charm purple.

Inside fenced code blocks glamour hands highlighting to chroma, which emits
256-colour indices rather than truecolor. The chroma hexes were picked so their
nearest indices are the ones already in the palette's 256-colour table (174,
144, 138, 217, 131, 95), so the degradation stays on-palette.

htop has no theme format — `color_scheme` is an integer 0-6 selecting one of six
built-ins, and there is no way to hand it hex values. `htoprc` therefore sets
scheme 0, the one that draws from the terminal's own 16-colour ANSI slots, which
kitty and foot both map to the Lain palette. To recolour htop, change the
terminal palette. Note htop rewrites `htoprc` on exit, so a sort or column change
made in the UI lands in this repo through the symlink. The rewrite also strips
comments, which is why these notes live here and not in `htoprc`. If htop ever
replaces the link with a real file, `htoprc` becomes live state and leaves
chezmoi's control.

Claude Code gets two files and no settings: selecting them stays in your own
`~/.claude/settings.json`, so the rest of `~/.claude` is untouched. Point the
status line at the script and pick the theme by name:

```json
"statusLine": { "type": "command", "command": "bash ~/.claude/statusline.sh", "refreshInterval": 5 },
"theme": "custom:lain"
```

The status line shows host, cwd, git branch and dirty state, model, output
style, cost, tokens and context pressure, rose for chrome and ochre for content;
it needs `jq`. Its git calls run with `GIT_OPTIONAL_LOCKS=0`: a plain
`git status` takes `.git/index.lock` to write back the refreshed index, and on a
5-second refresh that collides with your own `git add` and `git commit`
("index.lock: File exists").

The theme sits on base `dark-ansi`, so the terminal's Lain palette carries most
of it, and only swaps the `ansi:blackBright` panel backgrounds (side diff pane,
user messages, memory) for dark warm greys. Override keys must exist in the base
theme, and their names come from the installed binary rather than public docs,
so recheck them if an update drops one.

### Media

| Tool | Notes |
|---|---|
| `rmpc` | MPD client; `themes/lain.ron`. **Needs >= 0.11.0** — the config sets `root_tag` on every Browser pane and uses no `Library()` border sets, both of which older builds reject outright |
| `mpd` | Music daemon behind rmpc |
| `ncmpcpp` | **Tracked, not linked** — superseded by rmpc on every host |
| `spotify` | **Tracked, not linked** — the Spicetify `lain` theme outlived the account |

### Productivity

| Tool | Notes |
|---|---|
| `taskwarrior` | `lain-256.theme` |
| `calcurse` | Calendar / todo |
| `zathura` | PDF reader; ochre-on-black document colors |
| `sioyek` | PDF reader (other machines) |
| `aerc` | **Tracked, not linked** — retired; config kept for whenever mail comes back |
| `liferea` | RSS reader; WebKit item view plus a GTK transparency plugin |
| `newsboat` | Terminal RSS reader; vim motions, lain 256-color palette, tag folders. Links open via `open` (offpunk, mpv, GUI browser, chafa images). `urls` (subscriptions) comes from lainland-private |

### Communication

| Tool | Notes |
|---|---|
| `vesktop` | Discord client with `lain.theme.css` |

### Utilities

| Tool | Notes |
|---|---|
| `gammastep` | Night colour temperature; started by mango and sway, toggled from the waybar module |
| `tofi` / `wofi` | Launchers kept for other machines |
| `fontconfig` | Generic families aliased to Iosevka |
| `qutebrowser` | `$BROWSER` on void (set only where it is installed); gentoo uses Zen, set per host; Lain chrome, forced-dark pages, adblock + hosts blocking, balanced hardening (no 3rd-party cookies, WebRTC IP leak off, permissions denied). Filter lists need the python `adblock` module (`python3-adblock` / `dev-python/adblock`); refresh with `:adblock-update` |

Fonts are Iosevka throughout, and the **same set on every host** — no per-host
family, no templated `fonts.conf`. `IosevkaTerm Nerd Font Mono` for terminals and
code, `Iosevka Nerd Font Propo` for UI chrome, `Iosevka Nerd Font` for prose.
Behind them sit two fallbacks: `Symbols Nerd Font Mono` for icons the patched
cuts lack, and `Noto Color Emoji` for emoji.

Each consumer names its fallbacks explicitly rather than leaving them to a
fontconfig search:

| Where | Fallback chain |
|---|---|
| `foot/foot.ini` | `font=` IosevkaTerm, then Symbols Nerd Font Mono, then Noto Color Emoji |
| `kitty/kitty.conf` | `symbol_map` pins the private-use range to Symbols Nerd Font |
| `fontconfig/fonts.conf` | the `monospace` alias prefers IosevkaTerm, then Symbols Nerd Font Mono |

That matters for foot. A glyph missing from every font it names sends fcft
down fontconfig's sorted list, opening font files one by one until one has it.
With thousands of fonts installed and no emoji font, an emoji or an unusual
symbol froze foot for seconds, and every new window paid it again.

On Gentoo that is `media-fonts/nerdfonts` with the `iosevka` and `iosevkaterm`
USE flags (and whichever flag provides Symbols Nerd Font), plus
`media-fonts/noto-emoji`. On Void, use the release
zips: Void packages Iosevka only inside `nerd-fonts`, a meta package pulling
`nerd-fonts-ttf` (7.4 GB) and `nerd-fonts-otf` (968 MB). That is roughly 2,250
font files for three families, and that file count is what made foot stall.
So drop the `Iosevka.zip` and `IosevkaTerm.zip` release archives into
`~/.local/share/fonts/` by hand, take the two fallbacks from xbps, and leave
the meta package out:

```bash
doas xbps-install nerd-fonts-symbols-ttf noto-fonts-emoji
fc-cache -f
```

The deps report checks all five families with `fc-list` and flags them as
required, not optional, because a missing one silently changes every bar,
launcher and terminal at once, or brings back the foot stalls. It names the
package for each missing fallback, and on Void points at the release zips for
Iosevka.

### GRUB

`grub/lain/` sits outside the chezmoi root because its target is `/boot`. The
Gentoo logo is pixelated onto pure black in the rose ramp, the menu is rose on
`backsecondary`, and the selected entry is black on `highprimary`, its right
end dithering out over 128px in 4px pixels, like yazi's `▓▒░`. Fonts are `grub-mkfont` builds of IosevkaTerm Nerd Font Mono
(16 and 24, regular and bold), so they match the terminals. The background is
laid out for 1920x1080. The same logo in both ramps ships as
`gentoo_lain_rose.png` and `gentoo_lain_ochre.png` in the wallpaper set.

```bash
mountpoint -q /boot || doas mount /boot
doas rsync -rt --delete grub/lain/ /boot/grub/themes/lain/
# /etc/default/grub:
#   GRUB_THEME="/boot/grub/themes/lain/theme.txt"
#   GRUB_GFXMODE=1920x1080
doas grub-mkconfig -o /boot/grub/grub.cfg
```

`grub/lain-void/` is the Void laptop's variant: same `theme.txt` layout, fonts
and pixmaps, with a 1366x768 `background.png` drawn natively for the eDP panel
rather than stretched. The Void logo (from `void-artwork`) is cut to 48x48,
its light and dark greens split to `foreprimary` and `foretertiary`, and
scaled up x6 in hard pixels. Rebuild it with:

```bash
magick /usr/share/icons/hicolor/512x512/apps/void-logo-notext.png -resize 48x48 \
  \( -clone 0 -alpha extract -threshold 50% \) \
  \( -clone 0 -alpha off -colorspace gray -threshold 58% -colorspace sRGB \
     -fill '#CE7688' -opaque white -fill '#A05969' -opaque black \) \
  -delete 0 +swap -alpha off -compose CopyOpacity -composite \
  -filter point -resize 600% /tmp/void-logo.png
magick -size 1366x768 xc:'#000000' -fill '#1A1A1A' -draw 'rectangle 628,230 1228,567' \
  /tmp/void-logo.png -geometry +198+240 -compose over -composite \
  -alpha off -depth 8 -define png:color-type=2 -strip grub/lain-void/background.png
```

```bash
doas rsync -rt --delete grub/lain-void/ /boot/grub/themes/lain-void/
# /etc/default/grub (tracked in lainland-private void/etc/default/grub):
#   GRUB_THEME="/boot/grub/themes/lain-void/theme.txt"
#   GRUB_GFXMODE=1366x768,auto
doas grub-mkconfig -o /boot/grub/grub.cfg
```

### greetd

Not in use. Since 2026-11-18 no host runs a display manager: both log in on a tty and start the compositor from `dot_zprofile.tmpl` (tty1 runs `start-<wm>`). The two scripts stay here for reference only.

`greetd/lain-greet` runs tuigreet on the Linux console, which only has 16 colors, and truecolor gets snapped to the console's defaults. So the script loads the kitty 16-slot mapping into the greeter's VT palette (slot 7 takes kitty's foreground, `highprimary`, since the console has no separate foreground slot), then themes tuigreet by ANSI name. Rose for border, title and prompt, ochre for greeting, text and input, `hightertiary` for the clock. It sits outside the chezmoi root because its target is `/etc/greetd`. The session command differs per host and is passed through as `--cmd`.

`greetd/mango-session` is a debugging aid. Under greetd, a session's stdout and stderr land on the greeter's VT, and at poweroff the stopped session dumps all of it on screen. The script sends mango's output to `~/.local/state/mango.log` instead and keeps the previous session's log as `mango.log.old`. Drop it and point `--cmd` back at `'dbus-run-session mango'` once the log is not needed.

```bash
doas install -m 755 greetd/lain-greet /etc/greetd/lain-greet
doas install -m 755 greetd/mango-session /etc/greetd/mango-session
# /etc/greetd/config.toml, [default_session]:
#   command = "/etc/greetd/lain-greet --cmd /etc/greetd/mango-session"   # mango
#   command = "/etc/greetd/lain-greet --cmd /home/<user>/.config/sway/start-sway"  # sway
```

---

## Thanks / Credits / Inspiration

- **[Ascaniolamp/Hyprlain](https://github.com/Ascaniolamp/Hyprlain)** — the original Lain rice that started it all, and the direct source of a good deal of what is here. The waybar layout and much of the theming approach are inspired by it, and the GTK theme (`~/.themes/lain`), the icon and cursor set (`~/.icons/lainicons`) and the Qt color scheme (`qt5ct`/`qt6ct` `colors/Lain.conf`) are vendored from its `src/gtkqtxdg` tree, renamed and lightly adapted. Go star it.
- **[uhm26](https://github.com/uhm26)** — the libadwaita recolor and the recolored Adwaita icons behind that GTK theme, via Hyprlain.
- **[niraletter/waybar-timer](https://github.com/niraletter/waybar-timer)** — pomodoro/timer waybar module.
- **[DreamMaoMao/mango](https://github.com/DreamMaoMao/mango)** — the dwl/wlroots compositor this desktop runs.
- **[b0o/lavi](https://github.com/b0o/lavi)** — its `contrib/opencode` themes are the clearest worked example of an OpenCode theme, and gave `opencode/themes/lain.json` its key set and file layout. None of its colors are used.
- **Serial Experiments Lain** — Yoshitoshi ABe, Yasuyuki Ueda, Ryutaro Nakamura. Watch it.
