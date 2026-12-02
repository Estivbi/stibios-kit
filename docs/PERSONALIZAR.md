# Personalizar el kit para tu proyecto

**Español** · [English](CUSTOMIZE.md)

El kit no instala todo a ciegas: eliges qué módulos quieres y puedes añadir agentes o comandos propios. Esta guía explica qué manda el kit, qué manda tu proyecto y cómo extenderlo.

## Qué se instala y qué se respeta

| Elemento | Quién lo gestiona | Al volver a ejecutar `install.sh` o `sync-all.sh` |
|---|---|---|
| `stibios.config.yml` | Tu proyecto | Nunca se toca |
| `AGENTS.md`, `CLAUDE.md`, `DESIGN.md` | Tu proyecto | Nunca se sobrescriben (a `CLAUDE.md` solo se le añaden los imports que falten) |
| `.claude/stibios/base.md` | El kit | Se **regenera** desde el núcleo y los módulos activos. No lo edites |
| `.claude/commands/` del kit (`/ticket`, `/spec`, ...) | El kit | Se **sobrescriben** |
| `.claude/agents/` del kit | Tu proyecto, tras copiarse | Solo se copian los que faltan; si los editas, se respetan |
| Agentes y comandos con otro nombre | Tu proyecto | Nunca se tocan |
| `.mcp.json` | Los dos | Se fusiona; lo que ya tenías manda sobre el kit |

## 1. Elegir módulos

En `stibios.config.yml`:

```yaml
modulos: seguridad, devops   # sin 'ui': no habrá agente frontend, DESIGN.md ni Playwright
```

Un proyecto nuevo se puede crear ya con módulos concretos: `install.sh <ruta> --modulos seguridad` o `stibios-init new mi-app --modulos seguridad`. En un proyecto existente, edita la línea `modulos:` y ejecuta `install.sh` otra vez: regenera `base.md` y copia los agentes de los módulos nuevos.

Al **quitar** un módulo, el kit no borra nada: su agente se queda en `.claude/agents/` y `doctor.sh` avisa de que sobra. Bórralo a mano si no lo quieres.

El **núcleo** (`arquitecto`, `backend`, `documentacion`, `pr-reviewer`) siempre se instala. Si borras uno, `doctor.sh` da error y el siguiente `install.sh` lo vuelve a crear. Si tu proyecto no lo necesita, ignóralo: no estorba, pero no se puede desactivar.

## 2. Añadir un agente propio

Crea `.claude/agents/<nombre>.md` en tu proyecto. Es un Markdown con una cabecera como la de los agentes del kit:

```markdown
---
name: datos
description: Modela datos y escribe consultas. Úsalo para esquemas, migraciones y análisis.
tools: Read, Grep, Glob, Write, Edit, Bash
---

Eres el agente de datos. Reglas comunes: `AGENTS.md` y `.claude/stibios/base.md`; si chocan con este prompt, mandan ellas.

**Eres dueño de** `db/`.
```

- `name` coincide con el nombre del archivo; `description` es lo que Claude Code lee para decidir cuándo usarlo; `tools` limita lo que puede hacer (un agente que solo informa lleva `Read, Grep, Glob`).
- Añade una fila en la tabla "Equipo de agentes" de tu `AGENTS.md` con su rol, de qué es dueño y si puede escribir.
- El kit no toca este archivo y `doctor.sh` no lo trata como error.

Para adaptar uno de los agentes del kit, edítalo en `.claude/agents/`. `install.sh` no lo pisará. Con `--force-agents` se sobrescriben **todos** los agentes del kit con su versión original (los tuyos con otro nombre no se tocan), así que haz commit antes.

## 3. Añadir comandos propios

Crea `.claude/commands/<nombre>.md`. Si el nombre no coincide con uno del kit, se conserva. No edites los del kit (`/ticket`, `/exportar`, `/spec`, `/plan`, `/tasks`, `/test`): la siguiente sincronización los sobrescribe. Para cambiarlos para todos tus proyectos, edítalos en el repo del kit.

## 4. Reglas propias del proyecto

Lo específico de un proyecto va en su `AGENTS.md` (stack, estructura, convenciones). Si algo choca con `base.md`, manda `AGENTS.md`. No edites `base.md` a mano: `doctor.sh` avisa de que está modificado y el siguiente `install.sh` lo pierde.

## 5. Cambiar el kit para todos los proyectos

Edita `base/core.md`, un módulo de `base/modulos/`, un agente o un comando en el repo del kit y ejecuta `scripts/sync-all.sh`.

## Qué no se puede (todavía)

- **Módulos propios.** Los módulos válidos son `ui`, `seguridad` y `devops`; para crear otro hay que tocar `scripts/lib.sh` (`MODULOS_VALIDOS`, `agentes_de_modulo`) y añadir `base/modulos/<nombre>.md` y su agente en el kit.
- **Desactivar agentes del núcleo.**

Si necesitas alguno, abre una issue o una PR (ver [CONTRIBUTING.md](../CONTRIBUTING.md)).
