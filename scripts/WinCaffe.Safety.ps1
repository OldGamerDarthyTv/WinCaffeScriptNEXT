# System-change preflight. Loading these definitions never changes Windows.











# WinCaffe function trace v2

# WinCaffe trace transport bootstrap
. (Join-Path $PSScriptRoot 'WinCaffe.Trace.ps1')
# End WinCaffe trace transport bootstrap
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:script","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$script:WinCaffeSafetyModuleRoot=$PSScriptRoot
# NET11 BUILD_PROVA_01: helper C# del punto di ripristino (sorgente in tools\RestorePointHelper). Il PowerShell 7
# del Microsoft Store e un processo impacchettato e Ripristino configurazione di sistema lo rifiuta; l helper e un
# normale programma desktop. Variabile d ambiente perche la creazione gira in un runspace separato (niente $PSScriptRoot).
if(-not $env:WINCAFFE_RESTORE_HELPER){$env:WINCAFFE_RESTORE_HELPER=Join-Path $PSScriptRoot 'Core\WinCaffe.RestorePointHelper.exe'}
if(-not (Get-Variable WinCaffeSafetyDepth -Scope Global -ErrorAction SilentlyContinue)){$global:WinCaffeSafetyDepth=0}
if(-not (Get-Variable WinCaffeMutationFailures -Scope Global -ErrorAction SilentlyContinue)){$global:WinCaffeMutationFailures=0}
if(-not (Get-Variable WinCaffeRecoveryDepth -Scope Global -ErrorAction SilentlyContinue)){$global:WinCaffeRecoveryDepth=0}
if(-not (Get-Variable WinCaffeSafetyLeases -Scope Global -ErrorAction SilentlyContinue)){$global:WinCaffeSafetyLeases=New-Object 'Collections.Generic.List[object]'}
function Invoke-WinCaffeRestorePointHelper {
    [CmdletBinding()]param([string]$Description,[long]$SequenceNumber=0,[switch]$VerifyOnly)
    










# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Invoke-WinCaffeRestorePointHelper:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
# NET11 BUILD_PROVA_01: l helper gira nello stesso PowerShell 7.7+ (processo separato per il limite di tempo).
$shell=Join-Path $PSHOME 'pwsh.exe'
    if(-not (Test-Path -LiteralPath $shell)){throw 'RestoreHelperStart: pwsh.exe di PowerShell 7.7 non trovato.'}
    $arguments=@('-NoProfile','-NonInteractive','-ExecutionPolicy','Bypass','-File',(Join-Path $script:WinCaffeSafetyModuleRoot 'WinCaffe.RestorePoint.ps1'),'-Description',$Description)
    $token=[guid]::NewGuid().ToString('N')
    $arguments+=@('-Token',$token)
    if($VerifyOnly){$arguments+=@('-VerifyOnly','-SequenceNumber',[string]$SequenceNumber)}
    $markers=New-Object System.Collections.Generic.List[string];$failure=$null
    & $shell @arguments 2>&1|ForEach-Object {
        $line=[string]$_
        if($line.StartsWith('WINCAFFE_RESTORE_POINT=')){
            if($line.Length -gt 4096){throw 'Riscontro del punto di ripristino troppo grande.'};$markers.Add($line)
        }elseif($line.StartsWith('WINCAFFE_RESTORE_ERROR=')){
            try{$failure=$line.Substring('WINCAFFE_RESTORE_ERROR='.Length)|ConvertFrom-Json -ErrorAction Stop}catch{$failure=[pscustomobject]@{Code='RestoreFailed';Message=$line}}
        }else{
            if($line.Length -gt 8192){$line='[riga diagnostica troppo lunga omessa]'}
            # In console le righe dell'helper restano testo normale (niente prefisso DETTAGLIATO).
            if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $line -Verbose}elseif($line.Trim()){Microsoft.PowerShell.Utility\Write-Host $line -ForegroundColor DarkGray}
            if('WinCaffeScriptTrace' -as [type]){[WinCaffeScriptTrace]::Event('RestorePointHelper',$line)}
        }
    }
    $exit=$LASTEXITCODE
    if($exit -ne 0){
        if($failure){throw ('{0}: {1} (codice {2})' -f $failure.Code,$failure.Message,$exit)}
        throw "RestoreFailed: Preflight Ripristino configurazione di sistema non riuscito (codice $exit)."
    }
    # HF2: conferma positiva univoca e legata a questo tentativo.
    if($markers.Count -eq 0){throw 'RestoreUnconfirmed: riscontro del punto di ripristino mancante.'}
    if($markers.Count -gt 1){throw 'RestoreUnconfirmed: riscontri multipli del punto di ripristino.'}
    $point=$markers[0].Substring('WINCAFFE_RESTORE_POINT='.Length)|ConvertFrom-Json -ErrorAction Stop
    if([string]$point.Token -ne $token){throw 'RestoreUnconfirmed: riscontro non corrispondente a questo tentativo.'}
    if([long]$point.SequenceNumber -le 0 -or [string]$point.Description -ne $Description){throw 'RestoreUnconfirmed: sequenza o descrizione del punto non valide.'}
    return [pscustomobject]@{Description=[string]$point.Description;SequenceNumber=[long]$point.SequenceNumber}

}
function Get-WinCaffeRestoreJournalPath {
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Get-WinCaffeRestoreJournalPath:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
return Join-Path $env:ProgramData 'OGD Productions\WinCaffe\restorepoint-frequency-journal.json'
}
function Get-WinCaffeRestoreMutexName { 








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Get-WinCaffeRestoreMutexName:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
return 'Global\OGD.WinCaffe.RestorePointFrequency' }
function Get-WinCaffeRestoreFrequency {
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Get-WinCaffeRestoreFrequency:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$path='HKLM:\Software\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    if(-not (Test-Path -LiteralPath $path)){throw 'Ripristino configurazione di sistema non disponibile. Nessuna modifica avviata.'}
    $key=Get-Item -LiteralPath $path -ErrorAction Stop
    try {
        $present=$key.GetValueNames() -contains 'SystemRestorePointCreationFrequency'
        return [pscustomobject]@{Existed=$present;Value=$(if($present){$key.GetValue('SystemRestorePointCreationFrequency')}else{$null});Kind=$(if($present){[string]$key.GetValueKind('SystemRestorePointCreationFrequency')}else{'DWord'})}
    } finally {$key.Dispose()}
}
function Set-WinCaffeRestoreFrequency {
    param($State)
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Set-WinCaffeRestoreFrequency:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$path='HKLM:\Software\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    if($State.Existed){Set-ItemProperty -LiteralPath $path -Name SystemRestorePointCreationFrequency -Type $State.Kind -Value $State.Value -ErrorAction Stop}
    elseif((Get-WinCaffeRestoreFrequency).Existed){Remove-ItemProperty -LiteralPath $path -Name SystemRestorePointCreationFrequency -ErrorAction Stop}
}
function Test-WinCaffeRestoreFrequencyEqual {
    param($Left,$Right)
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Test-WinCaffeRestoreFrequencyEqual:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
return ([bool]$Left.Existed -eq [bool]$Right.Existed) -and (-not $Left.Existed -or ($Left.Kind -eq $Right.Kind -and [string]$Left.Value -ceq [string]$Right.Value))
}
function Repair-WinCaffeRestoreFrequency {
    param([Parameter(Mandatory)][string]$JournalPath)
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Repair-WinCaffeRestoreFrequency:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if(-not (Test-Path -LiteralPath $JournalPath)){return}
    if((Get-Item -LiteralPath $JournalPath -ErrorAction Stop).Length -gt 16384){throw 'Journal ripristino troppo grande: revisione manuale richiesta.'}
    $journal=Get-Content -LiteralPath $JournalPath -Raw -ErrorAction Stop|ConvertFrom-Json -ErrorAction Stop
    if($journal.Schema -ne 1 -or $null -eq $journal.Original -or $journal.Original.Existed -isnot [bool] -or $journal.Original.Kind -ne 'DWord' -or ($journal.Original.Existed -and ($null -eq $journal.Original.Value -or [long]$journal.Original.Value -lt 0 -or [long]$journal.Original.Value -gt [int]::MaxValue))){throw 'Journal ripristino non valido; revisione manuale richiesta.'}
    $current=Get-WinCaffeRestoreFrequency
    $temporary=[pscustomobject]@{Existed=$true;Value=0;Kind='DWord'}
    if(-not (Test-WinCaffeRestoreFrequencyEqual $current $journal.Original)){
        if(-not (Test-WinCaffeRestoreFrequencyEqual $current $temporary)){throw 'La frequenza dei punti di ripristino e cambiata esternamente: journal conservato, operazione bloccata.'}
        Set-WinCaffeRestoreFrequency $journal.Original
        if(-not (Test-WinCaffeRestoreFrequencyEqual (Get-WinCaffeRestoreFrequency) $journal.Original)){throw 'Ripristino della frequenza non verificato; journal conservato.'}
    }
    Remove-Item -LiteralPath $JournalPath -ErrorAction Stop
}
# NET11 BUILD_PROVA_01: binding all API nativa di Ripristino configurazione di sistema (srclient.dll).
# Strutture con allineamento a 1 byte come in SRRestorePtAPI.h. BEGIN_SYSTEM_CHANGE=100, END_SYSTEM_CHANGE=101,
# MODIFY_SETTINGS=12. La funzione restituisce il numero di sequenza assegnato da Windows.
function Initialize-WinCaffeRestorePointNative {
    if('WinCaffeSrClient' -as [type]){return}
    Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
// Errore all'apertura (BEGIN): Windows non ha creato nulla, quindi il ripiego CIM e sicuro.
public sealed class WinCaffeSrBeginFailedException : InvalidOperationException
{
    public WinCaffeSrBeginFailedException(string message) : base(message) { }
}
public static class WinCaffeSrClient
{
    private const int BeginSystemChange = 100, EndSystemChange = 101, ModifySettings = 12, ApplicationInstall = 0;
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode, Pack = 1)]
    private struct RestorePointInfo
    {
        public int dwEventType;
        public int dwRestorePtType;
        public long llSequenceNumber;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 256)] public string szDescription;
    }
    [StructLayout(LayoutKind.Sequential, Pack = 1)]
    private struct StateMgrStatus
    {
        public uint nStatus;
        public long llSequenceNumber;
    }
    [DllImport("srclient.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool SRSetRestorePointW(ref RestorePointInfo info, out StateMgrStatus status);

    public static long Create(string description)
    {
        if (string.IsNullOrEmpty(description) || description.Length > 255) throw new ArgumentException("RestoreFailed: descrizione del punto non valida.");
        var begin = new RestorePointInfo { dwEventType = BeginSystemChange, dwRestorePtType = ModifySettings, llSequenceNumber = 0, szDescription = description };
        StateMgrStatus status;
        if (!SRSetRestorePointW(ref begin, out status) || status.nStatus != 0)
        {
            uint code = status.nStatus;
            string reason = code == 1058 ? "RestoreDisabled: Protezione sistema disattivata o servizio non disponibile" : "RestoreFailed: Windows non ha creato il punto di ripristino";
            throw new WinCaffeSrBeginFailedException(reason + " (" + new Win32Exception((int)code).Message + ", codice " + code + ").");
        }
        long sequence = status.llSequenceNumber;
        var end = new RestorePointInfo { dwEventType = EndSystemChange, dwRestorePtType = ApplicationInstall, llSequenceNumber = sequence, szDescription = description };
        StateMgrStatus endStatus;
        if (!SRSetRestorePointW(ref end, out endStatus) || endStatus.nStatus != 0)
            throw new InvalidOperationException("RestoreFailed: chiusura del punto di ripristino non riuscita (sequenza " + sequence + ", codice " + endStatus.nStatus + ").");
        if (sequence <= 0) throw new InvalidOperationException("RestoreUnconfirmed: Windows non ha restituito un numero di sequenza valido.");
        return sequence;
    }
}
'@ -ErrorAction Stop
}
function Get-WinCaffeRestorePointHelperPath {
    $path=[string]$env:WINCAFFE_RESTORE_HELPER
    if($path -and (Test-Path -LiteralPath $path -PathType Leaf)){return $path}
    return $null
}
# Avvia l helper C# e restituisce ExitCode + la riga JSON che stampa. $null se l helper non c e (copie vecchie):
# in quel caso si usano i metodi in-process di prima.
function Invoke-WinCaffeRestorePointHelperExe {
    param([Parameter(Mandatory)][string[]]$Arguments)
    $path=Get-WinCaffeRestorePointHelperPath
    if(-not $path){return $null}
    $psi=[Diagnostics.ProcessStartInfo]::new($path)
    foreach($argument in $Arguments){$psi.ArgumentList.Add($argument)}
    $psi.UseShellExecute=$false;$psi.CreateNoWindow=$true
    $psi.RedirectStandardOutput=$true;$psi.RedirectStandardError=$true
    $psi.StandardOutputEncoding=[Text.UTF8Encoding]::new($false)
    $process=[Diagnostics.Process]::Start($psi)
    try {
        $errorTask=$process.StandardError.ReadToEndAsync()
        $stdout=$process.StandardOutput.ReadToEnd()
        $process.WaitForExit()
        $stderr=[string]$errorTask.Result
        $line=@($stdout -split "`r?`n"|Where-Object{$_.TrimStart().StartsWith('{')})|Select-Object -Last 1
        if(-not $line){throw ('RestoreHelperNoOutput: l helper del punto di ripristino non ha risposto (codice '+$process.ExitCode+'). '+$stderr.Trim())}
        return [pscustomobject]@{ExitCode=$process.ExitCode;Data=($line|ConvertFrom-Json -ErrorAction Stop)}
    } finally {$process.Dispose()}
}
function Find-WinCaffeRestorePoint {
    param([Parameter(Mandatory)][string]$Description,[long]$SequenceNumber=0)
    $helperArgs=@('find','--description',$Description)
    if($SequenceNumber -gt 0){$helperArgs+=@('--sequence',[string]$SequenceNumber)}
    $helper=Invoke-WinCaffeRestorePointHelperExe -Arguments $helperArgs
    if($null -ne $helper){
        if(-not $helper.Data.Ok){throw ('RestoreQueryFailed: '+[string]$helper.Data.Message)}
        return @(@($helper.Data.Points)|Where-Object{$null -ne $_}|ForEach-Object{[pscustomobject]@{Description=[string]$_.Description;SequenceNumber=[long]$_.SequenceNumber;CreationTime=[string]$_.CreationTime}})
    }
    # CIM (non i vecchi cmdlet WMI): unico elenco pubblico dei punti di ripristino offerto da Windows.
    @(Get-CimInstance -Namespace root/default -ClassName SystemRestore -ErrorAction Stop|Where-Object { $_.Description -eq $Description -and ($SequenceNumber -le 0 -or [long]$_.SequenceNumber -eq $SequenceNumber) })
}
function New-WinCaffeNativeRestorePoint {
    param([Parameter(Mandatory)][string]$Description)
    $helper=Invoke-WinCaffeRestorePointHelperExe -Arguments @('create','--description',$Description)
    if($null -ne $helper){
        if($helper.Data.Ok -and [long]$helper.Data.Sequence -gt 0){return [long]$helper.Data.Sequence}
        $message=[string]$helper.Data.Code+': '+[string]$helper.Data.Message
        Initialize-WinCaffeRestorePointNative
        # Codice 10 = BEGIN rifiutato: Windows non ha creato nulla, quindi il ripiego CIM resta sicuro.
        if($helper.ExitCode -eq 10){throw [WinCaffeSrBeginFailedException]::new($message)}
        throw $message
    }
    Initialize-WinCaffeRestorePointNative
    return [long][WinCaffeSrClient]::Create($Description)
}
# Ripiego: metodo CIM SystemRestore.CreateRestorePoint (provider WMI fuori processo, lo stesso usato da
# Checkpoint-Computer in PowerShell 5.1). Non restituisce il numero di sequenza: lo si legge dopo con la ricerca.
function New-WinCaffeCimRestorePoint {
    param([Parameter(Mandatory)][string]$Description)
    $r=Invoke-CimMethod -Namespace root/default -ClassName SystemRestore -MethodName CreateRestorePoint -Arguments @{Description=$Description;RestorePointType=[uint32]12;EventType=[uint32]100} -ErrorAction Stop
    if([int]$r.ReturnValue -ne 0){throw ('RestoreFailed: anche il metodo CIM non ha creato il punto (codice '+$r.ReturnValue+'). Controllare Protezione sistema (sysdm.cpl).')}
    return [long]0
}
# Una sola creazione; poi si ripete SOLO la ricerca (Windows puo pubblicare il punto con ritardo).
# Creazione con l API nativa; se Windows la rifiuta all apertura (nessun punto creato) si passa UNA volta al
# metodo CIM. Qualsiasi altro errore (chiusura fallita, sequenza non valida) NON attiva il ripiego, per non
# rischiare due punti.
function Invoke-WinCaffeRestorePointCreation {
    param([Parameter(Mandatory)][string]$Description)
    $method='Native'
    try { $sequence=New-WinCaffeNativeRestorePoint -Description $Description }
    catch {
        $inner=$_.Exception; while($inner.InnerException){$inner=$inner.InnerException}
        if($inner.GetType().Name -ne 'WinCaffeSrBeginFailedException'){throw}
        $nativeMessage=$inner.Message
        try { $sequence=New-WinCaffeCimRestorePoint -Description $Description }
        catch { throw ('RestoreFailed: API nativa: '+$nativeMessage+' | ripiego CIM: '+$_.Exception.Message) }
        $method='Cim'
    }
    $found=@()
    for($attempt=1;$attempt -le 10;$attempt++){
        $found=@(Find-WinCaffeRestorePoint -Description $Description|Sort-Object SequenceNumber -Descending)
        if($found.Count -ge 1){break}
        Start-Sleep -Milliseconds 1000
    }
    # Con il metodo CIM la sequenza non e nota in anticipo: vale quella del punto trovato (descrizione univoca con GUID).
    if($method -eq 'Native' -and $found.Count -ge 1 -and [long]$found[0].SequenceNumber -ne [long]$sequence){throw ('RestoreMismatch: Windows ha restituito la sequenza '+$sequence+' ma il punto pubblicato ha la sequenza '+[long]$found[0].SequenceNumber+'. Nessuna modifica avviata.')}
    [pscustomobject]@{Count=$found.Count;Sequence=$(if($found.Count -ge 1){[long]$found[0].SequenceNumber}else{[long]0});Method=$method}
}
# 1.0.46.0 Build 4 HF1 (adattato NET11): la creazione gira in un runspace separato con un tempo massimo.
# Se Windows resta bloccato (Copia shadow del volume) dopo il limite si risponde RestoreTimeout; mai una seconda creazione.
# Punto di sostituzione per i test: Test-Safety.ps1 la rimpiazza con una versione simulata (nessuna API reale).
function Invoke-WinCaffeRestorePointWorker {
    param([Parameter(Mandatory)][string]$Description,[Parameter(Mandatory)][int]$LimitSeconds)
    Initialize-WinCaffeRestorePointNative
    $state=[Management.Automation.Runspaces.InitialSessionState]::CreateDefault()
    foreach($name in 'Initialize-WinCaffeRestorePointNative','Get-WinCaffeRestorePointHelperPath','Invoke-WinCaffeRestorePointHelperExe','Find-WinCaffeRestorePoint','New-WinCaffeNativeRestorePoint','New-WinCaffeCimRestorePoint','Invoke-WinCaffeRestorePointCreation'){
        $state.Commands.Add([Management.Automation.Runspaces.SessionStateFunctionEntry]::new($name,(Get-Command $name -CommandType Function -ErrorAction Stop).Definition))
    }
    $worker=[powershell]::Create($state)
    [void]$worker.AddScript({param([string]$WcDescription);$ErrorActionPreference='Stop';Invoke-WinCaffeRestorePointCreation -Description $WcDescription}).AddArgument($Description)
    $async=$worker.BeginInvoke()
    if(-not $async.AsyncWaitHandle.WaitOne($LimitSeconds*1000)){
        # Niente Dispose: fermare una chiamata di sistema bloccata puo bloccare a sua volta. Il processo helper termina subito dopo.
        throw ('RestoreTimeout: Windows non ha completato il punto di ripristino entro '+$LimitSeconds+' secondi. Cause tipiche: Protezione sistema disattivata su C:, servizio Copia shadow del volume bloccato, oppure un altro programma sta creando un punto di ripristino. Riavvia il PC e riprova; se si ripete controlla Protezione sistema (sysdm.cpl). Nessuna modifica avviata.')
    }
    try {
        try {$result=@($worker.EndInvoke($async))}
        catch {$inner=$_.Exception; while($inner.InnerException){$inner=$inner.InnerException}; throw $inner.Message}
    } finally {$worker.Dispose()}
    if($result.Count -ge 1){return $result[$result.Count-1]}
    return [pscustomobject]@{Count=0;Sequence=[long]0}
}
function New-WinCaffeVerifiedRestorePoint {
    [CmdletBinding()]param([Parameter(Mandatory)][string]$Description,[int]$TimeoutSeconds=240)
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:New-WinCaffeVerifiedRestorePoint:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess){throw 'Usare PowerShell 7.7 a 64 bit per il punto di ripristino.'}
    $mutex=New-Object Threading.Mutex($false,(Get-WinCaffeRestoreMutexName));$owned=$false
    try {
        # HF2: attesa breve (5 s) invece di WaitOne(0); se resta occupato, errore RestoreBusy leggibile.
        try{$owned=$mutex.WaitOne(5000)}catch [Threading.AbandonedMutexException]{$owned=$true}
        if(-not $owned){throw 'RestoreBusy: un''altra operazione WinCaffe sta creando un punto di ripristino e il blocco non si e liberato entro 5 secondi. Attendere la fine di quell''operazione o riavviare il PC, poi riprovare. Non e necessario modificare Protezione sistema.'}
        $journalPath=Get-WinCaffeRestoreJournalPath
        Repair-WinCaffeRestoreFrequency -JournalPath $journalPath
        $original=Get-WinCaffeRestoreFrequency
        if($original.Existed -and ($original.Kind -ne 'DWord' -or [long]$original.Value -lt 0)){throw 'Frequenza dei punti di ripristino non standard: operazione bloccata senza cambiare il valore.'}
        $folder=Split-Path $journalPath -Parent
        New-Item -ItemType Directory -Path $folder -Force -ErrorAction Stop|Out-Null
        $temporaryPath=$journalPath+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
        try {
            @{Schema=1;Original=$original;OwnerPid=$PID;CreatedUtc=[DateTime]::UtcNow.ToString('o')}|ConvertTo-Json -Depth 6|Set-Content -LiteralPath $temporaryPath -Encoding UTF8 -ErrorAction Stop
            Move-Item -LiteralPath $temporaryPath -Destination $journalPath -ErrorAction Stop
        } finally {if(Test-Path -LiteralPath $temporaryPath){Remove-Item -LiteralPath $temporaryPath -ErrorAction Stop}}
        try {
            Set-WinCaffeRestoreFrequency ([pscustomobject]@{Existed=$true;Value=0;Kind='DWord'})
            # 1.0.46.0 Build 4 HF1: creazione e ricerca girano in un runspace separato con un tempo massimo.
            # Se Windows resta bloccato (API Ripristino configurazione di sistema / Copia shadow del volume) l'helper non resta appeso
            # per sempre: dopo il limite risponde RestoreTimeout. La creazione NON viene mai ripetuta.
            $limitSeconds=[Math]::Max(30,$TimeoutSeconds)
            # NET11 BUILD_PROVA_01: solo PowerShell 7.7. Creazione con l API nativa SRSetRestorePointW
            # (srclient.dll, nessun WMI) e verifica con i cmdlet CIM sulla classe SystemRestore.
            $found=Invoke-WinCaffeRestorePointWorker -Description $Description -LimitSeconds $limitSeconds
            if($found.Count -gt 1){throw 'RestoreDuplicate: trovati piu punti di ripristino con la stessa descrizione. Conferma non univoca, nessuna modifica avviata.'}
            if($found.Count -ne 1 -or [long]$found.Sequence -le 0){throw 'RestoreNotPublished: Windows ha accettato la richiesta ma il punto di ripristino non compare nell elenco. Nessuna ottimizzazione verra avviata.'}
            return [pscustomobject]@{Description=$Description;SequenceNumber=[long]$found.Sequence;Method=$(if($found.PSObject.Properties['Method']){[string]$found.Method}else{'Native'})}
        } finally {Repair-WinCaffeRestoreFrequency -JournalPath $journalPath}
    } finally {if($owned){$mutex.ReleaseMutex()};$mutex.Dispose()}
}
function Test-WinCaffeSafetyReceipt {
    [CmdletBinding()]param([string]$ReceiptId,[string]$ScriptPath,[switch]$AllowLight)
    










# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Test-WinCaffeSafetyReceipt:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$id=[guid]::Empty
    if(-not [guid]::TryParse($ReceiptId,[ref]$id)){return $false}
    try {
        $folder=Join-Path $env:LOCALAPPDATA 'OGD Productions\WinCaffeNext\approvals'
        $record=Get-Content -LiteralPath (Join-Path $folder ($id.ToString('D')+'.json')) -Raw -ErrorAction Stop|ConvertFrom-Json -ErrorAction Stop
        if($record.Status -ne 'Active' -or $record.Id -ne $id.ToString('D') -or [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() -gt [long]$record.ExpiresUtcMilliseconds){return $false}
        $root=[IO.Path]::GetFullPath([string]$record.ProjectRoot).TrimEnd('\')+'\'
        $target=[IO.Path]::GetFullPath($ScriptPath)
        if(-not $target.StartsWith($root,[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetFileName($target) -notin @($record.AllowedScripts)){return $false}
        $owner=Get-Process -Id ([int]$record.OwnerPid) -ErrorAction Stop
        try{if($owner.StartTime.ToUniversalTime().Ticks -ne [long]$record.OwnerStartTicks){return $false}}finally{$owner.Dispose()}
        # 1.0.45.0 HF1: ricevuta "Light" emessa dall app per modifiche ordinarie/leggere, senza punto di ripristino.
        # HF2: una ricevuta Light vale solo per script che dichiarano -AllowLight (azioni leggere) ed e gia
        # limitata dall app agli script dell azione richiesta (AllowedScripts).
        if([string]$record.Mode -eq 'Light'){
            if(-not $AllowLight){Write-WinCaffeConsoleNote 'ImpactMismatch: questa azione richiede un punto di ripristino; ricevuta leggera rifiutata.' Yellow;return $false}
            return ([long]$record.RestorePointSequence -eq 0)
        }
        # NET11 BUILD_PROVA_01: solo PowerShell 7.7, la verifica passa sempre dall helper (CIM SystemRestore).
        $point=Invoke-WinCaffeRestorePointHelper -Description $record.RestorePointDescription -SequenceNumber $record.RestorePointSequence -VerifyOnly
        return $point.Description -eq $record.RestorePointDescription -and [long]$point.SequenceNumber -eq [long]$record.RestorePointSequence
    } catch {Write-WinCaffeConsoleNote 'Safety receipt rejected: missing, expired or unverified.' -DiagnosticOnly;return $false}
}
function Confirm-WinCaffeSystemChange {
    [CmdletBinding()]param([string]$Description)
    









# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Confirm-WinCaffeSystemChange:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
Microsoft.PowerShell.Utility\Write-Host "WinCaffe sta per modificare il sistema:`n$Description`nPrima verra creato e verificato un punto di ripristino. La frequenza viene temporaneamente impostata a zero e poi ripristinata/verificata; la protezione di sistema non viene abilitata automaticamente. In caso di errore non si procede."
    # Fully qualified: an automated optimizer Read-Host proxy cannot consent for the user.
    return (Microsoft.PowerShell.Utility\Read-Host 'Scrivi ACCONSENTO per autorizzare questa operazione') -ceq 'ACCONSENTO'
}
function Request-WinCaffeSystemChange {
    [CmdletBinding()]param([Parameter(Mandatory)][string]$ScriptPath,[Parameter(Mandatory)][string]$Description,[switch]$ForceNew,[switch]$AllowLight)
    









# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Request-WinCaffeSystemChange:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if($ForceNew){$env:WINCAFFE_SAFETY_RECEIPT=$null}
    
if($env:WINCAFFE_SAFETY_RECEIPT){
        if(Test-WinCaffeSafetyReceipt $env:WINCAFFE_SAFETY_RECEIPT $ScriptPath -AllowLight:$AllowLight){Write-WinCaffeConsoleNote '✓ Consenso e punto di ripristino gia verificati per questa operazione.' Green;return}
        throw 'Consenso non valido/scaduto o punto di ripristino non verificato. Operazione bloccata; riavviarla dall app.'
    }
    if($AllowLight){
        # 1.0.45.0 B2: modifica leggera da console (es. impostazioni utente di Explorer/taskbar): conferma S/N,
        # nessun punto di ripristino. Ricevuta Light valida 30 minuti e solo per lo script corrente.
        Microsoft.PowerShell.Utility\Write-Host "WinCaffe sta per modificare le tue impostazioni:`n$Description`nModifica leggera e reversibile: non viene creato un punto di ripristino."
        if((Microsoft.PowerShell.Utility\Read-Host 'Confermi?  [1] Si  [2] No') -ne '1'){throw 'Operazione annullata: conferma non fornita.'}
        $id=[guid]::NewGuid().ToString('D')
        $owner=[Diagnostics.Process]::GetCurrentProcess()
        try{$record=[ordered]@{Id=$id;Status='Active';Mode='Light';ProjectRoot=[IO.Path]::GetFullPath((Split-Path $ScriptPath -Parent));AllowedScripts=@([IO.Path]::GetFileName($ScriptPath));OwnerPid=$PID;OwnerStartTicks=$owner.StartTime.ToUniversalTime().Ticks;ExpiresUtcMilliseconds=[DateTimeOffset]::UtcNow.AddMinutes(30).ToUnixTimeMilliseconds();RestorePointDescription='';RestorePointSequence=0;Description=$Description}}finally{$owner.Dispose()}
        $folder=Join-Path $env:LOCALAPPDATA 'OGD Productions\WinCaffeNext\approvals';New-Item -ItemType Directory -Path $folder -Force -ErrorAction Stop|Out-Null
        $record|ConvertTo-Json -Depth 5|Set-Content -LiteralPath (Join-Path $folder ($id+'.json')) -Encoding UTF8 -ErrorAction Stop
        $env:WINCAFFE_SAFETY_RECEIPT=$id
        Write-WinCaffeConsoleNote '✓ Confermato (modifica leggera, nessun punto di ripristino).' Green
        return
    }
    if(-not (Confirm-WinCaffeSystemChange $Description)){throw 'Operazione annullata: consenso non fornito.'}
    $id=[guid]::NewGuid().ToString('D')
    # Bug bash HF2: nome leggibile in Ripristino configurazione di sistema (prima "WinCaffe <GUID>", incomprensibile).
    # Il suffisso [8 caratteri del GUID] mantiene la descrizione univoca per la verifica.
    $label=((($Description -split "`r?`n")[0]) -replace '^Creazione e verifica punto di ripristino:\s*','' -replace '\s+',' ').Trim()
    if($label.Length -gt 200){$label=$label.Substring(0,200)}
    $descriptionPoint=$(if($label){'WinCaffe - '+$label+' ['+$id.Substring(0,8)+']'}else{'WinCaffe ['+$id+']'})
    $point=Invoke-WinCaffeRestorePointHelper -Description $descriptionPoint
    $root=[IO.Path]::GetFullPath((Split-Path $ScriptPath -Parent))
    while(-not (Test-Path -LiteralPath (Join-Path $root 'VERSION.json'))){$next=Split-Path $root -Parent;if(-not $next -or $next -eq $root){throw 'Radice progetto non identificata.'};$root=$next}
    $allowed=@(Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.ps1'|Where-Object {$_.FullName -notmatch '[\\/](tests|bin|obj|Backup|dist)[\\/]'}|ForEach-Object Name|Select-Object -Unique)
    $owner=[Diagnostics.Process]::GetCurrentProcess()
    try{$record=[ordered]@{Id=$id;Status='Active';ProjectRoot=$root;AllowedScripts=$allowed;OwnerPid=$PID;OwnerStartTicks=$owner.StartTime.ToUniversalTime().Ticks;ExpiresUtcMilliseconds=[DateTimeOffset]::UtcNow.AddHours(8).ToUnixTimeMilliseconds();RestorePointDescription=$point.Description;RestorePointSequence=$point.SequenceNumber;Description=$Description}}finally{$owner.Dispose()}
    $folder=Join-Path $env:LOCALAPPDATA 'OGD Productions\WinCaffeNext\approvals';New-Item -ItemType Directory -Path $folder -Force -ErrorAction Stop|Out-Null
    $record|ConvertTo-Json -Depth 5|Set-Content -LiteralPath (Join-Path $folder ($id+'.json')) -Encoding UTF8 -ErrorAction Stop
    $env:WINCAFFE_SAFETY_RECEIPT=$id
    Write-WinCaffeConsoleNote ('✓ Consenso acquisito; punto di ripristino verificato (n. '+$point.SequenceNumber+')') Green
}
function Enter-WinCaffeSystemMutation {
    [CmdletBinding()]param([Parameter(Mandatory)][string]$ScriptPath,[Parameter(Mandatory)][string]$Description,[Collections.IDictionary]$BoundParameters=@{},[switch]$ForceNew,[switch]$AllowLight)
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Enter-WinCaffeSystemMutation:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$previous=$env:WINCAFFE_SAFETY_RECEIPT;$owns=$false
    if($global:WinCaffeSafetyDepth -gt 0){Assert-WinCaffeMutationCanContinue -ErrorAction Stop}
    if($global:WinCaffeSafetyDepth -eq 0 -or $ForceNew){
        $parameters=@($BoundParameters.Keys|Where-Object {$_ -notin @('Verbose','Debug','ErrorAction','WarningAction','InformationAction','ErrorVariable','WarningVariable','InformationVariable','OutVariable','OutBuffer','PipelineVariable')}|Sort-Object|ForEach-Object {
            $value=if($_ -match '(?i)password|secret|token|key'){'[REDACTED]'}else{[string]$BoundParameters[$_]}
            if($value.Length -gt 256){$value=$value.Substring(0,256)+'...'}
            $_+'='+$value
        })
        $details=$Description+$(if($parameters.Count){"`nParametri: "+($parameters -join '; ')}else{''})
        try{Request-WinCaffeSystemChange -ScriptPath $ScriptPath -Description $details -ForceNew:$ForceNew -AllowLight:$AllowLight -ErrorAction Stop}
        catch{$env:WINCAFFE_SAFETY_RECEIPT=$previous;throw}
        $owns=$env:WINCAFFE_SAFETY_RECEIPT -ne $previous
    }
    $global:WinCaffeSafetyDepth++
    $lease=[pscustomobject]@{PreviousReceipt=$previous;OwnReceipt=$owns;Id=$env:WINCAFFE_SAFETY_RECEIPT;Closed=$false;FailureBaseline=$global:WinCaffeMutationFailures;Started=[Diagnostics.Stopwatch]::StartNew()}
    $global:WinCaffeSafetyLeases.Add($lease)
    return $lease
}
function Exit-WinCaffeSystemMutation {
    [CmdletBinding()]param($Lease)
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Exit-WinCaffeSystemMutation:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if(-not $Lease -or $Lease.Closed){return}
    $failed=$global:WinCaffeMutationFailures -gt $Lease.FailureBaseline
    $Lease.Closed=$true;$global:WinCaffeSafetyDepth=[Math]::Max(0,$global:WinCaffeSafetyDepth-1)
    [void]$global:WinCaffeSafetyLeases.Remove($Lease)
    if($Lease.OwnReceipt){
        try{
            $folder=Join-Path $env:LOCALAPPDATA 'OGD Productions\WinCaffeNext\approvals'
            $path=Join-Path $folder ([string]$Lease.Id+'.json')
            $record=Get-Content -LiteralPath $path -Raw -ErrorAction Stop|ConvertFrom-Json -ErrorAction Stop
            $record.Status='Completed';$record|ConvertTo-Json -Depth 5|Set-Content -LiteralPath $path -Encoding UTF8 -ErrorAction Stop
        }catch{Write-WinCaffeConsoleNote 'Chiusura ricevuta non persistita; il contesto del processo viene comunque ripristinato.' -DiagnosticOnly}
    }
    $env:WINCAFFE_SAFETY_RECEIPT=$Lease.PreviousReceipt
    Write-WinCaffeConsoleNote ('phase=exit; elapsedMs='+$Lease.Started.ElapsedMilliseconds+'; failed='+$failed) -DiagnosticOnly
    if($failed -and $global:WinCaffeRecoveryDepth -eq 0){throw 'Operazione parziale/non verificata: un comando di modifica e fallito. Nessun successo complessivo dichiarato; consultare il log e lo stato di ripristino.'}
}
function Test-WinCaffeMutationFailed {
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Test-WinCaffeMutationFailed:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if($global:WinCaffeSafetyLeases.Count -eq 0){return $false}
    return $global:WinCaffeMutationFailures -gt $global:WinCaffeSafetyLeases[$global:WinCaffeSafetyLeases.Count-1].FailureBaseline
}
function Assert-WinCaffeMutationCanContinue {
    [CmdletBinding()]param()
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Assert-WinCaffeMutationCanContinue:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if($global:WinCaffeRecoveryDepth -gt 0){return}
    if($global:WinCaffeSafetyDepth -le 0){throw 'Modifica priva di preflight attivo: operazione bloccata.'}
    if(Test-WinCaffeMutationFailed){throw 'Una modifica precedente non e riuscita: ulteriori modifiche bloccate.'}
    $id=[guid]::Empty
    if([guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$id)){
        $folder=Join-Path $env:LOCALAPPDATA 'OGD Productions\WinCaffeNext\approvals'
        if(Test-Path -LiteralPath (Join-Path $folder ($id.ToString('D')+'.cancel'))){throw 'Annullamento della operazione richiesto: ulteriori modifiche bloccate; cleanup posseduti consentiti.'}
    }
    $id=[guid]::Empty
    if([guid]::TryParse($env:WINCAFFE_SAFETY_RECEIPT,[ref]$id)){
        $folder=Join-Path $env:LOCALAPPDATA 'OGD Productions\WinCaffeNext\approvals'
        if(Test-Path -LiteralPath (Join-Path $folder ($id.ToString('D')+'.cancel'))){throw 'Annullamento richiesto: nessuna ulteriore modifica; eseguo i cleanup/ripristini posseduti.'}
    }
}
function Register-WinCaffeMutationFailure {
    [CmdletBinding()]param([string]$Operation,[string]$Details)
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Register-WinCaffeMutationFailure:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$global:WinCaffeMutationFailures++
    # Gli errori restano visibili in console (rosso); l'app riceve la riga diagnostica phase=error.
    if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose ('phase=error; operation='+$Operation+'; '+$Details) -Verbose}
    else{Microsoft.PowerShell.Utility\Write-Host ('    ✗ '+$Operation+': '+$Details) -ForegroundColor Red}
    if('WinCaffeScriptTrace' -as [type]){[WinCaffeScriptTrace]::Event($Operation,'phase=error; '+$Details)}
}
function Assert-WinCaffeNativeExit {
    [CmdletBinding()]param([string]$Operation,$ExitCode)
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Assert-WinCaffeNativeExit:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
Write-WinCaffeConsoleNote ('native='+$Operation+'; exit='+$ExitCode) -DiagnosticOnly
    if($null -eq $ExitCode -or [long]$ExitCode -ne 0){throw ('Comando '+$Operation+' non verificato (exit '+$ExitCode+').')}
}

function Write-WinCaffeConsoleNote {
    param([string]$Message,[ConsoleColor]$Color=[ConsoleColor]::Gray,[switch]$DiagnosticOnly)
    if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){ Microsoft.PowerShell.Utility\Write-Verbose $Message -Verbose; return }
    if('WinCaffeScriptTrace' -as [type]){[WinCaffeScriptTrace]::Event('Safety',$Message)}
    if(-not $DiagnosticOnly){ Microsoft.PowerShell.Utility\Write-Host ('    ' + $Message) -ForegroundColor $Color }
}
function Write-WinCaffeOperationTrace {
    [CmdletBinding()]param([Parameter(Mandatory)][string]$Message)
    








# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Write-WinCaffeOperationTrace:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
# Dettagli solo durante le modifiche: leggibili in console, grezzi quando l'app cattura l'output.
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){ Microsoft.PowerShell.Utility\Write-Verbose $Message -Verbose }
    elseif($Message -match '^phase=done; package=([^;]+); status=(\w+)'){
        $what=switch($Matches[2]){'AlreadyCurrent'{'gia aggiornato'};'Installed'{'installato/aggiornato e verificato'};'RestartRequired'{'installato, riavvio richiesto'};'NotApplicable'{''};default{$Matches[2]}}
        if($what){ Microsoft.PowerShell.Utility\Write-Host ('    ✓ ' + $Matches[1] + ': ' + $what) -ForegroundColor DarkGreen }
    }
    elseif($Message -match '^phase=done; optional '){ }
    elseif($Message -match '^phase=(begin|done); operation=(.+)$'){
        $what=$Matches[2] -replace '\s+riga \d+$',''
        if($Matches[1] -eq 'begin'){ Microsoft.PowerShell.Utility\Write-Host ('    » ' + $what + '...') -ForegroundColor DarkGray }
        else { Microsoft.PowerShell.Utility\Write-Host ('    ✓ ' + $what) -ForegroundColor DarkGreen }
    }
    else { Microsoft.PowerShell.Utility\Write-Host ('    · ' + $Message) -ForegroundColor DarkGray }
    if('WinCaffeScriptTrace' -as [type]){[WinCaffeScriptTrace]::Event('SystemMutation',$Message)}
}

function Invoke-WinCaffeConfirmedRestart {
    [CmdletBinding()]param([Parameter(Mandatory)][string]$ScriptPath)
    



# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Invoke-WinCaffeConfirmedRestart:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$lease=Enter-WinCaffeSystemMutation -ScriptPath $ScriptPath -Description 'RIAVVIO FORZATO DEL COMPUTER: interrompe applicazioni, download e lavori non salvati. Questo consenso e separato dai tweak; verra creato e verificato un nuovo punto prima di riavviare. Salvare il lavoro e chiudere le applicazioni.' -ForceNew -ErrorAction Stop
    try {Assert-WinCaffeMutationCanContinue -ErrorAction Stop;Write-WinCaffeOperationTrace 'phase=begin; operation=explicit computer restart';Restart-Computer -Force -ErrorAction Stop}
    finally {Exit-WinCaffeSystemMutation $lease -ErrorAction Stop}
}

function Test-WinCaffeRegistryDeleteTarget {
    [CmdletBinding()]param([string[]]$NativeArguments)
    


# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Test-WinCaffeRegistryDeleteTarget:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if($NativeArguments.Count -lt 2 -or $NativeArguments[0] -ne 'delete'){return $null}
    $parts=$NativeArguments[1] -split '\\',2
    $hives=@{HKLM='LocalMachine';HKEY_LOCAL_MACHINE='LocalMachine';HKCU='CurrentUser';HKEY_CURRENT_USER='CurrentUser';HKCR='ClassesRoot';HKEY_CLASSES_ROOT='ClassesRoot';HKU='Users';HKEY_USERS='Users';HKCC='CurrentConfig';HKEY_CURRENT_CONFIG='CurrentConfig'}
    if(-not $hives.ContainsKey($parts[0])){return $null}
    $view=if($NativeArguments -contains '/reg:32'){[Microsoft.Win32.RegistryView]::Registry32}elseif($NativeArguments -contains '/reg:64'){[Microsoft.Win32.RegistryView]::Registry64}else{[Microsoft.Win32.RegistryView]::Default}
    $registryBase=[Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]([Enum]::Parse([Microsoft.Win32.RegistryHive],$hives[$parts[0]])),$view)
    $registryKey=$null
    try {
        $registryKey=if($parts.Count -gt 1){$registryBase.OpenSubKey($parts[1],$false)}else{$registryBase}
        if($null -eq $registryKey){return $false}
        $names=@($registryKey.GetValueNames())
        for($i=2;$i -lt $NativeArguments.Count;$i++){
            if($NativeArguments[$i] -eq '/v' -and $i+1 -lt $NativeArguments.Count){return $names -contains $NativeArguments[$i+1]}
            if($NativeArguments[$i] -eq '/ve'){return $names -contains ''}
            if($NativeArguments[$i] -eq '/va'){return $names.Count -gt 0}
        }
        return $true
    }finally{if($registryKey -and -not [object]::ReferenceEquals($registryKey,$registryBase)){$registryKey.Dispose()};$registryBase.Dispose()}
}
function Invoke-WinCaffeRegistryNative {
    [CmdletBinding()]param([Parameter(Position=0,ValueFromRemainingArguments=$true)][string[]]$NativeArguments)
    


# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Invoke-WinCaffeRegistryNative:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
    $present=Test-WinCaffeRegistryDeleteTarget $NativeArguments
    if($present -is [bool] -and -not $present){Write-WinCaffeOperationTrace 'phase=skip; registry delete target already absent (verified)';$global:LASTEXITCODE=0;return}
    & (Join-Path $env:SystemRoot 'System32\reg.exe') @NativeArguments
    $global:LASTEXITCODE=$LASTEXITCODE
}
function Get-WinCaffeBcdEntry {
    [CmdletBinding()]param([string]$Identifier)
    


# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Get-WinCaffeBcdEntry:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
. (Join-Path $script:WinCaffeSafetyModuleRoot 'WinCaffe.Trace.ps1') -LoadUtility
    return [WinCaffeNativeUtility]::Run((Join-Path $env:SystemRoot 'System32\bcdedit.exe'),('/enum '+[WinCaffeNativeUtility]::QuoteArgument($Identifier)),5000)
}
function Invoke-WinCaffeBcdNative {
    [CmdletBinding()]param([Parameter(Position=0,ValueFromRemainingArguments=$true)][string[]]$NativeArguments)
    


# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Invoke-WinCaffeBcdNative:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
    if($NativeArguments.Count -lt 2 -or $NativeArguments[0] -ne '/deletevalue'){throw 'Wrapper BCD riservato al ripristino di valori espliciti.'}
    $identifier=if($NativeArguments.Count -gt 2){$NativeArguments[1]}else{'{current}'}
    $element=$NativeArguments[$NativeArguments.Count-1]
    if($element -notmatch '^[a-zA-Z][a-zA-Z0-9]*$'){throw 'Nome elemento BCD non verificabile.'}
    $query=Get-WinCaffeBcdEntry $identifier
    if($query.ExitCode -ne 0 -or $query.TimedOut -or $query.Truncated -or $query.Output -notmatch '\{[a-zA-Z0-9-]+\}') {throw 'Stato BCD non verificato: non tratto un errore di lettura come valore assente.'}
    if($query.Output -notmatch ('(?im)^\s*'+[regex]::Escape($element)+'\s+')){Write-WinCaffeOperationTrace 'phase=skip; BCD element already at implicit default (verified)';$global:LASTEXITCODE=0;return}
    & (Join-Path $env:SystemRoot 'System32\bcdedit.exe') @NativeArguments
    $global:LASTEXITCODE=$LASTEXITCODE
}
# Bug bash: Windows riavvia di norma Explorer da solo (AutoRestartShell). Avviarlo comunque apriva una finestra
# di Esplora file in piu; se invece non ripartiva, l'errore era nascosto e l'utente restava senza barra.
function Start-WinCaffeExplorerIfMissing {
    [CmdletBinding()]param([int]$WaitMilliseconds=3000)
    $deadline=[DateTime]::UtcNow.AddMilliseconds($WaitMilliseconds)
    while([DateTime]::UtcNow -lt $deadline){
        if(Get-Process -Name explorer -ErrorAction SilentlyContinue){return $true}
        Start-Sleep -Milliseconds 250
    }
    try{
        Start-Process -FilePath (Join-Path $env:SystemRoot 'explorer.exe') -ErrorAction Stop
        Start-Sleep -Milliseconds 1500
        if(Get-Process -Name explorer -ErrorAction SilentlyContinue){return $true}
    }catch{}
    Microsoft.PowerShell.Utility\Write-Warning "Explorer non e ripartito: premere Ctrl+Maiusc+Esc, File > Esegui nuova attivita, digitare explorer.exe."
    return $false
}

function Remove-WinCaffeItemPropertyIfPresent {
    [CmdletBinding(SupportsShouldProcess=$true,DefaultParameterSetName='Path')]
    param([Parameter(Position=0,Mandatory,ParameterSetName='Path')][string[]]$Path,[Parameter(Mandatory,ParameterSetName='Literal')][string[]]$LiteralPath,[Parameter(Mandatory)][string[]]$Name,[switch]$Force)
    


# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Safety.ps1:Remove-WinCaffeItemPropertyIfPresent:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
Assert-WinCaffeMutationCanContinue -ErrorAction Stop
    $paths=if($PSCmdlet.ParameterSetName -eq 'Literal'){$LiteralPath}else{$Path}
    foreach($target in $paths){
        $keys=@()
        try { $keys=if($PSCmdlet.ParameterSetName -eq 'Literal'){@(Get-Item -LiteralPath $target -ErrorAction Stop)}else{@(Get-Item -Path $target -ErrorAction Stop)} }
        catch [Management.Automation.ItemNotFoundException]{Write-WinCaffeOperationTrace 'phase=skip; registry container already absent (verified)';continue}
        foreach($key in $keys){
            try {
                if(-not ($key -is [Microsoft.Win32.RegistryKey])){throw 'Helper riservato alle proprieta del registro.'}
                foreach($propertyName in $Name){
                    Assert-WinCaffeMutationCanContinue -ErrorAction Stop
                    if(@($key.GetValueNames()) -notcontains $propertyName){Write-WinCaffeOperationTrace ('phase=skip; registry property already absent: '+$propertyName);continue}
                    if($PSCmdlet.ShouldProcess($key.Name,$propertyName)){Remove-ItemProperty -LiteralPath $key.PSPath -Name $propertyName -Force:$Force -ErrorAction Stop}
                }
            }finally{if($key -is [IDisposable]){$key.Dispose()}}
        }
    }
}
