# Quebra de senhas por força bruta (MD5): versões Sequencial, OpenMP e PThread

**[PREENCHER: disciplina · instituição · data · integrantes do grupo]**

## 1. O problema

O programa quebra uma senha por força bruta a partir do seu hash MD5. Ele
gera todas as combinações possíveis do alfabeto `[a-zA-Z0-9]` (62 símbolos)
para um dado tamanho, calcula o MD5 de cada candidata e compara com o hash
alvo. Quando os hashes batem, a senha foi encontrada.

Fizemos três versões do mesmo algoritmo:

- Sequencial — `Programa-Sequencial/password_bf.c`
- OpenMP — `Programa-OpenMP/password_openmp.c`
- PThread — `Programa-PThread/password_pthread.c`

As três usam a função `MD5()` da OpenSSL e compartilham o alfabeto, o tipo
`byte` e a conversão do hash hexadecimal, definidos em `crack_common.h`. Para
o mesmo hash e o mesmo tamanho, as três encontram a mesma senha.

Hash usado nas medições: **[PREENCHER]** (o do projeto é
`afa345bc5ced1b9bf90a3ff76d8ac111`, senha `HPCMPP`, tamanho 6).

## 2. Onde está o custo no código sequencial

O trabalho pesado está na função recursiva `iterate()`:

```c
void iterate(byte *hash1, byte *hash2, char *str, int idx, int len, int *ok) {
    if (*ok) return;
    if (idx < (len - 1)) {
        for (c = 0; c < strlen(letters) && *ok == 0; ++c) {
            str[idx] = letters[c];
            iterate(hash1, hash2, str, idx + 1, len, ok);   // recursão
        }
    } else {
        for (c = 0; c < strlen(letters) && *ok == 0; ++c) {
            str[idx] = letters[c];
            MD5((byte *) str, strlen(str), hash2);          // custo real
            if (memcmp(hash1, hash2, MD5_DIGEST_LENGTH) == 0) { ... }
        }
    }
}
```

Para um tamanho `len`, o espaço de busca tem `62^len` candidatas, e cada uma
exige um cálculo de MD5. Esse `MD5()` é onde quase todo o tempo de CPU é
gasto; a recursão só serve para montar as strings. Como cada candidata é
independente das outras (a única coisa compartilhada é a condição de parada),
o problema é embaraçosamente paralelo: basta dividir o espaço de busca entre
as threads.

No modo padrão (sem argumentos), o `main()` ainda repete a busca para
`len = 1..10`, mas como cada tamanho é 62 vezes maior que o anterior, o tempo
é dominado pelo maior tamanho testado.

## 3. Estratégia de paralelização

### 3.1 Decomposição do espaço de busca

Dividimos o trabalho pelo **primeiro caractere** da senha. Fixamos `str[0]`
em um dos 62 símbolos e deixamos cada thread fazer a busca recursiva completa
sobre os `62^(len-1)` sufixos a partir do índice 1. São, portanto, 62
subárvores de trabalho independentes.

Nas duas versões o número de threads é passado como argumento, o que permite
rodar os dois programas no mesmo número de threads e comparar as bibliotecas
de forma justa:

- **OpenMP**: `omp_set_num_threads(n)` fixa o número de threads e um
  `#pragma omp parallel for schedule(dynamic)` distribui as 62 subárvores
  entre elas.
- **PThread**: cria `n` threads, e cada uma pega a próxima subárvore ainda
  não processada de um contador compartilhado protegido por mutex (uma fila
  dinâmica simples, equivalente ao `schedule(dynamic)` do OpenMP).

Como só existem 62 primeiros caracteres, o paralelismo útil satura em 62
threads; acima disso há threads sem trabalho.

### 3.2 Sincronização

- A condição de parada é a variável `volatile int ok`, checada no topo de
  `iterate()` e nas condições dos laços. Assim que uma thread acha a senha,
  as outras abortam logo em seguida.
- A escrita do resultado (imprimir a senha e setar `ok = 1`) fica dentro de
  uma seção crítica: `#pragma omp critical` no OpenMP e um mutex no PThread.
  Isso evita impressão duplicada se duas threads acharem quase ao mesmo tempo.
