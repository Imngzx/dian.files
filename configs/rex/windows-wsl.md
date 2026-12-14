# Rex on Windows + WSL 2 Notes

Troubleshooting notes and permanent Windows startup setup for running WSL 2 (`archlinux`) inside Superlogical Rex on Windows 10 (`19045`).

## Symptoms

- Opening WSL inside Rex prints `wsl: Failed to translate 'C:\...'` for Windows `PATH` entries, and `/mnt/c` (plus other drives) are not mounted (`drvfs`).
- On WSL `3.0.5.0`: WSL only opens once in Rex; the 2nd and further attempts hang (~30s timeout) until `wsl --shutdown`.
- Upstream WSL issue: https://github.com/microsoft/WSL/issues/42044 (*drvfs mounts hang (`vsock_connect`) when the VM is started with a `runas /trustlevel` restricted token*).

## Root Cause

1. This Windows machine runs as the built-in `Administrator` account (`-500`) with **UAC disabled (`EnableLUA = 0`)**, so `rexapp.exe` and PowerShell always run elevated (`High` integrity `S-1-16-12288`).
2. When `rexapp.exe --tray --start-server` (or `rex server start`) runs from an elevated process, Rex intentionally de-elevates its default server (`\\.\pipe\rex-<SID>`) using a **restricted token** (`BUILTIN\Administrators` marked `DenyOnly`, `Medium` integrity `S-1-16-8192`, `Elevated=0`, `HasRestrictions=1`).
   - Rex's separate `--elevated` server (`\\.\pipe\rex-<SID>-<hash>`, under `AppData\Local\rex\run-admin`) keeps an unrestricted token (`HasRestrictions=0`).
3. Cold-starting WSL from the restricted-token default Rex server triggers WSL #42044:
   - On WSL `3.0.5.0`: `drvfs` hangs on `vsock_connect`, breaking subsequent WSL launches until `wsl --shutdown`.
   - On WSL `3.0.1.0` (Windows 10 `19045`): the hang on 2nd/3rd launches is gone, **but** `/mnt/*` still fails to mount (`wsl: Failed to translate ...`) when cold-started under the restricted token.
   - Starting the default Rex server **without** a restricted token fixes both issues completely.

### Why `rex server install --user` (non-admin pwsh) didn't apply here

The common workaround is running `rex server install --user` in a **non-admin** PowerShell so Rex starts under a standard non-elevated, unrestricted UAC token. Because `EnableLUA = 0` on the built-in `Administrator` account has no non-admin PowerShell, Rex's own launcher still sees an elevated token and de-elevates into a restricted token.

Also note: you do **not** need to install `rex server` inside WSL itself for normal Windows + WSL usage.

## Permanent Fix (Windows Startup Launcher)

Instead of letting `rexapp.exe --tray --start-server` spawn a restricted-token server, start `rex.exe server run` directly on login (hidden, no window flash, unrestricted token) and then launch `rexapp.exe --tray`.

### 1. Launcher script

Location on Windows: `%LOCALAPPDATA%\rex\start-rex-unrestricted.vbs`

Get your account SID with `whoami /user` in PowerShell, and replace `<USER_SID>` below:

```vbscript
Option Explicit

Dim shell, fso, rexExe, rexApp, pipePath, serverCmd, i
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

rexExe = shell.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\Superlogical\Rex\bin\rex.exe"
rexApp = shell.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\Superlogical\Rex\rexapp.exe"
pipePath = "\\.\pipe\rex-<USER_SID>"

serverCmd = """" & rexExe & """ server run" & _
    " --listen npipe:////./pipe/rex-<USER_SID>" & _
    " --log-max-size 50MiB" & _
    " --max-sessions 64" & _
    " --max-blocks 1024" & _
    " --max-windows 64" & _
    " --max-panes 64" & _
    " --log-format text"

' Start the default Rex server hidden without privilege drop (no restricted token)
shell.Run serverCmd, 0, False

' Wait briefly for the server pipe to come up before starting the tray app
For i = 1 To 25
    If fso.FileExists(pipePath) Then Exit For
    WScript.Sleep 200
Next

' Launch Rex tray without --start-server so it connects to the unrestricted server
shell.Run """" & rexApp & """ --tray", 1, False
```

### 2. Registry `Run` key

Update `HKCU:\Software\Microsoft\Windows\CurrentVersion\Run\Rex`:

```powershell
Set-ItemProperty `
  -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" `
  -Name "Rex" `
  -Value '"C:\Windows\System32\wscript.exe" //B //Nologo "C:\Users\Administrator\AppData\Local\rex\start-rex-unrestricted.vbs"'
```

### 3. Maintenance & Caveats

- **Rex updates:** A Rex update may overwrite `HKCU:\...\Run\Rex` back to `rexapp.exe --tray --start-server`. If `Failed to translate` comes back after an update, re-run the `Set-ItemProperty` command above, stop Rex (`rex server stop`), and re-run `start-rex-unrestricted.vbs`.
- **WSL version:** Currently downgraded to WSL `3.0.1.0` (`wsl.3.0.1.0.x64.msi` from `microsoft/WSL` GitHub Releases); safe to stay on `3.0.1.0` or `wsl --update` later as long as Rex runs unrestricted.
- **Revert:** Point `HKCU:\...\Run\Rex` back to `"C:\Users\Administrator\AppData\Local\Superlogical\Rex\rexapp.exe" --tray --start-server`.

## Quick Verification (Windows PowerShell)

```powershell
# Confirm startup entry
(Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run").Rex

# Confirm default Rex server is up
& "$env:LOCALAPPDATA\Superlogical\Rex\bin\rex.exe" server status

# Confirm /mnt drives mount cleanly with no "Failed to translate" errors
wsl --shutdown
wsl -- mount | Select-String /mnt
```