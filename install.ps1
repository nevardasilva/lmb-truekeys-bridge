# SPDX-License-Identifier: GPL-3.0-or-later
# Installs (or with -Uninstall removes) the TrueKeys bridge in Larp More Better 0.9.
param([string]$Path, [switch]$Uninstall)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot

function Set-Override($lines, $name, $value) {
  $out = New-Object System.Collections.ArrayList; $in = $false; $done = $false; $found = $false
  foreach ($l in $lines) {
    if ($l -match '^\s*\[([^\]]+)\]\s*(#.*)?$') {
      if ($in -and -not $done) { [void]$out.Add("$name = $value"); $done = $true }
      $in = ($Matches[1].Trim() -eq 'overrides'); if ($in) { $found = $true }
    } elseif ($in -and $l -match ('^\s*"?' + [regex]::Escape($name) + '"?\s*=')) {
      if (-not $done) { [void]$out.Add("$name = $value"); $done = $true }
      continue
    }
    [void]$out.Add($l)
  }
  if (-not $done) { if (-not $found) { [void]$out.Add(''); [void]$out.Add('[overrides]') }; [void]$out.Add("$name = $value") }
  , $out.ToArray()
}
function Get-LmbFolder($p) {
  if (-not $p) { return $null }
  $p = $p.Trim().Trim('"'); if (-not $p -or -not (Test-Path -LiteralPath $p)) { return $null }
  if (Test-Path -LiteralPath $p -PathType Leaf) { $p = Split-Path $p }
  if (Test-Path -LiteralPath (Join-Path $p 'larp-launcher.exe')) { return (Get-Item -LiteralPath $p).FullName }
  $null
}
function Get-Running { @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(larp|larp-launcher|larp-znver5)$' }) }

try {
  $lmb = Get-LmbFolder $Path
  if (-not $lmb) { $lmb = Get-LmbFolder $here }
  if (-not $lmb) { $lmb = Get-LmbFolder (Split-Path $here) }
  if (-not $lmb) { foreach ($p in Get-Running) { if ($p.Path) { $lmb = Get-LmbFolder $p.Path; if ($lmb) { break } } } }
  while (-not $lmb) {
    $a = Read-Host 'Drag larp-launcher.exe of LMB 0.9 onto this window and press Enter (empty = quit)'
    if (-not $a) { return }
    $lmb = Get-LmbFolder $a
    if (-not $lmb) { Write-Host 'No larp-launcher.exe there.' -ForegroundColor Yellow }
  }
  Write-Host "LMB: $lmb"
  while (@(Get-Running).Count) { Write-Host 'Close the game AND the LMB launcher first.' -ForegroundColor Yellow; [void](Read-Host 'Then press Enter') }

  $mods = Join-Path $lmb 'mods'; $toml = Join-Path $lmb 'lmb.toml'
  if (-not $Uninstall) {
    $dll = Join-Path $here 'tk_bridge.dll'
    if (-not (Test-Path -LiteralPath $dll)) { throw 'tk_bridge.dll is missing. Extract the whole release zip first.' }
    if (-not (Test-Path -LiteralPath (Join-Path $lmb 'larp.exe'))) { throw 'There is no larp.exe beside larp-launcher.exe. This needs LMB 0.9 with Native Setup finished (0.8 and older load TrueKeys by themselves).' }
    # The game folder, as LMB's setup recorded it
    $game = $null; $j = Join-Path $lmb 'moonshot-setup.json'
    if (Test-Path -LiteralPath $j) { try { $game = (Get-Content -LiteralPath $j -Raw -Encoding UTF8 | ConvertFrom-Json).source.dir } catch { } }
    if ($game -and (Test-Path -LiteralPath $game)) {
      if (-not (Test-Path -LiteralPath (Join-Path $game 'amd_fidelityfx_loader_xbox_original.dll'))) { throw "TrueKeys is not installed in $game. Install it there first: https://github.com/FiveNine/truekeys" }
      $ini = Join-Path $game 'truekeys.ini'
      if ((Test-Path -LiteralPath $ini) -and ([IO.File]::ReadAllText($ini) -match '(?m)^\s*vodka\s*=\s*on\b')) { Write-Host 'Note: truekeys.ini has "vodka = on". Set it to off for LMB.' -ForegroundColor Yellow }
    }
  }

  $lines = @(); if (Test-Path -LiteralPath $toml) {
    $lines = @([IO.File]::ReadAllLines($toml))
    if (-not (Test-Path -LiteralPath "$toml.before-tk-bridge.bak")) { Copy-Item -LiteralPath $toml -Destination "$toml.before-tk-bridge.bak" }
  }
  $v = if ($Uninstall) { '"0"' } else { '"1"' }
  $lines = Set-Override $lines 'LARP_NATIVE_KBM_PASSTHROUGH' $v
  $lines = Set-Override $lines 'LARP_TRUEKEYS' $v
  [IO.File]::WriteAllText($toml, (($lines -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding $false))

  if ($Uninstall) {
    foreach ($f in 'tk_bridge.dll', 'tk_bridge.log') { $x = Join-Path $mods $f; if (Test-Path -LiteralPath $x) { Remove-Item -LiteralPath $x -Force } }
    Write-Host "`nRemoved. LMB's own keyboard and mouse controls are on again." -ForegroundColor Green
  } else {
    New-Item -ItemType Directory -Path $mods -Force | Out-Null
    $to = Join-Path $mods 'tk_bridge.dll'; Copy-Item -LiteralPath $dll -Destination $to -Force
    if ($env:OS -eq 'Windows_NT') { Unblock-File -LiteralPath $to }
    Write-Host "`nInstalled. Start the game from larp-launcher.exe as usual." -ForegroundColor Green
  }
} catch { Write-Host "`nERROR: $($_.Exception.Message)" -ForegroundColor Red }
