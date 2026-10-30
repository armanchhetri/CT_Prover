#include "toy.h"

uint32_t
toy_mulmod(uint32_t a, uint32_t b, uint32_t n)
{
	return (uint32_t)(((uint64_t)a * b) % n);
}

/* square-and-multiply, shaped like mbedtls_mpi_exp_mod (bignum.c:1785-1846) */
uint32_t
toy_modpow(uint32_t base, uint32_t e, uint32_t n)
{
	uint32_t r = 1, ei, state = 0;
	int k;

	for (k = 31; k >= 0; k --) {
		ei = (e >> k) & 1;
		state |= ei;
		/* bignum.c:1790: skip leading zero bits of the secret exponent */
		if (state == 0)
			continue;
		r = toy_mulmod(r, r, n);
		/* bignum.c:1846: multiply only when the secret bit is set */
		if (ei != 0)
			r = toy_mulmod(r, base, n);
	}
	return r;
}
