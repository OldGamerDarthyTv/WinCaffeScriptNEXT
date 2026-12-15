# Real ViVeTool integration. ViVeTool is supplied by the user, not bundled or downloaded.










# WinCaffe function trace v2

# WinCaffe trace transport bootstrap
. (Join-Path $PSScriptRoot 'WinCaffe.Trace.ps1')
# End WinCaffe trace transport bootstrap
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.FeatureControl.Core.ps1:script","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
. (Join-Path $PSScriptRoot 'WinCaffe.Trace.ps1') -LoadUtility
function Resolve-WinCaffeFeatureTool {
    [CmdletBinding()]param([string]$ToolPath)
    









# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.FeatureControl.Core.ps1:Resolve-WinCaffeFeatureTool:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if(-not $ToolPath){$ToolPath=$env:WINCAFFE_VIVETOOL}
    if(-not $ToolPath){$command=Get-Command ViVeTool.exe -CommandType Application -ErrorAction SilentlyContinue;if($command){$ToolPath=$command.Source}}
    if(-not $ToolPath -or -not (Test-Path -LiteralPath $ToolPath -PathType Leaf) -or [IO.Path]::GetExtension($ToolPath) -ne '.exe'){throw 'Selezionare ViVeTool.exe originale: https://github.com/thebookisclosed/ViVe/releases. Nessun marcatore sostituisce il tool.'}
    return [IO.Path]::GetFullPath($ToolPath)
}
function ConvertFrom-WinCaffeFeatureQuery {
    [CmdletBinding()]param([string]$Text,[uint32]$FeatureId)
    









# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.FeatureControl.Core.ps1:ConvertFrom-WinCaffeFeatureQuery:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if($Text -notmatch '(?m)^ViVeTool v0\.3\.\d+'){throw 'Versione/protocollo ViVeTool non riconosciuto: stato non verificato.'}
    $id=[regex]::Escape([string]$FeatureId)
    $block=[regex]::Match($Text,'(?ms)^\['+$id+'\][^\r\n]*\r?\n(?<body>.*?)(?=^\[|\z)').Groups['body'].Value
    $state=[regex]::Match($block,'(?m)^\s*State\s*:\s*(Default|Disabled|Enabled)\s*\(([012])\)\s*$')
    $priority=[regex]::Match($block,'(?m)^\s*Priority\s*:\s*(\w+)\s*\((\d+)\)\s*$')
    $payloadKind=[regex]::Match($block,'(?m)^\s*PayloadKind\s*:\s*(\w+)\s*\((\d+)\)\s*$')
    $type=[regex]::Match($block,'(?m)^\s*Type\s*:\s*(Experiment|Override)\s*\(([01])\)\s*$')
    if(-not $state.Success -or -not $priority.Success -or -not $type.Success){throw 'Query non verificata per questo feature ID; nessuna modifica autorizzata da output incompleto.'}
    if(($type.Groups[1].Value -eq 'Override' -and $type.Groups[2].Value -ne '0') -or ($type.Groups[1].Value -eq 'Experiment' -and $type.Groups[2].Value -ne '1')){throw 'Tipo numerico/testuale incoerente.'}
    if([int]$priority.Groups[2].Value -eq 8 -and $priority.Groups[1].Value -ne 'User'){throw 'Priorita User non verificata.'}
    $expected=@('Default','Disabled','Enabled')[[int]$state.Groups[2].Value]
    if($state.Groups[1].Value -ne $expected){throw 'Stato numerico/testuale ViVeTool incoerente.'}
    $variant=[regex]::Match($block,'(?m)^\s*Variant\s*:\s*(\d+)\s*$')
    $payload=[regex]::Match($block,'(?m)^\s*Payload\s*:\s*0x([0-9a-fA-F]+)\s*$')
    return [pscustomobject]@{FeatureId=$FeatureId;State=$state.Groups[1].Value;StateCode=[int]$state.Groups[2].Value;Priority=$priority.Groups[1].Value;PriorityCode=[int]$priority.Groups[2].Value;Type=$type.Groups[1].Value;PayloadKind=$(if($payloadKind.Success){[int]$payloadKind.Groups[2].Value}else{0});Variant=$(if($variant.Success){[uint32]$variant.Groups[1].Value}else{0});Payload=$(if($payload.Success){[Convert]::ToUInt64($payload.Groups[1].Value,16)}else{0});Raw=$Text}
}
function Invoke-WinCaffeFeatureNative {
    [CmdletBinding()]param([string]$ToolPath,[string]$Arguments)
    









# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.FeatureControl.Core.ps1:Invoke-WinCaffeFeatureNative:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if($Arguments -match '^/(enable|disable|reset)\b'){Assert-WinCaffeMutationCanContinue -ErrorAction Stop}
$result=[WinCaffeNativeUtility]::Run($ToolPath,$Arguments,10000)
    Microsoft.PowerShell.Utility\Write-Verbose ('ViVeTool utility: exit='+$result.ExitCode+'; timeout='+$result.TimedOut+'; truncated='+$result.Truncated) -Verbose
    if($result.ExitCode -ne 0 -or $result.TimedOut -or $result.Truncated){throw 'ViVeTool non ha completato il comando in modo verificabile.'}
    return $result.Output
}
function Get-WinCaffeFeatureState {
    [CmdletBinding()]param([string]$ToolPath,[uint32]$FeatureId,[ValidateSet('runtime','boot')][string]$Store='runtime')
    









# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.FeatureControl.Core.ps1:Get-WinCaffeFeatureState:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if($FeatureId -eq 0){throw 'Feature ID richiesto: intero positivo esplicito.'}
    $text=Invoke-WinCaffeFeatureNative $ToolPath ('/query /id:'+$FeatureId+' /store:'+$Store)
    return ConvertFrom-WinCaffeFeatureQuery $text $FeatureId
}
function Save-WinCaffeFeatureJournal {
    [CmdletBinding()]param($Journal,[string]$Path)
    









# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.FeatureControl.Core.ps1:Save-WinCaffeFeatureJournal:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$temporary=$Path+'.new';try{$Journal|ConvertTo-Json -Depth 8|Set-Content -LiteralPath $temporary -Encoding UTF8 -ErrorAction Stop;Move-Item -LiteralPath $temporary -Destination $Path -Force -ErrorAction Stop}finally{if(Test-Path -LiteralPath $temporary){Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue}}
}
function Test-WinCaffeFeatureStateEqual {
    [CmdletBinding()]param($Left,$Right)
    









# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.FeatureControl.Core.ps1:Test-WinCaffeFeatureStateEqual:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
return $Left.StateCode -eq $Right.StateCode -and $Left.PriorityCode -eq $Right.PriorityCode -and $Left.Type -eq $Right.Type -and $Left.Variant -eq $Right.Variant -and $Left.Payload -eq $Right.Payload -and $Left.PayloadKind -eq $Right.PayloadKind
}
function Invoke-WinCaffeFeatureOperation {
    [CmdletBinding()]param([ValidateSet('Query','Enable','Disable','Reset','Rollback')][string]$Action,[uint32]$FeatureId,[string]$ToolPath,[ValidateSet('runtime','boot')][string]$Store='runtime',[string]$JournalRoot='')
    









# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.FeatureControl.Core.ps1:Invoke-WinCaffeFeatureOperation:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if($Action -ne 'Query'){Assert-WinCaffeMutationCanContinue -ErrorAction Stop}
if([Environment]::OSVersion.Version.Build -lt 18963){throw 'ViVeTool richiede Windows build 18963 o successiva.'}
    $tool=Resolve-WinCaffeFeatureTool $ToolPath
    if($Action -eq 'Query'){return Get-WinCaffeFeatureState $tool $FeatureId $Store}
    if(-not $JournalRoot){$JournalRoot=Join-Path $env:LOCALAPPDATA 'OGD Productions\WinCaffeNext\feature-state'}
    New-Item -ItemType Directory -Path $JournalRoot -Force -ErrorAction Stop|Out-Null
    $path=Join-Path $JournalRoot ($FeatureId.ToString()+'-'+$Store+'.json')
    $mutex=New-Object Threading.Mutex($false,('Local\WinCaffe.Feature.'+$FeatureId+'.'+$Store));$owned=$false;$journal=$null;$journalOwned=$false
    try {
        try{$owned=$mutex.WaitOne(5000)}catch [Threading.AbandonedMutexException]{$owned=$true}
        if(-not $owned){throw 'FeatureBusy: un''altra operazione su questo feature ID e ancora in corso dopo 5 secondi di attesa. Riprovare al termine.'}
        $before=Get-WinCaffeFeatureState $tool $FeatureId $Store
        if($before.PriorityCode -gt 8 -or $before.Priority -eq 'Safeguard'){throw 'Override di protezione/policy rilevato: WinCaffe non lo scavalca.'}
        if($before.PayloadKind -ne 0 -or $before.Variant -ne 0 -or $before.Payload -ne 0 -or ($before.PriorityCode -eq 8 -and ($before.Type -ne 'Override' -or $before.StateCode -eq 0))){throw 'Configurazione con varianti o override non ripristinabile integralmente: modifica bloccata.'}
        if($Action -ne 'Rollback' -and (($Action -eq 'Enable' -and $before.State -eq 'Enabled') -or ($Action -eq 'Disable' -and $before.State -eq 'Disabled') -or ($Action -eq 'Reset' -and $before.PriorityCode -lt 8))){return $before}
        if(Test-Path -LiteralPath $path){
            $journal=Get-Content -LiteralPath $path -Raw -ErrorAction Stop|ConvertFrom-Json -ErrorAction Stop
            if([uint32]$journal.FeatureId -ne $FeatureId -or $journal.Store -ne $Store -or [int]$journal.WindowsBuild -ne [Environment]::OSVersion.Version.Build){throw 'Journal non compatibile con ID/store/build corrente.'}
            if(-not (Test-WinCaffeFeatureStateEqual $before $journal.LastVerified)){throw 'Stato modificato fuori da questa operazione: rivedere il journal prima di procedere.'}
        }elseif($Action -eq 'Rollback'){throw 'Nessuno snapshot WinCaffe disponibile per questo ID/store.'}
        else{$journal=[pscustomobject]@{FeatureId=$FeatureId;Store=$Store;WindowsBuild=[Environment]::OSVersion.Version.Build;Original=$before;LastVerified=$before;Status='Prepared'}}
        $journal.Status='Prepared';Save-WinCaffeFeatureJournal $journal $path;$journalOwned=$true
        $command=switch($Action){'Enable'{'/enable'}'Disable'{'/disable'}'Reset'{'/reset'}'Rollback'{if([int]$journal.Original.PriorityCode -lt 8){'/reset'}elseif($journal.Original.State -eq 'Enabled'){'/enable'}else{'/disable'}}}
        [void](Invoke-WinCaffeFeatureNative $tool ($command+' /id:'+$FeatureId+' /priority:user /store:'+$Store))
        $after=Get-WinCaffeFeatureState $tool $FeatureId $Store
        $verified=switch($Action){'Enable'{$after.State -eq 'Enabled' -and $after.PriorityCode -eq 8}'Disable'{$after.State -eq 'Disabled' -and $after.PriorityCode -eq 8}'Reset'{$after.PriorityCode -lt 8}'Rollback'{Test-WinCaffeFeatureStateEqual $after $journal.Original}}
        if(-not $verified){throw 'Configurazione richiesta non verificata dalla query successiva.'}
        if($Action -eq 'Rollback'){Remove-Item -LiteralPath $path -Force -ErrorAction Stop}else{$journal.LastVerified=$after;$journal.Status='Active';Save-WinCaffeFeatureJournal $journal $path}
        return $after
    }catch{if($journalOwned){$journal.Status='RestorePending';Save-WinCaffeFeatureJournal $journal $path};throw}
    finally{if($owned){$mutex.ReleaseMutex()};$mutex.Dispose()}
}
