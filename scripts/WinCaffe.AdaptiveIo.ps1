#Requires -Version 7.7
<#
  WinCaffe - TURBO I/O ADATTIVO (BETA)
  Modulo unico usato dal menu F di WinCaffe NEXT e dalla scheda "Turbo I/O adattivo" dell'app.

  1. Rileva l'hardware (sola lettura): dischi NVMe/SSD/HDD, CPU (Intel/AMD, core, thread, frequenza,
     ibrida P/E, X3D), GPU (NVIDIA/AMD/Intel, dedicata o integrata), RAM (quantita, tipo, velocita,
     moduli), tipo di PC (desktop/portatile) e build di Windows.
  2. Calcola un profilo su misura: per ogni impostazione sceglie il valore adatto a quell'hardware e
     spiega il motivo; le impostazioni gia corrette non vengono toccate.
  3. Applica il profilo con consenso e punto di ripristino verificato (WinCaffe.Safety), salvando prima
     i valori originali; "Restore" rimette esattamente quei valori.

  Uso diretto:  WinCaffe.AdaptiveIo.ps1 -Action Detect|Plan|Apply|Restore [-Json] [-NoPause]
  Con -Json l'esito e una riga "WINCAFFE_ADAPTIVE_IO=<json>" letta dall'app.
#>
param(
    [ValidateSet('None','Detect','Plan','Apply','Restore','Menu','RestoreMenu')][string]$Action = 'None',
    [switch]$Json,
    [switch]$NoPause
)

# WinCaffe trace transport bootstrap
. (Join-Path $PSScriptRoot 'WinCaffe.Trace.ps1')
# End WinCaffe trace transport bootstrap

$script:WinCaffeAdaptiveIoVersion = '1.0 BETA'
$script:WinCaffeAdaptiveIoMarker = 'WINCAFFE_ADAPTIVE_IO='

function Get-WinCaffeAdaptiveIoStateDirectory {
    $base = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'OGD Productions\WinCaffeNext\adaptive-io'
    if ($env:WINCAFFE_ADAPTIVE_IO_STATE) { $base = $env:WINCAFFE_ADAPTIVE_IO_STATE }
    return $base
}

# ------------------------------------------------------------------ versione di Windows
function Get-WinCaffeWindowsTarget {
    # Famiglia (10/11) e rilascio dedotti dal numero di build. Stesse soglie del menu principale di WinCaffe NEXT.
    [CmdletBinding()] param([Parameter(Mandatory)][int]$Build)
    if ($Build -ge 22000) {
        $family = '11'
        $release = if ($Build -ge 26200) { '25H2+' } elseif ($Build -ge 26100) { '24H2' } else { 'Pre-24H2' }
    } else {
        $family = '10'
        $release = if ($Build -ge 19045) { '22H2' } else { 'Pre-22H2' }
    }
    return [pscustomobject]@{ Family = $family; Release = $release; Build = $Build; MeetsMinimum = ($Build -ge 17763); HagsBuild = ($Build -ge 19041) }
}

