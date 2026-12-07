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
```bash
make
```
Gera o objeto `password_bf.o` e o executável `password_bf`.

### 2. Executar
```bash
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
`found: (senha)`

### 5. Limpeza
```bash
make clean
```
