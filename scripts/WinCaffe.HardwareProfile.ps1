# WinCaffe.HardwareProfile.ps1 - NET11 BUILD_PROVA_01
# Profilo PC scelto dall'utente (scelta MANUALE): famiglia di processore Intel/AMD dal 2001 a oggi e tipo di RAM.
# - Una sola domanda, 8 famiglie; la RAM mostra solo i tipi compatibili (se ce n'e uno solo viene scelto da solo).
# - Finestra con pulsanti (WinForms) quando c'e un utente; altrimenti menu numerato; senza utente usa il profilo salvato.
# - La scelta viene ricordata in ProgramData e riproposta (basta "Conferma").
# Questo modulo NON modifica il sistema: legge l'hardware, chiede e salva solo il proprio file di profilo.
# I valori restituiti da Get-WinCaffeCpuTuning vengono applicati dagli script, con le loro protezioni.

function Get-WinCaffeCpuFamilies {
    # CoreParkingMinAc / BoostModeAc = $null significa "lasciare il valore di Windows".
    @(
        [pscustomobject]@{ Number=1; Id='intel-legacy'; Vendor='Intel'; Label='Intel Pentium 4 / Pentium D / Core 2'; Years='2001-2008'; Ram=@('DDR2','DDR3'); CoreParkingMinAc=$null; BoostModeAc=$null; Hybrid=$false; Note='CPU a 1-4 core: si lasciano parcheggio e boost di Windows.' }
        [pscustomobject]@{ Number=2; Id='intel-core';   Vendor='Intel'; Label='Intel Core i3/i5/i7/i9 dalla 1a alla 11a gen.'; Years='2008-2021'; Ram=@('DDR3','DDR4'); CoreParkingMinAc=100; BoostModeAc=2; Hybrid=$false; Note='Core tutti uguali: core sempre attivi e Turbo Boost reattivo (solo a corrente).' }
        [pscustomobject]@{ Number=3; Id='intel-hybrid'; Vendor='Intel'; Label='Intel Core 12a, 13a, 14a gen. (P-core + E-core)'; Years='2021-2024'; Ram=@('DDR4','DDR5'); CoreParkingMinAc=$null; BoostModeAc=2; Hybrid=$true; Note='Ibride: il parcheggio resta a Thread Director (non si forzano gli E-core sempre attivi).' }
        [pscustomobject]@{ Number=4; Id='intel-ultra';  Vendor='Intel'; Label='Intel Core Ultra 5 / 7 / 9 (Serie 1 e 2)'; Years='2023-oggi'; Ram=@('DDR5'); CoreParkingMinAc=$null; BoostModeAc=2; Hybrid=$true; Note='Core Ultra (fino a 24 core, senza Hyper-Threading): parcheggio a Thread Director, boost reattivo.' }
        [pscustomobject]@{ Number=5; Id='amd-legacy';   Vendor='AMD';   Label='AMD Athlon / Athlon 64 / Phenom / FX'; Years='2001-2016'; Ram=@('DDR2','DDR3'); CoreParkingMinAc=$null; BoostModeAc=$null; Hybrid=$false; Note='CPU precedenti a Ryzen: si lasciano parcheggio e boost di Windows.' }
        [pscustomobject]@{ Number=6; Id='amd-ryzen';    Vendor='AMD';   Label='AMD Ryzen 3/5/7/9 (serie 1000-9000)'; Years='2017-oggi'; Ram=@('DDR4','DDR5'); CoreParkingMinAc=100; BoostModeAc=2; Hybrid=$false; Note='Ryzen fino a 16 core: core sempre attivi e boost reattivo (solo a corrente).' }
        [pscustomobject]@{ Number=7; Id='amd-x3d';      Vendor='AMD';   Label='AMD Ryzen X3D (3D V-Cache)'; Years='2022-oggi'; Ram=@('DDR4','DDR5'); CoreParkingMinAc=$null; BoostModeAc=1; Hybrid=$false; Note='X3D: il parcheggio NON va toccato (serve al driver V-Cache per scegliere il CCD giusto); boost normale per il calore.' }
        [pscustomobject]@{ Number=8; Id='amd-hedt';     Vendor='AMD';   Label='AMD Threadripper (da 24 a 32 core e oltre)'; Years='2017-oggi'; Ram=@('DDR4','DDR5'); CoreParkingMinAc=$null; BoostModeAc=1; Hybrid=$false; Note='Molti core: parcheggio di Windows (consumi a riposo), boost normale.' }
    )
}

