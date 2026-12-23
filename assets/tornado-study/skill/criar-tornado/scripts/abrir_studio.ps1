# Abre o place de teste num Studio próprio e devolve o PID. Só fecha o PID que for passado em -Fechar (um que você mesmo abriu).
# abrir_studio.ps1 -Place C:\...\roblox\Tornado.rbxl [-Fechar 1234] [-SoFechar]
param([Parameter(Mandatory)][string]$Place, [int]$Fechar, [switch]$SoFechar)
$nome = [IO.Path]::GetFileName($Place)
if ($Fechar) {
	$alvo = Get-Process -Id $Fechar -ErrorAction SilentlyContinue
	if ($alvo -and $alvo.MainWindowTitle -notlike "*$nome*") { throw "PID $Fechar nao e o $nome (titulo: $($alvo.MainWindowTitle)). Nada foi fechado." }
	if ($alvo) { Stop-Process -Id $Fechar -Force; Wait-Process -Id $Fechar -Timeout 30 -ErrorAction SilentlyContinue; Start-Sleep 1 }
	Remove-Item "$Place.lock" -ErrorAction SilentlyContinue
}
if ($SoFechar) { return }
$exe = (Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue | Select-Object -First 1).Path
if (-not $exe) { $exe = (Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" | Sort-Object LastWriteTime | Select-Object -Last 1).FullName }
$p = Start-Process -PassThru $exe -ArgumentList '-task', 'EditFile', '-localPlaceFile', "`"$Place`""
$n = 0; do { Start-Sleep 2; $n++; $p.Refresh() } until ($p.MainWindowTitle -like "*$nome*" -or $n -gt 25)
if ($p.MainWindowTitle -notlike "*$nome*") { throw "Studio (PID $($p.Id)) nao abriu $nome em 50 s" }
"PID $($p.Id)"
