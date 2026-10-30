#ifndef TOY_H
#define TOY_H

#include <stddef.h>
#include <stdint.h>

#define TOY_PLEN 4

typedef struct {
	size_t plen;                  /* public: number of bytes used in p */
	unsigned char p[TOY_PLEN];    /* secret: big-endian prime */
	uint32_t n;                   /* public: modulus */
	uint32_t d;                   /* secret: private exponent */
} toy_key;

/* toy_priv.c */
uint32_t toy_rsa_private(unsigned char *x, const toy_key *sk);

/* toy_modpow.c */
uint32_t toy_mulmod(uint32_t a, uint32_t b, uint32_t n);
uint32_t toy_modpow(uint32_t base, uint32_t e, uint32_t n);

#endif
