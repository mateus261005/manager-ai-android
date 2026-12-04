param([switch]$Check)
$ErrorActionPreference = 'Stop'
$platformTools = Join-Path $PSScriptRoot 'platform-tools'
function Get-AdbPath {
    $candidates = @(
        $env:ADB_PATH
        (Join-Path $platformTools 'adb.exe')
        "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
        "$env:ProgramFiles\Netease\MuMuPlayer-12.0\shell\adb.exe"
        "$env:ProgramFiles\Netease\MuMuPlayerGlobal-12.0\shell\adb.exe"
    )
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            return (Get-Item -LiteralPath $candidate).FullName
        }
    }
    $command = Get-Command adb.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
}

function Install-Adb {
    $adb = Get-AdbPath
    if ($adb) { return $adb }
    $zip = Join-Path ([IO.Path]::GetTempPath()) ("android-tools-$([guid]::NewGuid()).zip")
    try {
        Invoke-WebRequest -UseBasicParsing -Uri 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip' -OutFile $zip
        Expand-Archive -LiteralPath $zip -DestinationPath $PSScriptRoot -Force
        $adb = Get-AdbPath
        if (!$adb) { throw 'adb.exe was not found after extraction.' }
        return $adb
    } finally {
        if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip }
    }
}

function Show-Environment {
    $python = Get-Command python.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $adb = Get-AdbPath
    if ($python) { Write-Host "Python: $($python.Source)" } else { Write-Host 'Python: nao encontrado' }
    if ($adb) { & $adb version } else { Write-Host 'ADB: nao encontrado' }
}

if ($Check) { Show-Environment; return }

do {
    Write-Host ''
    Write-Host 'MANAGER AI | ANDROID' -ForegroundColor Cyan
    Write-Host '1. Verificar ambiente'
    Write-Host '2. Instalar ADB oficial'
    Write-Host '3. Conectar emulador local'
    Write-Host '4. Listar dispositivos'
    Write-Host '0. Sair'
    $choice = Read-Host 'Opcao'
    try {
        switch ($choice) {
            '1' { Show-Environment }
            '2' { Write-Host "ADB: $(Install-Adb)" }
            '3' {
                $adb = Get-AdbPath
                if (!$adb) { throw 'Instale o ADB pela opcao 2.' }
                $port = 0
                $entered = Read-Host 'Porta ADB do emulador local'
                if (![int]::TryParse($entered, [ref]$port) -or $port -lt 1 -or $port -gt 65535) {
                    throw 'Porta invalida.'
                }
                & $adb connect "127.0.0.1:${port}"
            }
            '4' {
                $adb = Get-AdbPath
                if (!$adb) { throw 'Instale o ADB pela opcao 2.' }
                & $adb devices -l
            }
            '0' {}
            default { Write-Host 'Escolha uma opcao do painel.' }
        }
    } catch { Write-Warning $_.Exception.Message }
} while ($choice -ne '0')\n