function Get-WinCaffeRamLabel([string]$Ram) {
    switch ($Ram) { 'DDR2' { 'DDR / DDR2' } default { $Ram } }
}

function Get-WinCaffeHardwareProfilePath {
    if ($env:WINCAFFE_HARDWARE_PROFILE) { return $env:WINCAFFE_HARDWARE_PROFILE }
    Join-Path $env:ProgramData 'OGD Productions\WinCaffeNext\hardware-profile.json'
}

function New-WinCaffeHardwareProfile {
    param([Parameter(Mandatory)][string]$CpuId, [Parameter(Mandatory)][string]$Ram)
    $family = @(Get-WinCaffeCpuFamilies | Where-Object Id -eq $CpuId) | Select-Object -First 1
    if (-not $family) { throw "Profilo CPU sconosciuto: $CpuId" }
    if ($family.Ram -notcontains $Ram) { throw ("La RAM {0} non e compatibile con {1}." -f (Get-WinCaffeRamLabel $Ram), $family.Label) }
    [pscustomobject]@{ CpuId=$family.Id; Ram=$Ram; Family=$family }
}

function Get-WinCaffeHardwareProfile {
    $path = Get-WinCaffeHardwareProfilePath
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try {
        $raw = Get-Content -LiteralPath $path -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        return New-WinCaffeHardwareProfile -CpuId ([string]$raw.CpuId) -Ram ([string]$raw.Ram)
    } catch { return $null }   # file rovinato o vecchio: si richiede la scelta
}

function Save-WinCaffeHardwareProfile {
    param([Parameter(Mandatory)]$HardwareProfile)
    $path = Get-WinCaffeHardwareProfilePath
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force -ErrorAction Stop | Out-Null }
    [pscustomobject]@{ CpuId=$HardwareProfile.CpuId; Ram=$HardwareProfile.Ram; Saved=(Get-Date).ToString('s') } |
        ConvertTo-Json | Set-Content -LiteralPath $path -Encoding UTF8 -ErrorAction Stop
}

function Get-WinCaffeDetectedHardware {
    # Solo come aiuto a scegliere: la decisione resta all'utente.
    $info = [ordered]@{ CpuName='non rilevato'; Cores=0; Threads=0; RamGB=0; RamType='' }
    try {
        $cpu = Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1
        $info.CpuName = ([string]$cpu.Name).Trim(); $info.Cores = [int]$cpu.NumberOfCores; $info.Threads = [int]$cpu.NumberOfLogicalProcessors
    } catch {}
    try {
        $mods = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction Stop)
        $info.RamGB = [int][math]::Round((($mods | Measure-Object -Property Capacity -Sum).Sum) / 1GB)
        $code = [int]($mods | Select-Object -First 1).SMBIOSMemoryType
        $info.RamType = switch ($code) { 20 {'DDR2'} 21 {'DDR2'} 22 {'DDR2'} 24 {'DDR3'} 26 {'DDR4'} 34 {'DDR5'} 35 {'DDR5'} default {''} }
    } catch {}
    [pscustomobject]$info
}

