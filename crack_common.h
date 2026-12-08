#ifndef CRACK_COMMON_H
#define CRACK_COMMON_H

/*
 * Import the OpenSSL MD5 implementation.
 * This header provides the MD5() function and the MD5_DIGEST_LENGTH
 * constant used by the sequential, OpenMP and PThread versions.
 * Link against the OpenSSL crypto library: -lssl -lcrypto
 */
#include <openssl/md5.h>
#include <stdio.h>

/* Raw byte type used to hold MD5 digests. */
typedef unsigned char byte;

/* Character set searched by the brute-force: lowercase, uppercase, digits. */
static const char letters[] =
    "abcdefghijklmnopqrstuvwxyz"
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    "1234567890";

/*
 * Convert a 32-character hexadecimal MD5 string into its 16 raw bytes.
 * `str`  must point to at least 2 * MD5_DIGEST_LENGTH hex characters.
 * `hash` must point to at least MD5_DIGEST_LENGTH bytes.
 */
static void strHex_to_byte(const char *str, byte *hash) {
    const char *pos = str;
    int i;

    for (i = 0; i < MD5_DIGEST_LENGTH; i++) {
        sscanf(pos, "%2hhx", &hash[i]);
        pos += 2;
    }
}

#endif /* CRACK_COMMON_H */
