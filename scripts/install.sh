#!/usr/bin/env bash
# Instala o actualiza el kit de Stibios en un proyecto.
# Uso: scripts/install.sh <ruta-del-proyecto> [--modulos ui,seguridad,devops] [--con-refero] [--force-agents]
#
# Estructura: una fuente común que leen todas las herramientas y adaptadores finos.
# - stibios.config.yml: se crea si falta y nunca se sobrescribe. Define módulos y reglas.
# - AGENTS.md: el contrato del proyecto (Claude Code, Codex, Antigravity y otras). Nunca se sobrescribe.
# - .agents/rules/stibios-base.md: reglas comunes, se generan siempre desde el núcleo + módulos
#   activos. Antigravity la carga como regla; Claude Code la importa desde CLAUDE.md; AGENTS.md remite a ella.
# - skills del flujo (ticket, spec, ...): se sobrescriben siempre (las gestiona el kit), en
#   .agents/skills/ (Codex, Antigravity) y en .claude/skills/ (Claude Code).
# - verificadores: subagentes en .claude/agents/ (Claude Code) y skills en .agents/skills/.
#   Su hook de solo lectura (.claude/hooks/solo-lectura.sh) lo gestiona el kit: se actualiza siempre.
#   Los subagentes solo se copian si faltan (el proyecto puede personalizarlos), salvo con
#   --force-agents. Nunca se borran agentes del proyecto (doctor.sh avisa de los que sobran).
# - CLAUDE.md, DESIGN.md: nunca se sobrescriben si ya existen (a CLAUDE.md se le añaden los imports).
# - .mcp.json: se fusiona sin pisar lo que ya hubiera (Playwright con `ui`; Jira/Linear según `tracker`).
# - .agents/stibios/: backlog.sh, lib.sh, ticket.md y .kit-version, gestionados por el kit.
# - Migración desde <= 0.2.0: borra lo que el kit generaba en .claude/stibios/ y sus comandos de
#   .claude/commands/, y actualiza la ruta de la base en CLAUDE.md y AGENTS.md.
# - STIBIOS_REGISTRO=<archivo> cambia dónde se registran los proyectos (por defecto, projects.txt del kit).
set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=lib.sh
source "$KIT_DIR/scripts/lib.sh"

USO="Uso: $0 <ruta-del-proyecto> [--modulos ui,seguridad,devops] [--con-refero] [--force-agents]"
DEST="${1:-}"
CON_REFERO=0
FORCE_AGENTS=0
MODULOS_FLAG=""
MODULOS_FLAG_DADO=0

[ -n "$DEST" ] || { echo "$USO" >&2; exit 1; }
shift
while [ $# -gt 0 ]; do
  case "$1" in
    --con-refero) CON_REFERO=1 ;;
    --force-agents) FORCE_AGENTS=1 ;;
    --modulos)
      [ $# -ge 2 ] || { echo "--modulos necesita un valor (puede ir vacío: \"\")" >&2; exit 1; }
      MODULOS_FLAG="$2"; MODULOS_FLAG_DADO=1; shift ;;
    *) echo "Opción desconocida: $1" >&2; echo "$USO" >&2; exit 1 ;;
  esac
  shift
done

[ -d "$DEST" ] || { echo "No existe la carpeta: $DEST" >&2; exit 1; }
DEST="$(cd "$DEST" && pwd)"
PROYECTO="$(basename "$DEST")"
CONFIG="$DEST/stibios.config.yml"

# 0. Configuración (se crea solo si falta)
if [ ! -f "$CONFIG" ]; then
  cargar_config /dev/null
  render < "$KIT_DIR/templates/stibios.config.yml" > "$CONFIG"
  if [ "$MODULOS_FLAG_DADO" -eq 1 ]; then
    while IFS= read -r linea || [ -n "$linea" ]; do
      case "$linea" in
        modulos:*) printf 'modulos: %s\n' "$MODULOS_FLAG" ;;
        *) printf '%s\n' "$linea" ;;
      esac
    done < "$CONFIG" > "$CONFIG.tmp"
    mv "$CONFIG.tmp" "$CONFIG"
  fi
  echo "  creado: stibios.config.yml"
elif [ "$MODULOS_FLAG_DADO" -eq 1 ]; then
  echo "  aviso: --modulos se ignora porque stibios.config.yml ya existe; edítalo a mano" >&2
fi

cargar_config "$CONFIG"
if ! ERRORES="$(validar_config)"; then
  echo "stibios.config.yml no es válido:" >&2
  while IFS= read -r l; do printf '  - %s\n' "$l" >&2; done <<< "$ERRORES"
  exit 1
