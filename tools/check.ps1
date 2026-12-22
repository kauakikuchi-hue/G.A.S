# Checagem completa do projeto GAS. Uso:
#   powershell -ExecutionPolicy Bypass -File tools/check.ps1            # tudo
#   powershell -ExecutionPolicy Bypass -File tools/check.ps1 -File x.gd # rápido: só um script
# Não confia só no código de saída do Godot: lê a saída e reprova se aparecer ERROR.
param([string]$File = "")

$ErrorActionPreference = "Continue"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$godot = Join-Path $root "tools/godot/Godot_v4.8-stable_win64_console.exe"
$gdlint = Join-Path $root "tools/venv/Scripts/gdlint.exe"
$gdformat = Join-Path $root "tools/venv/Scripts/gdformat.exe"
$script:failed = @()

function Invoke-Step([string]$name, [scriptblock]$cmd) {
    Write-Host "== $name" -ForegroundColor Cyan
    $out = & $cmd 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    $text = ($out -join "`n") -replace "\x1b\[[0-9;]*m", ""
    $bad = $text -cmatch "SCRIPT ERROR|Parse Error|ERROR:|CHECK FALHOU|\[Failed\]|tests failed"
    if ($code -ne 0 -or $bad) {
        Write-Host $text
        Write-Host "   FALHOU ($name, saida=$code)" -ForegroundColor Red
        $script:failed += $name
    } else {
        Write-Host "   ok" -ForegroundColor Green
    }
}

function Get-ProjectScripts {
    Get-ChildItem -Path $root -Recurse -Filter *.gd -File |
        Where-Object { $_.FullName -notmatch '\\(addons|tools|\.godot)\\' } |
        ForEach-Object { $_.FullName }
}

if ($File -ne "") {
    $full = (Resolve-Path $File).Path
    if ($full -match '\\(addons|tools|\.godot)\\') { exit 0 }
    $rel = "res://" + ($full.Substring($root.Length + 1) -replace '\\', '/')
    # Importar antes, para o Godot registrar class_name novos (senão dá falso "tipo não encontrado").
    Invoke-Step "godot --import" { & $godot --headless --path . --import }
    Invoke-Step "gdformat --check" { & $gdformat --check $full }
    Invoke-Step "gdlint" { & $gdlint $full }
    Invoke-Step "compilar $rel" { & $godot --headless --path . -s res://tools/check_scripts.gd -- $rel }
} else {
    $scripts = @(Get-ProjectScripts)
    Invoke-Step "godot --import" { & $godot --headless --path . --import }
    Invoke-Step "compilar scripts" { & $godot --headless --path . -s res://tools/check_scripts.gd }
    if ($scripts.Count -gt 0) {
        Invoke-Step "gdformat --check" { & $gdformat --check @scripts }
        Invoke-Step "gdlint" { & $gdlint @scripts }
    }
    Invoke-Step "testes GUT" { & $godot --headless --path . -s res://addons/gut/gut_cmdln.gd }
}

if ($script:failed.Count -gt 0) {
    Write-Host "CHECK REPROVADO: $($script:failed -join ', ')" -ForegroundColor Red
    exit 1
}
Write-Host "CHECK OK" -ForegroundColor Green
exit 0
