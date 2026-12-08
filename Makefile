# Makefile unico do projeto, na raiz. Compila as tres versoes e roda o
# benchmark / os graficos. Nao ha mais Makefiles por pasta: tudo passa por aqui.
#
# Alvos:
#   make          compila as tres versoes (sequencial, OpenMP, PThread)
#   make seq      compila so a sequencial
#   make openmp   compila so a OpenMP
#   make pthread  compila so a PThread
#   make bench    roda o benchmark (benchmark.sh)
#   make plots    gera os graficos a partir do results_summary.csv
#   make check    teste rapido de corretude nas tres versoes
#   make clean    remove os binarios

CC     = gcc
LIBS   = -lssl -lcrypto
COMMON = crack_common.h

# No Windows/MSYS2 o gcc gera executaveis com .exe; no Linux, sem extensao.
# O Python tambem muda: launcher `py` no Windows, `python3` no Linux.
ifeq ($(OS),Windows_NT)
  EXT := .exe
  PY  := py
else
  EXT :=
  PY  := python3
endif

SEQ = Programa-Sequencial/password_bf$(EXT)
OMP = Programa-OpenMP/password_openmp$(EXT)
PT  = Programa-PThread/password_pthread$(EXT)

.PHONY: all seq openmp pthread bench plots check clean

all: seq openmp pthread

seq: $(SEQ)
openmp: $(OMP)
pthread: $(PT)

$(SEQ): Programa-Sequencial/password_bf.c $(COMMON)
	$(CC) -O3 -I. Programa-Sequencial/password_bf.c -o $(SEQ) $(LIBS)

$(OMP): Programa-OpenMP/password_openmp.c $(COMMON)
	$(CC) -O3 -fopenmp -I. Programa-OpenMP/password_openmp.c -o $(OMP) $(LIBS)

$(PT): Programa-PThread/password_pthread.c $(COMMON)
	$(CC) -O3 -pthread -I. Programa-PThread/password_pthread.c -o $(PT) $(LIBS)

bench:
	bash benchmark.sh

plots:
	$(PY) plot_results.py

# Corretude: md5("K9z") = ea09317e7f87a4cfbd821770a325359e. As tres devem achar.
check: all
	@echo "Teste de corretude (senha K9z, tamanho 3):"
	@echo ea09317e7f87a4cfbd821770a325359e | ./$(SEQ)
	@./$(OMP) ea09317e7f87a4cfbd821770a325359e 3 4
	@./$(PT)  ea09317e7f87a4cfbd821770a325359e 3 4

clean:
	rm -f $(SEQ) $(OMP) $(PT)
	rm -f Programa-Sequencial/*.o Programa-OpenMP/*.o Programa-PThread/*.o
