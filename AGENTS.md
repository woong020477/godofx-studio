# GodoFX Studio

Read [SKILL.md](SKILL.md) for the VFX workflow and README.md for editor controls. Run `python3 harness/run.py check` after code changes and render an example for visual changes. Preserve user assets and manual edits. Keep private inputs in local/ and generated artifacts in output/. Never commit private media, caches or credentials.

Edit the root SKILL.md and run `python3 harness/sync_skills.py` to refresh the agent copies. Verify with `python3 harness/sync_skills.py --check`.