# ------------------------------------------------------------------ rilevamento (sola lettura)
function Get-WinCaffeHardwareProfile {
    [CmdletBinding()] param()
    $hw = [ordered]@{}

    # CPU
    $cpus = @(Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue)
    $cpu = $cpus | Select-Object -First 1
    $cpuName = if ($cpu) { ([string]$cpu.Name).Trim() -replace '\s+', ' ' } else { 'Sconosciuta' }
    $manufacturer = if ($cpu) { [string]$cpu.Manufacturer } else { '' }
    $cpuVendor = if ($manufacturer -match 'Intel' -or $cpuName -match 'Intel') { 'Intel' } elseif ($manufacturer -match 'AMD' -or $cpuName -match 'AMD|Ryzen') { 'AMD' } else { 'Altro' }
    $cores = [int](($cpus | Measure-Object -Property NumberOfCores -Sum).Sum)
    $threads = [int](($cpus | Measure-Object -Property NumberOfLogicalProcessors -Sum).Sum)
    if ($cores -le 0) { $cores = [Environment]::ProcessorCount }
    if ($threads -le 0) { $threads = [Environment]::ProcessorCount }
    $maxMhz = if ($cpu) { [int]$cpu.MaxClockSpeed } else { 0 }
    # Intel ibrida (P-core con HT + E-core senza): thread tra core e 2x core, oppure Core Ultra.
    $hybrid = ($cpuVendor -eq 'Intel') -and (($threads -gt $cores -and $threads -lt (2 * $cores)) -or $cpuName -match 'Core\(TM\) Ultra|Core Ultra')
    $x3d = $cpuName -match 'X3D'
    $cpuTier = if ($cores -ge 12) { 'Alta' } elseif ($cores -ge 6) { 'Media' } elseif ($cores -ge 4) { 'Base' } else { 'Minima' }
    $hw.Cpu = [ordered]@{ Name = $cpuName; Vendor = $cpuVendor; Cores = $cores; Threads = $threads; MaxMHz = $maxMhz; Hybrid = [bool]$hybrid; X3D = [bool]$x3d; Tier = $cpuTier }

    # GPU
    $gpus = @()
    foreach ($g in @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue)) {
        $name = ([string]$g.Name).Trim()
        if (-not $name -or $name -match 'Microsoft Basic|Remote Display|Virtual|Parsec|Meta Virtual|Citrix') { continue }
        $pnp = [string]$g.PNPDeviceID
        $vendor = if ($pnp -match 'VEN_10DE' -or $name -match 'NVIDIA|GeForce|RTX|Quadro') { 'NVIDIA' }
                  elseif ($pnp -match 'VEN_1002' -or $name -match 'AMD|Radeon') { 'AMD' }
                  elseif ($pnp -match 'VEN_8086' -or $name -match 'Intel') { 'Intel' } else { 'Altro' }
        $dedicated = switch ($vendor) {
            'NVIDIA' { $true }
            'AMD' { $name -match 'RX\s?\d|Radeon Pro|Radeon VII|Vega (56|64)' }
            'Intel' { $name -match 'Arc' }
            default { $false }
        }
        # HAGS: GeForce GTX 10/16, RTX, Radeon RX 5000+ e Intel Arc.
        $modern = switch ($vendor) {
            'NVIDIA' { $name -match 'RTX|GTX\s?1[06]\d{2}|GTX\s?16' }
            'AMD' { $name -match 'RX\s?[5-9]\d{3}' }
            'Intel' { $name -match 'Arc' }
            default { $false }
        }
        $gpus += [ordered]@{ Name = $name; Vendor = $vendor; Dedicated = [bool]$dedicated; HagsCapable = [bool]$modern }
    }
    $hw.Gpus = $gpus
    $primary = @($gpus | Where-Object { $_.Dedicated }) | Select-Object -First 1
    if (-not $primary) { $primary = $gpus | Select-Object -First 1 }
    $hw.PrimaryGpu = $primary

    # RAM
    $modules = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue)
    $totalBytes = [double](($modules | Measure-Object -Property Capacity -Sum).Sum)
    if ($totalBytes -le 0) { $totalBytes = [double](Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).TotalPhysicalMemory }
    $ramGb = [int][math]::Round($totalBytes / 1GB)
    $speeds = @($modules | ForEach-Object { if ($_.ConfiguredClockSpeed) { [int]$_.ConfiguredClockSpeed } elseif ($_.Speed) { [int]$_.Speed } } | Where-Object { $_ -gt 0 })
    $ramMhz = if ($speeds.Count) { ($speeds | Measure-Object -Minimum).Minimum } else { 0 }
    $smbios = @($modules | ForEach-Object { [int]$_.SMBIOSMemoryType }) | Select-Object -First 1
    $ramType = switch ($smbios) { 34 { 'DDR5' } 35 { 'LPDDR5' } 26 { 'DDR4' } 30 { 'LPDDR4' } 24 { 'DDR3' } default { if ($ramMhz -ge 4400) { 'DDR5' } elseif ($ramMhz -ge 2133) { 'DDR4' } else { 'Sconosciuto' } } }
    $hw.Ram = [ordered]@{ TotalGB = $ramGb; Type = $ramType; MHz = [int]$ramMhz; Modules = $modules.Count }

    # Dischi fisici (USB esclusi)
    $disks = @()
    $systemDiskNumber = $null
    try { $systemDiskNumber = (Get-Partition -DriveLetter ($env:SystemDrive.TrimEnd(':')) -ErrorAction Stop | Select-Object -First 1).DiskNumber } catch { }
    foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue)) {
        $bus = [string]$d.BusType
        if ($bus -match 'USB|SD|MMC|Virtual|File Backed') { continue }
        $media = [string]$d.MediaType
        $kind = if ($bus -match 'NVMe') { 'NVMe' } elseif ($media -match 'SSD') { 'SSD' } elseif ($media -match 'HDD') { 'HDD' } elseif ($d.SpindleSpeed -gt 0) { 'HDD' } else { 'Sconosciuto' }
        $disks += [ordered]@{ Name = ([string]$d.FriendlyName).Trim(); Kind = $kind; Bus = $bus; SizeGB = [int][math]::Round([double]$d.Size / 1GB); System = ($null -ne $systemDiskNumber -and [string]$d.DeviceId -eq [string]$systemDiskNumber) }
    }
    $hw.Disks = $disks
    $hw.HasNvme = [bool](@($disks | Where-Object { $_.Kind -eq 'NVMe' }).Count)
    $hw.HasSsd = [bool](@($disks | Where-Object { $_.Kind -in 'NVMe', 'SSD' }).Count)
    $hw.HasHdd = [bool](@($disks | Where-Object { $_.Kind -eq 'HDD' }).Count)
    $sys = @($disks | Where-Object { $_.System }) | Select-Object -First 1
    $hw.SystemDiskKind = if ($sys) { $sys.Kind } else { 'Sconosciuto' }

    # Tipo di PC
    $chassis = @((Get-CimInstance Win32_SystemEnclosure -ErrorAction SilentlyContinue).ChassisTypes)
    $battery = @(Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue).Count -gt 0
    $laptop = $battery -or (@($chassis | Where-Object { $_ -in 8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32 }).Count -gt 0)
    $hw.PcType = if ($laptop) { 'Portatile' } else { 'Desktop' }
    $hw.WindowsBuild = [Environment]::OSVersion.Version.Build
    $wt = Get-WinCaffeWindowsTarget -Build ([int]$hw.WindowsBuild)
    $hw.WindowsFamily = $wt.Family
    $hw.WindowsRelease = $wt.Release
    try { $hw.WindowsDisplayVersion = [string](Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop).DisplayVersion } catch { $hw.WindowsDisplayVersion = '' }
    return $hw
}

# ------------------------------------------------------------------ lettura valori attuali
function Get-WinCaffeAdaptiveRegistryValue {
    param([string]$Path, [string]$Name)
    # ReadError = $true se la lettura NON e riuscita: non va mai trattato come "valore assente".
    $key = $null
    try { $key = Get-Item -LiteralPath $Path -ErrorAction Stop }
    catch [System.Management.Automation.ItemNotFoundException] { return [pscustomobject]@{ Existed = $false; Value = $null; Kind = ''; ReadError = $false } }
    catch { return [pscustomobject]@{ Existed = $false; Value = $null; Kind = ''; ReadError = $true } }
    try {
        if ($key.GetValueNames() -contains $Name) { return [pscustomobject]@{ Existed = $true; Value = $key.GetValue($Name, $null, 'DoNotExpandEnvironmentNames'); Kind = [string]$key.GetValueKind($Name); ReadError = $false } }
        return [pscustomobject]@{ Existed = $false; Value = $null; Kind = ''; ReadError = $false }
    } catch { return [pscustomobject]@{ Existed = $false; Value = $null; Kind = ''; ReadError = $true } }
    finally { $key.Dispose() }
}

function Get-WinCaffeAdaptiveActiveScheme {
    # GUID del piano energetico attivo (indipendente dalla lingua di Windows).
    $out = @(powercfg /getactivescheme 2>$null)
    if ($LASTEXITCODE -ne 0) { return $null }
    $m = [regex]::Match(($out -join "`n"), '[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}')
    if ($m.Success) { return $m.Value.ToLowerInvariant() }
    return $null
}

