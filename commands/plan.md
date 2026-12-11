---
description: Plan técnico de un ticket a partir de su spec aprobada
argument-hint: <TICKET>
---

Lee `docs/specs/$1.md` y propón el plan técnico: orden de trabajo, archivos que se tocan y riesgos. Respeta la estructura y las capas de `AGENTS.md`.

Por defecto lo implementa todo el agente principal. Propón subagentes solo si el plan tiene partes independientes que se pueden hacer en paralelo con el contrato ya fijado (ver "Cuándo usar subagentes" en la base), y di por qué.

No escribas código. Si falta algo en la spec, dilo y para.
