# Rogério Baixador: cola link(s), clica Baixar, os arquivos caem em Downloads\Rogério Vídeos (ou na pasta que a pessoa escolheu).
# Teste sem clicar: -Teste "link1 link2" [-Formato 0-3] [-Qualidade 0-3] [-Trecho 5-12] [-Quantos 0-2] [-Perfil 0-1] [-Print tela.png] -> baixa, imprime o resultado e fecha.
# Extensão do navegador: -Url "link1 link2" já começa a baixar.  -Corte "link ou arquivo" abre direto na tela de Corte.
param([string]$Teste, [int]$Formato = 0, [int]$Qualidade = 1, [string]$Print, [string]$Url, [string]$Trecho, [string]$Corte, [int]$Quantos = -1, [int]$Perfil = -1, [switch]$Pacote, [switch]$Solto)

# Pasta do Windows num disco que sumiu vira caminho vazio, e comando com caminho vazio age na pasta atual. Usa o lugar de sempre.
if (-not $env:LOCALAPPDATA -or -not (Test-Path -LiteralPath $env:LOCALAPPDATA)) { $env:LOCALAPPDATA = "$env:USERPROFILE\AppData\Local" }
if (-not $env:TEMP -or -not (Test-Path -LiteralPath $env:TEMP)) { $env:TEMP = $env:TMP = "$env:LOCALAPPDATA\Temp" }
foreach ($p in $env:LOCALAPPDATA, $env:TEMP) { [void][IO.Directory]::CreateDirectory($p) }

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

# A pasta Downloads pode ter sido mudada de lugar: pergunta pro Windows onde ela está.
$baixados = (Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders" -ErrorAction SilentlyContinue)."{374DE290-123F-4565-9164-39C4925E467B}"
$pasta  = "$(if ($baixados -and (Test-Path -LiteralPath $baixados)) { $baixados } else { "$env:USERPROFILE\Downloads" })\Rogério Vídeos"
# "mudar onde salva": a pasta escolhida fica guardada; se ela sumiu (pendrive, HD fora), volta pra padrão
$escolhida = "$(Get-Content -LiteralPath "$env:LOCALAPPDATA\RogerioBaixador\pasta.txt" -Encoding UTF8 -TotalCount 1 -ErrorAction SilentlyContinue)"
if ($escolhida -and (Test-Path -LiteralPath $escolhida -PathType Container)) { $pasta = $escolhida }
$versao = if ("$(Get-Content "$PSScriptRoot\versao.txt" -TotalCount 2 -ErrorAction SilentlyContinue)" -match 'numero (\d+)') { $Matches[1] } else { "?" }
# Uma pasta por janela. Fica no mesmo disco dos vídeos: o arquivo pronto muda de lugar de uma vez, sem cópia que possa parar no meio.
$outroDisco = [IO.Path]::GetPathRoot($pasta) -ne [IO.Path]::GetPathRoot($env:TEMP) -or (Get-Item -LiteralPath (Split-Path $pasta) -ErrorAction SilentlyContinue).LinkType
$tmp    = $(if ($outroDisco -and $pasta -notmatch '[\[\]]') { "$pasta\.baixando-$env:COMPUTERNAME" } else { "$env:TEMP\baixador" }) + "\$PID"   # colchete no caminho confunde o PowerShell
New-Item -ItemType Directory -Force $pasta, $tmp | Out-Null
# Sobras de um app que travou: apaga, porque guardam os links baixados.
Get-ChildItem -LiteralPath (Split-Path $tmp) -Directory | Where-Object { $_.Name -match '^\d+$' -and -not (Get-Process -Id $_.Name -ErrorAction SilentlyContinue) } |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
$saida  = Join-Path $tmp "saida.log"
$erros  = Join-Path $tmp "erros.log"
$feitos = Join-Path $tmp "feitos.txt"
$progFF = Join-Path $tmp "ffmpeg-progresso.txt"
# Versão instalada pelo instalador: traz yt-dlp, ffmpeg e node na pasta bin.
# Com a atualização automática, este script roda da pasta do usuário; o abrir.ps1 diz onde está a instalação.
$raiz = if ($env:BAIXADOR_RAIZ) { $env:BAIXADOR_RAIZ } else { $PSScriptRoot }
$bin = Join-Path $raiz "bin"
$motor = Join-Path $env:LOCALAPPDATA "RogerioBaixador\bin"   # cópia do yt-dlp que se atualiza sem administrador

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
    Text = "Rogério Baixador"; ClientSize = New-Object Drawing.Size(610, 644); StartPosition = "CenterScreen"
    Font = Fonte "Segoe UI" 10; FormBorderStyle = "FixedSingle"; MaximizeBox = $false
    BackColor = $cor.fundo; ForeColor = $cor.texto
}
$icone = Join-Path $PSScriptRoot "icone.ico"
$form.Icon = New-Object Drawing.Icon $icone
# Barra de título escura do Windows 10/11.
Add-Type -Namespace Win -Name Dwm -MemberDefinition ('[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);' + '[DllImport("uxtheme.dll", CharSet = CharSet.Unicode)] public static extern int SetWindowTheme(IntPtr h, string app, string id);' + '[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);' +
    '[DllImport("kernel32.dll")] public static extern IntPtr CreateJobObjectW(IntPtr a, IntPtr nome); [DllImport("kernel32.dll")] public static extern bool SetInformationJobObject(IntPtr j, int tipo, IntPtr dados, int tam); [DllImport("kernel32.dll")] public static extern bool AssignProcessToJobObject(IntPtr j, IntPtr p);')
