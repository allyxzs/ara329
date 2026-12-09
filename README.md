# ARA 329 — Teoria dos Jogos

![ARA 329](assets/logo.svg)

> **“Todo jogo tem um equilíbrio.”**

Agente de teoria dos jogos em **Nim 2.2.4** (primeiro ARA em Nim, zero dependências externas — só a stdlib). Encontra equilíbrios de Nash em jogos bimatriciais, resolve jogos de soma zero por minimax, roda o torneio do dilema do prisioneiro iterado, simula a dinâmica do replicador, compara leilões de primeiro e segundo preço e calcula o valor de Shapley. Tudo com CLI em pt-BR e servidor web local com API JSON e gráficos em SVG.

## O que é

Teoria dos jogos é a matemática das decisões estratégicas: o que você ganha depende do que o outro faz. O ARA 329 cobre os clássicos — o dilema do prisioneiro e seu único equilíbrio (trair, trair), o matching pennies que só se resolve randomizando 50/50, a pedra-papel-tesoura que vale zero para quem joga 1/3 de cada — e mostra o que acontece quando os jogos se repetem: no torneio, quem perdoa mas não esquece vence; na dinâmica do replicador, a cooperação some; no leilão, o formato muda quem paga quanto; e na divisão de um prêmio, Shapley diz quanto vale cada jogador.

![Print do ARA 329: replicador e torneio](assets/print.png)

![Animação do replicador: a cooperação some](assets/demo.gif)

![Mapa de calor da matriz do dilema do prisioneiro](assets/matriz.svg)

## Jogos e equilíbrios

| Jogo | Matriz (linha) | Equilíbrios puros | Nash misto |
| --- | --- | --- | --- |
| Dilema do prisioneiro | [-1, -3; 0, -2] | (trair, trair) | nenhum (trair domina) |
| Matching pennies | [1, -1; -1, 1] | nenhum | p = 0,5, q = 0,5 |
| Pedra-papel-tesoura | [0, -1, 1; 1, 0, -1; -1, 1, 0] | nenhum | (1/3, 1/3, 1/3), valor 0 |
| Caça ao cervo | [4, 0; 3, 3] | (cervo, cervo), (lebre, lebre) | p = 0,75, q = 0,75 |
| Batalha dos sexos | [3, 0; 0, 2] | (0, 0), (1, 1) | p = 0,6, q = 0,4 |

O programa também elimina estratégias estritamente dominadas até o ponto fixo: no dilema do prisioneiro, cooperar é dominado para os dois lados e o jogo reduz para 1x1, com payoff (-2, -2). Para jogos de soma zero sem ponto de sela, o minimax é encontrado por enumeração de suportes (resolve os sistemas de indiferença por eliminação de Gauss).

## O torneio

Seis estratégias jogam o dilema do prisioneiro iterado em round-robin, 200 rodadas por confronto, cada uma contra todas — inclusive contra ela mesma, com os dois lados somando. A seed é fixa (42): o torneio é determinístico e reproduzível.

| Estratégia | Ideia |
| --- | --- |
| Sempre Coopera | coopera sempre |
| Sempre Trai | trai sempre |
| Tit-for-Tat | começa cooperando e copia a última jogada do outro |
| Rancoroso (Grim) | coopera até a primeira traição; depois trai para sempre |
| Pavlov | repete a jogada quando deu certo, troca quando deu errado |
| Aleatório | sorteia cooperar ou trair a cada rodada |

Resultado (200 rodadas): **Rancoroso vence** com -1608 pontos, seguido por Tit-for-Tat e Pavlov empatados em -1709. Sempre Trai fica em 5º (-2224): ele explora os cooperadores, mas perde feio quando joga contra si mesmo — dois traidores se punem por 200 rodadas. A lição do torneio é a mesma de Axelrod: seja gentil, retalie na mesma medida e perdoe.

## Dinâmica do replicador

