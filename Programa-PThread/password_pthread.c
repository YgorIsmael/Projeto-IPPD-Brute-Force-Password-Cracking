//
// Created by Felipe on 07/12/2026.
//
// PThread version. The search space is split by the FIRST character: there
// are strlen(letters) == 62 subtrees, which are handed out dynamically to a
// pool of exactly <num_threads> worker threads (a shared counter acts as a
// dynamic schedule, mirroring OpenMP's schedule(dynamic)). This lets the
// program run with any thread count so it can be compared against the OpenMP
// version at the same counts (1, 2, 4, 8, 16, ...).
//
// Run:
//   ./password_pthread <md5_hex_hash> <word_length> <num_threads>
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

/* Dynamic work queue: the next first-character index still to be processed. */
static int next_first;
static pthread_mutex_t work_mutex = PTHREAD_MUTEX_INITIALIZER;

/* Atomically hand out the next first-character index (>= n_letters means done). */
static int grab_next_first(void) {
    int i;
    pthread_mutex_lock(&work_mutex);
    i = next_first++;
    pthread_mutex_unlock(&work_mutex);
    return i;
}

/* Thread-safe "password found" report (only the first one wins). */
static void report(const char *str) {
    pthread_mutex_lock(&found_mutex);
    if (!ok) {
        printf("PThread Result: \nfound: %s\n", str);
        ok = 1;
    }
    pthread_mutex_unlock(&found_mutex);
}

/* Recursive generator. idx starts at 1 because idx 0 was already fixed by the
 * worker that owns this subtree. */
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
                report(str);
                return;
            }
        }
    }
}

/* Each worker repeatedly grabs a first character and explores its subtree,
 * until the space is exhausted or another thread has found the password. */
static void *thread_worker(void *arg) {
    char str[64];
    int i;

    (void) arg;

    while (!ok && (i = grab_next_first()) < n_letters) {
        memset(str, 0, sizeof(str));
        str[0] = letters[i];

        if (word_len == 1) {
            byte hash2[MD5_DIGEST_LENGTH];
            MD5((byte *) str, 1, hash2);
            if (memcmp(target_hash, hash2, MD5_DIGEST_LENGTH) == 0)
                report(str);
        } else {
            iterate(str, 1, word_len);
        }
    }
    return NULL;
}

int main(int argc, char **argv) {
    int nthreads, i;
    pthread_t *threads;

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

    n_letters = (int) strlen(letters);
    next_first = 0;

    /* No point spawning more threads than there are first-character subtrees. */
    if (nthreads > n_letters)
        nthreads = n_letters;

    threads = malloc(sizeof(pthread_t) * nthreads);
    if (!threads) {
        fprintf(stderr, "out of memory\n");
        return 1;
    }

    for (i = 0; i < nthreads; i++) {
        if (pthread_create(&threads[i], NULL, thread_worker, NULL) != 0) {
            perror("pthread_create");
            return 1;
        }
    }
    for (i = 0; i < nthreads; i++)
        pthread_join(threads[i], NULL);
    free(threads);

    if (!ok)
        printf("not found\n");

    return 0;
}
