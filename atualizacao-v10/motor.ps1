# Rogério Baixador, parte dos downloads: fila, yt-dlp, conversões e erros. Aberto pelo baixador.ps1.
# ---------- ajudantes ----------
function Ultimas($arq, $n) { if (Test-Path $arq) { (Get-Content $arq -Tail $n -Encoding UTF8 -ErrorAction SilentlyContinue) -join "`r`n" } }

# "12", "1:05" e "1:02:30" viram segundos. Vazio = nada; o que não é tempo = -1.
function Segundos($t) {
    $t = $t.Trim().Replace(',', '.')
    if (-not $t) { return }
    if ($t -notmatch '^(\d{1,2}:){0,2}\d{1,5}(\.\d{1,2})?$') { return -1 }
    $s = 0.0; foreach ($p in $t.Split(':')) { $s = $s * 60 + [double]$p }
    $s
}

function Livre($onde = $pasta) { try { (New-Object IO.DriveInfo $onde.Substring(0, 1)).AvailableFreeSpace } catch { 1TB } }   # pasta de rede: não dá pra saber

# Registro pra descobrir o que deu errado: fica só neste PC, sem o endereço completo dos vídeos, e guarda só o final.
$registro = Join-Path $dados "registro.txt"
# Tira o que identifica a pessoa ou o vídeo: pasta do usuário (qualquer caixa, nome curto, \\ do Python), nome de usuário,
# nome de arquivo "título [id]" (o ID refaz o link; nome de arquivo não tem : * ? " < > |), o resto do endereço depois do site e o ID nas linhas "[site] id:".
function Sem-Pessoal($texto) {
    $t = "$texto"
    if ($env:USERPROFILE) { $t = $t -ireplace ([regex]::Escape($env:USERPROFILE) -replace '\\\\', '\\{1,2}'), '~' }
    $t = $t -ireplace '\b[a-z]:\\{1,2}users\\{1,2}[^\\/''"\s]+', '~'
    if ("$env:USERNAME".Length -ge 3) { $t = $t -ireplace "\b$([regex]::Escape($env:USERNAME))\b", '<usuario>' }
    $t -replace '(?<=[\\/])[^\\/:*?"<>|\r\n]*?\[[\w-]+\](?:[^\\/:*?"<>|''\r\n]*?\.[a-z0-9]{2,4}\b(?!\.)|[^\\/:*?"<>|''\r\n]*)', '<arquivo>' -replace '(https?://[^/\s"'']+)[^\s"'']*', '$1/...' -replace '(\[[\w:.+-]+\] )[^\s:]+:', '$1...:'
}
function Registrar($texto) {
    # Corte/gravação da tela: o nome do arquivo da pessoa (e o dos cortes feitos dele) não vai pro registro.
    if ($script:link -and $script:link -notmatch '^https?://') {
        $texto = "$texto".Replace($script:link, "<arquivo local>"); $nome = [IO.Path]::GetFileNameWithoutExtension($script:link)
        if ($nome.Length -ge 3) { $texto = $texto.Replace($nome, "<arquivo local>") }
    }
    try {
        New-Item -ItemType Directory -Force $dados | Out-Null
        if ((Test-Path $registro) -and (Get-Item $registro).Length -gt 200KB) { Set-Content $registro (Get-Content $registro -Tail 300 -Encoding UTF8) -Encoding UTF8 }
        Add-Content $registro "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  v$versao  $((Sem-Pessoal $texto) -replace '\s+', ' ')" -Encoding UTF8
    } catch { }
}
function Relatorio {   # o que o botão "copiar relatório de erro" copia
    $l = @("Rogério Baixador v$versao  |  $([Environment]::OSVersion.VersionString)  |  livre: $([int]((Livre) / 1MB)) MB")
    $l += foreach ($n in "yt-dlp", "ffmpeg", "ffprobe", "node") { "${n}: $(if (-not $prog[$n]) { 'FALTA' } elseif ($n -eq 'yt-dlp') { $v = Versao-Do $prog[$n]; if ($v) { $v } else { 'não respondeu' } } else { 'ok' })" }
    $l += "--- registro"; $l += @(Get-Content $registro -Tail 40 -Encoding UTF8 -ErrorAction SilentlyContinue | ForEach-Object { Sem-Pessoal $_ })   # linhas de versões antigas também
    $l += "--- app";      $l += $Error | Where-Object { $_.InvocationInfo.ScriptLineNumber -and $_.CategoryInfo.Category -ne "ObjectNotFound" } | Select-Object -First 8 | ForEach-Object { "$(Split-Path "$($_.InvocationInfo.ScriptName)" -Leaf) linha $($_.InvocationInfo.ScriptLineNumber): $(Sem-Pessoal $_.Exception.Message)" }
    $l -join "`r`n"
}
# Arquivo estragado não pode ficar com o nome de sempre: o yt-dlp acharia que o vídeo já foi baixado.
# Só vai pra Lixeira o que o app criou nesta tentativa ($script:desde). O que já estava na pasta nunca é apagado:
# ganha "(estragado)" no nome. Na dúvida, renomeia.
function Jogar-Fora($arq) {
    try {
        if ($script:desde -and (Get-Item -LiteralPath $arq).CreationTime -ge $script:desde) {
            Add-Type -AssemblyName Microsoft.VisualBasic
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($arq, "OnlyErrorDialogs", "SendToRecycleBin"); return
        }
        $base = [IO.Path]::Combine([IO.Path]::GetDirectoryName($arq), "$([IO.Path]::GetFileNameWithoutExtension($arq)) (estragado"); $ext = [IO.Path]::GetExtension($arq)
        $novo = "$base)$ext"; $i = 2
        while (Test-Path -LiteralPath $novo) { $novo = "$base $i)$ext"; $i++ }
        [IO.File]::Move($arq, $novo); $novo   # devolve o nome novo: a pessoa precisa saber (projeto do Premiere apontando pra ele)
    } catch { Registrar "não consegui tirar o arquivo estragado: $($_.Exception.Message)" }
}

