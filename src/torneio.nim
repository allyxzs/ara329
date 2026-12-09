## torneio.nim — Dilema do prisioneiro iterado (torneio round-robin)
## e dinâmica do replicador.
##
## Coopera = true, trai = false. Payoffs por rodada (anos de prisão
## com sinal negativo): CC = (-1,-1), CD = (-3,0), DC = (0,-3),
## DD = (-2,-2). Quanto maior (menos negativo), melhor.

import algorithm, math, random
import jogos

type
  Estrategia* = enum
    SempreCoopera, SempreTrai, TitForTat, Rancoroso, Pavlov, Aleatorio

const TodasEstrategias* = [SempreCoopera, SempreTrai, TitForTat,
  Rancoroso, Pavlov, Aleatorio]

proc nome*(e: Estrategia): string =
  case e
  of SempreCoopera: "Sempre Coopera"
  of SempreTrai: "Sempre Trai"
  of TitForTat: "Tit-for-Tat"
  of Rancoroso: "Rancoroso (Grim)"
  of Pavlov: "Pavlov"
  of Aleatorio: "Aleatório"

proc descricao*(e: Estrategia): string =
  case e
  of SempreCoopera: "coopera sempre, não importa o que o outro faça"
  of SempreTrai: "trai sempre, não importa o que o outro faça"
  of TitForTat: "começa cooperando e depois copia a última jogada do outro"
  of Rancoroso: "coopera até a primeira traição; depois trai para sempre"
  of Pavlov: "repete a jogada quando deu certo, troca quando deu errado"
  of Aleatorio: "sorteia cooperar ou trair a cada rodada"

proc proximaJogada*(e: Estrategia, minhaHist, oppHist: seq[bool],
    rng: var Rand): bool =
  case e
  of SempreCoopera:
    true
  of SempreTrai:
    false
  of TitForTat:
    if oppHist.len == 0: true else: oppHist[^1]
  of Rancoroso:
    for jogada in oppHist:
      if not jogada:
        return false
    true
  of Pavlov:
    if minhaHist.len == 0:
      true
    elif minhaHist[^1] == oppHist[^1]:
      minhaHist[^1]
    else:
      not minhaHist[^1]
  of Aleatorio:
    rng.rand(1.0) < 0.5

proc payoffDilema*(eu, outro: bool): tuple[eu: float, outro: float] =
  if eu and outro:
    (-1.0, -1.0)
  elif eu and not outro:
    (-3.0, 0.0)
  elif not eu and outro:
    (0.0, -3.0)
  else:
    (-2.0, -2.0)

proc jogaPartida*(a, b: Estrategia, rodadas: int,
    rng: var Rand): tuple[a: float, b: float] =
  var histA: seq[bool] = @[]
  var histB: seq[bool] = @[]
  var somaA = 0.0
  var somaB = 0.0
  for _ in 0 ..< rodadas:
    let ja = proximaJogada(a, histA, histB, rng)
    let jb = proximaJogada(b, histB, histA, rng)
    let (pa, pb) = payoffDilema(ja, jb)
    somaA += pa
    somaB += pb
    histA.add(ja)
    histB.add(jb)
  (a: somaA, b: somaB)

proc torneio*(rodadas: int,
    seed: int64 = 42): seq[tuple[estrategia: Estrategia, pontos: float]] =
  ## Round-robin: cada estratégia joga contra todas, inclusive contra
  ## ela mesma. O gerador aleatório tem seed fixa: o torneio é
  ## determinístico e reproduzível.
  var rng = initRand(seed)
  var pontos = newSeq[float](TodasEstrategias.len)
  for i in 0 ..< TodasEstrategias.len:
    for j in i ..< TodasEstrategias.len:
      let (pa, pb) = jogaPartida(TodasEstrategias[i], TodasEstrategias[j],
        rodadas, rng)
      pontos[i] += pa
      pontos[j] += pb
  var ranking: seq[tuple[estrategia: Estrategia, pontos: float]] = @[]
  for i in 0 ..< TodasEstrategias.len:
    ranking.add((TodasEstrategias[i], pontos[i]))
  ranking.sort(proc(x, y: tuple[estrategia: Estrategia,
      pontos: float]): int = cmp(y.pontos, x.pontos))
  ranking

proc matrizTorneio*(rodadas: int,
    seed: int64 = 42): seq[seq[float]] =
  ## Matriz de resultados: célula [i][j] é a pontuação da estratégia i
  ## contra a estratégia j (soma das duas ordens não se aplica: cada
  ## par joga uma vez, e a matriz guarda os dois lados).
  var rng = initRand(seed)
  var m = novaMatriz(TodasEstrategias.len, TodasEstrategias.len)
  for i in 0 ..< TodasEstrategias.len:
    for j in 0 ..< TodasEstrategias.len:
      let (pa, _) = jogaPartida(TodasEstrategias[i], TodasEstrategias[j],
        rodadas, rng)
      m[i][j] = pa
  m

proc fitnessMedia(x: seq[float], a: Matriz): float =
  var s = 0.0
  for i in 0 ..< x.len:
    var fi = 0.0
    for j in 0 ..< x.len:
      fi += a[i][j] * x[j]
    s += x[i] * fi
  s

proc replicadorPasso*(x: seq[float], a: Matriz, dt: float): seq[float] =
  ## Um passo de Euler da dinâmica do replicador:
  ## dx_i/dt = x_i * (fitness_i - fitness média). A soma é
  ## renormalizada para compensar o erro numérico do passo.
  let n = x.len
  result = newSeq[float](n)
  let media = fitnessMedia(x, a)
  for i in 0 ..< n:
    var fi = 0.0
    for j in 0 ..< n:
      fi += a[i][j] * x[j]
    result[i] = x[i] + dt * x[i] * (fi - media)
  var soma = 0.0
  for v in result:
    soma += v
  for i in 0 ..< n:
    result[i] /= soma

proc replicadorTrajetoria*(a: Matriz, x0: seq[float], passos: int,
    dt: float): seq[seq[float]] =
  result = @[x0]
  var x = x0
  for _ in 1 .. passos:
    x = replicadorPasso(x, a, dt)
    result.add(x)