function Get-WinCaffeAdaptivePowerValue {
    param([string]$Subgroup, [string]$Setting, [string]$Scheme)
    if (-not $Scheme) { $Scheme = Get-WinCaffeAdaptiveActiveScheme }
    if (-not $Scheme) { return $null }
    $out = @(powercfg /query $Scheme $Subgroup $Setting 2>$null)
    if ($LASTEXITCODE -ne 0) { return $null }
    # Testo localizzato: gli ultimi due valori esadecimali sono l'indice corrente AC e DC.
    $hex = @([regex]::Matches(($out -join "`n"), '0x[0-9a-fA-F]{8}') | ForEach-Object { $_.Value })
    if ($hex.Count -lt 2) { return $null }
    return [pscustomobject]@{ AC = [Convert]::ToInt32($hex[$hex.Count - 2], 16); DC = [Convert]::ToInt32($hex[$hex.Count - 1], 16) }
}

function Format-WinCaffeAdaptiveValue {
    param($State)
    if ($null -eq $State) { return 'n/d' }
    if ($State.PSObject.Properties.Name -contains 'Existed' -and -not $State.Existed) { return 'predefinito (assente)' }
    $v = $State.Value
    if ($v -is [int] -or $v -is [long] -or $v -is [uint32]) { $n = [long]$v; if ($n -lt 0) { $n = $n + 4294967296 }; return ('{0} (0x{1:X})' -f $n, $n) }
    return [string]$v
}

