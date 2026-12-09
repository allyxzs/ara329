## test_ara329.nim — Suíte de testes do ARA 329 (unittest).
## Rode com: nim c -r tests/test_ara329.nim

import unittest, json, math, random, strutils, tables
import ../src/jogos
import ../src/torneio
import ../src/svg
import ../src/web
import ../src/demo

proc perto(a, b: float, tol: float = 1e-9): bool =
  abs(a - b) < tol

suite "Nash puro":
  test "dilema do prisioneiro: único Nash é (trair, trair)":
    check equilibriosPuros(jogoDilema()) == @[(1, 1)]

  test "matching pennies: nenhum Nash puro":
    check equilibriosPuros(jogoMatching()).len == 0

  test "caça ao cervo: dois Nash puros":
    check equilibriosPuros(jogoCacaCervo()) == @[(0, 0), (1, 1)]

  test "batalha dos sexos: dois Nash puros":
    check equilibriosPuros(jogoBatalhaSexos()) == @[(0, 0), (1, 1)]

  test "pedra-papel-tesoura: nenhum Nash puro":
    check equilibriosPuros(jogoPedraPapelTesoura()).len == 0

suite "Nash misto 2x2":
  test "matching pennies: 50/50":
    let (p, q) = nashMisto2x2(jogoMatching())
    check perto(p, 0.5)
    check perto(q, 0.5)

  test "batalha dos sexos: p=0.6, q=0.4":
    let (p, q) = nashMisto2x2(jogoBatalhaSexos())
    check perto(p, 0.6)
    check perto(q, 0.4)

  test "dilema do prisioneiro: sem Nash misto interior":
    expect ValueError:
      discard nashMisto2x2(jogoDilema())

  test "jogo 3x3: Nash misto analítico recusa":
    expect ValueError:
      discard nashMisto2x2(jogoPedraPapelTesoura())

suite "Eliminação de dominadas":
  test "dilema reduz para 1x1 com (-2, -2)":
    let r = eliminaDominadas(jogoDilema())
    check r.linhas == 1
    check r.colunas == 1
    check perto(r.a[0][0], -2.0)
    check perto(r.b[0][0], -2.0)

  test "matching pennies não tem dominadas":
    let r = eliminaDominadas(jogoMatching())
    check r.linhas == 2
    check r.colunas == 2

  test "eliminação simultânea de linha e coluna":
    let g = novoJogo(@[@[5.0, 5.0], @[1.0, 1.0]],
      @[@[1.0, 2.0], @[3.0, 4.0]])
    let r = eliminaDominadas(g)
    check r.linhas == 1
    check r.colunas == 1
    check perto(r.a[0][0], 5.0)
    check perto(r.b[0][0], 2.0)

  test "eliminação iterada em 3x3":
    let g = novoJogo(
      @[@[4.0, 3.0, 2.0], @[3.0, 2.0, 1.0], @[1.0, 0.0, 0.0]],
      @[@[1.0, 2.0, 3.0], @[2.0, 3.0, 4.0], @[4.0, 5.0, 6.0]])
    let r = eliminaDominadas(g)
    check r.linhas == 1
    check r.colunas == 1
    check perto(r.a[0][0], 2.0)
    check perto(r.b[0][0], 3.0)

