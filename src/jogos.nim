## jogos.nim — Jogos bimatriciais, equilíbrios de Nash, minimax,
## eliminação de dominadas, valor de Shapley e leilões.
##
## Tudo em ponto flutuante, com tolerância `Eps` nas comparações.
## Os payoffs usam a convenção "quanto maior, melhor" (anos de prisão
## entram com sinal negativo no dilema do prisioneiro).

import math, sequtils, strutils

const Eps* = 1e-9

type
  Matriz* = seq[seq[float]]
  Jogo* = object
    a*: Matriz ## payoffs do jogador linha
    b*: Matriz ## payoffs do jogador coluna

proc novaMatriz*(linhas, colunas: int, v: float = 0.0): Matriz =
  result = newSeq[seq[float]](linhas)
  for i in 0 ..< linhas:
    result[i] = newSeq[float](colunas)
    for j in 0 ..< colunas:
      result[i][j] = v

proc novoJogo*(a, b: Matriz): Jogo =
  if a.len == 0 or b.len == 0:
    raise newException(ValueError, "matrizes vazias")
  if a.len != b.len:
    raise newException(ValueError, "matrizes com número diferente de linhas")
  for i in 0 ..< a.len:
    if a[i].len != b[i].len:
      raise newException(ValueError, "matrizes com número diferente de colunas")
    if a[i].len == 0:
      raise newException(ValueError, "matriz com linha vazia")
  Jogo(a: a, b: b)

proc linhas*(g: Jogo): int = g.a.len
proc colunas*(g: Jogo): int = g.a[0].len

proc ehSomaZero*(g: Jogo): bool =
  for i in 0 ..< g.linhas:
    for j in 0 ..< g.colunas:
      if abs(g.a[i][j] + g.b[i][j]) > Eps:
        return false
  true

proc equilibriosPuros*(g: Jogo): seq[(int, int)] =
  ## Todas as células (i, j) em que a linha i é melhor resposta à
  ## coluna j e a coluna j é melhor resposta à linha i.
  result = @[]
  for i in 0 ..< g.linhas:
    for j in 0 ..< g.colunas:
      var melhorLinha = true
      for k in 0 ..< g.linhas:
        if g.a[k][j] > g.a[i][j] + Eps:
          melhorLinha = false
          break
      if not melhorLinha:
        continue
      var melhorColuna = true
      for k in 0 ..< g.colunas:
        if g.b[i][k] > g.b[i][j] + Eps:
          melhorColuna = false
          break
      if melhorColuna:
        result.add((i, j))

proc nashMisto2x2*(g: Jogo): tuple[p, q: float] =
  ## Equilíbrio de Nash em estratégias mistas para jogos 2x2, pela
  ## condição de indiferença. `p` é a probabilidade de o jogador linha
  ## jogar a linha 0; `q`, a de o jogador coluna jogar a coluna 0.
  ## Levanta ValueError quando não há equilíbrio misto interior.
  if g.linhas != 2 or g.colunas != 2:
    raise newException(ValueError, "Nash misto analítico só para jogos 2x2")
  let a = g.a
  let b = g.b
  let denQ = a[0][0] - a[1][0] - a[0][1] + a[1][1]
  let denP = b[0][0] - b[0][1] - b[1][0] + b[1][1]
  if abs(denQ) < Eps or abs(denP) < Eps:
    raise newException(ValueError,
      "sem equilíbrio misto interior (denominador zero)")
  let q = (a[1][1] - a[0][1]) / denQ
  let p = (b[1][1] - b[1][0]) / denP
  if p < -Eps or p > 1.0 + Eps or q < -Eps or q > 1.0 + Eps:
    raise newException(ValueError,
      "equilíbrio misto fora do intervalo [0, 1]")
  (p: clamp(p, 0.0, 1.0), q: clamp(q, 0.0, 1.0))

