param(
    [Parameter(Mandatory)][ValidateSet('BootMenu','ExplorerFolders','ErrorDetails')][string]$Feature,
    [Parameter(Mandatory)][ValidateSet('Apply','Revert')][string]$Mode
)


# WinCaffe system-change preflight v1











# WinCaffe function trace v2

# WinCaffe trace transport bootstrap
. (Join-Path $PSScriptRoot '..\..\WinCaffe.Trace.ps1')
# End WinCaffe trace transport bootstrap
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/Community/IlGentiluomoDigitale/WindowsTools.Core.ps1:script","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
. (Join-Path $PSScriptRoot '..\..\WinCaffe.Safety.ps1')
# WinCaffe root workflow lease
$__wcRootLease=if ($true) { Enter-WinCaffeSystemMutation -AllowLight:($Feature -ne 'BootMenu') -ScriptPath $PSCommandPath -Description 'Miglioria Windows selezionata: menu avvio F8, preferenze cartelle Explorer o dettagli errori/BSOD. Puo modificare registro e configurazione avvio, e riavviare Explorer.' -BoundParameters $PSBoundParameters -ErrorAction Stop } else { $null }
try {
$ErrorActionPreference = 'Stop'
$stateRoot = Join-Path $env:LOCALAPPDATA 'OGD Productions\WinCaffeOptimizerAPP\community-state'
New-Item -ItemType Directory -Path $stateRoot -Force | Out-Null

function Assert-Administrator {
    












# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/Community/IlGentiluomoDigitale/WindowsTools.Core.ps1:Assert-Administrator:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    if(-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){
        throw 'Questa funzione richiede l avvio come amministratore.'
    }
}
function Invoke-NativeChecked([string]$File,[string[]]$Arguments){
    












# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/Community/IlGentiluomoDigitale/WindowsTools.Core.ps1:Invoke-NativeChecked:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
& $File @Arguments
    if($LASTEXITCODE -ne 0){ throw "$File non riuscito (codice $LASTEXITCODE)." }
}
function Restart-ExplorerSafely {
    



# WinCaffe checked mutation









# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/Community/IlGentiluomoDigitale/WindowsTools.Core.ps1:Restart-ExplorerSafely:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=Stop-Process riga 42'
Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=Stop-Process riga 42'
} catch { Register-WinCaffeMutationFailure -Operation 'Stop-Process riga 42' -Details $_.Exception.Message; throw }
    [void](Start-WinCaffeExplorerIfMissing)
}

