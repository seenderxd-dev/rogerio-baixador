# Rogério Baixador, tela de Corte. Aberto pelo baixador.ps1.
# ---------- CORTE: vê o vídeo, arrasta na timeline e salva só aquele pedaço ----------
# $ct = estado da tela; $w = peças da tela. Os tempos são sempre em segundos do vídeo.
$longo = 900   # link maior que isso não é baixado inteiro: a tela busca só o pedaço que a pessoa está olhando
$limiteLive = 26 * 3600   # depois disso o ffmpeg se perde: o relógio do vídeo HLS dá a volta
$xamlCorte = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Rogério Baixador - Corte" Width="1080" Height="760" MinWidth="880" MinHeight="600" Background="#0D1117" Foreground="#E6EDF3"
        FontFamily="Segoe UI" FontSize="14" AllowDrop="True" WindowStartupLocation="CenterScreen" UseLayoutRounding="True">
  <Window.Resources>
    <Style x:Key="B" TargetType="Control"><Setter Property="Cursor" Value="Hand"/><Setter Property="Foreground" Value="#E6EDF3"/><Setter Property="FocusVisualStyle"><Setter.Value><Style><Setter Property="Control.Template"><Setter.Value><ControlTemplate><Rectangle Margin="-3" RadiusX="14" RadiusY="14" Stroke="White" StrokeThickness="2"/></ControlTemplate></Setter.Value></Setter></Style></Setter.Value></Setter></Style>
    <Style TargetType="Button" BasedOn="{StaticResource B}">
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <ContentPresenter x:Name="c" RenderTransformOrigin=".5,.5"><ContentPresenter.RenderTransform><ScaleTransform/></ContentPresenter.RenderTransform></ContentPresenter>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="c" Property="RenderTransform"><Setter.Value><ScaleTransform ScaleX="1.07" ScaleY="1.07"/></Setter.Value></Setter></Trigger>
          <Trigger Property="IsPressed" Value="True"><Setter TargetName="c" Property="RenderTransform"><Setter.Value><ScaleTransform ScaleX=".94" ScaleY=".94"/></Setter.Value></Setter></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="c" Property="Opacity" Value=".35"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="RadioButton" BasedOn="{StaticResource B}">
      <Setter Property="Margin" Value="0,0,10,0"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="14" BorderThickness="2" BorderBrush="#30363D" Background="#161B22" Padding="8,7,16,7"><ContentPresenter x:Name="c" Opacity=".5"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="c" Property="Opacity" Value=".85"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#00D5F5"/><Setter TargetName="c" Property="Opacity" Value="1"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
  </Window.Resources>
  <Grid Margin="20,16,20,16">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="Auto"/><RowDefinition Height="204"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>

    <Grid x:Name="topo" Margin="0,0,0,12"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <Border CornerRadius="12" Background="#080B10" BorderBrush="#30363D" BorderThickness="2" Height="46"><Grid>
        <TextBlock x:Name="dica" Text="cola o link do vídeo aqui" Foreground="#7D8590" VerticalAlignment="Center" Margin="16,0" FontSize="15"/>
        <TextBox x:Name="link" Background="Transparent" BorderThickness="0" Foreground="#E6EDF3" CaretBrush="#00D5F5" VerticalContentAlignment="Center" Padding="12,0" FontSize="15"/></Grid></Border>
      <Button x:Name="vai" Grid.Column="1" Margin="10,0,0,0"><Border CornerRadius="12" Background="#00D5F5" Height="46" Padding="20,0"><TextBlock Text="ABRIR" Foreground="#0B0E14" FontWeight="Bold" VerticalAlignment="Center"/></Border></Button>
      <Button x:Name="doPc" Grid.Column="2" Margin="10,0,0,0" ToolTip="Abrir um vídeo do seu PC"><StackPanel Orientation="Horizontal">[[pasta]]<TextBlock Text="do PC" VerticalAlignment="Center" Margin="9,0,0,0"/></StackPanel></Button>
    </Grid>

    <Border Grid.Row="1" CornerRadius="16" Background="#05070A" BorderBrush="#1C2229" BorderThickness="2"><Grid ClipToBounds="True" Margin="4">
      <MediaElement x:Name="vid" LoadedBehavior="Manual" UnloadedBehavior="Close" ScrubbingEnabled="True" Stretch="Uniform"/>
      <Image x:Name="foto" Stretch="Uniform" Visibility="Collapsed"/>
      <StackPanel x:Name="aviso" VerticalAlignment="Center" HorizontalAlignment="Center">
        <Viewbox x:Name="cara" Height="110"><Canvas Width="1024" Height="1024">[[logo]]</Canvas></Viewbox>
        <TextBlock x:Name="avisoT" Text="Arrasta um vídeo pra cá" FontSize="24" FontWeight="SemiBold" HorizontalAlignment="Center" TextAlignment="Center" TextWrapping="Wrap" MaxWidth="640" Margin="0,16,0,0"/>
        <TextBlock x:Name="avisoP" TextAlignment="Center" TextWrapping="Wrap" MaxWidth="640" Text="ou cola um link ali em cima" Foreground="#7D8590" FontSize="15" HorizontalAlignment="Center" Margin="0,4,0,0"/>
        <Border x:Name="cargaT" Width="300" Height="8" CornerRadius="4" Background="#161B22" Margin="0,18,0,0" Visibility="Hidden"><Border x:Name="carga" Height="8" CornerRadius="4" Background="#00D5F5" HorizontalAlignment="Left" Width="0"/></Border>
        <Button x:Name="grava" Visibility="Collapsed" HorizontalAlignment="Center"><Border CornerRadius="12" Background="#00D5F5" Height="46" Padding="22,0"><TextBlock Text="●   GRAVAR DA TELA" Foreground="#0B0E14" FontWeight="Bold" VerticalAlignment="Center"/></Border></Button>
        <Button x:Name="atualiza" Visibility="Collapsed" HorizontalAlignment="Center"><Border CornerRadius="12" Background="#00D5F5" Height="46" Padding="22,0"><TextBlock Text="ATUALIZAR E TENTAR DE NOVO" Foreground="#0B0E14" FontWeight="Bold" VerticalAlignment="Center"/></Border></Button>
      </StackPanel>
      <Border x:Name="espera" Background="#CC0B0E14" CornerRadius="10" Padding="12,6" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="12" Visibility="Collapsed"><TextBlock Text="buscando essa parte..." Foreground="#00D5F5"/></Border>
    </Grid></Border>

    <Grid x:Name="ferr" Grid.Row="2" Margin="0,12,0,8" IsEnabled="False">
      <TextBlock x:Name="hora" FontFamily="Consolas" FontSize="20" VerticalAlignment="Center" Foreground="#E6EDF3"/>
      <StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
        <Button x:Name="ini" ToolTip="O corte começa onde a agulha está (tecla I)"><StackPanel Orientation="Horizontal"><TextBlock Text="começa aqui" VerticalAlignment="Center" Margin="0,0,9,0" Foreground="#9AA4AF"/>[[inicio]]</StackPanel></Button>
        <Button x:Name="play" AutomationProperties.Name="Tocar ou pausar" Margin="18,0" ToolTip="Tocar (barra de espaço)"><Grid><Grid x:Name="icPlay">[[play]]</Grid><Grid x:Name="icPause" Visibility="Hidden">[[pause]]</Grid></Grid></Button>
        <Button x:Name="fim" ToolTip="O corte acaba onde a agulha está (tecla O)"><StackPanel Orientation="Horizontal">[[final]]<TextBlock Text="acaba aqui" VerticalAlignment="Center" Margin="9,0,0,0" Foreground="#9AA4AF"/></StackPanel></Button>
      </StackPanel>
      <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
        <Button x:Name="perto" AutomationProperties.Name="Ver de perto" ToolTip="Ver de perto o pedaço escolhido">[[perto]]</Button>
        <Button x:Name="tudo" AutomationProperties.Name="Ver o vídeo inteiro" Margin="10,0,0,0" ToolTip="Ver o vídeo inteiro">[[tudo]]</Button>
      </StackPanel>
    </Grid>

    <Border Grid.Row="3" CornerRadius="14" Background="#080B10" BorderBrush="#1C2229" BorderThickness="2">
      <Canvas x:Name="tl" Focusable="True" FocusVisualStyle="{x:Null}" Background="Transparent" ClipToBounds="True" IsEnabled="False">
        <Canvas x:Name="regua"/>
        <Canvas x:Name="fita" Canvas.Top="34" Height="80" ClipToBounds="True"/>
        <Rectangle x:Name="onda" Canvas.Top="118" Height="46" Fill="#10241F"/>
        <Rectangle x:Name="escE" Canvas.Top="34" Height="130" Fill="#8C080B10"/>
        <Rectangle x:Name="escD" Canvas.Top="34" Height="130" Fill="#8C080B10"/>
        <Border x:Name="sel" Canvas.Top="31" Height="136" BorderBrush="#00D5F5" BorderThickness="0,4,0,4" Background="#01000000"/>
        <Border x:Name="pE" Canvas.Top="31" Width="20" Height="136" CornerRadius="10,0,0,10" Background="#00D5F5"><Path Data="M0,0 V30 M6,0 V30" Stroke="#0B0E14" StrokeThickness="3" StrokeStartLineCap="Round" StrokeEndLineCap="Round" VerticalAlignment="Center" HorizontalAlignment="Center"/></Border>
        <Border x:Name="pD" Canvas.Top="31" Width="20" Height="136" CornerRadius="0,10,10,0" Background="#00D5F5"><Path Data="M0,0 V30 M6,0 V30" Stroke="#0B0E14" StrokeThickness="3" StrokeStartLineCap="Round" StrokeEndLineCap="Round" VerticalAlignment="Center" HorizontalAlignment="Center"/></Border>
        <Border x:Name="bolha" Canvas.Top="126" CornerRadius="10" Background="#00D5F5" Padding="10,2"><TextBlock x:Name="bolhaT" Foreground="#0B0E14" FontWeight="Bold"/></Border>
        <Canvas x:Name="ag"><Rectangle Canvas.Left="-1.5" Canvas.Top="16" Width="3" Height="153" Fill="White" RadiusX="1.5" RadiusY="1.5"/>
          <Path Data="M-5,2 H5 V13 H11 L0,25 L-11,13 H-5 Z" Fill="White" Stroke="White" StrokeThickness="3" StrokeLineJoin="Round"/></Canvas>
        <Rectangle x:Name="trilha" Canvas.Top="181" Height="10" RadiusX="5" RadiusY="5" Fill="#161B22"/>
        <Rectangle x:Name="mini" Canvas.Top="181" Height="10" Fill="#00D5F5" RadiusX="3" RadiusY="3"/>
        <Border x:Name="janela" Canvas.Top="178" Height="16" CornerRadius="8" BorderBrush="#7D8590" BorderThickness="3" Background="#307D8590"/>
      </Canvas>
    </Border>

    <Grid Grid.Row="4" Margin="0,14,0,0"><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <StackPanel x:Name="tipos" Orientation="Horizontal">
        <RadioButton x:Name="fVideo" IsChecked="True"><StackPanel Orientation="Horizontal">[[video]]<TextBlock Text="Vídeo" FontWeight="SemiBold" FontSize="16" VerticalAlignment="Center" Margin="10,0,0,0"/></StackPanel></RadioButton>
        <RadioButton x:Name="fGif"><StackPanel Orientation="Horizontal">[[gif]]<TextBlock Text="GIF" FontWeight="SemiBold" FontSize="16" VerticalAlignment="Center" Margin="10,0,0,0"/></StackPanel></RadioButton>
        <RadioButton x:Name="fDisc" ToolTip="GIF leve, que cabe no perfil do Discord"><StackPanel Orientation="Horizontal">[[disc]]<TextBlock Text="GIF Discord" FontWeight="SemiBold" FontSize="16" VerticalAlignment="Center" Margin="10,0,0,0"/></StackPanel></RadioButton>
        <RadioButton x:Name="fSom"><StackPanel Orientation="Horizontal">[[som]]<TextBlock Text="Só o som" FontWeight="SemiBold" FontSize="16" VerticalAlignment="Center" Margin="10,0,0,0"/></StackPanel></RadioButton>
      </StackPanel>
      <TextBlock x:Name="msg" Cursor="Hand" Grid.Column="1" VerticalAlignment="Center" TextWrapping="Wrap" Margin="4,0,12,0" MaxHeight="58" TextTrimming="CharacterEllipsis" Foreground="#39FF88"/>
      <Button x:Name="salvar" AutomationProperties.Name="Salvar" Grid.Column="2" IsEnabled="False"><Border CornerRadius="16" Background="#00D5F5" Height="58" Width="206" ClipToBounds="True"><Grid>
        <Border x:Name="enche" Background="#FFFFFF" Opacity=".55" CornerRadius="16" HorizontalAlignment="Left" Width="0"/>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><Viewbox Width="40"><Canvas Width="760" Height="560">[[salvar]]</Canvas></Viewbox>
          <TextBlock x:Name="salvarT" Text="SALVAR" Foreground="#0B0E14" FontWeight="Bold" FontSize="20" VerticalAlignment="Center" Margin="12,0,0,0"/></StackPanel></Grid></Border></Button>
    </Grid>
  </Grid>