function Get-WinCaffeCpuTuning {
    param([Parameter(Mandatory)]$HardwareProfile, [int]$TotalRamGB = 0)
    $f = $HardwareProfile.Family
    # Kernel in RAM solo con memoria moderna e abbondante; DDR/DDR2/DDR3 restano al default di Windows.
    $pagingExecutive = if ($HardwareProfile.Ram -in 'DDR4','DDR5' -and $TotalRamGB -ge 16) { 1 } else { 0 }
    [pscustomobject]@{
        PrioritySeparation     = 0x26   # quanti brevi variabili, priorita al programma in primo piano
        SystemResponsiveness   = 10     # minimo reale: Windows tratta 0 come 10
        CoreParkingMinAc       = $f.CoreParkingMinAc
        BoostModeAc            = $f.BoostModeAc
        DisablePagingExecutive = $pagingExecutive
        Summary = @(
            ("Processore: {0} ({1})" -f $f.Label, $f.Years),
            ("RAM: {0}{1}" -f (Get-WinCaffeRamLabel $HardwareProfile.Ram), $(if ($TotalRamGB -gt 0) { " - $TotalRamGB GB" } else { '' })),
            $f.Note,
            $(if ($pagingExecutive -eq 1) { 'Kernel tenuto in RAM (RAM moderna da almeno 16 GB).' } else { 'Kernel gestito da Windows (RAM sotto 16 GB o DDR3 e precedenti).' })
        )
    }
}

function Test-WinCaffeCanShowWindow {
    if (-not [Environment]::UserInteractive) { return $false }
    if ([Environment]::GetCommandLineArgs() -match '^-NonI') { return $false }
    if ($env:WINCAFFE_NO_GUI -eq '1') { return $false }
    return $IsWindows -or $PSVersionTable.PSEdition -eq 'Desktop'
}

