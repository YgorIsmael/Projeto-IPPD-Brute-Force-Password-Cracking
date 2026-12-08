#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../crack_common.h"

#define MAX 10

/*
 * Print a digest of MD5 hash.
*/
void print_digest(byte * hash){
	int x;

	for(x = 0; x < MD5_DIGEST_LENGTH; x++)
        	printf("%02x", hash[x]);
	printf("\n");
}

/*
 * This procedure generate all combinations of possible letters
*/
void iterate(byte * hash1, byte * hash2, char *str, int idx, int len, int *ok) {
	int c;

	// 'ok' determines when the algorithm matches.
	if(*ok) return;
	if (idx < (len - 1)) {
		// Iterate for all letter combination.
		for (c = 0; c < strlen(letters) && *ok==0; ++c) {
			str[idx] = letters[c];
			// Recursive call
			iterate(hash1, hash2, str, idx + 1, len, ok);
		}
	} else {
		// Include all last letters and compare the hashes.
		for (c = 0; c < strlen(letters) && *ok==0; ++c) {
			str[idx] = letters[c];
			MD5((byte *) str, strlen(str), hash2);
			// memcmp (not strncmp): MD5 digests are binary and may
			// contain zero bytes, which make strncmp stop comparing early.
			if(memcmp(hash1, hash2, MD5_DIGEST_LENGTH) == 0){
				printf("Sequential Result: \nfound: %s\n", str);
				//print_digest(hash2);
				*ok = 1;
			}
		}
	}
}

int main(int argc, char **argv) {
	char str[MAX+1];
	int len;
	int ok = 0, r;
	char hash1_str[2*MD5_DIGEST_LENGTH+1];
	byte hash1[MD5_DIGEST_LENGTH]; // password hash
	byte hash2[MD5_DIGEST_LENGTH]; // string hashes

	memset(hash2, 0, MD5_DIGEST_LENGTH);

	if (argc == 3) {
		// Worst-case / benchmark mode: scan exactly ONE length.
		// Usage: ./password_bf <md5_hex_hash> <word_length>
		// A hash that is not in the space forces a full scan of that length.
		int fixed = atoi(argv[2]);
		if (fixed < 1 || fixed > MAX) {
			fprintf(stderr, "word_length must be between 1 and %d\n", MAX);
			return 1;
		}
		strHex_to_byte(argv[1], hash1);
		memset(str, 0, fixed+1);
		iterate(hash1, hash2, str, 0, fixed, &ok);
	} else {
		// Default mode: read the hash from stdin and try lengths 1..MAX.
		r = scanf("%s", hash1_str);
		if (r == EOF || r == 0) {
			fprintf(stderr, "Error!\n");
			return 1;
		}
		strHex_to_byte(hash1_str, hash1);

		// Generate all possible passwords of different sizes.
		for(len = 1; len <= MAX; len++){
			memset(str, 0, len+1);
			iterate(hash1, hash2, str, 0, len, &ok);
		}
	}

	if (!ok)
		printf("not found\n");

	return 0;
}
