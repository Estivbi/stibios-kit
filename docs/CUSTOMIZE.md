# Customizing the kit for your project

[Español](PERSONALIZAR.md) · **English**

The kit does not install everything blindly: you choose which modules you want, and you can add your own agents and skills. This guide explains what the kit owns, what your project owns, and how to extend it.

## What gets installed and what is respected

| Item | Owned by | When you run `install.sh` or `sync-all.sh` again |
|---|---|---|
| `stibios.config.yml` | Your project | Never touched |
| `AGENTS.md`, `CLAUDE.md`, `DESIGN.md` | Your project | Never overwritten (only missing imports are appended to `CLAUDE.md`) |
| `.agents/rules/stibios-base.md` | The kit | **Regenerated** from the core and the active modules. Do not edit it |
| The kit's skills in `.agents/skills/` and `.claude/skills/` (`ticket`, `spec`, ...) | The kit | **Overwritten** |
| Verifier skills in `.agents/skills/` (`pr-reviewer`, `seguridad`) | The kit | **Regenerated** from the kit's `agents/` |
| `.agents/stibios/` | The kit | **Overwritten** |
| The kit's `.claude/agents/` | Your project, once copied | Only missing ones are copied; if you edit them, your edits are respected |
| Agents, skills and rules with any other name | Your project | Never touched |
| `.mcp.json` | Both | Merged; what your project already had wins over the kit |

## 1. Choosing modules

In `stibios.config.yml`:

```yaml
modulos: seguridad, devops   # no 'ui': no frontend agent, no DESIGN.md, no Playwright
```

A new project can be created with specific modules from the start: `install.sh <path> --modulos seguridad` or `stibios-init new my-app --modulos seguridad`. In an existing project, edit the `modulos:` line and run `install.sh` again: it regenerates the base and copies the agents of any new module.

When you **remove** a module, the kit does not delete your subagent: it stays in `.claude/agents/` and `doctor.sh` warns that it is left over. Delete it by hand if you do not want it. The verifier skill in `.agents/skills/` is removed, because the kit generates it.

The **core** is just the `pr-reviewer` verifier, which is always installed. If you delete it, `doctor.sh` reports an error and the next `install.sh` recreates it. The rest of the work is done by the main agent (see "Cuándo usar subagentes", when to use subagents, in the base).

**Area agents** (`backend`, `frontend` with `ui`, `devops` with `devops`) are installed only with `agentes_por_area: si` in `stibios.config.yml`. Turn it on if you will work in parallel on independent parts with the contract already fixed in the spec.

**Coming from v0.1.0**: the kit no longer installs `arquitecto` or `documentacion` (they are now the `spec` and `documentar` skills, run by the main agent). `install.sh` deletes nothing in your project; `doctor.sh` warns about leftover agents so you can delete them when you like.

## 2. Adding your own agent

Create `.claude/agents/<name>.md` in your project. It is a Markdown file with a header like the kit's agents:

```markdown
---
name: datos
description: Models data and writes queries. Use it for schemas, migrations and analysis.
tools: Read, Grep, Glob, Write, Edit, Bash
---

You are the data agent. Common rules: `AGENTS.md` and `.agents/rules/stibios-base.md`; if they conflict with this prompt, they win.

**You own** `db/`.
```

- `name` matches the file name; `description` is what Claude Code reads to decide when to use the agent; `tools` limits what it can do (an agent that only reports gets `Read, Grep, Glob`).
- Add a row to the "Agentes" (agents) table in your `AGENTS.md` with its type, when it is used and whether it can write. Before creating it, check that it fits "Cuándo usar subagentes": an agent that only does one phase of work another agent is doing (designing, testing, documenting) usually costs more than leaving it to the main agent.
- The kit never touches this file, and `doctor.sh` does not treat it as an error.

To adapt one of the kit's agents, edit it in `.claude/agents/`; `install.sh` will not overwrite it. With `--force-agents`, **all** of the kit's agents are overwritten with their original version (your own agents with other names are left alone), so commit first.

Project subagents are a Claude Code feature. To let another tool use your agent, also create a skill with the same prompt in `.agents/skills/<name>/SKILL.md`.

## 3. Adding your own skills

A skill is a folder with a `SKILL.md` (front matter with a `name` equal to the folder and a `description` saying when to use it). For every tool to use it, put it in `.agents/skills/<name>/` (Codex, Antigravity) and in `.claude/skills/<name>/` (Claude Code). If the name does not match one of the kit's, it is kept. Do not edit the kit's skills (`ticket`, `exportar`, `spec`, `planificar`, `tareas`, `test`, `documentar`): the next sync overwrites them. To change them for all your projects, edit them in the kit repository.

Commands in `.claude/commands/` still work in Claude Code, but the official documentation recommends skills.

## 4. Project-specific rules

Anything specific to a project goes in its `AGENTS.md` (stack, structure, conventions). If something conflicts with the base, `AGENTS.md` wins. Do not edit `.agents/rules/stibios-base.md` by hand: `doctor.sh` warns that it was modified and the next `install.sh` loses your edits. For tool-specific rules, add files with another name (for example, in Antigravity, `.agents/rules/<name>.md`).

## 5. Changing the kit for every project

Edit `base/core.md`, a module in `base/modulos/`, an agent or a skill in the kit repository, then run `scripts/sync-all.sh`.

## What you cannot do (yet)

- **Custom modules.** The valid modules are `ui`, `seguridad` and `devops`. To create another one you must edit `scripts/lib.sh` (`MODULOS_VALIDOS`, `agentes_de_modulo`) and add `base/modulos/<name>.md` and its agent to the kit (see [CONTRIBUTING.md](../CONTRIBUTING.md)).
- **Switching off core agents.**

If you need either, open an issue or a PR.
