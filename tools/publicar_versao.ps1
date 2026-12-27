# Publica uma versão nova no GitHub Releases (o botão "Atualizar" do jogo puxa daqui).
# Uso:  .\tools\publicar_versao.ps1 0.3.1 "o que mudou"
# Faz: troca a versão no project.godot, exporta o .exe, gera SHA256SUMS.txt e cria a Release.
param([Parameter(Mandatory)][string]$Versao, [string]$Notas = "Versão nova")
$ErrorActionPreference = "Stop"
$raiz = Split-Path $PSScriptRoot -Parent
$proj = Join-Path $raiz "poker\project.godot"
$enc = New-Object System.Text.UTF8Encoding($false)
$t = [IO.File]::ReadAllText($proj, $enc) -replace 'config/version="[^"]*"', "config/version=`"$Versao`""
[IO.File]::WriteAllText($proj, $t, $enc)
$pre = Join-Path $raiz "poker\export_presets.cfg"
$t = [IO.File]::ReadAllText($pre, $enc) -replace '(application/(?:file|product)_version)="[^"]*"', "`$1=`"$Versao.0`""
[IO.File]::WriteAllText($pre, $t, $enc)
New-Item -ItemType Directory -Force (Join-Path $raiz "build\novo") | Out-Null
$exe = Join-Path $raiz "build\novo\PorCaria.exe"
& (Join-Path $raiz "Godot_v4.8-stable_win64_console.exe") --headless --path (Join-Path $raiz "poker") --export-release "Windows" $exe.Replace('\', '/')
if (-not (Test-Path $exe)) { throw "o .exe não foi gerado" }
$sha = (Get-FileHash $exe -Algorithm SHA256).Hash.ToLower()
$sums = Join-Path $raiz "build\novo\SHA256SUMS.txt"
[IO.File]::WriteAllText($sums, "$sha  PorCaria.exe`n", $enc)
gh release create "v$Versao" $exe $sums --repo frikkek/poker-godot --title "v$Versao" --notes $Notas
Write-Host "Publicado v$Versao (SHA-256 $sha)"