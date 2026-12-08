CC=gcc
CFLAGS=-O3 -pthread -I..
LIBS=-lssl -lcrypto
EXEC=password_pthread

all: $(EXEC)

$(EXEC): password_pthread.c ../crack_common.h
	$(CC) $(CFLAGS) password_pthread.c -o $(EXEC) $(LIBS)

clean:
	rm -f $(EXEC) password_pthread.o
