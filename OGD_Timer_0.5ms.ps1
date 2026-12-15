#Requires -Version 7.7
<#
═══════════════════════════════════════════════════════════════════════════════
 ⚡ OGD Timer 0.5ms v2.0
 by OldGamerDarthy — OGD Productions
 
 Riduce il timer di sistema da 15.6ms a 0.5ms.
 Effetto atteso: puo ridurre la granularita di scheduling; benefici su latenza/frame time dipendono dal sistema e dal gioco.
 
 ISTRUZIONI:
   • Avvia prima di giocare
   • Tieni MINIMIZZATO (non chiudere) durante il gaming
   • Chiudi quando finisci di giocare
═══════════════════════════════════════════════════════════════════════════════
#>

# ── Parametri ─────────────────────────────────────────────────────────────────


# WinCaffe system-change preflight v1












# WinCaffe function trace v2

# WinCaffe trace transport bootstrap
. (Join-Path $PSScriptRoot 'scripts\WinCaffe.Trace.ps1')
# End WinCaffe trace transport bootstrap
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"OGD_Timer_0.5ms.ps1:script","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
. (Join-Path $PSScriptRoot 'scripts\WinCaffe.Safety.ps1')
# WinCaffe root workflow lease
$__wcRootLease=if ($true) { Enter-WinCaffeSystemMutation -ScriptPath $PSCommandPath -Description 'Acquisisce una richiesta timer ad alta precisione per questa sessione e la rilascia in chiusura. Possibili maggiori consumi; nessuna garanzia di latenza.' -BoundParameters $PSBoundParameters -ErrorAction Stop } else { $null }
try {
$TARGET_RESOLUTION = 5000   # 5000 x 100ns = 0.5ms
$CHECK_INTERVAL_MS = 30000  # Ricontrolla ogni 30 secondi (30000ms)

# ── Admin check ───────────────────────────────────────────────────────────────
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]"Administrator")
if(-not $isAdmin){
    Write-Host "`n  ⚠️  Richiesti privilegi Amministratore" -ForegroundColor Red
    Write-Host "  Click destro → Esegui con PowerShell come Admin`n" -ForegroundColor Yellow
    Read-Host "  INVIO per chiudere"
    exit 1
}

# ── API native trasparenti: nessun blob DLL/Base64 ────────────────────────────
$nativeSource = @"
using System;
using System.Runtime.InteropServices;

public static class OGDTimer
{
    [DllImport("ntdll.dll", SetLastError = true)]
    public static extern uint NtSetTimerResolution(uint DesiredResolution, bool SetResolution, ref uint CurrentResolution);

