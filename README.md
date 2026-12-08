# Projeto IPPD — Quebra de senhas por força bruta (MD5)

Implementação e análise de um quebrador de senhas por força bruta contra
hashes MD5, em três versões — sequencial, OpenMP e PThread. A ideia é comparar
o desempenho e a escalabilidade das abordagens paralelas sobre o mesmo
algoritmo.

**Integrantes:** Felipe Stolze Vazquez, Filipe Gabriel Souza Bispo e Ygor Ismael da Silva 

**Introdução à Programação Paralela e Distribuída / IGCE - Unesp RC / data:** 08/12/2026

## As três versões

- Sequencial — `Programa-Sequencial/password_bf.c`
- OpenMP — `Programa-OpenMP/password_openmp.c`
- PThread — `Programa-PThread/password_pthread.c`

As três usam a função `MD5()` da OpenSSL e compartilham o alfabeto, o tipo
`byte` e a conversão do hash hexadecimal, definidos em `crack_common.h`. Para o
mesmo hash e o mesmo tamanho, as três encontram a mesma senha.

## O problema e onde está o custo

O programa gera todas as combinações do alfabeto `[a-zA-Z0-9]` (62 símbolos)
de um dado tamanho, calcula o MD5 de cada candidata e compara com o hash alvo.
Para um tamanho `len`, o espaço de busca tem `62^len` candidatas, e quase todo
o tempo de CPU vai no cálculo do `MD5()` — a recursão só serve para montar as
strings.

Como cada candidata é independente das outras (a única coisa compartilhada é a
condição de parada), o problema é embaraçosamente paralelo: basta dividir o
espaço de busca entre as threads.

## Estratégia de paralelização

Dividimos o trabalho pelo primeiro caractere da senha. Fixamos `str[0]` em um
dos 62 símbolos e deixamos cada thread fazer a busca recursiva completa sobre
os `62^(len-1)` sufixos. São 62 subárvores independentes.

Nas duas versões o número de threads é passado como argumento, o que permite
rodá-las no mesmo nível de paralelismo e comparar as bibliotecas de forma
justa:

- **OpenMP:** `omp_set_num_threads(n)` fixa o número de threads e um
  `#pragma omp parallel for schedule(dynamic)` distribui as 62 subárvores.
- **PThread:** cria `n` threads, e cada uma pega a próxima subárvore de um
  contador compartilhado protegido por mutex — uma fila dinâmica equivalente ao
  `schedule(dynamic)` do OpenMP.

A condição de parada é a variável `volatile int ok`; a escrita do resultado
(imprimir a senha e setar `ok`) fica em seção crítica (`#pragma omp critical`
no OpenMP, mutex no PThread) para não imprimir duas vezes. Como só existem 62
primeiros caracteres, o paralelismo útil satura em 62 threads.

## Compilação

Pré-requisitos (headers e libs da OpenSSL):

```bash
# Debian/Ubuntu/WSL
sudo apt-get install build-essential libssl-dev
# MSYS2 (Windows)
pacman -S mingw-w64-ucrt-x86_64-openssl
```

Tudo passa por um único `Makefile` na raiz:

| Comando | O que faz |
|---|---|
| `make` | compila as três versões |
| `make seq` / `make openmp` / `make pthread` | compila só uma versão |
| `make bench` | roda o benchmark (ver a seção Benchmark) |
| `make plots` | gera os gráficos a partir do `results_summary.csv` |
| `make check` | teste rápido de corretude nas três versões |
| `make clean` | remove os binários |

No Windows/MSYS2 os binários saem como `.exe` (o Makefile detecta o SO).

## Execução

| Versão | Comando |
|---|---|
| Sequencial (stdin) | `cd Programa-Sequencial && ./B < password.in` |
| Sequencial (tamanho fixo) | `./password_bf <hash> <tamanho>` |
| OpenMP | `./password_openmp <hash> <tamanho> <threads>` |
| PThread | `./password_pthread <hash> <tamanho> <threads>` |

Sem argumentos, o sequencial lê o hash do `stdin` e varre os tamanhos de 1 a
10 sozinho. O `password.in` do projeto contém
`afa345bc5ced1b9bf90a3ff76d8ac111`, cuja senha é `HPCMPP` (tamanho 6).

As três versões, rodadas sobre o mesmo hash e tamanho, retornam a mesma senha —
o que confirma que a paralelização não alterou o resultado. Uma diferença é só
de interface: o sequencial sem argumentos varre vários tamanhos, enquanto as
paralelas recebem o tamanho e as threads como parâmetros.

## Benchmark

### Metodologia

Para que os tempos tenham relevância estatística:

- **Pior caso:** o hash alvo não existe no espaço de busca (usamos 32 zeros),
  então o programa é obrigado a varrer tudo. O tempo reflete o trabalho real de
  CPU, e não a sorte de onde a senha estaria.
- **Tamanho:** senhas de 5 ou 6 caracteres, onde o brute-force domina o tempo.
- **Repetições:** 10 por configuração (reportamos média, desvio e mediana).
- **Threads pareadas:** OpenMP e PThread nos mesmos números de threads
  (1, 2, 4, 8, 16). O sequencial é a referência de 1 thread.
- Speedup = T_sequencial / T_paralelo(n); eficiência = speedup(n) / n.

### Rodando

