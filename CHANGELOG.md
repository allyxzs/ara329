# Changelog — ARA 329

## 1.0.0 — 2026-12-09

Primeira versão do ARA 329, agente de teoria dos jogos em Nim 2.2.4
(primeiro ARA em Nim, zero dependências externas — só a stdlib).

- Jogos bimatriciais 2x2 e NxM: enumeração de equilíbrios de Nash em
  estratégias puras, Nash misto analítico para 2x2 e eliminação iterada
  de estratégias estritamente dominadas.
- Jogos de soma zero: minimax com ponto de sela e enumeração de suportes
  (pedra-papel-tesoura: valor 0, estratégias ótimas (1/3, 1/3, 1/3)).
- Dilema do prisioneiro iterado: torneio round-robin com 6 estratégias
  (Tit-for-Tat, Sempre Coopera, Sempre Trai, Rancoroso, Pavlov e
  Aleatório com seed fixa), ranking e matriz de resultados.
- Dinâmica do replicador por Euler (dilema converge para só traidores;
  falcão-pomba converge para 50% de falcões).
- Leilões de primeiro preço e segundo preço (Vickrey) com receita
  esperada igual a (n-1)/(n+1) para valores uniformes.
- Valor de Shapley para jogos cooperativos (exemplo com 3 jogadores:
  φ = (7/3, 10/3, 13/3), soma 10).
- CLI (`bin/ara329`): demo, nash, minimax, torneio, replicador, leilao,
  shapley, serve, --version.
- Servidor web local (127.0.0.1:3290) com página em pt-BR e API JSON/SVG:
  /api/nash, /api/torneio, /api/replicador.svg, /api/matriz.svg.
- 76 testes (unittest do Nim), todos passando.
