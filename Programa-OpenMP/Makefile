CC=gcc
CFLAGS=-O3 -fopenmp -I..
LIBS=-lssl -lcrypto
EXEC=password_openmp

all: $(EXEC)

$(EXEC): password_openmp.c ../crack_common.h
	$(CC) $(CFLAGS) password_openmp.c -o $(EXEC) $(LIBS)

clean:
	rm -f $(EXEC) password_openmp.o
