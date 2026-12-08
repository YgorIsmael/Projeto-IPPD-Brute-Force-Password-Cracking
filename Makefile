# Top-level Makefile: build every version from the repository root.
# Each version also keeps its own Makefile inside its folder, so you can
# still run `make` from within Programa-Sequencial, Programa-OpenMP, etc.

.PHONY: all seq openmp pthread bench clean

all: seq openmp pthread

seq:
	$(MAKE) -C Programa-Sequencial

openmp:
	$(MAKE) -C Programa-OpenMP

pthread:
	$(MAKE) -C Programa-PThread

# Run the benchmark harness (it builds all versions itself).
# Override defaults via environment, e.g.: LENGTH=5 REPS=10 make bench
bench:
	bash benchmark.sh

clean:
	$(MAKE) -C Programa-Sequencial clean
	$(MAKE) -C Programa-OpenMP clean
	$(MAKE) -C Programa-PThread clean
