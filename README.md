# Codex Personal Rules

This private GitHub repository is the cloud source of truth for the personal Codex rule system.

## Automatic sync

`Sync-Rules.ps1 -InstallAutoSync` performs the one-time setup for each Windows computer: it checks GitHub CLI authentication, configures Git to use `gh`, pulls and installs the latest rules, then registers a hidden current-user logon task. The task checks every five minutes, installs cloud updates, and pushes stable changes made in this clone after they have remained unchanged for 60 seconds.

The cloud clone at `%USERPROFILE%\codex-personal-rules` is the edit location. The local `.codex/AGENTS.md`, `.cursor/rules`, `.agents/skills`, project hold copy, and Desktop folder are managed runtime/readable copies. Changes made only in those installed copies are not published.

### First setup on another Windows computer

1. Install Git and GitHub CLI, then sign in to the GitHub account that has access to this private repository:

   ```powershell
   gh auth login
   ```

2. Clone and install once:

   ```powershell
   gh repo clone 3047969285/codex-personal-rules "$env:USERPROFILE\codex-personal-rules"
   & "$env:USERPROFILE\codex-personal-rules\Sync-Rules.ps1" -InstallAutoSync
   ```

After that, sync runs automatically at login and every five minutes while the user is signed in and online. It retries after temporary network failures. If two computers edit the same file concurrently, it leaves both versions intact and records a conflict in `%LOCALAPPDATA%\CodexPersonalRules\sync.log` for manual resolution.

## Contents

- `AGENTS.md`: global Codex routing instructions
- `rules/`: authoritative rule source and manifest
- `skills/`: the five personal rule-routing skills
- `desktop-mirror/`: organized human-readable desktop copy
- `Sync-Rules.ps1`: manual sync utility, background worker, and per-computer installer

## Privacy

This repository contains private personal preferences. Keep it private and do not add credentials or sensitive project data.
