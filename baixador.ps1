# Rogério Baixador: cola link(s), clica Baixar, os arquivos caem em Downloads\videos baixados.
# Teste sem clicar: -Teste "link1 link2" [-Formato 0-3] [-Qualidade 0-3] [-Print tela.png] -> baixa, imprime o resultado e fecha.
# Extensão do navegador: -Url "link1 link2" já começa a baixar; -Atualizar clica em Atualizar.
param([string]$Teste, [int]$Formato = 0, [int]$Qualidade = 1, [string]$Print, [string]$Url, [switch]$Atualizar)

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

$pasta  = Join-Path $env:USERPROFILE "Downloads\videos baixados"
$tmp    = Join-Path $env:TEMP "baixador\$PID"   # uma pasta por janela: dá pra ter duas baixando ao mesmo tempo
New-Item -ItemType Directory -Force $pasta, $tmp | Out-Null
$saida  = Join-Path $tmp "saida.log"
$erros  = Join-Path $tmp "erros.log"
$feitos = Join-Path $tmp "feitos.txt"
$progFF = Join-Path $tmp "ffmpeg-progresso.txt"
# Versão instalada pelo instalador: traz yt-dlp, ffmpeg e node na pasta bin.
# Com a atualização automática, este script roda da pasta do usuário; o abrir.ps1 diz onde está a instalação.
$raiz = if ($env:BAIXADOR_RAIZ) { $env:BAIXADOR_RAIZ } else { $PSScriptRoot }
$bin = Join-Path $raiz "bin"
$motor = Join-Path $env:LOCALAPPDATA "RogerioBaixador\bin"   # cópia do yt-dlp que se atualiza sem administrador
if (Test-Path $bin) { $env:PATH = "$motor;$bin;$env:PATH" }

# ---------- janela (tema escuro, neon ciano) ----------
$cor = @{
    fundo = [Drawing.Color]::FromArgb(13, 17, 23);  caixa = [Drawing.Color]::FromArgb(8, 11, 16)
    card  = [Drawing.Color]::FromArgb(22, 27, 34);  borda = [Drawing.Color]::FromArgb(48, 54, 61)
    texto = [Drawing.Color]::FromArgb(230, 237, 243); apagado = [Drawing.Color]::FromArgb(125, 133, 144)
    ciano = [Drawing.Color]::FromArgb(0, 229, 255);  verde = [Drawing.Color]::FromArgb(57, 255, 136)
    laranja = [Drawing.Color]::FromArgb(255, 166, 43)
}
function Fonte($nome, $tam, $estilo = "Regular") { New-Object Drawing.Font($nome, $tam, [Drawing.FontStyle]$estilo) }

$form = New-Object Windows.Forms.Form -Property @{
    Text = "Rogério Baixador"; ClientSize = New-Object Drawing.Size(610, 520); StartPosition = "CenterScreen"
    Font = Fonte "Segoe UI" 10; FormBorderStyle = "FixedSingle"; MaximizeBox = $false
    BackColor = $cor.fundo; ForeColor = $cor.texto
}
$icone = Join-Path $PSScriptRoot "icone.ico"
$form.Icon = New-Object Drawing.Icon $icone
# Barra de título escura do Windows 10/11.
Add-Type -Namespace Win -Name Dwm -MemberDefinition ('[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);' + '[DllImport("uxtheme.dll", CharSet = CharSet.Unicode)] public static extern int SetWindowTheme(IntPtr h, string app, string id);' + '[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);')
# Sem identidade própria, a barra de tarefas mostra o ícone do PowerShell.
[void][Win.Dwm]::SetCurrentProcessExplicitAppUserModelID("Rogerio.Baixador")
$form.Add_HandleCreated({ $um = 1; [void][Win.Dwm]::DwmSetWindowAttribute($form.Handle, 20, [ref]$um, 4) })

