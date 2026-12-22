# 🌸 Zunaira Veil 🌸

A colourful PowerShell tool to view, change and restore Windows identifiers, for privacy and testing on your own PC.

**Build by SeemPrive** ♥

## Features
- Easy number menu with a flower and "I Love You" theme
- Change all identifiers, or only the ones you choose
- Preview mode that changes nothing
- Automatic backup of your originals, and one-step restore
- Activity log

| Changes | Note |
|---|---|
| MachineGuid | Some apps may ask you to sign in or activate again |
| HwProfileGuid | Hardware profile ID |
| SqmMachineId | Windows telemetry ID |
| MAC address | Some adapters do not support it; the network drops briefly |
| Computer name | Skipped on domain PCs |

It does not change disk, motherboard or other hardware serial numbers.

## Requirements
Windows 10 or 11, Windows PowerShell 5.1, Administrator rights.

## Quick start
1. On GitHub press **Code > Download ZIP**, then extract it.
2. Double-click `Run-ZunairaVeil.bat` and press **Yes**.
3. Press `5` to turn Preview on, then `2` to see what would happen.
4. Press `5` again, choose your action, type `YES`.
5. Restart Windows.

## Command line
Open PowerShell as Administrator in the folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\ZunairaVeil.ps1 -Mode Show
powershell -ExecutionPolicy Bypass -File .\ZunairaVeil.ps1 -Mode Rotate -DryRun
powershell -ExecutionPolicy Bypass -File .\ZunairaVeil.ps1 -Mode Restore
```

## Backup
Stored in `%USERPROFILE%\ZunairaVeil\`. Keep it private and do not delete it. An old `id-backup.json` from Rotate-Ids.ps1 is picked up automatically, as is a Zunaira Block backup. Run the tool from the same Windows account each time.

## Problems
| Problem | Fix |
|---|---|
| "Running scripts is disabled" | Use the `.bat` file |
| SmartScreen warning | Read the script first, then right-click the ZIP > Properties > Unblock |
| MAC did not change | The adapter driver may not allow it |
| No internet after a change | Choose Restore, then restart |

## Responsible use
Use it only on computers you own or manage. Do not use it to get around bans, licences or trial limits.