Populações de estratégias evoluem pela equação `dx_i/dt = x_i · (fitness_i − fitness média)`, integrada por Euler (dt = 0,01). No dilema do prisioneiro, a fração de cooperadores cai de 0,50 para 0,0066 em 5 unidades de tempo e some: a traição toma conta da população. Já no jogo falcão-pomba (V=2, C=4), a população converge para 50% de falcões — o equilíbrio misto é um atrator.

## Leilões

Com valores [10, 8, 6] e 3 licitantes:

- **Primeiro preço**: os lances de equilíbrio são (n−1)/n dos valores — 6,6667, 5,3333 e 4,0000. Vence o licitante 1 e paga 6,6667.
- **Segundo preço (Vickrey)**: vence o licitante 1 e paga 8,0000, o segundo maior valor.

Neste exemplo o segundo preço arrecada mais — mas em média (valores uniformes em [0, 1]) os dois formatos empatam: a receita esperada é (n−1)/(n+1) = 0,5000 com 3 licitantes. É o teorema da equivalência de receita.

## Valor de Shapley

Para dividir o prêmio de uma coalizão, Shapley paga a cada jogador a sua contribuição marginal média sobre todas as ordens de chegada. No exemplo com 3 jogadores (v({1})=1, v({2})=2, v({3})=3, v({1,2})=5, v({1,3})=6, v({2,3})=7, v({1,2,3})=10):

φ = (2,3333; 3,3333; 4,3333), soma 10,0000 = v({1,2,3}).

## Instalação

