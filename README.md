# pjump

I got tired of trying to find my projects, so here's a shortcut. Type `p`, pick a project, you're there.

```
$ p
~/Documents/GitHub
  1  api-server        main (3 changed) ↑1
  2  dotfiles          main
  3  work/billing      feature/invoices
  4  work/dashboard    main ↓2
  5  notes             -

~/code
  6  experiments       main
Project (number or name, Enter to stay here): dash
~/Documents/GitHub/work/dashboard $
```

- **Searches several folders**, and looks inside group folders (`work/billing`) up to a depth you choose
- **Shows git status** for every repo: branch, changed files, commits ahead or behind. Repos are checked in parallel.
- **Matches loosely**: `p dash`, `p DASH` and `p wdb` all find `work/dashboard`. If several match, you pick from a list (or [fzf](https://github.com/junegunn/fzf) if it's installed).
- **`p -`** jumps back to the previous project
- **`p new`** and **`p clone`** create or clone a project and take you there
- **Tab completion** in zsh and bash
- One bash script with no dependencies beyond git. It works with the bash 3.2 that ships with macOS.

## Install

```bash
git clone https://github.com/RaphaLK/pjump.git
cd pjump && ./install.sh
```

This copies `pjump` to `~/.local/bin` (set `PREFIX` to change that), then offers to add one line to your `~/.zshrc` or `~/.bashrc`:

```bash
eval "$(pjump init zsh)"    # or: eval "$(pjump init bash)"
```

In zsh, put it after `compinit` so tab completion works. Open a new terminal and run `p`. The first time, it asks which folders hold your projects.

**Why a line in your rc file?** A program can't change the folder of the shell that ran it. `pjump init` defines a small `p` function that runs `pjump` and then `cd`s to the result. To use a name other than `p`, run `pjump init zsh --cmd proj`.

## Usage

| Command | What it does |
|---|---|
| `p` | List projects with git status, then pick one by number or name |
| `p <name>` | Jump straight there. Exact name first, then part of the name, then letters in order |
| `p <number>` | Jump to the project with that number in the list |
| `p -` | Back to the previous project |
| `p -f [name]` | Pick with fzf |
| `p -q` | List without git status (instant, even with hundreds of repos) |
| `p new <name> [--in <root>]` | Create a folder, `git init` it, go there |
| `p clone <url> [dir] [--in <root>]` | Clone, go there. If it's already cloned, just go there |

## Choosing which folders to search

```bash
p roots                    # list them
p roots add ~/code ~/work  # add folders
p roots rm 2               # remove by number or path
p roots default ~/code     # where `new` and `clone` put projects (the first folder)
p setup                    # pick from common locations interactively
```

Settings:

```bash
p config                   # show everything
p config depth 3           # how many folder levels to look into (default 2)
p config git_only true     # list only git repos
p config edit              # open the config file in $EDITOR
```

The config lives in `~/.config/pjump/config` and is easy to edit by hand:

```
depth=2
git_only=false
root=~/Documents/GitHub
root=~/code
```

### How folders are scanned

Each root's subfolders are listed. A folder with a `.git` is a project. A folder without `.git` that has repos inside it (within the depth limit) is treated as a group, and its repos are listed as `group/name`. Any other folder is listed as a plain project, unless `git_only` is on.

## Environment variables

| Variable | Effect |
|---|---|
| `PJUMP_ROOTS` | Colon-separated folders that replace the config's roots, e.g. `~/code:~/work` |
| `PJUMP_DEPTH`, `PJUMP_GIT_ONLY` | Override the config for one run |
| `PJUMP_FZF=0` | Never use fzf; show a numbered list instead |
| `PJUMP_JOBS` | How many repos to check at once (default 16) |
| `NO_COLOR` | Turn off colors |

## Uninstall

```bash
rm ~/.local/bin/pjump
rm -r ~/.config/pjump ~/.local/state/pjump
```

Then remove the `pjump init` line from your rc file.

## Development

```bash
tests/run.sh
```

The tests build sample projects in a temp folder and check the script with bash, and the `p` function in both zsh and bash.

## License

MIT, see [LICENSE](LICENSE).