# Sem identidade própria, a barra de tarefas mostra o ícone do PowerShell.
[void][Win.Dwm]::SetCurrentProcessExplicitAppUserModelID("Rogerio.Baixador")
$form.Add_HandleCreated({ $um = 1; [void][Win.Dwm]::DwmSetWindowAttribute($form.Handle, 20, [ref]$um, 4) })

function Perguntar($texto, $botoes = "YesNo", $icone = "Question") {   # com a pergunta aberta, nada começa por fora (ver $carteiro)
    $script:perguntando = $true
    try { [Windows.Forms.MessageBox]::Show($texto, "Rogério Baixador", $botoes, $icone) } finally { $script:perguntando = $false }
}
function Novo($tipo, $props, $pai = $form) { $c = New-Object "Windows.Forms.$tipo" -Property $props; $pai.Controls.Add($c); $c }
function Rotulo($texto, $x, $y) { [void](Novo Label @{ Text = $texto; Location = "$x,$y"; AutoSize = $true; ForeColor = $cor.apagado; Font = Fonte "Consolas" 8.5 }) }
function Botao($texto, $x, $w, $fundo, $frente) {
    $b = Novo Button @{ Text = $texto; Location = "$x,360"; Size = "$w,40"; FlatStyle = "Flat"; BackColor = $fundo; ForeColor = $frente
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
$conectada = Join-Path $dados "extensao-conectada.txt"   # gravado quando chega o primeiro vídeo da extensão
$naLoja    = $false   # vira $true quando o Google aprovar
function Conectar-Extensao {   # diz ao navegador onde está o app (só este usuário, sem administrador)
    foreach ($nav in "Google\Chrome", "Microsoft\Edge") {
        $k = "HKCU:\Software\$nav\NativeMessagingHosts\com.rogerio.baixador"
        if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }
        Set-Item $k "$raiz\com.rogerio.baixador.json"
    }
}
$ext = Novo LinkLabel @{ Text = $(if ($naLoja) { "+ Adicionar extensão" } else { "Conectar extensão" }); Location = "390,50"; Size = "202,20"; TextAlign = "MiddleRight"
                         Font = Fonte "Consolas" 9; LinkBehavior = "HoverUnderline"; LinkColor = $cor.ciano; ActiveLinkColor = $cor.texto }
if (Test-Path $conectada) { $ext.Text = "extensão conectada"; $ext.LinkColor = $cor.apagado }
function Desconectar-Extensao {
    foreach ($nav in "Google\Chrome", "Microsoft\Edge") { Remove-Item "HKCU:\Software\$nav\NativeMessagingHosts\com.rogerio.baixador" -ErrorAction SilentlyContinue }
    Remove-Item $conectada -ErrorAction SilentlyContinue
    $ext.Text = "Conectar extensão"; $ext.LinkColor = $cor.ciano
}
$ext.Add_LinkClicked({
    if (Test-Path "HKCU:\Software\Google\Chrome\NativeMessagingHosts\com.rogerio.baixador") {
        $r = Perguntar "A extensão já está conectada.`n`nSim: conectar de novo`nNão: desconectar" "YesNoCancel"
        if ($r -eq "Cancel") { return }
        if ($r -eq "No") { Desconectar-Extensao; $status.Text = "> pronto: a extensão não fala mais com o app."; return }
    }
    if (-not (Test-Path "$raiz\com.rogerio.baixador.json")) { $status.Text = "> pra usar a extensão, instala o Rogério Baixador de novo."; return }
    Conectar-Extensao
    $status.Text = "> pronto: a extensão já consegue falar com o app."
    if ($naLoja) { Start-Process "https://chromewebstore.google.com/detail/ndbpdjcnfllnmdahbpjolcicgiepmnob"; return }
    if (-not (Test-Path "$raiz\extensao\manifest.json")) { $status.Text = "> a pasta da extensão não está neste PC. Instala o Rogério Baixador de novo, com o instalador novo."; return }
    $status.AppendText("`r`n> copiei a pasta da extensão. No Chrome, clica em Carregar sem compactação e cola (Ctrl+V) no campo Pasta:`r`n$raiz\extensao")
    [Windows.Forms.Clipboard]::SetDataObject("$raiz\extensao", $true, 5, 100)
})

Rotulo "LINK  (um ou vários, um por linha)" 20 90
$txt = Novo TextBox @{ Multiline = $true; ScrollBars = "Vertical"; Location = "20,108"; Size = "570,76"; BorderStyle = "FixedSingle"
                       BackColor = $cor.caixa; ForeColor = $cor.texto; Font = Fonte "Consolas" 10 }
Rotulo "QUALIDADE" 20 194
$qualCb = Novo ComboBox @{ DropDownStyle = "DropDownList"; FlatStyle = "Flat"; Location = "20,212"; Size = "275,28"; BackColor = $cor.card; ForeColor = $cor.texto }
$qualMp4 = "Máxima (até 4K)", "1080p", "720p", "480p"
$qualGif = "Alta (pesado)", "Normal", "Leve", "Perfil do Discord (até 8 MB)"
$qualFoto = "Original", "Grande (até 2048 px)", "Média (até 1080 px)", "Leve (até 720 px)"
[void]$qualCb.Items.AddRange($qualMp4)
Rotulo "FORMATO" 310 194
$fmtCb = Novo ComboBox @{ DropDownStyle = "DropDownList"; FlatStyle = "Flat"; Location = "310,212"; Size = "280,28"; BackColor = $cor.card; ForeColor = $cor.texto }
[void]$fmtCb.Items.AddRange(@("MP4 (vídeo e foto)", "MP3 (áudio)", "WAV (áudio)", "GIF (até 30 segundos)", "Foto (JPG)"))
Rotulo "PEGAR SÓ DE  (ex: 0:05)" 20 246
Rotulo "ATÉ  (ex: 0:12)   vazio = vídeo inteiro" 310 246
function Tempo($x, $w) { Novo TextBox @{ Location = "$x,264"; Size = "$w,26"; BorderStyle = "FixedSingle"; BackColor = $cor.caixa; ForeColor = $cor.texto; Font = Fonte "Consolas" 10 } }
$deCx  = Tempo 20 275
$ateCx = Tempo 310 280
# Link com vários vídeos (perfil, playlist): quantos de cada vez. E a pasta de cada perfil. Fica guardado pra próxima vez.
Rotulo "LINK COM VÁRIOS VÍDEOS  (perfil, playlist)" 20 300
$qtdCb = Novo ComboBox @{ DropDownStyle = "DropDownList"; FlatStyle = "Flat"; Location = "20,318"; Size = "275,28"; BackColor = $cor.card; ForeColor = $cor.texto }
[void]$qtdCb.Items.AddRange(@("Baixar 5 de cada vez", "Baixar 10 de cada vez", "Baixar 20 de cada vez"))
Rotulo "PASTAS" 310 300
$mudar = Novo LinkLabel @{ Text = "mudar onde salva"; Location = "440,298"; Size = "150,18"; TextAlign = "MiddleRight"; Font = Fonte "Consolas" 8.5; LinkBehavior = "HoverUnderline"; LinkColor = $cor.ciano; ActiveLinkColor = $cor.texto }
$dica = New-Object Windows.Forms.ToolTip; $dica.SetToolTip($mudar, "Salvando em: $pasta")
$mudar.Add_LinkClicked({
    $d = New-Object Windows.Forms.FolderBrowserDialog -Property @{ Description = "Onde salvar os vídeos e fotos? (agora: $pasta)"; SelectedPath = $pasta; ShowNewFolderButton = $true }
    if ($d.ShowDialog($form) -ne "OK" -or -not $d.SelectedPath) { return }
    try { New-Item -ItemType Directory -Force $dados | Out-Null; Set-Content -LiteralPath "$dados\pasta.txt" $d.SelectedPath -Encoding UTF8 } catch { }
    $script:pasta = $d.SelectedPath; $dica.SetToolTip($mudar, "Salvando em: $pasta")
    $status.AppendText("`r`n> agora salva em: $pasta")
})
$perfilCx = Novo CheckBox @{ Text = "Separar em pastas por perfil (@nome)"; Location = "310,318"; Size = "280,28"; FlatStyle = "Flat"; ForeColor = $cor.texto; Cursor = "Hand" }
$opcoes = Join-Path $dados "opcoes.txt"   # "quantos perfil", ex: "1 0"
$q, $pf = "$(Get-Content -LiteralPath $opcoes -TotalCount 1 -ErrorAction SilentlyContinue)".Split(' ')
$qtdCb.SelectedIndex = if ($Quantos -in 0..2) { $Quantos } elseif ($q -in "0", "1", "2") { [int]$q } else { 1 }
$perfilCx.Checked = if ($Perfil -in 0, 1) { $Perfil -eq 1 } else { $pf -ne "0" }   # vem ligada; só desliga se a pessoa desligou
function Guardar-Opcoes { if ($Teste) { return }; try { New-Item -ItemType Directory -Force $dados | Out-Null; Set-Content -LiteralPath $opcoes "$($qtdCb.SelectedIndex) $([int]$perfilCx.Checked)" } catch { } }
$qtdCb.Add_SelectedIndexChanged({ Guardar-Opcoes }); $perfilCx.Add_CheckedChanged({ Guardar-Opcoes })

$btn   = Botao "↓   BAIXAR" 20 180 $cor.ciano ([Drawing.Color]::Black)
$btnCt = Botao "✂   CORTAR" 210 140 $cor.card $cor.ciano
$btnCt.FlatAppearance.BorderColor = $cor.ciano
$abrir = Botao "Abrir pasta" 360 120 $cor.card $cor.texto
$upd   = Botao "Atualizar" 490 100 $cor.card $cor.texto
$canc  = Botao "Cancelar" 490 100 $cor.card $cor.laranja   # fica no lugar do Atualizar enquanto baixa
$canc.Visible = $false

# Barra de progresso própria (a do Windows não aceita cor).
$trilho = Novo Panel @{ Location = "20,414"; Size = "570,6"; BackColor = $cor.card }
$enche  = Novo Panel @{ Location = "0,0"; Size = "0,6"; BackColor = $cor.ciano } $trilho
function Barra($pct) { $script:pct = [int]$pct; $enche.Width = [int]($trilho.Width * $script:pct / 100) }

$moldura = Novo Panel @{ Location = "20,430"; Size = "570,178"; BackColor = $cor.caixa; Padding = New-Object Windows.Forms.Padding(10, 8, 6, 8) }
$status = Novo TextBox @{ Multiline = $true; ReadOnly = $true; ScrollBars = "Vertical"; Dock = "Fill"; BorderStyle = "None"
                          BackColor = $cor.caixa; ForeColor = $cor.verde; Font = Fonte "Consolas" 9.5; Text = "> pronto. cola um link aí." } $moldura
function Elo($texto, $x, $w, $lado) { Novo LinkLabel @{ Text = $texto; Location = "$x,615"; Size = "$w,20"; TextAlign = $lado; Font = Fonte "Consolas" 8.5; LinkBehavior = "HoverUnderline"; LinkColor = $cor.apagado; ActiveLinkColor = $cor.texto } }
$rodape = Elo "versão $versao" 20 370 "MiddleLeft"
$copia  = Elo "copiar relatório de erro" 390 202 "MiddleRight"
$copia.Add_LinkClicked({ [Windows.Forms.Clipboard]::SetDataObject((Relatorio), $true, 5, 100); $copia.Text = "copiado! cola na conversa" })
$form.AcceptButton = $btn   # Enter na caixa do link = Baixar
# Tema escuro nativo do Windows: rolagens das caixas e os menus de escolha.
foreach ($c in $txt, $status) { $c.Add_HandleCreated({ param($s) [void][Win.Dwm]::SetWindowTheme($s.Handle, "DarkMode_Explorer", $null) }) }
foreach ($c in $qualCb, $fmtCb, $qtdCb) { $c.Add_HandleCreated({ param($s) [void][Win.Dwm]::SetWindowTheme($s.Handle, "DarkMode_CFD", $null) }) }
$fmtCb.Add_SelectedIndexChanged({   # MP4, GIF e Foto têm qualidades diferentes; áudio não tem
    $lista = switch ($fmtCb.SelectedIndex) { 3 { $qualGif } 4 { $qualFoto } default { $qualMp4 } }
    if ($qualCb.Items[0] -ne $lista[0]) { $qualCb.Items.Clear(); $qualCb.Items.AddRange($lista); $qualCb.SelectedIndex = $(if ($lista -eq $qualFoto) { 0 } else { 1 }) }
    $qualCb.Enabled = $fmtCb.SelectedIndex -in 0, 3, 4
})
$fmtCb.SelectedIndex = $Formato
$qualCb.SelectedIndex = $Qualidade

# ---------- as outras partes do app
. "$PSScriptRoot\motor.ps1"
. "$PSScriptRoot\corte.ps1"

function Ocupado($sim) {
    $canc.Visible = $sim; $upd.Visible = -not $sim
    foreach ($c in $btn, $btnCt, $qualCb, $fmtCb, $deCx, $ateCx, $qtdCb, $perfilCx, $mudar, $upd) { $c.Enabled = -not $sim }
    if (-not $sim) { $qualCb.Enabled = $fmtCb.SelectedIndex -in 0, 3 }
    if ($sim) { $ponto.Text = "●  BAIXANDO"; $ponto.ForeColor = $cor.ciano; $enche.BackColor = $cor.ciano; $btn.BackColor = $cor.borda }
    else { $btn.BackColor = $cor.ciano }
}

function Terminar {
    $timer.Stop()
    Logs-Padrao   # a pasta do último link pode sumir; Corte e Atualizar usam os de sempre
    Ocupado $false
    $tudoOk = $script:falhas.Count -eq 0
    if ($tudoOk) { Limpar-Restos -Tudo }
    Barra 100
    $enche.BackColor = if ($tudoOk) { $cor.verde } else { $cor.laranja }
    $ponto.ForeColor = $enche.BackColor
    $ponto.Text = if ($tudoOk) { "●  CONCLUÍDO" } else { "●  COM ERRO" }
    $status.Text = $script:resultado -join "`r`n"
    $novos = @($txt.Text -split '\s+' | Where-Object { $_ -match '^https?://' -and $script:pedidos -notcontains $_ })   # colados enquanto baixava
    $txt.Text = (@($script:falhas) + @($script:continua) + $novos | Select-Object -Unique) -join "`r`n"   # pra tentar de novo ou continuar a lista
    if ($tudoOk -and "$($deCx.Text)|$($ateCx.Text)" -eq $script:tempos) { $deCx.Text = ""; $ateCx.Text = "" }   # senão o próximo vídeo sairia cortado sem querer
    if ($Teste) {
        if ($Print) { $bmp = New-Object Drawing.Bitmap($form.Width, $form.Height); $form.DrawToBitmap($bmp, (New-Object Drawing.Rectangle 0, 0, $form.Width, $form.Height)); $bmp.Save($Print) }
        [Console]::Out.WriteLine($status.Text); $form.Close()
    }
}

function Cancelar {
    if (-not $timer.Enabled -or $script:etapa -eq "atualizar") { return }
    $timer.Stop()
    foreach ($p in $script:proc, $script:pre.proc) { if ($p -and -not $p.HasExited) { taskkill /PID $p.Id /T /F 2>&1 | Out-Null; [void]$p.WaitForExit(3000) } }
    foreach ($l in @($script:link) + @($script:pre.link) + @($script:fila.ToArray() | ForEach-Object { $_.link }) | Where-Object { $_ }) { if ($script:falhas -notcontains $l) { [void]$script:falhas.Add($l) } }
    $script:fila.Clear(); $script:pre = $null
    Anotar "Cancelado."
    Limpar-Restos -Tudo
    Terminar
    $ponto.Text = "●  CANCELADO"
}

# ---------- eventos ----------
$timer = New-Object Windows.Forms.Timer -Property @{ Interval = 400 }
$script:viuDisco = [datetime]::MinValue
$timer.Add_Tick({
    if (-not $script:proc.HasExited) {
        # Disco quase cheio no meio do trabalho: para, apaga só os pedaços desta janela (Cancelar) e diz o motivo.
        # Olha no máximo a cada 5 s: disco de rede lento não pode prender a janela a cada tique.
        if ($script:etapa -ne "atualizar" -and ((Get-Date) - $script:viuDisco).TotalSeconds -ge 5) {
            $script:viuDisco = Get-Date
            if ((Livre) -lt 1GB -or (Livre $tmp) -lt 1GB) {
                Anotar "ERRO  Parei: sobrou menos de 1 GB livre no disco. Libera espaço e clica em BAIXAR de novo."
                Registrar "parou: menos de 1 GB livre no disco"; Cancelar; return
            }
        }
        if ($script:etapa -eq "baixar") {
            $u = Ultimas $saida 1
            if ($u -match '\[download\]\s+([\d.]+)%') { Barra ([math]::Min(100, [double]$Matches[1])) }
            $diz = if ($u -match '\[download\]\s+([\d.]+)% of\s+~?\s*([\d.]+)(\w)iB at\s+([\d.]+)(\w)iB/s ETA ([\d:]+)') { "$([int][double]$Matches[1])% de $($Matches[2]) $($Matches[3])B, a $($Matches[4]) $($Matches[5])B por segundo. Faltam $($Matches[6])" }
                   elseif ($u -match '^\[(Merger|VideoRemuxer|ExtractAudio|MoveFiles|Fixup)') { "finalizando o arquivo..." }
                   elseif ($u -match '^\[download\]') { "baixando..." }
                   elseif ($u) { "procurando o vídeo..." }
            if ($diz) { $status.Text = "> $($script:prefixo)`r`n> $diz$(if ($script:pre) { "`r`n> e já baixando o próximo link" })" }
        } elseif ($script:etapa -eq "atualizar") {
            Barra (($script:pct + 4) % 101)
        } elseif ($script:etapa -eq "converter") {
            $l = Get-Content $progFF -Tail 15 -ErrorAction SilentlyContinue | Where-Object { $_ -match '^out_time_us=\d+$' } | Select-Object -Last 1
            if ($l -and $script:t.duracao -gt 0) { Barra ([math]::Min(100, ([double]($l -split '=')[1]) / 1e6 / $script:t.duracao * 100)) }
            $status.Text = "> $($script:prefixo)`r`n> convertendo pra mp4 H.264 ($($encoders[$script:onde].nome))... $($script:pct)%$(if ($script:pre) { "`r`n> e já baixando o próximo link" })"
        }
        return
    }
    switch ($script:etapa) { "baixar" { FimDownload } "imagem" { FimImagem } "converter" { FimConversao } "gif" { FimGif } "atualizar" { FimAtualizar } }
})

$btn.Add_Click({
    $pk = $script:pacoteNovo; $script:pacoteNovo = $null   # pack só vale pra este clique, mesmo se ele parar antes de começar
    # Só aceita link http(s) sem aspas: o texto vira argumento de linha de comando.
    $links = @($txt.Text -split '\s+' | Where-Object { $_ -match '^https?://[^"]+$' })
    if (-not $links) { $status.Text = "> isso não parece um link."; return }

    $de = Segundos $deCx.Text; $ate = Segundos $ateCx.Text; $gif = $fmtCb.SelectedIndex -eq 3
    $script:corte = ""
    if ($null -ne $de -or $null -ne $ate) {
        if ($de -eq -1 -or $ate -eq -1) { $status.Text = "> não entendi o tempo. Escreve assim: 0:05"; return }
        $de = [double]$de
        if ($null -eq $ate -and $gif) { $ate = $de + 30 }
        if ($null -ne $ate -and $ate -le $de) { $status.Text = "> o ATÉ tem que ser depois do começo."; return }
        if ($gif -and $ate - $de -gt 30) { $status.Text = "> GIF vai até 30 segundos. Escolhe um pedaço menor."; return }
        $script:corte = "$de-$(if ($null -eq $ate) { 'inf' } else { $ate })"
    }

    $livre = (Livre) / 1GB
    if ($livre -lt 5 -and -not $Teste) {
        $r = Perguntar ("Só {0:N1} GB livres no disco. Baixar mesmo assim?" -f $livre) "YesNo" "Warning"
        if ($r -ne "Yes") { return }
    }
    Comecar $links $fmtCb.SelectedIndex $qualCb.SelectedIndex $null $pk
    $script:tempos = "$($deCx.Text)|$($ateCx.Text)"
})
function Comecar($links, $fmt, $qual, $json, $pacote) {
    $falta = @("yt-dlp", "ffmpeg", "ffprobe", "node" | Where-Object { -not $prog[$_] })   # vale pro BAIXAR, pra extensão e pro Corte
    if ($falta) { $status.Text = "> falta um pedaço do app ($($falta -join ', ')). Instala o Rogério Baixador de novo."; Registrar "falta: $($falta -join ', ')"; return }
    # A tela de Corte já pegou os dados do vídeo: usa eles, em vez de pedir tudo de novo. Os endereços vencem em algumas horas.
    if (-not ($json -and (Test-Path -LiteralPath $json) -and (Get-Item -LiteralPath $json).LastWriteTime -gt (Get-Date).AddHours(-3))) { $json = $null }
    $script:fila = New-Object Collections.Queue
    $script:naFila = New-Object Collections.ArrayList
    $script:pedidos = New-Object Collections.ArrayList
    $script:tempos = $null
    $script:total = 0; $script:numero = 0
    $script:pre = $null; $script:j = $null
    $script:quantos = (5, 10, 20)[$qtdCb.SelectedIndex]; $script:perfil = $perfilCx.Checked
    $script:comecou = $false
    $script:resultado = New-Object Collections.ArrayList
    $script:falhas = New-Object Collections.ArrayList
    $script:continua = New-Object Collections.ArrayList
    Enfileirar $links $fmt $qual $script:corte $json $pacote
    Ocupado $true
    $timer.Start()   # antes do Proximo: se não der nem pra começar, ele mesmo para o relógio
    Proximo
}
$btnCt.Add_Click({ Abrir-Corte ($txt.Text -split '\s+' | Where-Object { $_ -match '^https?://' } | Select-Object -First 1) })

$canc.Add_Click({ Cancelar })
$abrir.Add_Click({ Start-Process explorer.exe "`"$pasta`"" })
# Atualizar: primeiro o motor (yt-dlp), escondido e sem administrador; depois procura versão nova do app.
$upd.Add_Click({
    Ocupado $true
    $canc.Visible = $false; $upd.Visible = $true   # parar no meio estragaria o motor
    $ponto.Text = "●  ATUALIZANDO"
    $status.Text = "> atualizando o motor que baixa os vídeos..."
    if (Test-Path $bin) {
        New-Item -ItemType Directory -Force $motor | Out-Null
        if (-not (Test-Motor)) { Copy-Item "$bin\yt-dlp.exe" $motor -Force }
        Rodar "$motor\yt-dlp.exe" "-U" -Solto
    } else {   # PC sem instalador: o motor veio pelo pip
        Rodar (Get-Command python.exe -CommandType Application | Select-Object -First 1).Source @("-m", "pip", "install", "-U", "--user", "--pre", '"yt-dlp[default]"') -Solto
    }
    $script:etapa = "atualizar"
    $timer.Start()
})
function FimAtualizar {
    $timer.Stop()
    Ocupado $false
    $ok = $script:proc.ExitCode -in 0, 100   # 100 = atualizou e precisou fechar
    $mudo = $false; $v = $null
    # A cópia só passa a valer (o .sha256 do Test-Motor) se responder: um -U que deixou um exe que não roda não prende o app.
    if ($ok -and (Test-Path "$motor\yt-dlp.exe")) {
        $v = Versao-Do "$motor\yt-dlp.exe" 30000
        if ($v) { Set-Content "$motor\yt-dlp.sha256" (Get-FileHash "$motor\yt-dlp.exe").Hash }
        else { Remove-Item "$motor\yt-dlp.sha256" -ErrorAction SilentlyContinue; $ok = $false; $mudo = $true }
    }
    $prog.'yt-dlp' = Achar "yt-dlp"
    if ($ok -and -not $v) { $v = Versao-Do $prog.'yt-dlp' 30000 }   # PC sem instalador: o motor veio pelo pip
    Barra $(if ($ok) { 100 } else { 0 })
    if ($ok) {
        $ponto.Text = "●  PRONTO"; $ponto.ForeColor = $enche.BackColor = $cor.verde
        $status.Text = "> motor em dia (yt-dlp $v)."
        $script:querSaber = $true; Procurar-Versao
    } else {
        Registrar $(if ($mudo) { "motor atualizado não respondeu: continua o de antes" } else { "atualização do motor falhou <<< $(Ultimas $erros 3)" })
        $ponto.Text = "●  COM ERRO"; $ponto.ForeColor = $cor.laranja
        $status.Text = if ($mudo) { "> o motor novo não respondeu, então continuo com o de antes. Tenta Atualizar de novo." } else { "> não deu pra atualizar o motor. Confere a internet e tenta de novo." }
    }
    if ($script:voltaCorte) { $l = $script:voltaCorte; $script:voltaCorte = $null; if ($ok) { Abrir-Corte $l } }   # o pedido veio da tela de Corte
}

# ---------- versão nova do app: o abrir.ps1 procura e confere a assinatura, escondido. Aqui só mostra e pergunta.
function Procurar-Versao([switch]$Baixar) {
    if ($script:busca) { return }
    if (-not (Test-Path "$raiz\abrir.ps1") -or -not (Select-String -Quiet -Pattern 'Procurar' -LiteralPath "$raiz\abrir.ps1")) {   # instalador antigo: quem procura é ele, ao abrir
        if ($script:querSaber) { $status.AppendText("`r`n> sua versão é a $versao. Pra ver se tem outra, fecha o app e abre de novo."); $script:querSaber = $false }
        return
    }
    Remove-Item "$tmp\busca.txt" -ErrorAction SilentlyContinue
    $script:busca = Start-Process powershell -WindowStyle Hidden -PassThru -ArgumentList ("-NoProfile -ExecutionPolicy Bypass -File `"$raiz\abrir.ps1`" -Procurar `"$tmp\busca.txt`"" + $(if ($Baixar) { " -Baixar" }))
}
function Achou-Versao {
    $script:busca = $null
    $r = @(if (Test-Path "$tmp\busca.txt") { Get-Content "$tmp\busca.txt" -Encoding UTF8 })
    $estado, $num = "$($r[0])".Split(' ')
    $diz = switch ($estado) {
        "nova"     { $script:nova = @{ num = $num; mudou = ($r | Select-Object -Skip 1 | ForEach-Object { "- $_" }) -join "`n" }
                     $rodape.Text = "versão $versao  ●  saiu a versão ${num}: clica pra ver"; $rodape.LinkColor = $cor.ciano; "saiu a versão $num do app. Clica ali embaixo pra ver." }
        "igual"    { "o app já está na versão mais nova ($versao)." }
        "recusada" { Registrar "versão nova recusada: assinatura não confere"; "recusei uma versão nova porque a assinatura não é do Rogério. A sua continua normal." }
        "pronta"   {
            if ($timer.Enabled -or -not $script:sinal) { $status.AppendText("`r`n> versão $num pronta: ela abre na próxima vez que você abrir o app."); $script:nova = $null; $rodape.Text = "versão $versao  ●  a $num abre na próxima vez"; return }   # baixando, ou no Corte
            if (Test-Path -LiteralPath "$raiz\Rogerio Baixador.exe") { Start-Process "$raiz\Rogerio Baixador.exe" }   # lançador (instalador 12+)
            else { Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass", "-File", "`"$raiz\abrir.ps1`"" }   # o segundo Hidden é necessário: sem ele o Windows esconde também a janela do app
            Atender $false; $form.Close(); return
        }
        default    { "não consegui ver se tem versão nova do app. A sua ($versao) continua funcionando." }
    }
    if ($script:querSaber) { $status.AppendText("`r`n> $diz"); $script:querSaber = $false }
}
$rodape.Add_LinkClicked({
    if (-not $script:nova) { $status.Text = "> procurando versão nova..."; $script:querSaber = $true; Procurar-Versao; return }
    if ($timer.Enabled) { $status.AppendText("`r`n> termina o download primeiro, depois atualiza."); return }
    $r = Perguntar "Você tem a versão $versao. Saiu a versão $($script:nova.num).`n`nO que mudou:`n$($script:nova.mudou)`n`nAtualizar agora? O app fecha e abre de novo."
    if ($r -eq "Yes") { $status.Text = "> baixando a versão nova..."; $script:querSaber = $true; Procurar-Versao -Baixar }
})

# ---------- vídeos que a extensão manda com o app já aberto: a ponte deixa um arquivo em $entrada, e eles entram na fila
$entrada = Join-Path $dados "entrada"
function Atender($sim) {   # o "sinal" diz pra ponte que esta janela está recebendo
    if ($sim -and -not $script:sinal) { $script:sinal = New-Object Threading.Mutex $false, "Local\RogerioBaixador" }
    elseif (-not $sim -and $script:sinal) { $script:sinal.Dispose(); $script:sinal = $null }
}
function Receber {
    foreach ($f in @(Get-ChildItem -LiteralPath $entrada -Filter *.json -ErrorAction SilentlyContinue | Sort-Object LastWriteTime)) {
        $meu = "$tmp\pedido.txt"
        try { Move-Item -LiteralPath $f.FullName $meu -Force -ErrorAction Stop } catch { continue }   # outra janela pegou
        if ($f.LastWriteTime -lt (Get-Date).AddMinutes(-1)) { continue }   # sobrou de um app que fechou
        $m = try { Get-Content $meu -Raw -Encoding UTF8 | ConvertFrom-Json } catch { }
        $links = @($m.links | Where-Object { $_ -is [string] -and $_ -match '^https?://[^"\s\\]+$' } | Select-Object -First 40)
        if (-not $links -or $m.formato -notin 0..3 -or $m.qualidade -notin 0..3) { continue }
        foreach ($l in $links) { $script:daExtensao[$l] = if ($m.loja) { "loja" } else { "livre" } }
        New-Item -ItemType Directory -Force $dados | Out-Null; Set-Content $conectada "ok"
        # pack: organiza por perfil; solto: fica na pasta dos vídeos; nenhum dos dois: vale a caixinha
        $pk = if ($m.pacote -is [bool] -and $m.pacote) { Nome-Pacote } elseif ($m.solto -is [bool] -and $m.solto) { $false }
        if ($timer.Enabled) { Enfileirar $links $m.formato $m.qualidade "" $null $pk; if ($script:comecou) { Adiantar }; continue }
        if ($form.WindowState -eq "Minimized") { $form.WindowState = "Normal" }
        $form.TopMost = $true; $form.TopMost = $false
        $script:corte = ""; Comecar $links $m.formato $m.qualidade $null $pk
    }
}
$carteiro = New-Object Windows.Forms.Timer -Property @{ Interval = 300 }
$carteiro.Add_Tick({
    if ($script:perguntando) { return }
    if ($script:busca -and $script:busca.HasExited) { Achou-Versao }
    if ($script:sinal -and -not ($timer.Enabled -and $script:etapa -eq "atualizar")) { Receber }
})

$form.Add_Shown({
    Remove-Item "$PSScriptRoot\abrindo" -ErrorAction SilentlyContinue   # avisa o abrir.ps1 que esta versão abriu direito
    if (-not $Teste) { Atender $true; $carteiro.Start(); Procurar-Versao }
    if ($Corte) { Abrir-Corte $Corte; return }
    if ($Trecho) { $deCx.Text, $ateCx.Text = $Trecho.Split('-') }
    if ($Pacote) { $script:pacoteNovo = Nome-Pacote } elseif ($Solto) { $script:pacoteNovo = $false }   # da extensão: o BAIXAR organiza (ou não) por perfil e esquece depois
    if ($Teste) { $txt.Text = $Teste; $btn.PerformClick(); return }
    $form.TopMost = $true; $form.TopMost = $false; $form.Activate()   # vem pra frente do navegador
    if ($Url) {
        $Url -split '\s+' | ForEach-Object { $script:daExtensao[$_] = if ($env:BAIXADOR_YOUTUBE) { "livre" } else { "loja" } }
        New-Item -ItemType Directory -Force $dados | Out-Null; Set-Content $conectada "ok"
        $txt.Text = $Url -replace '\s+', "`r`n"; $btn.PerformClick(); return
    }
    # Se já tem link copiado, cola sozinho.
    $clip = [Windows.Forms.Clipboard]::GetText()
    if ($clip -match '^\s*(https?://\S+\s*)+$') { $txt.Text = $clip.Trim() }
    $txt.Focus()
})

[void]$form.ShowDialog()
Atender $false
if ($script:filtro -and -not $script:filtro.HasExited) { $script:filtro.Kill() }
# Fechou no meio: para o download e a conversão. A atualização do motor termina, senão ele ficaria quebrado.
if ($script:proc -and -not $script:proc.HasExited -and $script:etapa -ne "atualizar") {
    taskkill /PID $script:proc.Id /T /F 2>&1 | Out-Null
    [void]$script:proc.WaitForExit(3000)
}
if ($script:pre.proc -and -not $script:pre.proc.HasExited) { taskkill /PID $script:pre.proc.Id /T /F 2>&1 | Out-Null; [void]$script:pre.proc.WaitForExit(3000) }   # o próximo, que já estava baixando
for ($i = 0; $i -lt 10 -and (Test-Path -LiteralPath $tmp); $i++) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue; if (Test-Path $tmp) { Start-Sleep -Milliseconds 300 } }
try { [IO.Directory]::Delete((Split-Path $tmp)) } catch { }   # só sai se estiver vazia: outra janela pode estar usando
