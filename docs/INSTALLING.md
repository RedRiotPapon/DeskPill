# Install DeskPill

Download **DeskPill-2.5.1-setup.exe** from [Releases](https://github.com/RedRiotPapon/DeskPill/releases/latest), then double-click it. Setup installs for your Windows account without requiring administrator access.

- A Start menu shortcut is included. Desktop shortcut and **Start with Windows** are optional.
- Choose **Launch DeskPill** at the end, or open it from Start later.
- Settings, connections and optional speech packs stay in `%LOCALAPPDATA%\DeskPill`, separate from the installed program.
- To upgrade, exit DeskPill from its tray menu and run the newer installer. Your profile stays saved.
- Uninstall through Windows **Installed apps**. Keep your profile, or explicitly choose to remove settings, connections, downloaded models and cached updates too. Silent uninstallation keeps data by default.

**Check for updates** downloads and verifies a newer installer when available. Open its download folder and run Setup when ready; DeskPill never runs downloaded code automatically. Older releases with only a portable ZIP remain supported.

The portable ZIP is still available: extract it and keep both executables together. Both editions use the same profile and cannot run simultaneously. The app and installer are currently unsigned, so Windows may display a publisher warning. Windows 10/11 x64 and .NET Framework 4.8 are required.

## Build the installer

Install [Inno Setup 6](https://jrsoftware.org/isdl.php), then run:

```powershell
.\build.ps1
.\installer.ps1 -SkipBuild
# Or point to a portable compiler:
.\installer.ps1 -SkipBuild -Compiler C:\Tools\InnoSetup\ISCC.exe
.\package.ps1 -SkipBuild # optional portable ZIP
```

Release builds use the Inno Setup compiler already included on GitHub's Windows runner. The workflow publishes both packages as build artifacts after running the isolated installer lifecycle checks.

`installer/DeskPill.iss` lists every shipped file explicitly. It excludes research artifacts and profile data. The installer has a stable per-user identity so upgrades replace the existing installation. Setup asks you to close the running app before replacing files; it never forcibly kills DeskPill or installs speech models.

For deployment, silent Setup supports standard Inno Setup options such as `/VERYSILENT /SUPPRESSMSGBOXES /NORESTART`, and `/TASKS="startup,desktopicon"`. Silent uninstall keeps user data unless explicitly passed `/REMOVEDATA=1`.
