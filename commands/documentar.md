---
description: Documenta un ticket terminado (docs del ticket, ADRs y estado del repo)
argument-hint: <TICKET>
---

Documenta el ticket $1 antes de la verificación y la PR. Lo hace el mismo agente que lo implementó, porque es quien tiene el contexto.

1. Escribe `docs/tickets/$1-<nombre>.md`: qué se construyó, paso a paso, cómo replicarlo en otro proyecto y qué se aprendió. Escríbelo para alguien ajeno al proyecto.
2. Si se tomó una decisión de arquitectura que no tiene ADR, redáctalo en `docs/adr/NNNN-<titulo>.md`. No edites ADRs ya escritos: si una decisión cambia, uno nuevo sustituye al anterior.
3. Actualiza `docs/estado.md` (foto actual del repo) y el `README.md` si cambia cómo se usa el proyecto.
4. Commitea como `docs($1): ...` y sugiere pasar el verificador `pr-reviewer`.