proc eliminaDominadas*(g: Jogo): Jogo =
  ## Eliminação iterada de estratégias estritamente dominadas, até o
  ## ponto fixo. Devolve o jogo reduzido (mesma ordem de linhas/colunas).
  var linhasAtivas = toSeq(0 ..< g.linhas)
  var colunasAtivas = toSeq(0 ..< g.colunas)
  var mudou = true
  while mudou:
    mudou = false
    var novasLinhas: seq[int] = @[]
    for i in linhasAtivas:
      var dominada = false
      for k in linhasAtivas:
        if k == i:
          continue
        var domina = true
        for j in colunasAtivas:
          if g.a[k][j] <= g.a[i][j] + Eps:
            domina = false
            break
        if domina:
          dominada = true
          break
      if not dominada:
        novasLinhas.add(i)
    if novasLinhas.len < linhasAtivas.len:
      linhasAtivas = novasLinhas
      mudou = true
    var novasColunas: seq[int] = @[]
    for j in colunasAtivas:
      var dominada = false
      for k in colunasAtivas:
        if k == j:
          continue
        var domina = true
        for i in linhasAtivas:
          if g.b[i][k] <= g.b[i][j] + Eps:
            domina = false
            break
        if domina:
          dominada = true
          break
      if not dominada:
        novasColunas.add(j)
    if novasColunas.len < colunasAtivas.len:
      colunasAtivas = novasColunas
      mudou = true
  var aRed = novaMatriz(linhasAtivas.len, colunasAtivas.len)
  var bRed = novaMatriz(linhasAtivas.len, colunasAtivas.len)
  for ii, i in linhasAtivas:
    for jj, j in colunasAtivas:
      aRed[ii][jj] = g.a[i][j]
      bRed[ii][jj] = g.b[i][j]
  Jogo(a: aRed, b: bRed)

proc resolveSistema*(m: Matriz, rhs: seq[float]): seq[float] =
  ## Eliminação de Gauss com pivoteamento parcial.
  ## Levanta ValueError se o sistema for singular.
  let n = rhs.len
  var aug = newSeq[seq[float]](n)
  for i in 0 ..< n:
    aug[i] = m[i] & @[rhs[i]]
  for col in 0 ..< n:
    var pivo = col
    for r in col + 1 ..< n:
      if abs(aug[r][col]) > abs(aug[pivo][col]):
        pivo = r
    if abs(aug[pivo][col]) < 1e-12:
      raise newException(ValueError, "sistema singular")
    if pivo != col:
      swap(aug[pivo], aug[col])
    for r in col + 1 ..< n:
      let f = aug[r][col] / aug[col][col]
      for c in col ..< n + 1:
        aug[r][c] -= f * aug[col][c]
  result = newSeq[float](n)
  for i in countdown(n - 1, 0):
    var s = aug[i][n]
    for c in i + 1 ..< n:
      s -= aug[i][c] * result[c]
    result[i] = s / aug[i][i]

iterator combinacoes(n, k: int): seq[int] =
  ## Todos os subconjuntos de tamanho k de {0..n-1}, em ordem.
  if k <= n and k > 0:
    var idx = toSeq(0 ..< k)
    while true:
      yield idx
      var i = k - 1
      while i >= 0 and idx[i] == n - k + i:
        dec i
      if i < 0:
        break
      inc idx[i]
      for j in i + 1 ..< k:
        idx[j] = idx[j - 1] + 1

type
  Minimax* = object
    valor*: float
    linha*: seq[float] ## estratégia ótima do jogador linha
    coluna*: seq[float] ## estratégia ótima do jogador coluna

