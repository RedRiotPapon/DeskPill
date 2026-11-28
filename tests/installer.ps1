param([Parameter(Mandatory=$true)][string]$Compiler)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$identity = 'DeskPill-InstallerTest-' + [Guid]::NewGuid().ToString('N')
$sandbox = Join-Path $env:TEMP $identity
$profile = Join-Path $env:LOCALAPPDATA $identity
$install = Join-Path $sandbox 'installed'
$group = Join-Path ([Environment]::GetFolderPath('Programs')) $identity
$runKey = 'Software\Microsoft\Windows\CurrentVersion\Run'
$uninstallKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\' + $identity + '_is1'
$registry = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::CurrentUser,[Microsoft.Win32.RegistryView]::Registry32)
New-Item -ItemType Directory -Path $sandbox | Out-Null
$checks = 0
function Check($condition, $message) {
    if (!$condition) { throw $message }
    $script:checks++
    Write-Host "PASS $message"
}
function RunHidden([string]$file, [string[]]$arguments) {
    $process = Start-Process -FilePath $file -ArgumentList $arguments -PassThru -WindowStyle Hidden -Wait
    if ($process.ExitCode -ne 0) { throw "Installer fixture exited $($process.ExitCode); inspect the sandbox log." }
}
function CompileFixture([string]$version) {
    & $Compiler '/Q' ("/DAppVersion=$version") ("/DProductName=$identity") ("/DProductId=$identity") ("/DProfileName=$identity") ("/DStartupValue=$identity") ("/DInstanceMutex=Local\$identity") ("/O$sandbox") '/Fsetup' (Join-Path $root 'installer/DeskPill.iss')
    if ($LASTEXITCODE -ne 0) { throw 'Installer fixture compilation failed' }
}
function WaitUninstalled {
    $deadline = [DateTime]::UtcNow.AddSeconds(15)
    do {
        $key = $registry.OpenSubKey($uninstallKey)
        $registered = $null -ne $key
        if ($key) { $key.Dispose() }
        if (!$registered -and !(Test-Path -LiteralPath (Join-Path $install 'unins000.exe'))) { return }
        Start-Sleep -Milliseconds 100
    } while ([DateTime]::UtcNow -lt $deadline)
    throw 'Uninstaller child process did not finish cleanup'
}
try {
    CompileFixture '2.5.0'
    $setup = Join-Path $sandbox 'setup.exe'
    RunHidden $setup @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART',('/DIR="'+$install+'"'),('/GROUP="'+$identity+'"'),'/TASKS="startup"',('/LOG="'+(Join-Path $sandbox 'install.log')+'"'))
    foreach ($file in @('DeskPill.exe','DeskPill.Speech.exe')) {
        Check ((Get-FileHash (Join-Path $install $file)).Hash -eq (Get-FileHash (Join-Path $root ('bin/'+$file))).Hash) "Installed $file matches the built payload"
    }
    Check (Test-Path -LiteralPath (Join-Path $group ($identity+'.lnk'))) 'Start menu shortcut is installed'
    $key = $registry.OpenSubKey($runKey)
    try { Check ($key.GetValue($identity) -eq ('"'+(Join-Path $install 'DeskPill.exe')+'"')) 'Opt-in startup targets the installed copy with quotes' } finally { $key.Dispose() }
    $key = $registry.OpenSubKey($uninstallKey)
    try { Check ($null -ne $key -and $key.GetValue('DisplayVersion') -eq '2.5.0') 'Windows receives a per-user uninstall entry' } finally { if ($key) { $key.Dispose() } }
    New-Item -ItemType Directory -Path $profile | Out-Null
    Set-Content -LiteralPath (Join-Path $profile 'fixture.txt') -Value 'keep my preferences'
    CompileFixture '2.5.1'
    RunHidden $setup @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/TASKS=""')
    Check ((Get-Content (Join-Path $profile 'fixture.txt')) -eq 'keep my preferences') 'Upgrade preserves the profile'
    $key = $registry.OpenSubKey($uninstallKey)
    try { Check ($key.GetValue('DisplayVersion') -eq '2.5.1' -and $key.GetValue('Inno Setup: App Path') -eq $install) 'Upgrade reuses the registered install directory and identity' } finally { $key.Dispose() }
    $key = $registry.OpenSubKey($runKey,$true)
    try {
        Check ($null -eq $key.GetValue($identity)) 'Explicitly unchecking startup removes the test entry'
        $key.SetValue($identity,'"C:\OtherCopy\DeskPill.exe"')
    } finally { $key.Dispose() }
    RunHidden (Join-Path $install 'unins000.exe') @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART')
    WaitUninstalled
    Check (Test-Path -LiteralPath (Join-Path $profile 'fixture.txt')) 'Uninstall keeps the profile by default'
    Check (!(Test-Path -LiteralPath (Join-Path $install 'DeskPill.exe'))) 'Uninstall removes the installed payload'
    Check (!(Test-Path -LiteralPath (Join-Path $group ($identity+'.lnk')))) 'Uninstall removes its shortcut'
    $key = $registry.OpenSubKey($runKey)
    try { Check ($key.GetValue($identity) -eq '"C:\OtherCopy\DeskPill.exe"') 'Uninstall preserves startup owned by another copy' } finally { $key.Dispose() }
    RunHidden $setup @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART',('/DIR="'+$install+'"'),'/TASKS="startup"')
    RunHidden (Join-Path $install 'unins000.exe') @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/REMOVEDATA=1')
    WaitUninstalled
    Check (!(Test-Path -LiteralPath $profile)) 'Explicit remove-data uninstall deletes only the fixture profile'
    $key = $registry.OpenSubKey($runKey)
    try { Check ($null -eq $key.GetValue($identity)) 'Uninstall removes startup owned by the installed copy' } finally { $key.Dispose() }
    Write-Host "Installer lifecycle: $checks passed"
} finally {
    # Cleanup is restricted to this randomly named fixture, never the real DeskPill identity.
    $key = $registry.OpenSubKey($runKey,$true)
    if ($key) { try { $key.DeleteValue($identity,$false) } finally { $key.Dispose() } }
    $registry.DeleteSubKeyTree($uninstallKey,$false)
    $registry.Dispose()
    foreach ($entry in @(@($sandbox,$env:TEMP),@($profile,$env:LOCALAPPDATA),@($group,[Environment]::GetFolderPath('Programs')))) {
        $target = [IO.Path]::GetFullPath($entry[0])
        $parent = [IO.Path]::GetFullPath($entry[1]).TrimEnd('\') + '\'
        if (!$target.StartsWith($parent,[StringComparison]::OrdinalIgnoreCase) -or (Split-Path $target -Leaf) -ne $identity) { throw 'Unexpected fixture cleanup path' }
        if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Recurse -Force }
    }
}