- No PThread há ainda um segundo mutex, para o contador da fila de trabalho.
- A leitura de `ok` fora dessas seções é uma corrida benigna: no pior caso
  uma thread faz algumas iterações a mais antes de ver a flag, o que não
  afeta o resultado.

### 3.3 Balanceamento de carga

As duas versões entregam as 62 subárvores dinamicamente, conforme as threads
terminam. No pior caso (hash inexistente), todas as subárvores são varridas
por inteiro e têm o mesmo tamanho, então a carga fica bem distribuída.

## 4. Equivalência entre as versões

Rodamos as três versões contra os mesmos hashes de teste e todas devolveram a
mesma senha. A diferença entre elas é só de interface, não de algoritmo:

- Sem argumentos, o sequencial lê o hash do `stdin` e varre os tamanhos de 1
  a 10 sozinho. Com `./password_bf <hash> <tamanho>` ele varre apenas aquele
  tamanho — modo que usamos no benchmark para comparar com as paralelas.
- As versões paralelas recebem sempre `<hash> <tamanho> <threads>`.

**[PREENCHER: cole aqui a saída dos três binários para o mesmo hash e tamanho,
como evidência de que encontram a mesma senha.]**

## 5. Ambiente de testes

**[PREENCHER com as specs da máquina onde o benchmark foi rodado]**

| Item | Valor |
|---|---|
| CPU (modelo) | [PREENCHER] |
| Núcleos físicos / lógicos | [PREENCHER] |
| Memória RAM | [PREENCHER] |
| Sistema operacional | [PREENCHER] |
| Compilador e versão | [PREENCHER] (`gcc --version`) |
| Flags de compilação | Sequencial `-O3`; OpenMP `-O3 -fopenmp`; PThread `-O3 -pthread` |
| Biblioteca de hash | OpenSSL (`-lssl -lcrypto`) |

> Como coletar: no Windows, `systeminfo` e o Gerenciador de Tarefas (aba
> Desempenho) mostram CPU, núcleos e RAM. No Linux/WSL, `lscpu`, `free -h` e
> `uname -a`. O número de **núcleos físicos** é importante para interpretar
> onde o speedup satura.

## 6. Metodologia

Para que os tempos tenham relevância estatística:

- **Pior caso**: o hash alvo não existe no espaço de busca (usamos 32 zeros),
  então o programa é obrigado a varrer tudo. O tempo reflete o trabalho real
  de CPU, e não a sorte de onde a senha estaria.
- **Tamanho**: senhas de 5 ou 6 caracteres, onde o brute-force domina o tempo
  (segundos a minutos), em vez de ser mascarado pela criação de threads.
- **Repetições**: 10 execuções por configuração.
- **Threads pareadas**: OpenMP e PThread rodam nos mesmos números de threads
  (1, 2, 4, 8, 16). A versão sequencial é a referência de 1 thread.
- **Métrica**: tempo de parede, medido pelo `benchmark.sh` em volta de cada
  execução.
- Por configuração reportamos média, desvio padrão e mediana.
- **Speedup** = T_sequencial / T_paralelo(n).
- **Eficiência** = Speedup(n) / n.

Comando usado para gerar os dados:

```bash
LENGTH=5 make bench
# equivalente a:
LENGTH=5 REPS=10 THREADS="1 2 4 8 16" ./benchmark.sh
```

Saídas:

- `results_raw.csv` — uma linha por execução
  (`version,threads,length,run,elapsed_seconds,result`).
- `results_summary.csv` — uma linha por configuração
  (`version,threads,length,reps,mean_s,stddev_s,median_s,min_s,max_s`).

## 7. Resultados

Medições no pior caso (hash inexistente, varredura completa), senha de
tamanho 5 (`62^5 = 916.132.832` candidatas), 10 repetições por configuração.
Speedup e eficiência calculados sobre a baseline sequencial (74,09 s).

| Versão | Threads | Tempo médio (s) | Desvio padrão (s) | Speedup | Eficiência |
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

(Tabela gerada a partir de `graficos/resumo.csv`.)

### Gráficos

![Tempo de execução × número de threads](graficos/tempo_vs_threads.png)

![Speedup × número de threads](graficos/speedup.png)

![Eficiência × número de threads](graficos/eficiencia.png)

## 8. Discussão

Os resultados confirmam que o problema é fortemente paralelizável.

