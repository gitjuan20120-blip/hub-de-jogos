$ErrorActionPreference = 'Stop'
$pcRoot = Split-Path -Parent $PSScriptRoot
$repoRoot = Split-Path -Parent $pcRoot
$src = Join-Path $repoRoot 'app\assets'
$dst = Join-Path $pcRoot 'assets'

if (-not (Test-Path $src)) {
  throw "Pasta de assets de origem nao encontrada: $src"
}

if (Test-Path $dst) {
  $item = Get-Item $dst -Force
  if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
    Write-Host "Junction pc_app\assets -> app\assets ja esta ativa."
    exit 0
  }
}

robocopy $src $dst /MIR /NFL /NDL /NJH /NJS /NC /NS | Out-Null
if ($LASTEXITCODE -gt 7) {
  throw "robocopy falhou com codigo $LASTEXITCODE"
}
Write-Host "Assets sincronizados com sucesso para $dst"
exit 0
