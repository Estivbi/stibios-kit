# Personalizar el kit para tu proyecto

**Español** · [English](CUSTOMIZE.md)

El kit no instala todo a ciegas: eliges qué módulos quieres y puedes añadir agentes o skills propias. Esta guía explica qué manda el kit, qué manda tu proyecto y cómo extenderlo.

## Qué se instala y qué se respeta

| Elemento | Quién lo gestiona | Al volver a ejecutar `install.sh` o `sync-all.sh` |
|---|---|---|
| `stibios.config.yml` | Tu proyecto | Nunca se toca |
| `AGENTS.md`, `CLAUDE.md`, `DESIGN.md` | Tu proyecto | Nunca se sobrescriben (a `CLAUDE.md` solo se le añaden los imports que falten) |
| `.agents/rules/stibios-base.md` | El kit | Se **regenera** desde el núcleo y los módulos activos. No lo edites |
| Skills del kit en `.agents/skills/` y `.claude/skills/` (`ticket`, `spec`, ...) | El kit | Se **sobrescriben** |
| Skills de los verificadores en `.agents/skills/` (`pr-reviewer`, `seguridad`) | El kit | Se **regeneran** desde `agents/` del kit |
| `.agents/stibios/` | El kit | Se **sobrescribe** |
| `.claude/agents/` del kit | Tu proyecto, tras copiarse | Solo se copian los que faltan; si los editas, se respetan |
| Agentes, skills y reglas con otro nombre | Tu proyecto | Nunca se tocan |
| `.mcp.json` | Los dos | Se fusiona; lo que ya tenías manda sobre el kit |

## 1. Elegir módulos

En `stibios.config.yml`:

```yaml
modulos: seguridad, devops   # sin 'ui': no habrá agente frontend, DESIGN.md ni Playwright
```

Un proyecto nuevo se puede crear ya con módulos concretos: `install.sh <ruta> --modulos seguridad` o `stibios-init new mi-app --modulos seguridad`. En un proyecto existente, edita la línea `modulos:` y ejecuta `install.sh` otra vez: regenera la base y copia los agentes de los módulos nuevos.

Al **quitar** un módulo, el kit no borra tu subagente: se queda en `.claude/agents/` y `doctor.sh` avisa de que sobra. Bórralo a mano si no lo quieres. La skill del verificador en `.agents/skills/` sí se quita, porque la genera el kit.

El **núcleo** es solo el verificador `pr-reviewer`, que siempre se instala. Si lo borras, `doctor.sh` da error y el siguiente `install.sh` lo vuelve a crear. El resto del trabajo lo hace el agente principal (ver "Cuándo usar subagentes" en la base).

Los **agentes por área** (`backend`, `frontend` con `ui`, `devops` con `devops`) solo se instalan con `agentes_por_area: si` en `stibios.config.yml`. Actívalo si vas a trabajar en paralelo partes independientes con el contrato ya fijado en la spec.

**Si vienes de la v0.1.0**: el kit ya no instala `arquitecto` ni `documentacion` (ahora son las skills `spec` y `documentar`, que ejecuta el agente principal). `install.sh` no borra nada de tu proyecto; `doctor.sh` avisa de los agentes que sobran para que los borres cuando quieras.

## 2. Añadir un agente propio

Crea `.claude/agents/<nombre>.md` en tu proyecto. Es un Markdown con una cabecera como la de los agentes del kit:

```markdown
---
name: datos
description: Modela datos y escribe consultas. Úsalo para esquemas, migraciones y análisis.
tools: Read, Grep, Glob, Write, Edit, Bash
---

Eres el agente de datos. Reglas comunes: `AGENTS.md` y `.agents/rules/stibios-base.md`; si chocan con este prompt, mandan ellas.

**Eres dueño de** `db/`.
```

- `name` coincide con el nombre del archivo; `description` es lo que Claude Code lee para decidir cuándo usarlo; `tools` limita lo que puede hacer (un agente que solo informa lleva `Read, Grep, Glob`).
- Añade una fila en la tabla "Agentes" de tu `AGENTS.md` con su tipo, cuándo se usa y si puede escribir. Antes de crearlo, comprueba que encaja en "Cuándo usar subagentes": un agente que solo hace una fase de un trabajo que hace otro (diseñar, probar, documentar) suele salir más caro que dejarlo en el agente principal.
- El kit no toca este archivo y `doctor.sh` no lo trata como error.

Para adaptar uno de los agentes del kit, edítalo en `.claude/agents/`. `install.sh` no lo pisará. Con `--force-agents` se sobrescriben **todos** los agentes del kit con su versión original (los tuyos con otro nombre no se tocan), así que haz commit antes.

Los subagentes de proyecto son de Claude Code. Para que otra herramienta use tu agente, crea también una skill con el mismo prompt en `.agents/skills/<nombre>/SKILL.md`.

## 3. Añadir skills propias

Una skill es una carpeta con un `SKILL.md` (cabecera con `name` igual a la carpeta y `description` que dice cuándo usarla). Para que la usen todas las herramientas, ponla en `.agents/skills/<nombre>/` (Codex, Antigravity) y en `.claude/skills/<nombre>/` (Claude Code). Si el nombre no coincide con una del kit, se conserva. No edites las del kit (`ticket`, `exportar`, `spec`, `planificar`, `tareas`, `test`, `documentar`): la siguiente sincronización las sobrescribe. Para cambiarlas para todos tus proyectos, edítalas en el repo del kit.

En Claude Code los comandos de `.claude/commands/` siguen funcionando, pero la documentación oficial recomienda skills.

## 4. Reglas propias del proyecto

Lo específico de un proyecto va en su `AGENTS.md` (stack, estructura, convenciones). Si algo choca con la base, manda `AGENTS.md`. No edites `.agents/rules/stibios-base.md` a mano: `doctor.sh` avisa de que está modificada y el siguiente `install.sh` lo pierde. Para reglas propias de una herramienta, añade archivos con otro nombre (por ejemplo, en Antigravity, `.agents/rules/<nombre>.md`).

## 5. Cambiar el kit para todos los proyectos

Edita `base/core.md`, un módulo de `base/modulos/`, un agente o una skill en el repo del kit y ejecuta `scripts/sync-all.sh`.

## Qué no se puede (todavía)

- **Módulos propios.** Los módulos válidos son `ui`, `seguridad` y `devops`; para crear otro hay que tocar `scripts/lib.sh` (`MODULOS_VALIDOS`, `agentes_de_modulo`) y añadir `base/modulos/<nombre>.md` y su agente en el kit.
- **Desactivar agentes del núcleo.**

Si necesitas alguno, abre una issue o una PR (ver [CONTRIBUTING.md](../CONTRIBUTING.md)).