try {
    switch($Feature){
        'BootMenu' {
            Assert-Administrator
            $stateFile=Join-Path $stateRoot 'boot-menu.json'
            if($Mode -eq 'Apply'){
                if(-not (Test-Path $stateFile)){
                    $power=Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -ErrorAction SilentlyContinue
                    [pscustomobject]@{ HibernateEnabled=if($null -ne $power.HibernateEnabled){[int]$power.HibernateEnabled}else{$null} } |
                        ConvertTo-Json | Set-Content -LiteralPath $stateFile -Encoding UTF8
                }
                Invoke-NativeChecked bcdedit.exe @('/set','{current}','bootmenupolicy','legacy')
                Invoke-NativeChecked powercfg.exe @('/hibernate','off')
                Write-Host '[OK] Menu F8 legacy abilitato; ibernazione e Avvio rapido disattivati.'
            } else {
                Invoke-NativeChecked bcdedit.exe @('/set','{current}','bootmenupolicy','standard')
                if(Test-Path $stateFile){
                    $state=Get-Content $stateFile -Raw | ConvertFrom-Json
                    if($state.HibernateEnabled -eq 1){ Invoke-NativeChecked powercfg.exe @('/hibernate','on') }
                    elseif($state.HibernateEnabled -eq 0){ Invoke-NativeChecked powercfg.exe @('/hibernate','off') }
                }
                Write-Host '[OK] Menu di avvio standard ripristinato; stato ibernazione precedente ripristinato quando disponibile.'
            }
        }
        'ExplorerFolders' {
            $backupMru=Join-Path $stateRoot 'explorer-BagMRU.reg'
            $backupBags=Join-Path $stateRoot 'explorer-Bags.reg'
            if($Mode -eq 'Apply'){
                if(-not (Test-Path $backupMru)){ & reg.exe export 'HKCU\SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\Shell\BagMRU' $backupMru /y 2>$null | Out-Null }
                if(-not (Test-Path $backupBags)){ & reg.exe export 'HKCU\SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags' $backupBags /y 2>$null | Out-Null }
                # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=Remove-Item riga 77'
Remove-Item 'HKCU:\SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\Shell\BagMRU' -Recurse -Force -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=Remove-Item riga 77'
} catch { Register-WinCaffeMutationFailure -Operation 'Remove-Item riga 77' -Details $_.Exception.Message; throw }
                # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=Remove-Item riga 78'
Remove-Item 'HKCU:\SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags' -Recurse -Force -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=Remove-Item riga 78'
} catch { Register-WinCaffeMutationFailure -Operation 'Remove-Item riga 78' -Details $_.Exception.Message; throw }
                $shell='HKCU:\SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell'
                # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=New-Item riga 80'
New-Item $shell -Force -ErrorAction Stop | Out-Null
Write-WinCaffeOperationTrace -Message 'phase=done; operation=New-Item riga 80'
} catch { Register-WinCaffeMutationFailure -Operation 'New-Item riga 80' -Details $_.Exception.Message; throw }
                # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=New-ItemProperty riga 81'
New-ItemProperty $shell -Name FolderType -Value NotSpecified -PropertyType String -Force -ErrorAction Stop | Out-Null
Write-WinCaffeOperationTrace -Message 'phase=done; operation=New-ItemProperty riga 81'
} catch { Register-WinCaffeMutationFailure -Operation 'New-ItemProperty riga 81' -Details $_.Exception.Message; throw }
                Restart-ExplorerSafely
                Write-Host '[OK] Preferenze cartelle azzerate e tipo automatico disattivato. Explorer riavviato.'
            } else {
                # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=Remove-Item riga 85'
Remove-Item 'HKCU:\SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\Shell\BagMRU' -Recurse -Force -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=Remove-Item riga 85'
} catch { Register-WinCaffeMutationFailure -Operation 'Remove-Item riga 85' -Details $_.Exception.Message; throw }
                # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=Remove-Item riga 86'
