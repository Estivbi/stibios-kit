@AGENTS.md
@.agents/rules/stibios-base.md

## Notas específicas de Claude Code

- Lleva tú el ticket entero (spec, tests, código y documentación). Los subagentes de `.claude/agents/` son sobre todo verificadores: lanza `pr-reviewer` (y `seguridad` si procede) antes de la PR. Usa otros subagentes solo en los casos de "Cuándo usar subagentes" de la base.
- Skills del flujo en `.claude/skills/`: `/ticket`, `/exportar`, `/spec`, `/planificar`, `/tareas`, `/test`, `/documentar`.
- Antes de commitear, confirma que la identidad Git del repo es la de la persona titular (`git config user.name` y `git config user.email`) y sigue la política de firmas de la base.
- Si el proyecto tiene interfaz (módulo `ui`), lee `DESIGN.md` antes de tocarla.