fi

# 1. Migración desde versiones con .claude/stibios (<= 0.2.0)
if [ -d "$DEST/$RUTA_LEGADO" ]; then
  for f in base.md backlog.sh lib.sh ticket.md .kit-version; do rm -f "$DEST/$RUTA_LEGADO/$f"; done
  rmdir "$DEST/$RUTA_LEGADO" 2>/dev/null || echo "  aviso: $RUTA_LEGADO tiene archivos que no son del kit; revísalos" >&2
  echo "  migrado: $RUTA_LEGADO → .agents/"
fi
for c in $COMANDOS_LEGADO; do
  if [ -f "$DEST/.claude/commands/$c.md" ]; then
    rm -f "$DEST/.claude/commands/$c.md"
    echo "  migrado: comando /$c → skill"
  fi
done
[ -d "$DEST/.claude/commands" ] && rmdir "$DEST/.claude/commands" 2>/dev/null || true
# la línea de comandos que traía la plantilla de CLAUDE.md en la v0.2.0 (con /plan y /tasks)
# shellcheck disable=SC2016  # las comillas inversas son Markdown
LINEA_COMANDOS_LEGADO='- Comandos disponibles: `/ticket`, `/exportar`, `/spec`, `/plan`, `/tasks`, `/test`, `/documentar`.'
if [ -f "$DEST/CLAUDE.md" ] && grep -qxF -- "$LINEA_COMANDOS_LEGADO" "$DEST/CLAUDE.md"; then
  nueva="$(grep -m1 -F -- '- Skills del flujo en' "$KIT_DIR/templates/CLAUDE.md")"
  while IFS= read -r linea || [ -n "$linea" ]; do
    if [ "$linea" = "$LINEA_COMANDOS_LEGADO" ]; then printf '%s\n' "$nueva"; else printf '%s\n' "$linea"; fi
  done < "$DEST/CLAUDE.md" > "$DEST/CLAUDE.md.tmp" && mv "$DEST/CLAUDE.md.tmp" "$DEST/CLAUDE.md"
  echo "  CLAUDE.md: lista de comandos cambiada por la de skills (/planificar, /tareas)"
fi
for f in CLAUDE.md AGENTS.md; do
  if [ -f "$DEST/$f" ] && grep -qF "$RUTA_LEGADO/base.md" "$DEST/$f"; then
    sed "s#$RUTA_LEGADO/base\.md#$RUTA_BASE#g" "$DEST/$f" > "$DEST/$f.tmp" && mv "$DEST/$f.tmp" "$DEST/$f"
    echo "  $f: ruta de la base actualizada a $RUTA_BASE"
  fi
done

mkdir -p "$DEST/.agents/rules" "$DEST/.agents/skills" "$DEST/$RUTA_HERRAMIENTAS" \
         "$DEST/.claude/agents" "$DEST/.claude/skills" "$DEST/.claude/hooks"

