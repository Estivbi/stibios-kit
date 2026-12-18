# AGENTS.md — Contrato de trabajo de {{PROYECTO}}

Fuente de verdad para los agentes y las personas que trabajan en este repositorio. Lo leen Claude Code, Codex, Antigravity y otras herramientas de IA.

**Antes de empezar cualquier tarea, lee `.agents/rules/stibios-base.md`**: reglas comunes (flujo SDD/TDD, ramas, commits, seguridad y, según módulos, diseño), generadas desde `stibios.config.yml`. Si algo de este archivo choca con la base, manda este archivo.

**Flujo de trabajo:** skills `ticket`, `exportar`, `spec`, `planificar`, `tareas`, `test` y `documentar` en `.agents/skills/` (Codex, Antigravity) y `.claude/skills/` (Claude Code). Si tu herramienta no carga skills, abre el `SKILL.md` correspondiente y síguelo.

## Qué es {{PROYECTO}}

{{DESCRIPCION_EN_UNA_FRASE}}

Tablero de tickets: {{JIRA_O_TRACKER}}. Decisiones de arquitectura en `docs/adr/`. Estado actual en `docs/estado.md`.

## Stack

- Frontend: {{FRONT}}
- Backend: {{BACK}}
- Base de datos: {{BBDD}}
- Despliegue: {{DESPLIEGUE}}

## Agentes

Un solo agente lleva cada ticket de principio a fin (spec, tests, código y documentación). Los verificadores revisan con contexto limpio: en Claude Code son subagentes (`.claude/agents/<nombre>.md`); en las demás herramientas, skills (`.agents/skills/<nombre>/`) que se ejecutan en un subagente o en una conversación nueva. Los agentes por área son subagentes de Claude Code y solo se usan en los casos de "Cuándo usar subagentes" de la base.

| Agente | Tipo | Cuándo se usa | Escribe |
|---|---|---|---|
| pr-reviewer | Verificador | Antes de abrir la PR, con contexto limpio | No (solo informa; en Claude Code lo impone `.claude/hooks/solo-lectura.sh`) |
| seguridad | Verificador | Antes de la PR si hay auth, datos, secretos o acciones externas | No (solo informa; en Claude Code lo impone `.claude/hooks/solo-lectura.sh`) |
| backend | Por área (opcional) | Trabajo en paralelo sobre {{CARPETA_BACK}} con el contrato fijado | Sí |
| frontend | Por área (opcional) | Trabajo en paralelo sobre {{CARPETA_FRONT}} con el contrato fijado | Sí |
| devops | Por área (opcional) | Cambios de CI o infraestructura en paralelo (`infra/`, `.github/`) | Sí |

Quita las filas que el proyecto no use. `seguridad` existe si su módulo está activo; los agentes por área, solo con `agentes_por_area: si` en `stibios.config.yml`.

## Estructura del repositorio

```
{{ARBOL_DE_CARPETAS}}
```

Las carpetas se crean cuando el ticket que las necesita las introduce; no se versionan carpetas vacías.

## Arquitectura

{{CAPAS_Y_REGLAS_DE_DEPENDENCIA}}

## Entorno y comandos

{{COMANDOS_INSTALAR_TEST_LINT_DEV}}

## Particularidades del proyecto

{{COSAS_QUE_SOLO_APLICAN_AQUI}}
