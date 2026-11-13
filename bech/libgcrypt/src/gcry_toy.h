/* Cut-down libgcrypt 1.8.2 MPI and point types for the EC benchmarks.
   Differences from libgcrypt: limbs are an inline array instead of a
   pointer, sizes are fixed, and there is no secure-memory allocator. */
#ifndef GCRY_TOY_H
#define GCRY_TOY_H

#include <stdint.h>

typedef uint32_t mpi_limb_t;
#define BITS_PER_MPI_LIMB 32
#define A_LIMB_1 ((mpi_limb_t)1)

#define S_LIMBS   1   /* scalar: one 32-bit limb */
#define FE_LIMBS  2   /* each point coordinate */
#define MAX_LIMBS 2

#define GCRYMPI_FLAG_SECURE 1

struct gcry_mpi
{
  int alloced;
  int nlimbs;
  int sign;
  unsigned int flags;
  mpi_limb_t d[MAX_LIMBS];
};
typedef struct gcry_mpi *gcry_mpi_t;

struct gcry_mpi_point
{
  struct gcry_mpi x;
  struct gcry_mpi y;
  struct gcry_mpi z;
};
typedef struct gcry_mpi_point mpi_point_struct;
typedef mpi_point_struct *mpi_point_t;

#define mpi_is_opaque(a)      ((a) && ((a)->flags&4))
#define mpi_is_secure(a)      ((a) && ((a)->flags&1))

/* gcry_mpi.c */
void         _gcry_mpi_normalize (gcry_mpi_t a);
unsigned int _gcry_mpi_get_nbits (gcry_mpi_t a);
int          _gcry_mpi_test_bit (gcry_mpi_t a, unsigned int n);
void         _gcry_mpi_set_ui (gcry_mpi_t w, unsigned long u);
void         _gcry_mpi_swap_cond (gcry_mpi_t a, gcry_mpi_t b, unsigned long swap);
void         log_bug (const char *msg);

#define mpi_get_nbits(a)        _gcry_mpi_get_nbits ((a))
#define mpi_test_bit(a,b)       _gcry_mpi_test_bit ((a),(b))
#define mpi_set_ui(w,u)         _gcry_mpi_set_ui ((w),(u))
#define mpi_swap_cond(a,b,sw)   _gcry_mpi_swap_cond ((a),(b),(sw))

/* gcry_ec.c */
void ec_mul_point_163 (mpi_point_t result, gcry_mpi_t scalar, mpi_point_t point);
void ec_mul_point_182 (mpi_point_t result, gcry_mpi_t scalar, mpi_point_t point);

#endif /* GCRY_TOY_H */