```bash
LENGTH=5 make bench
# equivalente:
LENGTH=5 REPS=10 THREADS="1 2 4 8 16" ./benchmark.sh
```

Saídas: `results_raw.csv` (uma linha por execução) e `results_summary.csv`
(uma linha por configuração, com média, desvio, mediana, mínimo e máximo).

> Um pior caso de tamanho 5 varre ~916 milhões de hashes (minutos em 1 thread);
> tamanho 6 é bem mais pesado. Faça um teste rápido com `LENGTH=3` antes.

### Gráficos

```bash
make plots
```

Isso chama o `plot_results.py` (com `py` no Windows, `python3` no Linux) e gera
em `graficos/`: `tempo_vs_threads.png`, `speedup.png`, `eficiencia.png` e
`resumo.csv` (tabela com speedup e eficiência já calculados). Requer
`matplotlib`; sem ele, ainda gera o `resumo.csv`.

## Resultados

Medições no pior caso, senha de tamanho 5 (`62^5 = 916.132.832` candidatas),
10 repetições por configuração. Baseline sequencial: 74,09 s.

| Versão | Threads | Tempo médio (s) | Desvio (s) | Speedup | Eficiência |
|---|---|---|---|---|---|
| Sequencial | 1  | 74,09 | 1,08 | 1,00  | 1,00 |
| OpenMP     | 1  | 74,48 | 0,61 | 0,99  | 0,99 |
| OpenMP     | 2  | 38,37 | 1,40 | 1,93  | 0,97 |
| OpenMP     | 4  | 19,95 | 0,80 | 3,71  | 0,93 |
| OpenMP     | 8  | 11,40 | 0,96 | 6,50  | 0,81 |
| OpenMP     | 16 |  6,85 | 0,22 | 10,81 | 0,68 |
| PThread    | 1  | 73,35 | 0,41 | 1,01  | 1,01 |
| PThread    | 2  | 42,69 | 1,69 | 1,74  | 0,87 |
| PThread    | 4  | 19,95 | 0,75 | 3,71  | 0,93 |
| PThread    | 8  | 11,77 | 0,23 | 6,29  | 0,79 |
| PThread    | 16 |  6,72 | 0,07 | 11,02 | 0,69 |

![Tempo de execução × número de threads](graficos/tempo_vs_threads.png)

![Speedup × número de threads](graficos/speedup.png)

![Eficiência × número de threads](graficos/eficiencia.png)

### Discussão

Até 4 threads o speedup é quase ideal (eficiência em torno de 0,93). Depois a
eficiência cai: ~0,81 com 8 threads e ~0,68 com 16. O ganho continua positivo
até 16 threads (speedup ~11×), mas cada thread extra rende menos. Esse padrão —
ganho forte até 8 e retornos decrescentes de 8 para 16 — é típico de uma
máquina com cerca de 8 núcleos físicos e SMT (as threads lógicas adicionais
compartilham unidades de execução). Vale conferir com o número de núcleos na
seção de ambiente.

No mesmo número de threads, OpenMP e PThread ficam praticamente empatados, o
que faz sentido: usam a mesma decomposição e o mesmo escalonamento dinâmico. A
exceção foi com 2 threads, em que o OpenMP foi melhor (38,4 s contra 42,7 s) e
o PThread teve o maior desvio (±1,69 s). Já com 16 threads o PThread foi um
pouco mais rápido e bem mais estável (±0,07 s).

Os desvios padrão são pequenos em relação às médias, como esperado: o pior caso
varre sempre o espaço inteiro, então a carga é determinística. O afastamento do
speedup ideal vem do overhead de criar e sincronizar threads, da disputa por
núcleos e cache e do SMT acima de ~8 threads — não de uma fração sequencial do
algoritmo, que é mínima.

## Ambiente de testes

| Item | Valor |
|---|---|
| CPU (modelo) | AMD Ryzen 7 5800XT 8-Core Processor |
| Núcleos físicos / lógicos | 8 |
| Memória RAM | 32 |
| Sistema operacional | Windows 11 |/btw
| Compilador e versão | Rev 5 (16.1.0) |
| Flags | Sequencial `-O3`; OpenMP `-O3 -fopenmp`; PThread `-O3 -pthread` |
| Biblioteca de hash | OpenSSL (`-lssl -lcrypto`) |

## Divisão de tarefas

| Integrante | Atividades |
|---|--|
| Felipe Stolze Vazquez | Implementação dos Algorítmos e Relatório |
| Filipe Gabriel Souza Bispo | Apresentação e Relatório |
| Ygor Ismael da Silva | Implementação dos Algorítmos e Relatório |

## Uso de LLM

- Ferramenta: Claude Sonnet 5.5
- Para que usamos: Tirar dúvidas conceituais sobre OpenMP e PThread, revisar
  a sincronização das threads, montar o script de benchmark e o cálculo de
  estatísticas, e revisar o README e o roteiro de apresentação.
- Principais prompts:
  1. Qual a diferença entre schedule(static) e schedule(dynamic) no
     parallel for? Qual é melhor quando cada iteração tem o mesmo custo?
  2. Revise esta versão com PThread: o contador compartilhado de
     subárvores está protegido corretamente pelo mutex? Existe condição
     de corrida na flag ok?
  3. Escreva um script bash que rode cada configuração 10 vezes e gere
     média, desvio padrão e mediana do tempo.

## Limpeza

```bash
make clean
```