# Costruisce la finestra senza mostrarla (cosi si puo provare senza clic). Restituisce la Form;
# dopo la chiusura la scelta e in $form.Tag.Result (CpuId, Ram) oppure $null se annullata.
function New-WinCaffeHardwareProfileForm {
    param([string]$Vendor, $Selected, $Detected)
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $families = @(Get-WinCaffeCpuFamilies | Where-Object { -not $Vendor -or $_.Vendor -eq $Vendor })
    $font = [Drawing.Font]::new('Segoe UI', 10)
    $form = [Windows.Forms.Form]@{ Text='WinCaffe - Il tuo PC'; StartPosition='CenterScreen'; FormBorderStyle='FixedDialog'; MaximizeBox=$false; MinimizeBox=$false; TopMost=$true; Font=$font; AutoScaleMode='Dpi'; BackColor=[Drawing.Color]::FromArgb(250,250,252) }
    $state = @{ Cpu=$null; Ram=$null; CpuButtons=@{}; RamButtons=@{}; Result=$null }
    $form.Tag = $state
    $y = 12
    $title = [Windows.Forms.Label]@{ Text='Scegli il processore e la RAM del tuo PC'; Font=[Drawing.Font]::new('Segoe UI Semibold', 12); AutoSize=$true; Location=[Drawing.Point]::new(16,$y) }
    $form.Controls.Add($title); $y += 32
    if ($Detected) {
        $hint = "Windows vede: {0} - {1} core / {2} thread - {3} GB{4}" -f $Detected.CpuName, $Detected.Cores, $Detected.Threads, $Detected.RamGB, $(if ($Detected.RamType) { ' ' + (Get-WinCaffeRamLabel $Detected.RamType) } else { '' })
        $form.Controls.Add([Windows.Forms.Label]@{ Text=$hint; ForeColor=[Drawing.Color]::DimGray; AutoSize=$false; Size=[Drawing.Size]::new(700,40); Location=[Drawing.Point]::new(16,$y) }); $y += 44
    }
    $vendors = @($families | Select-Object -ExpandProperty Vendor -Unique)
    $colWidth = if ($vendors.Count -gt 1) { 345 } else { 700 }
    $x = 16; $groupTop = $y; $maxBottom = $y
    foreach ($v in $vendors) {
        $list = @($families | Where-Object Vendor -eq $v)
        $box = [Windows.Forms.GroupBox]@{ Text="Processore $v"; Location=[Drawing.Point]::new($x,$groupTop); Size=[Drawing.Size]::new($colWidth, 34 + 52*$list.Count) }
        $by = 26
        foreach ($fam in $list) {
            $rb = [Windows.Forms.RadioButton]@{ Text=("{0}`n{1}" -f $fam.Label, $fam.Years); Tag=$fam.Id; AutoSize=$false; Size=[Drawing.Size]::new($colWidth-24,48); Location=[Drawing.Point]::new(12,$by) }
            $rb.add_CheckedChanged({ param($s,$e) if ($s.Checked) { $st = $s.FindForm().Tag; foreach ($o in $st.CpuButtons.Values) { if ($o -ne $s) { $o.Checked = $false } }; $st.Cpu = [string]$s.Tag; & $st.Refresh $st } })
            $state.CpuButtons[$fam.Id] = $rb; $box.Controls.Add($rb); $by += 52
        }
        $form.Controls.Add($box); $x += $colWidth + 10
        $maxBottom = [math]::Max($maxBottom, $groupTop + $box.Height)
    }
    $y = $maxBottom + 10
    $ramBox = [Windows.Forms.GroupBox]@{ Text='Memoria RAM'; Location=[Drawing.Point]::new(16,$y); Size=[Drawing.Size]::new(700,62) }
    $rx = 14
    foreach ($ram in 'DDR2','DDR3','DDR4','DDR5') {
        $rb = [Windows.Forms.RadioButton]@{ Text=(Get-WinCaffeRamLabel $ram); Tag=$ram; AutoSize=$true; Location=[Drawing.Point]::new($rx,26); Enabled=$false }
        $rb.add_CheckedChanged({ param($s,$e) if ($s.Checked) { $st = $s.FindForm().Tag; $st.Ram = [string]$s.Tag; & $st.Refresh $st } })
        $state.RamButtons[$ram] = $rb; $ramBox.Controls.Add($rb); $rx += 160
    }
    $form.Controls.Add($ramBox); $y += 72
    $summary = [Windows.Forms.Label]@{ Text='Seleziona il processore: la RAM mostra solo i tipi compatibili.'; AutoSize=$false; Size=[Drawing.Size]::new(700,64); Location=[Drawing.Point]::new(16,$y); ForeColor=[Drawing.Color]::FromArgb(30,90,160) }
    $form.Controls.Add($summary); $y += 70
    $ok = [Windows.Forms.Button]@{ Text='Conferma'; Size=[Drawing.Size]::new(130,36); Location=[Drawing.Point]::new(446,$y); Enabled=$false; DialogResult='OK' }
    $cancel = [Windows.Forms.Button]@{ Text='Annulla'; Size=[Drawing.Size]::new(130,36); Location=[Drawing.Point]::new(586,$y); DialogResult='Cancel' }
    $form.Controls.Add($ok); $form.Controls.Add($cancel); $form.AcceptButton = $ok; $form.CancelButton = $cancel
    $form.ClientSize = [Drawing.Size]::new(732, $y + 50)
    $state.Ok = $ok; $state.Summary = $summary
    $state.Families = $families
    $state.Refresh = {
        param($state)
        $fam = @($state.Families | Where-Object Id -eq $state.Cpu) | Select-Object -First 1
        foreach ($k in @($state.RamButtons.Keys)) {
            $b = $state.RamButtons[$k]; $allowed = $fam -and $fam.Ram -contains $k
            $b.Enabled = [bool]$allowed
            if (-not $allowed -and $b.Checked) { $b.Checked = $false; $state.Ram = $null }
        }
        if ($fam -and $fam.Ram.Count -eq 1 -and -not $state.RamButtons[$fam.Ram[0]].Checked) { $state.RamButtons[$fam.Ram[0]].Checked = $true; return }
        if ($state.Ram -and $fam -and $fam.Ram -notcontains $state.Ram) { $state.Ram = $null }
        $state.Ok.Enabled = [bool]($fam -and $state.Ram)
        $state.Summary.Text = if ($fam -and $state.Ram) { $fam.Note } elseif ($fam) { 'Ora scegli il tipo di RAM.' } else { 'Seleziona il processore: la RAM mostra solo i tipi compatibili.' }
    }
    $ok.add_Click({ param($s,$e) $st = $s.FindForm().Tag; $st.Result = [pscustomobject]@{ CpuId=$st.Cpu; Ram=$st.Ram } })
    if ($Selected -and $state.CpuButtons.ContainsKey($Selected.CpuId)) {
        $state.CpuButtons[$Selected.CpuId].Checked = $true
        if ($state.RamButtons[$Selected.Ram].Enabled) { $state.RamButtons[$Selected.Ram].Checked = $true }
    }
    return $form
}