# ------------------------------------------------------------------ profilo su misura
function New-WinCaffeAdaptiveIoPlan {
    [CmdletBinding()] param([Parameter(Mandatory)]$Hardware)
    $hw = $Hardware
    $plan = New-Object System.Collections.Generic.List[object]
    $notes = New-Object System.Collections.Generic.List[string]
    $fs = 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem'
    $mm = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'
    $mmsp = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
    $prio = 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl'
    $gd = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'
    $desktop = $hw.PcType -eq 'Desktop'
    $activeScheme = Get-WinCaffeAdaptiveActiveScheme

    function Add-Reg([string]$Id, [string]$Area, [string]$Label, [string]$Path, [string]$Name, [long]$Value, [string]$Reason, [bool]$Reboot = $false) {
        $current = Get-WinCaffeAdaptiveRegistryValue -Path $Path -Name $Name
        if ($current.ReadError) { $notes.Add("$Label`: valore attuale non leggibile, lasciato com'e."); return }
        $same = $false
        if ($current.Existed -and $current.Kind -in 'DWord', 'QWord') {
            $n = [long]$current.Value; $same = ($n -eq $Value) -or (($n + 4294967296) -eq $Value) -or (($Value + 4294967296) -eq $n)
        }
        $plan.Add([pscustomobject][ordered]@{ Id = $Id; Area = $Area; Setting = $Label; Kind = 'Registry'; Path = $Path; Name = $Name; Value = $Value
            Current = (Format-WinCaffeAdaptiveValue $current); Target = (Format-WinCaffeAdaptiveValue ([pscustomobject]@{ Existed = $true; Value = $Value }))
            Change = -not $same; Reboot = $Reboot; Reason = $Reason })
    }
    function Add-Power([string]$Id, [string]$Area, [string]$Label, [string]$Subgroup, [string]$Setting, [int]$Ac, [string]$Reason) {
        $current = if ($activeScheme) { Get-WinCaffeAdaptivePowerValue -Subgroup $Subgroup -Setting $Setting -Scheme $activeScheme } else { $null }
        if ($null -eq $current) { $notes.Add("$Label non disponibile nel piano energetico attivo: lasciato com'e."); return }
        $plan.Add([pscustomobject][ordered]@{ Id = $Id; Area = $Area; Setting = $Label; Kind = 'Power'; Scheme = $activeScheme; Subgroup = $Subgroup; PowerSetting = $Setting; Value = $Ac
            Current = "AC $($current.AC)"; Target = "AC $Ac"; Change = ($current.AC -ne $Ac); Reboot = $false; Reason = $Reason })
    }

    # --- File system (vale per tutti; piu utile con HDD)
    $lastAccessReason = if ($hw.HasHdd) { 'HDD presente: evita una scrittura di metadati a ogni lettura di file (meno seek e meno rallentamenti).' } else { 'Evita scritture di metadati inutili a ogni lettura: meno I/O su SSD/NVMe.' }
    Add-Reg 'fs.lastaccess' 'File system' 'NTFS: aggiornamento ultimo accesso disattivato' $fs 'NtfsDisableLastAccessUpdate' 0x80000001 $lastAccessReason
    Add-Reg 'fs.8dot3' 'File system' 'NTFS: nomi brevi 8.3 non creati per i nuovi file' $fs 'NtfsDisable8dot3NameCreation' 1 'Le cartelle con molti file si aprono piu velocemente; i nomi gia esistenti restano.'
    if ($hw.Ram.TotalGB -ge 16) {
        Add-Reg 'fs.memory' 'File system' 'NTFS: memoria per la cache dei metadati aumentata' $fs 'NtfsMemoryUsage' 2 "$($hw.Ram.TotalGB) GB di RAM: c'e spazio per una cache NTFS piu grande (giochi e cartelle con migliaia di file)."
    } else { $notes.Add("RAM $($hw.Ram.TotalGB) GB: cache NTFS lasciata al valore normale per non sottrarre memoria ai giochi.") }
    if ($hw.HasSsd) {
        Add-Reg 'fs.trim' 'File system' 'TRIM attivo per SSD/NVMe' $fs 'DisableDeleteNotification' 0 'SSD/NVMe presenti: il TRIM mantiene costanti le prestazioni di scrittura nel tempo.'
    }

    # --- Memoria
    if ($hw.Ram.TotalGB -ge 16) {
        Add-Reg 'mem.pagingexec' 'Memoria' 'Kernel e driver tenuti in RAM' $mm 'DisablePagingExecutive' 1 "$($hw.Ram.TotalGB) GB di RAM: kernel e driver restano in memoria, niente attese dal disco dopo l'inattivita." $true
    } else { $notes.Add("RAM $($hw.Ram.TotalGB) GB: il kernel resta paginabile (con meno di 16 GB la memoria serve ai programmi).") }
    Add-Reg 'mem.largecache' 'Memoria' 'Cache di sistema in modalita PC (non server)' $mm 'LargeSystemCache' 0 'Priorita a giochi e programmi aperti invece della cache file da server.'

    # --- Reattivita in base alla CPU
    if ($hw.Cpu.Cores -ge 6) {
        $why = "$($hw.Cpu.Cores) core$(if($hw.Cpu.Hybrid){' (ibrida P/E)'}): riserva al sottofondo il 10% invece del 20%, senza arrivare a 0 che puo causare audio a scatti."
        Add-Reg 'cpu.responsiveness' 'CPU' 'Risorse riservate ai processi in sottofondo: 10%' $mmsp 'SystemResponsiveness' 10 $why
    } else { $notes.Add("CPU con $($hw.Cpu.Cores) core: SystemResponsiveness non viene modificato (valore lasciato com'e, per non rischiare audio a scatti).") }
    if ($hw.Cpu.Cores -ge 4) {
        $why = "CPU $($hw.Cpu.Vendor) con $($hw.Cpu.Cores) core / $($hw.Cpu.Threads) thread: intervalli brevi e spinta alla finestra in primo piano, risposta piu rapida di click e input."
        Add-Reg 'cpu.priority' 'CPU' 'Priorita alla finestra in primo piano (0x26)' $prio 'Win32PrioritySeparation' 0x26 $why
    } else { $notes.Add('CPU con meno di 4 core: la ripartizione dei tempi CPU resta quella di Windows.') }
    if ($hw.Cpu.Hybrid) { $notes.Add('CPU Intel ibrida (P-core + E-core): non disattivare gli E-core e lasciare a Windows 11 (Thread Director) la scelta dei core.') }
    if ($hw.Cpu.X3D) { $notes.Add('CPU AMD X3D: tieni aggiornati chipset AMD e Game Bar, che indirizzano i giochi sui core con la cache 3D.') }
    if ($hw.Cpu.Vendor -eq 'AMD' -and -not $hw.Cpu.X3D) { $notes.Add('CPU AMD: per i migliori risultati installa i driver chipset AMD aggiornati (gestione alimentazione e core).') }

    # --- Alimentazione dischi e PCIe
    if ($desktop) {
        Add-Power 'pwr.diskidle' 'Dischi' 'Spegnimento dischi con alimentazione da rete: mai' 'SUB_DISK' 'DISKIDLE' 0 'PC desktop: i dischi restano pronti, niente attese di riavvio del disco durante i giochi.'
        if ($hw.HasNvme -or ($hw.PrimaryGpu -and $hw.PrimaryGpu.Dedicated)) {
            Add-Power 'pwr.aspm' 'Dischi' 'Risparmio energetico collegamento PCI Express (da rete): disattivato' 'SUB_PCIEXPRESS' 'ASPM' 0 'Desktop con NVMe/GPU su PCIe: niente ritardi di risveglio del collegamento.'
        }
    } else { $notes.Add('PC portatile: alimentazione di dischi e PCIe lasciata a Windows per non ridurre la durata della batteria.') }
    if ($hw.SystemDiskKind -eq 'HDD') { $notes.Add('Windows e su un disco meccanico (HDD): passare a un SSD/NVMe e il miglioramento piu grande possibile.') }

    # --- GPU
    $wt = Get-WinCaffeWindowsTarget -Build ([int]$hw.WindowsBuild)
    if ($wt.Family -eq '10') {
        $notes.Add("Windows 10 rilevato (build $($hw.WindowsBuild)): sono proposte solo impostazioni valide anche su Windows 10. Il profilo e previsto per Windows 10 e 11 ma finora e collaudato solo su Windows 11 26H2.")
        if (-not $wt.MeetsMinimum) { $notes.Add("Build $($hw.WindowsBuild) precedente a Windows 10 1809 (17763): versione non supportata da WinCaffe.") }
    }
    $g = $hw.PrimaryGpu
    if ($g -and -not $wt.HagsBuild) {
        $notes.Add("HAGS non proposto: richiede Windows 10 2004 (build 19041) o successivo; build rilevata $($hw.WindowsBuild).")
    } elseif ($g -and $g.HagsCapable) {
        Add-Reg 'gpu.hags' 'GPU' 'Pianificazione GPU con accelerazione hardware (HAGS)' $gd 'HwSchMode' 2 "$($g.Name): sembra compatibile con HAGS (dedotto dal nome della GPU e dalla build di Windows, non verificato sul driver). L'effetto sulla latenza dipende dal gioco e dal driver e non e misurato da WinCaffe. Richiede il riavvio." $true
    } elseif ($g) { $notes.Add("GPU $($g.Name): HAGS lasciato com'e (non e una GPU dedicata recente).") }
    if (@($hw.Gpus).Count -gt 1 -and -not $desktop) { $notes.Add('Portatile con due GPU: nei giochi imposta la GPU ad alte prestazioni in Impostazioni > Schermo > Grafica.') }

    # --- RAM: solo consigli (BIOS)
    if ($hw.Ram.Modules -eq 1) { $notes.Add('Un solo modulo di RAM: con due moduli uguali (dual channel) CPU e GPU integrata vanno sensibilmente piu veloci.') }
    if (($hw.Ram.Type -eq 'DDR4' -and $hw.Ram.MHz -gt 0 -and $hw.Ram.MHz -lt 2800) -or ($hw.Ram.Type -eq 'DDR5' -and $hw.Ram.MHz -gt 0 -and $hw.Ram.MHz -lt 5200)) {
        $notes.Add("RAM $($hw.Ram.Type) a $($hw.Ram.MHz) MHz: probabilmente il profilo XMP/EXPO non e attivo nel BIOS.")
    }

    # PowerShell 5.1: @() su una List generica dentro un hashtable letterale da "Tipi di argomento non corrispondenti".
    $itemsArray = $plan.ToArray(); $notesArray = $notes.ToArray()
    $changeCount = @($itemsArray | Where-Object { $_.Change }).Count
    return [pscustomobject][ordered]@{ Version = $script:WinCaffeAdaptiveIoVersion; Hardware = $hw; Items = $itemsArray; Notes = $notesArray; Changes = $changeCount }
}

