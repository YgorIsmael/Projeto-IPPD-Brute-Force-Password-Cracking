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
Dado que cada execução roda o brute-force até o fim (pode levar minutos, segundo o tamanho da senha), usar poucas execuções de aquecimento e o mínimo exigido de medições:
```bash
# Aquecimento (2 execuções, descartadas)
for i in $(seq 1 2); do
    ./B < password.in > /dev/null
done

# Medição (5 execuções, mínimo exigido pelo relatório)
for i in $(seq 1 5); do
    { time -p ./B < password.in > output.txt ; } 2>> tempos.txt
done
```
Calcular média e desvio padrão dos 5 tempos `real` registrados em `tempos.txt`, para compor a tabela de tempo/speedup/eficiência.

### 4. Resultado esperado
A saída (`output.txt`) contém uma única linha no formato:\
\
`found: HPCMPP`

### 5. Limpeza
```bash
make clean
```