suite "Minimax (soma zero)":
  test "pedra-papel-tesoura: valor 0, (1/3, 1/3, 1/3)":
    let mm = minimax(jogoPedraPapelTesoura().a)
    check perto(mm.valor, 0.0, 1e-6)
    for v in mm.linha:
      check perto(v, 1.0 / 3.0, 1e-6)
    for v in mm.coluna:
      check perto(v, 1.0 / 3.0, 1e-6)

  test "2x2 sem sela: valor 1.5, linha 50/50, coluna 25/75":
    let mm = minimax(@[@[3.0, 1.0], @[0.0, 2.0]])
    check perto(mm.valor, 1.5, 1e-6)
    check perto(mm.linha[0], 0.5, 1e-6)
    check perto(mm.linha[1], 0.5, 1e-6)
    check perto(mm.coluna[0], 0.25, 1e-6)
    check perto(mm.coluna[1], 0.75, 1e-6)

  test "ponto de sela: valor 2 em (1, 1)":
    let mm = minimax(@[@[5.0, 1.0], @[4.0, 2.0]])
    check perto(mm.valor, 2.0)
    check mm.linha == @[0.0, 1.0]
    check mm.coluna == @[0.0, 1.0]

  test "matching pennies: valor 0":
    let mm = minimax(jogoMatching().a)
    check perto(mm.valor, 0.0, 1e-6)
    check perto(mm.linha[0], 0.5, 1e-6)

  test "sela em 3x3: valor 1 em (0, 0)":
    let mm = minimax(@[@[1.0, 2.0, 3.0], @[0.0, 1.0, 2.0],
      @[-1.0, 0.0, 1.0]])
    check perto(mm.valor, 1.0)
    check mm.linha == @[1.0, 0.0, 0.0]
    check mm.coluna == @[1.0, 0.0, 0.0]

  test "suporte de tamanho 2: valor 0, terceira estratégia com peso 0":
    let mm = minimax(@[@[1.0, -1.0, 0.0], @[-1.0, 1.0, 0.0],
      @[0.0, 0.0, -1.0]])
    check perto(mm.valor, 0.0, 1e-6)
    check perto(mm.linha[0], 0.5, 1e-6)
    check perto(mm.linha[1], 0.5, 1e-6)
    check perto(mm.linha[2], 0.0, 1e-6)

  test "sela em 2x3: valor 1 em (0, 1)":
    let mm = minimax(@[@[4.0, 1.0, 2.0], @[3.0, 0.0, 5.0]])
    check perto(mm.valor, 1.0)
    check mm.linha == @[1.0, 0.0]
    check mm.coluna == @[0.0, 1.0, 0.0]

suite "Sistema linear":
  test "resolve sistema 2x2":
    let x = resolveSistema(@[@[2.0, 1.0], @[1.0, 3.0]], @[5.0, 10.0])
    check perto(x[0], 1.0)
    check perto(x[1], 3.0)

  test "sistema singular levanta ValueError":
    expect ValueError:
      discard resolveSistema(@[@[1.0, 2.0], @[2.0, 4.0]], @[3.0, 6.0])

