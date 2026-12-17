# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is a [chezmoi](https://www.chezmoi.io/) source directory (`~/.local/share/chezmoi`) holding dotfiles for nvim, tmux, zsh/bash, git, and ssh, used on macOS and on Linux HPC clusters. Files here are **not** used directly; chezmoi renders them into `$HOME`. There is no build or test suite.

## Commands

```sh
chezmoi diff                 # preview what `apply` would change in $HOME
chezmoi apply                # write source state to $HOME
chezmoi apply ~/.zshrc       # apply a single target
chezmoi execute-template < dot_bashrc.tmpl              # render a template to stdout
chezmoi execute-template --override-data '{"hpc":true}' < .chezmoiexternal.toml.tmpl   # render as another machine
chezmoi status               # managed targets that differ from source
chezmoi add ~/.foo           # start managing a new file (copies it into source)
chezmoi re-add               # pull edits made directly in $HOME back into source
chezmoi data                 # show template data (.chezmoi.os, .work, .hpc, ...)
chezmoi apply --refresh-externals   # re-download externals now instead of waiting for refreshPeriod
```

`--promptBool` keys are the prompt *text*, not the data key: `chezmoi init --promptBool "Is this an HPC cluster=true"`.

Edit files in this repo, then `chezmoi diff` / `chezmoi apply` — editing the target in `$HOME` gets overwritten on the next apply unless you `re-add`.

## Source-state naming

Filenames encode target attributes; keep the prefixes when adding/renaming files:

- `dot_` → leading `.` (`dot_tmux.conf` → `~/.tmux.conf`)
- `private_` → mode 0600/0700 (`private_dot_config/`, `private_dot_ssh/`)
- `executable_` → +x
- `symlink_` → symlink whose target is the file's contents
- `.tmpl` suffix → rendered as a Go template

`~/.config` is `private_dot_config/`; put new `~/.config/*` files there, not in a separate `dot_config/` (two source dirs for one target conflict).

## Shell layout

- `private_dot_config/shell/common.sh.tmpl` → `~/.config/shell/common.sh`: everything shell-agnostic (PATH, EDITOR, api keys, `~/.aliases`, pyenv/conda/mamba/rbenv). Must parse in both bash and zsh; it sets `$_sh` to `zsh`/`bash` for tools that emit shell-specific hooks.
- `dot_zshrc.tmpl`: oh-my-zsh, then sources `common.sh`, then `~/.profile` (zsh only; on Linux `~/.profile` often sources `~/.bashrc`, which would loop).
- `dot_bashrc.tmpl`: `/etc/bashrc`, then `common.sh` (also for non-interactive shells, so batch jobs get PATH), then returns if non-interactive; then HPC `module load`, prompt, `~/.bashrc.local`.
- `dot_bash_profile`: just sources `~/.bashrc` (ssh logins are login shells).

## Machine-specific configuration

Configs are shared across macOS and Linux, personal and work machines. Differences are handled three ways, in order of preference:

1. **Runtime guards** in the file itself — e.g. `common.sh` only activates pyenv/rbenv/conda if installed; nvim enables the R LSP only when `Rscript` is on PATH.
2. **Templates** — `.chezmoi.os` (e.g. Linux-only `BROWSER` in `common.sh`) and the `work` and `hpc` booleans, prompted once by `.chezmoi.toml.tmpl` and stored in `~/.config/chezmoi/chezmoi.toml` (outside the repo). A new data key must be added there with `promptBoolOnce`, and every existing machine needs a `chezmoi init` before templates referencing it will render.
3. **Untracked local includes** — `~/.gitconfig.local` (via `[include]` in `dot_gitconfig`), `~/.bashrc.local`, `~/.aliases`, `~/.profile`, `~/.config/api-keys/env`. Secrets and machine-specific values belong in these, never in this repo.

`.chezmoiignore` (itself a template) excludes repo docs (`README.md`, `CLAUDE.md`), `.config/nvim/lazy-lock.json` (each machine keeps its own plugin lockfile, so the committed copy is not authoritative), and the HPC-only nvim symlink on other machines.

## HPC

With `hpc = true`:

- `.chezmoiexternal.toml.tmpl` downloads nvim (`~/.local/opt/nvim`, linked by `dot_local/bin/symlink_nvim`), uv/uvx, and ripgrep into `~/.local`, refreshed weekly from latest releases. ripgrep's asset name contains the version, so it uses `gitHubLatestReleaseAssetURL` (GitHub API) instead of a `latest/download` URL.
- `run_onchange_after_install-tree-sitter.sh.tmpl` builds tree-sitter-cli with cargo into `~/.local/bin` (installing a minimal rustup toolchain if needed). It's built from source because prebuilt tree-sitter ≥ 0.26 (what nvim-treesitter's main branch requires) needs glibc 2.39. The template renders empty off-HPC, so chezmoi skips it; bump `TS_VERSION` to rebuild.
- `.bashrc` runs `module load tmux git` if Lmod's `module` exists.
- `chezmoi init` also prompts for `slurmMailUser` (stored only in the machine's `chezmoi.toml`); when non-empty, `common.sh` defines an `sbatch` shell function that adds `--mail-type=BEGIN,END,FAIL --mail-user=...`, so every job submitted from an interactive shell emails on start, completion and failure (sbatch has no environment variables for mail options, so `SBATCH_MAIL_*` exports do nothing). Read with `get . "slurmMailUser"` so templates still render on machines without the key.
- glibc: uv and rg are static musl builds; the official nvim build currently needs glibc ≥ 2.34. Check a binary's requirement with `strings <bin> | grep -oE '^GLIBC_[0-9.]+$' | sort -V | tail -1`.

Bootstrap on a new cluster (HTTPS clone, no SSH key needed); run `chezmoi diff` before the first apply if the cluster already has a `~/.bashrc` worth keeping (move it to `~/.bashrc.local`):

```sh
sh -c "$(curl -fsLS get.chezmoi.io)" -- -b ~/.local/bin init alecplotkin/plotfiles
~/.local/bin/chezmoi diff && ~/.local/bin/chezmoi apply
```

## Neovim

The nvim config has its own detailed guide at `private_dot_config/nvim/CLAUDE.md` (architecture, plugins, keymaps, LSP). Read it before changing anything under `private_dot_config/nvim/`. Because it lives in the source tree, it is also deployed to `~/.config/nvim/CLAUDE.md`.
