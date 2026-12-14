# Grava as falas dos bichos com o Piper/Kokoro (vozes livres pt-BR) e converte para poker/assets/vozes/<bicho>/<md5>.ogg.
# O jogo toca esses arquivos (Fala.recorded); quem não tem gravação usa a voz do Windows.
# Precisa de vozes/piper/piper.exe e vozes/modelos/*.onnx, e vozes/kokoro (venv + modelo) para as vozes femininas (fora do git). Rode depois de mudar falas:
#   powershell -ExecutionPolicy Bypass -File ferramentas\gravar_falas.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$enc = New-Object System.Text.UTF8Encoding($false)
$piper = "$root\vozes\piper\piper.exe"
$models = "$root\vozes\modelos"
$out = "$root\vozes\cache"            # WAV gravados (fora do git); o jogo leva OGG em poker\assets\vozes
$dest = "$root\poker\assets\vozes"

# bicho -> modelo, length_scale (o jogo ainda muda o tom com pitch_scale; ver Fala.VOICE)
$voices = @{   # length_scale = 1 / (velocidade final * tom), com o tom do Fala.VOICE_PITCH
	"buldogue"   = @("cadu-medium", 0.72)    # tom 1.20, 15% mais rápido
	"tartaruga"  = @("kokoro:pf_dora", 0.92) # voz feminina (Kokoro); tom 1.10, ritmo de vó
	"guaxinim"   = @("faber-medium", 0.60)   # tom 1.45
	"coruja"     = @("edresson-low", 0.67)   # tom 1.30
	"gata"       = @("kokoro:pf_dora", 0.93) # voz feminina (Kokoro); tom 1.25
	"ziriguidum" = @("cadu-medium", 1.12)    # tom 0.85: normal e grave
	"jonento"    = @("jeff-medium", 1.12)    # tom 0.85: normal e grave
	"jubisco"    = @("edresson-low", 0.67)   # tom 1.30
	"coaxo"      = @("jeff-medium", 0.54)    # tom 1.60
}

# Palavras que a voz lê errado → escrita que soa igual (sem acento estranho, inglês "abrasileirado").
$respell = [ordered]@{
	'\ball[- ]in\b' = 'ól ín'   # (-replace não liga para maiúsculas)
	'\bcheck\b' = 'tchéc'; '\bCall\b' = 'Cól'; '\bRaise\b' = 'Rêiz'; '\bFold\b' = 'Fôld'
	'\bflush\b' = 'flâch'; '\bblefe\b' = 'blêfe'; '\bDJ\b' = 'di djêi'; '\bBPM\b' = 'bê pê eme'
	'\bfedora\b' = 'fedôra'; '\bset\b' = 'séti'; '\bbeat\b' = 'bit'; '\bvibe\b' = 'vaibe'; '\bdrop\b' = 'dróp'
	'\bboy\b' = 'bói'; '\bremix\b' = 'rimics'; '\bjazz\b' = 'djéz'; '\bHit\b' = 'Rit'
	'\bpiá\b' = 'piá'; 'Ixtepô' = 'Ixtepô'; '\bQ\.E\.D\.' = 'como queríamos demonstrar'
	'\*bocejo\*' = 'aaaahhn'; 'FFF+SS+' = 'fssss'; 'Hu-hu' = 'Hú hú'; '\bCroo+ac\b' = 'Cróóac'; '\bCroac\b' = 'Cróac'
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
			$say = $c -replace '([A-Za-zÀ-ú])\1{2,}', '$1$1' -replace 'Zz+', 'zzz'
			foreach ($k in $respell.Keys) { $say = $say -replace $k, $respell[$k] }
			$jobs += (@{ text = $say; output_file = $f } | ConvertTo-Json -Compress)
		}
	}
	# apaga gravações de falas que não existem mais
	Get-ChildItem $dir -Filter *.wav | ? { -not $keep.ContainsKey($_.FullName) } | Remove-Item
	if ($jobs.Count -gt 0) {
		$v = $voices[$id]
		[IO.File]::WriteAllText("$env:TEMP\falas_$id.jsonl", ($jobs -join "`n") + "`n", $enc)
		if ($v[0].StartsWith("kokoro:")) {   # Kokoro: aqui o número é a velocidade (1 = normal)
			$kk = "$root\vozes\kokoro"
			cmd /c "`"$kk\venv\Scripts\python.exe`" -I `"$PSScriptRoot\kokoro_falas.py`" `"$kk`" `"$env:TEMP\falas_$id.jsonl`" $($v[1]) $($v[0].Substring(7)) > nul 2>&1"   # (avisos do onnx vão para o lixo)
		} else {
		# o arquivo vai direto ao Piper (pelo cmd): pelo pipe do PowerShell 5 os acentos viravam "?"
		cmd /c "`"$piper`" --model `"$models\pt_BR-$($v[0]).onnx`" --length_scale $($v[1]) --json-input --quiet < `"$env:TEMP\falas_$id.jsonl`" > nul 2>&1"
		}
	}
	$n = (Get-ChildItem $dir -Filter *.wav).Count
	$total += $n
	"$id : $n falas ($($jobs.Count) novas)"
}
"total: $total"
# WAV → OGG (bem mais leve no .exe)
cmd /c "`"$root\vozes\kokoro\venv\Scripts\python.exe`" -I `"$PSScriptRoot\wav_para_ogg.py`" `"$out`" `"$dest`""
