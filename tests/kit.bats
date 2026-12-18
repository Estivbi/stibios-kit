#!/usr/bin/env bats
# Estructura y coherencia del propio kit.

setup() { KIT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"; }

@test "cada agente tiene front-matter con name igual al archivo, description y tools" {
  for f in "$KIT"/agents/*.md; do
    n="$(basename "$f" .md)"
    grep -q "^name: $n$" "$f"
    grep -q '^description: .\+' "$f"
    grep -q '^tools: .\+' "$f"
  done
}

@test "cada skill tiene name igual a su carpeta y description sin < ni >" {
  for d in "$KIT"/skills/*/; do
    n="$(basename "$d")"
    [[ "$n" =~ ^[a-z0-9-]+$ ]]
    grep -qx "name: $n" "$d/SKILL.md"
    grep -q '^description: [^<>]\+$' "$d/SKILL.md"
  done
}

@test "ninguna skill usa \$1, \$2... (en Claude Code son 0-based) ni choca con comandos de las herramientas" {
  run grep -rnE '\$[0-9]' "$KIT/skills"
  [ "$status" -eq 1 ]
  for n in plan tasks help init review compact; do [ ! -d "$KIT/skills/$n" ]; done
}

@test "todos los JSON de mcp/ son válidos y ninguno usa @latest" {
  for f in "$KIT"/mcp/*.json; do
    jq -e . "$f" >/dev/null
    ! grep -q '@latest' "$f"
  done
}

@test "no quedan datos personales ni referencias antiguas en el kit" {
  run grep -rnE 'Carol|kan-33|sync\.sh|carolinarb|@gmail' "$KIT" --exclude-dir=.git --exclude-dir=tests --exclude=CHANGELOG.md
  [ "$status" -eq 1 ]
}

@test "los placeholders de base/ son todos conocidos por render()" {
  conocidos='RAMA_PRINCIPAL|FORMATO_RAMA|EJEMPLO_RAMA|PREFIJO|PROYECTO|BLOQUE_PR|BLOQUE_FIRMAS|BLOQUE_TICKETS'
  run bash -c "grep -rhoE '\{\{[A-Z_]+\}\}' '$KIT/base' | tr -d '{}' | sort -u | grep -vxE '$conocidos'"
  [ "$status" -eq 1 ]
}

@test "cada módulo válido tiene su archivo en base/modulos/ y su agente en agents/" {
  source "$KIT/scripts/lib.sh"
  for m in $MODULOS_VALIDOS; do
    [ -f "$KIT/base/modulos/$m.md" ]
    a="$(agentes_de_modulo "$m")"
    [ -f "$KIT/agents/$a.md" ]
  done
}

@test "los agentes del núcleo existen" {
  source "$KIT/scripts/lib.sh"
  for a in $AGENTES_NUCLEO; do [ -f "$KIT/agents/$a.md" ]; done
}

@test "ningún agente ni comando reparte un mismo ticket por fases entre agentes" {
  run grep -rnE 'arquitecto|agente responsable|agente dueño|qué agente implementa' "$KIT/agents" "$KIT/skills" "$KIT/base" "$KIT/templates"
  [ "$status" -eq 1 ]
}

@test "VERSION es semver y el CHANGELOG la menciona" {
  v="$(tr -d '[:space:]' < "$KIT/VERSION")"
  [[ "$v" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
  grep -q "\[$v\]" "$KIT/CHANGELOG.md"
}

@test "los verificadores declaran el hook de solo lectura y no tienen Write ni Edit" {
  [ -x "$KIT/hooks/solo-lectura.sh" ]
  for a in pr-reviewer seguridad; do
    grep -qF '/.claude/hooks/solo-lectura.sh' "$KIT/agents/$a.md"
    grep -q '^    - matcher: "Bash"$' "$KIT/agents/$a.md"
    ! grep -qE '^tools:.*(Write|Edit)' "$KIT/agents/$a.md"
  done
}

@test "los agentes por área trabajan en un worktree propio" {
  for a in backend frontend devops; do grep -qx 'isolation: worktree' "$KIT/agents/$a.md"; done
}
