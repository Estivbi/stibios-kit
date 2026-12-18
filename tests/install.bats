#!/usr/bin/env bats
load test_helper

setup() { setup_proyecto; }

@test "instalación por defecto: config, base, agentes, plantillas, MCP y herramientas" {
  run instalar
  [ "$status" -eq 0 ]
  for f in stibios.config.yml AGENTS.md CLAUDE.md DESIGN.md .mcp.json \
           .agents/rules/stibios-base.md .agents/stibios/backlog.sh .agents/stibios/lib.sh .agents/stibios/ticket.md \
           .agents/skills/ticket/SKILL.md .claude/skills/ticket/SKILL.md \
           .agents/skills/pr-reviewer/SKILL.md .agents/skills/seguridad/SKILL.md; do
    [ -f "$PROY/$f" ]
  done
  [ "$(ls "$PROY/.claude/agents" | tr '\n' ' ')" = "pr-reviewer.md seguridad.md " ]
  jq -e '.mcpServers.playwright' "$PROY/.mcp.json" >/dev/null
  [ -s "$PROY/.agents/stibios/.kit-version" ]
  grep -qxF "$PROY" "$STIBIOS_REGISTRO"
  [ ! -d "$PROY/.claude/commands" ]
  [ ! -d "$PROY/.claude/skills/pr-reviewer" ]
}

@test "la base lleva la cabecera de regla de Antigravity (always_on)" {
  instalar >/dev/null
  [ "$(head -n1 "$PROY/.agents/rules/stibios-base.md")" = "---" ]
  sed -n 2p "$PROY/.agents/rules/stibios-base.md" | grep -qx 'trigger: always_on'
}