Pré-requisito: **Nim 2.2.4** (baixe em [nim-lang.org/download](https://nim-lang.org/download/) e coloque o `nim` no PATH, ou defina a variável `NIM` com o caminho do binário).

```sh
git clone https://github.com/allyxzs/ara329.git
cd ara329
make build
```

Ou use o lançador (compila sozinho se precisar):

```sh
bin/ara329 demo
```

Alvos do Makefile:

```sh
make build   # nim c -d:release
make test    # nim c -r tests/test_ara329.nim
make demo    # roda o demo
make clean   # remove nim-out/ e nimcache/
```

## CLI

```sh
ara329                  # demo (sem argumentos)
ara329 --version        # ARA 329 1.0.0
ara329 demo             # demonstração completa
ara329 nash             # equilíbrios dos jogos conhecidos
ara329 minimax          # minimax de pedra-papel-tesoura
ara329 torneio          # torneio do dilema iterado
ara329 replicador       # tabela da dinâmica do replicador
ara329 leilao           # leilões de primeiro e segundo preço
ara329 shapley          # valor de Shapley do exemplo
ara329 serve [--port 3290]  # servidor web local
```

## Demonstração

Saída real de `ara329 demo` (reproduzida byte a byte):

```
ARA 329 — Teoria dos Jogos em Nim
"Todo jogo tem um equilíbrio."

1. Dilema do prisioneiro — equilíbrios de Nash
   Matriz do jogador linha (0 = coopera, 1 = trai):
    [-1.0, -3.0]
    [0.0, -2.0]
   Matriz do jogador coluna:
    [-1.0, 0.0]
    [-3.0, -2.0]
   Equilíbrios puros: (trai, trai)
   Após eliminar estratégias estritamente dominadas: 1x1, payoff (-2.0, -2.0)

2. Matching pennies — Nash misto
   Linha joga cara com p = 0.5000; coluna joga cara com q = 0.5000
   Sem equilíbrio puro: cada um randomiza 50/50.

3. Pedra-papel-tesoura — minimax (soma zero)
   Valor do jogo: 0.0000
   Estratégia ótima da linha: (0.3333, 0.3333, 0.3333)
   Estratégia ótima da coluna: (0.3333, 0.3333, 0.3333)

4. Torneio — dilema do prisioneiro iterado (200 rodadas por confronto, seed 42)
  1. Rancoroso (Grim) — -1608.00 pontos
  2. Tit-for-Tat — -1709.00 pontos
  3. Pavlov — -1709.00 pontos
  4. Sempre Coopera — -2008.00 pontos
  5. Sempre Trai — -2224.00 pontos
  6. Aleatório — -2274.00 pontos

5. Dinâmica do replicador — dilema do prisioneiro
   Fração de cooperadores (começando em 0,50):
   t=0: 0.5000  t=1: 0.2687  t=2: 0.1187  t=3: 0.0470  t=4: 0.0178  t=5: 0.0066
   A cooperação some: quem trai sempre toma conta da população.

6. Leilões — valores [10, 8, 6]
   Primeiro preço: vence o licitante 1 e paga 6.6667 (lances: 6.6667, 5.3333, 4.0000)
   Segundo preço (Vickrey): vence o licitante 1 e paga 8.0000
   Receita esperada com 3 licitantes (valores uniformes): 0.5000 nos dois formatos.

7. Valor de Shapley — jogo cooperativo com 3 jogadores
   phi = (2.3333, 3.3333, 4.3333)
   Soma = 10.0000 = v({1,2,3}) = 10.0000
```

## Servidor web

```sh
ara329 serve            # http://127.0.0.1:3290/
ara329 serve --port 3290
```

| Rota | Descrição |
| --- | --- |
| `/` | página inicial (HTML, pt-BR) |
| `/api/nash?jogo=dilema` | equilíbrios de Nash (JSON) |
| `/api/nash?a=1,2;3,4&b=5,6;7,8` | jogo personalizado (matrizes `a` e `b`) |
| `/api/torneio?rodadas=200` | ranking do torneio (JSON) |
| `/api/replicador.svg` | trajetórias do replicador (SVG) |
| `/api/matriz.svg?jogo=dilema` | mapa de calor da matriz (SVG) |

Jogos conhecidos: `dilema`, `matching`, `pedra-papel-tesoura`, `caca-cervo`, `batalha-sexos`.

Contrato de erros: **400** (parâmetro faltando ou inválido), **404** (rota desconhecida), **405** (método diferente de GET).

Exemplo:

```sh
curl "http://127.0.0.1:3290/api/nash?jogo=dilema"
# {"jogo":"dilema","equilibrios_puros":[[1,1]],"nash_misto":null,
#  "reducao_dominadas":{"linhas":1,"colunas":1,"a":[[-2.0]],"b":[[-2.0]]}}
```

## Testes

76 testes com o `unittest` da stdlib do Nim, todos passando:

```sh
make test
```

Cobertura: Nash puro e misto dos 5 jogos conhecidos, eliminação de dominadas (incluindo iteração em 3x3), minimax (sela, 2x2 sem sela, suporte de tamanho 2, pedra-papel-tesoura), sistema linear, partidas do torneio com resultados exatos (Tit-for-Tat vs Sempre Trai = -401/-398), determinismo do torneio, replicador (convergência do dilema, equilíbrio de pedra-papel-tesoura, falcão-pomba em 50%), leilões, Shapley (soma = v(N), jogador nulo = 0, simetria), SVGs, parsing e erros de entrada, JSON da API e texto do demo.

## Estrutura

```
ara329/
├── README.md
├── LICENSE
├── CHANGELOG.md
├── Makefile
├── ara329.nimble
├── bin/ara329            # lançador (compila se precisar)
├── src/
│   ├── main.nim          # CLI
│   ├── jogos.nim         # Nash, dominância, minimax, Shapley, leilões
│   ├── torneio.nim       # estratégias, torneio, replicador
│   ├── svg.nim           # mapa de calor e trajetórias em SVG
│   ├── web.nim           # servidor HTTP e API
│   └── demo.nim          # demonstração
├── tests/
│   └── test_ara329.nim   # 76 testes
├── tools/
│   └── make_gifs.py      # gera demo.gif e print.png (dados do programa)
└── assets/
    ├── logo.svg
    ├── matriz.svg        # mapa de calor do dilema (gerado pelo servidor)
    ├── demo.gif          # animação do replicador
    └── print.png         # replicador + ranking do torneio
```

## Licença

MIT — Copyright (c) 2026 allyxzs.