</Window>
'@

# Ícones no estilo do logo: bloco ciano, forma preta grossa e um detalhe branco.
$P = 'Stroke="#0B0E14" StrokeLineJoin="Round" StrokeStartLineCap="Round" StrokeEndLineCap="Round"'
$seta = '<Path Data="M{0},4 V14 M{1},12 L{0},17 L{2},12 Z" Stroke="White" Fill="White" StrokeThickness="3" StrokeLineJoin="Round" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>'
$lente = "<Ellipse Canvas.Left=`"3`" Canvas.Top=`"3`" Width=`"14`" Height=`"14`" Fill=`"#0B0E14`"/><Path Data=`"M15,15 L20,20`" $P StrokeThickness=`"4`"/>"
$caixa = "<Rectangle Canvas.Left=`"2`" Canvas.Top=`"4`" Width=`"20`" Height=`"16`" RadiusX=`"4`" RadiusY=`"4`" Fill=`"#0B0E14`"/>"
$bigode = 'M514,722 C470,660 384,664 330,714 C276,762 196,742 178,640 C176,628 160,628 156,642 C120,790 236,872 354,858 C436,850 494,812 514,776 Z'
$setaLogo = '<Path Data="M480,392 H544 V548 H612 L512,652 L412,548 H480 Z" Fill="White" Stroke="White" StrokeThickness="30" StrokeLineJoin="Round"/>'
$bigodes = "<Path Data=`"$bigode`" Fill=`"#0B0E14`"/><Path Data=`"$bigode`" Fill=`"#0B0E14`"><Path.RenderTransform><MatrixTransform Matrix=`"-1,0,0,1,1024,0`"/></Path.RenderTransform></Path>"
$oculos = 'M150,300 H478 L466,408 Q452,500 356,500 H292 Q182,500 166,404 Z'
$icones = @{
    play   = '<Ellipse Canvas.Left="1" Canvas.Top="1" Width="22" Height="22" Fill="#0B0E14"/><Path Data="M10,8 L16.5,12 L10,16 Z" Fill="White" Stroke="White" StrokeThickness="2.4" StrokeLineJoin="Round"/>'
    pause  = '<Ellipse Canvas.Left="1" Canvas.Top="1" Width="22" Height="22" Fill="#0B0E14"/><Path Data="M9,8.5 V15.5 M15,8.5 V15.5" Stroke="White" StrokeThickness="3.2" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>'
    inicio = "<Path Data=`"M9,4 H5 V20 H9`" $P StrokeThickness=`"4`"/>" + ($seta -f '17', '13.5', '20.5')
    final  = "<Path Data=`"M15,4 H19 V20 H15`" $P StrokeThickness=`"4`"/>" + ($seta -f '7', '3.5', '10.5')
    perto  = $lente + '<Path Data="M10,7 V13 M7,10 H13" Stroke="White" StrokeThickness="2.4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>'
    tudo   = $lente + '<Path Data="M7,10 H13" Stroke="White" StrokeThickness="2.4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>'
    pasta  = "<Path Data=`"M3.5,18.5 V6 H9.5 L11.5,8.5 H20.5 V18.5 Z`" Fill=`"#0B0E14`" $P StrokeThickness=`"3`"/><Path Data=`"M10,11 L15,13.7 L10,16.4 Z`" Fill=`"White`" Stroke=`"White`" StrokeThickness=`"1.6`" StrokeLineJoin=`"Round`"/>"
    video  = $caixa + '<Path Data="M10,8.5 L16,12 L10,15.5 Z" Fill="White" Stroke="White" StrokeThickness="1.8" StrokeLineJoin="Round"/>'
    gif    = $caixa + '<TextBlock Canvas.Left="4" Canvas.Top="5.4" Text="GIF" Foreground="White" FontWeight="Black" FontSize="9.6"/>'
    disc   = "<Path Data=`"M5,19 C1,14 3,6 7,5.5 L17,5.5 C21,6 23,14 19,19 L16,16.5 H8 Z`" Fill=`"#0B0E14`" $P StrokeThickness=`"1.5`"/><Path Data=`"M9,11 V13 M15,11 V13`" Stroke=`"White`" StrokeThickness=`"3`" StrokeStartLineCap=`"Round`" StrokeEndLineCap=`"Round`"/>"
    som    = "<Path Data=`"M9,17 V6.5 L18,5 V15.5`" $P StrokeThickness=`"3.4`"/><Ellipse Canvas.Left=`"3`" Canvas.Top=`"13.5`" Width=`"8`" Height=`"7`" Fill=`"#0B0E14`"/><Ellipse Canvas.Left=`"12`" Canvas.Top=`"12`" Width=`"8`" Height=`"7`" Fill=`"#0B0E14`"/><Path Data=`"M5.5,16.4 L7,15.4 M14.5,14.9 L16,13.9`" Stroke=`"White`" StrokeThickness=`"1.8`" StrokeStartLineCap=`"Round`" StrokeEndLineCap=`"Round`"/>"
}
foreach ($n in @($icones.Keys)) {
    $t = if ($n -in "play", "pause") { 56 } else { 42 }
    $xamlCorte = $xamlCorte.Replace("[[$n]]", "<Border Width=`"$t`" Height=`"$t`" CornerRadius=`"$([int]($t * .27))`" Background=`"#00D5F5`"><Viewbox Margin=`"$([int]($t * .12))`"><Canvas Width=`"24`" Height=`"24`">$($icones[$n])</Canvas></Viewbox></Border>")
}
$xamlCorte = $xamlCorte.Replace("[[salvar]]", "<Canvas Canvas.Left=`"-132`" Canvas.Top=`"-340`">$setaLogo$bigodes</Canvas>").Replace("[[logo]]",
    "<Rectangle Width=`"1024`" Height=`"1024`" RadiusX=`"232`" RadiusY=`"232`" Fill=`"#00D5F5`"/><Path Data=`"M196,220 H410 M616,192 Q724,86 838,182`" $P StrokeThickness=`"46`"/><Path Data=`"$oculos`" Fill=`"#0B0E14`"/><Path Data=`"$oculos`" Fill=`"#0B0E14`"><Path.RenderTransform><MatrixTransform Matrix=`"-1,0,0,1,1024,0`"/></Path.RenderTransform></Path><Rectangle Canvas.Left=`"440`" Canvas.Top=`"288`" Width=`"144`" Height=`"46`" Fill=`"#0B0E14`"/>$setaLogo$bigodes")

$margem = 26   # folga nas pontas da timeline, pra sempre dar pra pegar as alças
function Prende($v, $min, $max) { [math]::Max([double]$min, [math]::Min([double]$max, [double]$v)) }
function Largura { [math]::Max(100, $w.tl.ActualWidth - 2 * $margem) }
function Xis($t) { $margem + ($t - $ct.v0) / ($ct.v1 - $ct.v0) * (Largura) }
function Quando($x) { Prende ($ct.v0 + ($x - $margem) / (Largura) * ($ct.v1 - $ct.v0)) 0 $ct.dur }
function Poe($peca, $x, $larg) { [Windows.Controls.Canvas]::SetLeft($peca, $x); if ($null -ne $larg) { $peca.Width = [math]::Max(0, $larg) } }
function Relogio($t, $casas = 0) {
    $t = [math]::Round($t, $casas); $h = [math]::Floor($t / 3600); $m = [math]::Floor($t % 3600 / 60); $s = $t % 60
    $(if ($h) { "${h}:" + $m.ToString("00") } else { "$m" }) + ":" + $s.ToString($(if ($casas) { "00.0" } else { "00" })).Replace(".", ",")
}

# O que muda a cada arrasto: alças, agulha e tempos.
function Desenha {
    $a = Xis $ct.ini; $b = Xis $ct.fim; $tam = $w.tl.ActualWidth
    Poe $w.escE 0 $a; Poe $w.escD $b ($tam - $b); Poe $w.sel $a ($b - $a); Poe $w.pE ($a - 20); Poe $w.pD $b; Poe $w.ag (Xis $ct.pos)
    $w.bolhaT.Text = $(if (-not $ct.sabe) { "←  arrasta as pontas  →     " }) + $(if ($ct.fim - $ct.ini -lt 60) { [math]::Round($ct.fim - $ct.ini, 1).ToString("0.0").Replace(".", ",") + " s" } else { Relogio ($ct.fim - $ct.ini) })
    $w.bolha.Measure((New-Object Windows.Size 999, 99)); Poe $w.bolha (($a + $b - $w.bolha.DesiredSize.Width) / 2)
    $w.hora.Text = "$(Relogio $ct.pos 1)  /  $(Relogio $ct.dur)"
    Poe $w.trilha $margem (Largura)
    Poe $w.mini ($margem + $ct.ini / $ct.dur * (Largura)) ([math]::Max(4, ($ct.fim - $ct.ini) / $ct.dur * (Largura)))
    Poe $w.janela ($margem + $ct.v0 / $ct.dur * (Largura)) ([math]::Max(30, ($ct.v1 - $ct.v0) / $ct.dur * (Largura)))
}
# O que só muda com o zoom: régua, imagens e som.
function DesenhaFita {
    $faixa = $ct.v1 - $ct.v0
    $w.regua.Children.Clear()
    $passo = 1, 2, 5, 10, 15, 30, 60, 120, 300, 600, 900, 1800, 3600, 7200 | Where-Object { $_ / $faixa * (Largura) -ge 90 } | Select-Object -First 1
    if (-not $passo) { $passo = [math]::Ceiling($faixa / 7200) * 1800 }
    for ($t = [math]::Ceiling($ct.v0 / $passo) * $passo; $t -le $ct.v1 - $faixa * .03; $t += $passo) {
        $l = New-Object Windows.Controls.TextBlock -Property @{ Text = "| " + (Relogio $t); Foreground = "#7D8590"; FontFamily = "Consolas"; FontSize = 12 }
        [Windows.Controls.Canvas]::SetTop($l, 9); Poe $l (Xis $t); [void]$w.regua.Children.Add($l)
    }
    Poe $w.fita 0 $w.tl.ActualWidth
    $w.fita.Children.Clear(); $ct.faltam = @()
    $cada = $ct.dur * [math]::Max(56, 80 * $ct.prop) / (Largura)      # segundos de cada imagem com o vídeo inteiro na tela
    while ($cada / $faixa * (Largura) -gt 1.5 * [math]::Max(56, 80 * $ct.prop)) { $cada /= 2 }
    for ($i = [math]::Floor($ct.v0 / $cada); $i * $cada -lt [math]::Min($ct.v1, $ct.dur); $i++) {
        $t = [math]::Round([math]::Min(($i + .5) * $cada, $ct.dur - .1), 2)
        if (-not $ct.fotos.ContainsKey($t)) { $ct.faltam += $t }
        $x = Xis ($i * $cada)
        $im = New-Object Windows.Controls.Border -Property @{ Height = 80; BorderBrush = "#080B10"; BorderThickness = "0,0,1,0"; Background = "#161B22" }
        $f = Foto $t
        if ($f) { $im.Background = New-Object Windows.Media.ImageBrush -Property @{ ImageSource = $f; Stretch = "UniformToFill" } }
        Poe $im $x ((Xis ([math]::Min(($i + 1) * $cada, $ct.dur))) - $x); [void]$w.fita.Children.Add($im)
    }
    if ($ct.onda) {
        Poe $w.onda (Xis $ct.v0) (Largura)
        $w.onda.Fill = New-Object Windows.Media.ImageBrush -Property @{ ImageSource = $ct.onda; Stretch = "Fill"; Viewbox = (New-Object Windows.Rect ($ct.v0 / $ct.dur), 0, ($faixa / $ct.dur), 1) }
    } else { Poe $w.onda (Xis $ct.v0) (Largura); $w.onda.Fill = "#0E1A1C" }
    Desenha
}
function Foto($t) {   # a imagem mais perto desse tempo entre as que já chegaram
    $melhor = $null; $d = [double]::MaxValue
    foreach ($k in $ct.fotos.Keys) { $x = [math]::Abs($k - $t); if ($x -lt $d -and $ct.fotos[$k]) { $d = $x; $melhor = $ct.fotos[$k] } }
    $melhor
}
function Olhar($de, $ate, [switch]$Suave) {   # muda o zoom
    $faixa = Prende ($ate - $de) ([math]::Min(1, $ct.dur)) $ct.dur
    $de = Prende $de 0 ($ct.dur - $faixa)
    if ($Suave) { $ct.indo = $de, ($de + $faixa); return }
    $ct.indo = $null; $ct.v0 = $de; $ct.v1 = $de + $faixa
    DesenhaFita
}

# ---------- arrastar ----------
function Pega($x, $y) {
    $a = Xis $ct.ini; $b = Xis $ct.fim; $n = Xis $ct.pos
    $ct.x0 = $x; $ct.t0 = Quando $x; $ct.antes = $ct.ini, $ct.fim, $ct.v0, $ct.v1; $ct.mexeu = $false
    $ct.mao = if ($y -ge 172) {
        $j = [Windows.Controls.Canvas]::GetLeft($w.janela); $k = $j + $w.janela.Width
        if ([math]::Abs($x - $j) -le 10) { "zoomE" } elseif ([math]::Abs($x - $k) -le 10) { "zoomD" } elseif ($x -gt $j -and $x -lt $k) { "rolar" }
        else { $m = ($ct.v1 - $ct.v0) / 2; $c = ($x - $margem) / (Largura) * $ct.dur; Olhar ($c - $m) ($c + $m); $ct.antes = $ct.ini, $ct.fim, $ct.v0, $ct.v1; "rolar" }
    } elseif ($y -lt 30) { "agulha" }
    elseif ($x -ge $a - 26 -and $x -le $a + [math]::Min(5, ($b - $a) / 2)) { "inicio" }
    elseif ($x -ge $b - [math]::Min(5, ($b - $a) / 2) -and $x -le $b + 26) { "final" }
    elseif ([math]::Abs($x - $n) -le 7) { "agulha" }
    elseif ($x -gt $a -and $x -lt $b) { "mover" } else { "novo" }
    if ($ct.mao -notin "zoomE", "zoomD", "rolar") { Parar }
    if ($ct.mao -eq "agulha") { Ir $ct.t0 }
}
function Arrasta($x) {
    if (-not $ct.mao) { return }
    if ([math]::Abs($x - $ct.x0) -gt 4) { $ct.mexeu = $true }
    if (-not $ct.mexeu) { return }
    if ($ct.mao -in "inicio", "final", "novo") { $ct.sabe = $true }   # já aprendeu: a dica some
    $t = Quando $x; $min = .2; $gif = if (EhGif) { 30 } else { 1e9 }
    switch ($ct.mao) {
        "agulha" { Ir $t }
        "inicio" { $ct.ini = Prende $t ([math]::Max(0, $ct.fim - $gif)) ($ct.fim - $min); Ir $ct.ini }
        "final"  { $ct.fim = Prende $t ($ct.ini + $min) ([math]::Min($ct.dur, $ct.ini + $gif)); Ir $ct.fim }
        "mover"  { $tam = $ct.antes[1] - $ct.antes[0]; $ct.ini = Prende ($ct.antes[0] + $t - $ct.t0) 0 ($ct.dur - $tam); $ct.fim = $ct.ini + $tam; Ir $ct.ini }
        "novo"   {
            $t = Prende $t ($ct.t0 - $gif) ($ct.t0 + $gif)
            $ct.ini = Prende ([math]::Min($t, $ct.t0)) 0 ($ct.dur - $min); $ct.fim = [math]::Max([math]::Max($t, $ct.t0), $ct.ini + $min); Ir $t
        }
        default {
            $d = ($x - $ct.x0) / (Largura) * $ct.dur
            if ($ct.mao -eq "rolar") { Olhar ($ct.antes[2] + $d) ($ct.antes[3] + $d) }
            elseif ($ct.mao -eq "zoomE") { Olhar (Prende ($ct.antes[2] + $d) 0 ($ct.antes[3] - 1)) $ct.antes[3] }
            else { Olhar $ct.antes[2] (Prende ($ct.antes[3] + $d) ($ct.antes[2] + 1) $ct.dur) }
        }
    }
    Desenha
}
function Solta {
    if (-not $ct.mexeu -and $ct.mao -in "mover", "novo") { Ir $ct.t0 }   # só clicou: a agulha vai pra lá
    # Marcou um pedacinho numa live enorme: chega perto sozinho, pra dar pra ajustar as pontas.
    elseif ($ct.mao -eq "novo" -and (Xis $ct.fim) - (Xis $ct.ini) -lt (Largura) * .15) { VerPerto }
    $ct.mao = $null
}
function VerPerto { $f = ($ct.fim - $ct.ini) * .7; Olhar ($ct.ini - $f) ($ct.fim + $f) -Suave }
function EhGif { $w.fGif.IsChecked -or $w.fDisc.IsChecked }

# ---------- vídeo ----------
function Ir($t) { $ct.pos = Prende $t 0 $ct.dur; $ct.alvo = $ct.pos; Desenha }
function Parar { if ($ct.toca) { $ct.toca = $false; $w.vid.Pause(); $w.icPlay.Visibility = "Visible"; $w.icPause.Visibility = "Hidden" } }
function Tocar {
    if ($ct.toca) { Parar; return }
    if ([math]::Abs($ct.pos - $ct.fim) -lt .1 -or $ct.pos -ge $ct.dur - .1) { Ir $ct.ini }
    # Dentro do pedaço, toca até o fim dele (é o que vai ser salvo). Fora, toca normal, pra procurar a parte.
    $ct.ateFim = $ct.pos -ge $ct.ini - .05 -and $ct.pos -lt $ct.fim
    $ct.toca = $true; $w.icPlay.Visibility = "Hidden"; $w.icPause.Visibility = "Visible"
    $w.vid.Play()
}
function Escondido($exe, $argumentos) {
    $i = New-Object Diagnostics.ProcessStartInfo -Property @{ FileName = $exe; Arguments = $argumentos; UseShellExecute = $false; CreateNoWindow = $true; WorkingDirectory = $ct.dir }
    $p = [Diagnostics.Process]::Start($i); Prender-Processo $p; $p
}
function Imagem($arq) {
    try { $b = New-Object Windows.Media.Imaging.BitmapImage; $b.BeginInit(); $b.CacheOption = "OnLoad"; $b.UriSource = [Uri]$arq; $b.EndInit(); $b.Freeze(); $b } catch { $null }
}
function Entradas($t, $tam) { ($ct.src | ForEach-Object { "-ss $t $(if ($tam) { "-t $tam " })-i `"$_`"" }) -join " " }

# Player sem arquivo inteiro (live longa, ou formato que o Windows não toca): monta 20 segundos leves em volta da agulha.
function Pedaco($t) {
    if ($ct.pedindo -and $t -ge $ct.pedindo.de -and $t -lt $ct.pedindo.ate) { return }
    if ($ct.pedindo) { try { $ct.pedindo.p.Kill() } catch {} }
    $de = [math]::Round([math]::Max(0, $t - 2), 2); $ct.n++
    $arq = "$($ct.dir)\pedaco$($ct.n).mp4"
    $p = Escondido $prog.ffmpeg "-v error -y $(Entradas $de 20) -vf `"scale=-2:trunc(min(480\,ih)/2)*2`" -c:v libx264 -preset ultrafast -crf 25 -g 12 -pix_fmt yuv420p -c:a aac -ac 2 `"$arq`""
    $ct.pedindo = @{ p = $p; arq = $arq; de = $de; ate = [math]::Min($ct.dur + 1, $de + 20) }
}
function MoveVideo {
    $t = $ct.alvo
    if ($ct.inteiro) { if ($ct.aberto) { $w.vid.Position = [TimeSpan]::FromSeconds($t); $ct.alvo = $null }; return }
    if ($ct.ped -and $t -ge $ct.ped.de -and $t -lt $ct.ped.ate - .1) {
        if ($ct.aberto) { $w.vid.Position = [TimeSpan]::FromSeconds($t - $ct.ped.de); $ct.alvo = $null; $w.foto.Visibility = "Collapsed"; $w.espera.Visibility = "Collapsed" }
        return
    }
    $w.foto.Source = Foto $t; $w.foto.Visibility = "Visible"; $w.espera.Visibility = "Visible"   # mostra a imagem da timeline enquanto busca
    if (-not $ct.mao) { Pedaco $t }
}

# ---------- abrir um vídeo ----------
function Aviso($grande, $pequeno, $barra) {
    $w.avisoT.Text = $grande; $w.avisoP.Text = $pequeno; $w.aviso.Visibility = "Visible"
    $w.cargaT.Visibility = if ($barra) { "Visible" } else { "Hidden" }; $w.carga.Width = 0
    $w.atualiza.Visibility = "Collapsed"; $w.grava.Visibility = "Collapsed"; $ct.vigia = $null
}
function Fechar-Video {
    Parar; $w.vid.Close(); $w.vid.Source = $null; $ct.vigia = $null
    foreach ($p in @($ct.fazendo) + @($ct.pedindo)) { if ($p) { try { $p.p.Kill() } catch {} } }
    foreach ($c in $w.ferr, $w.tl, $w.salvar) { $c.IsEnabled = $false }
    $w.tl.Opacity = 0; $w.foto.Visibility = "Collapsed"; $w.espera.Visibility = "Collapsed"; $w.msg.Text = ""
    $ct.fazendo = @(); $ct.pedindo = $null; $ct.ped = $null; $ct.fotos = @{}; $ct.faltam = @(); $ct.onda = $null; $ct.aberto = $false; $ct.alvo = $null; $ct.inteiro = $null; $ct.dur = 0; $ct.json = $null
}
function Abrir-Fonte($que) {
    $que = "$que".Trim().Trim('"')
    if (-not $que -or $ct.etapa) { return }
    if ($que -notmatch '^https?://[^"\s]+$') {
        if (Test-Path -LiteralPath $que -PathType Leaf) { Fechar-Video; $w.link.Text = ""; Pronto $que $que } else { Fechar-Video; Aviso "Isso não parece um link" "cola o endereço do vídeo, ou arrasta um arquivo pra cá" }
        return
    }
    Fechar-Video
    $script:link = $que; $script:corte = ""; $w.link.Text = $que; $w.topo.IsEnabled = $false
    Get-ChildItem -LiteralPath $ct.dir -File | Remove-Item -Force -ErrorAction SilentlyContinue
    Rodar $prog.'yt-dlp' ((Comum) + @("-I", "1", "--no-simulate", "--skip-download", "--write-info-json", "--no-write-playlist-metafiles", "-P", "`"$($ct.dir)`"", "-o", '"info.%(ext)s"',
        "-f", '"18/b[height<=360]/bv*[height<=480][vcodec^=avc1]+ba[ext=m4a]/b/bv*+ba/bv*"', "--print-to-file", '"%(duration|0)s|%(is_live)s|%(urls)j"', "`"$($ct.dir)\sobre.txt`"", "`"$que`""))
    $ct.etapa = "olhar"
    Aviso "Abrindo o vídeo..." "já já aparece aqui" $true
}
function SemVideo($motivo) { $ct.etapa = $null; $w.topo.IsEnabled = $true; Aviso "Não deu pra abrir" $motivo; if ($motivo -match "Atualizar") { $w.atualiza.Visibility = "Visible" } elseif ($motivo -match "YouTube bloqueou") { $w.grava.Visibility = "Visible" } }
# O YouTube bloqueou o download: a pessoa assiste no navegador, grava a tela e a gravação abre aqui sozinha.
function Gravar {
    $livre = (Livre) / 1GB
    Aviso "Dá play no YouTube e grava a tela" ("Começar e parar: Alt + F9 (NVIDIA) ou Win + Alt + R (Windows).`nQuando você parar, a gravação abre aqui sozinha." +
        $(if ($livre -lt 5) { "`n`nSó $([math]::Round($livre, 1)) GB livres no disco: grava só a parte que você quer." }))
    $ct.vigia = Get-Date; $ct.olhou = Get-Date
    Start-Process $script:link
}
function Vigiar {
    if (((Get-Date) - $ct.olhou).TotalSeconds -lt 1.5) { return }
    $ct.olhou = Get-Date; $v = [Environment]::GetFolderPath("MyVideos")
    $f = Get-ChildItem "$v/*.m??", "$v/Captures/*.m??", "$v/NVIDIA/*.mp4", "$v/NVIDIA/*/*.mp4" -File -ErrorAction SilentlyContinue |
        Where-Object { $_.CreationTime -gt $ct.vigia -and $_.Extension -in ".mp4", ".mkv", ".mov" -and $_.Length } | Sort-Object CreationTime | Select-Object -Last 1
    if (-not $f) { return }
    try { [IO.File]::Open($f.FullName, "Open", "Read", "None").Close() } catch { return }   # ainda está gravando
    if ((Duracao $f.FullName) -gt .3) { Abrir-Fonte $f.FullName; $ct.tela.Activate() }
}
function Carregando {
    if (-not $script:proc.HasExited) {
        $u = Ultimas $saida 1
        if ($u -match '\[download\]\s+([\d.]+)%') { $w.carga.Width = 300 * [math]::Min(100, [double]$Matches[1]) / 100 }
        return
    }
    $err = "$(Get-Content $erros -Raw -Encoding UTF8 -ErrorAction SilentlyContinue)"
    if ($ct.etapa -eq "olhar") {
        $l = @(if (Test-Path "$($ct.dir)\sobre.txt") { Get-Content "$($ct.dir)\sobre.txt" -Encoding UTF8 })
        if (-not $l) { SemVideo (Motivo $err); return }
        $seg, $vivo, $urls = $l[0].Split('|', 3)
        if ($vivo -eq "True") { SemVideo "Está ao vivo agora. Dá pra cortar assim que a live terminar."; return }
        $seg = [double]$seg
        $urls = @("$($urls | ConvertFrom-Json)" -split '\s+' | Where-Object { $_ -match '^https?://[^"]+$' })
        $json = (Get-ChildItem $ct.dir -Filter *.info.json | Select-Object -First 1).FullName
        if ($seg -gt $longo -and $urls) {
            $ct.json = $json; $ct.etapa = $null; $w.topo.IsEnabled = $true
            Pronto $urls $script:link ([math]::Min($seg, $limiteLive))
            if ($seg -gt $limiteLive) { $w.msg.Foreground = "#FFA62B"; $w.msg.Text = "Live gigante: dá pra cortar as primeiras 26 horas." }
            return
        }
        # Curto: baixa uma vez em 1080p; depois cada corte sai na hora, sem baixar de novo.
        Rodar $prog.'yt-dlp' ((Comum) + $mp4 + @("--load-info-json", "`"$json`"", "-S", "res:1080,vcodec:h264", "-P", "`"home:$($ct.dir)`"", "-P", "`"temp:$($ct.dir)`"", "-o", '"%(title).80s [%(id)s].%(ext)s"',
            "--print-to-file", '"after_move:%(filepath)s"', "`"$($ct.dir)\arquivo.txt`""))
        $ct.etapa = "baixar"
        $w.avisoT.Text = "Trazendo o vídeo..."
        return
    }
    $arq = if (Test-Path "$($ct.dir)\arquivo.txt") { Get-Content "$($ct.dir)\arquivo.txt" -Encoding UTF8 -TotalCount 1 }
    if (-not $arq) { SemVideo (Motivo $err); return }
    $ct.etapa = $null; $w.topo.IsEnabled = $true
    Pronto $arq $arq
}
# $src = de onde o ffmpeg lê (arquivo ou endereços); $fonte = o que vai pra fila na hora de salvar.
function Pronto($src, $fonte, $seg) {
    $ct.src = @($src); $ct.fonte = $fonte
    $ct.dur = if ($seg) { $seg } else { Duracao $ct.src[0] }
    $v = if ($seg) { @() } else { @(Sonda $ct.src[0] "stream=codec_name,width,height,pix_fmt") }
    if ($ct.dur -le .3 -or (-not $seg -and $v.Count -lt 3)) { $ct.dur = 0; Aviso "Não deu pra abrir" "esse arquivo não é um vídeo"; return }
    $ct.prop = if ($v.Count -ge 3) { [double]$v[1] / [double]$v[2] } else { 16 / 9 }
    if (-not $seg -and $v[0] -eq "h264" -and $v[3] -match '^yuvj?420p$' -and $ct.src[0] -match '\.(mp4|mov|m4v)$') { $ct.inteiro = $ct.src[0] }
    # Vídeo curto começa todo escolhido; num longo, um pedaço no meio, com as duas pontas bem à vista.
    if ($ct.dur -le 30) { $ct.ini = 0.0; $ct.fim = $ct.dur } else { $ct.ini = $ct.dur * .35; $ct.fim = $ct.dur * .65 }
    if (EhGif) { $ct.fim = [math]::Min($ct.fim, $ct.ini + 30) }
    $w.aviso.Visibility = "Collapsed"
    foreach ($c in $w.ferr, $w.tl, $w.salvar) { $c.IsEnabled = $true }
    $w.tl.Opacity = 1
    if ($ct.inteiro) {
        $w.vid.Source = [Uri]$ct.inteiro; $w.vid.Play(); $w.vid.Pause()
    }
    if (-not $seg) { $ct.fazendo += @{ t = "onda"; arq = "$($ct.dir)\onda.png"; p = (Escondido $prog.ffmpeg "-v error -y -i `"$($ct.src[0])`" -filter_complex `"aformat=channel_layouts=mono,showwavespic=s=3000x92:colors=0x39FF88:scale=cbrt`" -frames:v 1 `"$($ct.dir)\onda.png`"") } }
    Olhar 0 $ct.dur
    Ir $ct.ini
}

# ---------- a cada 40 ms ----------
function Tique {
    if ($ct.etapa) { Carregando }
    if ($ct.vigia) { Vigiar }
    if ($ct.salvando) {
        $w.enche.Width = 206 * $script:pct / 100
        if (-not $timer.Enabled) { Salvou }
    }
    if (-not $ct.dur) { return }
    if ($ct.indo) {
        $a = $ct.v0 + ($ct.indo[0] - $ct.v0) * .35; $b = $ct.v1 + ($ct.indo[1] - $ct.v1) * .35; $alvo = $ct.indo
        if ([math]::Abs($a - $alvo[0]) + [math]::Abs($b - $alvo[1]) -lt ($alvo[1] - $alvo[0]) * .01) { Olhar $alvo[0] $alvo[1] } else { $ct.v0 = $a; $ct.v1 = $b; DesenhaFita; $ct.indo = $alvo }
    }
    if ($ct.toca -and $null -eq $ct.alvo -and $ct.aberto) {
        $ct.pos = [math]::Min($ct.dur, $w.vid.Position.TotalSeconds + $(if ($ct.inteiro) { 0 } else { $ct.ped.de }))
        if ($ct.ateFim -and $ct.pos -ge $ct.fim) { Parar; Ir $ct.fim }
        elseif ($ct.pos -ge $ct.dur - .05) { Parar }
        elseif (-not $ct.inteiro -and $ct.pos -ge $ct.ped.ate - .3) { $ct.alvo = $ct.ped.ate }
        elseif (-not $ct.inteiro -and $ct.pos -ge $ct.ped.ate - 12 -and -not $ct.pedindo -and $ct.ped.ate -lt $ct.dur) { Pedaco ($ct.ped.ate + 2) }   # já deixa o próximo pronto
        if ($ct.pos -gt $ct.v1) { $f = $ct.v1 - $ct.v0; Olhar $ct.pos ($ct.pos + $f) }
        Desenha
    }
    if ($ct.pedindo -and $ct.pedindo.p.HasExited) {
        $serve = (Test-Path $ct.pedindo.arq) -and (Get-Item $ct.pedindo.arq).Length -gt 1000
        $querAgora = $null -ne $ct.alvo -and $ct.alvo -ge $ct.pedindo.de -and $ct.alvo -lt $ct.pedindo.ate
        if (-not $serve) { $ct.pedindo = $null; $ct.alvo = $null; Parar; $w.espera.Visibility = "Collapsed"; $w.msg.Text = "Não consegui mostrar essa parte. Tenta de novo." }
        elseif ($querAgora -or -not $ct.toca) {
            $velho = $ct.ped; $ct.ped = $ct.pedindo; $ct.pedindo = $null; $ct.aberto = $false
            $w.vid.Source = [Uri]$ct.ped.arq; $w.vid.Play(); if (-not $ct.toca) { $w.vid.Pause() }
            if ($velho) { Remove-Item $velho.arq -ErrorAction SilentlyContinue }
        }
    }
    if ($null -ne $ct.alvo) { MoveVideo }
    # imagens da timeline: até 4 de uma vez, primeiro as que estão na tela
    $novas = $false
    foreach ($f in @($ct.fazendo | Where-Object { $_.p.HasExited })) {
        $im = if (Test-Path $f.arq) { Imagem $f.arq }
        if ($f.t -eq "onda") { $ct.onda = $im } else { $ct.fotos[$f.t] = $im }
        $ct.fazendo = @($ct.fazendo | Where-Object { $_ -ne $f }); $novas = $true
    }
    while (-not $ct.pedindo -and @($ct.fazendo | Where-Object { $_.t -ne "onda" }).Count -lt 4) {   # o vídeo tem prioridade na internet
        $t = $ct.faltam | Where-Object { -not $ct.fotos.ContainsKey($_) -and @($ct.fazendo.t) -notcontains $_ } | Select-Object -First 1
        if ($null -eq $t) { break }
        $arq = "$($ct.dir)\foto$t.jpg"
        $ct.fazendo += @{ t = $t; arq = $arq; p = (Escondido $prog.ffmpeg "-v error -y -ss $t -i `"$($ct.src[0])`" -frames:v 1 -vf scale=-2:240 `"$arq`"") }
    }
    if ($novas) { DesenhaFita }
}

# ---------- salvar: usa a mesma fila do app ----------
function Salvar {
    if ($ct.salvando) { if (((Get-Date) - $ct.salvando).TotalSeconds -gt 1) { Cancelar }; return }   # 1 s: clique duplo não cancela
    if (-not $ct.dur) { return }
    Parar
    $script:corte = "$([math]::Round($ct.ini, 2))-$([math]::Round($ct.fim, 2))"
    $fmt = if ($w.fSom.IsChecked) { 1 } elseif (EhGif) { 3 } else { 0 }
    $ct.salvando = Get-Date
    foreach ($c in $w.topo, $w.tipos) { $c.IsEnabled = $false }
    $w.salvarT.Text = "CANCELAR"; $w.msg.Foreground = "#39FF88"; $w.msg.Text = "Salvando..."
    Comecar @($ct.fonte) $fmt $(if ($w.fDisc.IsChecked) { 3 } else { 1 }) $ct.json
}
function Salvou {
    $ct.salvando = $null
    foreach ($c in $w.topo, $w.tipos) { $c.IsEnabled = $true }
    $w.salvarT.Text = "SALVAR"; $w.enche.Width = 0
    $ok = $script:falhas.Count -eq 0
    $w.msg.Foreground = if ($ok) { "#39FF88" } else { "#FFA62B" }
    $w.msg.Text = if ($ok) { "Salvo! Clica aqui pra ver na pasta." } else { ($script:resultado[-1] -split "`r`n")[-1].Trim() }
    if ($ct.fonte -notmatch '^https?:') { $txt.Text = "" }
}

function Abrir-Corte($que) {
    if (-not ($prog.'yt-dlp' -and $prog.ffmpeg -and $prog.ffprobe -and $prog.node)) { $status.Text = "> falta um pedaço do app. Instala o Rogério Baixador de novo."; return }
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml
    $j = [Windows.Markup.XamlReader]::Parse($xamlCorte)
    $script:w = @{}
    foreach ($m in [regex]::Matches($xamlCorte, 'x:Name="(\w+)"')) { $n = $m.Groups[1].Value; $o = $j.FindName($n); if ($o) { $w[$n] = $o } }
    $script:ct = @{ dir = "$tmp\corte"; dur = 0; n = 0; v0 = 0.0; v1 = 1.0; ini = 0.0; fim = 1.0; pos = 0.0; fazendo = @(); faltam = @(); fotos = @{} }
    New-Item -ItemType Directory -Force $ct.dir | Out-Null
    $j.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]$icone)
    $j.Height = [math]::Min(880, [Windows.SystemParameters]::WorkArea.Height)
    $j.Add_SourceInitialized({ param($s) $um = 1; [void][Win.Dwm]::DwmSetWindowAttribute((New-Object Windows.Interop.WindowInteropHelper $s).Handle, 20, [ref]$um, 4) })
    $w.tl.Opacity = 0

    $w.tl.Add_MouseLeftButtonDown({ param($s, $a) $p = $a.GetPosition($s); [void]$s.CaptureMouse(); [void]$s.Focus(); Pega $p.X $p.Y })
    $w.tl.Add_MouseMove({ param($s, $a)
        $p = $a.GetPosition($s)
        if ($ct.mao) { Arrasta $p.X; return }
        if ($ct.dur) { $x = Xis $ct.ini; $y = Xis $ct.fim; $s.Cursor = if ($p.Y -lt 172 -and $p.Y -gt 30 -and (($p.X -ge $x - 26 -and $p.X -le $x + 3) -or ($p.X -ge $y - 3 -and $p.X -le $y + 26))) { "SizeWE" } else { "Hand" } }
    })
    $w.tl.Add_MouseLeftButtonUp({ param($s) $s.ReleaseMouseCapture(); if ($ct.mao) { Solta } })
    $w.tl.Add_MouseWheel({ param($s, $a)   # rodinha = zoom em volta do mouse
        $t = Quando $a.GetPosition($s).X; $f = if ($a.Delta -gt 0) { .75 } else { 1.34 }
        Olhar ($t - ($t - $ct.v0) * $f) ($t + ($ct.v1 - $t) * $f)
    })
    $w.tl.Add_SizeChanged({ if ($ct.dur) { DesenhaFita } })
    $w.vid.Add_MediaOpened({ $ct.aberto = $true; if ($null -eq $ct.alvo) { $ct.alvo = $ct.pos } })
    $w.vid.Add_MediaFailed({ if ($ct.inteiro) { $ct.inteiro = $null; $ct.alvo = $ct.pos } })   # o Windows não tocou: usa os pedaços montados aqui
    $w.play.Add_Click({ Tocar })
    $w.grava.Add_Click({ Gravar })
    $w.atualiza.Add_Click({ $ct.atualizar = $true; $ct.tela.Close() })
    $w.ini.Add_Click({ MarcaIni }); $w.fim.Add_Click({ MarcaFim })
    $w.perto.Add_Click({ VerPerto }); $w.tudo.Add_Click({ Olhar 0 $ct.dur -Suave })
    foreach ($r in $w.fGif, $w.fDisc) { $r.Add_Checked({ if ($ct.dur -and $ct.fim - $ct.ini -gt 30) { $ct.fim = $ct.ini + 30; $w.msg.Foreground = "#FFA62B"; $w.msg.Text = "GIF vai até 30 segundos: encurtei o pedaço."; Desenha } }) }
    $w.salvar.Add_Click({ Salvar })
    $w.msg.Add_MouseLeftButtonUp({ Start-Process explorer.exe "`"$pasta`"" })
    $w.vai.Add_Click({ Abrir-Fonte $w.link.Text })
    $w.link.Add_TextChanged({ $w.dica.Visibility = if ($w.link.Text) { "Hidden" } else { "Visible" } })
    $w.link.Add_KeyDown({ param($s, $a) if ($a.Key -eq "Return") { Abrir-Fonte $w.link.Text } })
    $w.doPc.Add_Click({
        $d = New-Object Microsoft.Win32.OpenFileDialog -Property @{ Title = "Escolhe o vídeo"; Filter = "Vídeos|*.mp4;*.mov;*.mkv;*.webm;*.avi;*.m4v;*.wmv;*.flv;*.ts;*.gif|Todos os arquivos|*.*" }
        if ($d.ShowDialog()) { Abrir-Fonte $d.FileName }
    })
    $j.Add_DragOver({ param($s, $a) $a.Effects = "Copy"; $a.Handled = $true })
    $w.link.Add_PreviewDragOver({ param($s, $a) $a.Effects = "Copy"; $a.Handled = $true })
    $j.Add_Drop({ param($s, $a) if ($ct.salvando) { return }
        $f = $a.Data.GetData("FileDrop"); Abrir-Fonte $(if ($f) { $f[0] } else { $a.Data.GetData("Text") }) })
    $j.Add_PreviewKeyDown({ param($s, $a)
        if (-not $ct.dur -or $w.link.IsKeyboardFocused) { return }
        switch ("$($a.Key)") { "Space" { Tocar; $a.Handled = $true } "I" { MarcaIni } "O" { MarcaFim } }
        if ("$($a.Key)" -in "Left", "Right" -and [Windows.Input.Keyboard]::FocusedElement -isnot [Windows.Controls.RadioButton]) {   # um quadro; com Shift, um segundo
            $passo = if ([Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Shift) { 1 } else { 1 / 24 }
            Parar; Ir ($ct.pos + $(if ("$($a.Key)" -eq "Left") { -$passo } else { $passo })); $a.Handled = $true
        }
    })
    $relogio = New-Object Windows.Threading.DispatcherTimer -Property @{ Interval = [TimeSpan]::FromMilliseconds(40) }
    $relogio.Add_Tick({ Tique })
    $j.Add_ContentRendered({ if ($ct.abrir) { Abrir-Fonte $ct.abrir } })
    $ct.abrir = $que; $ct.tela = $j
    $relogio.Start()
    Atender $false   # com o Corte aberto, vídeo da extensão abre em outra janela
    [void]$j.ShowDialog()
    $relogio.Stop()
    Atender $true
    if ($ct.etapa) { taskkill /PID $script:proc.Id /T /F 2>&1 | Out-Null }
    Fechar-Video   # um corte que ainda está salvando continua na janela principal
    if ($ct.atualizar) { $script:voltaCorte = $script:link; $upd.PerformClick() }   # atualiza o motor e volta pra cá, já neste link
}
function MarcaIni { $ct.ini = [math]::Min($ct.pos, $ct.dur - .2); if ($ct.fim -le $ct.ini + .2) { $ct.fim = [math]::Min($ct.dur, $ct.ini + [math]::Max(1, ($ct.v1 - $ct.v0) * .15)) }; if (EhGif) { $ct.fim = [math]::Min($ct.fim, $ct.ini + 30) }; Desenha }
function MarcaFim { $ct.fim = [math]::Max($ct.pos, .2); if ($ct.ini -ge $ct.fim - .2) { $ct.ini = [math]::Max(0, $ct.fim - [math]::Max(1, ($ct.v1 - $ct.v0) * .15)) }; if (EhGif) { $ct.ini = [math]::Max($ct.ini, $ct.fim - 30) }; Desenha }
