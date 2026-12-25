# Neovim config

For C, C++, Python/ML, JavaScript and system design notes. Needs Neovim 0.13+.

- `lua/config`: options, autocommands, keymaps, theme
- `lua/plugins`: one file per topic
- `lua/util`: running code, notebooks, Python environments, note templates

On a new machine:

1. Install `git`, `ripgrep`, `fd`, `node`, `tree-sitter-cli`, a C compiler and a Nerd Font.
2. Clone this repo to `~/.config/nvim` and open `nvim`. Plugins install themselves.
3. Run `:MasonEnsure` to install language servers and formatters.
4. For notebooks, create `~/.venvs/neovim` with `pynvim`, `jupyter_client` and `jupytext`.

`nvim --headless -c 'luafile tests/run_tests.lua'` checks the config.

## Suggestion menu

- `<Down>` / `<Up>` or `<C-n>` / `<C-p>`: move through the list
- `<CR>`: accept the item you moved to
- `<Tab>`: accept that item, or the grey Copilot text, or the top item
- `<C-e>`: close the menu, `<C-space>`: open it

## Keys

Press `<Space>` and wait to see every group. `<Space>?` searches all keys.

| Key | Action |
| --- | --- |
| `jj` / `<C-s>` | Leave insert mode / format and save |
| `<Space><Space>` / `<Space>/` | Find file / search text |
| `<Space>e` / `` <C-`> `` | File explorer / terminal |
| `s` + two letters | Jump to any visible text |
| `<Space>1`-`4` | Pinned files (`<Space>ba` pins, `<Space>bm` edits the list) |
| `<S-h>` / `<S-l>` | Previous / next buffer |
| `gd` `gr` `gi` `gy` `K` | Definition, references, implementation, type, docs |
| `]h` `]d` `]m` `]c` | Next git change, problem, function, notebook cell (`[` goes back) |

| Group | Main keys |
| --- | --- |
| `f` find | `f` files, `g` text, `b` buffers, `r` recent, `s` symbols, `d` problems, `R` replace, `u` undo history |
| `c` code | `f` format, `a` action, `r` rename, `d` explain problem, `h` source/header |
| `r` run | `r` run file or selection, `a` with arguments, `l` again; CMake: `g` generate, `b` build, `x` run, `d` debug |
| `d` debug | `b` breakpoint, `c` start/continue, `h` run to cursor, `u` panels, `t` stop (also `F5`, `F9`-`F12`) |
| `t` tests | `t` nearest, `f` file, `l` last, `d` debug, `s` summary |
| `g` git | `g` status, `l` lazygit, `s` stage, `r` discard, `d` diff, `h` file history, `b` blame |
| `m` ML cells | `c` run and go to next, `m` run, `u` run up to here, `n` new cell, `x` interrupt, `r` restart, `v` choose environment |
| `n` notes | `d` design doc, `a` architecture diagram, `s` sequence diagram, `i` show diagram, `p` browser preview |
| `a` AI | `a` Claude Code, `s` send selection, `b` send file, `y`/`n` accept/reject edit, `t` toggle Copilot |
| `u` toggles | `f` format on save, `a` autosave, `t` theme, `y` transparency, `d` diagnostics, `h` hints, `w` wrap, `z` zen |

Multiple cursors are built into Neovim: `Q` adds or removes one, `<C-LeftMouse>` places one, `gQ` restores them.
