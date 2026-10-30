#include "../../ct-verif.h"
#include "toy.h"
void decrypt_wrapper(unsigned char *x, const toy_key *sk){
	public_in(__SMACK_value(x));
	public_in(__SMACK_values(x, 2));

	public_in(__SMACK_value(sk));
	public_in(__SMACK_value(sk->plen));
	public_in(__SMACK_value(sk->n));
	/* sk->p[] and sk->d stay secret: no annotation */

	toy_rsa_private(x, sk);
}

unsigned char *getx();
toy_key getkey();

void decrypt_wrapper_t(){
	unsigned char *x = getx();
	toy_key k = getkey();
	toy_key *sk = &k;
	toy_rsa_private(x, sk);
}