suite "Torneio do dilema iterado":
  test "Tit-for-Tat vs Sempre Trai, 200 rodadas: (-401, -398)":
    var rng = initRand(42)
    let (a, b) = jogaPartida(TitForTat, SempreTrai, 200, rng)
    check perto(a, -401.0)
    check perto(b, -398.0)

  test "Tit-for-Tat vs Tit-for-Tat: (-200, -200)":
    var rng = initRand(42)
    let (a, b) = jogaPartida(TitForTat, TitForTat, 200, rng)
    check perto(a, -200.0)
    check perto(b, -200.0)

  test "Sempre Coopera vs Sempre Coopera: (-200, -200)":
    var rng = initRand(42)
    let (a, b) = jogaPartida(SempreCoopera, SempreCoopera, 200, rng)
    check perto(a, -200.0)
    check perto(b, -200.0)

  test "Sempre Trai vs Sempre Trai: (-400, -400)":
    var rng = initRand(42)
    let (a, b) = jogaPartida(SempreTrai, SempreTrai, 200, rng)
    check perto(a, -400.0)
    check perto(b, -400.0)

  test "Rancoroso vs Sempre Trai: (-401, -398)":
    var rng = initRand(42)
    let (a, b) = jogaPartida(Rancoroso, SempreTrai, 200, rng)
    check perto(a, -401.0)
    check perto(b, -398.0)

  test "Pavlov vs Sempre Coopera: (-200, -200)":
    var rng = initRand(42)
    let (a, b) = jogaPartida(Pavlov, SempreCoopera, 200, rng)
    check perto(a, -200.0)
    check perto(b, -200.0)

  test "Pavlov vs Sempre Trai: (-401, -398)":
    var rng = initRand(42)
    let (a, b) = jogaPartida(Pavlov, SempreTrai, 200, rng)
    check perto(a, -401.0)
    check perto(b, -398.0)

  test "Pavlov vs Pavlov: (-200, -200)":
    var rng = initRand(42)
    let (a, b) = jogaPartida(Pavlov, Pavlov, 200, rng)
    check perto(a, -200.0)
    check perto(b, -200.0)

  test "Rancoroso vs Rancoroso: (-200, -200)":
    var rng = initRand(42)
    let (a, b) = jogaPartida(Rancoroso, Rancoroso, 200, rng)
    check perto(a, -200.0)
    check perto(b, -200.0)

  test "Tit-for-Tat vs Rancoroso: (-200, -200)":
    var rng = initRand(42)
    let (a, b) = jogaPartida(TitForTat, Rancoroso, 200, rng)
    check perto(a, -200.0)
    check perto(b, -200.0)

  test "torneio é determinístico (mesma seed, mesmo ranking)":
    check torneio(200) == torneio(200)

  test "ranking tem 6 estratégias, ordenado, Rancoroso em 1º":
    let r = torneio(200)
    check r.len == 6
    check r[0].estrategia == Rancoroso
    for i in 1 ..< r.len:
      check r[i - 1].pontos >= r[i].pontos

  test "Aleatório com seed fixa é reproduzível":
    var rng1 = initRand(7)
    var rng2 = initRand(7)
    let p1 = jogaPartida(Aleatorio, SempreCoopera, 50, rng1)
    let p2 = jogaPartida(Aleatorio, SempreCoopera, 50, rng2)
    check p1 == p2

  test "matriz do torneio: diagonal é o auto-jogo (um lado)":
    let m = matrizTorneio(200)
    check m.len == 6
    check perto(m[0][0], -200.0)
    check perto(m[1][1], -400.0)

suite "Dinâmica do replicador":
  test "dilema converge para só traidores":
    let traj = replicadorTrajetoria(jogoDilema().a, @[0.5, 0.5], 2000, 0.01)
    check traj[^1][1] > 0.99

  test "dilema converge de 0.90 também":
    let traj = replicadorTrajetoria(jogoDilema().a, @[0.9, 0.1], 2000, 0.01)
    check traj[^1][1] > 0.99

  test "pedra-papel-tesoura fica em (1/3, 1/3, 1/3)":
    let a = jogoPedraPapelTesoura().a
    let traj = replicadorTrajetoria(a, @[1.0 / 3.0, 1.0 / 3.0,
      1.0 / 3.0], 100, 0.01)
    for v in traj[^1]:
      check perto(v, 1.0 / 3.0, 1e-6)

  test "soma das frações fica em 1":
    let traj = replicadorTrajetoria(jogoDilema().a, @[0.5, 0.5], 500, 0.01)
    for x in traj:
      check perto(x[0] + x[1], 1.0, 1e-9)

  test "frações ficam em [0, 1]":
    let traj = replicadorTrajetoria(jogoDilema().a, @[0.5, 0.5], 500, 0.01)
    for x in traj:
      check x[0] >= 0.0 and x[0] <= 1.0
      check x[1] >= 0.0 and x[1] <= 1.0

  test "falcão-pomba converge para 50% de falcões":
    let a = @[@[-1.0, 2.0], @[0.0, 1.0]]
    let traj = replicadorTrajetoria(a, @[0.9, 0.1], 3000, 0.01)
    check abs(traj[^1][0] - 0.5) < 0.02

  test "trajetória tem passos + 1 pontos":
    let traj = replicadorTrajetoria(jogoDilema().a, @[0.5, 0.5], 100, 0.01)
    check traj.len == 101