@test "skills: Codex y Antigravity sin campos propios de Claude Code; Claude Code con ellos" {
  instalar >/dev/null
  for d in "$PROY"/.agents/skills/*/; do
    n="$(basename "$d")"
    grep -qx "name: $n" "$d/SKILL.md"
    grep -q '^description: .\+' "$d/SKILL.md"
    ! grep -qE '^(argument-hint|disable-model-invocation):' "$d/SKILL.md"
  done
  grep -qx 'disable-model-invocation: true' "$PROY/.claude/skills/exportar/SKILL.md"
  grep -q 'allow_implicit_invocation: false' "$PROY/.agents/skills/exportar/agents/openai.yaml"
}

@test "la skill de un verificador lleva su prompt y se quita al desactivar su módulo" {
  instalar >/dev/null
  grep -qx 'name: seguridad' "$PROY/.agents/skills/seguridad/SKILL.md"
  grep -q 'contexto limpio' "$PROY/.agents/skills/seguridad/SKILL.md"
  grep -q 'Eres el verificador de seguridad' "$PROY/.agents/skills/seguridad/SKILL.md"
  ! grep -q '^tools:' "$PROY/.agents/skills/seguridad/SKILL.md"
  config modulos ui
  instalar >/dev/null
  [ ! -d "$PROY/.agents/skills/seguridad" ]
  [ -f "$PROY/.claude/agents/seguridad.md" ]
}

@test "migra un proyecto de la v0.2.0 (.claude/stibios y .claude/commands)" {
  mkdir -p "$PROY/.claude/stibios" "$PROY/.claude/commands"
  for f in base.md backlog.sh lib.sh ticket.md .kit-version; do echo x > "$PROY/.claude/stibios/$f"; done
  for c in ticket plan tasks; do echo x > "$PROY/.claude/commands/$c.md"; done
  echo propio > "$PROY/.claude/commands/mio.md"
  printf '@AGENTS.md\n@.claude/stibios/base.md\n\n%s\n' '- Comandos disponibles: `/ticket`, `/exportar`, `/spec`, `/plan`, `/tasks`, `/test`, `/documentar`.' > "$PROY/CLAUDE.md"
  printf 'Reglas: `.claude/stibios/base.md`.\n' > "$PROY/AGENTS.md"
  run instalar
  [ "$status" -eq 0 ]
  [ ! -d "$PROY/.claude/stibios" ]
  [ ! -f "$PROY/.claude/commands/plan.md" ]
  [ -f "$PROY/.claude/commands/mio.md" ]
  grep -qxF '@.agents/rules/stibios-base.md' "$PROY/CLAUDE.md"
  [ "$(grep -c 'stibios-base.md' "$PROY/CLAUDE.md")" -eq 1 ]
  grep -qF '`.agents/rules/stibios-base.md`' "$PROY/AGENTS.md"
  [ "$(grep -cF '`/plan`' "$PROY/CLAUDE.md")" -eq 0 ]
  grep -qF '`/planificar`, `/tareas`' "$PROY/CLAUDE.md"
  run doctor
  [ "$status" -eq 0 ]
  [[ "$output" != *"menciona /plan"* ]]
}

@test "--modulos sin valor instala solo el nucleo" {
  run instalar --modulos ""
  [ "$status" -eq 0 ]
  [ "$(ls "$PROY/.claude/agents" | tr '\n' ' ')" = "pr-reviewer.md " ]
  [ ! -f "$PROY/DESIGN.md" ]
  [ ! -f "$PROY/.mcp.json" ]
  ! grep -q 'Diseño y UI' "$PROY/.agents/rules/stibios-base.md"
}

@test "--modulos seguridad instala el agente de seguridad y su regla" {
  run instalar --modulos seguridad
  [ -f "$PROY/.claude/agents/seguridad.md" ]
  [ ! -f "$PROY/.claude/agents/frontend.md" ]
  grep -q 'Revisión de seguridad' "$PROY/.agents/rules/stibios-base.md"
}

@test "agentes_por_area: si instala backend y los agentes por área de los módulos activos" {
  instalar >/dev/null
  config agentes_por_area si
  run instalar
  [ "$status" -eq 0 ]
  [ "$(ls "$PROY/.claude/agents" | tr '\n' ' ')" = "backend.md devops.md frontend.md pr-reviewer.md seguridad.md " ]
}

@test "agentes_por_area con valor no válido: error" {
  printf 'agentes_por_area: quizas\n' > "$PROY/stibios.config.yml"
  run instalar
  [ "$status" -eq 1 ]
  [[ "$output" == *"agentes_por_area: 'quizas'"* ]]
}

@test "la configuración existente no se sobrescribe y --modulos avisa" {
  instalar >/dev/null
  config prefijo_ticket KAN
  run instalar --modulos ""
  [ "$status" -eq 0 ]
  [[ "$output" == *"se ignora"* ]]
  grep -q '^prefijo_ticket: KAN' "$PROY/stibios.config.yml"
  grep -q '^modulos: ui, seguridad, devops' "$PROY/stibios.config.yml"
}

@test "configuración inválida: falla con todos los errores y no instala" {
  printf 'modulos: foo\ntracker: x\n' > "$PROY/stibios.config.yml"
  run instalar
  [ "$status" -eq 1 ]
  [[ "$output" == *"modulos: 'foo'"* ]]
  [[ "$output" == *"tracker: 'x'"* ]]
  [ ! -d "$PROY/.claude/agents" ]
}

@test "opción desconocida o ruta inexistente fallan" {
  run instalar --nada
  [ "$status" -eq 1 ]
  run "$KIT/scripts/install.sh" "$BATS_TEST_TMPDIR/no-existe"
  [ "$status" -eq 1 ]
}

@test "es idempotente: una segunda instalación no cambia nada" {
  instalar >/dev/null
  antes="$(cd "$PROY" && find . -path ./.git -prune -o -type f -print | sort | while IFS= read -r f; do cksum < "$f"; done)"
  instalar >/dev/null
  despues="$(cd "$PROY" && find . -path ./.git -prune -o -type f -print | sort | while IFS= read -r f; do cksum < "$f"; done)"
  [ "$antes" = "$despues" ]
}

@test "un agente editado a mano se conserva; --force-agents lo restaura" {
  instalar >/dev/null
  echo "cambio local" >> "$PROY/.claude/agents/pr-reviewer.md"
  instalar >/dev/null
  grep -q 'cambio local' "$PROY/.claude/agents/pr-reviewer.md"
  instalar --force-agents >/dev/null
  ! grep -q 'cambio local' "$PROY/.claude/agents/pr-reviewer.md"
}

@test "AGENTS.md, DESIGN.md y CLAUDE.md existentes no se tocan; se añaden los imports" {
  echo "# mi agents" > "$PROY/AGENTS.md"
  echo "# mi design" > "$PROY/DESIGN.md"
  echo "# mi claude" > "$PROY/CLAUDE.md"
  instalar >/dev/null
  [ "$(cat "$PROY/AGENTS.md")" = "# mi agents" ]
  [ "$(cat "$PROY/DESIGN.md")" = "# mi design" ]
  grep -qxF '@.agents/rules/stibios-base.md' "$PROY/CLAUDE.md"
  grep -qxF '@AGENTS.md' "$PROY/CLAUDE.md"
  instalar >/dev/null
  [ "$(grep -c '@AGENTS.md' "$PROY/CLAUDE.md")" -eq 1 ]
}

@test "las plantillas sustituyen el nombre del proyecto" {
  instalar >/dev/null
  grep -q 'proyecto' "$PROY/AGENTS.md"
  grep -q '{{FRONT}}' "$PROY/AGENTS.md"
}

@test ".mcp.json: lo del proyecto manda y se conservan las demás claves" {
  echo '{"mcpServers":{"x":{"command":"a"},"playwright":{"command":"propio"}},"otro":1}' > "$PROY/.mcp.json"
  run instalar --con-refero
  [ "$status" -eq 0 ]
  [ "$(jq -r '.mcpServers.playwright.command' "$PROY/.mcp.json")" = "propio" ]
  [ "$(jq -r '.mcpServers.x.command' "$PROY/.mcp.json")" = "a" ]
  [ "$(jq -r '.otro' "$PROY/.mcp.json")" = "1" ]
  jq -e '.mcpServers.refero' "$PROY/.mcp.json" >/dev/null
}

@test ".mcp.json no se reescribe si no hay cambios (sin ruido de formato)" {
  printf '{"mcpServers":{"playwright":{"command":"npx","args":["-y","@playwright/mcp@0.0.85"]}}}\n' > "$PROY/.mcp.json"
  antes="$(cksum < "$PROY/.mcp.json")"
  instalar >/dev/null
  [ "$antes" = "$(cksum < "$PROY/.mcp.json")" ]
}

@test "--con-refero sin el módulo ui avisa y no toca .mcp.json" {
  run instalar --modulos "" --con-refero
  [ "$status" -eq 0 ]
  [[ "$output" == *"necesita el módulo ui"* ]]
  [ ! -f "$PROY/.mcp.json" ]
}

@test "tracker jira añade el MCP de Atlassian; github no añade ninguno" {
  instalar --modulos "" >/dev/null
  config tracker jira
  instalar >/dev/null
  jq -e '.mcpServers.atlassian' "$PROY/.mcp.json" >/dev/null
  rm "$PROY/.mcp.json"
  config tracker github
  instalar >/dev/null
  [ ! -f "$PROY/.mcp.json" ]
}

@test "base.md refleja la configuración" {
  instalar >/dev/null
  config rama_principal develop
  config prefijo_ticket KAN
  config formato_rama '"feature/{ticket}-{descripcion}"'
  config quien_abre_pr agente
  config firmas permitir
  config tracker jira
  instalar >/dev/null
  b="$PROY/.agents/rules/stibios-base.md"
  grep -q 'desde `develop`' "$b"
  grep -q 'feature/kan-123-configurar-subagentes' "$b"
  grep -q 'el agente abre la PR contra `develop`' "$b"
  grep -q 'Se permiten firmas' "$b"
  grep -q 'gestionan en Jira con el prefijo `KAN-<n>`' "$b"
  ! grep -q '{{' "$b"
}

@test "instala el hook de solo lectura ejecutable y la skill del verificador no hereda los hooks" {
  instalar >/dev/null
  [ -x "$PROY/.claude/hooks/solo-lectura.sh" ]
  cmp -s "$KIT/hooks/solo-lectura.sh" "$PROY/.claude/hooks/solo-lectura.sh"
  ! grep -q 'hooks:' "$PROY/.agents/skills/pr-reviewer/SKILL.md"
  [ "$(sed -n 2p "$PROY/.agents/skills/pr-reviewer/SKILL.md")" = "name: pr-reviewer" ]
}
