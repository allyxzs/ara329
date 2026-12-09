## web.nim — Servidor web local do ARA 329 (stdlib do Nim:
## asynchttpserver). Porta padrão 3290.
##
## Rotas:
##   /                  página inicial (HTML, pt-BR)
##   /api/nash          ?jogo=dilema | ?a=1,2;3,4&b=...
##   /api/torneio       ?rodadas=200
##   /api/replicador.svg
##   /api/matriz.svg    ?jogo=dilema
## Contrato: 400 = parâmetro faltando ou inválido; 404 = rota
## desconhecida; 405 = método diferente de GET.

import asynchttpserver, asyncdispatch, json, sequtils, strutils, tables, uri
import jogos, torneio, svg

proc parseQuery*(q: string): Table[string, string] =
  result = initTable[string, string]()
  for parte in q.split('&'):
    if parte.len == 0:
      continue
    let kv = parte.split('=', maxsplit = 1)
    if kv.len == 2:
      result[decodeUrl(kv[0])] = decodeUrl(kv[1])
    else:
      result[decodeUrl(kv[0])] = ""

proc jogosConhecidos*(): Table[string, Jogo] =
  {"dilema": jogoDilema(), "matching": jogoMatching(),
   "pedra-papel-tesoura": jogoPedraPapelTesoura(),
   "caca-cervo": jogoCacaCervo(),
   "batalha-sexos": jogoBatalhaSexos()}.toTable

proc jogoDaQuery*(query: Table[string, string]): tuple[nome: string, g: Jogo] =
  if query.hasKey("jogo"):
    let nome = query["jogo"]
    let conhecidos = jogosConhecidos()
    if not conhecidos.hasKey(nome):
      raise newException(ValueError, "jogo desconhecido: " & nome)
    return (nome: nome, g: conhecidos[nome])
  if query.hasKey("a") and query.hasKey("b"):
    return (nome: "personalizado",
      g: novoJogo(parseMatriz(query["a"]), parseMatriz(query["b"])))
  raise newException(ValueError,
    "informe ?jogo=nome ou ?a=...&b=... (ex.: a=1,2;3,4)")

proc paginaInicial*(): string =
  """<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<title>ARA 329 — Teoria dos Jogos</title>
<style>body { font-family: sans-serif; max-width: 860px; margin: 2em auto; padding: 0 1em; color: #222; }
h1 { color: #08519c; } a { color: #2171b5; } code { background: #f0f0f0; padding: 0.1em 0.3em; }</style>
</head>
<body>
<h1>ARA 329 — Teoria dos Jogos</h1>
<p><strong>&ldquo;Todo jogo tem um equilíbrio.&rdquo;</strong></p>
<p>Agente de teoria dos jogos em Nim (zero dependências externas — só a stdlib).
Equilíbrios de Nash, minimax, torneio do dilema do prisioneiro iterado,
dinâmica do replicador, leilões e valor de Shapley.</p>
<h2>API</h2>
<ul>
<li><a href="/api/nash?jogo=dilema">/api/nash?jogo=dilema</a> — equilíbrios de Nash do dilema do prisioneiro</li>
<li><a href="/api/nash?jogo=matching">/api/nash?jogo=matching</a> — Nash misto de matching pennies</li>
<li><a href="/api/nash?jogo=pedra-papel-tesoura">/api/nash?jogo=pedra-papel-tesoura</a> — minimax de pedra-papel-tesoura</li>
<li><a href="/api/nash?a=1,2;3,4&amp;b=5,6;7,8">/api/nash?a=1,2;3,4&amp;b=5,6;7,8</a> — jogo personalizado (matrizes separadas por ';')</li>
<li><a href="/api/torneio?rodadas=200">/api/torneio?rodadas=200</a> — torneio do dilema iterado</li>
<li><a href="/api/replicador.svg">/api/replicador.svg</a> — trajetórias do replicador (SVG)</li>
<li><a href="/api/matriz.svg?jogo=dilema">/api/matriz.svg?jogo=dilema</a> — mapa de calor da matriz (SVG)</li>
</ul>
<h2>Jogos conhecidos</h2>
<p><code>dilema</code>, <code>matching</code>, <code>pedra-papel-tesoura</code>,
<code>caca-cervo</code>, <code>batalha-sexos</code>.</p>
<h2>CLI</h2>
<p><code>ara329 demo</code> · <code>ara329 nash</code> · <code>ara329 minimax</code> ·
<code>ara329 torneio</code> · <code>ara329 replicador</code> · <code>ara329 leilao</code> ·
<code>ara329 shapley</code> · <code>ara329 serve [--port 3290]</code></p>
</body>
</html>"""