suite "Leilões":
  test "primeiro preço com [10, 8, 6]: vence 1, paga 20/3":
    let r = leilaoPrimeiroPreco(@[10.0, 8.0, 6.0])
    check r.vencedor == 0
    check perto(r.pagamento, 20.0 / 3.0, 1e-9)
    check perto(r.lances[0], 20.0 / 3.0, 1e-9)
    check perto(r.lances[1], 16.0 / 3.0, 1e-9)
    check perto(r.lances[2], 4.0, 1e-9)

  test "segundo preço com [10, 8, 6]: vence 1, paga 8":
    let r = leilaoSegundoPreco(@[10.0, 8.0, 6.0])
    check r.vencedor == 0
    check perto(r.pagamento, 8.0)

  test "receita esperada: 1/3, 1/2, 2/3":
    check perto(receitaEsperada(2), 1.0 / 3.0)
    check perto(receitaEsperada(3), 0.5)
    check perto(receitaEsperada(5), 2.0 / 3.0)

  test "lances do primeiro preço são (n-1)/n dos valores":
    let r = leilaoPrimeiroPreco(@[4.0, 9.0])
    check perto(r.lances[0], 2.0)
    check perto(r.lances[1], 4.5)

  test "segundo preço com um só licitante paga 0":
    let r = leilaoSegundoPreco(@[7.0])
    check r.vencedor == 0
    check perto(r.pagamento, 0.0)

  test "empate no primeiro preço: vence o primeiro índice":
    let r = leilaoPrimeiroPreco(@[5.0, 5.0])
    check r.vencedor == 0
    check perto(r.pagamento, 2.5)

  test "leilão sem licitantes levanta ValueError":
    expect ValueError:
      discard leilaoPrimeiroPreco(newSeq[float]())
    expect ValueError:
      discard leilaoSegundoPreco(newSeq[float]())

suite "Valor de Shapley":
  test "exemplo com 3 jogadores: (7/3, 10/3, 13/3)":
    let (phi, _) = shapleyExemplo()
    check perto(phi[0], 7.0 / 3.0, 1e-9)
    check perto(phi[1], 10.0 / 3.0, 1e-9)
    check perto(phi[2], 13.0 / 3.0, 1e-9)

  test "soma de Shapley é o valor da grande coalizão":
    let (phi, v) = shapleyExemplo()
    var soma = 0.0
    for x in phi:
      soma += x
    check perto(soma, v[^1])

  test "jogadores simétricos dividem igual":
    let phi = shapley(@[0.0, 1.0, 1.0, 2.0, 1.0, 2.0, 2.0, 3.0], 3)
    for x in phi:
      check perto(x, 1.0)

  test "jogador nulo recebe 0":
    let phi = shapley(@[0.0, 1.0, 2.0, 4.0, 0.0, 1.0, 2.0, 4.0], 3)
    check perto(phi[2], 0.0)
    check perto(phi[0], 1.5)
    check perto(phi[1], 2.5)

  test "Shapley com 2 jogadores: (2.5, 3.5)":
    let phi = shapley(@[0.0, 1.0, 2.0, 6.0], 2)
    check perto(phi[0], 2.5)
    check perto(phi[1], 3.5)

  test "função característica com tamanho errado levanta ValueError":
    expect ValueError:
      discard shapley(@[0.0, 1.0, 2.0], 3)