function Novo($tipo, $props, $pai = $form) { $c = New-Object "Windows.Forms.$tipo" -Property $props; $pai.Controls.Add($c); $c }
function Rotulo($texto, $x, $y) { [void](Novo Label @{ Text = $texto; Location = "$x,$y"; AutoSize = $true; ForeColor = $cor.apagado; Font = Fonte "Consolas" 8.5 }) }
function Botao($texto, $x, $w, $fundo, $frente) {
    $b = Novo Button @{ Text = $texto; Location = "$x,256"; Size = "$w,40"; FlatStyle = "Flat"; BackColor = $fundo; ForeColor = $frente
                        Cursor = "Hand"; Font = Fonte "Segoe UI Semibold" 10 }
    $b.FlatAppearance.BorderColor = if ($fundo -eq $cor.ciano) { $cor.ciano } else { $cor.borda }
    $b.FlatAppearance.MouseOverBackColor = if ($fundo -eq $cor.ciano) { [Drawing.Color]::FromArgb(120, 240, 255) } else { $cor.borda }
    $b
}

[void](Novo PictureBox @{ Location = "20,12"; Size = "58,58"; SizeMode = "Zoom"; Image = (New-Object Drawing.Icon($icone, 256, 256)).ToBitmap() })
[void](Novo Label @{ Text = "ROGÉRIO BAIXADOR"; Location = "84,10"; AutoSize = $true; Font = Fonte "Segoe UI Semibold" 22; ForeColor = $cor.texto })
[void](Novo Label @{ Text = "// cola o link  >  escolhe  >  baixa"; Location = "90,52"; AutoSize = $true; Font = Fonte "Consolas" 9; ForeColor = $cor.ciano })
$ponto = Novo Label @{ Text = "●  PRONTO"; Location = "470,26"; Size = "120,20"; TextAlign = "MiddleRight"; Font = Fonte "Consolas" 9 "Bold"; ForeColor = $cor.verde }
[void](Novo Panel @{ Location = "20,80"; Size = "570,1"; BackColor = $cor.borda })

# ---------- extensão do navegador (vem da loja do Chrome): só é ligada ao app quando a pessoa clica aqui
$dados     = Join-Path $env:LOCALAPPDATA "RogerioBaixador"
$conectada = Join-Path $dados "extensao-conectada.txt"   # gravado quando a extensão manda o primeiro vídeo
$naLoja    = $false   # vira $true quando o Google aprovar
function Conectar-Extensao {   # diz ao navegador onde está o app (só este usuário, sem administrador)
    New-Item -ItemType Directory -Force $dados | Out-Null
    Set-Content "$dados\app.txt" (@("$raiz\abrir.ps1", "$raiz\baixador.ps1") | Where-Object { Test-Path $_ } | Select-Object -First 1) -Encoding UTF8
    foreach ($nav in "Google\Chrome", "Microsoft\Edge") {
        $k = "HKCU:\Software\$nav\NativeMessagingHosts\com.rogerio.baixador"
        if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }
        Set-Item $k "$PSScriptRoot\com.rogerio.baixador.json"
    }
}
$ext = Novo LinkLabel @{ Text = $(if ($naLoja) { "+ Adicionar extensão" } else { "Conectar extensão" }); Location = "390,50"; Size = "202,20"; TextAlign = "MiddleRight"
                         Font = Fonte "Consolas" 9; LinkBehavior = "HoverUnderline"; LinkColor = $cor.ciano; ActiveLinkColor = $cor.texto }
if (Test-Path $conectada) { $ext.Text = "extensão conectada"; $ext.LinkColor = $cor.apagado }
$ext.Add_LinkClicked({
    Conectar-Extensao
    $status.Text = "> pronto: a extensão do Chrome já consegue falar com o app."
    if ($naLoja) { Start-Process "https://chromewebstore.google.com/detail/ndbpdjcnfllnmdahbpjolcicgiepmnob" }
})

Rotulo "LINK  (um ou vários, um por linha)" 20 90
$txt = Novo TextBox @{ Multiline = $true; ScrollBars = "Vertical"; Location = "20,108"; Size = "570,76"; BorderStyle = "FixedSingle"
                       BackColor = $cor.caixa; ForeColor = $cor.texto; Font = Fonte "Consolas" 10 }
