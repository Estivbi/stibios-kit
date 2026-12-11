---
description: Crea la spec de un ticket (SDD) con criterios dado/cuando/entonces
argument-hint: <TICKET> <descripción corta>
---

Crea `docs/specs/$1.md` para: $ARGUMENTS

La escribes tú, el mismo agente que después implementará el ticket: no la delegues en un subagente.

Incluye: contexto, alcance, fuera de alcance, contratos (datos, API, eventos) y criterios de aceptación en formato dado / cuando / entonces, cada uno verificable con un test. Si hay interfaz, indica qué pantallas y qué secciones de `DESIGN.md` aplican.

Si existe `docs/backlog/$1.md`, parte de su descripción y sus criterios sin contradecirlos (puedes afinarlos y debes dejar constancia del cambio). No implementes nada. Si el ticket implica una decisión de arquitectura relevante, redacta también su ADR en `docs/adr/`. Termina pidiendo la aprobación de la spec.
