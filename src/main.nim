## main.nim — CLI do ARA 329.
## Linguagem principal: Nim.
##
## Uso:
##   ara329                  demo
##   ara329 --version        ARA 329 1.0.0
##   ara329 demo             demonstração completa
##   ara329 nash            equilíbrios de Nash dos jogos conhecidos
##   ara329 minimax         minimax de pedra-papel-tesoura
##   ara329 torneio         torneio do dilema iterado
##   ara329 replicador      tabela da dinâmica do replicador
##   ara329 leilao          leilões de primeiro e segundo preço
##   ara329 shapley         valor de Shapley do exemplo com 3 jogadores
##   ara329 serve [--port N]  servidor web local (padrão: 3290)

import os, strutils, tables
import jogos, demo, web

const Versao = "ARA 329 1.0.0"

proc uso(): string =
  """Uso: ara329 [comando] [opções]

Comandos:
  demo            demonstração completa (padrão, sem argumentos)
  nash            equilíbrios de Nash dos jogos conhecidos
  minimax         minimax de pedra-papel-tesoura
  torneio         torneio do dilema do prisioneiro iterado
  replicador      tabela da dinâmica do replicador
  leilao          leilões de primeiro e segundo preço
  shapley         valor de Shapley do exemplo com 3 jogadores
  serve           servidor web local (opção: --port N, padrão 3290)
  --version       mostra a versão

Exemplos:
  ara329 demo
  ara329 serve --port 3290"""

proc erroUso(msg: string): void =
  stderr.writeLine("erro: " & msg)
  stderr.writeLine(uso())
  quit(1)

proc mostraNash() =
  for nome in ["dilema", "matching", "pedra-papel-tesoura", "caca-cervo",
      "batalha-sexos"]:
    let g = jogosConhecidos()[nome]
    echo "== " & nome & " =="
    var eqs: seq[string] = @[]
    for (i, j) in equilibriosPuros(g):
      eqs.add("(" & $i & ", " & $j & ")")
    if eqs.len > 0:
      echo "  Equilíbrios puros: " & eqs.join(", ")
    else:
      echo "  Equilíbrios puros: nenhum"
    if g.linhas == 2 and g.colunas == 2:
      try:
        let (p, q) = nashMisto2x2(g)
        echo "  Nash misto: p = " & fmt(p) & ", q = " & fmt(q)
      except ValueError:
        echo "  Nash misto: nenhum equilíbrio interior"
    let reduzido = eliminaDominadas(g)
    echo "  Após eliminar dominadas: " & $reduzido.linhas & "x" &
      $reduzido.colunas
    if ehSomaZero(g):
      let mm = minimax(g.a)
      echo "  Minimax (soma zero): valor " & fmt(mm.valor)

proc mostraMinimax() =
  let g = jogoPedraPapelTesoura()
  let mm = minimax(g.a)
  echo "Pedra-papel-tesoura — minimax (soma zero)"
  echo "  Valor do jogo: " & fmt(mm.valor)
  var xs: seq[string] = @[]
  var ys: seq[string] = @[]
  for v in mm.linha:
    xs.add(fmt(v))
  for v in mm.coluna:
    ys.add(fmt(v))
  echo "  Estratégia ótima da linha: (" & xs.join(", ") & ")"
  echo "  Estratégia ótima da coluna: (" & ys.join(", ") & ")"

proc mostraLeilao() =
  let valores = @[10.0, 8.0, 6.0]
  let lp = leilaoPrimeiroPreco(valores)
  let sp = leilaoSegundoPreco(valores)
  var lances: seq[string] = @[]
  for v in lp.lances:
    lances.add(fmt(v))
  echo "Leilões — valores [10, 8, 6]"
  echo "  Primeiro preço: vence o licitante " & $(lp.vencedor + 1) &
    " e paga " & fmt(lp.pagamento) & " (lances: " & lances.join(", ") & ")"
  echo "  Segundo preço (Vickrey): vence o licitante " &
    $(sp.vencedor + 1) & " e paga " & fmt(sp.pagamento)
  echo "  Receita esperada (valores uniformes em [0, 1]):"
  for n in [2, 3, 5]:
    echo "    " & $n & " licitantes: " & fmt(receitaEsperada(n)) &
      " nos dois formatos"

proc mostraShapley() =
  let (phi, v) = shapleyExemplo()
  var phis: seq[string] = @[]
  for x in phi:
    phis.add(fmt(x))
  var soma = 0.0
  for x in phi:
    soma += x
  echo "Valor de Shapley — jogo cooperativo com 3 jogadores"
  echo "  v({1})=1, v({2})=2, v({3})=3, v({1,2})=5, v({1,3})=6, " &
    "v({2,3})=7, v({1,2,3})=10"
  echo "  phi = (" & phis.join(", ") & ")"
  echo "  Soma = " & fmt(soma) & " = v({1,2,3}) = " & fmt(v[^1])

when isMainModule:
  let args = commandLineParams()
  if args.len == 0:
    echo demoTexto()
  elif args[0] == "--version":
    echo Versao
  elif args[0] == "demo":
    echo demoTexto()
  elif args[0] == "nash":
    mostraNash()
  elif args[0] == "minimax":
    mostraMinimax()
  elif args[0] == "torneio":
    echo textoTorneio()
  elif args[0] == "replicador":
    echo tabelaReplicador()
  elif args[0] == "leilao":
    mostraLeilao()
  elif args[0] == "shapley":
    mostraShapley()
  elif args[0] == "serve":
    var porta = 3290
    var i = 1
    while i < args.len:
      if args[i] == "--port" and i + 1 < args.len:
        try:
          porta = parseInt(args[i + 1])
        except ValueError:
          erroUso("--port precisa de um número")
        i += 2
      else:
        erroUso("opção desconhecida: " & args[i])
    echo "ARA 329 servindo em http://127.0.0.1:" & $porta & "/"
    echo "Pressione Ctrl+C para parar."
    iniciaServidor(porta)
  else:
    erroUso("comando desconhecido: " & args[0])
