//
// Created by Felipe on 07/12/2026.
//
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <pthread.h>
#include "../crack_common.h"

/* Shared "found" flag. Declared volatile so every thread re-reads it from
 * memory instead of caching a stale value in a register; the mutex below
 * is what actually guarantees the print+flag update happens atomically. */
static volatile int ok = 0;
static pthread_mutex_t found_mutex = PTHREAD_MUTEX_INITIALIZER;

static byte target_hash[MD5_DIGEST_LENGTH];
static int word_len;
static int n_letters;

typedef struct {
    int first_char_idx;
} thread_arg_t;

/* Same recursive generator as the original, minus the global 'ok' pointer
 * argument (it is now a file-scope shared flag) and with a thread-safe
 * found-handler. idx starts at 1 because idx 0 was already fixed by the
 * calling thread. */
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
                pthread_mutex_lock(&found_mutex);
                if (!ok) {
                    printf("found: %s\n", str);
                    ok = 1;
                }
                pthread_mutex_unlock(&found_mutex);
                return;
            }
        }
    }
}

static void *thread_worker(void *arg) {
    thread_arg_t *targ = (thread_arg_t *) arg;
    char str[64];
    memset(str, 0, sizeof(str));
    str[0] = letters[targ->first_char_idx];

    if (word_len == 1) {
        byte hash2[MD5_DIGEST_LENGTH];
        MD5((byte *) str, 1, hash2);
        if (memcmp(target_hash, hash2, MD5_DIGEST_LENGTH) == 0) {
            pthread_mutex_lock(&found_mutex);
            if (!ok) {
                printf("found: %s\n", str);
                ok = 1;
            }
            pthread_mutex_unlock(&found_mutex);
        }
    } else {
        iterate(str, 1, word_len);
    }

    free(targ);
    return NULL;
}

int main(int argc, char **argv) {
    if (argc != 3) {
        fprintf(stderr, "usage: %s <md5_hex_hash> <word_length>\n", argv[0]);
        return 1;
    }

    strHex_to_byte(argv[1], target_hash);
    word_len = atoi(argv[2]);
    if (word_len < 1 || word_len > 60) {
        fprintf(stderr, "word_length must be between 1 and 60\n");
        return 1;
    }

    n_letters = (int) strlen(letters);
    pthread_t *threads = malloc(sizeof(pthread_t) * n_letters);

    for (int i = 0; i < n_letters; i++) {
        thread_arg_t *targ = malloc(sizeof(thread_arg_t));
        targ->first_char_idx = i;
        if (pthread_create(&threads[i], NULL, thread_worker, targ) != 0) {
            perror("pthread_create");
            free(targ);
            return 1;
        }
    }

    for (int i = 0; i < n_letters; i++) {
        pthread_join(threads[i], NULL);
    }
    free(threads);

    if (!ok) {
        printf("not found\n");
    }

    return 0;
}