    [DllImport("ntdll.dll", SetLastError = true)]
    public static extern uint NtQueryTimerResolution(ref uint MinimumResolution, ref uint MaximumResolution, ref uint CurrentResolution);
}
"@
try {
    if(-not ("OGDTimer" -as [type])) { Add-Type -TypeDefinition $nativeSource -Language CSharp -ErrorAction Stop }
} catch {
    Write-Host "Errore caricamento API timer: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# ── Funzioni ──────────────────────────────────────────────────────────────────
function Write-Log {
    param([string]$Message, [string]$Level = "Info")
    












# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"OGD_Timer_0.5ms.ps1:Write-Log:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
$time  = Get-Date -Format "HH:mm:ss"
    $color = switch($Level){
        "OK"      { "Green"  }
        "Warn"    { "Yellow" }
        "Error"   { "Red"    }
        default   { "Cyan"   }
    }
    Write-Host "  [$time] $Message" -ForegroundColor $color
}

function Get-CurrentResolution {
    













# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"OGD_Timer_0.5ms.ps1:Get-CurrentResolution:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
try{
        $min=0u; $max=0u; $cur=0u
        [OGDTimer]::NtQueryTimerResolution([ref]$min,[ref]$max,[ref]$cur) | Out-Null
        return [math]::Round($cur / 10000.0, 2)  # converte da 100ns a ms
    }catch{ return -1 }
}

function Set-TimerResolution {
    param([uint32]$Resolution)
    













# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"OGD_Timer_0.5ms.ps1:Set-TimerResolution:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
try{
        $current = 0u
        $result = [OGDTimer]::NtSetTimerResolution($Resolution, $true, [ref]$current)
        return @{ Success = ($result -eq 0); Current = $current }
    }catch{
        return @{ Success = $false; Current = 0 }
    }
}

function Reset-TimerResolution {
    













# WinCaffe function trace v2
$__wcOp=[guid]::Empty; $__wcSession=[guid]::Empty
[void][guid]::TryParse($env:WINCAFFE_OPERATION_ID,[ref]$__wcOp)
[void][guid]::TryParse($env:WINCAFFE_DIAGNOSTIC_SESSION,[ref]$__wcSession)
$__wcLine='{"timestamp":"' + [DateTimeOffset]::UtcNow.ToString('O') + '","source":"PowerShell","operation":"OGD_Timer_0.5ms.ps1:Reset-TimerResolution:End","phase":"enter","pid":' + $PID + ',"operationId":"' + $__wcOp.ToString() + '","sessionId":"' + $__wcSession.ToString() + '"}'
try {
if($env:WINCAFFE_DIAGNOSTIC_STDIO -eq '1'){Microsoft.PowerShell.Utility\Write-Verbose $__wcLine -Verbose}
if ('WinCaffeScriptTrace' -as [type]) { [WinCaffeScriptTrace]::Enqueue($__wcLine) }
} catch { # Diagnostics must never prevent owned cleanup.
}
# End WinCaffe function trace
try {
        $current = 0u
        [OGDTimer]::NtSetTimerResolution($TARGET_RESOLUTION, $false, [ref]$current) | Out-Null
    } catch { }
}

# ── UI ────────────────────────────────────────────────────────────────────────
$Host.UI.RawUI.WindowTitle = "OGD Timer 0.5ms v2.0 — ATTIVO"

Clear-Host
Write-Host "`n  ╔═══════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "  ║          ⚡ OGD Timer 0.5ms v2.0 — ATTIVO ⚡          ║" -ForegroundColor Cyan
Write-Host "  ║                    OGD Productions                    ║" -ForegroundColor DarkGray
Write-Host "  ╚═══════════════════════════════════════════════════════╝`n" -ForegroundColor Cyan

# ── Leggi risoluzione attuale prima del set ───────────────────────────────────
$before = Get-CurrentResolution
Write-Log "Risoluzione attuale: ${before}ms" "Info"

# ── Imposta timer ─────────────────────────────────────────────────────────────
Write-Log "Impostazione timer a 0.5ms..." "Info"
$result = Set-TimerResolution -Resolution $TARGET_RESOLUTION

if(-not $result.Success){
    Write-Log "Errore durante l'impostazione del timer!" "Error"
    Write-Log "Riprova come Amministratore o riavvia il PC." "Warn"
    Read-Host "  INVIO per chiudere"
    exit 1
}

$after = [math]::Round($result.Current / 10000.0, 2)
Write-Log "Timer impostato: ${after}ms ✓" "OK"
Write-Host ""
Write-Host "  ✅ Timer attivo — MINIMIZZA questa finestra!" -ForegroundColor Green
Write-Host "  ⛔ NON chiudere durante il gaming" -ForegroundColor Yellow
Write-Host "  ℹ  Chiudi quando hai finito di giocare`n" -ForegroundColor DarkGray
Write-Host "  ─────────────────────────────────────────────────────────" -ForegroundColor DarkGray

# ── Loop di mantenimento ──────────────────────────────────────────────────────
# Ricontrolla ogni 30s e reimposta se necessario (alcuni processi resettano il timer)
$checks = 0
try {
while($true){
    Start-Sleep -Milliseconds $CHECK_INTERVAL_MS
    $checks++

    $cur = Get-CurrentResolution
    if($cur -gt 1.0){
        # Il timer e stato resettato da qualcosa — reimposta
        $r2 = Set-TimerResolution -Resolution $TARGET_RESOLUTION
        if($r2.Success){
            Write-Log "Timer reimpostato a 0.5ms (era ${cur}ms) — check #$checks" "Warn"
        }else{
            Write-Log "Reimpostazione fallita (${cur}ms) — check #$checks" "Error"
        }
    }
    # Nessun output se tutto OK — finestra pulita
}
}
finally {
    Reset-TimerResolution
    Write-Log "Richiesta timer 0.5ms rilasciata." "OK"
}

} finally { Exit-WinCaffeSystemMutation $__wcRootLease -ErrorAction Stop }
