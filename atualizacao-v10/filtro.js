// Filtro dos vídeos que vêm da extensão: o yt-dlp sai por aqui, e toda conexão pra dentro da rede da casa é recusada,
// mesmo se um site redirecionar pra lá ou se o nome mudar de endereço no meio. Só este PC acessa, e fecha junto com o app.
// Uso (feito pelo motor.ps1): node filtro.js <arquivo onde escrever a porta>
const net = require("net"), dns = require("dns"), http = require("http"), fs = require("fs"), os = require("os");
const casa = new net.BlockList();
for (const r of ["0.0.0.0/8", "10.0.0.0/8", "100.64.0.0/10", "127.0.0.0/8", "169.254.0.0/16", "172.16.0.0/12", "192.168.0.0/16", "224.0.0.0/3"]) casa.addSubnet(...r.split("/").map((v, i) => (i ? +v : v)), "ipv4");
for (const r of ["::/96", "64:ff9b::/96", "2001::/32", "2002::/16", "fc00::/7", "fe80::/10", "ff00::/8"]) casa.addSubnet(...r.split("/").map((v, i) => (i ? +v : v)), "ipv6");

// As redes em que este PC está agora: Radmin VPN, Hamachi e IPv6 da casa usam endereço que parece de fora.
function deCasa(ip, tipo) {
  const minhas = new net.BlockList();
  for (const r of Object.values(os.networkInterfaces()).flat().filter((r) => !r.internal)) {   // a interna (127.0.0.1) já está na lista fixa
    const n = +(r.cidr || "").split("/")[1], v4 = r.family === "IPv4";
    if (n >= (v4 ? 8 : 16)) minhas.addSubnet(r.address, n, v4 ? "ipv4" : "ipv6");
  }
  return casa.check(ip, tipo) || minhas.check(ip, tipo);
}

// Como conectar num site: só pelos endereços de fora da rede, já conferidos aqui. O nome não é consultado de novo.
// Tenta um por um, começando pelo IPv4: muita internet tem IPv6 que não funciona.
async function rota(nome, port) {
  const host = nome.replace(/^\[|\]$/g, "");
  const bons = (await dns.promises.lookup(host, { all: true })).filter((a) => !deCasa(a.address, a.family === 6 ? "ipv6" : "ipv4")).sort((a, b) => a.family - b.family);
  if (!bons.length) throw new Error("rede-da-casa");
  return { host, port, autoSelectFamily: true, autoSelectFamilyAttemptTimeout: 3000, lookup: (_, o, pronto) => (o.all ? pronto(null, bons) : pronto(null, bons[0].address, bons[0].family)) };
}
const recusa = (e) => (e.message === "rede-da-casa" ? [403, "rede-da-casa"] : [502, "sem resposta"]);

const servidor = http.createServer(async (pedido, resposta) => {
  const falha = (e) => { const [n, t] = recusa(e); if (!resposta.headersSent) resposta.writeHead(n, t); resposta.end(); };
  try {
    const u = new URL(pedido.url);   // só pedido de proxy traz o endereço inteiro
    if (u.protocol !== "http:") throw new Error("rede-da-casa");
    const ida = http.request({ ...(await rota(u.hostname, +u.port || 80)), path: u.pathname + u.search, method: pedido.method, headers: pedido.headers, setHost: false }, (volta) => {
      resposta.writeHead(volta.statusCode, volta.headers); volta.pipe(resposta); volta.on("error", () => resposta.destroy());
    });
    ida.on("error", falha); resposta.on("close", () => ida.destroy()); pedido.pipe(ida);
  } catch (e) { falha(e); }
});
servidor.on("connect", async (pedido, cliente, resto) => {   // https
  cliente.on("error", () => {});
  try {
    const u = new URL("http://" + pedido.url);
    const ida = net.connect(await rota(u.hostname, +u.port || 80), () => { cliente.write("HTTP/1.1 200 OK\r\n\r\n"); ida.write(resto); ida.pipe(cliente); cliente.pipe(ida); });
    ida.on("error", () => cliente.destroy()); cliente.on("close", () => ida.destroy());
  } catch (e) { cliente.end(`HTTP/1.1 ${recusa(e).join(" ")}\r\n\r\n`); }
});
servidor.listen(0, "127.0.0.1", () => fs.writeFileSync(process.argv[2], String(servidor.address().port)));
