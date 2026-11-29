# BUG-m6tp — Doctrine migration keeps a takes-over table row as a lone headerless row duplicating the doctrine row

**Logged:** 2026-11-29 · **Source:** device note from `magnetized-remake` (handoff, 2026-11-29T06:12:25Z), a legacy → split migration + 5.10.2 → 7.4.0 re-sync of a consumer Godot repo
**Problem:** `harness-bootstrap` § Doctrine migration step 5 carries each kept line "whole and unreworded" under its label line, and `line-coverage.sh` checks for it. When the kept line is a table row (cluster-routing row 9 with a repo-specific `(verify cadence: …)` pointer), the additions section ends with a lone `| 9 | … |` with no header or separator: it renders as plain text and repeats every cell of the doctrine row except the delta. A cold audit in the consumer flagged both. (scope per the magnetized-remake note, unconfirmed)
**Area:** `plugins/super-bootstrap/skills/harness-bootstrap/SKILL.md` § Doctrine migration; its `line-coverage.sh`
**Prior:** Let the label carry the table header + separator for a row-class kept line, or let a takes-over row state only its delta with `line-coverage.sh` accepting a declared delta form (the note's two shapes).
