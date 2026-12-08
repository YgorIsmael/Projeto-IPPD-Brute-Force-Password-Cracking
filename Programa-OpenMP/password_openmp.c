//
// Created by Felipe on 07/12/2026.
//

#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <omp.h>
#include "crack_common.h"

static volatile int ok = 0;
static byte target_hash[MD5_DIGEST_LENGTH];
static int word_len;
static int n_letters;

static void iterate(char *str, int idx, int len) {
    byte hash2[MD5_DIGEST_LENGTH];
    int c;

    if (ok) return;

    if (idx < len - 1) {
        for (c = 0; c < n_letters && !ok; ++c) {
            str[idx] = letters[c];
            iterate(str, idx + 1, len);
        }
    } else {
        for (c = 0; c < n_letters && !ok; ++c) {
            str[idx] = letters[c];
            MD5((byte *) str, strlen(str), hash2);
            if (memcmp(target_hash, hash2, MD5_DIGEST_LENGTH) == 0) {
                #pragma omp critical(found_update)
                {
                    if (!ok) {
                        printf("OpenMP Result: \nfound: %s\n", str);
                        ok = 1;
                    }
                }
                return;
            }
        }
    }
}

int main(int argc, char **argv) {
    int nthreads;

    if (argc != 4) {
        fprintf(stderr, "usage: %s <md5_hex_hash> <word_length> <num_threads>\n",
                argv[0]);
        return 1;
    }

    strHex_to_byte(argv[1], target_hash);
    word_len = atoi(argv[2]);
    if (word_len < 1 || word_len > 10) {
        fprintf(stderr, "word_length must be between 1 and 10\n");
        return 1;
    }

    nthreads = atoi(argv[3]);
    if (nthreads < 1) {
        fprintf(stderr, "num_threads must be >= 1\n");
        return 1;
    }
    /* Fix the thread count so it can be matched against the pthread version. */
    omp_set_num_threads(nthreads);

    n_letters = (int) strlen(letters);

    if (word_len == 1) {
        #pragma omp parallel for schedule(dynamic)
        for (int i = 0; i < n_letters; i++) {
            byte hash2[MD5_DIGEST_LENGTH];
            char str[2] = { letters[i], '\0' };
            MD5((byte *) str, 1, hash2);
            if (memcmp(target_hash, hash2, MD5_DIGEST_LENGTH) == 0) {
                #pragma omp critical(found_update)
                {
                    if (!ok) {
                        printf("OpenMP Result: \nfound: %s\n", str);
                        ok = 1;
                    }
                }
            }
        }
    } else {
        #pragma omp parallel for schedule(dynamic)
        for (int i = 0; i < n_letters; i++) {
            char str[64];
            memset(str, 0, sizeof(str));
            str[0] = letters[i];
            iterate(str, 1, word_len);
        }
    }

    if (!ok) {
        printf("not found\n");
    }

    return 0;
}
