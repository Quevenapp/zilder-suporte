# Zilder Suporte: monta o pacote MSIX sem assinatura a partir da pasta do programa
# (flutter/build/windows/x64/runner/Release), para a Microsoft Store assinar depois.
# Roda no PowerShell 7 (pwsh) do Windows, com o makeappx do Windows SDK.
#
# Uso: ./zilder/msix/gera-msix.ps1 -Pasta ./rustdesk -Versao 1.5.5.0 -Saida ./saida/zilder-suporte.msix
param(
  [Parameter(Mandatory = $true)][string]$Pasta,
  [Parameter(Mandatory = $true)][string]$Versao,
  [Parameter(Mandatory = $true)][string]$Saida
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$raiz = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$Pasta = (Resolve-Path $Pasta).Path
$Saida = [System.IO.Path]::GetFullPath($Saida)
$base = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { [System.IO.Path]::GetTempPath() }
$pacote = Join-Path $base 'zilder-suporte-msix'

if (Test-Path $pacote) { Remove-Item -Recurse -Force $pacote }
New-Item -ItemType Directory -Force -Path $pacote | Out-Null
Copy-Item -Recurse -Path (Join-Path $Pasta '*') -Destination $pacote
$assets = Join-Path $pacote 'Assets'
New-Item -ItemType Directory -Force -Path $assets | Out-Null

# Ícones da Store a partir de res/icon.png (1024x1024), centralizados em fundo transparente.
$origem = [System.Drawing.Image]::FromFile((Join-Path $raiz 'res/icon.png'))
function Save-Logo([string]$nome, [int]$largura, [int]$altura) {
  $bmp = New-Object System.Drawing.Bitmap $largura, $altura
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.Clear([System.Drawing.Color]::Transparent)
  $lado = [Math]::Min($largura, $altura)
  $g.DrawImage($origem, [int](($largura - $lado) / 2), [int](($altura - $lado) / 2), $lado, $lado)
  $g.Dispose()
  $bmp.Save((Join-Path $assets $nome), [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
}
Save-Logo 'StoreLogo.png' 50 50
Save-Logo 'Square44x44Logo.png' 44 44
Save-Logo 'Square150x150Logo.png' 150 150
Save-Logo 'Wide310x150Logo.png' 310 150
$origem.Dispose()

$manifesto = Get-Content -Raw -Encoding utf8 (Join-Path $PSScriptRoot 'AppxManifest.xml')
$manifesto = $manifesto.Replace('__VERSAO__', $Versao)
[System.IO.File]::WriteAllText((Join-Path $pacote 'AppxManifest.xml'), $manifesto, (New-Object System.Text.UTF8Encoding $false))

$makeappx = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\makeappx.exe" -ErrorAction SilentlyContinue |
  Sort-Object { [version]$_.Directory.Parent.Name } -Descending | Select-Object -First 1
if (-not $makeappx) { throw 'makeappx.exe não encontrado no Windows SDK' }
Write-Host "makeappx: $($makeappx.FullName)"

New-Item -ItemType Directory -Force -Path (Split-Path $Saida) | Out-Null
& $makeappx.FullName pack /o /d $pacote /p $Saida
if ($LASTEXITCODE -ne 0) { throw "makeappx saiu com $LASTEXITCODE" }
Get-Item $Saida | Format-List FullName, Length
