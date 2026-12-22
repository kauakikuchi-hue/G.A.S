# Gancho PostToolUse do Claude Code: depois de editar um .gd, roda a checagem rápida dele.
# Lê o JSON do gancho na entrada padrão. Sai com 2 e manda o erro para stderr quando o check reprova,
# assim o Claude vê o erro na hora.
$raw = [Console]::In.ReadToEnd()
try { $data = $raw | ConvertFrom-Json } catch { exit 0 }
$file = $data.tool_input.file_path
if (-not $file -or -not $file.EndsWith(".gd") -or -not (Test-Path $file)) { exit 0 }

$check = Join-Path $PSScriptRoot "check.ps1"
$out = & powershell -NoProfile -ExecutionPolicy Bypass -File $check -File $file 2>&1 | Out-String
if ($LASTEXITCODE -ne 0) {
    [Console]::Error.WriteLine("check reprovou $file`n$out")
    exit 2
}
exit 0