proc minimax*(a: Matriz): Minimax =
  ## Valor do jogo e estratégias ótimas de um jogo de soma zero.
  ## Primeiro procura um ponto de sela; senão, enumera suportes de
  ## tamanho crescente e resolve os sistemas de indiferença.
  let m = a.len
  let n = a[0].len
  for i in 0 ..< m:
    for j in 0 ..< n:
      var minLinha = true
      for jj in 0 ..< n:
        if a[i][jj] < a[i][j] - Eps:
          minLinha = false
      var maxColuna = true
      for ii in 0 ..< m:
        if a[ii][j] > a[i][j] + Eps:
          maxColuna = false
      if minLinha and maxColuna:
        var x = newSeq[float](m)
        var y = newSeq[float](n)
        x[i] = 1.0
        y[j] = 1.0
        return Minimax(valor: if a[i][j] == 0.0: 0.0 else: a[i][j],
          linha: x, coluna: y)
  for k in 1 .. min(m, n):
    for linhasSup in combinacoes(m, k):
      for colunasSup in combinacoes(n, k):
        var matX = novaMatriz(k + 1, k + 1)
        var rhsX = newSeq[float](k + 1)
        for jj, j in colunasSup:
          for ii, i in linhasSup:
            matX[jj][ii] = a[i][j]
          matX[jj][k] = -1.0
        for ii in 0 ..< k:
          matX[k][ii] = 1.0
        rhsX[k] = 1.0
        var x: seq[float]
        try:
          x = resolveSistema(matX, rhsX)
        except ValueError:
          continue
        let v = x[k]
        var matY = novaMatriz(k + 1, k + 1)
        var rhsY = newSeq[float](k + 1)
        for ii, i in linhasSup:
          for jj, j in colunasSup:
            matY[ii][jj] = a[i][j]
          matY[ii][k] = -1.0
        for jj in 0 ..< k:
          matY[k][jj] = 1.0
        rhsY[k] = 1.0
        var y: seq[float]
        try:
          y = resolveSistema(matY, rhsY)
        except ValueError:
          continue
        if abs(y[k] - v) > 1e-6:
          continue
        var ok = true
        for t in 0 ..< k:
          if x[t] < -1e-9 or y[t] < -1e-9:
            ok = false
        if not ok:
          continue
        var xs = newSeq[float](m)
        var ys = newSeq[float](n)
        for t, i in linhasSup:
          xs[i] = max(x[t], 0.0)
        for t, j in colunasSup:
          ys[j] = max(y[t], 0.0)
        for i in 0 ..< m:
          var s = 0.0
          for j in 0 ..< n:
            s += a[i][j] * ys[j]
          if s > v + 1e-6:
            ok = false
        for j in 0 ..< n:
          var s = 0.0
          for i in 0 ..< m:
            s += xs[i] * a[i][j]
          if s < v - 1e-6:
            ok = false
        if ok:
          return Minimax(valor: if v == 0.0: 0.0 else: v, linha: xs,
            coluna: ys)
  raise newException(ValueError, "minimax não encontrado")

proc fatorial(n: int): float =
  result = 1.0
  for i in 2 .. n:
    result *= float(i)

proc shapley*(v: seq[float], n: int): seq[float] =
  ## Valor de Shapley para n jogadores. `v` é a função característica
  ## indexada por máscara de bits (2^n valores, v[0] = 0).
  if v.len != (1 shl n):
    raise newException(ValueError,
      "função característica deve ter 2^n valores")
  result = newSeq[float](n)
  let fn = fatorial(n)
  for i in 0 ..< n:
    var soma = 0.0
    for mask in 0 ..< (1 shl n):
      if (mask and (1 shl i)) != 0:
        continue
      var tamanho = 0
      for j in 0 ..< n:
        if (mask and (1 shl j)) != 0:
          inc tamanho
      let peso = fatorial(tamanho) * fatorial(n - tamanho - 1) / fn
      soma += peso * (v[mask or (1 shl i)] - v[mask])
    result[i] = soma

proc shapleyExemplo*(): tuple[phi: seq[float], v: seq[float]] =
  ## Exemplo com 3 jogadores, conferível à mão:
  ## v({1})=1, v({2})=2, v({3})=3, v({1,2})=5, v({1,3})=6,
  ## v({2,3})=7, v({1,2,3})=10. Resultado: (7/3, 10/3, 13/3).
  let v = @[0.0, 1.0, 2.0, 5.0, 3.0, 6.0, 7.0, 10.0]
  (phi: shapley(v, 3), v: v)

proc leilaoPrimeiroPreco*(valores: seq[float]): tuple[vencedor: int,
    pagamento: float, lances: seq[float]] =
  ## Primeiro preço com valores uniformes em [0, Vmax]: o lance de
  ## equilíbrio simétrico é b_i = (n-1)/n * v_i. Vence o maior lance.
  if valores.len == 0:
    raise newException(ValueError, "sem licitantes")
  let n = valores.len
  var lances = newSeq[float](n)
  for i in 0 ..< n:
    lances[i] = float(n - 1) / float(n) * valores[i]
  var vencedor = 0
  for i in 1 ..< n:
    if lances[i] > lances[vencedor]:
      vencedor = i
  (vencedor: vencedor, pagamento: lances[vencedor], lances: lances)

