/* Edwards-curve scalar multiplication from libgcrypt mpi/ec.c,
   _gcry_mpi_ec_mul_point, secure-memory path only.
     ec_mul_point_163: libgcrypt 1.6.3, dummy add then `if (bit) point_set`.
     ec_mul_point_182: libgcrypt 1.8.2, dummy add then masked point_swap_cond.
   Point doubling and addition are stubs: fixed-size, branch-free arithmetic
   that keeps nlimbs constant.  They stand in for libgcrypt's MPI field
   arithmetic, which is not modeled here. */
#include "gcry_toy.h"

static void
fe_init (gcry_mpi_t a)
{
  a->alloced = FE_LIMBS;
  a->nlimbs = FE_LIMBS;
  a->sign = 0;
  a->flags = 0;
}

static void
point_init (mpi_point_t p)
{
  fe_init (&p->x);
  fe_init (&p->y);
  fe_init (&p->z);
}

/* Stub for _gcry_mpi_ec_dup_point. */
static void
ec_dup_point (mpi_point_t result, mpi_point_t point)
{
  int i;
  mpi_limb_t x, y, z;

  for (i = 0; i < FE_LIMBS; i++)
    {
      x = point->x.d[i];
      y = point->y.d[i];
      z = point->z.d[i];
      result->x.d[i] = x * y + z;
      result->y.d[i] = y * y + x * x;
      result->z.d[i] = z * z + 3 * x;
    }
  result->x.nlimbs = FE_LIMBS;
  result->y.nlimbs = FE_LIMBS;
  result->z.nlimbs = FE_LIMBS;
}

/* Stub for _gcry_mpi_ec_add_points. */
static void
ec_add_points (mpi_point_t result, mpi_point_t p1, mpi_point_t p2)
{
  int i;

  for (i = 0; i < FE_LIMBS; i++)
    {
      result->x.d[i] = p1->x.d[i] * p2->y.d[i] + p1->y.d[i] * p2->x.d[i];
      result->y.d[i] = p1->y.d[i] * p2->y.d[i] + p1->x.d[i] * p2->x.d[i];
      result->z.d[i] = p1->z.d[i] * p2->z.d[i];
    }
  result->x.nlimbs = FE_LIMBS;
  result->y.nlimbs = FE_LIMBS;
  result->z.nlimbs = FE_LIMBS;
}

static void
point_set (mpi_point_t d, mpi_point_t s)
{
  int i;

  for (i = 0; i < FE_LIMBS; i++)
    {
      d->x.d[i] = s->x.d[i];
      d->y.d[i] = s->y.d[i];
      d->z.d[i] = s->z.d[i];
    }
  d->x.nlimbs = s->x.nlimbs;
  d->y.nlimbs = s->y.nlimbs;
  d->z.nlimbs = s->z.nlimbs;
}

/* libgcrypt 1.8.2, Edwards model (the Montgomery check is dropped). */
static void
point_swap_cond (mpi_point_t d, mpi_point_t s, unsigned long swap)
{
  mpi_swap_cond (&d->x, &s->x, swap);
  mpi_swap_cond (&d->y, &s->y, swap);
  mpi_swap_cond (&d->z, &s->z, swap);
}


void
ec_mul_point_163 (mpi_point_t result, gcry_mpi_t scalar, mpi_point_t point)
{
  unsigned int nbits;
  int j;

  nbits = mpi_get_nbits (scalar);
  mpi_set_ui (&result->x, 0);
  mpi_set_ui (&result->y, 1);
  mpi_set_ui (&result->z, 1);

  if (mpi_is_secure (scalar))
    {
      /* If SCALAR is in secure memory we assume that it is the
         secret key we use constant time operation.  */
      mpi_point_struct tmppnt;

      point_init (&tmppnt);
      for (j=nbits-1; j >= 0; j--)
        {
          ec_dup_point (result, result);
          ec_add_points (&tmppnt, result, point);
          if (mpi_test_bit (scalar, j))
            point_set (result, &tmppnt);
        }
    }
  else
    {
      for (j=nbits-1; j >= 0; j--)
        {
          ec_dup_point (result, result);
          if (mpi_test_bit (scalar, j))
            ec_add_points (result, result, point);
        }
    }
}


void
ec_mul_point_182 (mpi_point_t result, gcry_mpi_t scalar, mpi_point_t point)
{
  unsigned int nbits;
  int j;

  nbits = mpi_get_nbits (scalar);
  mpi_set_ui (&result->x, 0);
  mpi_set_ui (&result->y, 1);
  mpi_set_ui (&result->z, 1);

  if (mpi_is_secure (scalar))
    {
      /* If SCALAR is in secure memory we assume that it is the
         secret key we use constant time operation.  */
      mpi_point_struct tmppnt;

      point_init (&tmppnt);
      for (j=nbits-1; j >= 0; j--)
        {
          ec_dup_point (result, result);
          ec_add_points (&tmppnt, result, point);
          point_swap_cond (result, &tmppnt, mpi_test_bit (scalar, j));
        }
    }
  else
    {
      for (j=nbits-1; j >= 0; j--)
        {
          ec_dup_point (result, result);
          if (mpi_test_bit (scalar, j))
            ec_add_points (result, result, point);
        }
    }
}
