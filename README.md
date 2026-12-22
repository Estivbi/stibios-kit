# stibios-kit

**Español** · [English](README.en.md)

[![CI](https://github.com/Estivbi/stibios-kit/actions/workflows/ci.yml/badge.svg)](https://github.com/Estivbi/stibios-kit/actions/workflows/ci.yml) [![Licencia: MIT](https://img.shields.io/badge/licencia-MIT-blue.svg)](LICENSE)

**Una forma de trabajar con agentes de IA que se instala en cualquier repositorio en un minuto.** Reglas comunes, flujo spec → test → código, un agente que lleva cada ticket entero con verificadores que lo revisan, y tickets trazables, todo en archivos de texto versionados en tu propio repo.

## Por qué

Cuando un equipo empieza a programar con IA, cada persona y cada proyecto acaba con sus propias instrucciones: un `CLAUDE.md` por aquí, unas reglas de Cursor por allá, nada revisado y nada igual. El resultado es código difícil de revisar y decisiones que no quedan escritas.

stibios-kit propone una base común y abierta:

- **Un contrato por proyecto** en `AGENTS.md`, el formato abierto que ya leen la mayoría de herramientas de IA para programar.
- **Pocos agentes, bien usados**: un solo agente lleva el ticket de principio a fin y unos verificadores lo revisan con contexto limpio. Sin cadenas de agentes que se pasan el trabajo (ver [Cómo usa los agentes](#cómo-usa-los-agentes)).
- **Un flujo con control humano**: primero la spec con criterios de aceptación, después los tests en rojo, después el código. Nada sale del repo (tickets, publicaciones) sin vista previa y aprobación.
- **Trazabilidad**: cada cambio parte de un ticket, va en su rama y su PR, y deja documentación y ADRs en `docs/`.
- **Todo en texto y en tu repo**: sin servicio propio, sin cuenta, sin telemetría. Lo que instala se revisa en un diff.
- **Mantenible a escala**: cambias la forma de trabajar una vez en el kit y la propagas a todos tus proyectos con un comando.

## Inicio rápido

Requisitos: bash (en Windows, WSL), `git` y `jq`.

```bash
git clone --branch v0.4.0 https://github.com/Estivbi/stibios-kit.git ~/stibios-kit
cd tu-proyecto
~/stibios-kit/scripts/install.sh . --modulos seguridad   # añade ui y devops si los necesitas
~/stibios-kit/scripts/doctor.sh .                        # comprueba la instalación
```

Si usas Claude Code, abre `claude` una vez en la carpeta del proyecto y acepta la confianza (no vale la de una carpeta superior). Sin ese paso, Claude Code no carga el hook de solo lectura de los verificadores ni avisa de ello (tampoco con `claude -p` en una carpeta nueva ni en CI). `doctor.sh` te avisa si no consta que la hayas aceptado.

Resultado en tu proyecto:

```
stibios.config.yml              # tu configuración (módulos, tracker, ramas, política de firmas)
AGENTS.md                       # el contrato del proyecto, para todas las herramientas: rellena stack, estructura y comandos
CLAUDE.md                       # Claude Code: importa AGENTS.md y la base
.agents/rules/stibios-base.md   # reglas comunes generadas por el kit (no se edita a mano)
.agents/skills/                 # skills del flujo y verificadores (Codex, Antigravity y otras)
.agents/stibios/                # herramientas del backlog y versión del kit instalada
.claude/skills/                 # skills del flujo para Claude Code
.claude/agents/                 # subagentes de Claude Code: pr-reviewer (+ seguridad con su módulo)
.claude/hooks/solo-lectura.sh   # hook que impide escribir a los verificadores (Claude Code)
```

Skills del flujo: `ticket`, `exportar`, `spec`, `planificar`, `tareas`, `test` y `documentar`. En Claude Code se invocan con `/spec`, en Codex con `$spec` y en Antigravity con `/spec`.

Después rellena los `{{...}}` de `AGENTS.md` y pide a tu herramienta de IA tu primer ticket. Revisa el diff y haz commit. Fuera de tu proyecto, el kit solo anota su ruta en `projects.txt` (local, dentro del propio kit) para poder sincronizarlo después.

## Compatibilidad

El kit tiene una sola fuente, neutra, y adaptadores finos para cada herramienta: `AGENTS.md` (el [formato abierto](https://agents.md) que leen casi todas), la base en `.agents/rules/` y las skills en el [formato abierto Agent Skills](https://agentskills.io) (`SKILL.md`).

| Herramienta | Contrato y reglas | Skills del flujo | Verificadores | Cómo lo lee |
|---|---|---|---|---|
| Claude Code | Sí | Sí (`/spec`) | Subagentes | `CLAUDE.md` importa `AGENTS.md` y la base; skills en `.claude/skills/`, subagentes en `.claude/agents/` |
| Codex (OpenAI, también en la app de ChatGPT) | Sí | Sí (`$spec`) | Skills | Lee `AGENTS.md`, que manda leer la base; skills en `.agents/skills/` |
| Antigravity (Google) | Sí | Sí (`/spec`) | Skills | Lee `AGENTS.md` y carga la base como regla siempre activa; skills en `.agents/skills/` |
| Cursor, GitHub Copilot y otras que leen `AGENTS.md` | Sí | Según la herramienta | Según la herramienta | `AGENTS.md` remite a la base y a las skills; si la herramienta no carga skills, el agente abre el `SKILL.md` |

Los servidores MCP (`.mcp.json`) se configuran para Claude Code; en Codex y Antigravity se añaden en su propia configuración. Los scripts (`install.sh`, `doctor.sh`, `backlog.sh`) no dependen de ninguna herramienta de IA.

## Cómo usa los agentes

El kit sigue la [guía de Anthropic sobre sistemas multiagente](https://claude.com/blog/building-multi-agent-systems-when-and-how-to-use-them): repartir un mismo trabajo por puestos (uno diseña, otro programa, otro prueba, otro revisa) gasta de 3 a 10 veces más tokens y pierde contexto en cada traspaso. Por eso:

- **Un solo agente lleva el ticket entero**: spec, tests, código y documentación. Quien escribe una función escribe sus tests.
- **Verificadores con contexto limpio**: `pr-reviewer` (siempre) y `seguridad` (con su módulo) revisan la rama contra criterios concretos, ejecutan la suite completa y solo informan. En Claude Code no tienen `Write` ni `Edit`, y un hook `PreToolUse` (`.claude/hooks/solo-lectura.sh`, declarado en su front-matter) bloquea los comandos de `Bash` que escriben: redirecciones, `rm`, `sed -i`, `git commit`, `gh pr create`... Una instrucción en el prompt no garantiza nada; el hook sí lo impone.
- **Agentes por área opcionales**: `backend`, `frontend` y `devops` solo se instalan con `agentes_por_area: si`, para trabajar en paralelo partes independientes con el contrato ya fijado. Cada uno trabaja en su propio worktree de git (`isolation: worktree`) para no pisar a los demás.

### ¿Por qué no un agente por rol?

Es habitual montar un equipo fijo de subagentes (orquestador, implementador, tester, revisor). El kit no lo hace a propósito:

- **El orquestador es tu sesión principal.** No hace falta un agente aparte para repartir: el agente principal lleva el ticket y lanza los verificadores cuando toca.
- **No hay tester aparte.** Separar quien escribe los tests de quien escribe el código obliga a pasar todo el contexto de un agente a otro, y en cada traspaso se pierde algo. El orden "tests primero" lo garantiza la skill `test` (tests en rojo desde los criterios de la spec, commit `test(...)` antes que el código) y lo comprueba `pr-reviewer`.
- **El revisor sí va aparte**, porque es el único rol que gana con no saber nada: juzga el resultado contra la spec, no las intenciones de quien lo hizo.
- **Imponer, no pedir.** Lo que no se puede romper (que un verificador no escriba) se fuerza con hooks y herramientas permitidas, no solo con texto en el prompt. Los hooks de un subagente de proyecto solo se ejecutan después de aceptar la confianza en la carpeta del proyecto en Claude Code; si no, se ignoran sin aviso, así que en CI o con `claude -p` en una carpeta nueva el hook no protege.

Los hooks y el front-matter de subagentes son de Claude Code. En Codex y Antigravity los verificadores son skills y la regla de solo lectura está en su texto.

La base generada incluye una sección "Cuándo usar subagentes" con los casos en que compensan. Si vienes de la `v0.1.0`, mira el [CHANGELOG](CHANGELOG.md).

## Para empresas

El kit no envía datos a ningún sitio, no necesita cuentas y se puede usar desde un fork interno fijado a un tag. Qué hace exactamente, qué conexiones externas puede configurar y cómo encaja con ISO/IEC 27001 o el ENS está en [docs/EMPRESAS.md](docs/EMPRESAS.md). El kit **no es una certificación**: ayuda a dejar evidencias de un desarrollo controlado.


## Contenido

| Carpeta | Qué es | Al instalar |
|---|---|---|
| `base/` | `core.md` (SDD/TDD, ramas, commits, seguridad) y `modulos/` (`ui`, `seguridad`, `devops`) | Se **genera** `.agents/rules/stibios-base.md` según la configuración; se regenera en cada sync |
| `agents/` | Verificadores: `pr-reviewer` (núcleo) y `seguridad` (módulo). Por área, opcionales: `backend`, `frontend` (`ui`), `devops` | Subagentes de Claude Code: solo se copian los que faltan. Los verificadores se generan también como skill en `.agents/skills/` |
| `hooks/` | `solo-lectura.sh`, hook de solo lectura de los verificadores | Se copia siempre a `.claude/hooks/` (lo gestiona el kit) |
| `skills/` | `ticket`, `exportar`, `spec`, `planificar`, `tareas`, `test`, `documentar` | Se copian a `.agents/skills/` y `.claude/skills/` y se sobrescriben en cada sync |
| `templates/` | `stibios.config.yml`, `AGENTS.md`, `CLAUDE.md`, `DESIGN.md` (solo con `ui`) | Solo si no existen |
| `mcp/` | `ui.mcp.json` (Playwright, módulo `ui`), `jira.mcp.json` y `linear.mcp.json` (según `tracker`) y `refero.mcp.json` (opcional, plan Pro) | Se fusiona con `.mcp.json` sin pisar |
| `scripts/` | `install.sh`, `sync-all.sh`, `doctor.sh`, `skills.sh`, `backlog.sh` (se copia a `.agents/stibios/`) | — |

## Requisitos

- Bash (en Windows, usa WSL), `git` y `jq` (para fusionar `.mcp.json`).
- Node.js (`npx`) para el MCP de Playwright y para `skills.sh`.
- Una herramienta de IA para programar: [Claude Code](https://claude.com/claude-code), [Codex](https://developers.openai.com/codex), [Antigravity](https://antigravity.google) u otra que lea `AGENTS.md` (ver [Compatibilidad](#compatibilidad)).

## Instalación del kit (detalle)

```bash
git clone --branch v0.4.0 https://github.com/Estivbi/stibios-kit.git   # versión fija; sin --branch, la última
export STIBIOS_KIT="$PWD/stibios-kit"   # añádelo a tu shell para reutilizarlo
```

### Con el instalador en Rust

[`stibios-init`](https://github.com/Estivbi/stibios-rust) es el instalador multiplataforma del kit. Localiza el kit (`--kit`, `STIBIOS_KIT` o una caché local clonada con `git`) y ejecuta estos mismos scripts. Por defecto descarga la versión del kit con la que se probó (ver [Versiones](#versiones)).

Descarga el binario de tu sistema desde las [releases de stibios-rust](https://github.com/Estivbi/stibios-rust/releases) (Linux, macOS y Windows, con su `.sha256`) o instálalo con Cargo:

```bash
cargo install --locked --git https://github.com/Estivbi/stibios-rust --tag v0.5.0 stibios-init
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
agentes_por_area: no             # no | si (backend, frontend, devops para trabajo en paralelo)
```

| Módulo | Añade |
|---|---|
| `ui` | `DESIGN.md`, reglas de diseño y de tests de interfaz, MCP de Playwright (y el agente `frontend` con `agentes_por_area: si`) |
| `seguridad` | Verificador `seguridad` y su regla de revisión antes de la PR |
| `devops` | Reglas de CI e infraestructura (y el agente `devops` con `agentes_por_area: si`) |

Tras editar la configuración, ejecuta `install.sh` otra vez: regenera `base.md` y copia los agentes que falten. Un proyecto sin interfaz: `install.sh . --modulos seguridad,devops`.

## Tickets y backlog (Jira, GitHub, Linear)

Los tickets se redactan primero en el repo, en `docs/backlog/<ID>.md`, con un formato independiente del tracker, y después se exportan si se quiere.

| Skill | Qué hace |
|---|---|
| `ticket <idea>` | Propone épica e historias, espera confirmación y crea los archivos con criterios dado / cuando / entonces |
| `exportar <ID… \| listos>` | Valida, **muestra una vista previa, espera aprobación** y crea los tickets en el tracker. Registra la clave y la URL en cada archivo. Solo se usa si la pides |
| `spec`, `tareas` | Parten del ticket del backlog; `tareas` guarda su checklist en `docs/specs/<ID>-tareas.md` |

Cada ticket es un Markdown con front-matter (`id`, `titulo`, `tipo`, `prioridad`, `estimacion`, `padre`, `dependencias`, `etiquetas`, `estado`, `externo`, `url`). Estados: `borrador` → `listo` → `exportado`.

| `tracker` | Cómo se exporta | Necesita |
|---|---|---|
| `none` | Solo archivos Markdown (o CSV) | — |
| `jira` | MCP de Atlassian, o CSV importable | `install.sh` añade el MCP a `.mcp.json`; la primera vez autoriza la conexión desde Claude Code (`/mcp`). `prefijo_ticket` = clave del proyecto Jira; si Jira ya tiene tickets, sube `ticket_inicial` para no chocar |
| `github` | Issues con la CLI `gh` | `gh auth login` |
| `linear` | MCP de Linear, o CSV | Igual que Jira |

Mapeo con Jira: `epica`→Epic, `historia`→Story, `tarea`→Task, `bug`→Bug, `subtarea`→Sub-task; `alta/media/baja`→High/Medium/Low. Sin MCP: `bash .agents/stibios/backlog.sh csv jira > jira.csv` y se importa desde Jira (revisa el mapeo de columnas). `backlog.sh validar` comprueba formato, padres, dependencias y criterios; `doctor.sh` lo ejecuta. Nada se crea fuera del repo sin tu aprobación.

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

1. Edita `base/core.md`, un módulo de `base/modulos/`, un agente o una skill en este repo y haz commit.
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
- Para elegir módulos, añadir agentes o skills propias y saber qué se sobrescribe, mira [docs/PERSONALIZAR.md](docs/PERSONALIZAR.md).
- Las dependencias externas (MCP, skills) se fijan a una versión concreta cuando es posible.

## Versiones

El kit sigue [SemVer](https://semver.org/lang/es/) y cada versión es un tag (`vX.Y.Z`); los cambios están en el [CHANGELOG](CHANGELOG.md). Cada proyecto guarda la versión instalada en `.agents/stibios/.kit-version` y `doctor.sh` avisa si difiere de la del kit.

Mientras el kit esté en `0.x`, una versión menor (`0.2.0`) puede traer cambios incompatibles, siempre explicados en el CHANGELOG; las versiones de parche (`0.1.1`) solo corrigen errores. Se da soporte a la última versión publicada: los arreglos no se llevan a versiones anteriores. Para un uso estable, fija un tag (`git clone --branch vX.Y.Z`) en lugar de `main`.

| stibios-kit | stibios-init | Notas |
|---|---|---|
| `v0.4.0` | `v0.5.0` | Verificadores de solo lectura con hook en Claude Code. Versión que `stibios-init v0.5.0` descarga por defecto. Con `stibios-init v0.4.0` se puede usar con `--kit-ref v0.4.0` (avisa de la versión, pero funciona) |
| `v0.3.0` | `v0.4.0` | Claude Code, Codex y Antigravity. Versión que `stibios-init v0.4.0` descarga por defecto. Con `stibios-init v0.3.0` se puede usar con `--kit-ref v0.3.0` |
| `v0.2.0` | `v0.3.0` | Un agente por ticket y verificadores. Versión que `stibios-init v0.3.0` descarga por defecto. Con `--kit` o `STIBIOS_KIT` avisa si usas otra versión |
| `v0.1.0` | `v0.2.0` | Versión que `stibios-init v0.2.0` descarga por defecto. Con `stibios-init v0.3.0` se puede usar con `--kit-ref v0.1.0` |

El kit funciona por sí solo: no depende de `stibios-init` ni de otros repositorios.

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
