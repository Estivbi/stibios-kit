#!/usr/bin/env bash
# Comprueba que un proyecto tiene el kit bien instalado y configurado.
# Uso: scripts/doctor.sh [ruta-del-proyecto]   (por defecto, la carpeta actual)
# Sale con código 1 si hay errores (✗); los avisos (⚠) no fallan.
set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=lib.sh
source "$KIT_DIR/scripts/lib.sh"

DEST="${1:-.}"
[ -d "$DEST" ] || { echo "No existe la carpeta: $DEST" >&2; exit 1; }
DEST="$(cd "$DEST" && pwd)"
PROYECTO="$(basename "$DEST")"
ERRORES=0
AVISOS=0

ok()    { printf '✓ %s\n' "$1"; }
aviso() { printf '⚠ %s\n' "$1"; AVISOS=$((AVISOS + 1)); }
fallo() { printf '✗ %s\n' "$1"; ERRORES=$((ERRORES + 1)); }

# confianza_claude <ruta>: 0 si ~/.claude.json (o $CLAUDE_CONFIG_DIR/.claude.json) marca la
# carpeta exacta con hasTrustDialogAccepted. La confianza de una carpeta superior no basta:
# Claude Code 2.1.352 ignora igualmente los hooks de los subagentes. Sin jq o sin el archivo, 1.
confianza_claude() {
  local cfg="${CLAUDE_CONFIG_DIR:-$HOME}/.claude.json" d
  command -v jq >/dev/null 2>&1 && [ -f "$cfg" ] || return 1
  for d in "$1" "$(cd "$1" && pwd -P)"; do
    jq -e --arg p "$d" '.projects[$p].hasTrustDialogAccepted == true' "$cfg" >/dev/null 2>&1 && return 0
  done
  return 1
}

echo "Comprobando $DEST"

# 1. Configuración
CONFIG="$DEST/stibios.config.yml"
if [ ! -f "$CONFIG" ]; then
  fallo "falta stibios.config.yml (ejecuta scripts/install.sh $DEST)"
  echo; echo "$ERRORES error(es), $AVISOS aviso(s)"; exit 1
fi
cargar_config "$CONFIG"
if ERR_CFG="$(validar_config)"; then
  ok "stibios.config.yml válido (módulos: ${CFG_MODULOS:-ninguno})"
else
  while IFS= read -r l; do fallo "stibios.config.yml → $l"; done <<< "$ERR_CFG"
  echo; echo "$ERRORES error(es), $AVISOS aviso(s)"; exit 1
fi

# 2. Archivos del proyecto
if [ -f "$DEST/$RUTA_LEGADO/base.md" ]; then
  fallo "el proyecto usa la estructura de la v0.2.0 ($RUTA_LEGADO); ejecuta scripts/install.sh $DEST para migrarlo a .agents/"
fi
for f in CLAUDE.md AGENTS.md "$RUTA_BASE"; do
  if [ -f "$DEST/$f" ]; then ok "existe $f"; else fallo "falta $f"; fi
done
if modulo_activo ui; then
  if [ -f "$DEST/DESIGN.md" ]; then ok "existe DESIGN.md"; else fallo "falta DESIGN.md (módulo ui activo)"; fi
fi

# 3. Placeholders sin rellenar
for f in AGENTS.md DESIGN.md; do
  [ -f "$DEST/$f" ] || continue
  [ "$f" = "DESIGN.md" ] && ! modulo_activo ui && continue
  n="$(grep -c '{{' "$DEST/$f" || true)"
  if [ "$n" -gt 0 ]; then aviso "$f tiene $n línea(s) con {{...}} sin rellenar"; else ok "$f sin placeholders"; fi
done

# 4. Imports de CLAUDE.md y referencia a la base en AGENTS.md (Codex no sigue imports)
if [ -f "$DEST/CLAUDE.md" ]; then
  for imp in '@AGENTS.md' "@$RUTA_BASE"; do
    if grep -qF "$imp" "$DEST/CLAUDE.md"; then ok "CLAUDE.md importa $imp"; else fallo "CLAUDE.md no importa $imp"; fi
  done
fi
if [ -f "$DEST/AGENTS.md" ]; then
  if grep -qF "$RUTA_BASE" "$DEST/AGENTS.md"; then ok "AGENTS.md remite a $RUTA_BASE"
  else aviso "AGENTS.md no menciona $RUTA_BASE: Codex y otras herramientas no leerán las reglas comunes"
  fi
fi

# 5. Base al día respecto a la configuración y al kit
if [ -f "$DEST/$RUTA_BASE" ]; then
  if componer_base "$KIT_DIR" | cmp -s - "$DEST/$RUTA_BASE"; then
    ok "$RUTA_BASE al día"
  else
    aviso "$RUTA_BASE desactualizada o editada a mano (ejecuta scripts/install.sh $DEST)"
  fi
fi

# 6. Agentes y comandos
ESPERADOS=" $(agentes_esperados) "
for a in $ESPERADOS; do
  [ -f "$DEST/.claude/agents/$a.md" ] || fallo "falta el agente $a"
done
for a in backend frontend devops seguridad; do
  case "$ESPERADOS" in *" $a "*) continue ;; esac
  [ -f "$DEST/.claude/agents/$a.md" ] || continue
  if es_agente_por_area "$a" && [ "$CFG_AGENTES_AREA" != "si" ]; then
    aviso "el agente $a sigue en el proyecto pero agentes_por_area no está activo (bórralo o pon agentes_por_area: si)"
  else
    aviso "el agente $a sigue en el proyecto pero su módulo está desactivado"
  fi
done
for a in $AGENTES_RETIRADOS; do
  [ -f "$DEST/.claude/agents/$a.md" ] && aviso "el agente $a ya no forma parte del kit (desde v0.2.0 el agente principal lleva el ticket entero); puedes borrarlo"