# ------------------------------------------------------------------ applicazione e ripristino
function Read-WinCaffeAdaptiveIoSnapshot {
    param([string]$Path)
    # Snapshot esistente ma illeggibile: errore esplicito, MAI sostituirlo con valori gia modificati.
    $snapshot = @{}
    if (-not (Test-Path -LiteralPath $Path)) { return $snapshot }
    try {
        $obj = Get-Content -LiteralPath $Path -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
    } catch { throw "File dei valori originali presente ma illeggibile ($Path): $($_.Exception.Message). Non lo sovrascrivo: controllalo o spostalo a mano." }
    if ($null -eq $obj) { throw "File dei valori originali vuoto o non valido ($Path). Non lo sovrascrivo." }
    foreach ($pr in $obj.PSObject.Properties) { if (-not ($pr.Value.Kind -eq 'Power' -and $pr.Value.Scheme -and $pr.Name -notmatch '@')) { $snapshot[$pr.Name] = $pr.Value } }
    # Migrazione dalla 1.0.46.0 Build 1: voci energetiche con il piano ma chiave senza "@GUID". La voce vecchia e l'ORIGINALE
    # (quella con "@GUID" potrebbe essere stata salvata dopo, gia modificata): in caso di doppione vince la vecchia.
    foreach ($pr in $obj.PSObject.Properties) {
        if ($pr.Value.Kind -eq 'Power' -and $pr.Value.Scheme -and $pr.Name -notmatch '@') { $snapshot["$($pr.Name)@$($pr.Value.Scheme)"] = $pr.Value }
    }
    return $snapshot
}

function Save-WinCaffeAdaptiveIoSnapshot {
    # Restituisce @{ Path; Failed = voci il cui valore originale NON e stato letto (non vanno applicate) }.
    param($Plan)
    $dir = Get-WinCaffeAdaptiveIoStateDirectory
    [void][IO.Directory]::CreateDirectory($dir)
    $path = Join-Path $dir 'original-values.json'
    $snapshot = Read-WinCaffeAdaptiveIoSnapshot -Path $path
    $failed = New-Object System.Collections.Generic.List[string]
    foreach ($item in @($Plan.Items | Where-Object { $_.Change })) {
        # Le voci energetiche sono per PIANO: chiave "Id@GUID", cosi ottimizzare prima A e poi B salva l'originale di entrambi.
        $itemKey = if ($item.Kind -eq 'Power' -and $item.Scheme) { "$($item.Id)@$($item.Scheme)" } else { $item.Id }
        if ($snapshot.ContainsKey($itemKey)) { continue }   # conserva il valore ORIGINALE della prima applicazione
        if ($item.Kind -eq 'Registry') {
            $c = Get-WinCaffeAdaptiveRegistryValue -Path $item.Path -Name $item.Name
            if ($c.ReadError) { $failed.Add($item.Id); continue }
            $snapshot[$itemKey] = [ordered]@{ Kind = 'Registry'; Path = $item.Path; Name = $item.Name; Existed = $c.Existed; Value = $c.Value; ValueKind = $c.Kind }
        } elseif ($item.Kind -eq 'Power') {
            $scheme = if ($item.Scheme) { [string]$item.Scheme } else { Get-WinCaffeAdaptiveActiveScheme }
            $c = if ($scheme) { Get-WinCaffeAdaptivePowerValue -Subgroup $item.Subgroup -Setting $item.PowerSetting -Scheme $scheme } else { $null }
            if (-not $c) { $failed.Add($item.Id); continue }
            $snapshot[$itemKey] = [ordered]@{ Kind = 'Power'; Scheme = $scheme; Subgroup = $item.Subgroup; Setting = $item.PowerSetting; AC = $c.AC }
        }
    }
    $tmp = $path + '.tmp'
    ($snapshot | ConvertTo-Json -Depth 5) | Set-Content -LiteralPath $tmp -Encoding UTF8 -ErrorAction Stop
    Move-Item -LiteralPath $tmp -Destination $path -Force -ErrorAction Stop
    return [pscustomobject]@{ Path = $path; Failed = $failed.ToArray() }
}

function Set-WinCaffeAdaptiveEntry {
    # Scrive un valore (registro o powercfg) da una voce di snapshot / voce "prima". Solleva eccezione se fallisce.
    param($E)
    if ($E.Kind -eq 'Registry') {
        if ($E.Existed) {
            $kind = if ($E.ValueKind) { [string]$E.ValueKind } else { 'DWord' }
            if (-not (Test-Path -LiteralPath $E.Path)) { New-Item -Path $E.Path -Force -ErrorAction Stop | Out-Null }
            New-ItemProperty -LiteralPath $E.Path -Name $E.Name -Value $E.Value -PropertyType $kind -Force -ErrorAction Stop | Out-Null
        } else {
            $cur = Get-WinCaffeAdaptiveRegistryValue -Path $E.Path -Name $E.Name
            if ($cur.ReadError) { throw "Lettura del registro fallita: non cancello $($E.Name) alla cieca." }
            if ($cur.Existed) { Remove-ItemProperty -LiteralPath $E.Path -Name $E.Name -ErrorAction Stop }
        }
    } elseif ($E.Kind -eq 'Power') {
        # Mai ripiegare sul piano attivo: un valore salvato senza piano (snapshot della 1.0.45.5) potrebbe appartenere a un altro piano.
        if (-not $E.Scheme) { throw 'Voce energetica salvata senza il piano di origine (versione precedente): non la ripristino alla cieca sul piano attivo. Rimettila a mano con powercfg o con "Ripristina impostazioni predefinite" del piano.' }
        $scheme = [string]$E.Scheme
        powercfg /setacvalueindex $scheme $E.Subgroup $E.Setting ([int]$E.AC) 2>$null | Out-Null
        Assert-WinCaffeNativeExit -Operation ('powercfg ' + $E.Setting) -ExitCode $LASTEXITCODE -ErrorAction Stop
    }
}