Remove-Item 'HKCU:\SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags' -Recurse -Force -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=Remove-Item riga 86'
} catch { Register-WinCaffeMutationFailure -Operation 'Remove-Item riga 86' -Details $_.Exception.Message; throw }
                if(Test-Path $backupMru){ Invoke-NativeChecked reg.exe @('import',$backupMru) }
                if(Test-Path $backupBags){ Invoke-NativeChecked reg.exe @('import',$backupBags) }
                Restart-ExplorerSafely
                Write-Host '[OK] Preferenze cartelle precedenti ripristinate quando disponibili.'
            }
        }
        'ErrorDetails' {
            Assert-Administrator
            $stateFile=Join-Path $stateRoot 'error-details.json'
            $statusPath='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
            $crashPath='HKLM:\SYSTEM\CurrentControlSet\Control\CrashControl'
            if($Mode -eq 'Apply'){
                if(-not (Test-Path $stateFile)){
                    $s=Get-ItemProperty $statusPath -ErrorAction SilentlyContinue
                    $c=Get-ItemProperty $crashPath -ErrorAction SilentlyContinue
                    [pscustomobject]@{
                        VerboseStatusExists=$null -ne $s.VerboseStatus; VerboseStatus=$s.VerboseStatus
                        DisplayParametersExists=$null -ne $c.DisplayParameters; DisplayParameters=$c.DisplayParameters
                    } | ConvertTo-Json | Set-Content -LiteralPath $stateFile -Encoding UTF8
                }
                # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=New-ItemProperty riga 107'
New-ItemProperty $statusPath -Name VerboseStatus -Value 1 -PropertyType DWord -Force -ErrorAction Stop | Out-Null
Write-WinCaffeOperationTrace -Message 'phase=done; operation=New-ItemProperty riga 107'
} catch { Register-WinCaffeMutationFailure -Operation 'New-ItemProperty riga 107' -Details $_.Exception.Message; throw }
                # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=New-ItemProperty riga 108'
New-ItemProperty $crashPath -Name DisplayParameters -Value 1 -PropertyType DWord -Force -ErrorAction Stop | Out-Null
Write-WinCaffeOperationTrace -Message 'phase=done; operation=New-ItemProperty riga 108'
} catch { Register-WinCaffeMutationFailure -Operation 'New-ItemProperty riga 108' -Details $_.Exception.Message; throw }
                Write-Host '[OK] Messaggi dettagliati di avvio/arresto e parametri BSOD abilitati.'
            } else {
                if(Test-Path $stateFile){
                    $state=Get-Content $stateFile -Raw | ConvertFrom-Json
                    if($state.VerboseStatusExists){# WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=New-ItemProperty riga 113'
New-ItemProperty $statusPath -Name VerboseStatus -Value ([int]$state.VerboseStatus) -PropertyType DWord -Force -ErrorAction Stop|Out-Null
Write-WinCaffeOperationTrace -Message 'phase=done; operation=New-ItemProperty riga 113'
} catch { Register-WinCaffeMutationFailure -Operation 'New-ItemProperty riga 113' -Details $_.Exception.Message; throw }}else{# WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=Remove-ItemProperty riga 113'
Remove-WinCaffeItemPropertyIfPresent $statusPath -Name VerboseStatus -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=Remove-ItemProperty riga 113'
} catch { Register-WinCaffeMutationFailure -Operation 'Remove-ItemProperty riga 113' -Details $_.Exception.Message; throw }}
                    if($state.DisplayParametersExists){# WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=New-ItemProperty riga 114'
New-ItemProperty $crashPath -Name DisplayParameters -Value ([int]$state.DisplayParameters) -PropertyType DWord -Force -ErrorAction Stop|Out-Null
Write-WinCaffeOperationTrace -Message 'phase=done; operation=New-ItemProperty riga 114'
} catch { Register-WinCaffeMutationFailure -Operation 'New-ItemProperty riga 114' -Details $_.Exception.Message; throw }}else{# WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=Remove-ItemProperty riga 114'
Remove-WinCaffeItemPropertyIfPresent $crashPath -Name DisplayParameters -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=Remove-ItemProperty riga 114'
} catch { Register-WinCaffeMutationFailure -Operation 'Remove-ItemProperty riga 114' -Details $_.Exception.Message; throw }}
                } else {
                    # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=Remove-ItemProperty riga 116'
Remove-WinCaffeItemPropertyIfPresent $statusPath -Name VerboseStatus -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=Remove-ItemProperty riga 116'
} catch { Register-WinCaffeMutationFailure -Operation 'Remove-ItemProperty riga 116' -Details $_.Exception.Message; throw }
                    # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=Remove-ItemProperty riga 117'
Remove-WinCaffeItemPropertyIfPresent $crashPath -Name DisplayParameters -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=Remove-ItemProperty riga 117'
} catch { Register-WinCaffeMutationFailure -Operation 'Remove-ItemProperty riga 117' -Details $_.Exception.Message; throw }
                }
                Write-Host '[OK] Impostazioni dettagli errori ripristinate.'
            }
        }
    }
    exit 0
} catch {
    Write-Error $_.Exception.Message
    exit 2
}

} finally { Exit-WinCaffeSystemMutation $__wcRootLease -ErrorAction Stop }
