#ifndef MACROS_I
#define MACROS_I
// 2
.macro addSub1 c0, c1
    add.w \c0, \c1
    sub.w \c1, \c0, \c1, lsl #1
.endm

// 3
.macro addSub2 c0, c1, c2, c3
    add \c0, \c1
    add \c2, \c3
    sub.w \c1, \c0, \c1, lsl #1
    sub.w \c3, \c2, \c3, lsl #1
.endm

// 4
// a, b = a + b*omega, a - b*omega (mod q)
// c = round(omega * 2^32 / q) is stored; omega = round(c * q / 2^32) via smmulr
.macro ct_butterfly a, b, omega, c, Q, tmp
    smmulr \tmp, \b, \c
    mls \b, \b, \omega, \a
    mla \b, \tmp, \Q, \b
    rsb \a, \b, \a, lsl #1
.endm

// 10
.macro _2_layer_CT_noreduce c0, c1, c2, c3, omega1, omega2, omega3, tmp
    mul \tmp, \c1, \omega2
    mla \tmp, \c3, \omega3, \tmp
    mul \c1, \c1, \omega3
    mla \c3, \c3, \omega2, \c1
    mls \c2, \c2, \omega1, \c0
    rsb \c0, \c2, \c0, lsl #1
    add.w \c0, \c0, \tmp
    sub.w \c1, \c0, \tmp, lsl #1
    add.w \c2, \c2, \c3
    sub.w \c3, \c2, \c3, lsl #1
.endm

.macro _2_layer_CT_32 c0, c1, c2, c3, zeta1, omega1, zeta2, omega2, zeta3, omega3, Q, tmp
    // c and omega of the three twiddles are already in registers
    ct_butterfly \c0, \c2, \omega1, \zeta1, \Q, \tmp
    ct_butterfly \c1, \c3, \omega1, \zeta1, \Q, \tmp
    ct_butterfly \c0, \c1, \omega2, \zeta2, \Q, \tmp
    ct_butterfly \c2, \c3, \omega3, \zeta3, \Q, \tmp
.endm

// 8
// layer 8 butterfly (a, b) fused with the final scaling of both outputs (Montgomery)
.macro _2_layer_inv_norm_32 a, b, out, ptr, k0, k1, k2, k3, Qprime, Q, tmp
    ldm \ptr!, {\k0, \k1, \k2, \k3}
    smull \tmp, \out, \a, \k0
    smlal \tmp, \out, \b, \k1
    mul \k0, \tmp, \Qprime
    smlal \tmp, \out, \k0, \Q
    smull \tmp, \a, \a, \k2
    smlal \tmp, \a, \b, \k3
    mul \k0, \tmp, \Qprime
    smlal \tmp, \a, \k0, \Q
.endm

// 8
// same as _2_layer_inv_norm_32; the ldm also loads c of the next layer-7 twiddle into next
.macro _2_layer_inv_norm_next_32 a, b, out, ptr, k0, next, k1, k2, k3, Qprime, Q, tmp
    ldm \ptr!, {\k0, \next, \k1, \k2, \k3}
    smull \tmp, \out, \a, \k0
    smlal \tmp, \out, \b, \k1
    mul \k0, \tmp, \Qprime
    smlal \tmp, \out, \k0, \Q
    smull \tmp, \a, \a, \k2
    smlal \tmp, \a, \b, \k3
    mul \k0, \tmp, \Qprime
    smlal \tmp, \a, \k0, \Q
.endm

// xi0 is a GP register (kept across blocks); xi1..xi6 are FP registers
.macro _3_layer_CT_32 c0, c1, c2, c3, c4, c5, c6, c7, xi0, xi1, xi2, xi3, xi4, xi5, xi6, twiddle, omega, Q, tmp
    smmulr \omega, \xi0, \Q
    ct_butterfly \c0, \c4, \omega, \xi0, \Q, \tmp
    ct_butterfly \c1, \c5, \omega, \xi0, \Q, \tmp
    ct_butterfly \c2, \c6, \omega, \xi0, \Q, \tmp
    ct_butterfly \c3, \c7, \omega, \xi0, \Q, \tmp

    vmov.w \twiddle, \xi1
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c0, \c2, \omega, \twiddle, \Q, \tmp
    ct_butterfly \c1, \c3, \omega, \twiddle, \Q, \tmp
    vmov.w \twiddle, \xi2
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c4, \c6, \omega, \twiddle, \Q, \tmp
    ct_butterfly \c5, \c7, \omega, \twiddle, \Q, \tmp

    vmov.w \twiddle, \xi3
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c0, \c1, \omega, \twiddle, \Q, \tmp
    vmov.w \twiddle, \xi4
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c2, \c3, \omega, \twiddle, \Q, \tmp
    vmov.w \twiddle, \xi5
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c4, \c5, \omega, \twiddle, \Q, \tmp
    vmov.w \twiddle, \xi6
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c6, \c7, \omega, \twiddle, \Q, \tmp
.endm