function Read-WinCaffeHardwareProfileConsole {
    param([string]$Vendor, $Detected)
    $families = @(Get-WinCaffeCpuFamilies | Where-Object { -not $Vendor -or $_.Vendor -eq $Vendor })
    Write-Host ''
    Write-Host '  CHE PROCESSORE HAI?' -ForegroundColor Cyan
    if ($Detected) { Write-Host ("  (Windows vede: {0}, {1} core, {2} GB)" -f $Detected.CpuName, $Detected.Cores, $Detected.RamGB) -ForegroundColor DarkGray }
    for ($i = 0; $i -lt $families.Count; $i++) { Write-Host ("  [{0}] {1} ({2})" -f ($i+1), $families[$i].Label, $families[$i].Years) }
    Write-Host '  [0] Annulla'
    $c = Read-Host '  Scelta'
    $n = 0; if (-not [int]::TryParse($c, [ref]$n) -or $n -lt 1 -or $n -gt $families.Count) { return $null }
    $fam = $families[$n-1]
    $ram = $fam.Ram[0]
    if ($fam.Ram.Count -gt 1) {
        Write-Host '  CHE RAM HAI?' -ForegroundColor Cyan
        for ($i = 0; $i -lt $fam.Ram.Count; $i++) { Write-Host ("  [{0}] {1}" -f ($i+1), (Get-WinCaffeRamLabel $fam.Ram[$i])) }
        Write-Host '  [0] Annulla'
        $c = Read-Host '  Scelta'
        if (-not [int]::TryParse($c, [ref]$n) -or $n -lt 1 -or $n -gt $fam.Ram.Count) { return $null }
        $ram = $fam.Ram[$n-1]
    } else { Write-Host ("  RAM: {0} (l'unica compatibile)" -f (Get-WinCaffeRamLabel $ram)) -ForegroundColor DarkGray }
    [pscustomobject]@{ CpuId=$fam.Id; Ram=$ram }
}

# Punto d'ingresso per gli script. -Vendor limita la scelta (es. profilo AMD di Hyper Gaming).
# Restituisce il profilo (gia salvato) oppure $null se l'utente annulla o non c'e nessuno a cui chiedere.
function Select-WinCaffeHardwareProfile {
    param([ValidateSet('','Intel','AMD')][string]$Vendor = '', [switch]$NoGui)
    $saved = Get-WinCaffeHardwareProfile
    if ($saved -and $Vendor -and $saved.Family.Vendor -ne $Vendor) { $saved = $null }
    $interactive = [Environment]::UserInteractive -and -not ([Environment]::GetCommandLineArgs() -match '^-NonI')
    if (-not $interactive) { return $saved }   # avvio dall'app senza console: solo profilo salvato
    $detected = Get-WinCaffeDetectedHardware
    $choice = $null
    if (-not $NoGui -and (Test-WinCaffeCanShowWindow)) {
        try {
            $form = New-WinCaffeHardwareProfileForm -Vendor $Vendor -Selected $saved -Detected $detected
            try { [void]$form.ShowDialog(); $choice = $form.Tag.Result } finally { $form.Dispose() }
        } catch {
            Write-Warning ("Finestra di scelta non disponibile ({0}): uso il menu." -f $_.Exception.Message)
            $choice = Read-WinCaffeHardwareProfileConsole -Vendor $Vendor -Detected $detected
        }
    } else {
        $choice = Read-WinCaffeHardwareProfileConsole -Vendor $Vendor -Detected $detected
    }
    if (-not $choice) { return $null }
    $hp = New-WinCaffeHardwareProfile -CpuId $choice.CpuId -Ram $choice.Ram
    try { Save-WinCaffeHardwareProfile -HardwareProfile $hp } catch { Write-Warning ("Profilo non salvato: {0}" -f $_.Exception.Message) }
    return $hp
}
