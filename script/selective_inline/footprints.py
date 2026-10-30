"""Lengths of write footprints, where the body does not give them.

The roots of a procedure's writes are inferred from its body (`demand.Footprints`).
A frame clause also needs the extent of each written buffer.  Constant-offset
writes through a parameter (struct fields) give it directly.  For buffers the
extent comes from one of the rules below, keyed by the procedure name with
SMACK's `.N` duplicate suffix stripped and the C index of the pointer argument.

Templates use `{pK}` for the K-th C parameter (resolved to the value or the
twin copy as needed), `{R}` for the region of the pointer cell (deref roots),
and `O(X)` for "X at procedure entry" (becomes `old(X)` in a postcondition and
the snapshot variable in a loop invariant).
"""

# mbedtls_mpi { int s; size_t n; mbedtls_mpi_uint *p; } : n at +8, p at +16
MPI_N_OFF, MPI_P_OFF = 8, 16

# buffer at argument K whose length in bytes is the template
ARG_LEN = {
    # Mbed TLS bignum core: (X, X_limbs, ...) or (X, ..., limbs)
    ("mbedtls_mpi_core_mla", 0): "$mul.ref(8, {p1})",
    ("mbedtls_mpi_core_montmul", 0): "$mul.ref(8, {p5})",
    ("mbedtls_mpi_core_montmul", 7): "$mul.ref(8, $add.ref($mul.ref(2, {p5}), 1))",
    ("mbedtls_mpi_core_add", 0): "$mul.ref(8, {p3})",
    ("mbedtls_mpi_core_add_if", 0): "$mul.ref(8, {p2})",
    ("mbedtls_mpi_core_sub", 0): "$mul.ref(8, {p3})",
    ("mbedtls_mpi_core_sub_int", 0): "$mul.ref(8, {p3})",
    ("mbedtls_mpi_core_fill_random", 0): "$mul.ref(8, {p1})",
    ("mbedtls_mpi_core_read_be", 0): "$mul.ref(8, {p1})",
    ("mbedtls_mpi_core_read_le", 0): "$mul.ref(8, {p1})",
    ("mbedtls_mpi_core_write_be", 2): "{p3}",
    ("mbedtls_mpi_core_bigendian_to_host", 0): "$mul.ref(8, {p1})",
    ("mbedtls_mpi_core_cond_assign", 0): "$mul.ref(8, {p2})",
    ("mbedtls_mpi_core_cond_swap", 0): "$mul.ref(8, {p2})",
    ("mbedtls_mpi_core_cond_swap", 1): "$mul.ref(8, {p2})",
    ("mbedtls_mpi_core_shift_r", 0): "$mul.ref(8, {p1})",
    ("mbedtls_mpi_core_shift_l", 0): "$mul.ref(8, {p1})",
    ("mbedtls_mpi_zeroize", 0): "$mul.ref(8, {p1})",
    ("mbedtls_platform_zeroize", 0): "{p1}",
    ("mbedtls_zeroize_and_free", 0): "{p1}",
}

# the buffer whose pointer sits at offset OFF of argument K (deref roots):
# (library, OFF) -> length template; `{pK}` is the argument, `{R}` the region
# of the pointer cell
DEREF_LEN = {
    ("mbedtls", MPI_P_OFF): "$mul.ref(8, $load.i64(O({R}), $add.ref({pK}, %d)))" % MPI_N_OFF,
}


def library_of(path):
    p = path.replace("\\", "/")
    if "/Mbed-tls/" in p or "mbedtls" in p.lower():
        return "mbedtls"
    if "/BearSSL/" in p:
        return "bearssl"
    return "unknown"


def strip_dup(name):
    """`br_i15_zero.10` -> `br_i15_zero` (SMACK's duplicate suffix)."""
    import re
    return re.sub(r"\.\d+$", "", name)