// xi0 is in zeta (loaded by the previous block); xi1..xi6 and xi0 of the next block are loaded from [ptr_twiddle]
.macro _3_layer678_CT_32 c0, c1, c2, c3, c4, c5, c6, c7, zeta, omega, Q, tmp, ptr_poly, ptr_twiddle
    ldm \ptr_poly!, {\c0, \c1, \c2, \c3, \c4, \c5, \c6, \c7}
    smmulr \omega, \zeta, \Q
    ct_butterfly \c0, \c4, \omega, \zeta, \Q, \tmp
    ct_butterfly \c1, \c5, \omega, \zeta, \Q, \tmp
    ct_butterfly \c2, \c6, \omega, \zeta, \Q, \tmp
    ct_butterfly \c3, \c7, \omega, \zeta, \Q, \tmp

    ldr.w \zeta, [\ptr_twiddle], #4
    smmulr \omega, \zeta, \Q
    ct_butterfly \c0, \c2, \omega, \zeta, \Q, \tmp
    ct_butterfly \c1, \c3, \omega, \zeta, \Q, \tmp

    ldm \ptr_twiddle!, {\zeta, \tmp}
    smmulr \omega, \zeta, \Q
    ct_butterfly \c0, \c1, \omega, \zeta, \Q, \zeta
    smmulr \omega, \tmp, \Q
    ct_butterfly \c2, \c3, \omega, \tmp, \Q, \tmp

    str.w \c0, [\ptr_poly, #-32]
    str.w \c1, [\ptr_poly, #-28]
    str.w \c2, [\ptr_poly, #-24]
    str.w \c3, [\ptr_poly, #-20]

    ldm \ptr_twiddle!, {\zeta, \c0, \c1, \c2}
    smmulr \omega, \c0, \Q
    ct_butterfly \c4, \c6, \omega, \c0, \Q, \tmp
    ct_butterfly \c5, \c7, \omega, \c0, \Q, \tmp
    smmulr \omega, \c1, \Q
    ct_butterfly \c4, \c5, \omega, \c1, \Q, \c1
    smmulr \omega, \c2, \Q
    ct_butterfly \c6, \c7, \omega, \c2, \Q, \c2

    str.w \c4, [\ptr_poly, #-16]
    str.w \c5, [\ptr_poly, #-12]
    str.w \c6, [\ptr_poly, #-8]
    str.w \c7, [\ptr_poly, #-4]
.endm

// xi0 is a GP register (kept across the blocks of a group); xi1..xi6 are FP registers
.macro _3_layer_inv_CT_32 c0, c1, c2, c3, c4, c5, c6, c7, xi0, xi1, xi2, xi3, xi4, xi5, xi6, twiddle, omega, Q, tmp
    smmulr \omega, \xi0, \Q
    ct_butterfly \c0, \c1, \omega, \xi0, \Q, \tmp
    ct_butterfly \c2, \c3, \omega, \xi0, \Q, \tmp
    ct_butterfly \c4, \c5, \omega, \xi0, \Q, \tmp
    ct_butterfly \c6, \c7, \omega, \xi0, \Q, \tmp

    vmov.w \twiddle, \xi1
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c0, \c2, \omega, \twiddle, \Q, \tmp
    ct_butterfly \c4, \c6, \omega, \twiddle, \Q, \tmp
    vmov.w \twiddle, \xi2
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c1, \c3, \omega, \twiddle, \Q, \tmp
    ct_butterfly \c5, \c7, \omega, \twiddle, \Q, \tmp

    vmov.w \twiddle, \xi3
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c0, \c4, \omega, \twiddle, \Q, \tmp
    vmov.w \twiddle, \xi4
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c1, \c5, \omega, \twiddle, \Q, \tmp
    vmov.w \twiddle, \xi5
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c2, \c6, \omega, \twiddle, \Q, \tmp
    vmov.w \twiddle, \xi6
    smmulr \omega, \twiddle, \Q
    ct_butterfly \c3, \c7, \omega, \twiddle, \Q, \tmp
.endm

/************************************************************
* Name:         _3_layer_inv_butterfly_light_fast_first
*
* Description:  upper half of 3-layer inverse butterfly
*               defined over X^8 - 1
*
* Input:        (c4, c1, c6, c3) = coefficients on the upper half;
*               (xi0, xi1, xi2, xi3, xi4, xi5, xi6) =
*               (  1,  1,  w_4,   1, w_8, w_4, w_8^3) in
*               Montgomery domain
*
* Symbols:      R = 2^32
*
* Constants:    Qprime = -MOD^{-1} mod^{+-} R, Q = MOD
*
* Output:
*               c4 =  c4 + c1        + (c6 + c3)
*               c5 = (c4 - c1) w_4   + (c6 + c3) w_8^3
*               c6 =  c4 + c1        - (c6 + c3)
*               c7 = (c4 - c1) w_8^3 + (c6 + c3) w_4
************************************************************/
// 15
.macro _3_layer_inv_butterfly_light_fast_first c0, c1, c2, c3, c4, c5, c6, c7, xi0, xi1, xi2, xi3, xi4, xi5, xi6, twiddle, Qprime, Q, tmp, tmp2
    addSub2 \c4, \c1, \c6, \c3
    addSub1 \c4, \c6

    vmov.w \tmp, \xi4
    vmov.w \tmp2, \xi6

    smull.w \c0, \c5, \c1, \tmp
    smlal.w \c0, \c5, \c3, \tmp2
    mul.w \twiddle, \c0, \Qprime
    smlal.w \c0, \c5, \twiddle, \Q

    smull.w \c2, \c7, \c1, \tmp2
    smlal.w \c2, \c7, \c3, \tmp
    mul.w \twiddle, \c2, \Qprime
    smlal.w \c2, \c7, \twiddle, \Q
.endm

/************************************************************
* Name:         _3_layer_inv_butterfly_light_fast_second
*
* Description:  lower half of 3-layer inverse butterfly
*               defined over X^8 - 1, and the 2nd
*               layer of butterflies
*
* Input:
*               (c4, c5, c6, c7) = results of the upper half;
*               (c0, c1, c2, c3) = coefficients on the lower half;
*               (xi0, xi1, xi2, xi3, xi4, xi5, xi6) =
*               (  1,  1,  w_4,   1, w_8, w_4, w_8^3);
*               only xi2 is used, stored as round(w_4 * R / MOD)
*
* Symbols:      R = 2^32
*
* Constants:    Q = MOD
*
* Output:       (normal order)
*               c0 =   c0 + c1     + (c2 + c3)         + (  c4 + c5     + (c6 + c7)       )
*               c1 =  (c0 - c1) w3 + (c2 - c3)  w4     + ( (c4 - c5) w5 + (c6 - c7) w6    )
*               c2 = ( c0 + c1     - (c2 + c3)) w1     + (( c4 + c5     - (c6 + c7)   ) w2)
*               c3 = ((c0 - c1) w3 - (c2 - c3)  w4) w1 + (((c4 - c5) w5 - (c6 - c7) w6) w2)
*               c4 =   c0 + c1     - (c2 + c3)         - (  c4 + c5     + (c6 + c7)       ) w0
*               c5 =  (c0 - c1) w3 + (c2 - c3)  w4     - ( (c4 - c5) w5 + (c6 - c7) w6    ) w0
*               c6 = ( c0 + c1     - (c2 + c3)) w1     - (( c4 + c5     - (c6 + c7)   ) w2) w0
*               c7 = ((c0 - c1) w3 - (c2 - c3)  w4) w1 - (((c4 - c5) w5 - (c6 - c7) w6) w2) w0
************************************************************/
.macro _3_layer_inv_butterfly_light_fast_second c0, c1, c2, c3, c4, c5, c6, c7, xi0, xi1, xi2, xi3, xi4, xi5, xi6, twiddle, omega, Q, tmp
    addSub2 \c0, \c1, \c2, \c3

    vmov.w \twiddle, \xi2
    smmulr \omega, \twiddle, \Q
    addSub1 \c0, \c2
    ct_butterfly \c1, \c3, \omega, \twiddle, \Q, \tmp

    ct_butterfly \c2, \c6, \omega, \twiddle, \Q, \tmp
    addSub1 \c0, \c4
    addSub1 \c1, \c5
    addSub1 \c3, \c7
.endm

#endif /* MACROS_I */
