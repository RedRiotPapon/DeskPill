# Installer implementation plan

Goal: publish DeskPill Setup alongside portable without changing the normal notch UX.
Architecture: explicit Inno Setup payload; shared app startup registration; existing verified updater supports installer and ZIP.
Tech stack: Inno Setup 6, PowerShell, C# 5/.NET Framework 4.8.

- [x] Add installer definition, build entry point and isolated install/upgrade/uninstall tests.
- [x] Add failing installer-selection test, then extend updater validation and ready-state guidance.
- [x] Sync installer startup choices at app launch; verify ownership matching with pure fixtures.
- [x] Update version, primary README download, installation guide and CI packaging.
- [ ] Run background suites, inspect packaged payload and review the final diff.
- [ ] Commit, push, publish both release assets and verify GitHub metadata without downloading assets.
