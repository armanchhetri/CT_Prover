#include "../../ct-verif.h"
#include "gcry_toy.h"

void mul_wrapper(mpi_point_t result, gcry_mpi_t scalar, mpi_point_t point){
	__disjoint_regions((char *)result, sizeof(*result), (char *)scalar, sizeof(*scalar));
	__disjoint_regions((char *)point, sizeof(*point), (char *)scalar, sizeof(*scalar));
	__disjoint_regions((char *)result, sizeof(*result), (char *)point, sizeof(*point));

	public_in(__SMACK_value(result));
	public_in(__SMACK_value(scalar));
	public_in(__SMACK_value(point));

	/* scalar header is public, scalar->d[] stays secret */
	public_in(__SMACK_value(scalar->alloced));
	public_in(__SMACK_value(scalar->nlimbs));
	public_in(__SMACK_value(scalar->sign));
	public_in(__SMACK_value(scalar->flags));
	assume(scalar->alloced == S_LIMBS);
	assume(scalar->nlimbs == S_LIMBS);
	assume(scalar->flags == GCRYMPI_FLAG_SECURE);

	/* EdDSA clamping scaled to 32 bits: bit 31 clear, bit 30 set */
	assume(scalar->d[0] >= 0x40000000u);
	assume(scalar->d[0] <= 0x7fffffffu);

	/* base point is public */
	public_in(__SMACK_values(point->x.d, FE_LIMBS));
	public_in(__SMACK_values(point->y.d, FE_LIMBS));
	public_in(__SMACK_values(point->z.d, FE_LIMBS));

	/* result coordinates: sizes public, limbs overwritten before use */
	public_in(__SMACK_value(result->x.alloced));
	public_in(__SMACK_value(result->y.alloced));
	public_in(__SMACK_value(result->z.alloced));
	assume(result->x.alloced == FE_LIMBS);
	assume(result->y.alloced == FE_LIMBS);
	assume(result->z.alloced == FE_LIMBS);

	ec_mul_point_182(result, scalar, point);
}

struct gcry_mpi getscalar();
mpi_point_struct getpoint();
mpi_point_struct getresult();

void mul_wrapper_t(){
	struct gcry_mpi s = getscalar();
	mpi_point_struct p = getpoint();
	mpi_point_struct r = getresult();
	ec_mul_point_182(&r, &s, &p);
}
