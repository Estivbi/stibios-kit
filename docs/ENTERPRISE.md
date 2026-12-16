# stibios-kit in companies

[Español](EMPRESAS.md) · **English**

This page is for whoever has to decide whether the kit can be used in an organization: security, compliance or engineering leads. It explains what the kit does, what it does not do and how it fits with frameworks such as ISO/IEC 27001 or Spain's Esquema Nacional de Seguridad (ENS).

> **The kit is not a certification and does not make a project compliant with any standard.** It is a documented way of working that helps produce evidence of a controlled development process. Conformity is assessed by your organization and, where applicable, by a certification body.

## What the kit is, technically

- Markdown files (rules, agents, skills, templates) and bash scripts under the MIT license.
- It is installed by copying files into the project's repository. Everything it adds shows up in a `git diff` and is reviewed before committing.
- It is not a service: no server, account, API or telemetry. The kit sends no data anywhere.
- The scripts have tests (`bats`), static analysis (`shellcheck`) and CI on Linux and macOS. Releases are tagged and listed in the [CHANGELOG](../CHANGELOG.md).

## What it writes and where

| Script | Writes to | Network |
|---|---|---|
| `install.sh` | The given project (`stibios.config.yml`, `AGENTS.md`, `CLAUDE.md`, `.agents/`, `.claude/`, `.mcp.json`) and `projects.txt` inside the kit itself | No |
| `doctor.sh` | Nothing (read only) | No |
| `sync-all.sh` | The projects listed in `projects.txt`, like `install.sh` | No |
| `backlog.sh` | The project's `docs/backlog/`, or standard output (CSV) | No |
| `skills.sh` | The project's skills folder (chosen by `npx skills`) | **Yes**: downloads third-party skills with `npx skills add` |

`install.sh` never overwrites `AGENTS.md`, `CLAUDE.md`, `DESIGN.md` or agents the project has customized, and it merges `.mcp.json` without replacing existing entries.

## External connections the kit can configure

None is enabled without an explicit choice in `stibios.config.yml` or a command-line flag:

| What | Added when | Type | Version |
|---|---|---|---|
| Playwright MCP (`@playwright/mcp`) | `ui` module | Runs locally through `npx` (downloaded from npm) | Pinned (`0.0.85`) |
| Atlassian MCP (Jira) | `tracker: jira` | Atlassian remote service; you authorize the connection | Managed by the provider |
| Linear MCP | `tracker: linear` | Linear remote service; you authorize the connection | Managed by the provider |
| Refero MCP | `install.sh --con-refero` | Remote service; token in `REFERO_TOKEN`, never in git | Managed by the provider |
| Design skills | Only if you run `skills.sh` | Downloaded third-party code | **Not pinned**: review them first |

The `exportar` skill only creates tickets in Jira, GitHub or Linear after showing a preview and getting approval.

**Outside the kit's scope:** the AI tool you use (Claude Code, Codex, Cursor, Copilot...) sends code and context to its provider. Assess that provider separately: data retention, training use, processing location and contract.

## How it fits with ISO/IEC 27001 and the ENS

The kit's workflow produces artifacts that can serve as evidence for several controls. This table is a guide only; whoever designs your ISMS decides whether and how they apply.

| What the kit does | ISO/IEC 27001:2022 (Annex A) | ENS (RD 311/2022) |
|---|---|---|
| Written, versioned way of working (`base.md`, `AGENTS.md`) | 5.37 Documented operating procedures | org.2 Security regulations, org.3 Security procedures |
| Spec → tests → code → review workflow before the PR | 8.25 Secure development life cycle | mp.sw.1 Application development |
| Quality rules, no secrets in git, `seguridad` agent | 8.28 Secure coding | mp.sw.1 Application development |
| Acceptance criteria with tests and security review | 8.29 Security testing in development and acceptance | mp.sw.2 Acceptance and commissioning |
| One ticket, one branch, one PR; ADRs and `docs/tickets/` | 8.32 Change management | op.exp.5 Change management |
| Protected main branch, `CODEOWNERS`, no history rewriting | 8.4 Access to source code | — |
| External actions only with manual approval | 8.32 Change management | op.exp.5 Change management |

What the kit does **not** cover: risk management, access control to systems, business continuity, supplier management, personal data protection (GDPR) or the configuration of GitHub or your CI. Some rules (for example, a protected branch) are stated by the kit but must be enabled on the platform.

## Recommendations for adopting it

1. **Internal fork and pinned version.** Clone a tag (`git clone --branch vX.Y.Z`) or keep a fork in your organization and update it after reading the [CHANGELOG](../CHANGELOG.md).
2. **Review the installation diff** before the first commit, like any other change.
3. **Do not run `skills.sh` without reviewing** the skills, or copy only the ones you approve into your fork.
4. **Enable on the platform** what the kit states: protected main branch, required reviews, `CODEOWNERS` and secret scanning.
5. **Adjust `stibios.config.yml`** to your policy: `quien_abre_pr: persona` keeps a person accountable for each PR, and `firmas` sets whether AI agents may appear as co-authors in commits.
6. **Customize without breaking updates**: company-wide rules, agents and modules go in your fork, and project-specific details go in each project's `AGENTS.md`. See [CUSTOMIZE.md](CUSTOMIZE.md).

## Security

Report vulnerabilities privately, as described in [SECURITY.md](../SECURITY.md). Only the latest release receives fixes.