proc leilaoSegundoPreco*(valores: seq[float]): tuple[vencedor: int,
    pagamento: float] =
  ## Segundo preço (Vickrey): vence o maior valor e paga o segundo
  ## maior valor. Com um só licitante, paga 0.
  if valores.len == 0:
    raise newException(ValueError, "sem licitantes")
  var vencedor = 0
  for i in 1 ..< valores.len:
    if valores[i] > valores[vencedor]:
      vencedor = i
  var segundo = 0.0
  var primeiro = true
  for i in 0 ..< valores.len:
    if i == vencedor:
      continue
    if primeiro or valores[i] > segundo:
      segundo = valores[i]
      primeiro = false
  (vencedor: vencedor, pagamento: segundo)

proc receitaEsperada*(n: int): float =
  ## Receita esperada com valores uniformes em [0, 1]: (n-1)/(n+1),
  ## igual nos dois formatos de leilão (equivalência de receita).
  if n < 1:
    raise newException(ValueError, "n deve ser >= 1")
  float(n - 1) / float(n + 1)

proc jogoDilema*(): Jogo =
  ## Dilema do prisioneiro. Linhas/colunas: 0 = coopera, 1 = trai.
  ## (T, R, P, S) = (0, -1, -2, -3).
  novoJogo(@[@[-1.0, -3.0], @[0.0, -2.0]],
           @[@[-1.0, 0.0], @[-3.0, -2.0]])

proc jogoMatching*(): Jogo =
  ## Matching pennies (cara ou coroa): soma zero, sem Nash puro.
  novoJogo(@[@[1.0, -1.0], @[-1.0, 1.0]],
           @[@[-1.0, 1.0], @[1.0, -1.0]])

proc jogoPedraPapelTesoura*(): Jogo =
  let a = @[@[0.0, -1.0, 1.0], @[1.0, 0.0, -1.0], @[-1.0, 1.0, 0.0]]
  var b = novaMatriz(3, 3)
  for i in 0 ..< 3:
    for j in 0 ..< 3:
      let v = -a[i][j]
      b[i][j] = if v == 0.0: 0.0 else: v
  novoJogo(a, b)

proc jogoCacaCervo*(): Jogo =
  ## Caça ao cervo (stag hunt): dois equilíbrios puros, (cervo, cervo)
  ## e (lebre, lebre).
  novoJogo(@[@[4.0, 0.0], @[3.0, 3.0]],
           @[@[4.0, 3.0], @[0.0, 3.0]])

proc jogoBatalhaSexos*(): Jogo =
  ## Batalha dos sexos: dois equilíbrios puros e um misto (0.6, 0.4).
  novoJogo(@[@[3.0, 0.0], @[0.0, 2.0]],
           @[@[2.0, 0.0], @[0.0, 3.0]])

proc parseMatriz*(s: string): Matriz =
  ## Lê "1,2;3,4" (linhas separadas por ';', células por ',').
  let texto = s.strip()
  if texto.len == 0:
    raise newException(ValueError, "matriz vazia")
  var linhas: seq[seq[float]] = @[]
  for parte in texto.split(';'):
    var linha: seq[float] = @[]
    for celula in parte.split(','):
      let c = celula.strip()
      if c.len == 0:
        raise newException(ValueError, "célula vazia na matriz")
      try:
        linha.add(parseFloat(c))
      except ValueError:
        raise newException(ValueError, "número inválido na matriz: " & c)
    linhas.add(linha)
  let n = linhas[0].len
  for linha in linhas:
    if linha.len != n:
      raise newException(ValueError, "linhas com tamanhos diferentes")
  linhas

proc fmt*(x: float, casas: int = 4): string =
  ## Formata com `casas` decimais; normaliza -0.0 para 0.0.
  let y = if x == 0.0: 0.0 else: x
  formatFloat(y, ffDecimal, casas)
