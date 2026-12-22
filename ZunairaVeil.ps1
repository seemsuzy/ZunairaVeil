#Requires -RunAsAdministrator
<#
  Zunaira Veil v2.1  |  Build by SeemPrive
  Usage: .\ZunairaVeil.ps1 [-Mode Menu|Show|Rotate|Restore] [-DryRun]
#>
param(
    [ValidateSet('Menu','Show','Rotate','Restore')][string]$Mode = 'Menu',
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'

$DataDir   = Join-Path $env:USERPROFILE 'ZunairaVeil'
$Backup    = Join-Path $DataDir 'original-backup.json'
$LogFile   = Join-Path $DataDir 'activity.log'
$OldBackup = Join-Path $env:USERPROFILE 'ZunairaBlock\original-backup.json'
if (-not (Test-Path $OldBackup)) { $OldBackup = Join-Path $env:USERPROFILE 'id-backup.json' }
$Keys = [ordered]@{
    MachineGuid   = @('HKLM:\SOFTWARE\Microsoft\Cryptography', 'MachineGuid')
    HwProfileGuid = @('HKLM:\SYSTEM\CurrentControlSet\Control\IDConfigDB\Hardware Profiles\0001', 'HwProfileGuid')
    SqmMachineId  = @('HKLM:\SOFTWARE\Microsoft\SQMClient', 'MachineId')
}
$NameKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName'
$TcpKey  = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters'
$Heart   = [string][char]0x2665
$script:Failed = 0

# ---------- Theme ----------
function Write-Center([string]$Text, [string]$Color = 'White') {
    $pad = [Math]::Max(0, [int]((70 - $Text.Length) / 2))
    Write-Host ((' ' * $pad) + $Text) -ForegroundColor $Color
}

function Write-Garden {
    Write-Host ('  ' + ('@}->--  ' * 4)) -NoNewline -ForegroundColor Red
    Write-Host ('--<-{@  ' * 4) -ForegroundColor Magenta
}

function Show-Banner {
    try { Clear-Host } catch { }
    Write-Garden
    Write-Host ''
    $art = @'
           #####  #   #  #   #   ###   #####  ####    ### 
              #   #   #  ##  #  #   #    #    #   #  #   #
             #    #   #  # # #  #####    #    ####   #####
            #     #   #  #  ##  #   #    #    #  #   #   #
           #####   ###   #   #  #   #  #####  #   #  #   #

                      #   #  #####  #####  #    
                      #   #  #        #    #    
                      #   #  ####     #    #    
                       # #   #        #    #    
                        #    #####  #####  #####
'@ -split "`r?`n"
    $colors = 'Magenta','Magenta','Red','Yellow','Yellow','White','Cyan','Cyan','Green','Green','Magenta'
    for ($i = 0; $i -lt $art.Count; $i++) {
        Write-Host $art[$i] -ForegroundColor $colors[$i % $colors.Count]
    }
    Write-Host ''
    Write-Center "$Heart $Heart $Heart   I  L O V E  Y O U   $Heart $Heart $Heart" 'Red'
    Write-Center "~ For Zunaira, the most beautiful name in my friend's heart ~" 'Magenta'
    Write-Center "~ Every flower here blooms for you ~" 'Cyan'
    Write-Center "Build by SeemPrive  |  v2.1" 'Yellow'
    Write-Garden
    if ($DryRun) { Write-Center '[ PREVIEW MODE: nothing will be changed ]' 'Green' }
    Write-Host ''
}

# ---------- Helpers ----------
function Write-Log([string]$Message) {
    if (-not $DryRun) {
        Add-Content -Path $LogFile -Value ("{0}  {1}" -f (Get-Date -Format 's'), $Message)
    }
}

function Invoke-Step([string]$Label, [scriptblock]$Action) {
    if ($DryRun) { Write-Host "  [PREVIEW] $Label" -ForegroundColor Cyan; return }
    try {
        & $Action
        Write-Host "  [ $Heart OK ]  $Label" -ForegroundColor Green
        Write-Log "OK    $Label"
    } catch {
        $script:Failed++
        Write-Host "  [ FAIL ]  $Label -> $_" -ForegroundColor Red
        Write-Log "FAIL  $Label -> $_"
    }
}

function Get-Mac($nic) {
    $p = Get-NetAdapterAdvancedProperty -Name $nic -RegistryKeyword NetworkAddress -AllProperties -ErrorAction SilentlyContinue
    if ($p) { [string]($p.RegistryValue | Select-Object -First 1) } else { '' }
}

function Set-Mac($nic, $value) {
    $p = Get-NetAdapterAdvancedProperty -Name $nic -RegistryKeyword NetworkAddress -AllProperties -ErrorAction SilentlyContinue
    if (-not $value) {
        if (-not $p) { return }
        Remove-NetAdapterAdvancedProperty -Name $nic -RegistryKeyword NetworkAddress -AllProperties
    } elseif ($p) {
        Set-NetAdapterAdvancedProperty -Name $nic -RegistryKeyword NetworkAddress -RegistryValue $value -AllProperties
    } else {
        New-NetAdapterAdvancedProperty -Name $nic -RegistryKeyword NetworkAddress -RegistryValue $value -RegistryDataType REG_SZ | Out-Null
    }
    Restart-NetAdapter -Name $nic
}

function Set-PcName($name) {
    if ((Get-CimInstance Win32_ComputerSystem).PartOfDomain) {
        throw 'PC is joined to a domain, so the name was left unchanged.'
    }
    if ($name -eq $env:COMPUTERNAME) {
        # Cancels a rename that is still waiting for a restart
        Set-ItemProperty $NameKey ComputerName $name
        Set-ItemProperty $TcpKey 'NV Hostname' $name
    } else {
        Rename-Computer -NewName $name -Force -WarningAction SilentlyContinue
    }
}

function Get-State {
    $state = [ordered]@{ ComputerName = (Get-ItemProperty $NameKey).ComputerName }
    foreach ($k in $Keys.Keys) {
        $state[$k] = (Get-ItemProperty $Keys[$k][0] -ErrorAction SilentlyContinue).($Keys[$k][1])
    }
    $state.Adapters = @(Get-NetAdapter -Physical | ForEach-Object {
        [pscustomobject]@{ Name = $_.Name; ActiveMac = $_.MacAddress; Override = (Get-Mac $_.Name) }
    })
    [pscustomobject]$state
}

function Save-Backup {
    if ($DryRun) { return }
    # The first backup is never overwritten, so your true originals stay safe
    if (-not (Test-Path $Backup)) {
        if (Test-Path $OldBackup) { Copy-Item $OldBackup $Backup }
        else { Get-State | ConvertTo-Json -Depth 4 | Set-Content $Backup }
    }
    Write-Host "  Backup: $Backup" -ForegroundColor Yellow
}

function Confirm-Action([string]$Warning) {
    if ($DryRun) { return $true }
    Write-Host "  $Warning" -ForegroundColor Yellow
    return ((Read-Host '  Type YES to continue') -ceq 'YES')
}

# ---------- Actions ----------
function Show-Status {
    $s = Get-State
    Write-Host "`n  $Heart CURRENT IDENTIFIERS" -ForegroundColor Magenta
    foreach ($n in @('ComputerName') + @($Keys.Keys)) {
        Write-Host ('  {0,-15}: ' -f $n) -NoNewline -ForegroundColor Cyan
        Write-Host $s.$n
    }
    Write-Host "`n  $Heart NETWORK ADAPTERS" -ForegroundColor Magenta
    foreach ($a in $s.Adapters) {
        $tag = if ($a.Override) { '(changed)' } else { '(default)' }
        Write-Host ('  {0,-20} {1}  {2}' -f $a.Name, $a.ActiveMac, $tag)
    }
    if (Test-Path $Backup) { Write-Host "`n  Backup found: $Backup" -ForegroundColor Green }
    else { Write-Host "`n  No backup yet." -ForegroundColor Yellow }
}

function Invoke-Rotate([string[]]$Items = @('1','2','3','4','5')) {
    if (-not (Confirm-Action 'This changes system IDs, may drop the network briefly and may affect app licences.')) {
        Write-Host '  Cancelled.'; return
    }
    $script:Failed = 0
    Save-Backup

    if ($Items -contains '1') {
        Invoke-Step 'New MachineGuid' {
            Set-ItemProperty $Keys.MachineGuid[0] MachineGuid ([guid]::NewGuid().ToString())
        }
    }
    foreach ($pair in @(@('2','HwProfileGuid'), @('3','SqmMachineId'))) {
        if ($Items -contains $pair[0]) {
            $k = $pair[1]
            Invoke-Step "New $k" {
                Set-ItemProperty $Keys[$k][0] $Keys[$k][1] ('{' + [guid]::NewGuid().ToString().ToUpper() + '}')
            }
        }
    }
    if ($Items -contains '4') {
        foreach ($nic in @(Get-NetAdapter -Physical)) {
            # 02 prefix = locally administered, unicast
            $mac = '02' + -join (1..5 | ForEach-Object { '{0:X2}' -f (Get-Random -Maximum 256) })
            Invoke-Step "New MAC for $($nic.Name): $mac" { Set-Mac $nic.Name $mac }
        }
    }
    if ($Items -contains '5') {
        $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ0123456789'.ToCharArray()
        $name = 'DESKTOP-' + -join (1..7 | ForEach-Object { $chars | Get-Random })
        Invoke-Step "New computer name: $name" { Set-PcName $name }
    }
    Write-Result
}

function Invoke-Restore {
    if (-not (Test-Path $Backup) -and (Test-Path $OldBackup)) { $source = $OldBackup } else { $source = $Backup }
    if (-not (Test-Path $source)) { Write-Host '  No backup found. Nothing to restore.' -ForegroundColor Red; return }
    $old = Get-Content $source -Raw | ConvertFrom-Json
    if (-not (Confirm-Action 'This puts your original IDs back.')) { Write-Host '  Cancelled.'; return }
    $script:Failed = 0

    foreach ($k in @($Keys.Keys)) {
        Invoke-Step "Restore $k" {
            if ($old.$k) { Set-ItemProperty $Keys[$k][0] $Keys[$k][1] $old.$k }
            else { Remove-ItemProperty $Keys[$k][0] $Keys[$k][1] -ErrorAction SilentlyContinue }
        }
    }
    foreach ($a in $old.Adapters) {
        Invoke-Step "Restore MAC for $($a.Name)" { Set-Mac $a.Name $a.Override }
    }
    if ((Get-ItemProperty $NameKey).ComputerName -ne $old.ComputerName) {
        Invoke-Step "Restore computer name: $($old.ComputerName)" { Set-PcName $old.ComputerName }
    }
    Write-Result
}

function Write-Result {
    if ($DryRun) { Write-Host "`n  Preview finished. Nothing was changed." -ForegroundColor Cyan }
    elseif ($script:Failed) { Write-Host "`n  Finished with $($script:Failed) failure(s). See $LogFile" -ForegroundColor Red }
    else { Write-Host "`n  $Heart All done! Please restart Windows. $Heart" -ForegroundColor Magenta }
}

function Show-Menu {
    while ($true) {
        Show-Banner
        Write-Host '    [1]  Show my current IDs'      -ForegroundColor Cyan
        Write-Host '    [2]  Change ALL IDs'           -ForegroundColor Magenta
        Write-Host '    [3]  Choose which IDs to change' -ForegroundColor Yellow
        Write-Host '    [4]  Restore original IDs'     -ForegroundColor Green
        Write-Host "    [5]  Preview mode: $(if ($DryRun) {'ON'} else {'OFF'})" -ForegroundColor White
        Write-Host '    [0]  Exit'                     -ForegroundColor Red
        Write-Host ''
        try {
            $choice = Read-Host '  Your choice'
            if ($choice -eq '5') { $script:DryRun = -not $DryRun; continue }
            switch ($choice) {
                '1' { Show-Status }
                '2' { Invoke-Rotate }
                '3' {
                    Write-Host '  1=MachineGuid 2=HwProfileGuid 3=SqmMachineId 4=MAC 5=ComputerName'
                    $pick = @((Read-Host '  Numbers, for example 1,4') -split '[,\s]+' | Where-Object { $_ -match '^[1-5]$' })
                    if ($pick.Count) { Invoke-Rotate $pick } else { Write-Host '  Nothing selected.' }
                }
                '4' { Invoke-Restore }
                '0' { Write-Center "$Heart Goodbye! I Love You $Heart" 'Magenta'; return }
                default { Write-Host '  Please choose 0 to 5.' -ForegroundColor Red }
            }
        } catch { Write-Host "  Error: $_" -ForegroundColor Red }
        Read-Host "`n  Press Enter to return to the menu" | Out-Null
    }
}

New-Item -ItemType Directory -Path $DataDir -Force | Out-Null
switch ($Mode) {
    'Menu'    { Show-Menu }
    'Show'    { Show-Banner; Show-Status }
    'Rotate'  { Show-Banner; Invoke-Rotate }
    'Restore' { Show-Banner; Invoke-Restore }
}
