#include <assert.h>
#include "toy.h"

uint32_t
toy_rsa_private(unsigned char *x, const toy_key *sk)
{
	const unsigned char *p;
	size_t plen;
	uint32_t d, c, m, blind;

	/* like aes_core.c:1634; gives svf-ex constant expressions to split */
	assert(x && sk);

	/* public input only: never tainted */
	if (x[0] == 0)
		return 0;

	/* public length check: tainted (sk is the taint source), public by public_in */
	plen = sk->plen;
	if (plen > TOY_PLEN)
		return 0;

	/* BearSSL rsa_i15_priv.c:51 (P6_5): skip leading zero bytes of the secret prime */
	p = sk->p;
	while (plen > 0 && *p == 0) {
		p ++;
		plen --;
	}

	/* Mbed TLS bignum.c:1790/1846 (P5_1): exponent-bit branches, inside toy_modpow */
	d = sk->d;
	c = ((uint32_t)x[0] << 8) | x[1];
	m = toy_modpow(c, d, sk->n);

	/* d - d is always 0: the bool product cannot see that, the shadow product can */
	blind = d - d;
	return m + x[blind];
}
