## svg.nim — Gráficos em SVG: mapa de calor de matrizes de payoff e
## trajetórias da dinâmica do replicador.

import math, strutils
import jogos

const CoresMapa* = ["#f7fbff", "#deebf7", "#c6dbef", "#9ecae1", "#6baed6",
  "#4292c6", "#2171b5", "#08519c", "#08306b"]

proc corMapaCalor*(v, vmin, vmax: float): string =
  let t = if vmax - vmin < 1e-12: 0.5
    else: (v - vmin) / (vmax - vmin)
  let idx = clamp(int(t * float(CoresMapa.len - 1) + 0.5), 0,
    CoresMapa.len - 1)
  CoresMapa[idx]

proc heatmapMatriz*(a: Matriz, titulo: string,
    rotulosLinha, rotulosColuna: seq[string]): string =
  ## Mapa de calor da matriz de payoff do jogador linha.
  let m = a.len
  let n = a[0].len
  var vmin = a[0][0]
  var vmax = a[0][0]
  for linha in a:
    for v in linha:
      vmin = min(vmin, v)
      vmax = max(vmax, v)
  let cel = 90.0
  let rotulo = 110.0
  let topo = 60.0
  let largura = rotulo + float(n) * cel + 20.0
  let altura = topo + float(m) * cel + 50.0
  var partes: seq[string] = @[]
  partes.add("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"" &
    $int(largura) & "\" height=\"" & $int(altura) &
    "\" viewBox=\"0 0 " & $int(largura) & " " & $int(altura) & "\">")
  partes.add("<rect x=\"0\" y=\"0\" width=\"" & $int(largura) &
    "\" height=\"" & $int(altura) & "\" fill=\"#ffffff\"/>")
  partes.add("<text x=\"" & $(largura / 2.0) &
    "\" y=\"28\" text-anchor=\"middle\" font-family=\"sans-serif\" " &
    "font-size=\"17\" font-weight=\"bold\" fill=\"#222\">" & titulo &
    "</text>")
  for j in 0 ..< n:
    let cx = rotulo + float(j) * cel + cel / 2.0
    let rotuloColuna = if j < rotulosColuna.len: rotulosColuna[j]
      else: "col " & $(j + 1)
    partes.add("<text x=\"" & fmt(cx, 1) & "\" y=\"" & fmt(topo - 12.0, 1) &
      "\" text-anchor=\"middle\" font-family=\"sans-serif\" " &
      "font-size=\"13\" fill=\"#555\">" & rotuloColuna & "</text>")
  for i in 0 ..< m:
    let rotuloLinha = if i < rotulosLinha.len: rotulosLinha[i]
      else: "linha " & $(i + 1)
    let ry = topo + float(i) * cel + cel / 2.0 + 5.0
    partes.add("<text x=\"" & fmt(rotulo - 10.0, 1) & "\" y=\"" &
      fmt(ry, 1) & "\" text-anchor=\"end\" font-family=\"sans-serif\" " &
      "font-size=\"13\" fill=\"#555\">" & rotuloLinha & "</text>")
    for j in 0 ..< n:
      let x = rotulo + float(j) * cel
      let y = topo + float(i) * cel
      let cor = corMapaCalor(a[i][j], vmin, vmax)
      let escuro = cor in ["#2171b5", "#08519c", "#08306b"]
      let corTexto = if escuro: "#ffffff" else: "#222222"
      partes.add("<rect x=\"" & fmt(x, 1) & "\" y=\"" & fmt(y, 1) &
        "\" width=\"" & fmt(cel, 1) & "\" height=\"" & fmt(cel, 1) &
        "\" fill=\"" & cor & "\" stroke=\"#ffffff\" stroke-width=\"2\"/>")
      partes.add("<text x=\"" & fmt(x + cel / 2.0, 1) & "\" y=\"" &
        fmt(y + cel / 2.0 + 6.0, 1) &
        "\" text-anchor=\"middle\" font-family=\"sans-serif\" " &
        "font-size=\"18\" font-weight=\"bold\" fill=\"" & corTexto &
        "\">" & fmt(a[i][j], 1) & "</text>")
  partes.add("<text x=\"" & $(largura / 2.0) & "\" y=\"" &
    $(altura - 14.0) &
    "\" text-anchor=\"middle\" font-family=\"sans-serif\" " &
    "font-size=\"12\" fill=\"#888\">valores: " & fmt(vmin, 1) & " (claro) a " &
    fmt(vmax, 1) & " (escuro)</text>")
  partes.add("</svg>")
  partes.join("\n")