suite "SVG":
  test "heatmap tem abertura e fechamento de svg":
    let s = heatmapMatriz(jogoDilema().a, "Teste",
      @["coopera", "trai"], @["coopera", "trai"])
    check s.startsWith("<svg")
    check s.endsWith("</svg>")

  test "heatmap 2x2 tem 4 células mais o fundo":
    let s = heatmapMatriz(jogoDilema().a, "Teste",
      @["coopera", "trai"], @["coopera", "trai"])
    check count(s, "<rect") == 5

  test "heatmap mostra os valores das células":
    let s = heatmapMatriz(jogoDilema().a, "Teste",
      @["coopera", "trai"], @["coopera", "trai"])
    check s.contains("-1.0")
    check s.contains("-3.0")

  test "trajetórias têm 3 polylines":
    let trajs = @[@[0.9, 0.5, 0.1], @[0.5, 0.5, 0.5], @[0.1, 0.5, 0.9]]
    let s = trajetoriasSVG(trajs, @["a", "b", "c"], "Título", 2)
    check count(s, "<polyline") == 3
    check s.contains("Título")

  test "cor do mapa de calor: mínimo claro, máximo escuro":
    check corMapaCalor(0.0, 0.0, 10.0) == "#f7fbff"
    check corMapaCalor(10.0, 0.0, 10.0) == "#08306b"

suite "Parsing e erros de entrada":
  test "parseMatriz lê '1,2;3,4'":
    check parseMatriz("1,2;3,4") == @[@[1.0, 2.0], @[3.0, 4.0]]

  test "parseMatriz aceita espaços":
    check parseMatriz("1, 2 ; 3, 4") == @[@[1.0, 2.0], @[3.0, 4.0]]

  test "parseMatriz recusa linhas desiguais":
    expect ValueError:
      discard parseMatriz("1,2;3")

  test "parseMatriz recusa string vazia":
    expect ValueError:
      discard parseMatriz("")

  test "parseMatriz recusa não-números":
    expect ValueError:
      discard parseMatriz("a,b;c,d")

  test "novoJogo recusa matrizes de tamanhos diferentes":
    expect ValueError:
      discard novoJogo(@[@[1.0, 2.0]], @[@[1.0], @[2.0]])

  test "é soma zero: matching sim, dilema não":
    check ehSomaZero(jogoMatching())
    check not ehSomaZero(jogoDilema())

suite "Web e demo":
  test "parseQuery lê pares chave=valor":
    let q = parseQuery("jogo=dilema&rodadas=200")
    check q["jogo"] == "dilema"
    check q["rodadas"] == "200"

  test "jogoDaQuery sem parâmetros levanta ValueError":
    expect ValueError:
      discard jogoDaQuery(initTable[string, string]())

  test "jogoDaQuery com jogo desconhecido levanta ValueError":
    var q = initTable[string, string]()
    q["jogo"] = "inexistente"
    expect ValueError:
      discard jogoDaQuery(q)

  test "jsonNash do dilema: 1 equilíbrio puro, redução 1x1":
    let j = parseJson(jsonNash("dilema", jogoDilema()))
    check j["equilibrios_puros"].len == 1
    check j["equilibrios_puros"][0][0].getInt() == 1
    check j["equilibrios_puros"][0][1].getInt() == 1
    check j["reducao_dominadas"]["linhas"].getInt() == 1
    check j["nash_misto"].kind == JNull

  test "jsonNash de pedra-papel-tesoura traz o minimax":
    let j = parseJson(jsonNash("pedra-papel-tesoura",
      jogoPedraPapelTesoura()))
    check perto(j["minimax"]["valor"].getFloat(), 0.0, 1e-6)
    check j["minimax"]["linha"].len == 3

  test "jsonTorneio tem ranking com 6 estratégias":
    let j = parseJson(jsonTorneio(200))
    check j["ranking"].len == 6
    check j["rodadas"].getInt() == 200

  test "página inicial cita a API e o nome do projeto":
    let html = paginaInicial()
    check html.contains("/api/nash")
    check html.contains("ARA 329")

  test "demo contém o slogan e os valores de Shapley":
    let d = demoTexto()
    check d.contains("ARA 329")
    check d.contains("Todo jogo tem um equilíbrio")
    check d.contains("2.3333")
    check d.contains("Rancoroso (Grim)")
