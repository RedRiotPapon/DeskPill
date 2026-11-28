# Installer design

Approved scope: offer an installer as the primary download, keep portable, add shortcuts, optional startup/launch, preserve upgrades and offer profile removal on uninstall. Publish to GitHub.

Use Inno Setup 6 for a per-user Windows x64 installer. It provides native setup/uninstall and needs no added runtime. MSI would add maintenance complexity for this small dependency-free app. A self-written installer would duplicate Windows integration and rollback machinery.

Install executables under LocalAppData/Programs/DeskPill; keep the existing profile under LocalAppData/DeskPill. Explicit payload allowlists exclude research and user data. A stable app identity supports upgrades. Block replacement while the app is running. Startup uses the same quoted HKCU Run entry as the app and reflects its current value. Remove startup on uninstall only if this installed copy owns it. Profile deletion is explicit; silent uninstall keeps data by default.

Manual update checks prefer the exact official setup asset, retaining all size/SHA256/URL checks and ZIP fallback. Downloads never execute automatically. Keep existing app UX and optional services unchanged.

Validation uses a separate random installer identity, profile, startup value, shortcut and install folder. No public DeskPill downloads or visible app interaction.