done
for a in $VERIFICADORES; do
  case "$ESPERADOS" in *" $a "*) ;; *) continue ;; esac
  [ -f "$DEST/.agents/skills/$a/SKILL.md" ] || fallo "falta la skill del verificador $a en .agents/skills/"
  if [ -f "$DEST/.claude/agents/$a.md" ] && ! grep -qF 'solo-lectura.sh' "$DEST/.claude/agents/$a.md"; then
    aviso "el agente $a no declara el hook de solo lectura (ejecuta scripts/install.sh $DEST --force-agents si no lo has personalizado)"
  fi
done
HOOK=.claude/hooks/solo-lectura.sh
if [ ! -f "$DEST/$HOOK" ]; then fallo "falta $HOOK, el hook de solo lectura de los verificadores (ejecuta scripts/install.sh $DEST)"
elif ! cmp -s "$KIT_DIR/hooks/solo-lectura.sh" "$DEST/$HOOK"; then aviso "$HOOK desactualizado (ejecuta scripts/install.sh $DEST)"
elif [ ! -x "$DEST/$HOOK" ]; then aviso "$HOOK no es ejecutable (chmod +x $HOOK)"
elif confianza_claude "$DEST"; then ok "hook de solo lectura de los verificadores (confianza en la carpeta aceptada en Claude Code)"
else aviso "no consta que hayas aceptado la confianza en esta carpeta en Claude Code: sin ella no carga el hook de solo lectura de los verificadores y no avisa (tampoco en claude -p ni en CI). Abre claude una vez en $DEST y acepta"
fi
for s in "$KIT_DIR"/skills/*/; do
  n="$(basename "$s")"
  for dir in .agents/skills .claude/skills; do
    [ -f "$DEST/$dir/$n/SKILL.md" ] || fallo "falta la skill $n en $dir/"
  done
done
for f in CLAUDE.md AGENTS.md; do
  [ -f "$DEST/$f" ] || continue
  for c in plan tasks; do
    if grep -qF "\`/$c\`" "$DEST/$f"; then
      aviso "$f menciona /$c, que ya no existe en el kit: ahora son las skills /planificar y /tareas (/plan es un comando de Claude Code)"
    fi
  done
done
for c in $COMANDOS_LEGADO; do
  [ -f "$DEST/.claude/commands/$c.md" ] && aviso "el comando /$c de .claude/commands/ es de una versión anterior (ahora es una skill); ejecuta scripts/install.sh $DEST"
done

# 6b. Herramientas del backlog y tickets
for h in backlog.sh lib.sh; do
  if [ ! -f "$DEST/$RUTA_HERRAMIENTAS/$h" ]; then fallo "falta $RUTA_HERRAMIENTAS/$h (ejecuta scripts/install.sh $DEST)"
  elif ! cmp -s "$KIT_DIR/scripts/$h" "$DEST/$RUTA_HERRAMIENTAS/$h"; then aviso "$RUTA_HERRAMIENTAS/$h desactualizado (ejecuta scripts/install.sh $DEST)"
  fi
done
if [ -d "$DEST/docs/backlog" ] && [ -f "$DEST/$RUTA_HERRAMIENTAS/backlog.sh" ]; then
  if SAL="$(cd "$DEST" && bash "$RUTA_HERRAMIENTAS/backlog.sh" validar)"; then
    ok "backlog válido ($(printf '%s' "$SAL" | tail -n1))"
  else
    while IFS= read -r l; do case "$l" in ✗*) fallo "backlog → ${l#✗ }" ;; esac; done <<< "$SAL"
  fi
fi

# 7. MCP
if [ -f "$DEST/.mcp.json" ]; then
  if command -v jq >/dev/null 2>&1; then
    if jq -e . "$DEST/.mcp.json" >/dev/null 2>&1; then
      ok ".mcp.json es JSON válido"
      if modulo_activo ui && ! jq -e '.mcpServers.playwright' "$DEST/.mcp.json" >/dev/null 2>&1; then
        aviso ".mcp.json no tiene el servidor playwright (módulo ui)"
      fi
      if grep -q '@latest' "$DEST/.mcp.json"; then
        aviso ".mcp.json usa @latest: fija la versión (el kit usa $(jq -r '.mcpServers.playwright.args[1]' "$KIT_DIR/mcp/ui.mcp.json"))"
      fi
    else
      fallo ".mcp.json no es JSON válido"
    fi
  else
    aviso "jq no instalado: no se valida .mcp.json"
  fi
elif modulo_activo ui; then
  aviso "falta .mcp.json (módulo ui)"
fi
case "$CFG_TRACKER" in
  jira|linear)
    srv="$(jq -r '.mcpServers | keys[0]' "$KIT_DIR/mcp/$CFG_TRACKER.mcp.json" 2>/dev/null || echo "$CFG_TRACKER")"
    if ! { [ -f "$DEST/.mcp.json" ] && grep -q "\"$srv\"" "$DEST/.mcp.json"; }; then
      aviso "tracker $CFG_TRACKER sin MCP '$srv' en .mcp.json (ejecuta scripts/install.sh $DEST)"
    fi ;;
esac

# 8. Versión del kit
if [ -f "$DEST/$RUTA_HERRAMIENTAS/.kit-version" ]; then
  inst="$(cat "$DEST/$RUTA_HERRAMIENTAS/.kit-version")"
  act="$(version_kit "$KIT_DIR")"
  if [ "$inst" = "$act" ]; then ok "kit en la versión $act"; else aviso "el proyecto tiene el kit $inst y el kit actual es $act"; fi
fi

echo
echo "$ERRORES error(es), $AVISOS aviso(s)"
[ "$ERRORES" -eq 0 ]
