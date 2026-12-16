# stibios-kit en empresas

**Español** · [English](ENTERPRISE.md)

Esta página es para quien tiene que decidir si el kit puede usarse en una organización: responsables de seguridad, de cumplimiento o de ingeniería. Explica qué hace el kit, qué no hace y cómo encaja con marcos como ISO/IEC 27001 o el Esquema Nacional de Seguridad (ENS).

> **El kit no es una certificación ni hace que un proyecto cumpla una norma.** Es una forma de trabajar documentada que ayuda a generar evidencias de un desarrollo controlado. La conformidad la evalúa tu organización y, si procede, una entidad certificadora.

## Qué es el kit, técnicamente

- Archivos Markdown (reglas, agentes, skills, plantillas) y scripts de bash con licencia MIT.
- Se instala copiando archivos dentro del repositorio del proyecto. Todo lo que añade aparece en un `git diff` y se revisa antes de hacer commit.
- No es un servicio: no hay servidor, cuenta, API ni telemetría. El kit no envía datos a ningún sitio.
- Los scripts tienen tests (`bats`), análisis estático (`shellcheck`) y CI en Linux y macOS. Se publican versiones con tag y [CHANGELOG](../CHANGELOG.md).

## Qué escribe y dónde

| Script | Escribe en | Red |
|---|---|---|
| `install.sh` | El proyecto indicado (`stibios.config.yml`, `AGENTS.md`, `CLAUDE.md`, `.agents/`, `.claude/`, `.mcp.json`) y `projects.txt` dentro del propio kit | No |
| `doctor.sh` | Nada (solo lee) | No |
| `sync-all.sh` | Los proyectos registrados en `projects.txt`, igual que `install.sh` | No |
| `backlog.sh` | `docs/backlog/` del proyecto, o la salida estándar (CSV) | No |
| `skills.sh` | La carpeta de skills del proyecto (la decide `npx skills`) | **Sí**: descarga skills de terceros con `npx skills add` |

`install.sh` no sobrescribe `AGENTS.md`, `CLAUDE.md`, `DESIGN.md` ni los agentes que el proyecto haya personalizado, y fusiona `.mcp.json` sin pisar lo que ya exista.

## Conexiones externas que el kit puede configurar

Ninguna se activa sin una decisión explícita en `stibios.config.yml` o en un argumento:

| Qué | Cuándo se añade | Tipo | Versión |
|---|---|---|---|
| Playwright MCP (`@playwright/mcp`) | Módulo `ui` | Se ejecuta en local con `npx` (descarga de npm) | Fijada (`0.0.85`) |
| MCP de Atlassian (Jira) | `tracker: jira` | Servicio remoto de Atlassian; requiere autorizar la conexión | Lo gestiona el proveedor |
| MCP de Linear | `tracker: linear` | Servicio remoto de Linear; requiere autorizar la conexión | Lo gestiona el proveedor |
| MCP de Refero | `install.sh --con-refero` | Servicio remoto; token en `REFERO_TOKEN`, nunca en git | Lo gestiona el proveedor |
| Skills de diseño | Solo si ejecutas `skills.sh` | Código de terceros descargado | **No fijada**: revísalas antes |

Además, la skill `exportar` solo crea tickets en Jira, GitHub o Linear después de mostrar una vista previa y recibir aprobación.

**Fuera del alcance del kit:** la herramienta de IA que uses (Claude Code, Codex, Cursor, Copilot...) envía código y contexto a su proveedor. Evalúa a ese proveedor por separado: retención de datos, uso para entrenamiento, ubicación del tratamiento y contrato.

## Cómo encaja con ISO/IEC 27001 y el ENS

El flujo del kit produce artefactos que pueden servir como evidencia de varios controles. Esta tabla es orientativa; quien diseña tu SGSI decide si y cómo se aplican.

| Lo que hace el kit | ISO/IEC 27001:2022 (Anexo A) | ENS (RD 311/2022) |
|---|---|---|
| Forma de trabajar escrita y versionada (`base.md`, `AGENTS.md`) | 5.37 Procedimientos operativos documentados | org.2 Normativa de seguridad, org.3 Procedimientos |
| Flujo spec → tests → código → revisión antes de la PR | 8.25 Ciclo de vida de desarrollo seguro | mp.sw.1 Desarrollo de aplicaciones |
| Reglas de calidad, sin secretos en git, agente `seguridad` | 8.28 Codificación segura | mp.sw.1 Desarrollo de aplicaciones |
| Criterios de aceptación con tests y revisión de seguridad | 8.29 Pruebas de seguridad en desarrollo y aceptación | mp.sw.2 Aceptación y puesta en servicio |
| Un ticket, una rama, una PR; ADRs y `docs/tickets/` | 8.32 Gestión de cambios | op.exp.5 Gestión de cambios |
| Rama principal protegida, `CODEOWNERS`, historial sin reescribir | 8.4 Acceso al código fuente | — |
| Acciones externas solo con aprobación manual | 8.32 Gestión de cambios | op.exp.5 Gestión de cambios |

Lo que el kit **no** cubre: gestión de riesgos, control de accesos a sistemas, continuidad, gestión de proveedores, protección de datos personales (RGPD) ni la configuración de GitHub o de tu CI. Algunas reglas (por ejemplo, rama protegida) se declaran en el kit pero hay que activarlas en la plataforma.

## Recomendaciones para adoptarlo

1. **Fork interno y versión fija.** Clona un tag (`git clone --branch vX.Y.Z`) o mantén un fork en tu organización y actualiza revisando el [CHANGELOG](../CHANGELOG.md).
2. **Revisa el diff de la instalación** antes del primer commit, como cualquier otro cambio.
3. **No ejecutes `skills.sh` sin revisar** las skills, o copia en tu fork solo las que apruebes.
4. **Activa en la plataforma** lo que el kit declara: rama principal protegida, revisión obligatoria, `CODEOWNERS` y escaneo de secretos.
5. **Ajusta `stibios.config.yml`** a tu política: `quien_abre_pr: persona` mantiene a una persona como responsable de cada PR, y `firmas` define si los agentes de IA pueden figurar como coautores en los commits.
6. **Personaliza sin romper las actualizaciones**: lo propio de la empresa va en tu fork (reglas, agentes, módulos) y lo propio de cada proyecto en su `AGENTS.md`. Ver [PERSONALIZAR.md](PERSONALIZAR.md).

## Seguridad

Las vulnerabilidades se reportan en privado, como explica [SECURITY.md](../SECURITY.md). Solo la última versión publicada recibe correcciones.