proc trajetoriasSVG*(trajs: seq[seq[float]], rotulos: seq[string],
    titulo: string, passos: int): string =
  ## Curvas da fração de cooperadores ao longo do tempo, uma por
  ## condição inicial. `trajs[k][t]` é a fração no passo t.
  const cores = ["#2171b5", "#e74c3c", "#27ae60", "#8e44ad", "#e67e22"]
  let largura = 640.0
  let altura = 480.0
  let margemEsq = 55.0
  let margemDir = 20.0
  let margemTopo = 50.0
  let margemBaixo = 60.0
  let largGraf = largura - margemEsq - margemDir
  let altGraf = altura - margemTopo - margemBaixo
  var partes: seq[string] = @[]
  partes.add("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"640\" " &
    "height=\"480\" viewBox=\"0 0 640 480\">")
  partes.add("<rect x=\"0\" y=\"0\" width=\"640\" height=\"480\" " &
    "fill=\"#ffffff\"/>")
  partes.add("<text x=\"320\" y=\"28\" text-anchor=\"middle\" " &
    "font-family=\"sans-serif\" font-size=\"17\" font-weight=\"bold\" " &
    "fill=\"#222\">" & titulo & "</text>")
  for k in 0 .. 4:
    let gy = margemTopo + altGraf * float(k) / 4.0
    let rot = fmt(float(k) / 4.0, 2)
    partes.add("<line x1=\"" & fmt(margemEsq, 1) & "\" y1=\"" &
      fmt(gy, 1) & "\" x2=\"" & fmt(margemEsq + largGraf, 1) &
      "\" y2=\"" & fmt(gy, 1) &
      "\" stroke=\"#e0e0e0\" stroke-width=\"1\"/>")
    partes.add("<text x=\"" & fmt(margemEsq - 8.0, 1) & "\" y=\"" &
      fmt(gy + 4.0, 1) &
      "\" text-anchor=\"end\" font-family=\"sans-serif\" font-size=\"11\" " &
      "fill=\"#555\">" & rot & "</text>")
  partes.add("<line x1=\"" & fmt(margemEsq, 1) & "\" y1=\"" &
    fmt(margemTopo, 1) & "\" x2=\"" & fmt(margemEsq, 1) & "\" y2=\"" &
    fmt(margemTopo + altGraf, 1) & "\" stroke=\"#333\" stroke-width=\"1.5\"/>")
  partes.add("<line x1=\"" & fmt(margemEsq, 1) & "\" y1=\"" &
    fmt(margemTopo + altGraf, 1) & "\" x2=\"" &
    fmt(margemEsq + largGraf, 1) & "\" y2=\"" &
    fmt(margemTopo + altGraf, 1) & "\" stroke=\"#333\" stroke-width=\"1.5\"/>")
  for k, traj in trajs:
    var pontos: seq[string] = @[]
    for t, v in traj:
      let px = margemEsq + largGraf * float(t) / float(max(passos, 1))
      let py = margemTopo + altGraf * (1.0 - clamp(v, 0.0, 1.0))
      pontos.add(fmt(px, 1) & "," & fmt(py, 1))
    let cor = cores[k mod cores.len]
    partes.add("<polyline fill=\"none\" stroke=\"" & cor &
      "\" stroke-width=\"2.5\" stroke-linejoin=\"round\" points=\"" &
      pontos.join(" ") & "\"/>")
    let rotulo = if k < rotulos.len: rotulos[k] else: "curva " & $(k + 1)
    let lx = margemEsq + 12.0
    let ly = margemTopo + 18.0 + float(k) * 20.0
    partes.add("<line x1=\"" & fmt(lx, 1) & "\" y1=\"" & fmt(ly - 4.0, 1) &
      "\" x2=\"" & fmt(lx + 22.0, 1) & "\" y2=\"" & fmt(ly - 4.0, 1) &
      "\" stroke=\"" & cor & "\" stroke-width=\"2.5\"/>")
    partes.add("<text x=\"" & fmt(lx + 28.0, 1) & "\" y=\"" &
      fmt(ly, 1) &
      "\" font-family=\"sans-serif\" font-size=\"12\" fill=\"#333\">" &
      rotulo & "</text>")
  partes.add("<text x=\"320\" y=\"468\" text-anchor=\"middle\" " &
    "font-family=\"sans-serif\" font-size=\"12\" fill=\"#555\">" &
    "passos (dt = 0,01)</text>")
  partes.add("<text x=\"18\" y=\"240\" text-anchor=\"middle\" " &
    "font-family=\"sans-serif\" font-size=\"12\" fill=\"#555\" " &
    "transform=\"rotate(-90 18 240)\">fração de cooperadores</text>")
  partes.add("</svg>")
  partes.join("\n")