proc jsonNash*(nome: string, g: Jogo): string =
  var obj = newJObject()
  obj["jogo"] = %nome
  var puros = newJArray()
  for (i, j) in equilibriosPuros(g):
    puros.add(%*[i, j])
  obj["equilibrios_puros"] = puros
  if g.linhas == 2 and g.colunas == 2:
    try:
      let (p, q) = nashMisto2x2(g)
      obj["nash_misto"] = %*{"p": p, "q": q}
    except ValueError:
      obj["nash_misto"] = newJNull()
  let reduzido = eliminaDominadas(g)
  var red = newJObject()
  red["linhas"] = %reduzido.linhas
  red["colunas"] = %reduzido.colunas
  red["a"] = %reduzido.a
  red["b"] = %reduzido.b
  obj["reducao_dominadas"] = red
  if ehSomaZero(g):
    let mm = minimax(g.a)
    obj["minimax"] = %*{"valor": mm.valor, "linha": mm.linha,
      "coluna": mm.coluna}
  $obj

proc jsonTorneio*(rodadas: int): string =
  var obj = newJObject()
  obj["rodadas"] = %rodadas
  var ranking = newJArray()
  for (e, pontos) in torneio(rodadas):
    ranking.add(%*{"estrategia": nome(e), "pontos": pontos})
  obj["ranking"] = ranking
  $obj

proc responde(req: Request, codigo: HttpCode, corpo, tipo: string) {.async.} =
  await req.respond(codigo, corpo,
    newHttpHeaders([("Content-Type", tipo)]))

proc handler(req: Request) {.async.} =
  if req.reqMethod != HttpGet:
    await responde(req, Http405, "Método não permitido (use GET)",
      "text/plain; charset=utf-8")
    return
  let caminho = req.url.path
  let query = parseQuery(req.url.query)
  try:
    case caminho
    of "/":
      await responde(req, Http200, paginaInicial(),
        "text/html; charset=utf-8")
    of "/api/nash":
      let (nome, g) = jogoDaQuery(query)
      await responde(req, Http200, jsonNash(nome, g),
        "application/json; charset=utf-8")
    of "/api/torneio":
      var rodadas = 200
      if query.hasKey("rodadas"):
        try:
          rodadas = parseInt(query["rodadas"])
        except ValueError:
          raise newException(ValueError, "rodadas deve ser um número")
        if rodadas < 1 or rodadas > 10000:
          raise newException(ValueError,
            "rodadas deve estar entre 1 e 10000")
      await responde(req, Http200, jsonTorneio(rodadas),
        "application/json; charset=utf-8")
    of "/api/replicador.svg":
      let a = jogoDilema().a
      let trajs = @[
        replicadorTrajetoria(a, @[0.9, 0.1], 2000, 0.01).mapIt(it[0]),
        replicadorTrajetoria(a, @[0.5, 0.5], 2000, 0.01).mapIt(it[0]),
        replicadorTrajetoria(a, @[0.1, 0.9], 2000, 0.01).mapIt(it[0]),
      ]
      let desenho = trajetoriasSVG(trajs,
        @["começa com 90% de cooperadores", "começa com 50%",
          "começa com 10%"],
        "Replicador — fração de cooperadores (dilema do prisioneiro)",
        2000)
      await responde(req, Http200, desenho, "image/svg+xml; charset=utf-8")
    of "/api/matriz.svg":
      let (nome, g) = jogoDaQuery(query)
      let desenho = heatmapMatriz(g.a,
        "Matriz de payoff do jogador linha — " & nome,
        @["coopera", "trai", "pedra", "papel", "tesoura"],
        @["coopera", "trai", "pedra", "papel", "tesoura"])
      await responde(req, Http200, desenho, "image/svg+xml; charset=utf-8")
    else:
      await responde(req, Http404, "Rota desconhecida: " & caminho,
        "text/plain; charset=utf-8")
  except ValueError as e:
    await responde(req, Http400, "Parâmetro inválido: " & e.msg,
      "text/plain; charset=utf-8")

proc iniciaServidor*(porta: int) =
  var servidor = newAsyncHttpServer()
  waitFor servidor.serve(Port(porta), handler)