function Invoke-WinCaffeAdaptiveIoApply {
    [CmdletBinding()] param([Parameter(Mandatory)]$Plan, [string]$ScriptPath = $PSCommandPath)
    $todo = @($Plan.Items | Where-Object { $_.Change })
    $result = [ordered]@{ Applied = 0; Failed = 0; Skipped = @($Plan.Items).Count - $todo.Count; Reboot = $false; Snapshot = ''; RolledBack = 0; RollbackFailed = 0; Errors = @() }
    if (-not $todo.Count) { Microsoft.PowerShell.Utility\Write-Host '  Nessuna modifica necessaria: il PC ha gia i valori adatti al suo hardware.' -ForegroundColor Green; return [pscustomobject]$result }
    $lease = Enter-WinCaffeSystemMutation -ScriptPath $ScriptPath -Description ('Turbo I/O adattivo (BETA): ' + $todo.Count + ' impostazioni scelte in base all hardware rilevato (file system NTFS, memoria, reattivita CPU, alimentazione dischi/PCIe, HAGS). I valori originali vengono salvati e si possono ripristinare.') -ErrorAction Stop
    try {
        $snap = Save-WinCaffeAdaptiveIoSnapshot -Plan $Plan
        $result.Snapshot = $snap.Path
        # Una voce di cui non si conosce il valore originale non viene toccata: non sarebbe ripristinabile.
        foreach ($id in @($snap.Failed)) { $result.Failed++; $result.Errors += ("$id`: valore originale non leggibile, voce NON applicata.") }
        $todo = @($todo | Where-Object { $snap.Failed -notcontains $_.Id })
        $done = New-Object System.Collections.Generic.List[object]   # voci "prima" per il rollback
        $aborted = $false
        $touchedPower = $false
        foreach ($item in $todo) {
            try {
                Assert-WinCaffeMutationCanContinue -ErrorAction Stop
                Write-WinCaffeOperationTrace -Message ("phase=begin; operation=" + $item.Setting)
                if ($item.Kind -eq 'Registry') {
                    $before = Get-WinCaffeAdaptiveRegistryValue -Path $item.Path -Name $item.Name
                    if ($before.ReadError) { throw 'Lettura del valore attuale fallita.' }
                    $prev = [pscustomobject]@{ Kind = 'Registry'; Path = $item.Path; Name = $item.Name; Existed = $before.Existed; Value = $before.Value; ValueKind = $before.Kind }
                    if (-not (Test-Path -LiteralPath $item.Path)) { New-Item -Path $item.Path -Force -ErrorAction Stop | Out-Null }
                    $value = [long]$item.Value; if ($value -gt [int]::MaxValue) { $value = $value - 4294967296 }
                    New-ItemProperty -LiteralPath $item.Path -Name $item.Name -Value ([int]$value) -PropertyType DWord -Force -ErrorAction Stop | Out-Null
                } else {
                    $scheme = if ($item.Scheme) { [string]$item.Scheme } else { Get-WinCaffeAdaptiveActiveScheme }
                    if (-not $scheme) { throw 'Piano energetico attivo non identificabile.' }
                    $cur = Get-WinCaffeAdaptivePowerValue -Subgroup $item.Subgroup -Setting $item.PowerSetting -Scheme $scheme
                    if (-not $cur) { throw 'Lettura del valore powercfg fallita.' }
                    $prev = [pscustomobject]@{ Kind = 'Power'; Scheme = $scheme; Subgroup = $item.Subgroup; Setting = $item.PowerSetting; AC = $cur.AC }
                    $touchedPower = $true
                    powercfg /setacvalueindex $scheme $item.Subgroup $item.PowerSetting $item.Value 2>$null | Out-Null
                    Assert-WinCaffeNativeExit -Operation ('powercfg ' + $item.PowerSetting) -ExitCode $LASTEXITCODE -ErrorAction Stop
                }
                $done.Add($prev)
                Write-WinCaffeOperationTrace -Message ("phase=done; operation=" + $item.Setting)
                $result.Applied++
                if ($item.Reboot) { $result.Reboot = $true }
            } catch {
                $result.Failed++; $result.Errors += ($item.Setting + ': ' + $_.Exception.Message)
                Register-WinCaffeMutationFailure -Operation $item.Setting -Details $_.Exception.Message
                $aborted = $true
                break
            }
        }
        if (-not $aborted -and $touchedPower) {
            # Se il piano non si riattiva, le modifiche energetiche non sono verificate: si annulla tutto come per ogni altro errore.
            $activeNow = Get-WinCaffeAdaptiveActiveScheme
            if ($activeNow) { powercfg /setactive $activeNow 2>$null | Out-Null } else { $global:LASTEXITCODE = 1 }
            if ($LASTEXITCODE -ne 0) { $result.Failed++; $result.Errors += 'powercfg /setactive non riuscito: modifiche non verificate, le annullo.'; $aborted = $true }
        }
        if ($aborted) {
            # Applicazione transazionale: annulla le voci gia scritte, dalla piu recente (il rollback e un recupero: non si ferma al primo errore).
            $global:WinCaffeRecoveryDepth++
            try {
                for ($i = $done.Count - 1; $i -ge 0; $i--) {
                    try { Set-WinCaffeAdaptiveEntry -E $done[$i]; $result.RolledBack++ }
                    catch { $result.RollbackFailed++; $result.Errors += ('Rollback fallito (' + $done[$i].Name + $done[$i].Setting + '): ' + $_.Exception.Message) }
                }
            } finally { $global:WinCaffeRecoveryDepth-- }
            # Il riepilogo dice quante modifiche sono davvero rimaste: quelle il cui rollback e fallito.
            $result.Applied = $result.RollbackFailed
            if ($result.RollbackFailed -eq 0) { $result.Reboot = $false }
            if ($touchedPower) {
                $activeNow = Get-WinCaffeAdaptiveActiveScheme
                if ($activeNow) { powercfg /setactive $activeNow 2>$null | Out-Null } else { $global:LASTEXITCODE = 1 }
                if ($LASTEXITCODE -ne 0) { $result.Failed++; $result.Errors += 'powercfg /setactive dopo il rollback non riuscito: i valori sono stati rimessi ma non e confermato che il piano li abbia recepiti.' }
            }
        }
    } finally { Exit-WinCaffeSystemMutation $lease -ErrorAction Stop }
    return [pscustomobject]$result
}