# 2. Base (generada) y skills del flujo (gestionadas por el kit)
componer_base "$KIT_DIR" > "$DEST/$RUTA_BASE"
for s in "$KIT_DIR"/skills/*/; do
  nombre="$(basename "$s")"
  skill_neutra "$s" "$DEST/.agents/skills/$nombre"
  rm -rf "$DEST/.claude/skills/$nombre"
  cp -R "$s" "$DEST/.claude/skills/$nombre"
  rm -rf "$DEST/.claude/skills/$nombre/agents"   # agents/openai.yaml es solo para Codex
done
# herramientas del backlog (las usan las skills ticket y exportar sin necesitar el kit)
cp "$KIT_DIR/scripts/backlog.sh" "$KIT_DIR/scripts/lib.sh" "$KIT_DIR/templates/ticket.md" "$DEST/$RUTA_HERRAMIENTAS/"
chmod +x "$DEST/$RUTA_HERRAMIENTAS/backlog.sh"
# hook de solo lectura de los verificadores (lo declaran en su front-matter)
cp "$KIT_DIR/hooks/solo-lectura.sh" "$DEST/.claude/hooks/solo-lectura.sh"
chmod +x "$DEST/.claude/hooks/solo-lectura.sh"

# 3. Agentes que corresponden a la configuración: subagentes de Claude Code (solo los que
#    faltan) y, para los verificadores, su skill para el resto de herramientas (siempre).
for nombre in $(agentes_esperados); do
  origen="$KIT_DIR/agents/$nombre.md"
  target="$DEST/.claude/agents/$nombre.md"
  if [ ! -f "$target" ] || [ "$FORCE_AGENTS" -eq 1 ]; then
    cp "$origen" "$target"
    echo "  agente: $nombre.md"
  fi
  case " $VERIFICADORES " in
    *" $nombre "*)
      mkdir -p "$DEST/.agents/skills/$nombre"
      skill_de_verificador "$origen" > "$DEST/.agents/skills/$nombre/SKILL.md" ;;
  esac
done
# la skill de un verificador cuyo módulo ya no está activo la generaba el kit: se quita
for nombre in $VERIFICADORES; do
  case " $(agentes_esperados) " in *" $nombre "*) continue ;; esac
  rm -rf "$DEST/.agents/skills/$nombre"
done

# 4. Plantillas (solo si no existen)
copiar_plantilla() {
  local nombre="$1"
  if [ ! -f "$DEST/$nombre" ]; then
    render < "$KIT_DIR/templates/$nombre" > "$DEST/$nombre"
    echo "  creado: $nombre (rellena los {{...}})"
  else
    echo "  existe: $nombre (no se toca)"
  fi
}
copiar_plantilla "AGENTS.md"
modulo_activo ui && copiar_plantilla "DESIGN.md"

# CLAUDE.md: si existe, solo asegura los imports; si no, copia la plantilla
if [ -f "$DEST/CLAUDE.md" ]; then
  grep -qF "@$RUTA_BASE" "$DEST/CLAUDE.md" || {
    printf '\n@%s\n' "$RUTA_BASE" >> "$DEST/CLAUDE.md"
    echo "  CLAUDE.md: añadido import de la base"
  }
  [ -f "$DEST/AGENTS.md" ] && { grep -q '@AGENTS.md' "$DEST/CLAUDE.md" || printf '@AGENTS.md\n' >> "$DEST/CLAUDE.md"; }
else
  cp "$KIT_DIR/templates/CLAUDE.md" "$DEST/CLAUDE.md"
  echo "  creado: CLAUDE.md"
fi

# 5. MCP (fusión sin pisar); solo con el módulo ui
fusionar_mcp() {
  local origen="$1"
  local destino="$DEST/.mcp.json"
  if [ ! -f "$destino" ]; then
    cp "$origen" "$destino"
  elif command -v jq >/dev/null 2>&1; then
    # lo que ya había en el proyecto manda sobre el kit
    jq -s '{mcpServers: (.[1].mcpServers + .[0].mcpServers)} as $m | .[0] * $m' \
      "$destino" "$origen" > "$destino.tmp"
    # solo se reescribe si cambia el contenido (evita ruido de formato en el diff)
    if [ "$(jq -S . "$destino.tmp")" = "$(jq -S . "$destino")" ]; then
      rm -f "$destino.tmp"
    else
      mv "$destino.tmp" "$destino"
    fi
  else
    echo "  aviso: instala jq para fusionar .mcp.json; añade a mano $(basename "$origen")" >&2
  fi
}
if modulo_activo ui; then
  fusionar_mcp "$KIT_DIR/mcp/ui.mcp.json"
  [ "$CON_REFERO" -eq 1 ] && fusionar_mcp "$KIT_DIR/mcp/refero.mcp.json"
elif [ "$CON_REFERO" -eq 1 ]; then
  echo "  aviso: --con-refero necesita el módulo ui; actívalo en stibios.config.yml" >&2
fi

# MCP del tracker (Jira / Linear); GitHub usa la CLI `gh`
case "$CFG_TRACKER" in
  jira) fusionar_mcp "$KIT_DIR/mcp/jira.mcp.json" ;;
  linear) fusionar_mcp "$KIT_DIR/mcp/linear.mcp.json" ;;
esac

# 6. Versión instalada
VERSION="$(version_kit "$KIT_DIR")"
printf '%s\n' "$VERSION" > "$DEST/$RUTA_HERRAMIENTAS/.kit-version"

# 7. Registro de proyectos (para sync-all.sh)
REGISTRO="${STIBIOS_REGISTRO:-$KIT_DIR/projects.txt}"
touch "$REGISTRO"
grep -qxF "$DEST" "$REGISTRO" || printf '%s\n' "$DEST" >> "$REGISTRO"

echo "Kit instalado en $DEST (versión $VERSION, módulos: ${CFG_MODULOS:-ninguno})"
echo "Siguiente paso: rellena AGENTS.md$(modulo_activo ui && echo ' y DESIGN.md'), y ejecuta scripts/doctor.sh $DEST para comprobarlo."
