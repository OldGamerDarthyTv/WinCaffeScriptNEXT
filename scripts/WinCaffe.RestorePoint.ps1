#Requires -Version 7.7
param([Parameter(Mandatory)][string]$Description,[long]$SequenceNumber=0,[switch]$VerifyOnly,[string]$Token='')











# WinCaffe function trace v2

# WinCaffe trace transport bootstrap
. (Join-Path $PSScriptRoot 'WinCaffe.Trace.ps1')
# End WinCaffe trace transport bootstrap
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.RestorePoint.ps1:script","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$ErrorActionPreference='Stop'
# HF2: ogni errore (anche durante il caricamento degli helper) produce una riga WINCAFFE_RESTORE_ERROR leggibile
# con codice e motivo; la conferma positiva arriva solo dopo il completamento del cleanup (frequenza ripristinata).
function Write-WinCaffeRestoreError([string]$Message,[int]$ExitCode){
    $code=if($Message -match '^(Restore[A-Za-z]+):'){$Matches[1]}elseif($Message -match '(?i)frequenza'){'RestoreFrequency'}elseif($Message -match '(?i)disabilitat|disabled|protezione'){'RestoreDisabled'}else{'RestoreFailed'}
    # Solo testo ASCII senza apostrofi: il setup legge il JSON grezzo dal log (niente sequenze ').
    $text=($Message -replace '^Restore[A-Za-z]+:\s*','' -replace '[\r\n]+',' ' -replace "['`"\\<>&]",' ').Trim()
    if($text.Length -gt 600){$text=$text.Substring(0,600)+'...'}
    Write-Output ('WINCAFFE_RESTORE_ERROR='+(@{Code=$code;ExitCode=$ExitCode;Message=$text;Token=$Token}|ConvertTo-Json -Compress))
}
try { . (Join-Path $PSScriptRoot 'WinCaffe.Safety.ps1') }
catch { Write-WinCaffeRestoreError ('RestoreHelperLoad: caricamento helper non riuscito: '+$_.Exception.Message) 4; exit 4 }
try {
    if($VerifyOnly){
        # NET11 BUILD_PROVA_01: verifica con CIM SystemRestore (Get-ComputerRestorePoint esiste solo in 5.1).
        $point=@(Find-WinCaffeRestorePoint -Description $Description -SequenceNumber $SequenceNumber|Select-Object -First 1)
        if($point.Count -ne 1){throw 'RestoreNotFound: punto di ripristino non presente.'}
        $point=[pscustomobject]@{Description=$Description;SequenceNumber=$SequenceNumber}
    }else{
        $point=New-WinCaffeVerifiedRestorePoint $Description
        # Riga solo informativa per i log (i lettori cercano soltanto WINCAFFE_RESTORE_POINT= / WINCAFFE_RESTORE_ERROR=).
        if($point.PSObject.Properties['Method'] -and $point.Method -eq 'Cim'){Write-Output 'WinCaffe: API nativa rifiutata da Windows, punto creato con il ripiego CIM (SystemRestore.CreateRestorePoint).'}
    }
    Write-Output ('WINCAFFE_RESTORE_POINT='+([pscustomobject]@{Description=[string]$point.Description;SequenceNumber=[long]$point.SequenceNumber;Token=$Token}|ConvertTo-Json -Compress))
    exit 0
} catch {
    $busy=$_.Exception.Message -like 'RestoreBusy:*'
    if($_.Exception.Message -like 'RestoreTimeout:*'){
        # 1.0.46.0 Build 4 HF1: la chiamata di Windows e ancora bloccata in un thread: si chiude il processo in modo forzato
        # (dopo aver gia ripristinato frequenza e blocco) cosi il setup riceve subito la risposta.
        Write-WinCaffeRestoreError $_.Exception.Message 5
        [Console]::Out.Flush()
        [Environment]::Exit(5)
    }
    Write-WinCaffeRestoreError $_.Exception.Message $(if($busy){3}else{2})
    exit $(if($busy){3}else{2})
}
