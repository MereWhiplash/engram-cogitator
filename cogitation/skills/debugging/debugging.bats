#!/usr/bin/env bats
# Structural smoke test for the debugging skill.
# Run from the repo root: bats cogitation/skills/debugging/debugging.bats

@test "debugging treats a bug in proven code as a spec gap" {
  run cat cogitation/skills/debugging/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"spec gap"* ]]
  [[ "$output" == *"@proving"* ]]
}
