# Rogério Baixador

App para Windows que salva vídeos e fotos no computador: cole o link, escolha a qualidade e o formato, e clique em BAIXAR. Também corta só um pedaço, faz GIF e tira o som. Com a extensão do navegador, dá pra escolher os vídeos direto na página.

Baixe apenas vídeos seus ou que você tem permissão para baixar.

## Instalar

1. Baixe o **`Instalar.Rogerio.Baixador.exe`** na [página da versão mais nova](https://github.com/seenderxd-dev/rogerio-baixador/releases/latest).
2. Abra o instalador e aceite a permissão de administrador.
3. O instalador baixa uns 225 MB, cria os atalhos na Área de Trabalho e abre o app.

O instalador não tem assinatura digital, então o Windows pode mostrar um aviso azul. Nesse caso, clique em "Mais informações" e em "Executar assim mesmo".

**Tinha a versão 9 ou mais antiga?** Instale esta por cima, uma vez só. Seus vídeos ficam. Daqui pra frente, o app avisa quando sai versão nova e pergunta antes de atualizar.

**Já tem a versão 10?** O app avisa da versão nova sozinho. Mas, pra ter a extensão corrigida (fotos do Instagram em qualidade original pelo botão direito) e o app na pesquisa do Windows, instale por cima também.

O app aparece na pesquisa do Windows ("Rogério Baixador"). Na Área de Trabalho ficam dois atalhos: "Rogério Baixador" (abre o app) e "Rogério Baixador - procurar atualização" (procura versão nova e pergunta antes; também volta pra versão anterior).

## Extensão do navegador

1. Abra a página de extensões do seu navegador: `chrome://extensions` (Chrome), `opera://extensions` (Opera GX) ou `edge://extensions` (Edge).
2. Já tem um Rogério Baixador ali? Clique em "Remover".
3. Ligue o "Modo do desenvolvedor".
4. Abra o app e clique em "Conectar extensão", no canto de cima. Se ele perguntar, clique em "Sim".
5. Volte ao navegador, clique em "Carregar sem compactação", aperte Ctrl+V no campo "Pasta" e clique em "Selecionar pasta".

A extensão fica em `C:\Program Files\Baixador\extensao`. O ícone do Rogério fica na peça de quebra-cabeça: clique no alfinete pra ele ficar sempre à vista.

## Como baixar

**Pela extensão:** clique no ícone do Rogério. Abre um painel:
- **Só esse vídeo:** clique no vídeo da página e ele já baixa.
- **Vídeo +:** clique em vários vídeos e fotos (até 20). Cada um fica azul, com um número e um X pra tirar. Depois escolha embaixo: **Baixar** (tudo solto) ou **Pack** (organizado por perfil). Apertar Vídeo + de novo também baixa.
- **Vários desta página:** baixa os 5, 10 ou 20 primeiros que aparecem.
- **Pack do Instagram:** abra suas curtidas ou salvos, role a página, escolha quantos vídeos e quantas fotos e clique em "Baixar pack".

Botão direito numa imagem (Pinterest, X...) > "Baixar com o Rogério": baixa a imagem.

**Pelo app:** cole o link (ou vários, um por linha) e clique em BAIXAR. Link de perfil ou playlist: escolha "5, 10 ou 20 de cada vez". Só um pedaço: clique em CORTAR, arraste as pontas azuis e clique em SALVAR. Só as fotos: escolha o formato "Foto (JPG)" e o tamanho (Original, 2048, 1080 ou 720 px).

**Onde ficam:** Downloads > videos baixados.
- Com "Separar em pastas por perfil": `@perfil` (as pastas Vídeos e Imagens só aparecem quando o perfil tem os dois).
- Pack: `Pack <data e hora> > @perfil`.

Fotos vêm na qualidade original, e vídeos do Instagram em Full HD (o app converte sozinho pra abrir no Premiere).

## Não funcionou?

- O app não abre, ou ficou ruim depois de atualizar? Use o atalho "Rogério Baixador - procurar atualização".
- Aperte F5 na página do vídeo e tente de novo. Se continuar, refaça a parte da extensão.
- Ainda nada? Clique em "copiar relatório de erro", embaixo no app, e mande pra quem te passou o link.

## Atualizações

O app só aceita uma versão nova se ela tiver a assinatura do autor, e pergunta antes de atualizar.

## Programas usados

O instalador baixa o [yt-dlp](https://github.com/yt-dlp/yt-dlp), o [FFmpeg](https://www.gyan.dev/ffmpeg/builds/) e o [Node.js](https://nodejs.org) dos endereços oficiais e confere o SHA-256 de cada um.

## Privacidade

Leia a [Política de Privacidade](https://seenderxd-dev.github.io/rogerio-baixador/).
