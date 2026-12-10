# Zilder Suporte: abre o programa na máquina Windows do GitHub, confere no log se ele registrou
# no servidor do Zilder e monta as capturas de tela da Microsoft Store (1920x1080, PNG).
#
# Uso: ./zilder/msix/fotos.ps1 -Pasta ./rustdesk -Saida ./fotos
param(
  [Parameter(Mandatory = $true)][string]$Pasta,
  [Parameter(Mandatory = $true)][string]$Saida
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class Janela {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out RECT r, int s);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, int p, IntPtr v, uint f);
  [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
}
'@
[Janela]::SetProcessDPIAware() | Out-Null
New-Item -ItemType Directory -Force -Path $Saida | Out-Null
$Saida = (Resolve-Path $Saida).Path
$exe = Join-Path (Resolve-Path $Pasta).Path 'rustdesk.exe'

# Programa em português do Brasil (a máquina do GitHub está em inglês): opção local "lang" = "pt".
$config = Join-Path $env:APPDATA 'Zilder Suporte\config'
New-Item -ItemType Directory -Force -Path $config | Out-Null
[System.IO.File]::WriteAllText((Join-Path $config 'Zilder Suporte_local.toml'), "[options]`nlang = 'pt'`n", (New-Object System.Text.UTF8Encoding $false))

# Tela maior e escala de 200%, para a captura sair nítida (tentativa: se não der, segue em 100%).
try { Set-DisplayResolution -Width 1920 -Height 1080 -Force -ErrorAction Stop } catch { Write-Host "resolução: $($_.Exception.Message)" }
for ($passo = 4; $passo -ge 1; $passo--) {
  if ([Janela]::SystemParametersInfo(0x9F, $passo, [IntPtr]::Zero, 1)) { Write-Host "escala: passo $passo"; break }
}
Start-Sleep -Seconds 3

$p = Start-Process -FilePath $exe -PassThru
$janela = [IntPtr]::Zero
for ($i = 0; $i -lt 60 -and $janela -eq [IntPtr]::Zero; $i++) {
  Start-Sleep -Seconds 2
  Get-Process | Where-Object { $_.Path -eq $exe -and $_.MainWindowHandle -ne [IntPtr]::Zero } |
    Select-Object -First 1 | ForEach-Object { $janela = $_.MainWindowHandle }
}
if ($janela -eq [IntPtr]::Zero) { throw 'a janela do Zilder Suporte não apareceu' }
Start-Sleep -Seconds 25   # tempo para registrar no servidor e mostrar ID e senha
Write-Host "dpi da janela: $([Janela]::GetDpiForWindow($janela))"
[Janela]::SetForegroundWindow($janela) | Out-Null
Start-Sleep -Seconds 2

# Log: confere o registro no servidor do Zilder (sem imprimir ID nem senha).
$logs = Join-Path $env:APPDATA 'Zilder Suporte\log'
$linhas = Get-ChildItem $logs -Recurse -File -ErrorAction SilentlyContinue | Get-Content -ErrorAction SilentlyContinue
$linhas | Select-String -Pattern 'remoto\.zilder\.com\.br|register|key not confirmed|rendezvous' |
  Select-Object -First 20 | ForEach-Object { ($_.Line -replace '\b\d{9,10}\b', '<id>') }

# Tela inteira (para conferência) e só a janela do programa.
Add-Type -AssemblyName System.Windows.Forms
$area = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$bmpTela = New-Object System.Drawing.Bitmap $area.Width, $area.Height
$g = [System.Drawing.Graphics]::FromImage($bmpTela)
$g.CopyFromScreen($area.Location, [System.Drawing.Point]::Empty, $area.Size)
$g.Dispose()
$bmpTela.Save((Join-Path $Saida 'tela-inteira.png'), [System.Drawing.Imaging.ImageFormat]::Png)

$r = New-Object Janela+RECT
if ([Janela]::DwmGetWindowAttribute($janela, 9, [ref]$r, 16) -ne 0) { [Janela]::GetWindowRect($janela, [ref]$r) | Out-Null }
$largura = $r.Right - $r.Left; $altura = $r.Bottom - $r.Top
Write-Host "janela: ${largura}x${altura} em ($($r.Left),$($r.Top)); tela: $($area.Width)x$($area.Height)"
$app = New-Object System.Drawing.Bitmap $largura, $altura
$g = [System.Drawing.Graphics]::FromImage($app)
$g.CopyFromScreen($r.Left, $r.Top, 0, 0, (New-Object System.Drawing.Size $largura, $altura))
$g.Dispose()
$app.Save((Join-Path $Saida 'janela.png'), [System.Drawing.Imaging.ImageFormat]::Png)

# Capturas da Store: 1920x1080, a janela do programa sobre o fundo da marca, com uma frase.
$verde = [System.Drawing.ColorTranslator]::FromHtml('#0F9D74')
$escuro = [System.Drawing.ColorTranslator]::FromHtml('#0B1220')
$claro = [System.Drawing.ColorTranslator]::FromHtml('#F4F5F7')
function Save-Foto([string]$nome, [string]$titulo, [string]$texto, [System.Drawing.Color]$fundo, [System.Drawing.Color]$cor) {
  $W = 1920; $H = 1080
  $bmp = New-Object System.Drawing.Bitmap $W, $H
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'HighQuality'; $g.InterpolationMode = 'HighQualityBicubic'; $g.TextRenderingHint = 'AntiAliasGridFit'
  $g.Clear($fundo)
  $escala = [Math]::Min(1.0, [Math]::Min(900.0 / $altura, 820.0 / $largura))
  if ($altura * $escala -lt 700) { $escala = [Math]::Min(900.0 / $altura, 820.0 / $largura) }
  $aw = [int]($largura * $escala); $ah = [int]($altura * $escala)
  $ax = 1920 - 160 - $aw; $ay = [int](($H - $ah) / 2)
  $sombra = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(60, 0, 0, 0))
  $g.FillRectangle($sombra, $ax + 10, $ay + 14, $aw, $ah)
  $g.DrawImage($app, $ax, $ay, $aw, $ah)
  $pincel = New-Object System.Drawing.SolidBrush $cor
  $fonteT = New-Object System.Drawing.Font 'Segoe UI Semibold', 64
  $fonteX = New-Object System.Drawing.Font 'Segoe UI', 34
  $caixaT = New-Object System.Drawing.RectangleF 140, 330, ($ax - 220), 260
  $caixaX = New-Object System.Drawing.RectangleF 140, 600, ($ax - 220), 300
  $g.DrawString($titulo, $fonteT, $pincel, $caixaT)
  $g.DrawString($texto, $fonteX, $pincel, $caixaX)
  $g.Dispose()
  $bmp.Save((Join-Path $Saida $nome), [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
}
Save-Foto 'store-1.png' 'Suporte remoto do Zilder' 'Abra o programa e passe o ID e a senha para o técnico do Zilder.' $verde ([System.Drawing.Color]::White)
Save-Foto 'store-2.png' 'Você no controle' 'O técnico só acessa com a senha que aparece na sua tela, e ela muda a cada sessão.' $claro $escuro
Save-Foto 'store-3.png' 'Sem configurar nada' 'Já vem pronto para falar com o suporte do Zilder.' $escuro ([System.Drawing.Color]::White)

Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
Get-Process | Where-Object { $_.Path -eq $exe } | Stop-Process -Force -ErrorAction SilentlyContinue
Get-ChildItem $Saida | Format-Table Name, Length
