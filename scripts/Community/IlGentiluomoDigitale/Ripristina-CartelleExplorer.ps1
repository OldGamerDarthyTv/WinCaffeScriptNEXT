











# WinCaffe function trace v2

# WinCaffe trace transport bootstrap
. (Join-Path $PSScriptRoot '..\..\WinCaffe.Trace.ps1')
# End WinCaffe trace transport bootstrap
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"scripts/Community/IlGentiluomoDigitale/Ripristina-CartelleExplorer.ps1:script","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
& (Join-Path $PSScriptRoot 'WindowsTools.Core.ps1') -Feature ExplorerFolders -Mode Revert
exit $LASTEXITCODE
