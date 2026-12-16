# Seguridad

## Cómo reportar una vulnerabilidad

No abras un issue público. Usa los avisos de seguridad privados de GitHub:
<https://github.com/Estivbi/stibios-kit/security/advisories/new>

Incluye qué has encontrado, cómo reproducirlo y su impacto. Responderemos lo antes posible y, una vez corregido, publicaremos una nota en el [CHANGELOG](CHANGELOG.md).

## Qué consideramos en alcance

- Los scripts de `scripts/`, que se ejecutan en tu máquina y escriben en tus proyectos (por ejemplo, ejecución de comandos a partir de valores de `stibios.config.yml` o de tickets, o rutas que escapen del proyecto).
- Los archivos de `mcp/`, que se fusionan en el `.mcp.json` de cada proyecto.
- Los prompts de `agents/` y `skills/`, si permiten acciones externas sin la aprobación que el kit promete (por ejemplo, exportar tickets sin vista previa).

## Qué debes saber al usarlo

- El kit **nunca** guarda secretos. Los tokens (por ejemplo `REFERO_TOKEN`) se definen en tu entorno, no en git.
- `scripts/skills.sh` instala skills de terceros con `npx skills add`. Revisa su contenido antes de instalarlos: no están fijados a una versión.
- Los servidores MCP de `mcp/` son remotos (Atlassian, Linear, Refero) o se ejecutan con `npx` (Playwright, fijado a una versión). Cada uno se autoriza por separado desde tu herramienta de IA.
- La skill `exportar` crea tickets en servicios externos solo tras mostrarte una vista previa y recibir tu aprobación.

## Versiones soportadas

Solo la última versión publicada recibe correcciones.

---

## Security policy (English)

**Reporting:** do not open a public issue. Use GitHub's private advisories: <https://github.com/Estivbi/stibios-kit/security/advisories/new>. Include what you found, how to reproduce it and its impact. We will reply as soon as possible and note the fix in the [CHANGELOG](CHANGELOG.md).

**In scope:** the scripts in `scripts/` (they run on your machine and write into your projects: command execution from `stibios.config.yml` or ticket values, paths escaping the project), the files in `mcp/` (merged into each project's `.mcp.json`), and the prompts in `agents/` and `skills/` if they allow external actions without the approval the kit promises (for example, exporting tickets without a preview).

**Good to know:** the kit never stores secrets (tokens such as `REFERO_TOKEN` live in your environment, not in git); `scripts/skills.sh` installs third-party skills with `npx skills add` that are not version-pinned, so review them first; MCP servers are remote (Atlassian, Linear, Refero) or run through `npx` (Playwright, pinned), and each is authorized separately from your AI tool; the `exportar` skill only creates tickets in external services after showing a preview and getting your approval. Only the latest release receives fixes.
