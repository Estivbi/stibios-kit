# stibios-kit

[Español](README.md) · **English**

[![CI](https://github.com/Estivbi/stibios-kit/actions/workflows/ci.yml/badge.svg)](https://github.com/Estivbi/stibios-kit/actions/workflows/ci.yml) [![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A shared base for your projects with Claude Code: an SDD/TDD workflow, agents, commands, MCP servers and design skills. It is installed into new projects and kept in sync in existing ones.

> The kit's commands, agents and generated documents are written in Spanish, and so are the keys of `stibios.config.yml` (`modulos`, `tracker`, `prefijo_ticket`...). This page documents them in English.

## Contents

| Folder | What it is | On install |
|---|---|---|
| `base/` | `core.md` (SDD/TDD, branches, commits, security) and `modulos/` (`ui`, `seguridad`, `devops`) | `.claude/stibios/base.md` is **generated** from the configuration and regenerated on every sync |
| `agents/` | Generic agents. Core: `arquitecto` (architect), `backend`, `documentacion` (docs), `pr-reviewer`. Per module: `frontend` (`ui`), `seguridad` (security), `devops` | Only missing ones are copied, and only for active modules |
| `commands/` | `/ticket`, `/exportar`, `/spec`, `/plan`, `/tasks`, `/test` | Overwritten on every sync |
| `templates/` | `stibios.config.yml`, `AGENTS.md`, `CLAUDE.md`, `DESIGN.md` (only with `ui`) | Only if they do not exist |
| `mcp/` | `ui.mcp.json` (Playwright, `ui` module), `jira.mcp.json` and `linear.mcp.json` (depending on `tracker`), `refero.mcp.json` (optional, Pro plan) | Merged into `.mcp.json` without overwriting |
| `scripts/` | `install.sh`, `sync-all.sh`, `doctor.sh`, `skills.sh`, `backlog.sh` (copied to `.claude/stibios/`) | — |

## Requirements

- Bash (on Windows, use WSL), `git` and `jq` (to merge `.mcp.json`).
- Node.js (`npx`) for the Playwright MCP server and for `skills.sh`.
- [Claude Code](https://claude.com/claude-code). `AGENTS.md` is a format other tools read too, but `agents/` and `commands/` are Claude Code specific.

## Installing the kit

```bash
git clone --branch v0.1.0 https://github.com/Estivbi/stibios-kit.git   # pinned version; without --branch, the latest
export STIBIOS_KIT="$PWD/stibios-kit"   # add it to your shell profile to reuse it
```

### With the Rust installer

[`stibios-init`](https://github.com/Estivbi/stibios-rust) is the kit's cross-platform installer. It finds the kit (`--kit`, `STIBIOS_KIT`, or a local cache cloned with `git`) and runs these same scripts:

```bash
cargo install --locked --git https://github.com/Estivbi/stibios-rust stibios-init
stibios-init new my-project --modulos ui,seguridad,devops   # new project + kit
stibios-init install ~/projects/my-project                  # existing project
stibios-init doctor ~/projects/my-project                   # check the installation
```

## Configuration

Every project has a `stibios.config.yml` at its root. `install.sh` creates it with default values and never touches it again.

```yaml
modulos: ui, seguridad, devops   # empty = core only
tracker: none                    # none | jira | github | linear
prefijo_ticket: TCK              # ticket prefix
ticket_inicial: 1                # first ticket number to use
rama_principal: main             # main branch
formato_rama: "{ticket}/{descripcion}"   # branch name format
firmas: prohibir                 # prohibir (forbid) | permitir (allow) tool signatures in commits and PRs
quien_abre_pr: persona           # persona (a human) | agente (the agent)
```

| Module | Adds |
|---|---|
| `ui` | `frontend` agent, `DESIGN.md`, design and UI-testing rules, Playwright MCP server |
| `seguridad` | `seguridad` (security) agent and its review-before-PR rule |
| `devops` | `devops` agent and its CI rule |

After editing the configuration, run `install.sh` again: it regenerates `base.md` and copies the agents of any new module. For a project without a UI: `install.sh . --modulos seguridad,devops`.

To choose modules, add your own agents or commands, and know what gets overwritten, read the [customization guide](docs/CUSTOMIZE.md).

## Tickets and backlog (Jira, GitHub, Linear)

Tickets are drafted first in the repo, in `docs/backlog/<ID>.md`, using a tracker-independent format, and exported afterwards if you want.

| Command | What it does |
|---|---|
| `/ticket <idea>` | Proposes an epic and stories, waits for confirmation, and creates the files with given / when / then criteria |
| `/exportar <ID… \| listos>` | Validates, **shows a preview, waits for approval** and creates the tickets in the tracker. Records the key and URL in each file |
| `/spec`, `/tasks` | Start from the backlog ticket; `/tasks` saves its checklist in `docs/specs/<ID>-tareas.md` |

Each ticket is a Markdown file with front matter (`id`, `titulo`, `tipo`, `prioridad`, `estimacion`, `padre`, `dependencias`, `etiquetas`, `estado`, `externo`, `url`). States: `borrador` (draft) → `listo` (ready) → `exportado` (exported).

| `tracker` | How it is exported | Needs |
|---|---|---|
| `none` | Markdown files only (or CSV) | — |
| `jira` | Atlassian MCP server, or importable CSV | `install.sh` adds the MCP server to `.mcp.json`; authorize the connection from Claude Code (`/mcp`) the first time. `prefijo_ticket` = the Jira project key; if Jira already has tickets, raise `ticket_inicial` to avoid clashes |
| `github` | Issues through the `gh` CLI | `gh auth login` |
| `linear` | Linear MCP server, or CSV | Same as Jira |

Jira mapping: `epica`→Epic, `historia`→Story, `tarea`→Task, `bug`→Bug, `subtarea`→Sub-task; `alta/media/baja`→High/Medium/Low. Without MCP: `bash .claude/stibios/backlog.sh csv jira > jira.csv` and import it from Jira (check the column mapping). `backlog.sh validar` checks format, parents, dependencies and criteria; `doctor.sh` runs it. Nothing is created outside the repo without your approval.

## New project

```bash
mkdir my-project && cd my-project && git init
"$STIBIOS_KIT/scripts/install.sh" .
"$STIBIOS_KIT/scripts/skills.sh"      # design skills from skills.sh
# fill in AGENTS.md (stack, structure) and DESIGN.md (tokens)
"$STIBIOS_KIT/scripts/doctor.sh" .    # check the installation
```

## Existing project

```bash
"$STIBIOS_KIT/scripts/install.sh" ~/projects/my-project
```

It does not overwrite `AGENTS.md`, `CLAUDE.md` or `DESIGN.md`. It adds any missing imports to your `CLAUDE.md` and merges `.mcp.json`. Review the diff and commit it as `chore(kit): incorporar base de Stibios`.

## Checking a project

`scripts/doctor.sh [path]` verifies the configuration, files and imports, and warns about unfilled `{{...}}` placeholders, an outdated or hand-edited `base.md`, and an invalid `.mcp.json`. It exits non-zero if something fails; `sync-all.sh` runs it for you.

## Changing how you work

1. Edit `base/core.md`, a module in `base/modulos/`, an agent or a command in this repo and commit.
2. `scripts/sync-all.sh` propagates it to every project listed in `projects.txt`.
3. In each project, review the diff and commit it (`chore(kit): actualizar base de Stibios`).

`install.sh` registers every project in `projects.txt` automatically. That file is local and git-ignored.

## Refero

- **Refero Styles** (refero.style): free; copy a reference `DESIGN.md` into your project.
- **`refero-design` skill**: `scripts/skills.sh --con-refero`. Works without MCP.
- **Refero MCP**: requires a Pro plan. `install.sh <project> --con-refero` adds the entry to `.mcp.json`; define `REFERO_TOKEN` in your environment, never in git.

## Kit rules

- Anything specific to a project lives in its `AGENTS.md`, never in the kit.
- No secrets in this repository.
- The kit's agents are generic; if a project needs a different one, edit it in the project and `install.sh` will no longer overwrite it (except with `--force-agents`).
- External dependencies (MCP servers, skills) are pinned to a specific version whenever possible.

## Versions

The kit follows [SemVer](https://semver.org) and every release is a tag (`vX.Y.Z`); changes are listed in the [CHANGELOG](CHANGELOG.md). Each project stores the installed version in `.claude/stibios/.kit-version`, and `doctor.sh` warns when it differs from the kit's.

## Development

See [CONTRIBUTING.md](CONTRIBUTING.md).

```bash
npm install -g bats@1.13.0
shellcheck -x -P SCRIPTDIR scripts/*.sh
bats tests
```

Report security issues privately (see [SECURITY.md](SECURITY.md)). This project follows a [code of conduct](CODE_OF_CONDUCT.md).

## License

[MIT](LICENSE).