function Invoke-WinCaffeAdaptiveIoRestore {
    [CmdletBinding()] param([string]$ScriptPath = $PSCommandPath)
    $path = Join-Path (Get-WinCaffeAdaptiveIoStateDirectory) 'original-values.json'
    $result = [ordered]@{ Restored = 0; Failed = 0; Errors = @() }
    if (-not (Test-Path -LiteralPath $path)) { Microsoft.PowerShell.Utility\Write-Host '  Nessun valore salvato: il Turbo I/O adattivo non e mai stato applicato su questo PC.' -ForegroundColor Yellow; return [pscustomobject]$result }
    $snapshot = Read-WinCaffeAdaptiveIoSnapshot -Path $path
    $entries = @($snapshot.GetEnumerator() | Sort-Object Name)
    $lease = Enter-WinCaffeSystemMutation -ScriptPath $ScriptPath -Description ('Ripristino Turbo I/O adattivo: rimette i ' + $entries.Count + ' valori originali salvati prima della sua applicazione.') -ErrorAction Stop
    try {
        $remaining = [ordered]@{}
        $touchedPower = $false
        # Il ripristino e un recupero: dopo un errore le altre voci vanno comunque provate (senza questo il controllo di sicurezza le blocca tutte).
        $global:WinCaffeRecoveryDepth++
        try {
        foreach ($p in $entries) {
            $e = $p.Value
            try {
                Assert-WinCaffeMutationCanContinue -ErrorAction Stop
                if ($e.Kind -eq 'Power') { $touchedPower = $true }
                Set-WinCaffeAdaptiveEntry -E $e
                $result.Restored++
            } catch {
                # Non si ferma: prova tutte le altre voci e tiene nello snapshot solo quelle non ripristinate.
                $result.Failed++; $result.Errors += ($p.Name + ': ' + $_.Exception.Message)
                $remaining[$p.Name] = $e
                Register-WinCaffeMutationFailure -Operation ('Ripristino ' + $p.Name) -Details $_.Exception.Message
            }
        }
        } finally { $global:WinCaffeRecoveryDepth-- }
        if ($touchedPower) {
            $activeNow = Get-WinCaffeAdaptiveActiveScheme
            if ($activeNow) { powercfg /setactive $activeNow 2>$null | Out-Null } else { $global:LASTEXITCODE = 1 }
            if ($LASTEXITCODE -ne 0) { $result.Failed++; $result.Errors += 'powercfg /setactive non riuscito dopo il ripristino.' }
        }
        if ($remaining.Count -eq 0 -and $result.Failed -eq 0) {
            Move-Item -LiteralPath $path -Destination ($path + '.restored-' + (Get-Date -Format 'yyyyMMdd-HHmmss')) -Force -ErrorAction SilentlyContinue
        } elseif ($remaining.Count -gt 0) {
            ($remaining | ConvertTo-Json -Depth 5) | Set-Content -LiteralPath ($path + '.tmp') -Encoding UTF8 -ErrorAction Stop
            Move-Item -LiteralPath ($path + '.tmp') -Destination $path -Force -ErrorAction Stop
        }
    } finally { Exit-WinCaffeSystemMutation $lease -ErrorAction Stop }
    return [pscustomobject]$result
}

# ------------------------------------------------------------------ presentazione console
function Show-WinCaffeAdaptiveIoPlan {
    param($Plan)
    $hw = $Plan.Hardware
    Microsoft.PowerShell.Utility\Write-Host ''
    Microsoft.PowerShell.Utility\Write-Host '  HARDWARE RILEVATO' -ForegroundColor Cyan
    Microsoft.PowerShell.Utility\Write-Host ("    CPU   : {0} | {1} | {2} core / {3} thread | {4} MHz{5}{6}" -f $hw.Cpu.Name, $hw.Cpu.Vendor, $hw.Cpu.Cores, $hw.Cpu.Threads, $hw.Cpu.MaxMHz, $(if ($hw.Cpu.Hybrid) { ' | ibrida P/E' }), $(if ($hw.Cpu.X3D) { ' | X3D' })) -ForegroundColor White
    foreach ($g in @($hw.Gpus)) { Microsoft.PowerShell.Utility\Write-Host ("    GPU   : {0} | {1} | {2}" -f $g.Name, $g.Vendor, $(if ($g.Dedicated) { 'dedicata' } else { 'integrata' })) -ForegroundColor White }
    Microsoft.PowerShell.Utility\Write-Host ("    RAM   : {0} GB {1}{2} | moduli: {3}" -f $hw.Ram.TotalGB, $hw.Ram.Type, $(if ($hw.Ram.MHz) { " $($hw.Ram.MHz) MHz" }), $hw.Ram.Modules) -ForegroundColor White
    foreach ($d in @($hw.Disks)) { Microsoft.PowerShell.Utility\Write-Host ("    Disco : {0} | {1} | {2} GB{3}" -f $d.Name, $d.Kind, $d.SizeGB, $(if ($d.System) { ' | disco di Windows' })) -ForegroundColor White }
    Microsoft.PowerShell.Utility\Write-Host ("    PC    : {0} | Windows build {1}" -f $hw.PcType, $hw.WindowsBuild) -ForegroundColor White
    Microsoft.PowerShell.Utility\Write-Host ''
    Microsoft.PowerShell.Utility\Write-Host '  PROFILO SU MISURA' -ForegroundColor Cyan
    foreach ($i in @($Plan.Items)) {
        $mark = if ($i.Change) { '»' } else { '=' }
        $color = if ($i.Change) { 'Green' } else { 'DarkGray' }
        Microsoft.PowerShell.Utility\Write-Host ("    {0} [{1}] {2}" -f $mark, $i.Area, $i.Setting) -ForegroundColor $color
        Microsoft.PowerShell.Utility\Write-Host ("        attuale: {0}  ->  proposto: {1}{2}" -f $i.Current, $i.Target, $(if (-not $i.Change) { '  (gia corretto)' })) -ForegroundColor DarkGray
        Microsoft.PowerShell.Utility\Write-Host ("        perche: {0}" -f $i.Reason) -ForegroundColor DarkGray
    }
    if (@($Plan.Notes).Count) {
        Microsoft.PowerShell.Utility\Write-Host ''
        Microsoft.PowerShell.Utility\Write-Host '  CONSIGLI E SCELTE PRUDENTI' -ForegroundColor Cyan
        foreach ($n in @($Plan.Notes)) { Microsoft.PowerShell.Utility\Write-Host ("    · {0}" -f $n) -ForegroundColor Yellow }
    }
    Microsoft.PowerShell.Utility\Write-Host ''
    Microsoft.PowerShell.Utility\Write-Host ("  Da modificare: {0} su {1}." -f $Plan.Changes, @($Plan.Items).Count) -ForegroundColor Cyan
}