# Só roda programas com caminho completo e a partir da pasta temporária: um yt-dlp.conf ou um .exe falso
# na pasta dos vídeos nunca é usado.
function Achar($nome) {
    if ($nome -eq "yt-dlp" -and (Test-Motor)) { return "$motor\yt-dlp.exe" }
    if (Test-Path "$bin\$nome.exe") { return "$bin\$nome.exe" }
    (Get-Command "$nome.exe" -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
}
# A cópia do yt-dlp que se atualiza fica na pasta do usuário: só vale se for a mesma que o botão Atualizar deixou lá.
# O Atualizar só grava o .sha256 se a cópia nova responder (ver FimAtualizar): abrir o app não roda o yt-dlp.
function Test-Motor {
    (Test-Path "$motor\yt-dlp.exe") -and (Test-Path "$motor\yt-dlp.sha256") -and
        (Get-FileHash "$motor\yt-dlp.exe").Hash -eq (Get-Content "$motor\yt-dlp.sha256" -TotalCount 1)
}
# Versão de um programa, com prazo (ms): o que não responde a tempo (ou sai com erro) devolve vazio, e a janela não fica presa.
function Versao-Do($exe, $prazo = 5000) {
    $arq = Join-Path $tmp "versao-$([Guid]::NewGuid().ToString('N')).txt"   # um por chamada: o de um programa fechado à força pode ficar preso
    try { $p = Start-Process $exe "--version" -WorkingDirectory $tmp -WindowStyle Hidden -RedirectStandardOutput $arq -PassThru -ErrorAction Stop } catch { return }
    $null = $p.Handle   # sem isso o PowerShell 5.1 perde o ExitCode
    if (-not $p.WaitForExit($prazo)) { taskkill /PID $p.Id /T /F 2>&1 | Out-Null; return }
    if ($p.ExitCode -eq 0) { "$(Get-Content -LiteralPath $arq -TotalCount 1 -Encoding UTF8 -ErrorAction SilentlyContinue)".Trim() }
    Remove-Item -LiteralPath $arq -ErrorAction SilentlyContinue
}
# Programa instalado depois que o Windows ligou (o yt-dlp pelo pip, por exemplo) só entra na lista de quem abriu depois.
# O app aberto pelo atalho herda a lista antiga: lê de novo a que o Windows guarda.
$env:Path = (@($env:Path) + [Environment]::GetEnvironmentVariable("Path", "User") + [Environment]::GetEnvironmentVariable("Path", "Machine")) -join ";"
$prog = @{}
foreach ($p in "yt-dlp", "ffmpeg", "ffprobe", "node") { $prog[$p] = Achar $p }

# Tudo que o app roda entra neste grupo, e o Windows fecha o grupo junto com o app, até se o app travar.
$grupo = [Win.Dwm]::CreateJobObjectW([IntPtr]::Zero, [IntPtr]::Zero)
$tam = if ([IntPtr]::Size -eq 8) { 144 } else { 112 }
$mem = [Runtime.InteropServices.Marshal]::AllocHGlobal($tam)
for ($i = 0; $i -lt $tam; $i += 4) { [Runtime.InteropServices.Marshal]::WriteInt32($mem, $i, $(if ($i -eq 16) { 0x2000 } else { 0 })) }   # 0x2000 = fechar junto
[void][Win.Dwm]::SetInformationJobObject($grupo, 9, $mem, $tam)
[Runtime.InteropServices.Marshal]::FreeHGlobal($mem)
function Prender-Processo($p) { try { [void][Win.Dwm]::AssignProcessToJobObject($grupo, $p.Handle) } catch { } }

function Rodar($exe, $argumentos, [switch]$Solto) {   # Solto = termina mesmo com o app fechado (a atualização, que não pode parar no meio)
    $script:proc = Abrir $exe $argumentos $saida $erros -Solto:$Solto
}
function Abrir($exe, $argumentos, $out, $err, [switch]$Solto) {
    Remove-Item $out, $err -ErrorAction Ignore
    $p = Start-Process $exe -ArgumentList $argumentos -WorkingDirectory $tmp -WindowStyle Hidden `
        -RedirectStandardOutput $out -RedirectStandardError $err -PassThru
    if (-not $p) {   # o Windows não deixou abrir (antivírus, arquivo apagado): segue como um erro comum
        Set-Content $err "ERROR: programa-nao-abriu $(Split-Path "$exe" -Leaf)" -Encoding UTF8
        return [pscustomobject]@{ HasExited = $true; ExitCode = 1; Id = 0 }
    }
    $null = $p.Handle   # sem isso o PowerShell 5.1 perde o ExitCode
    if (-not $Solto) { Prender-Processo $p }
    $p
}

function Sonda($arq, $campos) { (& $prog.ffprobe -v error -select_streams v:0 -show_entries $campos -of default=nw=1:nk=1 "$arq") 2>$null }
function Duracao($arq) { $d = 0.0; [void][double]::TryParse("$((& $prog.ffprobe -v error -show_entries format=duration -of csv=p=0 "$arq") 2>$null)", "Float", [Globalization.CultureInfo]::InvariantCulture, [ref]$d); $d }

function Serve($arq) { (Test-Path -LiteralPath $arq) -and [bool]((& $prog.ffprobe -v error -read_intervals "%+#1" -show_entries packet=codec_type -of csv=p=0 "$arq") 2>$null) }   # tem imagem ou som de verdade

function Resumo($arq) {
    $b   = (Get-Item -LiteralPath $arq).Length
    $mb  = if ($b -lt 1MB) { "{0:N0} KB" -f ($b / 1KB) } else { "{0:N1} MB" -f ($b / 1MB) }
    $v   = @(Sonda $arq "stream=codec_name,width,height")
    # capa de mp3 (mjpeg/png) não conta como vídeo
    $qual = if ($arq -match '\.(jpe?g|png|bmp)$' -and $v.Count -ge 3) { "imagem $($v[1])x$($v[2])" }
            elseif ($v.Count -ge 3 -and $v[0] -notmatch 'mjpeg|png') { "$($v[1])x$($v[2]) $($v[0])" } else { "áudio" }
    $nome = if ($arq.StartsWith("$pasta\")) { $arq.Substring($pasta.Length + 1) } else { Split-Path $arq -Leaf }   # com a pasta do perfil, se tiver
    "OK  $nome`r`n      $mb  |  $qual"
}

# Traduz o erro do yt-dlp pro motivo em português.
function Motivo($err) {
    $linhaErro = (($err -split "`n") | Where-Object { $_ -match 'ERROR' }) -join " "
    if (-not $linhaErro) { $linhaErro = $err }
    $insta = $script:link -match '^https?://([\w-]+\.)*instagram\.com/'
    if ($insta -and $script:link -match 'instagram\.com/[\w.]+/saved(/|$)') { return "Link da página de salvos não dá pra colar no app. Abre seus salvos no navegador e clica em `"Baixar salvos`" na extensão." }
    if ($insta -and $linhaErro -match 'HTTP Error 429|rate.?limit|Please wait a few minutes|too many requests') { return "O Instagram travou por um tempo (muitos pedidos seguidos). Espera uns minutos e clica em BAIXAR de novo: ele tenta só os que faltaram." + $(if (-not (Test-Path -LiteralPath $sessaoInsta)) { " Mandando pela extensão com o Instagram logado, isso acontece bem menos." }) }   # 429: no teste, passou em 1 a 2 minutos
    if ($script:daExtensao[$script:link] -eq "loja" -and $linhaErro -match 'youtube|Unsupported URL|No suitable') { return "Não achei vídeo que a extensão possa baixar aqui. Vídeo do YouTube não vale." }
    if ($script:corte -and $linhaErro -match 'ffmpeg exited') { return "Não consegui pegar esse pedaço. Confere se o vídeo vai até esse tempo." }
    switch -regex ($linhaErro) {
        'rede-da-casa'                          { return "Esse link leva pra dentro da sua rede, e não pra um vídeo. Não baixei." }
        'programa-nao-abriu'                    { return "O Windows não deixou abrir uma parte do app. Confere se o antivírus bloqueou, ou instala o Rogério Baixador de novo." }
        'Sign in to confirm'                    {
            # Versão velha também causa isso. Se já é recente, só esperando.
            $dia = [datetime]::MinValue
            if ("$(Versao-Do $prog.'yt-dlp')" -match '^\d{4}\.\d\d\.\d\d') { $dia = [datetime]::ParseExact($Matches[0], "yyyy.MM.dd", [Globalization.CultureInfo]::InvariantCulture) }
            if ($dia -lt (Get-Date).AddDays(-14)) { return "O YouTube bloqueou, e o baixador está desatualizado. Clique em Atualizar." }
            return "O YouTube bloqueou este PC por um tempo. Costuma passar sozinho em algumas horas. Tentar toda hora pode fazer demorar mais."
        }
        'Giving up after|more expected|IncompleteRead|Connection (reset|aborted|broken)|WinError 100(53|54|60)' { return "A conexão caiu no meio. Clica em BAIXAR de novo: ele continua de onde parou." }
        'Private video|video is private|is private' { return "Vídeo privado: não dá pra baixar." }
        'login required|log ?in|requires authentication|use --cookies|empty media response|not available.*login' {
            if ($insta -and (Test-Path -LiteralPath (Join-Path $dados "instagram.sessao"))) { return "O Instagram não aceitou seu login (pode ter vencido). Abre o Instagram no navegador, confere se está logado e manda de novo pela extensão." }
            if ($insta) { return "Esse post do Instagram só abre com login. Abre o Instagram logado no navegador e manda pela extensão: ela passa o seu login pro app." }
            return "Esse só abre com login no site: não dá pra baixar."
        }
        'No video could be found'               { return "Esse link não tem vídeo." }
        'No video formats found|There is no video in this post' { if ($script:link -match 'instagram\.com/') { return "Esse post só tem foto. Pra baixar a foto, escolhe o formato MP4 (vídeo e foto)." } }
        'audio codec'                           { return "Esse link não tem som." }
        'Unsupported URL|not a valid URL|HTTP Error 404|404: Not Found' { return "Link inválido ou não existe mais." }
        'unavailable|has been removed|no longer available|copyright' { return "Vídeo indisponível ou removido." }
        'No space left|Errno 28'                { return "Acabou o espaço no disco. Libera espaço e clica em BAIXAR de novo." }
        'Permission denied|Errno 13'            { return "Não consegui salvar na pasta dos vídeos: ela está protegida. Libera a pasta e clica em BAIXAR de novo." }
        'Failed to resolve|getaddrinfo|timed out|Unable to download webpage' { return "Não consegui abrir o site: link errado ou sem internet." }
        'Requested format is not available' {
            if ($err -match 'challenge') { return "O baixador está desatualizado pro YouTube. Clique em Atualizar." }
            return "Esse vídeo não tem essa qualidade. Tente outra."
        }
        'Unable to extract|nsig|Signature extraction|challenge' { return "O baixador está desatualizado pra esse site. Clique em Atualizar." }
    }
    $ult = ($linhaErro -split "ERROR:")[-1].Trim()
    if ($ult) { "Erro: $ult" } else { "Erro desconhecido." }
}

function Anotar($linha) { [void]$script:resultado.Add($linha) }
function Falhou($motivo) { Registrar "$($script:link): $motivo <<< $(Ultimas $erros 2)"; Anotar "ERRO  $($script:link)`r`n      $motivo"; if ($script:falhas -notcontains $script:link) { [void]$script:falhas.Add($script:link) } }

# Mesmo conteúdo? Tamanho igual já foi conferido. Arquivo grande compara só o começo e o fim (1 MB cada), pra não ler
# GBs na thread da janela. shortcut: dois arquivos > 64 MB de mesmo tamanho, começo e fim iguais mas meio diferente, contam
# como iguais (o novo é descartado, o que já estava fica); trocar por hash em segundo plano se isso aparecer.
function Mesmo-Conteudo($a, $b) {
    if ((Get-Item -LiteralPath $a).Length -le 64MB) { return (Get-FileHash -LiteralPath $a).Hash -eq (Get-FileHash -LiteralPath $b).Hash }
    (Pontas $a) -eq (Pontas $b)
}
function Pontas($arq) {
    $f = [IO.File]::OpenRead($arq)
    try { $buf = New-Object byte[] 2MB; [void]$f.Read($buf, 0, 1MB); [void]$f.Seek(-1MB, "End"); [void]$f.Read($buf, 1MB, 1MB); [Convert]::ToBase64String([Security.Cryptography.SHA256]::Create().ComputeHash($buf)) }
    finally { $f.Dispose() }
}
# Leva um arquivo pronto da pasta temporária pra pasta dos vídeos, sem nunca sobrescrever.
# Igual ao que já está lá = já tinha sido baixado. Vazio ou que não abre = falhou.
$midia = '\.(mp4|mkv|webm|mov|m4v|jpe?g|png|bmp|webp|gif|mp3|wav|m4a|opus|ogg)$'
# Pasta do perfil: com um tipo só (só vídeo ou só imagem), fica tudo direto nela. Quando chega um tipo diferente (agora ou
# outro dia), separa: cria Vídeos/Imagens/Áudios e muda pra elas o que estava solto. Arquivo em uso (aberto no Premiere,
# por exemplo) não é mudado: fica onde está. Depois de separada, a pasta continua separada.
function Pasta-Final($base, $nome) {
    $tipo = Pasta-Do-Tipo $nome
    if (-not (Test-Path -LiteralPath $base)) { return $base }
    if (Get-ChildItem -LiteralPath $base -Directory | Where-Object { $_.Name -in "Vídeos", "Imagens", "Áudios" }) { return Join-Path $base $tipo }
    $soltos = @(Get-ChildItem -LiteralPath $base -File | Where-Object { $_.Name -match $midia })
    if (-not ($soltos | Where-Object { (Pasta-Do-Tipo $_.Name) -ne $tipo })) { return $base }
    foreach ($f in $soltos) {
        $d = Join-Path $base (Pasta-Do-Tipo $f.Name)
        try { [void][IO.Directory]::CreateDirectory($d); [IO.File]::Move($f.FullName, (Join-Path $d $f.Name)) } catch { Registrar "não mudei um arquivo pra subpasta do perfil: $($_.Exception.Message)" }
    }
    Join-Path $base $tipo
}
function Pasta-Do-Tipo($nome) {
    switch -regex ([IO.Path]::GetExtension($nome)) { '^\.(jpe?g|png|bmp|webp|gif)$' { "Imagens" } '^\.(mp3|wav|m4a|opus|ogg)$' { "Áudios" } default { "Vídeos" } }
}
# $sub = pasta do perfil (Separar por perfil), dentro da pasta dos vídeos.
function Entregar($arq, $nome = [IO.Path]::GetFileName($arq), $sub) {
    if (-not (Serve $arq)) { Falhou "Um dos arquivos saiu incompleto, então não salvei."; return }
    # Pasta do perfil (e do pack): uma pasta por tipo só quando o perfil tem tipos misturados (Pasta-Final). Sem perfil, fica solto.
    $destino = if ($sub) { Pasta-Final (Join-Path $pasta $sub) $nome } else { $pasta }
    # Outra janela do app pode salvar o mesmo nome entre a conferência e a mudança: aí confere de novo (até 5 vezes).
    for ($tenta = 1; ; $tenta++) {
        $fim = Join-Path $destino $nome; $i = 2
        while (Test-Path -LiteralPath $fim) {
            if ((Get-Item -LiteralPath $fim).Length -eq (Get-Item -LiteralPath $arq).Length -and (Mesmo-Conteudo $fim $arq)) { Remove-Item -LiteralPath $arq; Anotar (Resumo $fim); return $fim }
            $fim = Join-Path $destino "$([IO.Path]::GetFileNameWithoutExtension($nome)) ($i)$([IO.Path]::GetExtension($nome))"; $i++
        }
        try { [void][IO.Directory]::CreateDirectory($destino); [IO.File]::Move($arq, $fim); break } catch {
            if ($tenta -lt 5 -and (Test-Path -LiteralPath $fim) -and (Test-Path -LiteralPath $arq)) { continue }
            Registrar "não salvei: $($_.Exception.Message)"
            Guardar
            Falhou "Não consegui salvar na pasta dos vídeos. Confere se o disco está cheio ou protegido, e clica em BAIXAR de novo."
            return
        }
    }
    Anotar (Resumo $fim)
    $fim
}

# ---------- fila: até dois links baixando juntos (o próximo adianta enquanto este baixa ou converte); conversões uma por vez ----------
$limite = 20          # teto de vídeos por link colado no app (a pessoa escolhe 5, 10 ou 20)
$limiteExtensao = 5   # vídeos por clique na extensão
$script:quantos = $limite
$script:daExtensao = @{}   # links que vieram da extensão. "loja" = YouTube não vale, nem apertando BAIXAR de novo
$script:inicio = @{}       # link com muitos vídeos: de onde continuar

function Comum {   # o que todo yt-dlp do app usa
    @("--ignore-config", "--no-plugin-dirs", "--ffmpeg-location", "`"$(Split-Path $prog.ffmpeg)`"", "--js-runtimes", "`"node:$($prog.node)`"",
      "--encoding", "utf-8", "--newline", "--no-playlist")
}
# As duas últimas opções são do Pinterest: som separado que não é m4a, e vídeo sem som.
$mp4 = @("-f", '"bv*[vcodec^=avc1]+ba[ext=m4a]/b[ext=mp4]/b/bv*[vcodec^=avc1]+ba/bv*[vcodec^=avc1]"', "--merge-output-format", "mp4")
# MP4 com qualidade escolhida: a maior resolução até o limite vem primeiro; H.264 e som AAC só desempatam. O Instagram
# só tem 1080p em VP9 (H.264 para em 720p): baixa o 1080p e o app converte pra H.264 na placa (ver Converter).
# "proto" antes do codec: o X dá o mesmo 1080p em arquivo inteiro (~10 Mbps, sem o codec escrito) e em HLS (~1,5 Mbps).
$mp4Melhor = @("-f", '"bv*+ba/b/bv*"', "--merge-output-format", "mp4")

# Pack e "vários desta página" da extensão ($pacote = $true): sempre uma pasta por perfil, mesmo com a caixinha desligada.
# Baixar do Vídeo + ($pacote = $false): solto na pasta dos vídeos, mesmo com a caixinha ligada. $null: vale a caixinha.
# Cada pack tem a sua pasta com data e hora: "Pack 2026-12-10 15h32"\@perfil\Vídeos e Imagens ($pacote = esse nome).
# Ano primeiro: em ordem de nome, os packs ficam em ordem de data.
function Nome-Pacote { "Pack $(Get-Date -Format 'yyyy-MM-dd HH')h$(Get-Date -Format 'mm')" }
function Sub($perfil) { if ($script:j.pack) { (@($script:j.pack, $perfil) | Where-Object { $_ }) -join '\' } else { $perfil } }

function Enfileirar($links, $fmt, $qual, $corte, $json, $pacote) {
    foreach ($l in $links) {
        $novo = "$l|$fmt|$qual|$corte"
        if ($script:naFila.Contains($novo)) { continue }   # o mesmo vídeo, pedido duas vezes
        [void]$script:naFila.Add($novo); [void]$script:pedidos.Add($l)
        $script:fila.Enqueue(@{ link = $l; fmt = $fmt; qual = $qual; corte = $corte; json = $json; pacote = $pacote }); $script:total++
    }
}
$script:guardados = New-Object Collections.ArrayList
function Guardar {   # não deu pra salvar na pasta dos vídeos: o que já foi baixado fica nos temporários, e BAIXAR de novo só precisa salvar
    Get-ChildItem -LiteralPath $script:j.dir -File | Where-Object { $_.Extension -notin ".log", ".txt", ".cookies" } | ForEach-Object { [void]$script:guardados.Add($_.FullName) }
}
# Terminou um link: a pasta dele sai. Se ele caiu, o pedaço já baixado fica, pra continuar dele no BAIXAR de novo.
function Fechar-Link {
    $j = $script:j
    if (-not $j -or -not $j.dir -or -not (Test-Path -LiteralPath $j.dir)) { return }
    $guarda = $script:falhas -contains $j.link
    Apagar-Sessao $j.dir
    Get-ChildItem -LiteralPath $j.dir -File | Where-Object { $_.Extension -notin ".log", ".txt" -and $script:guardados -notcontains $_.FullName -and -not ($guarda -and $_.Name -match '\.(part|ytdl)|\.f[\w-]+\.\w+$') } | Remove-Item -ErrorAction SilentlyContinue
}
function Limpar-Restos([switch]$Tudo) {   # sem Tudo: o que é de link que caiu fica
    if ($Tudo) { $script:guardados.Clear() }
    Get-ChildItem -LiteralPath $tmp -File | Where-Object { $_.Name -like "convertido.*" } | Remove-Item -ErrorAction SilentlyContinue
    if ($Tudo) { Get-ChildItem -LiteralPath $tmp -Directory -Filter "l-*" | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }
}
function Logs-Padrao { $script:saida = Join-Path $tmp "saida.log"; $script:erros = Join-Path $tmp "erros.log"; $script:feitos = Join-Path $tmp "feitos.txt" }

function Codigo($texto) { $h = [Security.Cryptography.SHA256]::Create(); -join ($h.ComputeHash([Text.Encoding]::UTF8.GetBytes($texto))[0..2] | ForEach-Object { $_.ToString("x2") }) }

# Vídeo que veio da extensão sai pelo filtro.js: uma página não consegue levar o app pra dentro da rede da casa. Devolve a porta.
# ---------- login do Instagram ----------
# A extensão passa os cookies do instagram.com pra ponte, que guarda em instagram.sessao criptografado pelo Windows (DPAPI:
# só esta conta deste PC abre). Aqui ele é aberto só na hora de baixar um link do Instagram, numa cópia na pasta desse link,
# que é apagada assim que o yt-dlp termina. O yt-dlp só manda cookie pro domínio dele (instagram.com), nunca pra outro site.
# A sessão nunca vai pro registro nem pro relatório de erro.
$sessaoInsta = Join-Path $dados "instagram.sessao"
$sessaoSal = [Text.Encoding]::UTF8.GetBytes("RogerioBaixador-instagram")
function Sessao-Instagram($dir) {
    if (-not (Test-Path -LiteralPath $sessaoInsta)) { return }
    try {
        Add-Type -AssemblyName System.Security
        $texto = [Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($sessaoInsta), $sessaoSal, "CurrentUser")
        $cj = Join-Path $dir "sessao.cookies"
        [IO.File]::WriteAllBytes($cj, $texto)
        $cj
    } catch { Registrar "não consegui abrir o login do Instagram guardado ($($_.Exception.GetType().Name))" }
}
function Apagar-Sessao($dir) { if ($dir) { Remove-Item -LiteralPath (Join-Path $dir "sessao.cookies") -Force -ErrorAction Ignore } }

function Filtro {
    $arq = "$tmp\filtro.txt"
    if (-not $script:filtro -or $script:filtro.HasExited) {
        Remove-Item -LiteralPath $arq -ErrorAction SilentlyContinue
        $script:filtro = Start-Process $prog.node "`"$PSScriptRoot\filtro.js`" `"$arq`"" -WindowStyle Hidden -WorkingDirectory $env:SystemRoot -PassThru
        if ($script:filtro) { Prender-Processo $script:filtro }
        for ($i = 0; $i -lt 50 -and -not (Get-Content -LiteralPath $arq -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 100 }
    }
    Get-Content -LiteralPath $arq -ErrorAction SilentlyContinue
}

# Monta o pedido de um link sem mexer no link que está sendo trabalhado agora: assim o próximo já pode ir baixando.
# Cada link tem a sua pasta (sempre a mesma pro mesmo pedido: BAIXAR de novo continua o pedaço).
function Preparar($item) {
    $j = @{ link = $item.link; fmt = $item.fmt; qual = $item.qual; corte = $item.corte; json = $item.json; perfil = $(if ($null -ne $item.pacote) { [bool]$item.pacote } else { $script:perfil }); caixinha = $null -eq $item.pacote; pack = $(if ($item.pacote -is [string]) { $item.pacote })
            dir = Join-Path $tmp "l-$(Codigo "$($item.link)|$($item.fmt)|$($item.qual)|$($item.corte)")" }
    $j.saida = "$($j.dir)\saida.log"; $j.erros = "$($j.dir)\erros.log"; $j.feitos = "$($j.dir)\feitos.txt"; $j.perfis = "$($j.dir)\perfis.txt"; $j.imagens = "$($j.dir)\imagens.txt"
    New-Item -ItemType Directory -Force $j.dir | Out-Null
    Remove-Item $j.feitos, $j.perfis, $j.imagens -ErrorAction Ignore   # Ignore: arquivo que não existe não vai pro relatório de erro
    if ((Livre) -lt 1GB) { $j.erro = "Menos de 1 GB livre no disco."; return $j }
    if ($j.link -notmatch '^https?://') { $j.local = $true; return $j }   # vídeo que já está no PC (tela de Corte)

    $ext = [bool]$script:daExtensao[$j.link]
    if ($ext) {   # link da extensão sai pelo filtro (vídeo e imagem)
        $j.porta = Filtro
        if (-not $j.porta) { $j.erro = "O Windows não deixou abrir uma parte do app. Confere se o antivírus bloqueou, ou instala o Rogério Baixador de novo."; return $j }
    }
    if (Eh-Imagem $j.link) { return (Preparar-Imagem $j) }
    $j.de = [math]::Max(1, [int]$script:inicio[$j.link])
    # post do Instagram (carrossel) vem inteiro: o Instagram deixa no máximo 20 por post
    $j.ate = $j.de + $(if ($j.link -match '^https?://([\w-]+\.)*instagram\.com/(?:[\w.]+/)?(?:p|reels?|tv)/') { 20 } elseif ($ext) { $limiteExtensao } else { $script:quantos }) - 1
    # Com conversão pela frente, o download fica na pasta temporária: só o resultado pronto vai pra pasta dos vídeos.
    # Pedaço: site de vídeo longo baixa só o pedaço. Nos outros baixa inteiro e corta aqui, porque o ffmpeg
    # perde o som quando pula pro meio de um vídeo do Pinterest.
    $secao = $j.corte -and $j.link -match '^https?://([\w-]+\.)*(youtu\.be|youtube\.com|twitch\.tv)/'
    $j.cortar = $j.corte -and -not $secao
    # Tudo passa pela pasta temporária (mesmo disco: mudar de lugar é instantâneo) e pela conferência: só vai pra pasta
    # dos vídeos o que o Premiere abre (H.264 com som AAC/MP3); o resto é convertido.
    $j.direto = $false
    $onde = if ($j.direto) { $pasta } else { $j.dir }
    # Qualidade no nome: sem isso, pedir 480p de um vídeo já baixado em 1080p não baixaria nada.
    $sufixo = if ($j.fmt -eq 0) { ("", "", " 720p", " 480p")[$j.qual] } elseif ($j.fmt -eq 3) { (" alta", "", " leve", " discord")[$j.qual] }
    if ($j.corte) { $sufixo += " $($j.corte)s" }
    $filtro = if ($j.fmt -eq 3 -and -not $j.corte) { "!is_live & duration<=?30" } else { "!is_live" }
    $a = (Comum) + @("-I", "$($j.de):$($j.ate)", "--match-filters", "`"$filtro`"",
           "-P", "`"home:$onde`"", "-P", "`"temp:$($j.dir)`"", "-o", "`"%(title).80s [%(id)s]%(avulso& $(Codigo $j.link)|)s$sufixo.%(ext)s`"",
           "--parse-metadata", '"%(extractor)s:^(?P<avulso>[gG]eneric|[hH][tT][mM][lL]5)"',   # site sem número de vídeo: o código do link separa dois "video.mp4"
           "--print-to-file", "`"after_move:%(playlist_count|1)s|%(id)s|%(url)j|%(filepath)s`"", "`"$($j.feitos)`"")
    # pre_process: roda pra todo item, até foto (que não tem after_move)
    if ($j.perfil) { $a += @("--print-to-file", "`"pre_process:%(.{id,extractor_key,uploader,uploader_id,channel})j`"", "`"$($j.perfis)`"") }
    # Foto e carrossel do Instagram: o post de foto não tem vídeo, mas a "capa" que o yt-dlp acha é a própria foto, em tamanho cheio.
    # Só no MP4 e só no Instagram (testado sem login). A foto fica na pasta temporária e o Imagens leva ela com o nome certo;
    # a capa de item que tem vídeo ganha "_v_" e some no fim. Foto = sem formato e sem duração ("formats.0.format_id,duration"):
    # foto vem com formats = [] (o "&" do yt-dlp trata lista vazia como preenchida), e vídeo que veio sem formato ainda tem duração.
    # Todos os tamanhos (--write-all-thumbnails): a ordem da lista do Instagram muda de post pra post (às vezes a original
    # vem primeiro e a prévia de 640 px por último), então o Imagens fica com o MAIOR arquivo, que é a original.
    # Foto (JPG): o mesmo, sem baixar vídeo nenhum (--skip-download): só as fotos do post.
    if ($j.fmt -eq 4) { $a += "--skip-download" }
    if ($j.fmt -in 0, 4 -and $j.link -match '^https?://([\w-]+\.)*instagram\.com/') {
        $a += @("--ignore-no-formats-error", "--write-all-thumbnails", "-P", "`"thumbnail:$($j.dir)`"",
                "-o", "`"thumbnail:%(formats.0.format_id,duration&_v_|)s%(id)s.%(ext)s`"",
                "--print-to-file", "`"before_dl:%(playlist_count|1)s|%(formats.0.format_id,duration&V|I)s|%(id)s|%(channel,uploader_id|foto)s|%(thumbnails.-1.filepath)s`"", "`"$($j.imagens)`"")
    }
    # Instagram: com o seu login (se a extensão já passou), vem foto original e vídeo em 1080p, e abrem os posts que pedem login.
    # Uma pausa curta entre os pedidos, pro Instagram não achar que é robô.
    if ($j.link -match '^https?://([\w-]+\.)*instagram\.com/') {
        $cj = Sessao-Instagram $j.dir
        if ($cj) { $a += @("--cookies", "`"$cj`"", "--sleep-requests", "1") }
    }
    if ($ext) { $a += @("--proxy", "http://127.0.0.1:$($j.porta)", "--max-filesize", "20G") }   # 20G: um clique não enche o disco (só vale quando o site diz o tamanho)
    if ($script:daExtensao[$j.link] -eq "loja") { $a += @("--use-extractors", '"default,-youtube.*"') }
    switch ($j.fmt) {
        0 {
            if ($j.qual -eq 0) { $a += @("-f", '"bv*+ba/b/bv*"', "--merge-output-format", "mkv") }
            # res = o lado menor: assim 1080p vale também pra vídeo em pé
            else { $a += $mp4Melhor + @("-S", "res:$((0, 1080, 720, 480)[$j.qual]),proto,vcodec:h264,acodec:aac") }
        }
        1 { $a += @("-f", "ba/b", "-x", "--audio-format", "mp3", "--audio-quality", "0") }
        2 { $a += @("-f", "ba/b", "-x", "--audio-format", "wav") }
        3 { $a += $mp4 + @("-S", "res~$((720, 480, 480, 480)[$j.qual]),vcodec:h264") }
    }
    if ($secao) {
        $a += @("--download-sections", "*$($j.corte)")
        # Corte exato obriga a regravar o pedaço: com qualidade alta, pra não perder nada visível.
        $a += @("--force-keyframes-at-cuts", "--downloader-args", "`"ffmpeg_o:$(if ($j.fmt -in 0, 3) { '-crf 17 ' })-b:a 320k`"")
    }
    if ($script:total -gt 1) { $a += @("--sleep-interval", "3") }   # vários links: um respiro entre eles, pro site não bloquear
    $a += if ($j.json) { @("--load-info-json", "`"$($j.json)`"") } else { "`"$($j.link)`"" }
    $j.desde = Get-Date   # o que for criado daqui pra frente é desta tentativa (ver Jogar-Fora)
    $j.proc = Abrir $prog.'yt-dlp' $a $j.saida $j.erros
    $j
}

# O próximo da fila já começa a baixar (no máximo dois downloads juntos). Arquivo do PC não adianta: é só corte.
function Adiantar {
    if ($script:pre -or $script:fila.Count -eq 0 -or $script:fila.Peek().link -notmatch '^https?://') { return }
    $script:pre = Preparar $script:fila.Dequeue()
}

function Proximo {
    if ($script:comecou) { Fechar-Link }
    $script:comecou = $true
    $j = $script:pre; $script:pre = $null
    if (-not $j) {
        if ($script:fila.Count -eq 0) { Terminar; return }
        $j = Preparar $script:fila.Dequeue()
    }
    $script:j = $j
    $script:link = $j.link; $script:Formato = $j.fmt; $script:Qualidade = $j.qual; $script:corte = $j.corte; $script:json = $j.json
    $script:numero++; $script:prefixo = "Link $($script:numero) de $($script:total)"
    $script:saida = $j.saida; $script:erros = $j.erros; $script:feitos = $j.feitos   # as conversões deste link também escrevem aqui
    if ($j.erro) { Falhou $j.erro; Proximo; return }
    if ($j.local) {   # vídeo que já está no PC (tela de Corte): vai direto pro corte
        $script:cortar = $true; $script:direto = $false
        $script:trabalhos = New-Object Collections.Queue
        $script:trabalhos.Enqueue(@{ tipo = ("mp4", "mp3", "wav", "gif")[$script:Formato]; arq = $script:link; sufixo = " $($script:corte)s" })
        ProximoTrabalho; return
    }
    $script:de = $j.de; $script:ate = $j.ate; $script:cortar = $j.cortar; $script:direto = $j.direto; $script:desde = $j.desde; $script:proc = $j.proc
    $script:etapa = if ($j.imagem) { "imagem" } else { "baixar" }
    Barra 0
    $status.Text = "> $($script:prefixo): $(if ($j.imagem) { 'baixando a imagem...' } else { 'começando...' })"
    Adiantar
}

# Separar por perfil: o nome da pasta de cada arquivo. O @ de cada site está num campo diferente.
function Pastas-Perfil {
    $m = @{}
    foreach ($l in @(Get-Content -LiteralPath $script:j.perfis -Encoding UTF8 -ErrorAction SilentlyContinue)) {
        $p = try { $l | ConvertFrom-Json } catch { continue }
        $m["$($p.id)"] = Nome-Perfil $p
    }
    $m
}
function Nome-Perfil($p) {
    $arroba = $p.extractor_key -match '^(Instagram|TikTok|Twitter)'
    $n = switch -regex ($p.extractor_key) {
        '^Instagram'         { $p.channel, $p.uploader }
        '^TikTok'            { $p.uploader, $p.channel }
        '^(Youtube|Twitter)' { $p.uploader_id, $p.uploader }
        default              { $p.uploader, $p.channel, $p.uploader_id }
    }
    $n = "$(@($n | Where-Object { "$_".Trim() })[0])"
    # nome que vem do site vira nome de pasta: sem barra nem caractere proibido, sem ponto ou espaço nas pontas (".." não sobe de pasta)
    $n = ($n -replace '[\\/:*?"<>|\x00-\x1f]', '_').Trim(' .')
    if ($n.Length -gt 60) { $n = $n.Substring(0, 60).Trim(' .') }
    if (-not $n) { return }   # site sem perfil (link direto): fica solto na pasta dos vídeos
    if ($n -match '^(CON|PRN|AUX|NUL|COM\d|LPT\d)(\..*)?$') { $n = "_$n" }   # "aux.dev" também não pode
    if ($arroba -and $n -notmatch '^@') { $n = "@$n" }
    $n
}

# Fotos do Instagram que o yt-dlp salvou (ver Preparar): linhas "total|I|id|dono|arquivo". "V" = capa de vídeo, não entra.
# Nome na pasta: "Foto de <dono> [id].jpg" (o título que o yt-dlp dá pra foto é "Video by ...").
function Imagens {
    $todas = @(Get-ChildItem -LiteralPath $script:j.dir -File | Where-Object { $_.Name -notlike "_v_*" -and $_.Name -match '\.\d+\.(jpe?g|png|webp|avif|heic)$' })
    foreach ($l in @(Get-Content -LiteralPath $script:j.imagens -Encoding UTF8 -ErrorAction Ignore)) {
        $c = $l.Split('|')
        if ($c.Count -lt 5 -or $c[1] -ne 'I') { continue }
        $id = $c[2] -replace '[^\w-]', ''; $dono = ($c[3..($c.Count - 2)] -join '|') -replace '[^\w.-]', '_'
        if (-not $id) { continue }
        # os tamanhos desta foto: "<id>.<n>.ext" (Foto JPG) ou "<título> [<id>].<n>.ext" (MP4). Vale a de MAIS PIXELS, não a de
        # mais bytes: o Instagram também manda recortes quadrados (1080x1080) que pesam mais que a foto inteira (1080x1350).
        # Só os 5 maiores arquivos são medidos (a original sempre está entre eles; medir os 14 deixaria a janela lenta).
        $f = $todas | Where-Object { $_.Name.StartsWith("$id.") -or $_.Name.Contains("[$id]") } | Sort-Object Length -Descending | Select-Object -First 5 |
             Sort-Object @{ e = { $w, $h = @(Sonda $_.FullName "stream=width,height"); [long]$w * [long]$h }; Descending = $true }, @{ e = { $_.Length }; Descending = $true } |
             Select-Object -First 1
        if (-not $f) { continue }
        $p = $f.FullName
        if ($f.Extension -notmatch '^\.(jpe?g|png)$') {   # webp/avif/heic: o Premiere não abre. JPG na qualidade máxima.
            $jpg = Join-Path $script:j.dir "foto-$id.jpg"
            & $prog.ffmpeg -v error -y -i "$p" -frames:v 1 -q:v 1 "$jpg" 2>$null
            if (-not (Test-Path -LiteralPath $jpg)) { continue }
            $p = $jpg
        }
        @{ arq = $p; id = $id; total = $c[0]; nome = "Foto de $dono [$id]$([IO.Path]::GetExtension($p))" }
    }
}

# Formato Foto (JPG) com qualidade menor que Original: diminui o lado maior até o limite (nunca aumenta) e salva em JPG
# de alta qualidade, com o tamanho no nome (" 1080px"), pra não trombar com a original. Nos outros formatos, nada muda.
function Reduzir($arq, $nome) {
    if ($script:Formato -ne 4 -or $script:Qualidade -lt 1) { return @{ arq = $arq; nome = $nome } }
    $max = (0, 2048, 1080, 720)[$script:Qualidade]
    $novo = "$([IO.Path]::GetFileNameWithoutExtension($nome)) ${max}px.jpg"
    $saida = Join-Path ([IO.Path]::GetDirectoryName($arq)) "reduzida.jpg"
    & $prog.ffmpeg -v error -y -i "$arq" -frames:v 1 -vf "scale='if(gte(iw,ih),min($max,iw),-2)':'if(gte(iw,ih),-2,min($max,ih))'" -q:v 2 "$saida" 2>$null
    if (Test-Path -LiteralPath $saida) { Remove-Item -LiteralPath $arq -ErrorAction Ignore; @{ arq = $saida; nome = $novo } } else { @{ arq = $arq; nome = $nome } }
}

# ---------- imagem direta (botão direito numa imagem, ou link colado de imagem): baixa com o curl do Windows ----------
# Servidor de imagem conhecido, ou endereço que termina em extensão de imagem. Vídeo desses servidores fica com o yt-dlp.
function Eh-Imagem($link) {
    $u = [Uri]$link
    if ($u.AbsolutePath -match '\.(mp4|m4v|webm|mov|mkv|m3u8|mpd|gifv)$') { return $false }
    $u.AbsolutePath -match '\.(jpe?g|png|webp|gif|avif|bmp)$' -or
        $u.DnsSafeHost -match '(^|\.)(pbs\.twimg\.com|i\.pinimg\.com|cdninstagram\.com|fbcdn\.net|i\.redd\.it|preview\.redd\.it|i\.imgur\.com|media\.discordapp\.net|cdn\.discordapp\.com|lh\d\.googleusercontent\.com)$'
}
# Tamanho original quando o site deixa escolher (X e Pinterest mostram uma versão menor na página).
# Devolve a ordem de tentativa: o original e, se ele não existir, os maiores que vierem antes do link da página.
function Tentativas($link) {
    $l = @(Melhor-Imagem $link)
    if ($link -match '^https://i\.pinimg\.com/\d+x\d*/') { $l += @("1200x", "736x" | ForEach-Object { $link -replace '^(https://i\.pinimg\.com/)\d+x\d*/', "`${1}$_/" }) }
    @($l + $link | Select-Object -Unique)
}
function Melhor-Imagem($link) {
    if ($link -match '^https://pbs\.twimg\.com/media/') {
        if ($link -match '[?&]name=') { return $link -replace '([?&]name=)[^&]*', '${1}orig' }
        return $link + $(if ($link.Contains('?')) { '&' } else { '?' }) + 'name=orig'
    }
    if ($link -match '^https://i\.pinimg\.com/\d+x\d*/') { return $link -replace '^(https://i\.pinimg\.com/)\d+x\d*/', '${1}originals/' }
    # Reddit: a prévia (preview.redd.it, reduzida) tem o original em i.redd.it, com o nome depois do "-v0-"
    if ($link -match '^https://preview\.redd\.it/(?:[^/?]*-v0-)?([\w]+\.(?:jpe?g|png|gif|webp))') { return "https://i.redd.it/$($Matches[1])" }
    # Google (lh3...): o tamanho vem no fim ("=w400-h300"); "=s0" é o original
    if ($link -match '^https://lh\d\.googleusercontent\.com/[^?#]*=[\w-]+$') { return $link -replace '=[\w-]+$', '=s0' }
    # Discord: a mídia redimensionada (media.discordapp.net com width/height) tem o original no cdn
    if ($link -match '^https://media\.discordapp\.net/(attachments/[^?]+)') { return "https://cdn.discordapp.com/$($Matches[1])$(if ($link -match '[?&](ex=[^&]+&is=[^&]+&hm=[^&]+)') { '?' + $Matches[1] })" }
    $link
}
function Preparar-Imagem($j) {
    $j.imagem = $true
    if ($script:daExtensao[$j.link] -eq "loja" -and ([Uri]$j.link).DnsSafeHost -match '(^|\.)(ytimg|ggpht)\.com$') { $j.erro = "A extensão não baixa do YouTube."; return $j }
    if (-not (Test-Path "$env:SystemRoot\System32\curl.exe")) { $j.erro = "Este Windows é antigo e não tem o curl, que eu uso pra baixar imagem. Atualiza o Windows."; return $j }
    $j.urls = New-Object Collections.Queue (, [object[]](Tentativas $j.link))   # original primeiro; se não existir, o próximo maior
    $j.url = $j.urls.Dequeue()
    Iniciar-Imagem $j
    $j
}
function Iniciar-Imagem($j) {
    $j.parte = "$($j.dir)\imagem.parte"
    Remove-Item -LiteralPath $j.parte -ErrorAction Ignore
    # -q: ignora o .curlrc da pessoa (como o --ignore-config do yt-dlp); -g: [] e {} do link são texto, não lista de endereços.
    # --proto: só http(s), até depois de redirecionar. 100 MB e 3 minutos no máximo. -w devolve o tipo que o site disse.
    $a = @("-q", "-g", "-L", "--fail", "-sS", "--proto", "=http,https", "--proto-redir", "=http,https", "--max-redirs", "5", "--max-filesize", "104857600",
           "--max-time", "180", "--retry", "2", "-A", "`"Mozilla/5.0 (Windows NT 10.0; Win64; x64)`"", "-w", "`"%{content_type}`"", "-o", "`"$($j.parte)`"")
    if ($j.porta) { $a += @("--proxy", "http://127.0.0.1:$($j.porta)") }
    $a += "`"$($j.url)`""
    $j.desde = Get-Date
    $j.proc = Abrir "$env:SystemRoot\System32\curl.exe" $a $j.saida $j.erros
}
function FimImagem {
    $j = $script:j
    $tipo = "$(Get-Content -LiteralPath $j.saida -Raw -ErrorAction Ignore)".Trim()
    $err = "$(Get-Content -LiteralPath $j.erros -Raw -Encoding UTF8 -ErrorAction Ignore)"
    if ($script:proc.ExitCode -ne 0 -or $tipo -notmatch '^image/') {
        if ($j.urls.Count) { $j.url = $j.urls.Dequeue(); Iniciar-Imagem $j; $script:proc = $j.proc; return }
        Registrar "imagem falhou ($($script:proc.ExitCode), $tipo) <<< $err"
        Falhou $(switch ($script:proc.ExitCode) {
            0       { "Esse link não é uma imagem." }
            63      { "A imagem passa de 100 MB: não baixei." }
            22      { "O site não deixou baixar essa imagem (link vencido ou protegido). Abre a imagem de novo e tenta." }
            default { if ($err -match 'programa-nao-abriu') { Motivo $err } elseif ($err -match '403') { "Esse link leva pra dentro da sua rede, ou o site recusou. Não baixei." } else { "Não consegui abrir o site: link errado ou sem internet." } }
        })
        Proximo; return
    }
    # Confere o conteúdo, não o nome: o que não abre como imagem não é salvo. jpg, png, gif e bmp ficam como vieram;
    # o resto (webp, avif, tiff...) vira png, que o Premiere e o After abrem.
    $codec = "$(Sonda $j.parte "stream=codec_name")".Trim()
    $ext = @{ mjpeg = "jpg"; png = "png"; gif = "gif"; bmp = "bmp" }[$codec]
    $base = [IO.Path]::GetFileNameWithoutExtension(([Uri]$j.url).AbsolutePath) -replace '[^\w\-. ]', '_'
    if ($base.Length -gt 60) { $base = $base.Substring(0, 60) }
    if ($base.Trim(' .').Length -lt 2) { $base = "imagem" }
    $nome = "$($base.Trim(' .')) [$(Codigo $j.link)]"
    if ($ext) { $pronto = "$($j.dir)\pronta.$ext"; Move-Item -LiteralPath $j.parte $pronto -Force }
    elseif ($codec) {
        $ext = "png"; $pronto = "$($j.dir)\pronta.png"
        & $prog.ffmpeg -v error -y -i "$($j.parte)" -frames:v 1 "$pronto" 2>$null
    }
    if (-not $codec -or -not (Test-Path -LiteralPath $pronto)) { Falhou "O site mandou um arquivo que não é imagem. Não salvei."; Proximo; return }
    $r = Reduzir $pronto "$nome.$ext"
    [void](Entregar $r.arq $r.nome (Sub $null))
    Proximo
}

function FimDownload {
    Apagar-Sessao $script:j.dir   # o yt-dlp já terminou: a cópia do login sai na hora
    # cada linha é um arquivo pronto: total de itens do link|id|endereço interno (em json: pode ter mais de um)|arquivo
    $linhas = @(if (Test-Path $feitos) { Get-Content $feitos -Encoding UTF8 })
    $fotos = @(Imagens)
    $log = "$(Ultimas $saida 400)"
    $err = "$(Get-Content $erros -Raw -Encoding UTF8 -ErrorAction SilentlyContinue)"
    $pulou = $log -match 'does not pass filter'
    if ($err -match 'Errno (13|28)\b|Permission denied|No space left') { Guardar }
    if ($linhas.Count -eq 0 -and $fotos.Count -eq 0) {
        Falhou $(if ($script:Formato -eq 4) { "Não achei foto nesse link. Foto do Instagram: cola o link do post. De outro site: botão direito na imagem > Baixar com o Rogério." }
                 elseif ($pulou -and $script:Formato -eq 3 -and -not $script:corte) { "Passa de 30 segundos (ou está ao vivo). Pra fazer o GIF, escolhe um pedaço em PEGAR SÓ DE e ATÉ." }
                 elseif ($pulou) { "Está ao vivo: só dá pra baixar depois que terminar." }
                 elseif ($log -match 'larger than max-filesize') { "O vídeo passa de 20 GB: pela extensão eu não baixo. Cola o link no app." }
                 elseif ($script:proc.ExitCode -eq 0 -and $script:de -gt 1) { "Esse link não tem mais vídeos." }
                 else { Motivo $err })
        if ($script:proc.ExitCode -eq 0) { $script:inicio.Remove($script:link); $script:falhas.Remove($script:link) }   # tentar de novo não muda nada
        Proximo; return
    }
    # Uma parte falhou: o que deu certo é salvo, e o link fica na caixa pra tentar de novo.
    # Post de foto termina com "No video formats found" ou "There is no video in this post" (é só aviso de que não tinha vídeo): isso sozinho não é falha.
    $soFoto = $fotos.Count -and -not (($err -split "`n") | Where-Object { $_ -match 'ERROR' -and $_ -notmatch 'No video formats found|There is no video in this post' })
    if ($script:proc.ExitCode -ne 0 -and -not $soFoto) { Falhou "Salvei $($linhas.Count + $fotos.Count) arquivo(s), mas outros falharam: $(Motivo $err)" }
    elseif ($pulou) { Anotar "AVISO  Pulei vídeo ao vivo$(if ($script:Formato -eq 3) { ' ou com mais de 30 segundos' })." }

    $quantos = 0; [void][int]::TryParse("$(@($linhas) + @($fotos | ForEach-Object { $_.total }) | Select-Object -First 1)".Split('|')[0], [ref]$quantos)
    if ($quantos -gt $script:ate) {
        Anotar "AVISO  Esse link tem $quantos itens. Baixei do $($script:de) ao $($script:ate).`r`n      Pra continuar do próximo, clica em BAIXAR de novo."
        $script:inicio[$script:link] = $script:ate + 1
        [void]$script:continua.Add($script:link)
    } else { $script:inicio.Remove($script:link) }

    # pela caixinha, um item só vai solto na pasta dos vídeos: pasta do perfil só quando o link traz mais de um (perfil, carrossel)
    $umSo = $script:j.caixinha -and (@($linhas).Count + @($fotos).Count) -le 1
    $perfis = if ($script:j.perfil -and -not $umSo) { Pastas-Perfil } else { @{} }
    foreach ($f in $fotos) { $r = Reduzir $f.arq $f.nome; [void](Entregar $r.arq $r.nome (Sub $perfis[$f.id])) }
    $script:trabalhos = New-Object Collections.Queue
    foreach ($l in $linhas) {
        $c = $l.Split('|'); $arq = $c[-1]; $twitter = $l -match '/tweet_video/'; $sub = Sub $perfis[$c[1]]
        if ($script:Formato -in 1, 2) {
            if ($script:cortar) { $script:trabalhos.Enqueue(@{ tipo = ("mp3", "wav")[$script:Formato - 1]; arq = $arq; sub = $sub }) } else { [void](Entregar $arq -sub $sub) }
            continue
        }
        # O Twitter/X guarda GIF como vídeo mudo, com /tweet_video/ no link: entrega o .gif e deixa o mp4 do lado.
        if ($script:Formato -eq 3 -or ($twitter -and -not $script:cortar)) {
            if ($script:Formato -eq 0 -and -not $script:direto) { $arq = Entregar $arq -sub $sub; if (-not $arq) { continue } }
            $script:trabalhos.Enqueue(@{ tipo = "gif"; arq = $arq; twitter = $twitter; sub = $sub })
        } elseif ($script:direto) {
            if (Serve $arq) { Anotar (Resumo $arq) } else {
                $novo = Jogar-Fora $arq
                Falhou "O site mandou um arquivo estragado. Clica em BAIXAR pra tentar de novo."
                if ($novo) { Anotar "AVISO  Já tinha um arquivo com esse nome na pasta, e ele não abre. Não apaguei: agora ele se chama`r`n      $([IO.Path]::GetFileName($novo))"; Registrar "renomeei um arquivo estragado que já estava na pasta" }
            }
        } elseif (-not $script:cortar -and $arq -like "*.mp4" -and "$(Sonda $arq "stream=codec_name")" -eq "h264" -and (Som $arq) -in "", "aac", "mp3") { [void](Entregar $arq -sub $sub) }   # já veio pronto pro Premiere
        elseif (-not (Serve $arq)) { Falhou "O site mandou um arquivo estragado. Clica em BAIXAR pra tentar de novo." }   # nem vale converter
        else { $script:trabalhos.Enqueue(@{ tipo = "mp4"; arq = $arq; twitter = $false; sub = $sub }) }
    }
    ProximoTrabalho
}

# Conversões, uma por vez. Cada uma grava num arquivo temporário e só vai pra pasta dos vídeos depois de conferida:
# fechar no meio não deixa mp4 quebrado.
function ProximoTrabalho {
    if ($script:trabalhos.Count -eq 0) { Proximo; return }
    $script:t = $script:trabalhos.Dequeue()
    $script:t.duracao = Duracao $script:t.arq
    $script:t.pronto = Join-Path $tmp "convertido.$($script:t.tipo)"
    $script:t.nome = [IO.Path]::GetFileNameWithoutExtension($script:t.arq) + "$($script:t.sufixo).$($script:t.tipo)"
    $script:t.corte = @()
    if ($script:cortar) {
        $de, $ate = [double[]]($script:corte -replace 'inf', '1e9').Split('-')
        $ate = [math]::Min($ate, $script:t.duracao)
        if ($ate -le $de) { Falhou "O vídeo acaba antes desse pedaço."; ProximoTrabalho; return }
        $script:t.duracao = $ate - $de
        $script:t.corte = "-ss", "$de", "-t", "$($ate - $de)"
    }
    Barra 0
    if ($script:t.tipo -eq "mp4") { Converter $script:primeiro; return }
    if ($script:t.tipo -ne "gif") {
        Rodar $prog.ffmpeg (@("-y", "-v", "error") + $script:t.corte + @("-i", "`"$($script:t.arq)`"", "-vn") + $(if ($script:t.tipo -eq "mp3") { "-q:a", "0" }) + "`"$($script:t.pronto)`"")
        $script:etapa = "gif"   # termina igual ao GIF: confere e entrega
        return
    }
    # GIF do Twitter fica como é (largura 0), a não ser que a pessoa queira leve; vídeo normal encolhe, senão o arquivo fica enorme.
    $q = if ($script:Formato -eq 3) { $script:Qualidade } else { 1 }
    $script:t.discord = $q -eq 3
    $script:t.largura = if ($script:t.twitter -and $q -in 0, 1) { 0 } else { (640, 480, 320, 480)[$q] }
    $script:t.fps = (20, 12, 12, 15)[$q]
    FazerGif
}

function FazerGif {
    $menor, $pontos = if ($script:t.largura) { "fps=$($script:t.fps),scale='min($($script:t.largura),iw)':-2,", "bayer:bayer_scale=5" } else { "", "sierra2_4a" }
    Rodar $prog.ffmpeg (@("-y", "-v", "error") + $script:t.corte + @("-i", "`"$($script:t.arq)`"", "-filter_complex",
                         "`"${menor}split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=${pontos}:diff_mode=rectangle`"", "-loop", "0", "`"$($script:t.pronto)`""))
    $script:etapa = "gif"
    $status.Text = "> $($script:prefixo)`r`n> fazendo o GIF$(if ($script:t.discord) { ' caber no Discord' })..."
}

$limiteDiscord = 8e6   # bytes. O Discord aceita uns 8 MB na foto e 10 MB na capa
function FimGif {
    if ($script:proc.ExitCode -ne 0) { Falhou "Não deu pra fazer o $($script:t.tipo.ToUpper())."; ProximoTrabalho; return }
    $tam = (Get-Item -LiteralPath $script:t.pronto).Length
    if ($script:t.discord -and $tam -gt $limiteDiscord) {   # passou: encolhe na medida e faz de novo
        $larg = [int](@(Sonda $script:t.pronto "stream=width")[0])
        if ($larg -gt 100) { $script:t.largura = [int][math]::Floor($larg * [math]::Sqrt($limiteDiscord / $tam) * 0.96); FazerGif; return }
    }
    [void](Entregar $script:t.pronto $script:t.nome $script:t.sub)
    ProximoTrabalho
}

# Placa (NVENC) primeiro; se o driver não aceitar, refaz no processador (libx264), mais lento.
# Placa de vídeo primeiro (NVIDIA, AMD, Intel: a que o PC tiver), processador por último. A que funcionou vira a primeira
# da próxima vez, pra não perder tempo tentando placa que o PC não tem. Qualidade alta: a perda não aparece.
$encoders = @(
    @{ nome = "na placa NVIDIA"; a = @("-c:v", "h264_nvenc", "-preset", "p5", "-rc", "vbr", "-cq", "19", "-b:v", "0") },
    @{ nome = "na placa AMD";    a = @("-c:v", "h264_amf", "-quality", "quality", "-rc", "cqp", "-qp_i", "18", "-qp_p", "20", "-qp_b", "22") },
    @{ nome = "na placa Intel";  a = @("-c:v", "h264_qsv", "-preset", "medium", "-global_quality", "20") },
    @{ nome = "no processador";  a = @("-c:v", "libx264", "-preset", "veryfast", "-crf", "18") })
$script:primeiro = 0
function Som($arq) { "$((& $prog.ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of csv=p=0 "$arq") 2>$null)".Trim() }
function Converter($i) {
    $script:onde = $i
    # som AAC (Instagram, YouTube) é copiado como está; o resto vira AAC. Com corte, refaz o som pra não sair fora de sincronia.
    $som = if (-not $script:t.corte -and (Som $script:t.arq) -eq "aac") { @("-c:a", "copy") } else { @("-c:a", "aac", "-b:a", "320k") }
    Remove-Item $progFF -ErrorAction SilentlyContinue
    Rodar $prog.ffmpeg (@("-y", "-hide_banner", "-nostats", "-progress", "`"$progFF`"") + $script:t.corte + @("-i", "`"$($script:t.arq)`"",
                          "-map", "0:v:0", "-map", "0:a:0?") + $encoders[$i].a + @("-pix_fmt", "yuv420p") + $som + "`"$($script:t.pronto)`"")
    $script:etapa = "converter"
    Barra 0
}

function FimConversao {
    $ok = $script:proc.ExitCode -eq 0 -and (Test-Path -LiteralPath $script:t.pronto) -and
          "$(Sonda $script:t.pronto "stream=codec_name")" -eq "h264" -and ($script:t.duracao -le 0 -or [math]::Abs((Duracao $script:t.pronto) - $script:t.duracao) -lt 2)
    if (-not $ok -and $script:onde -lt $encoders.Count - 1) { Converter ($script:onde + 1); return }
    if ($ok) { $script:primeiro = $script:onde }
    if ($ok) { [void](Entregar $script:t.pronto $script:t.nome $script:t.sub) } else { Falhou "A conversão pra mp4 falhou: $(Motivo (Ultimas $erros 3))" }
    ProximoTrabalho
}
