# Ponte entre a extensão do navegador e o app. O navegador só deixa a nossa extensão falar com ela.
# Mensagem: 4 bytes com o tamanho + JSON {acao, links, formato, qualidade}. Tudo é conferido antes de virar linha de comando.
$entrada = [Console]::OpenStandardInput()
function Read-Bytes($n) {
    $b = New-Object byte[] $n; $i = 0
    while ($i -lt $n) { $k = $entrada.Read($b, $i, $n - $i); if ($k -le 0) { exit }; $i += $k }
    , $b
}
$n = [BitConverter]::ToInt32((Read-Bytes 4), 0)
if ($n -le 0 -or $n -gt 1MB) { exit }
$m = [Text.Encoding]::UTF8.GetString((Read-Bytes $n)) | ConvertFrom-Json

$dados = Join-Path $env:LOCALAPPDATA "RogerioBaixador"
$app = Get-Content "$dados\app.txt" -Encoding UTF8 -TotalCount 1   # o app grava quando abre
function Open-App($extra) {
    # o segundo Hidden é necessário: sem ele o Windows esconde também a janela do app
    Start-Process powershell -WindowStyle Hidden -ArgumentList (@("-NoProfile", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass", "-File", "`"$app`"") + $extra)
}

Set-Content "$dados\extensao-conectada.txt" "ok"
$erro = ""
switch ($m.acao) {
    "baixar" {
        $links = @($m.links | Where-Object { $_ -match '^https?://[^"\s\\]+$' })
        if (-not $links) { $erro = "link inválido." }
        elseif ($m.formato -notin 0..3 -or $m.qualidade -notin 0..3) { $erro = "opção inválida." }
        else { Open-App @("-Formato", [int]$m.formato, "-Qualidade", [int]$m.qualidade, "-Url", "`"$($links -join ' ')`"") }
    }
    "pasta" { $p = Join-Path $env:USERPROFILE "Downloads\videos baixados"; New-Item -ItemType Directory -Force $p | Out-Null; Start-Process explorer.exe "`"$p`"" }
    "atualizar" { Open-App @("-Atualizar") }
    default { $erro = "pedido desconhecido." }
}

$r = [Text.Encoding]::UTF8.GetBytes((@{ ok = -not $erro; erro = $erro } | ConvertTo-Json -Compress))
$saida = [Console]::OpenStandardOutput()
$saida.Write([BitConverter]::GetBytes($r.Length), 0, 4); $saida.Write($r, 0, $r.Length); $saida.Flush()