- **Escalabilidade.** Até 4 threads o speedup é quase ideal (eficiência em
  torno de 0,93). A partir daí a eficiência cai: ~0,80 com 8 threads e ~0,68
  com 16. O ganho continua positivo até 16 threads (speedup ~11×), mas cada
  thread extra rende menos. Esse padrão — ganho forte até 8 threads e retornos
  decrescentes de 8 para 16 — é típico de uma máquina com cerca de 8 núcleos
  físicos e SMT (hyperthreading): as threads lógicas adicionais compartilham as
  unidades de execução do núcleo, então não dobram o desempenho. Vale conferir
  com o número de núcleos informado na seção 5.
- **OpenMP × PThread.** No mesmo número de threads as duas versões são
  praticamente equivalentes, o que era esperado: usam a mesma decomposição
  (pelo primeiro caractere) e o mesmo escalonamento dinâmico. As diferenças
  ficam dentro ou perto do desvio padrão. A exceção foi com 2 threads, em que o
  OpenMP foi melhor (38,4 s contra 42,7 s) e o PThread teve o maior desvio
  (±1,69 s), sugerindo variação de escalonamento do SO. Já com 16 threads o
  PThread foi um pouco mais rápido e bem mais estável (±0,07 s).
- **Estabilidade das medições.** Os desvios padrão são pequenos em relação às
  médias. Isso era esperado: como o pior caso varre sempre o espaço inteiro, a
  carga é determinística e as repetições variam pouco.
- **Limites.** O paralelismo útil é limitado a 62 threads (o número de
  primeiros caracteres); não chegamos perto disso. O afastamento do speedup
  ideal vem do overhead de criar e sincronizar threads, da disputa por
  núcleos e cache, e do SMT acima de ~8 threads — não de uma fração sequencial
  do algoritmo, que é mínima.
- **Por que não usamos senhas curtas.** Com tamanho 3, por exemplo, o tempo
  fica na casa de milissegundos e passa a ser dominado pela criação de
  threads, mascarando o ganho real de paralelismo. Daí a escolha de tamanho 5.

## 9. Divisão de tarefas

**[PREENCHER: o que cada integrante fez]**

| Integrante | Atividades |
|---|---|
| [Nome 1] | [PREENCHER] |
| [Nome 2] | [PREENCHER] |
| [Nome 3] | [PREENCHER] |

## 10. Uso de LLM

**[PREENCHER]**

- Ferramenta: [PREENCHER] (ex.: Claude / Anthropic).
- Para que usamos: [PREENCHER] (ex.: correção de bug na comparação dos
  hashes, implementação do controle de threads nas versões paralelas, script
  de benchmark, organização do relatório).
- Principais prompts utilizados:
  1. [PREENCHER]
  2. [PREENCHER]
  3. [PREENCHER]

---

## Apêndice — Como compilar e executar

Pré-requisitos (headers e libs da OpenSSL):

```bash
# Debian/Ubuntu/WSL
sudo apt-get install build-essential libssl-dev
# MSYS2 (Windows)
pacman -S mingw-w64-ucrt-x86_64-openssl
```

Compilar as três versões a partir da raiz:

```bash
make
```

Executar cada versão isoladamente:

```bash
# Sequencial, modo padrão (lê o hash do stdin e acha o tamanho sozinho)
cd Programa-Sequencial && ./B < password.in

# Sequencial, modo tamanho fixo
./Programa-Sequencial/password_bf <hash> <tamanho>

# OpenMP e PThread (hash, tamanho e número de threads)
./Programa-OpenMP/password_openmp <hash> <tamanho> <threads>
./Programa-PThread/password_pthread <hash> <tamanho> <threads>
```

Rodar o benchmark completo e gerar os CSVs:

```bash
LENGTH=5 make bench
```

Gerar os graficos e a tabela de speedup/eficiencia a partir do
`results_summary.csv`:

```bash
py plot_results.py        # Windows (launcher py)
# ou
python3 plot_results.py   # Linux/WSL
```

Isso cria, em `graficos/`, os arquivos `tempo_vs_threads.png`, `speedup.png`,
`eficiencia.png` e `resumo.csv` (tabela com speedup e eficiencia prontos).
Requer `matplotlib` (`pip install matplotlib`); sem ele, ainda assim gera o
`resumo.csv`.

Limpeza:

```bash
make clean
```
