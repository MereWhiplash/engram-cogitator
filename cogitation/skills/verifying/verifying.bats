#!/usr/bin/env bats
# Structural smoke test for the verifying skill.
# Run from the repo root: bats cogitation/skills/verifying/verifying.bats

@test "verifying has a property-holds claim requiring checker output and zero escapes" {
  run cat cogitation/skills/verifying/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"Property holds"* ]]
  [[ "$output" == *"checkCommand"* ]]
  [[ "$output" == *"zero escapes"* ]]
}