Rotulo "QUALIDADE" 20 194
$qualCb = Novo ComboBox @{ DropDownStyle = "DropDownList"; FlatStyle = "Flat"; Location = "20,212"; Size = "275,28"; BackColor = $cor.card; ForeColor = $cor.texto }
[void]$qualCb.Items.AddRange(@("Máxima (até 4K)", "1080p", "720p", "480p"))
Rotulo "FORMATO" 310 194
$fmtCb = Novo ComboBox @{ DropDownStyle = "DropDownList"; FlatStyle = "Flat"; Location = "310,212"; Size = "280,28"; BackColor = $cor.card; ForeColor = $cor.texto }
[void]$fmtCb.Items.AddRange(@("MP4 (vídeo)", "MP3 (áudio)", "WAV (áudio)", "GIF (até 30 segundos)"))

$btn   = Botao "↓   BAIXAR" 20 200 $cor.ciano ([Drawing.Color]::Black)
$abrir = Botao "Abrir pasta" 232 168 $cor.card $cor.texto
$upd   = Botao "Atualizar" 410 180 $cor.card $cor.texto

# Barra de progresso própria (a do Windows não aceita cor).
$trilho = Novo Panel @{ Location = "20,310"; Size = "570,6"; BackColor = $cor.card }
$enche  = Novo Panel @{ Location = "0,0"; Size = "0,6"; BackColor = $cor.ciano } $trilho
function Barra($pct) { $script:pct = [int]$pct; $enche.Width = [int]($trilho.Width * $script:pct / 100) }

$moldura = Novo Panel @{ Location = "20,326"; Size = "570,178"; BackColor = $cor.caixa; Padding = New-Object Windows.Forms.Padding(10, 8, 6, 8) }
$status = Novo TextBox @{ Multiline = $true; ReadOnly = $true; ScrollBars = "Vertical"; Dock = "Fill"; BorderStyle = "None"
                          BackColor = $cor.caixa; ForeColor = $cor.verde; Font = Fonte "Consolas" 9.5; Text = $(if ($env:BAIXADOR_ATUALIZOU) { "> atualizado! cola um link aí." } else { "> pronto. cola um link aí." }) } $moldura
$form.AcceptButton = $btn   # Enter na caixa do link = Baixar
# Tema escuro nativo do Windows: rolagens das caixas e os menus de escolha.
foreach ($c in $txt, $status) { $c.Add_HandleCreated({ param($s) [void][Win.Dwm]::SetWindowTheme($s.Handle, "DarkMode_Explorer", $null) }) }
foreach ($c in $qualCb, $fmtCb) { $c.Add_HandleCreated({ param($s) [void][Win.Dwm]::SetWindowTheme($s.Handle, "DarkMode_CFD", $null) }) }
$fmtCb.Add_SelectedIndexChanged({ $qualCb.Enabled = $fmtCb.SelectedIndex -eq 0 })   # qualidade só vale pra MP4
$qualCb.SelectedIndex = $Qualidade
$fmtCb.SelectedIndex = $Formato

# ---------- ajudantes ----------
function Ultimas($arq, $n) { if (Test-Path $arq) { (Get-Content $arq -Tail $n -Encoding UTF8 -ErrorAction SilentlyContinue) -join "`r`n" } }

