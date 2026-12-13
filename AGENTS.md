# Repository Working Language Rules

- Write conversations with the user, feature plans, and status reports in Korean unless the user requests another language.
- `README.md` is the English document and `README-ko.md` is its Korean counterpart. They must have the same meaning and strength, structure, commands, paths, identifiers, and constraints. Neither language is a fixed source.
- For an existing tracked README pair, after modifying the intended source and before translating the counterpart, snapshot both files' `git status --short` output and filesystem mtimes once. A normal modification candidate is a file with exactly ` M`, `M `, or `MM` status. If only one file is a candidate, use it as the source; if both are candidates, use the file with the newer mtime as the source.
- A clean README pair is not a synchronization target. If the mtimes are equal or either file has an `A`, `D`, `R`, `U`, untracked, or other non-`M` change, do not select a source arbitrarily; stop and obtain the user's explicit choice.
- Keep the README source selection fixed until that synchronization task finishes. Do not select it again even if status or mtime changes after saving the counterpart; if an unexpected change occurs, stop rather than overwrite it.
- Translate the README counterpart with the same meaning and strength, preserving commands, paths, identifiers, enum values, and YAML/JSON keys exactly. Compare the complete documents, then pass `tests/test-readme-sync.sh`. This test does not replace semantic review.
- `skills-ko/<skill>/SKILL.md` and `skills/<skill>/SKILL.md` are Korean and English counterparts with the same meaning and strength. Neither language is a fixed source.
- When modifying behavior in an existing tracked skill pair, snapshot both files' `git status --short` output and filesystem mtimes once before translation. A normal modification candidate is a file with exactly ` M`, `M `, or `MM` status. If only one file is a candidate, use it as the source; if both are candidates, use the file with the newer mtime as the source.
- A clean pair is not a synchronization target. If the mtimes are equal or either file has an `A`, `D`, `R`, `U`, untracked, or other non-`M` change, do not select a source arbitrarily; stop and obtain the user's explicit choice.
- Keep the source selection fixed until that synchronization task finishes. Do not select it again even if mtime or Git status changes after saving the counterpart; if the source file or related state changes unexpectedly, stop rather than overwrite it.
- If the selected source is Korean, translate the corresponding English file; if it is English, translate the corresponding Korean file with the same meaning and strength. Preserve commands, paths, identifiers, enum values, and YAML/JSON keys exactly.
- Installed artifacts under `skills/` must contain English ASCII text only. Do not copy Korean counterparts or development-only files into `skills/`.
- After completing the translation and comparing both documents, run `scripts/record-skill-sync.sh`, then pass `scripts/check-skill-sync.sh` and the related tests. Recording checksums does not replace translation.
- Do not edit or delete `skills-ko/.sync-state.sha256` directly. If the state is damaged, restore it from Git and record it again.
- Do not edit globally installed copies directly. Change the repository sources, verify and integrate them, and then update the installed copies with the installation script.

# Managing global skills

For installation, updates, checks and removal, inspect existing managed copies
under `$CODEX_HOME/skills`, `~/.codex/skills` and `~/.agents/skills`. Use an
explicit target when given. Ask which location to manage if several exist.
Use the repository's `scripts/install-global-skills` or `scripts/uninstall-global-skills`
with `.sh` on Linux/macOS and `.ps1` in Windows PowerShell. Verify installs
with `--check` or `-Check` and removals by checking that all three managed
names are absent. Report the target, changes and backup location. If a script
fails, diagnose it without bypassing checks or manually editing installed copies.
