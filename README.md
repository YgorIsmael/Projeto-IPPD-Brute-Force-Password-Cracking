# Projeto-IPPD: Brute-Force-Password-Cracking
Projeto de implementação e análise de algoritmos de quebra de senhas por força bruta, utilizando técnicas de programação paralela.

## Como compilar e executar (versão sequencial)

### Pré-requisitos
```bash
sudo apt-get install build-essential libssl-dev
```
(`gcc` + cabeçalhos/libs do OpenSSL, necessários para `openssl/md5.h` e `-lssl -lcrypto`)

### Arquivos
- `password_bf.c` — brute-force de hash MD5 (OpenSSL), testa senhas de 1 a 10 caracteres
- `Makefile` — compila com `gcc -O3 -lssl -lcrypto`, gera o binário `password_bf`
- `password.in` — entrada: hash MD5 de 32 caracteres hex
- `B` — script de execução (`./password_bf`)

### 1. Compilar
Na **raiz do repositório**, `make` compila as três versões (sequencial, OpenMP
e PThread):
```bash
make
```
Cada versão também tem seu próprio `Makefile`; para compilar só uma, entre na
pasta e rode `make` lá dentro (ex.: `cd Programa-Sequencial && make`). O
executável gerado é `password_bf` (`password_bf.exe` no Windows/MSYS2).

### 2. Executar
O binário, o script `B` e o `password.in` ficam dentro de `Programa-Sequencial`,
então entre na pasta antes de executar:
```bash
cd Programa-Sequencial
./B < password.in > output.txt
```

### 3. Medir tempo de execução

As três versões aceitam parâmetros de linha de comando para permitir medições
comparáveis (a sequencial também mantém o modo antigo via `stdin`):

| Versão | Comando |
|---|---|
| Sequencial | `./password_bf <hash> <tamanho>` (varre só esse tamanho) |
| OpenMP | `./password_openmp <hash> <tamanho> <n_threads>` |
| PThread | `./password_pthread <hash> <tamanho> <n_threads>` |

#### Metodologia (relevância estatística)
- **Pior caso:** usar um hash que **não existe** no espaço de busca (ex.: 32
  zeros), forçando a varredura completa — o tempo reflete trabalho real de CPU,
  não a sorte de onde a senha está.
- **Tamanho dominante por CPU:** usar senhas de 5 ou 6 caracteres, onde o
  brute-force domina o tempo (segundos/minutos, não o custo de inicialização).
- **Repetições:** ao menos 10 execuções por configuração; reportar média,
  desvio padrão e mediana (mais robusta a outliers).
- **Threads pareadas:** rodar OpenMP e PThread nos mesmos números de threads
  (1, 2, 4, 8, 16...) para isolar o efeito do número de threads do efeito da
  biblioteca. A versão sequencial é a baseline de 1 thread.

#### Script de benchmark
Na **raiz do repositório**, o `benchmark.sh` automatiza tudo acima: compila as
três versões, roda o pior caso com `REPS` repetições, varre os números de
threads para OpenMP e PThread e grava os resultados em CSV.
```bash
# Padrão: pior caso, tamanho 5, 10 repetições, threads 1 2 4 8 16
./benchmark.sh

# Configurável por variáveis de ambiente
LENGTH=6 REPS=10 THREADS="1 2 4 8 16" ./benchmark.sh
```
Saídas:
- `results_raw.csv` — uma linha por execução (`version,threads,length,run,elapsed_seconds,result`)
- `results_summary.csv` — uma linha por configuração, com `mean_s,stddev_s,median_s,min_s,max_s`

A partir do resumo monta-se a tabela de tempo/speedup/eficiência
(speedup = T_sequencial / T_paralelo; eficiência = speedup / n_threads).

> ⚠️ Um pior caso de tamanho 5 varre ~916 milhões de hashes (minutos em 1
> thread); tamanho 6 é bem mais pesado. Faça um teste rápido com `LENGTH=3`
> antes de rodar a medição completa.

#### Medição manual (alternativa, só a sequencial)
```bash
cd Programa-Sequencial
for i in $(seq 1 10); do
    { time -p ./password_bf 00000000000000000000000000000000 4 ; } 2>> tempos.txt
done
```
Calcular média e desvio padrão dos tempos `real` registrados em `tempos.txt`.

### 4. Resultado esperado
A saída (`output.txt`) contém uma única linha no formato:\
\
`found: HPCMPP`

### 5. Limpeza
```bash
make clean
```
