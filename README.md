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
```bash
time -p ./B < password.in > output.txt
```
Reportar a média de pelo menos 3 execuções (`real`, `user`, `sys`).

### 4. Resultado esperado
A saída (`output.txt`) contém uma única linha no formato:\
\
found: (senha)

### 5. Limpeza
```bash
make clean
```
