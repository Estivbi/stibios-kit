#!/usr/bin/env bats
load test_helper

setup() { setup_proyecto; }

@test "proyecto recién instalado: sin errores, con aviso de placeholders" {
  instalar >/dev/null
  run doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"AGENTS.md tiene"*"sin rellenar"* ]]
  [[ "$output" == *"base.md al día"* ]]
  [[ "$output" == *"0 error(es)"* ]]
}

@test "sin stibios.config.yml: error" {
  run doctor
  [ "$status" -eq 1 ]
  [[ "$output" == *"falta stibios.config.yml"* ]]
}

@test "configuración inválida: error con el motivo" {
  instalar >/dev/null
  config firmas si
  run doctor
  [ "$status" -eq 1 ]
  [[ "$output" == *"firmas: 'si'"* ]]
}

@test "base.md editada a mano: aviso" {
  instalar >/dev/null
  echo "extra" >> "$PROY/.agents/rules/stibios-base.md"
  run doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"stibios-base.md desactualizada"* ]]
}

@test "CLAUDE.md sin imports: error" {
  instalar >/dev/null
  echo "# vacío" > "$PROY/CLAUDE.md"
  run doctor
  [ "$status" -eq 1 ]
  [[ "$output" == *"no importa @AGENTS.md"* ]]
}

@test "falta un agente: error" {
  instalar >/dev/null
  rm "$PROY/.claude/agents/pr-reviewer.md"
  run doctor
  [ "$status" -eq 1 ]
  [[ "$output" == *"falta el agente pr-reviewer"* ]]
}

@test "agentes retirados de un proyecto con v0.1.0: aviso, no error" {
  instalar >/dev/null
  touch "$PROY/.claude/agents/arquitecto.md" "$PROY/.claude/agents/documentacion.md"
  run doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"el agente arquitecto ya no forma parte del kit"* ]]
  [[ "$output" == *"el agente documentacion ya no forma parte del kit"* ]]
}

@test "agentes por área sin agentes_por_area: aviso" {
  instalar >/dev/null
  touch "$PROY/.claude/agents/backend.md"
  run doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"el agente backend sigue en el proyecto pero agentes_por_area no está activo"* ]]
}

@test "agente de un módulo desactivado: aviso" {
  instalar >/dev/null
  config agentes_por_area si
  instalar >/dev/null
  config modulos devops
  instalar >/dev/null
  run doctor
  [[ "$output" == *"el agente frontend sigue en el proyecto pero su módulo está desactivado"* ]]
  [[ "$output" == *"el agente seguridad sigue en el proyecto pero su módulo está desactivado"* ]]
}

@test ".mcp.json inválido: error; con @latest: aviso" {
  instalar >/dev/null
  echo '{' > "$PROY/.mcp.json"
  run doctor
  [ "$status" -eq 1 ]
  [[ "$output" == *".mcp.json no es JSON válido"* ]]
  echo '{"mcpServers":{"playwright":{"command":"npx","args":["-y","@playwright/mcp@latest"]}}}' > "$PROY/.mcp.json"
  run doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"usa @latest"* ]]
}

@test "tracker jira sin MCP de Atlassian: aviso" {
  instalar --modulos "" >/dev/null
  config tracker jira
  run doctor
  [[ "$output" == *"sin MCP 'atlassian'"* ]]
}

@test "herramientas del backlog desactualizadas: aviso" {
  instalar >/dev/null
  echo "# x" >> "$PROY/.agents/stibios/backlog.sh"
  run doctor
  [[ "$output" == *"backlog.sh desactualizado"* ]]
}

@test "backlog con errores: doctor falla" {
  instalar >/dev/null
  backlog nuevo "Algo" subtarea >/dev/null
  run doctor
  [ "$status" -eq 1 ]
  [[ "$output" == *"backlog → "* ]]
}

@test "versión del kit distinta de la instalada: aviso" {
  instalar >/dev/null
  echo "v0.0.0" > "$PROY/.agents/stibios/.kit-version"
  run doctor
  [[ "$output" == *"el kit actual es"* ]]
}

@test "proyecto con la estructura de la v0.2.0: error que pide migrar" {
  instalar >/dev/null
  mkdir -p "$PROY/.claude/stibios" && echo x > "$PROY/.claude/stibios/base.md"
  run doctor
  [ "$status" -eq 1 ]
  [[ "$output" == *"estructura de la v0.2.0"* ]]
}

@test "falta una skill del flujo: error" {
  instalar >/dev/null
  rm -r "$PROY/.agents/skills/spec"
  run doctor
  [ "$status" -eq 1 ]
  [[ "$output" == *"falta la skill spec en .agents/skills/"* ]]
}

@test "CLAUDE.md que aún menciona /plan o /tasks: aviso" {
  instalar >/dev/null
  printf -- '- Usa `/plan` y `/tasks`.\n' >> "$PROY/CLAUDE.md"
  run doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"CLAUDE.md menciona /plan"* ]]
  [[ "$output" == *"CLAUDE.md menciona /tasks"* ]]
}

@test "falta el hook de solo lectura: error" {
  instalar >/dev/null
  rm "$PROY/.claude/hooks/solo-lectura.sh"
  run doctor
  [ "$status" -eq 1 ]
  [[ "$output" == *"falta .claude/hooks/solo-lectura.sh"* ]]
}

@test "verificador de una versión anterior sin hook: aviso" {
  instalar >/dev/null
  printf -- '---\nname: pr-reviewer\ndescription: x\ntools: Read\n---\n' > "$PROY/.claude/agents/pr-reviewer.md"
  run doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"el agente pr-reviewer no declara el hook de solo lectura"* ]]
}

@test "sin confianza aceptada en Claude Code: aviso de que el hook no se carga" {
  instalar >/dev/null
  run doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"no consta que hayas aceptado la confianza"* ]]
}

@test "confianza aceptada en la carpeta: hook OK" {
  instalar >/dev/null
  confiar "$PROY"
  run doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"confianza en la carpeta aceptada"* ]]
  [[ "$output" != *"no consta que hayas aceptado la confianza"* ]]
}

@test "confianza solo en una carpeta superior: aviso (Claude Code no la hereda para los hooks)" {
  instalar >/dev/null
  confiar "$(dirname "$PROY")"
  run doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"no consta que hayas aceptado la confianza"* ]]
}
