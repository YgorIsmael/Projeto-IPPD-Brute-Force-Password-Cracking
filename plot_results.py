#!/usr/bin/env python3
"""
Gera os graficos do relatorio a partir do results_summary.csv do benchmark.

Uso:
    python3 plot_results.py [summary_csv] [pasta_saida]

Padroes:
    summary_csv  = results_summary.csv
    pasta_saida  = graficos

Saidas (na pasta_saida):
    tempo_vs_threads.png   tempo medio x numero de threads (com desvio padrao)
    speedup.png            speedup x threads (com linha ideal/linear)
    eficiencia.png         eficiencia x threads (com linha ideal = 1.0)
    resumo.csv             tabela com tempo, speedup e eficiencia por configuracao

Speedup  = T_sequencial(1 thread) / T_versao(n threads)
Eficiencia = Speedup(n) / n
"""

import csv
import os
import sys


def ler_resumo(caminho):
    """Le o results_summary.csv e devolve uma lista de dicionarios."""
    linhas = []
    with open(caminho, newline="") as f:
        for row in csv.DictReader(f):
            linhas.append({
                "version": row["version"],
                "threads": int(row["threads"]),
                "mean_s": float(row["mean_s"]),
                "stddev_s": float(row["stddev_s"]),
            })
    if not linhas:
        sys.exit("ERRO: o CSV de resumo esta vazio.")
    return linhas


def baseline_sequencial(linhas):
    """Tempo de referencia: a versao sequencial com 1 thread."""
    for l in linhas:
        if l["version"] == "sequential":
            return l["mean_s"]
    # Sem sequencial: usa o menor tempo com 1 thread como referencia.
    um = [l["mean_s"] for l in linhas if l["threads"] == 1]
    if um:
        return min(um)
    sys.exit("ERRO: nao achei uma baseline (sequencial ou 1 thread) no CSV.")


def por_versao(linhas, versao):
    """Pontos (threads, mean, stddev) de uma versao, ordenados por threads."""
    pts = [l for l in linhas if l["version"] == versao]
    pts.sort(key=lambda l: l["threads"])
    return pts


def main():
    entrada = sys.argv[1] if len(sys.argv) > 1 else "results_summary.csv"
    saida = sys.argv[2] if len(sys.argv) > 2 else "graficos"

    if not os.path.exists(entrada):
        sys.exit(f"ERRO: nao encontrei '{entrada}'. Rode o benchmark primeiro "
                 f"(ex.: LENGTH=5 make bench).")

    linhas = ler_resumo(entrada)
    t_seq = baseline_sequencial(linhas)
    versoes_par = [v for v in ("openmp", "pthread")
                   if any(l["version"] == v for l in linhas)]

    os.makedirs(saida, exist_ok=True)

    # ---- resumo.csv com speedup e eficiencia (nao depende de matplotlib) ----
    with open(os.path.join(saida, "resumo.csv"), "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["version", "threads", "mean_s", "stddev_s",
                    "speedup", "eficiencia"])
        for l in sorted(linhas, key=lambda x: (x["version"], x["threads"])):
            sp = t_seq / l["mean_s"]
            ef = sp / l["threads"]
            w.writerow([l["version"], l["threads"], f"{l['mean_s']:.6f}",
                        f"{l['stddev_s']:.6f}", f"{sp:.3f}", f"{ef:.3f}"])

    # matplotlib so e necessario para os graficos; o resumo.csv ja foi gerado.
    try:
        import matplotlib
        matplotlib.use("Agg")  # nao precisa de tela
        import matplotlib.pyplot as plt
    except ImportError:
        print("AVISO: matplotlib nao esta instalado, entao os PNGs NAO foram "
              "gerados (o resumo.csv sim).")
        print("Instale com: py -m pip install matplotlib  "
              "(ou, no MSYS2: pacman -S mingw-w64-ucrt-x86_64-python-matplotlib)")
        print(f"resumo.csv gerado em '{saida}/'. "
              f"Baseline (sequencial, 1 thread): {t_seq:.3f} s")
        return

    # ---- 1) tempo medio x threads ----
    plt.figure()
    for v in versoes_par:
        pts = por_versao(linhas, v)
        xs = [p["threads"] for p in pts]
        ys = [p["mean_s"] for p in pts]
        err = [p["stddev_s"] for p in pts]
        plt.errorbar(xs, ys, yerr=err, marker="o", capsize=4, label=v)
    plt.axhline(t_seq, linestyle="--", color="gray",
                label="sequencial (1 thread)")
    plt.xlabel("Numero de threads")
    plt.ylabel("Tempo medio (s)")
    plt.title("Tempo de execucao x numero de threads")
    plt.legend()
    plt.grid(True, alpha=0.3)
    plt.savefig(os.path.join(saida, "tempo_vs_threads.png"), dpi=120,
                bbox_inches="tight")
    plt.close()

    # eixo x comum para as linhas ideais
    todos_threads = sorted({l["threads"] for l in linhas if l["version"] in versoes_par})

    # ---- 2) speedup x threads ----
    plt.figure()
    for v in versoes_par:
        pts = por_versao(linhas, v)
        xs = [p["threads"] for p in pts]
        ys = [t_seq / p["mean_s"] for p in pts]
        plt.plot(xs, ys, marker="o", label=v)
    if todos_threads:
        plt.plot(todos_threads, todos_threads, linestyle="--", color="gray",
                 label="ideal (linear)")
    plt.xlabel("Numero de threads")
    plt.ylabel("Speedup")
    plt.title("Speedup x numero de threads")
    plt.legend()
    plt.grid(True, alpha=0.3)
    plt.savefig(os.path.join(saida, "speedup.png"), dpi=120,
                bbox_inches="tight")
    plt.close()

    # ---- 3) eficiencia x threads ----
    plt.figure()
    for v in versoes_par:
        pts = por_versao(linhas, v)
        xs = [p["threads"] for p in pts]
        ys = [(t_seq / p["mean_s"]) / p["threads"] for p in pts]
        plt.plot(xs, ys, marker="o", label=v)
    plt.axhline(1.0, linestyle="--", color="gray", label="ideal (1.0)")
    plt.xlabel("Numero de threads")
    plt.ylabel("Eficiencia")
    plt.title("Eficiencia x numero de threads")
    plt.ylim(0, 1.1)
    plt.legend()
    plt.grid(True, alpha=0.3)
    plt.savefig(os.path.join(saida, "eficiencia.png"), dpi=120,
                bbox_inches="tight")
    plt.close()

    print(f"OK: gerados em '{saida}/': tempo_vs_threads.png, speedup.png, "
          f"eficiencia.png e resumo.csv")
    print(f"Baseline (sequencial, 1 thread): {t_seq:.3f} s")


if __name__ == "__main__":
    main()
