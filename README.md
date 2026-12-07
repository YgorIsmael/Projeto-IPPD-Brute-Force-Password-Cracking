# Projeto-IPPD: Brute-Force-Password-Cracking
Projeto de implementação e análise de algoritmos de quebra de senhas por força bruta, utilizando técnicas de programação paralela.

## Como compilar e executar (versão sequencial)

### Arquivos
- `password_bf.c` — brute-force de hash MD5 (OpenSSL), testa senhas de 1 a 10 caracteres
- `Makefile` — compila com `gcc -O3 -lssl -lcrypto`, gera o binário `password_bf`
- `password.in` — entrada: hash MD5 de 32 caracteres hex
- `B` — script de execução (`./password_bf`)

### 1. Compilar
```bash
make
```
Gera o objeto `password_bf.o` e o executável `password_bf`, linkando com `-lssl -lcrypto` (libs OpenSSL, usadas pela função `MD5()`).

### 2. Executar
```bash
./B < password.in > output.txt
```
O script `B` roda `./password_bf`, lendo o hash de `password.in` pela entrada padrão.

### 3. Medir tempo de execução
```bash
time -p ./B < password.in > output.txt
```
Reportar a média de pelo menos 3 execuções (`real`, `user`, `sys`), conforme regra do campeonato.

### 4. Validar a saída
```bash
diff output.txt output_esperado.txt
```
Saída esperada no formato `found: <senha>`.

### Limpeza
```bash
make clean
```
Remove `password_bf.o` e `password_bf`.
