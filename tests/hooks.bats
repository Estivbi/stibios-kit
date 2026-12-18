#!/usr/bin/env bats
# Hook de solo lectura de los verificadores (hooks/solo-lectura.sh).

load test_helper

# llamada <comando>: simula la entrada JSON de PreToolUse para Bash y ejecuta el hook.
llamada() {
  local json
  json="$(jq -n --arg c "$1" '{hook_event_name: "PreToolUse", tool_name: "Bash", tool_input: {command: $c}}')"
  run bash -c 'printf "%s" "$1" | "$2"' _ "$json" "$KIT/hooks/solo-lectura.sh"
}

@test "deja pasar tests, linter y lecturas" {
  for c in "npm test" "cargo test 2>&1 | tail -n 20" "npm ci && npm run lint" \
           "git diff main...HEAD" "git log -p --stat" "git --no-pager diff" "git -C . log" \
           "git branch -a" "grep -rn 'a > b' src" "sed -n 1,5p f" "ls >/dev/null 2>&1" \
           "gh pr view 3" "gh api repos/o/r/pulls"; do
    llamada "$c"
    [ "$status" -eq 0 ] || { echo "bloqueado sin motivo: $c"; return 1; }
  done
}

@test "bloquea con código 2 lo que escribe" {
  for c in "echo hola > a.txt" "cat x >> y" "rm -rf src" "sed -i 's/a/b/' f" "perl -pi -e s/a/b/ f" \
           "tee salida" "xargs rm < lista" "echo \$(touch x)" "git commit -m x" "git -C . commit -m x" \
           "npm test && git push" "git branch -D vieja" "git checkout -- f" "gh pr create --fill" \
           "gh api -X POST repos/o/r/issues" "cargo add serde" "npm install left-pad"; do
    llamada "$c"
    [ "$status" -eq 2 ] || { echo "no bloqueado: $c"; return 1; }
  done
}

@test "explica el motivo al verificador" {
  llamada "git push"
  [ "$status" -eq 2 ]
  [[ "$output" == *"hook de solo lectura"* ]]
  [[ "$output" == *"agente principal"* ]]
}

@test "sin comando no decide nada" {
  run bash -c 'printf "{}" | "$1"' _ "$KIT/hooks/solo-lectura.sh"
  [ "$status" -eq 0 ]
}
