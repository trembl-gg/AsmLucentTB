param([string]$Executable = (Join-Path $PSScriptRoot '..\build\AsmLucentTB.exe'))
$ErrorActionPreference = 'Stop'
$executablePath = (Resolve-Path -LiteralPath $Executable).Path
$testDir = Join-Path ([System.IO.Path]::GetTempPath()) ('AsmLucentTB-smoke-' + [guid]::NewGuid().ToString('N'))
New-Item -Path $testDir -ItemType Directory | Out-Null
$exe = Join-Path $testDir 'AsmLucentTB.exe'
$cfg = Join-Path $testDir 'AsmLucentTB.cfg'
$json = Join-Path $testDir 'settings.json'
function Test-Oneshot {
    $process = Start-Process -FilePath $exe -ArgumentList '--oneshot' -WindowStyle Hidden -PassThru
    if (-not $process.WaitForExit(15000)) {
        $process.Kill()
        $process.WaitForExit()
        throw 'One-shot did not exit within 15 seconds.'
    }
    if ($process.ExitCode -ne 0) { throw ('One-shot exited with 0x{0:X8}.' -f $process.ExitCode) }
}
try {
    Copy-Item -LiteralPath $executablePath -Destination $exe
    Set-Content -LiteralPath $cfg -Encoding ascii -Value @('appearance=normal','autostart=0','language=ru-RU','maximized=clear','hidetray=1')
    $hash = (Get-FileHash -LiteralPath $cfg).Hash
    Test-Oneshot
    if ((Get-FileHash -LiteralPath $cfg).Hash -ne $hash) { throw 'Existing CFG was rewritten.' }
    foreach ($mode in 'opaque','clear','blur','acrylic','normal') {
        $percent = if ($mode -eq 'acrylic') { 100 } else { 35 }
        Set-Content -LiteralPath $cfg -Encoding ascii -Value @("appearance=$mode", "transparency=$percent", 'color=125AB4', 'autostart=0')
        Test-Oneshot
    }
    Remove-Item -LiteralPath $cfg
    Set-Content -LiteralPath $json -Encoding ascii -Value '{"language":"ru-RU","hide_tray":true,"desktop_appearance":{"accent":"opaque","color":"#112233FF"},"visible_window_appearance":{"enabled":true,"accent":"clear"}}'
    $hash = (Get-FileHash -LiteralPath $json).Hash
    Test-Oneshot
    $lines = Get-Content -LiteralPath $cfg
    if ($lines -match '^hidetray=') { throw 'Legacy tray hiding was migrated.' }
    foreach ($expected in 'appearance=opaque', 'color=112233', 'visiblewindow=clear', 'language=ru-RU') {
        if ($expected -notin $lines) { throw "Migration missing: $expected" }
    }
    if ((Get-FileHash -LiteralPath $json).Hash -ne $hash) { throw 'Original JSON was modified.' }
    Test-Oneshot
    'PASS: existing CFG, five appearance modes, JSON migration, and restart from migrated CFG.'
} finally {
    foreach ($file in $exe,$cfg,$json,($cfg + '.tmp')) {
        if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file }
    }
    Remove-Item -LiteralPath $testDir
}
