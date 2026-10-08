# Codex Personal Rules

This private repository is the cloud source of truth for the personal Codex rule system.

## Contents

- AGENTS.md: global Codex routing instructions
- rules/: authoritative rule source and manifest
- skills/: the five personal rule-routing skills
- desktop-mirror/: organized human-readable desktop copy

## Install or update on Windows

1. Authenticate to GitHub and clone this private repository.
2. Run Sync-Rules.ps1 from the clone.
3. Start a new Codex task if the current task does not reload global instructions.

The sync script pulls the latest committed revision, then copies the global entry, rule source, personal skills, and desktop mirror into their local locations. It does not delete local files.

## Publish an update

Edit the files in this clone, review the diff, then commit and push. On other computers, run Sync-Rules.ps1 to apply the latest cloud version. Changes made directly in the installed local folders are not automatically pushed.

## Privacy

This repository contains private personal preferences. Keep it private and do not make it public.