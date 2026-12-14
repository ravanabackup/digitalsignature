@echo off
title DSC Auto-Shutdown Guard
mode con: cols=74 lines=18
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$Host.UI.RawUI.WindowTitle = 'DSC Auto-Shutdown Guard';" ^
  "[Console]::CursorVisible = $false;" ^
  "$target = 'PR83023808214175|VID_338C';" ^
  "$logPath = Join-Path ([Environment]::GetFolderPath('Desktop')) 'DSC_Log.txt';" ^
  "$sep = '===========================';" ^
  "$total = 60;" ^
  "$rem = $total;" ^
  "$armed = $false;" ^
  "$prevPlugged = $null;" ^
  "$lastMsg = 'System armed and monitoring USB port...';" ^
  "function Add-DscLog([string]$eventText) {" ^
  "  $ts = (Get-Date).ToString('dd-MMM-yyyy hh:mm:ss tt');" ^
  "  $entry = \"$ts - $eventText`r`n$sep\";" ^
  "  if (Test-Path -LiteralPath $logPath) {" ^
  "    $existing = Get-Content -LiteralPath $logPath -Raw -ErrorAction SilentlyContinue;" ^
  "    if ([string]::IsNullOrEmpty($existing)) { $newContent = $entry } else { $newContent = $entry + \"`r`n\" + $existing.TrimStart() }" ^
  "  } else {" ^
  "    $newContent = $entry;" ^
  "  }" ^
  "  Set-Content -LiteralPath $logPath -Value $newContent -NoNewline;" ^
  "}" ^
  "try {" ^
  "  while ($true) {" ^
  "    $now = Get-Date;" ^
  "    $dev = Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.PNPDeviceID -match $target };" ^
  "    $plugged = [bool]$dev;" ^
  "    if ($null -eq $prevPlugged) {" ^
  "      if ($plugged) { Add-DscLog 'DSC CONNECTED (Initial State)' } else { Add-DscLog 'DSC REMOVED / DISCONNECTED (Initial State)' }" ^
  "      $prevPlugged = $plugged;" ^
  "    } elseif ($plugged -ne $prevPlugged) {" ^
  "      if ($plugged) { Add-DscLog 'DSC CONNECTED' } else { Add-DscLog 'DSC REMOVED / DISCONNECTED' }" ^
  "      $prevPlugged = $plugged;" ^
  "    }" ^
  "    $inWindow = ($now.Hour -ge 14 -and $now.Hour -lt 18);" ^
  "    if ($plugged) {" ^
  "      if ($armed) { $lastMsg = 'DSC reconnected! Countdown reset to 60s.' }" ^
  "      $rem = $total;" ^
  "      $armed = $false;" ^
  "    } elseif ($inWindow) {" ^
  "      $armed = $true;" ^
  "      $lastMsg = 'DSC disconnected (02:00 PM - 06:00 PM)! Reconnect to abort.';" ^
  "    } else {" ^
  "      $rem = $total;" ^
  "      $armed = $false;" ^
  "      if ($now.Hour -lt 14) {" ^
  "        $lastMsg = 'DSC disconnected (Before 02:00 PM - Shutdown inactive).';" ^
  "      } else {" ^
  "        $lastMsg = 'DSC disconnected (After 06:00 PM - Shutdown inactive).';" ^
  "      }" ^
  "    }" ^
  "    $width = 36;" ^
  "    $filled = [math]::Round(($rem / $total) * $width);" ^
  "    if ($filled -lt 0) { $filled = 0 }" ^
  "    if ($filled -gt $width) { $filled = $width }" ^
  "    $bar = ('#' * $filled) + ('-' * ($width - $filled));" ^
  "    $pct = [math]::Round(($rem / $total) * 100);" ^
  "    [Console]::SetCursorPosition(0, 0);" ^
  "    Write-Host '  ====================================================================  ' -ForegroundColor DarkCyan;" ^
  "    Write-Host '    PRECISION DSC AUTO-SHUTDOWN GUARD                                 ' -ForegroundColor Cyan;" ^
  "    Write-Host '  ====================================================================  ' -ForegroundColor DarkCyan;" ^
  "    Write-Host '';" ^
  "    Write-Host ('    Token ID     : PR83023808214175 (VID_338C)                        ') -ForegroundColor Gray;" ^
  "    Write-Host ('    Current Time : ' + $now.ToString('hh:mm:ss tt  (dd-MMM-yyyy)').PadRight(51)) -ForegroundColor White;" ^
  "    if ($inWindow) {" ^
  "      Write-Host '    Time Policy  : ACTIVE (02:00 PM - 06:00 PM Shutdown Enabled)      ' -ForegroundColor Yellow;" ^
  "    } elseif ($now.Hour -lt 14) {" ^
  "      Write-Host '    Time Policy  : STANDBY (Active 02:00 PM - 06:00 PM)               ' -ForegroundColor DarkGray;" ^
  "    } else {" ^
  "      Write-Host '    Time Policy  : EXPIRED (Window Ended at 06:00 PM)                 ' -ForegroundColor DarkGray;" ^
  "    }" ^
  "    if ($plugged) {" ^
  "      Write-Host '    DSC Status   : [ CONNECTED ]                                      ' -ForegroundColor Green;" ^
  "    } else {" ^
  "      Write-Host '    DSC Status   : [ DISCONNECTED ]                                   ' -ForegroundColor Red;" ^
  "    }" ^
  "    Write-Host '';" ^
  "    Write-Host '  --------------------------------------------------------------------  ' -ForegroundColor DarkGray;" ^
  "    $barColor = if (-not $armed) { 'DarkCyan' } elseif ($rem -gt 20) { 'Yellow' } else { 'Red' };" ^
  "    Write-Host ('    Countdown    : [' + $bar + '] ' + ($rem.ToString('00') + 's (' + $pct + '%)').PadRight(11)) -ForegroundColor $barColor;" ^
  "    Write-Host '  --------------------------------------------------------------------  ' -ForegroundColor DarkGray;" ^
  "    Write-Host '';" ^
  "    $msgColor = if ($armed) { 'Red' } elseif ($plugged) { 'Green' } else { 'Gray' };" ^
  "    Write-Host ('    Status       : ' + $lastMsg.PadRight(51)) -ForegroundColor $msgColor;" ^
  "    Write-Host '';" ^
  "    Write-Host '  ====================================================================  ' -ForegroundColor DarkCyan;" ^
  "    if ($armed) {" ^
  "      if ($rem -le 0) {" ^
  "        Write-Host '    Initiating Windows Shutdown...                                    ' -ForegroundColor Red;" ^
  "        shutdown /s /t 5 /c 'Digital Signature removed between 2:00 PM and 6:00 PM.';" ^
  "        break;" ^
  "      }" ^
  "      Start-Sleep -Seconds 1;" ^
  "      $rem--;" ^
  "    } else {" ^
  "      Start-Sleep -Milliseconds 900;" ^
  "    }" ^
  "  }" ^
  "} finally { [Console]::CursorVisible = $true }"