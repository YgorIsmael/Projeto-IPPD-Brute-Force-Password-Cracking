CC=gcc
CFLAGS=-O3
LIBS=-lssl -lcrypto
EXEC=password_bf

all: $(EXEC)

$(EXEC): password_bf.c
	$(CC) $(CFLAGS) password_bf.c -o $(EXEC) $(LIBS)

run: $(EXEC)
	./$(EXEC) < password.in

clean:
	rm -f $(EXEC) password_bf.o
