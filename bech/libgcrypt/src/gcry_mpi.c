/* MPI helpers used by _gcry_mpi_ec_mul_point, copied from libgcrypt 1.8.2
   (mpi/mpi-bit.c, mpi/mpiutil.c) unless marked otherwise. */
#include "gcry_toy.h"

/* Not libgcrypt.  Stands in for count_leading_zeros from longlong.h, which
   is one instruction (bsr) on x86-64.  Written with comparisons only:
   SMACK's integer encoding leaves shifts and masks uninterpreted, see
   LIMITATION_BITWISE_ENCODING.md.  All constants stay below 2^31.
   X must be nonzero. */
static unsigned int
toy_clz (mpi_limb_t x)
{
  unsigned int n = 0;

  n += (x <= 0x7fffffffu); n += (x < 0x40000000u);
  n += (x < 0x20000000u);  n += (x < 0x10000000u);
  n += (x < 0x08000000u);  n += (x < 0x04000000u);
  n += (x < 0x02000000u);  n += (x < 0x01000000u);
  n += (x < 0x00800000u);  n += (x < 0x00400000u);
  n += (x < 0x00200000u);  n += (x < 0x00100000u);
  n += (x < 0x00080000u);  n += (x < 0x00040000u);
  n += (x < 0x00020000u);  n += (x < 0x00010000u);
  n += (x < 0x00008000u);  n += (x < 0x00004000u);
  n += (x < 0x00002000u);  n += (x < 0x00001000u);
  n += (x < 0x00000800u);  n += (x < 0x00000400u);
  n += (x < 0x00000200u);  n += (x < 0x00000100u);
  n += (x < 0x00000080u);  n += (x < 0x00000040u);
  n += (x < 0x00000020u);  n += (x < 0x00000010u);
  n += (x < 0x00000008u);  n += (x < 0x00000004u);
  n += (x < 0x00000002u);
  return n;
}

#define count_leading_zeros(count, x) ((count) = toy_clz (x))


void
_gcry_mpi_normalize( gcry_mpi_t a )
{
    if( mpi_is_opaque(a) )
	return;

    for( ; a->nlimbs && !a->d[a->nlimbs-1]; a->nlimbs-- )
	;
}


unsigned int
_gcry_mpi_get_nbits (gcry_mpi_t a)
{
    unsigned n;

    if( mpi_is_opaque(a) ) {
	return a->sign; /* which holds the number of bits */
    }

    _gcry_mpi_normalize( a );
    if( a->nlimbs ) {
	mpi_limb_t alimb = a->d[a->nlimbs-1];
	if( alimb )
	    count_leading_zeros( n, alimb );
	else
	    n = BITS_PER_MPI_LIMB;
	n = BITS_PER_MPI_LIMB - n + (a->nlimbs-1) * BITS_PER_MPI_LIMB;
    }
    else
	n = 0;
    return n;
}


int
_gcry_mpi_test_bit( gcry_mpi_t a, unsigned int n )
{
    unsigned int limbno, bitno;
    mpi_limb_t limb;

    limbno = n / BITS_PER_MPI_LIMB;
    bitno  = n % BITS_PER_MPI_LIMB;

    if( limbno >= a->nlimbs )
	return 0; /* too far left: this is a 0 */
    limb = a->d[limbno];
    return (limb & (A_LIMB_1 << bitno))? 1: 0;
}


/* Simplified: no allocation, resizing or immutability check. */
void
_gcry_mpi_set_ui (gcry_mpi_t w, unsigned long u)
{
  int i;

  w->d[0] = u;
  for (i = 1; i < w->alloced; i++)
    w->d[i] = 0;
  w->nlimbs = u? 1:0;
  w->sign = 0;
  w->flags = 0;
}


void
_gcry_mpi_swap_cond (gcry_mpi_t a, gcry_mpi_t b, unsigned long swap)
{
  int i;
  int nlimbs;
  mpi_limb_t mask = ((mpi_limb_t)0) - swap;
  mpi_limb_t x;

  if (a->alloced > b->alloced)
    nlimbs = b->alloced;
  else
    nlimbs = a->alloced;
  if (a->nlimbs > nlimbs || b->nlimbs > nlimbs)
    log_bug ("mpi_swap_cond: different sizes\n");

  for (i = 0; i < nlimbs; i++)
    {
      x = mask & (a->d[i] ^ b->d[i]);
      a->d[i] = a->d[i] ^ x;
      b->d[i] = b->d[i] ^ x;
    }

  x = mask & (a->nlimbs ^ b->nlimbs);
  a->nlimbs = a->nlimbs ^ x;
  b->nlimbs = b->nlimbs ^ x;

  x = mask & (a->sign ^ b->sign);
  a->sign = a->sign ^ x;
  b->sign = b->sign ^ x;
}
