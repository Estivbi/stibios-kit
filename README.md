# stibios-kit

**Español** · [English](README.en.md)

[![CI](https://github.com/Estivbi/stibios-kit/actions/workflows/ci.yml/badge.svg)](https://github.com/Estivbi/stibios-kit/actions/workflows/ci.yml) [![Licencia: MIT](https://img.shields.io/badge/licencia-MIT-blue.svg)](LICENSE)

Base común para tus proyectos con Claude Code: flujo SDD/TDD, agentes, comandos, MCP y skills de diseño. Se instala en proyectos nuevos y se sincroniza en los existentes.

## Contenido

| Carpeta | Qué es | Al instalar |
|---|---|---|
| `base/` | `core.md` (SDD/TDD, ramas, commits, seguridad) y `modulos/` (`ui`, `seguridad`, `devops`) | Se **genera** `.claude/stibios/base.md` según la configuración; se regenera en cada sync |
| `agents/` | Agentes genéricos. Núcleo: arquitecto, backend, documentacion, pr-reviewer. Por módulo: frontend (`ui`), seguridad, devops | Solo se copian los que faltan y los de módulos activos |
| `commands/` | `/ticket`, `/exportar`, `/spec`, `/plan`, `/tasks`, `/test` | Se sobrescriben en cada sync |
| `templates/` | `stibios.config.yml`, `AGENTS.md`, `CLAUDE.md`, `DESIGN.md` (solo con `ui`) | Solo si no existen |
| `mcp/` | `ui.mcp.json` (Playwright, módulo `ui`), `jira.mcp.json` y `linear.mcp.json` (según `tracker`) y `refero.mcp.json` (opcional, plan Pro) | Se fusiona con `.mcp.json` sin pisar |
| `scripts/` | `install.sh`, `sync-all.sh`, `doctor.sh`, `skills.sh`, `backlog.sh` (se copia a `.claude/stibios/`) | — |

## Requisitos

- Bash (en Windows, usa WSL), `git` y `jq` (para fusionar `.mcp.json`).
- Node.js (`npx`) para el MCP de Playwright y para `skills.sh`.
- [Claude Code](https://claude.com/claude-code). `AGENTS.md` es un formato que leen también otras herramientas, pero `agents/` y `commands/` son específicos de Claude Code.

## Instalación del kit

```bash
git clone --branch v0.1.0 https://github.com/Estivbi/stibios-kit.git   # versión fija; sin --branch, la última
export STIBIOS_KIT="$PWD/stibios-kit"   # añádelo a tu shell para reutilizarlo
```

### Con el instalador en Rust

[`stibios-init`](https://github.com/Estivbi/stibios-rust) es el instalador multiplataforma del kit. Localiza el kit (`--kit`, `STIBIOS_KIT` o una caché local clonada con `git`) y ejecuta estos mismos scripts:

```bash
cargo install --locked --git https://github.com/Estivbi/stibios-rust stibios-init
stibios-init new mi-proyecto --modulos ui,seguridad,devops   # proyecto nuevo + kit
stibios-init install ~/proyectos/mi-proyecto                 # proyecto existente
stibios-init doctor ~/proyectos/mi-proyecto                  # comprobar la instalación
```

## Configuración

Cada proyecto tiene un `stibios.config.yml` en la raíz. `install.sh` lo crea con valores por defecto y no lo vuelve a tocar.

```yaml
modulos: ui, seguridad, devops   # vacío = solo el núcleo
tracker: none                    # none | jira | github | linear
prefijo_ticket: TCK
ticket_inicial: 1                # primer número a usar
rama_principal: main
formato_rama: "{ticket}/{descripcion}"
firmas: prohibir                 # prohibir | permitir
quien_abre_pr: persona           # persona | agente
```

| Módulo | Añade |
|---|---|
| `ui` | Agente `frontend`, `DESIGN.md`, reglas de diseño y de tests de interfaz, MCP de Playwright |
| `seguridad` | Agente `seguridad` y su regla de revisión antes de la PR |
| `devops` | Agente `devops` y su regla de CI |

Tras editar la configuración, ejecuta `install.sh` otra vez: regenera `base.md` y copia los agentes de los módulos nuevos. Un proyecto sin interfaz: `install.sh . --modulos seguridad,devops`.

## Tickets y backlog (Jira, GitHub, Linear)

Los tickets se redactan primero en el repo, en `docs/backlog/<ID>.md`, con un formato independiente del tracker, y después se exportan si se quiere.

| Comando | Qué hace |
|---|---|
| `/ticket <idea>` | Propone épica e historias, espera confirmación y crea los archivos con criterios dado / cuando / entonces |
| `/exportar <ID… \| listos>` | Valida, **muestra una vista previa, espera aprobación** y crea los tickets en el tracker. Registra la clave y la URL en cada archivo |
| `/spec`, `/tasks` | Parten del ticket del backlog; `/tasks` guarda su checklist en `docs/specs/<ID>-tareas.md` |

Cada ticket es un Markdown con front-matter (`id`, `titulo`, `tipo`, `prioridad`, `estimacion`, `padre`, `dependencias`, `etiquetas`, `estado`, `externo`, `url`). Estados: `borrador` → `listo` → `exportado`.

| `tracker` | Cómo se exporta | Necesita |
|---|---|---|
| `none` | Solo archivos Markdown (o CSV) | — |
| `jira` | MCP de Atlassian, o CSV importable | `install.sh` añade el MCP a `.mcp.json`; la primera vez autoriza la conexión desde Claude Code (`/mcp`). `prefijo_ticket` = clave del proyecto Jira; si Jira ya tiene tickets, sube `ticket_inicial` para no chocar |
| `github` | Issues con la CLI `gh` | `gh auth login` |
| `linear` | MCP de Linear, o CSV | Igual que Jira |

Mapeo con Jira: `epica`→Epic, `historia`→Story, `tarea`→Task, `bug`→Bug, `subtarea`→Sub-task; `alta/media/baja`→High/Medium/Low. Sin MCP: `bash .claude/stibios/backlog.sh csv jira > jira.csv` y se importa desde Jira (revisa el mapeo de columnas). `backlog.sh validar` comprueba formato, padres, dependencias y criterios; `doctor.sh` lo ejecuta. Nada se crea fuera del repo sin tu aprobación.

## Proyecto nuevo

```bash
mkdir mi-proyecto && cd mi-proyecto && git init
"$STIBIOS_KIT/scripts/install.sh" .
"$STIBIOS_KIT/scripts/skills.sh"      # skills de diseño de skills.sh
# rellena AGENTS.md (stack, estructura) y DESIGN.md (tokens)
"$STIBIOS_KIT/scripts/doctor.sh" .      # comprueba la instalación
```

## Proyecto que ya existe

```bash
"$STIBIOS_KIT/scripts/install.sh" ~/proyectos/mi-proyecto
```

No pisa `AGENTS.md`, `CLAUDE.md` ni `DESIGN.md`. Añade los imports que falten a tu `CLAUDE.md` y fusiona `.mcp.json`. Revisa el diff y commitea como `chore(kit): incorporar base de Stibios`.

## Comprobar un proyecto

`scripts/doctor.sh [ruta]` verifica la configuración, los archivos y los imports, avisa de `{{...}}` sin rellenar, de una `base.md` desactualizada o editada a mano, y de un `.mcp.json` inválido. Sale con error si algo falla; `sync-all.sh` lo ejecuta por ti.

## Cambiar la forma de trabajar

1. Edita `base/core.md`, un módulo de `base/modulos/`, un agente o un comando en este repo y haz commit.
2. `scripts/sync-all.sh` lo propaga a todos los proyectos registrados en `projects.txt`.
3. En cada proyecto, revisa el diff y commitea (`chore(kit): actualizar base de Stibios`).

`install.sh` registra cada proyecto en `projects.txt` automáticamente. Ese archivo es local y está en `.gitignore`.

## Refero

- **Refero Styles** (refero.style): gratis para copiar un `DESIGN.md` de referencia al proyecto.
- **Skill `refero-design`**: `scripts/skills.sh --con-refero`. Funciona sin MCP.
- **Refero MCP**: requiere plan Pro. `install.sh <proyecto> --con-refero` añade la entrada a `.mcp.json`; define `REFERO_TOKEN` en tu entorno, nunca en git.

## Reglas del kit

- Lo específico de un proyecto vive en su `AGENTS.md`, nunca en el kit.
- Sin secretos en este repo.
- Los agentes del kit son genéricos; si un proyecto necesita uno distinto, se edita en el proyecto y `install.sh` ya no lo pisa (salvo `--force-agents`).
- Para elegir módulos, añadir agentes o comandos propios y saber qué se sobrescribe, mira [docs/PERSONALIZAR.md](docs/PERSONALIZAR.md).
- Las dependencias externas (MCP, skills) se fijan a una versión concreta cuando es posible.

## Versiones

El kit sigue [SemVer](https://semver.org/lang/es/) y cada versión es un tag (`vX.Y.Z`); los cambios están en el [CHANGELOG](CHANGELOG.md). Cada proyecto guarda la versión instalada en `.claude/stibios/.kit-version` y `doctor.sh` avisa si difiere de la del kit.

## Desarrollo

Detalles en [CONTRIBUTING.md](CONTRIBUTING.md).

```bash
npm install -g bats@1.13.0
shellcheck -x -P SCRIPTDIR scripts/*.sh
bats tests
```

La seguridad se reporta en privado (ver [SECURITY.md](SECURITY.md)). Este proyecto sigue un [código de conducta](CODE_OF_CONDUCT.md).

## Licencia

[MIT](LICENSE).