function Rodar($exe, $argumentos) {
    Remove-Item $saida, $erros -ErrorAction SilentlyContinue
    $p = Start-Process $exe -ArgumentList $argumentos -WorkingDirectory $pasta -WindowStyle Hidden `
        -RedirectStandardOutput $saida -RedirectStandardError $erros -PassThru
    $null = $p.Handle   # sem isso o PowerShell 5.1 perde o ExitCode
    $script:proc = $p
}

function Sonda($arq, $campos) { (ffprobe -v error -select_streams v:0 -show_entries $campos -of default=nw=1:nk=1 "$arq") 2>$null }

function Resumo($arq) {
    $b   = (Get-Item -LiteralPath $arq).Length
    $mb  = if ($b -lt 1MB) { "{0:N0} KB" -f ($b / 1KB) } else { "{0:N1} MB" -f ($b / 1MB) }
    $v   = @(Sonda $arq "stream=codec_name,width,height")
    # capa de mp3 (mjpeg/png) não conta como vídeo
    $qual = if ($v.Count -ge 3 -and $v[0] -notmatch 'mjpeg|png') { "$($v[1])x$($v[2]) $($v[0])" } else { "áudio" }
    "OK  $(Split-Path $arq -Leaf)`r`n      $mb  |  $qual"
}

# Traduz o erro do yt-dlp pro motivo em português.
function Motivo($err) {
    $linhaErro = (($err -split "`n") | Where-Object { $_ -match 'ERROR' }) -join " "
    if (-not $linhaErro) { $linhaErro = $err }
    switch -regex ($linhaErro) {
        'Sign in to confirm'                    { return "O YouTube bloqueou achando que é robô. Clique em Atualizar e tente de novo." }
        'Private video|video is private|is private' { return "Vídeo privado: não dá pra baixar." }
        'login required|log ?in|requires authentication|use --cookies|empty media response|not available.*login' { return "Esse só abre com login no site: não dá pra baixar." }
        'audio codec'                           { return "Esse link não tem som." }
        'Unsupported URL|not a valid URL|HTTP Error 404|404: Not Found' { return "Link inválido ou não existe mais." }
        'unavailable|has been removed|no longer available|copyright' { return "Vídeo indisponível ou removido." }
        'No space left|Errno 28'                { return "Acabou o espaço no disco." }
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

function Ocupado($sim) {
    foreach ($c in $btn, $qualCb, $fmtCb, $upd) { $c.Enabled = -not $sim }
    if (-not $sim) { $qualCb.Enabled = $fmtCb.SelectedIndex -eq 0 }
    if ($sim) { $ponto.Text = "●  BAIXANDO"; $ponto.ForeColor = $cor.ciano; $enche.BackColor = $cor.ciano; $btn.BackColor = $cor.borda }
    else { $btn.BackColor = $cor.ciano }
}
function Anotar($linha) { [void]$script:resultado.Add($linha) }

# ---------- fila: um link por vez; no modo Máxima, baixa e depois converte ----------
function Proximo {
    # restos do link anterior (áudio e GIF passam pela pasta temporária)
    Get-ChildItem $tmp -File | Where-Object { $_.Extension -notin ".log", ".txt" } | Remove-Item -ErrorAction SilentlyContinue
    if ($script:fila.Count -eq 0) { Terminar; return }
    $script:link = $script:fila.Dequeue()
    $script:prefixo = "Link $($script:total - $script:fila.Count) de $($script:total)"
    Remove-Item $feitos -ErrorAction SilentlyContinue
    # Áudio e GIF: o vídeo é só intermediário. Fora da pasta temporária, o yt-dlp apagaria um mp4 já baixado ao tirar o som.
    $onde = if ($script:Formato -ne 0) { "$tmp\" } else { "" }
    # Qualidade no nome: sem isso, pedir 480p de um vídeo já baixado em 1080p não baixaria nada.
    $sufixo = if ($script:Formato -eq 0) { ("", "", " 720p", " 480p")[$script:Qualidade] }
    $a = @("--js-runtimes", "node", "--encoding", "utf-8", "--newline", "--no-playlist",
           "-o", "`"$onde%(title).80s [%(id)s]$sufixo.%(ext)s`"", "--print-to-file", "`"after_move:%(url)s|%(filepath)s`"", "`"$feitos`"")
    $mp4 = @("-f", '"bv*[vcodec^=avc1]+ba[ext=m4a]/b[ext=mp4]/b"', "--merge-output-format", "mp4")
    switch ($script:Formato) {
        0 {
            if ($script:Qualidade -eq 0) { $a += @("-f", '"bv*+ba/b"', "--merge-output-format", "mkv") }
            # res = o lado menor: assim 1080p vale também pra vídeo em pé
            else { $a += $mp4 + @("-S", "res:$((0, 1080, 720, 480)[$script:Qualidade]),vcodec:h264") }
        }
        1 { $a += @("-f", "ba/b", "-x", "--audio-format", "mp3", "--audio-quality", "0") }
        2 { $a += @("-f", "ba/b", "-x", "--audio-format", "wav") }
        3 { $a += $mp4 + @("-S", "res:480,vcodec:h264", "--match-filter", '"duration<=?30"') }
    }
    $a += "`"$($script:link)`""
    Rodar yt-dlp $a
    $script:etapa = "baixar"
    Barra 0
    $status.Text = "> $($script:prefixo): começando..."
}

function FimDownload {
    $baixados = @(if (Test-Path $feitos) { Get-Content $feitos -Encoding UTF8 })   # cada linha: link interno|arquivo
    $arq = if ($baixados) { $baixados[-1].Split('|')[-1] }
    if ($script:Formato -eq 3 -and $script:proc.ExitCode -eq 0 -and -not $arq) {
        Anotar "ERRO  $($script:link)`r`n      Vídeo longo demais pra virar GIF: o limite é 30 segundos."
        [void]$script:falhas.Add($script:link)
        Proximo; return
    }
    if ($script:proc.ExitCode -ne 0 -or -not $arq -or -not (Test-Path -LiteralPath $arq)) {
        $err = Get-Content $erros -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
        Anotar "ERRO  $($script:link)`r`n      $(Motivo "$err")"
        [void]$script:falhas.Add($script:link)
        Proximo; return
    }
    if ($script:Formato -in 1, 2) {
        $fim = Join-Path $pasta ([IO.Path]::GetFileName($arq))
        if (-not (Test-Path -LiteralPath $fim)) { [IO.File]::Move($arq, $fim) }
        Anotar (Resumo $fim); Proximo; return
    }
    # O Twitter/X guarda GIF como vídeo mudo, com /tweet_video/ no link: entrega o .gif e deixa o mp4 do lado.
    $script:gifs = New-Object Collections.Queue (, @($baixados | Where-Object { $script:Formato -eq 3 -or $_ -match '/tweet_video/' } | ForEach-Object { $_.Split('|')[-1] }))
    $script:deTwitter = "$baixados" -match '/tweet_video/'
    if ($script:gifs.Count) { FazerGif; return }
    if ($script:Formato -ne 0 -or $script:Qualidade -ne 0) { Anotar (Resumo $arq); Proximo; return }

    $v = @(Sonda $arq "stream=codec_name")
    if ($v[0] -eq "h264" -and $arq -like "*.mp4") { Anotar (Resumo $arq); Proximo; return }   # já veio pronto pro Premiere

    # Converte pra mp4 H.264 na placa (NVENC). Nunca sobrescreve: acha um nome livre.
    $base = Join-Path (Split-Path $arq) ([IO.Path]::GetFileNameWithoutExtension($arq))
    $out = "$base.mp4"; $i = 2
    while ($out -eq $arq -or (Test-Path -LiteralPath $out)) { $out = "$base ($i).mp4"; $i++ }
    $script:origem = $arq; $script:destino = $out
    $script:duracao = [double]((ffprobe -v error -show_entries format=duration -of csv=p=0 "$arq") 2>$null)
    Converter "placa"
}

function FazerGif {
    if ($script:gifs.Count -eq 0) { Proximo; return }
    $script:origem = $script:gifs.Dequeue()
    $script:destino = Join-Path $pasta ([IO.Path]::GetFileNameWithoutExtension($script:origem) + ".gif")
    # GIF do Twitter fica como é; vídeo normal encolhe, senão o arquivo fica enorme.
    $menor, $pontos = if ($script:deTwitter) { "", "sierra2_4a" } else { "fps=12,scale='min(480,iw)':-2,", "bayer:bayer_scale=5" }
    if (Test-Path -LiteralPath $script:destino) { Anotar (Resumo $script:destino); FazerGif; return }
    Rodar ffmpeg @("-y", "-v", "error", "-i", "`"$($script:origem)`"", "-filter_complex",
                   "`"${menor}split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=${pontos}:diff_mode=rectangle`"", "-loop", "0", "`"$tmp\novo.gif`"")
    $script:etapa = "gif"
    $status.Text = "> $($script:prefixo)`r`n> fazendo o GIF..."
}

function FimGif {
    if ($script:proc.ExitCode -eq 0) {
        [IO.File]::Move("$tmp\novo.gif", $script:destino)
        Anotar (Resumo $script:destino)
    } else {
        Anotar "ERRO  $($script:link)`r`n      Não deu pra fazer o GIF."
        [void]$script:falhas.Add($script:link)
    }
    FazerGif
}

# Placa (NVENC) primeiro; se o driver não aceitar, refaz no processador (libx264), mais lento.
function Converter($onde) {
    $script:onde = $onde
    $enc = if ($onde -eq "placa") { @("-c:v", "h264_nvenc", "-preset", "p5", "-rc", "vbr", "-cq", "19", "-b:v", "0") }
           else { @("-c:v", "libx264", "-preset", "medium", "-crf", "18") }
    Remove-Item $progFF -ErrorAction SilentlyContinue
    Rodar ffmpeg (@("-y", "-hide_banner", "-nostats", "-progress", "`"$progFF`"", "-i", "`"$($script:origem)`"",
                    "-map", "0:v:0", "-map", "0:a:0?") + $enc + @("-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "320k", "`"$($script:destino)`""))
    $script:etapa = "converter"
    Barra 0
}

function FimConversao {
    $ok = $false
    if ($script:proc.ExitCode -eq 0 -and (Test-Path -LiteralPath $script:destino)) {
        $v = @(Sonda $script:destino "stream=codec_name:format=duration")
        $ok = $v[0] -eq "h264" -and [math]::Abs([double]$v[1] - $script:duracao) -lt 2
    }
    if (-not $ok -and $script:onde -eq "placa") { Converter "processador"; return }
    if ($ok) {
        # Só apaga o intermediário (mkv/webm) depois de conferir que o mp4 abre e tem a mesma duração.
        if ($script:origem -notlike "*.mp4") { Remove-Item -LiteralPath $script:origem }
        Anotar (Resumo $script:destino)
    } else {
        Remove-Item -LiteralPath $script:destino -ErrorAction SilentlyContinue   # mp4 pela metade que o próprio app criou
        Anotar "ERRO  conversão pra mp4 falhou: $(Motivo (Ultimas $erros 3))`r`n      O original ficou em: $(Split-Path $script:origem -Leaf)"
        [void]$script:falhas.Add($script:link)
    }
    Proximo
}

function Terminar {
    $timer.Stop()
    Ocupado $false
    $tudoOk = $script:falhas.Count -eq 0
    Barra 100
    $enche.BackColor = if ($tudoOk) { $cor.verde } else { $cor.laranja }
    $ponto.ForeColor = $enche.BackColor
    $ponto.Text = if ($tudoOk) { "●  CONCLUÍDO" } else { "●  COM ERRO" }
    $status.Text = $script:resultado -join "`r`n"
    $txt.Text = $script:falhas -join "`r`n"   # deixa só os que falharam, pra tentar de novo
    if ($Teste) {
        if ($Print) { $bmp = New-Object Drawing.Bitmap($form.Width, $form.Height); $form.DrawToBitmap($bmp, $form.ClientRectangle); $bmp.Save($Print) }
        [Console]::Out.WriteLine($status.Text); $form.Close()
    }
}

# ---------- eventos ----------
$timer = New-Object Windows.Forms.Timer -Property @{ Interval = 400 }
$timer.Add_Tick({
    if (-not $script:proc.HasExited) {
        if ($script:etapa -eq "baixar") {
            $u = Ultimas $saida 1
            if ($u -match '\[download\]\s+([\d.]+)%') { Barra ([math]::Min(100, [double]$Matches[1])) }
            if ($u) { $status.Text = "> $($script:prefixo)`r`n> $u" }
        } elseif ($script:etapa -eq "atualizar") {
            Barra (($script:pct + 4) % 101)
        } elseif ($script:etapa -eq "converter") {
            $l = Get-Content $progFF -Tail 15 -ErrorAction SilentlyContinue | Where-Object { $_ -match '^out_time_us=\d+$' } | Select-Object -Last 1
            if ($l -and $script:duracao -gt 0) { Barra ([math]::Min(100, ([double]($l -split '=')[1]) / 1e6 / $script:duracao * 100)) }
            $status.Text = "> $($script:prefixo)`r`n> convertendo pra mp4 H.264 (pelo $($script:onde))... $($script:pct)%"
        }
        return
    }
    switch ($script:etapa) { "baixar" { FimDownload } "converter" { FimConversao } "gif" { FimGif } "atualizar" { FimAtualizar } }
})

$btn.Add_Click({
    # Só aceita link http(s) sem aspas: o texto vira argumento de linha de comando.
    $links = @($txt.Text -split '\s+' | Where-Object { $_ -match '^https?://[^"]+$' })
    if (-not $links) { $status.Text = "> isso não parece um link."; return }

    $livre = (Get-PSDrive $pasta.Substring(0, 1)).Free / 1GB
    if ($livre -lt 5 -and -not $Teste) {
        $r = [Windows.Forms.MessageBox]::Show(("Só {0:N1} GB livres no disco. Baixar mesmo assim?" -f $livre), "Pouco espaço", "YesNo", "Warning")
        if ($r -ne "Yes") { return }
    }
    $script:fila = New-Object Collections.Queue (, $links)
    $script:total = $links.Count
    $script:resultado = New-Object Collections.ArrayList
    $script:falhas = New-Object Collections.ArrayList
    $script:Formato = $fmtCb.SelectedIndex
    $script:Qualidade = $qualCb.SelectedIndex
    Ocupado $true
    Proximo
    $timer.Start()
})

$abrir.Add_Click({ Start-Process explorer.exe "`"$pasta`"" })
# Atualizar: primeiro o motor (yt-dlp), escondido e sem administrador; depois o app reabre já na versão nova.
$upd.Add_Click({
    Ocupado $true
    $ponto.Text = "●  ATUALIZANDO"
    $status.Text = "> atualizando... já já ele reabre sozinho."
    if (Test-Path $bin) {
        New-Item -ItemType Directory -Force $motor | Out-Null
        if (-not (Test-Path "$motor\yt-dlp.exe")) { Copy-Item "$bin\yt-dlp.exe" $motor }
        Rodar "$motor\yt-dlp.exe" "-U"
    } else {   # PC sem instalador: o motor veio pelo pip
        Rodar python @("-m", "pip", "install", "-U", "--user", "--pre", '"yt-dlp[default]"')
    }
    $script:etapa = "atualizar"
    $timer.Start()
})
function FimAtualizar {
    $timer.Stop()
    if ($script:proc.ExitCode -in 0, 100) {   # 100 = atualizou e precisou fechar
        $env:BAIXADOR_ATUALIZOU = "1"
        $abre = @("$raiz\abrir.ps1", "$raiz\baixador.ps1") | Where-Object { Test-Path $_ } | Select-Object -First 1
        # o segundo Hidden é necessário: sem ele o Windows esconde também a janela do app
        Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass", "-File", "`"$abre`""
        $form.Close()
        return
    }
    Ocupado $false
    $ponto.Text = "●  COM ERRO"; $ponto.ForeColor = $cor.laranja
    $status.Text = "> não deu pra atualizar. Confere a internet e tenta de novo."
}

$form.Add_Shown({
    if ($Teste) { $txt.Text = $Teste; $btn.PerformClick(); return }
    $form.TopMost = $true; $form.TopMost = $false; $form.Activate()   # vem pra frente do navegador
    if ($Url) { $txt.Text = $Url; $btn.PerformClick(); return }
    if ($Atualizar) { $upd.PerformClick(); return }
    # Se já tem link copiado, cola sozinho.
    $clip = [Windows.Forms.Clipboard]::GetText()
    if ($clip -match '^\s*(https?://\S+\s*)+$') { $txt.Text = $clip.Trim() }
    $txt.Focus()
})

[void]$form.ShowDialog()
# Fechou no meio: para o download e a conversão. A atualização do motor termina, senão ele ficaria quebrado.
if ($script:proc -and -not $script:proc.HasExited -and $script:etapa -ne "atualizar") {
    taskkill /PID $script:proc.Id /T /F 2>&1 | Out-Null
    [void]$script:proc.WaitForExit(3000)
}
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
