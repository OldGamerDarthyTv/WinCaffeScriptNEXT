param([switch]$LoadUtility)
# Transport initialization only. No Windows configuration is changed here.











# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Trace.ps1:script","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
if($LoadUtility -or $env:WINCAFFE_DIAGNOSTIC_FILE -or $env:WINCAFFE_DIAGNOSTIC_PIPE -match '^WinCaffe-[0-9a-f]{32}$'){
    if(-not ('WinCaffeScriptTrace' -as [type])){Add-Type -Path (Join-Path $PSScriptRoot 'Core\WinCaffe.RuntimeSupport.cs') -ErrorAction Stop}
}
if(($env:WINCAFFE_DIAGNOSTIC_FILE -or $env:WINCAFFE_DIAGNOSTIC_PIPE -match '^WinCaffe-[0-9a-f]{32}$') -and -not (Get-Variable WinCaffeTraceProxyReady -Scope Global -ValueOnly -ErrorAction SilentlyContinue)){
    function global:Write-Host {
        [CmdletBinding()]
        param([Parameter(Position=0,ValueFromPipeline=$true,ValueFromRemainingArguments=$true)][object[]]$Object,[object]$Separator=' ',[switch]$NoNewline,[ConsoleColor]$ForegroundColor,[ConsoleColor]$BackgroundColor)
        process {
            










# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/WinCaffe.Trace.ps1:global:Write-Host:Process","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
Microsoft.PowerShell.Utility\Write-Host @PSBoundParameters
            [WinCaffeScriptTrace]::Event('Console',($Object -join [string]$Separator))
        }
    }
    # PowerShell generates a forwarding proxy with the original parameter sets and error semantics.
    foreach($name in @('Write-Error','Write-Warning')){
        $metadata=[Management.Automation.CommandMetadata](Get-Command ("Microsoft.PowerShell.Utility\"+$name) -CommandType Cmdlet)
        $proxy=[Management.Automation.ProxyCommand]::Create($metadata)
        $event="[WinCaffeScriptTrace]::Event('$name',[string]`$PSBoundParameters['Message']);"
        $proxy=$proxy.Replace('$steppablePipeline.Process($_)',$event+'$steppablePipeline.Process($_)')
        Set-Item -LiteralPath ('Function:\global:'+$name) -Value ([scriptblock]::Create($proxy))
    }
    $global:WinCaffeTraceProxyReady=$true
}
