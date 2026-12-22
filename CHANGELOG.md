# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y [SemVer](https://semver.org/lang/es/).

## [Sin publicar]

### Cambiado
- README: la tabla de versiones recoge `stibios-init v0.5.0`, que descarga por defecto el kit `v0.4.0`, y la instalación con Cargo usa `--tag v0.5.0`.

## [0.4.0] - 2026-12-21

### Añadido
- Hook `PreToolUse` de solo lectura para los verificadores en Claude Code: `pr-reviewer` y `seguridad` lo declaran en su front-matter y el kit instala (y actualiza siempre) `.claude/hooks/solo-lectura.sh`. Bloquea con código 2 los comandos de `Bash` que escriben (redirecciones, `rm`, `sed -i`, `git commit`/`push`, `gh pr create`, `gh api -X POST`, instalar dependencias...) y deja pasar tests, linter y lecturas. Hasta ahora la regla "no modificas archivos" solo estaba en el prompt.
- Los agentes por área (`backend`, `frontend`, `devops`) trabajan en un worktree propio (`isolation: worktree`).
- Todos los agentes llevan `model: inherit` y un `color` para distinguirlos en Claude Code.
- `doctor.sh` comprueba el hook (falta, desactualizado o sin permiso de ejecución) y avisa si un verificador no lo declara. Los agentes ya instalados no se sobrescriben: para recibir el hook, `scripts/install.sh <proyecto> --force-agents` (si no los has personalizado).
- README: sección "¿Por qué no un agente por rol?".
- `doctor.sh` comprueba en `~/.claude.json` (o `$CLAUDE_CONFIG_DIR`) si aceptaste la confianza en la carpeta exacta del proyecto, y avisa si no consta (la de una carpeta superior no basta): probado con Claude Code 2.1.352, sin confianza los hooks del front-matter de los subagentes se ignoran sin avisar. El inicio rápido del README explica que hay que abrir `claude` una vez y aceptarla.

### Cambiado
- `devops` ya no da por suyos todos los hooks de `.claude/hooks/`: `solo-lectura.sh` lo gestiona el kit.
- La CI pasa `shellcheck` también a `hooks/*.sh`.
- README: la tabla de versiones recoge `stibios-init v0.4.0`, que descarga por defecto el kit `v0.3.0`, y la instalación con Cargo usa `--tag v0.4.0`.

### Corregido
- CHANGELOG: enlace de comparación de la `v0.3.0`; "Sin publicar" compara desde la `v0.3.0`.

## [0.3.0] - 2026-12-17

