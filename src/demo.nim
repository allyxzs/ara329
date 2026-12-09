## demo.nim — Demonstração do ARA 329: o texto que `ara329` e
## `ara329 demo` imprimem. Tudo com valores reais, calculados pelo
## programa; o README reproduz esta saída byte a byte.

import strutils
import jogos, torneio

proc mostraMatriz(m: Matriz): string =
  var linhas: seq[string] = @[]
  for linha in m:
    var celulas: seq[string] = @[]
    for v in linha:
      celulas.add(fmt(v, 1))
    linhas.add("    [" & celulas.join(", ") & "]")
  linhas.join("\n")

proc tabelaReplicador*(): string =
  ## Fração de cooperadores ao longo do tempo (dt = 0,01, 2000 passos)
  ## para três condições iniciais. Formato "t; c0=0.90; c0=0.50; c0=0.10",
  ## lido por tools/make_gifs.py para desenhar o GIF e o print.
  let a = jogoDilema().a
  let trajs = @[
    replicadorTrajetoria(a, @[0.9, 0.1], 2000, 0.01),
    replicadorTrajetoria(a, @[0.5, 0.5], 2000, 0.01),
    replicadorTrajetoria(a, @[0.1, 0.9], 2000, 0.01),
  ]
  var linhas: seq[string] = @[]
  linhas.add("# Dinâmica do replicador — dilema do prisioneiro (dt = 0,01)")
  linhas.add("# t; c0=0.90; c0=0.50; c0=0.10")
  var t = 0
  while t <= 2000:
    linhas.add($t & "; " & fmt(trajs[0][t][0]) & "; " &
      fmt(trajs[1][t][0]) & "; " & fmt(trajs[2][t][0]))
    t += 100
  linhas.join("\n")

proc textoTorneio*(rodadas: int = 200): string =
  var linhas: seq[string] = @[]
  linhas.add("Torneio — dilema do prisioneiro iterado (" & $rodadas &
    " rodadas por confronto, seed 42)")
  for pos, (e, pontos) in torneio(rodadas):
    linhas.add("  " & $(pos + 1) & ". " & nome(e) & " — " &
      fmt(pontos, 2) & " pontos")
  linhas.join("\n")

proc demoTexto*(): string =
  var partes: seq[string] = @[]
  partes.add("ARA 329 — Teoria dos Jogos em Nim")
  partes.add("\"Todo jogo tem um equilíbrio.\"")
  partes.add("")
  let dilema = jogoDilema()
  partes.add("1. Dilema do prisioneiro — equilíbrios de Nash")
  partes.add("   Matriz do jogador linha (0 = coopera, 1 = trai):")
  partes.add(mostraMatriz(dilema.a))
  partes.add("   Matriz do jogador coluna:")
  partes.add(mostraMatriz(dilema.b))
  var eqs: seq[string] = @[]
  for (i, j) in equilibriosPuros(dilema):
    let nomes = ["coopera", "trai"]
    eqs.add("(" & nomes[i] & ", " & nomes[j] & ")")
  partes.add("   Equilíbrios puros: " & eqs.join(", "))
  let reduzido = eliminaDominadas(dilema)
  partes.add("   Após eliminar estratégias estritamente dominadas: " &
    $reduzido.linhas & "x" & $reduzido.colunas & ", payoff (" &
    fmt(reduzido.a[0][0], 1) & ", " & fmt(reduzido.b[0][0], 1) & ")")
  partes.add("")
  let matching = jogoMatching()
  let (p, q) = nashMisto2x2(matching)
  partes.add("2. Matching pennies — Nash misto")
  partes.add("   Linha joga cara com p = " & fmt(p) &
    "; coluna joga cara com q = " & fmt(q))
  partes.add("   Sem equilíbrio puro: cada um randomiza 50/50.")
  partes.add("")
  let rps = jogoPedraPapelTesoura()
  let mm = minimax(rps.a)
  partes.add("3. Pedra-papel-tesoura — minimax (soma zero)")
  partes.add("   Valor do jogo: " & fmt(mm.valor))
  var xs: seq[string] = @[]
  var ys: seq[string] = @[]
  for v in mm.linha:
    xs.add(fmt(v))
  for v in mm.coluna:
    ys.add(fmt(v))
  partes.add("   Estratégia ótima da linha: (" & xs.join(", ") & ")")
  partes.add("   Estratégia ótima da coluna: (" & ys.join(", ") & ")")
  partes.add("")
  partes.add("4. " & textoTorneio())
  partes.add("")
  partes.add("5. Dinâmica do replicador — dilema do prisioneiro")
  partes.add("   Fração de cooperadores (começando em 0,50):")
  let traj = replicadorTrajetoria(dilema.a, @[0.5, 0.5], 500, 0.01)
  var tempos: seq[string] = @[]
  for t in 0 .. 5:
    tempos.add("t=" & $t & ": " & fmt(traj[t * 100][0]))
  partes.add("   " & tempos.join("  "))
  partes.add("   A cooperação some: quem trai sempre toma conta da população.")
  partes.add("")
  let valores = @[10.0, 8.0, 6.0]
  let lp = leilaoPrimeiroPreco(valores)
  let sp = leilaoSegundoPreco(valores)
  var lances: seq[string] = @[]
  for v in lp.lances:
    lances.add(fmt(v))
  partes.add("6. Leilões — valores [10, 8, 6]")
  partes.add("   Primeiro preço: vence o licitante " & $(lp.vencedor + 1) &
    " e paga " & fmt(lp.pagamento) & " (lances: " & lances.join(", ") & ")")
  partes.add("   Segundo preço (Vickrey): vence o licitante " &
    $(sp.vencedor + 1) & " e paga " & fmt(sp.pagamento))
  partes.add("   Receita esperada com 3 licitantes (valores uniformes): " &
    fmt(receitaEsperada(3)) & " nos dois formatos.")
  partes.add("")
  let (phi, v) = shapleyExemplo()
  var phis: seq[string] = @[]
  for x in phi:
    phis.add(fmt(x))
  var soma = 0.0
  for x in phi:
    soma += x
  partes.add("7. Valor de Shapley — jogo cooperativo com 3 jogadores")
  partes.add("   phi = (" & phis.join(", ") & ")")
  partes.add("   Soma = " & fmt(soma) & " = v({1,2,3}) = " & fmt(v[^1]))
  partes.join("\n")
