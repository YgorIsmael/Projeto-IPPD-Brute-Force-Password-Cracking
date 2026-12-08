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
