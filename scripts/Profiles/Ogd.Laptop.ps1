








# WinCaffe function trace v2

# WinCaffe trace transport bootstrap
. (Join-Path $PSScriptRoot '..\WinCaffe.Trace.ps1')
# End WinCaffe trace transport bootstrap
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/Profiles/Ogd.Laptop.ps1:script","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
. (Join-Path $PSScriptRoot '..\WinCaffe.Safety.ps1')



Set-StrictMode -Version Latest

function Set-OgdLaptopBasePowerSettings {
    [CmdletBinding()]
    param()

    




# WinCaffe scoped mutation









# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/Profiles/Ogd.Laptop.ps1:Set-OgdLaptopBasePowerSettings:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$__wcMutationLease1=Enter-WinCaffeSystemMutation -ScriptPath $PSCommandPath -Description 'Set-OgdLaptopBasePowerSettings. Effetti: creazione chiavi/percorso, piano energetico, registro. Destinazioni note: HKLM:\SYSTEM\CurrentControlSet\Services\storahci\Parameters\Device. I preset di reset legacy non sono snapshot completi; possono richiedere riavvio.' -BoundParameters $PSBoundParameters -ErrorAction Stop
try {
$storagePath = 'HKLM:\SYSTEM\CurrentControlSet\Services\storahci\Parameters\Device'
    if(-not (Test-Path -LiteralPath $storagePath)){
        # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=New-Item riga 21'
New-Item -Path $storagePath -Force -ErrorAction Stop | Out-Null
Write-WinCaffeOperationTrace -Message 'phase=done; operation=New-Item riga 21'
} catch { Register-WinCaffeMutationFailure -Operation 'New-Item riga 21' -Details $_.Exception.Message; throw }
    }
    # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=New-ItemProperty riga 23'
New-ItemProperty -Path $storagePath -Name 'StartIo' -Value 0 -PropertyType DWord -Force -ErrorAction Stop | Out-Null
Write-WinCaffeOperationTrace -Message 'phase=done; operation=New-ItemProperty riga 23'
} catch { Register-WinCaffeMutationFailure -Operation 'New-ItemProperty riga 23' -Details $_.Exception.Message; throw }

    $schemeOutput = powercfg.exe /getactivescheme 2>$null
    if($LASTEXITCODE -ne 0 -or $schemeOutput -notmatch 'GUID:\s+([a-f0-9\-]{36})'){
        throw 'Impossibile identificare il piano energetico attivo.'
    }
    $scheme = $Matches[1]
    # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=powercfg.exe riga 30'
powercfg.exe /setdcvalueindex $scheme SUB_SLEEP RTCWAKE 0 | Out-Null
Assert-WinCaffeNativeExit -Operation 'powercfg.exe riga 30' -ExitCode $LASTEXITCODE -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=powercfg.exe riga 30'
} catch { Register-WinCaffeMutationFailure -Operation 'powercfg.exe riga 30' -Details $_.Exception.Message; throw }
    if($LASTEXITCODE -ne 0){ throw 'Impossibile disattivare i wake timer a batteria.' }
    # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=powercfg.exe riga 32'
powercfg.exe /setacvalueindex $scheme SUB_SLEEP RTCWAKE 0 | Out-Null
Assert-WinCaffeNativeExit -Operation 'powercfg.exe riga 32' -ExitCode $LASTEXITCODE -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=powercfg.exe riga 32'
} catch { Register-WinCaffeMutationFailure -Operation 'powercfg.exe riga 32' -Details $_.Exception.Message; throw }
    if($LASTEXITCODE -ne 0){ throw 'Impossibile disattivare i wake timer in alimentazione.' }
    # WinCaffe checked mutation
try {
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=begin; operation=powercfg.exe riga 34'
powercfg.exe /setactive $scheme | Out-Null
Assert-WinCaffeNativeExit -Operation 'powercfg.exe riga 34' -ExitCode $LASTEXITCODE -ErrorAction Stop
Write-WinCaffeOperationTrace -Message 'phase=done; operation=powercfg.exe riga 34'
} catch { Register-WinCaffeMutationFailure -Operation 'powercfg.exe riga 34' -Details $_.Exception.Message; throw }
    if($LASTEXITCODE -ne 0){ throw 'Impossibile riattivare il piano energetico modificato.' }

    [pscustomobject]@{
        SchemeGuid = $scheme
        WakeTimersAc = 'Disabled'
        WakeTimersDc = 'Disabled'
        StorageResumeProfile = 'Applied'
    }
} finally { Exit-WinCaffeSystemMutation $__wcMutationLease1 -ErrorAction Stop }

}
