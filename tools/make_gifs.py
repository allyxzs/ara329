#!/usr/bin/env python3
"""Gera assets/demo.gif e assets/print.png do ARA 329.

Os dados vêm do próprio programa: `bin/ara329 replicador` (tabela da
dinâmica do replicador) e `bin/ara329 torneio` (ranking do torneio).
Rode na raiz do projeto: python3 tools/make_gifs.py
"""
import re
import subprocess
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.animation import FuncAnimation, PillowWriter

RAIZ = Path(__file__).resolve().parent.parent
BIN = RAIZ / "bin" / "ara329"


def roda(*args):
    out = subprocess.run(
        ["sh", str(BIN), *args], capture_output=True, text=True,
        cwd=RAIZ, check=True,
    )
    return out.stdout


def le_replicador():
    """Devolve (tempos, [c90, c50, c10]) a partir da tabela do programa."""
    tempos, c90, c50, c10 = [], [], [], []
    for linha in roda("replicador").splitlines():
        if linha.startswith("#") or not linha.strip():
            continue
        t, a, b, c = [x.strip() for x in linha.split(";")]
        tempos.append(int(t))
        c90.append(float(a))
        c50.append(float(b))
        c10.append(float(c))
    return tempos, [c90, c50, c10]


def le_torneio():
    """Devolve [(estratégia, pontos)] na ordem do ranking."""
    ranking = []
    for linha in roda("torneio").splitlines():
        m = re.match(r"\s*\d+\.\s+(.+?) — (-?[\d.]+) pontos", linha)
        if m:
            ranking.append((m.group(1), float(m.group(2))))
    return ranking


def figura_print(tempos, curvas, ranking):
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(8.2, 5.6))
    fig.suptitle("ARA 329 — Teoria dos Jogos", fontsize=15,
                 fontweight="bold")
    rotulos = ["começa com 90%", "começa com 50%", "começa com 10%"]
    cores = ["#2171b5", "#e74c3c", "#27ae60"]
    for curva, rotulo, cor in zip(curvas, rotulos, cores):
        ax1.plot(tempos, curva, color=cor, lw=2, label=rotulo)
    ax1.set_title("Replicador: a cooperação some", fontsize=12)
    ax1.set_xlabel("passos (dt = 0,01)")
    ax1.set_ylabel("fração de cooperadores")
    ax1.set_ylim(-0.05, 1.05)
    ax1.grid(alpha=0.3)
    ax1.legend(fontsize=9, loc="upper right")
    nomes = [n for n, _ in ranking]
    pontos = [p for _, p in ranking]
    ax2.barh(nomes[::-1], pontos[::-1], color="#2171b5")
    ax2.set_title("Torneio — dilema iterado (200 rodadas)", fontsize=12)
    ax2.set_xlabel("pontos (menos negativo = melhor)")
    for i, p in enumerate(pontos[::-1]):
        ax2.text(p - 30, i, f"{p:.0f}", va="center", ha="right",
                 color="white", fontsize=9, fontweight="bold")
    fig.tight_layout(rect=[0, 0, 1, 0.94])
    fig.savefig(RAIZ / "assets" / "print.png", dpi=100)
    plt.close(fig)


def figura_gif(tempos, curvas):
    fig, ax = plt.subplots(figsize=(4.8, 3.2))
    fig.suptitle("ARA 329 — Replicador: a cooperação some", fontsize=11,
                 fontweight="bold")
    rotulos = ["começa com 90%", "começa com 50%", "começa com 10%"]
    cores = ["#2171b5", "#e74c3c", "#27ae60"]
    ax.set_xlabel("passos (dt = 0,01)")
    ax.set_ylabel("fração de cooperadores")
    ax.set_xlim(0, 2000)
    ax.set_ylim(-0.05, 1.05)
    ax.grid(alpha=0.3)
    linhas = [ax.plot([], [], color=c, lw=2, label=r)[0]
              for c, r in zip(cores, rotulos)]
    ax.legend(fontsize=8, loc="upper right")
    fig.tight_layout(rect=[0, 0, 1, 0.92])

    total = len(tempos)

    def atualiza(k):
        fim = max(2, total * (k + 1) // 8)
        for linha, curva in zip(linhas, curvas):
            linha.set_data(tempos[:fim], curva[:fim])
        return linhas

    ani = FuncAnimation(fig, atualiza, frames=8, blit=False)
    ani.save(RAIZ / "assets" / "demo.gif", writer=PillowWriter(fps=2))
    plt.close(fig)


def main():
    tempos, curvas = le_replicador()
    ranking = le_torneio()
    assert len(tempos) == 21, f"esperava 21 linhas, vieram {len(tempos)}"
    assert len(ranking) == 6, f"esperava 6 estratégias, vieram {len(ranking)}"
    figura_print(tempos, curvas, ranking)
    figura_gif(tempos, curvas)
    print("assets/print.png e assets/demo.gif gerados")


if __name__ == "__main__":
    sys.exit(main())
