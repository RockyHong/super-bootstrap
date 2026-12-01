---
description: "Skill-edit test-surface routing — behavior-shaping prose in a shipped skill takes a failing micro-test (RED) only when its effect is in doubt; mechanical edits ride audit-harness-edits + /release checks"
paths:
  - "plugins/*/skills/**"
---

# Skill Authoring — Test-Surface Routing

You are editing a shipped skill. Route by what the edit changes:

- **Behavior-shaping content** — gates, protocol steps, disciplines, trigger
  descriptions, anything a consuming agent obeys → run a RED first when the
  wording's effect is in doubt or contested: micro-test it against a
  no-guidance control. A fix the user ruled or a second occurrence of one
  failure lands on the audit alone.
- **Mechanical edits** — typo, path/link fix, version string, formatting → no
  behavior surface; `audit-harness-edits` + the `/release` dispatch-shell
  check cover it.

Contract-shaped sections (an IO contract or dispatch spec another agent
authors from) ship only after a cold dry-run: a fresh agent authors the
executable from the section text alone; every guess it must make is a gap in
the section to patch. Full: `~/.claude/guidelines/axiom-principles/skill-authoring.md`
§ Cold dry-run gate.
