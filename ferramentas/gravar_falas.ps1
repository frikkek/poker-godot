# Grava as falas dos bichos com o Piper (vozes livres pt-BR) em poker/assets/vozes/<bicho>/<md5>.wav.
# O jogo toca esses arquivos (Fala.recorded); quem não tem gravação usa a voz do Windows.
# Precisa de vozes/piper/piper.exe e vozes/modelos/*.onnx (fora do git). Rode depois de mudar falas:
#   powershell -ExecutionPolicy Bypass -File ferramentas\gravar_falas.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$enc = New-Object System.Text.UTF8Encoding($false)
$piper = "$root\vozes\piper\piper.exe"
$models = "$root\vozes\modelos"
$out = "$root\poker\assets\vozes"

# bicho -> modelo, length_scale (o jogo ainda muda o tom com pitch_scale; ver Fala.VOICE)
$voices = @{   # length_scale = 1 / (velocidade final * tom), com o tom do Fala.VOICE_PITCH
	"buldogue"   = @("cadu-medium", 0.72)    # tom 1.20, 15% mais rápido
	"tartaruga"  = @("jeff-medium", 0.70)    # tom 1.35, um pouco mais devagar (vó)
	"guaxinim"   = @("faber-medium", 0.60)   # tom 1.45
	"coruja"     = @("edresson-low", 0.67)   # tom 1.30
	"gata"       = @("faber-medium", 0.60)   # tom 1.45
	"ziriguidum" = @("cadu-medium", 1.12)    # tom 0.85: normal e grave
	"jonento"    = @("jeff-medium", 1.12)    # tom 0.85: normal e grave
	"jubisco"    = @("edresson-low", 0.67)   # tom 1.30
	"coaxo"      = @("jeff-medium", 0.54)    # tom 1.60
}

function Get-Strings([string]$s) { [regex]::Matches($s, '"((?:[^"\\]|\\.)*)"') | % { [regex]::Unescape($_.Groups[1].Value) } }
function Clean([string]$t) { $t = $t.Trim(); foreach ($c in '*', '_', '~', '"') { $t = $t.Replace($c, "") }; $t }
function Md5([string]$t) { $h = [Security.Cryptography.MD5]::Create().ComputeHash($enc.GetBytes($t)); (($h | % { $_.ToString("x2") }) -join "").Substring(0, 12) }

$chars = [IO.File]::ReadAllText("$root\poker\scripts\characters.gd", $enc)
$npc = [IO.File]::ReadAllText("$root\poker\scripts\lobby_npc.gd", $enc)
# falas comuns a todos: palavrões gerais, tiro sem palavrão, papo e cadeira do salão
$common = @()
foreach ($name in 'SWEAR', 'CLEAN') {
	$m = [regex]::Match($chars, "(?s)const $name := \{(.*?)\n\}")
	$common += [regex]::Matches($m.Groups[1].Value, '\[(.*?)\]') | % { Get-Strings $_.Groups[1].Value }
}
foreach ($name in 'CHAT_LINES', 'SEAT_LINES') {
	$m = [regex]::Match($npc, "(?s)const $name := \[(.*?)\]\n")
	$common += Get-Strings $m.Groups[1].Value
}

$total = 0
foreach ($id in $voices.Keys) {
	$m = [regex]::Match($chars, "(?s)`"id`": `"$id`".*?`"lines`": \{(.*?)\n\t\t\},")
	$mine = [regex]::Matches($m.Groups[1].Value, '\[(.*?)\]') | % { Get-Strings $_.Groups[1].Value }
	$dir = "$out\$id"
	New-Item -ItemType Directory -Force $dir | Out-Null
	$jobs = @()
	$keep = @{}
	foreach ($t in ($mine + $common)) {
		$c = Clean $t
		if ($c -eq "") { continue }
		$f = "$dir\$(Md5 $c).wav"
		$keep[$f] = $true
		if (-not (Test-Path $f)) {
			# o Piper lê melhor sem repetir letras e com "all in" separado
			$say = $c -replace 'ALL-IN', 'ól ín' -replace '([A-Za-zÀ-ú])\1{2,}', '$1$1' -replace 'Zz+', 'zzz'
			$jobs += (@{ text = $say; output_file = $f } | ConvertTo-Json -Compress)
		}
	}
	# apaga gravações de falas que não existem mais
	Get-ChildItem $dir -Filter *.wav | ? { -not $keep.ContainsKey($_.FullName) } | Remove-Item
	if ($jobs.Count -gt 0) {
		$v = $voices[$id]
		[IO.File]::WriteAllText("$env:TEMP\falas_$id.jsonl", ($jobs -join "`n") + "`n", $enc)
		Get-Content "$env:TEMP\falas_$id.jsonl" -Encoding UTF8 | & $piper --model "$models\pt_BR-$($v[0]).onnx" --length_scale $v[1] --json-input --quiet 2>$null | Out-Null
	}
	$n = (Get-ChildItem $dir -Filter *.wav).Count
	$total += $n
	"$id : $n falas ($($jobs.Count) novas)"
}
"total: $total"