# Voce del menu F di WinCaffe NEXT: mostra, chiede conferma, applica.
function Invoke-WinCaffeAdaptiveIoMenu {
    [CmdletBinding()] param([string]$ScriptPath = $PSCommandPath)
    Microsoft.PowerShell.Utility\Write-Host "`n  TURBO I/O ADATTIVO (BETA) - rilevamento hardware in corso..." -ForegroundColor Cyan
    $plan = New-WinCaffeAdaptiveIoPlan -Hardware (Get-WinCaffeHardwareProfile)
    Show-WinCaffeAdaptiveIoPlan -Plan $plan
    if ($plan.Changes -eq 0) { Microsoft.PowerShell.Utility\Write-Host '  Il PC ha gia tutti i valori adatti al suo hardware.' -ForegroundColor Green; return }
    if ((Microsoft.PowerShell.Utility\Read-Host '  Applicare il profilo su misura?  [1] Si  [2] No') -ne '1') { Microsoft.PowerShell.Utility\Write-Host '  Nessuna modifica eseguita.' -ForegroundColor Yellow; return }
    $r = Invoke-WinCaffeAdaptiveIoApply -Plan $plan -ScriptPath $ScriptPath
    Microsoft.PowerShell.Utility\Write-Host ("`n  Applicate {0}, non riuscite {1}, gia corrette {2}." -f $r.Applied, $r.Failed, $r.Skipped) -ForegroundColor $(if ($r.Failed) { 'Yellow' } else { 'Green' })
    if ($r.Reboot) { Microsoft.PowerShell.Utility\Write-Host '  Alcune impostazioni (kernel in RAM, HAGS) diventano attive dopo il riavvio.' -ForegroundColor Yellow }
    Microsoft.PowerShell.Utility\Write-Host '  I valori originali sono salvati: per tornare indietro usa "Ripristina Turbo I/O adattivo".' -ForegroundColor DarkGray
}

# ------------------------------------------------------------------ esecuzione diretta (app / console)
if ($Action -ne 'None' -and $MyInvocation.InvocationName -ne '.') {
    $code = 0
    $payload = [ordered]@{ Action = $Action; Ok = $true; Error = '' }
    try {
        . (Join-Path $PSScriptRoot 'WinCaffe.Safety.ps1')
        switch ($Action) {
            'Detect' { $payload.Hardware = Get-WinCaffeHardwareProfile }
            'Plan' { $plan = New-WinCaffeAdaptiveIoPlan -Hardware (Get-WinCaffeHardwareProfile); $payload.Plan = $plan; if (-not $Json) { Show-WinCaffeAdaptiveIoPlan -Plan $plan } }
            'Apply' {
                $plan = New-WinCaffeAdaptiveIoPlan -Hardware (Get-WinCaffeHardwareProfile)
                if (-not $Json) { Show-WinCaffeAdaptiveIoPlan -Plan $plan }
                $r = Invoke-WinCaffeAdaptiveIoApply -Plan $plan -ScriptPath $PSCommandPath
                $payload.Result = $r
                if ($r.Failed) { $code = 2; $payload.Ok = $false; $payload.Error = ($r.Errors -join '; ') }
            }
            'Restore' {
                $r = Invoke-WinCaffeAdaptiveIoRestore -ScriptPath $PSCommandPath
                $payload.Result = $r
                if ($r.Failed) { $code = 2; $payload.Ok = $false; $payload.Error = ($r.Errors -join '; ') }
            }
            'Menu' { Invoke-WinCaffeAdaptiveIoMenu -ScriptPath $PSCommandPath }
            'RestoreMenu' {
                Microsoft.PowerShell.Utility\Write-Host "`n  Ripristina i valori originali salvati prima del Turbo I/O adattivo." -ForegroundColor Cyan
                if ((Microsoft.PowerShell.Utility\Read-Host '  Confermi?  [1] Si  [2] No') -eq '1') {
                    $r = Invoke-WinCaffeAdaptiveIoRestore -ScriptPath $PSCommandPath
                    Microsoft.PowerShell.Utility\Write-Host ("  Ripristinati {0}, non riusciti {1}." -f $r.Restored, $r.Failed) -ForegroundColor $(if ($r.Failed) { 'Yellow' } else { 'Green' })
                    if ($r.Failed) { $code = 2 }
                }
            }
        }
    } catch {
        $code = 2; $payload.Ok = $false; $payload.Error = $_.Exception.Message
        if (-not $Json) { Microsoft.PowerShell.Utility\Write-Host ('  ✗ ' + $_.Exception.Message) -ForegroundColor Red }
    }
    if ($Json) { [Console]::Out.WriteLine($script:WinCaffeAdaptiveIoMarker + ($payload | ConvertTo-Json -Depth 8 -Compress)) }
    if (-not $NoPause -and -not $Json -and -not [Console]::IsInputRedirected) { [void](Microsoft.PowerShell.Utility\Read-Host 'Premi INVIO per chiudere') }
    exit $code
}