El kit deja de ser solo para Claude Code: una fuente común y neutra que leen Claude Code, Codex (OpenAI) y Antigravity (Google), con adaptadores finos para cada una. Sigue la documentación oficial vigente de las tres herramientas y los formatos abiertos [AGENTS.md](https://agents.md) y [Agent Skills](https://agentskills.io).

### Cambiado (incompatible)
- La base generada pasa de `.claude/stibios/base.md` a `.agents/rules/stibios-base.md`, con la cabecera `trigger: always_on` para que Antigravity la cargue como regla. Claude Code la importa desde `CLAUDE.md` y `AGENTS.md` remite a ella (Codex no sigue imports).
- Las herramientas del backlog y la versión instalada pasan de `.claude/stibios/` a `.agents/stibios/` (`bash .agents/stibios/backlog.sh ...`).
- Los comandos de `.claude/commands/` pasan a ser skills (`SKILL.md`) en `.agents/skills/` (Codex, Antigravity) y `.claude/skills/` (Claude Code), como recomienda la documentación de Claude Code.
- `/plan` y `/tasks` se llaman ahora `planificar` y `tareas`: los nombres anteriores chocaban con comandos que ya trae Claude Code.
- `templates/AGENTS.md` y `templates/CLAUDE.md` apuntan a las rutas nuevas y a las skills. Los archivos ya creados no se tocan, salvo la ruta de la base (ver "Migrar desde 0.2.0").

### Corregido
- Los comandos usaban `$1` para el ticket, pero en Claude Code `$1` es el segundo argumento (`$0` es el primero), así que `/spec TCK-1` no recibía el ticket. Las skills piden el ticket en prosa y valen para cualquier herramienta.

### Añadido
- Los verificadores `pr-reviewer` y `seguridad` también se instalan como skills en `.agents/skills/`, para herramientas sin subagentes de proyecto: se ejecutan en un subagente o en una conversación nueva. En Claude Code siguen siendo subagentes.
- `exportar` no se lanza sola: `disable-model-invocation` en Claude Code y `agents/openai.yaml` con `allow_implicit_invocation: false` en Codex.
- `doctor.sh` comprueba las skills en las dos carpetas, que `AGENTS.md` mencione la base y avisa de la estructura y los comandos de la v0.2.0.
- README: tabla de compatibilidad por herramienta (Claude Code, Codex, Antigravity y otras que leen `AGENTS.md`).
- README: la tabla de versiones incluye el kit `v0.3.0` (con `stibios-init v0.3.0 --kit-ref v0.3.0`) y el inicio rápido clona `v0.3.0`.
- README: la tabla de versiones recoge `stibios-init v0.3.0`, que descarga por defecto el kit `v0.2.0`, y la instalación con Cargo usa `--tag v0.3.0`.

### Migrar desde 0.2.0
1. Ejecuta `install.sh` (o `sync-all.sh`) con la nueva versión. Borra lo que el kit generaba en `.claude/stibios/` y sus siete comandos de `.claude/commands/` (tus comandos con otro nombre no se tocan), crea `.agents/` y `.claude/skills/`, y cambia la ruta de la base en `CLAUDE.md` y `AGENTS.md`.
2. Ejecuta `doctor.sh` y revisa el diff. `install.sh` cambia la lista de comandos que traía la plantilla de `CLAUDE.md` en la v0.2.0; si tu `CLAUDE.md` o tu `AGENTS.md` mencionan `/plan` o `/tasks` en otro sitio, `doctor.sh` avisa: cámbialos por `/planificar` y `/tareas`.
3. Commitea `.agents/` y `.claude/skills/`.

## [0.2.0] - 2026-12-11

Un agente por ticket y verificadores, siguiendo la [guía de Anthropic sobre sistemas multiagente](https://claude.com/blog/building-multi-agent-systems-when-and-how-to-use-them). Repartir un mismo trabajo por puestos gasta de 3 a 10 veces más tokens y pierde contexto en cada traspaso.

### Cambiado (incompatible)
- El flujo de la base ya no reparte el ticket entre agentes: un solo agente hace spec, tests, código y documentación, y los verificadores revisan antes de la PR. Desaparece la regla "cada agente toca solo sus carpetas".
- El núcleo instala solo el verificador `pr-reviewer`. Los agentes `backend`, `frontend` y `devops` pasan a ser agentes por área opcionales (`agentes_por_area: si`), para trabajo en paralelo con el contrato ya fijado.
- `/spec` lo escribe el agente principal (antes, el agente `arquitecto`) y `/plan` y `/tasks` ya no asignan un agente a cada parte.
- `templates/AGENTS.md`: la tabla "Equipo de agentes" pasa a "Agentes" (tipo, cuándo se usa, si escribe). Los `AGENTS.md` ya creados no se tocan.

### Añadido
- Sección "Cuándo usar subagentes" en la base: verificar, contexto que se ensucia, trabajo en paralelo independiente y herramientas muy distintas.
- Comando `/documentar` (antes, el agente `documentacion`).
- Clave `agentes_por_area` (`no` | `si`) en `stibios.config.yml`.
- `doctor.sh` avisa de los agentes retirados (`arquitecto`, `documentacion`) y de los agentes por área que sobran; no son errores.
- Las reglas de backend, frontend y devops que vivían en sus agentes pasan a la base y a los módulos, para que las aplique el agente principal.
- `docs/EMPRESAS.md` y `docs/ENTERPRISE.md`: qué escribe el kit, qué conexiones externas puede configurar, cómo encaja con ISO/IEC 27001 y el ENS (sin ser una certificación) y recomendaciones para adoptarlo.
- El README (en español y en inglés) empieza explicando el problema que resuelve, un inicio rápido con el resultado esperado, una tabla de compatibilidad con otras herramientas de IA, la política de versiones y soporte, y la compatibilidad con `stibios-init`.

### Mejorado
- `pr-reviewer` y `seguridad` son verificadores más estrictos: llegan con contexto limpio, deben ejecutar la suite completa antes de aprobar, buscan casos negativos y dicen qué comandos ejecutaron. `seguridad` puede usar `Bash` para leer el historial.

### Eliminado
- Agentes `arquitecto` y `documentacion`.

### Migrar desde 0.1.0
1. Ejecuta `install.sh` (o `sync-all.sh`) con la nueva versión: regenera `base.md` y los comandos. No borra agentes.
2. Ejecuta `doctor.sh` y borra los agentes que marque como retirados o sobrantes, o pon `agentes_por_area: si` si quieres conservar `backend`, `frontend` y `devops`.
3. Si quieres, actualiza la tabla de agentes de tu `AGENTS.md` copiando la de `templates/AGENTS.md`.

## [0.1.0] - 2026-12-04

Primera versión pública.

### Añadido
- Flujo SDD/TDD común: `base/core.md`, 7 agentes genéricos y comandos `/spec`, `/plan`, `/tasks` y `/test`.
- `stibios.config.yml` por proyecto: módulos, tracker, prefijo y número inicial de ticket, rama principal, formato de rama, política de firmas y quién abre la PR.
- Módulos opcionales `ui`, `seguridad` y `devops`: `base.md` se genera desde el núcleo y los módulos activos, y solo se instalan sus agentes, plantillas y MCP.
- `scripts/doctor.sh`: comprueba configuración, archivos, imports, placeholders, `base.md` al día, `.mcp.json`, backlog y versión.
- Backlog de tickets en `docs/backlog/` con `/ticket` y `/exportar`: exportación a Jira (MCP de Atlassian), GitHub (`gh`) y Linear (MCP), o CSV importable, siempre con vista previa y aprobación.
- Licencia MIT, tests con `bats` (61), `shellcheck` y CI en GitHub Actions (Linux, macOS y bash 3.2).
- Documentos de comunidad: `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, plantillas de issues y de PR.
- Guía para personalizar el kit (`docs/PERSONALIZAR.md`): módulos, agentes y comandos propios, y qué se sobrescribe al sincronizar.
- Documentación en inglés: `README.en.md`, `docs/CUSTOMIZE.md` y resúmenes en inglés en `CONTRIBUTING.md` y `SECURITY.md`.
- Instrucciones para instalar el kit con [`stibios-init`](https://github.com/Estivbi/stibios-rust).
- `CODEOWNERS` y `.gitattributes` (finales de línea LF para los scripts).

### Cambiado
- La fusión de `.mcp.json` es correcta y estable: lo que ya existe en el proyecto manda y el archivo no se reescribe si no cambia.
- `@playwright/mcp` fijado a `0.0.85`.
- `sync-all.sh` ejecuta `doctor` por proyecto y continúa si uno falla.

### Eliminado
- Referencias a personas y proyectos concretos en las reglas y los agentes.

[Sin publicar]: https://github.com/Estivbi/stibios-kit/compare/v0.4.0...HEAD
[0.4.0]: https://github.com/Estivbi/stibios-kit/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/Estivbi/stibios-kit/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/Estivbi/stibios-kit/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/Estivbi/stibios-kit/releases/tag/v0.1.0
