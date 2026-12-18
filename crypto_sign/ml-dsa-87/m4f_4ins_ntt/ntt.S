// based on code by: Markus Krausz (18.03.18)
// date 23.07.21: Now licensed under CC0 with permission of the authors.

.syntax unified
#include "macros.i"

// This code uses UMULL - which is constant time on the M4, but not on the M3
// Make sure that this code is never used on an M3
smlad r0,r0,r0,r0

// ##############################
// ##########   NTT    ##########
// ##############################

//void pqcrystals_dilithium_ntt(int32_t p[N]);
.global pqcrystals_dilithium_ntt
.type pqcrystals_dilithium_ntt,%function
.align 2
pqcrystals_dilithium_ntt:
  //bind aliases
  ptr_p     .req R0
  ptr_zeta  .req R1
  zeta      .req R1
  omega     .req R2
  omega1    .req R2
  omega2    .req R10
  omega3    .req R1
  q         .req R3
  pol0      .req R4
  pol1      .req R5
  pol2      .req R6
  pol3      .req R7
  pol4      .req R8
  cntr      .req R8
  temp_h    .req R9
  temp_l    .req R10
  zeta0     .req R10
  zeta1     .req R11
  zeta2     .req R12
  zeta3     .req R14
  pol5     .req R11
  pol6     .req R12
  pol7     .req R14
  ptr_twiddle .req R10

  //preserve registers
  push {R4-R11, R14}
  
  //load constants, ptr
  ldr.w q, inv_ntt_asm_smull_q

  //layer 1 - 2: 64 blocks {j, j+64, j+128, j+192}; the 3 twiddles stay in registers
  ldr.w ptr_zeta, =#Omegas_233
  ldmia.w ptr_zeta!, {zeta1, zeta2, zeta3}
  vmov s0, ptr_zeta
  smmulr omega1, zeta1, q
  smmulr omega2, zeta2, q
  smmulr omega3, zeta3, q

  add.w cntr, ptr_p, #64*4 // 64 iterations
  1:
    ldr.w pol0, [ptr_p]
    ldr.w pol1, [ptr_p, #256]
    ldr.w pol2, [ptr_p, #512]
    ldr.w pol3, [ptr_p, #768]

    _2_layer_CT_32 pol0, pol1, pol2, pol3, zeta1, omega1, zeta2, omega2, zeta3, omega3, q, temp_h

    str.w pol1, [ptr_p, #256]
    str.w pol2, [ptr_p, #512]
    str.w pol3, [ptr_p, #768]
    str.w pol0, [ptr_p], #4
    cmp.w cntr, ptr_p
    bne.w 1b

  .Lntt_layer12_end: // pqcrystals_dilithium_layer12_noreduce_ntt continues here
  sub ptr_p, #64*4

  // layer 3 - 5
  .equ distance, 128
  sub.w ptr_p, #4
  add.w temp_l, ptr_p, #4*224+4*8*4 // 4 iterations
  vmov s9, temp_l
  1:
    vmov ptr_zeta, s0
    add.w temp_l, ptr_p, #8*4 // 4 iterations
    vmov s10, temp_l
    vldm ptr_zeta!, {s2-s8}
    vmov s0, ptr_zeta
    vmov zeta0, s2
    2:
      ldr.w pol0, [ptr_p, #4]
      ldr.w pol1, [ptr_p, #4+1*distance/4]
      ldr.w pol2, [ptr_p, #4+2*distance/4]
      ldr.w pol3, [ptr_p, #4+3*distance/4]
      ldr.w pol4, [ptr_p, #4+4*distance/4]
      ldr.w pol5, [ptr_p, #4+5*distance/4]
      ldr.w pol6, [ptr_p, #4+6*distance/4]
      ldr.w pol7, [ptr_p, #4+7*distance/4]

      _3_layer_CT_32 pol0, pol1, pol2, pol3, pol4, pol5, pol6, pol7, zeta0, s3, s4, s5, s6, s7, s8, zeta, omega, q, temp_h

      str.w pol1, [ptr_p, #4+1*distance/4]
      str.w pol2, [ptr_p, #4+2*distance/4]
      str.w pol3, [ptr_p, #4+3*distance/4]
      str.w pol4, [ptr_p, #4+4*distance/4]
      str.w pol5, [ptr_p, #4+5*distance/4]
      str.w pol6, [ptr_p, #4+6*distance/4]
      str.w pol7, [ptr_p, #4+7*distance/4]
      str.w pol0, [ptr_p, #4]

      ldr.w pol0, [ptr_p, #8]
      ldr.w pol1, [ptr_p, #8+1*distance/4]
      ldr.w pol2, [ptr_p, #8+2*distance/4]
      ldr.w pol3, [ptr_p, #8+3*distance/4]
      ldr.w pol4, [ptr_p, #8+4*distance/4]
      ldr.w pol5, [ptr_p, #8+5*distance/4]
      ldr.w pol6, [ptr_p, #8+6*distance/4]
      ldr.w pol7, [ptr_p, #8+7*distance/4]

      _3_layer_CT_32 pol0, pol1, pol2, pol3, pol4, pol5, pol6, pol7, zeta0, s3, s4, s5, s6, s7, s8, zeta, omega, q, temp_h

      str.w pol1, [ptr_p, #8+1*distance/4]
      str.w pol2, [ptr_p, #8+2*distance/4]
      str.w pol3, [ptr_p, #8+3*distance/4]
      str.w pol4, [ptr_p, #8+4*distance/4]
      str.w pol5, [ptr_p, #8+5*distance/4]
      str.w pol6, [ptr_p, #8+6*distance/4]
      str.w pol7, [ptr_p, #8+7*distance/4]
      str.w pol0, [ptr_p, #8]!
      vmov temp_h, s10
      cmp.w ptr_p, temp_h
      bne 2b

    add.w ptr_p, #224
    vmov temp_l, s9
    cmp.w ptr_p, temp_l
    bne 1b

  vmov ptr_twiddle, s0
  sub ptr_p, #4*8*4+224*4-4

  // layer 6 - 8: each _3_layer678_CT_32 deals with 8 coefficients and also loads and stores them
  ldr.w zeta, [ptr_twiddle], #4
  1:
    _3_layer678_CT_32 pol0, pol1, pol2, pol3, pol4, pol5, pol6, pol7, zeta, omega, q, temp_h, ptr_p, ptr_twiddle
    _3_layer678_CT_32 pol0, pol1, pol2, pol3, pol4, pol5, pol6, pol7, zeta, omega, q, temp_h, ptr_p, ptr_twiddle
    cmp.w zeta, #0
    bne.w 1b

    //restore registers
    pop {R4-R11, PC}

    //unbind aliases
    .unreq ptr_p
    .unreq ptr_zeta
    .unreq omega
    .unreq omega1
    .unreq omega2
    .unreq omega3
    .unreq q
    .unreq cntr
    .unreq pol0
    .unreq pol1
    .unreq pol2
    .unreq pol3
    .unreq temp_h
    .unreq temp_l
    .unreq ptr_twiddle
    .unreq zeta0
    .unreq zeta1
    .unreq zeta2
    .unreq zeta3

// ##############################
// ## NTT, layer 1-2 no reduce ##
// ##############################

//void pqcrystals_dilithium_layer12_noreduce_ntt(int32_t p[N]);
.global pqcrystals_dilithium_layer12_noreduce_ntt
.type pqcrystals_dilithium_layer12_noreduce_ntt,%function
.align 2
pqcrystals_dilithium_layer12_noreduce_ntt:
  //bind aliases (same registers as pqcrystals_dilithium_ntt)
  ptr_p     .req R0
  ptr_zeta  .req R1
  omega1    .req R2
  omega2    .req R10
  omega3    .req R1
  q         .req R3
  pol0      .req R4
  pol1      .req R5
  pol2      .req R6
  pol3      .req R7
  cntr      .req R8
  temp_h    .req R9
  zeta1     .req R11
  zeta2     .req R12
  zeta3     .req R14

  //preserve registers (restored by the pop of pqcrystals_dilithium_ntt)
  push {R4-R11, R14}

  //load constants, ptr
  ldr.w q, inv_ntt_asm_smull_q

  //layer 1 - 2: without reduction
  ldr.w ptr_zeta, =#Omegas_233
  ldmia.w ptr_zeta!, {zeta1, zeta2, zeta3}
  vmov s0, ptr_zeta
  smmulr omega1, zeta1, q
  smmulr omega2, zeta2, q
  smmulr omega3, zeta3, q

  add.w cntr, ptr_p, #64*4 // 64 iterations
  1:
    ldr.w pol0, [ptr_p]
    ldr.w pol1, [ptr_p, #256]
    ldr.w pol2, [ptr_p, #512]
    ldr.w pol3, [ptr_p, #768]

    _2_layer_CT_noreduce pol0, pol1, pol2, pol3, omega1, omega2, omega3, temp_h

    str.w pol1, [ptr_p, #256]
    str.w pol2, [ptr_p, #512]
    str.w pol3, [ptr_p, #768]
    str.w pol0, [ptr_p], #4
    cmp.w cntr, ptr_p
    bne.w 1b

  b.w .Lntt_layer12_end

    //unbind aliases
    .unreq ptr_p
    .unreq ptr_zeta
    .unreq omega1
    .unreq omega2
    .unreq omega3
    .unreq q
    .unreq pol0
    .unreq pol1
    .unreq pol2
    .unreq pol3
    .unreq cntr
    .unreq temp_h
    .unreq zeta1
    .unreq zeta2
    .unreq zeta3

.ltorg
// ##############################
// ##########  NTT^-1  ##########
// ##############################

//void pqcrystals_dilithium_invntt_tomont(int32_t p[N]);
.global pqcrystals_dilithium_invntt_tomont
.type pqcrystals_dilithium_invntt_tomont,%function
.align 2
pqcrystals_dilithium_invntt_tomont:
  //bind aliases
  ptr_p     .req R0
  ptr_zeta  .req R1
  zeta      .req R1
  qinv      .req R2
  zeta0     .req R2
  q         .req R3
  pol0      .req R4
  pol1      .req R5
  pol2      .req R6
  pol3      .req R7
  pol4      .req R8
  k0        .req R8
  temp_h    .req R9
  temp_l    .req R10
  zeta_l7   .req R10
  omega_l7  .req R11
  k1        .req R11
  k2        .req R12
  k3        .req R14
  pol5     .req R11
  pol6     .req R12
  pol7     .req R14

  //preserve registers
  push {R4-R11, R14}
    
  //load constants, ptr
  ldr.w qinv, inv_ntt_asm_smull_qinv  //-qinv_signed
  ldr.w q, inv_ntt_asm_smull_q

  //layer 1 - 3
  .equ distance, 16
  .equ strincr, 32

  ldr.w ptr_zeta, =#Omegas_332inv
  vldm ptr_zeta!, {s2-s8} 
  vmov s0, ptr_zeta
  
  add.w temp_l, ptr_p, #32*strincr // 32 iterations
  vmov s9, temp_l
  1:
    ldr.w pol4, [ptr_p, #4*distance/4]
    ldr.w pol1, [ptr_p, #5*distance/4]
    ldr.w pol6, [ptr_p, #6*distance/4]
    ldr.w pol3, [ptr_p, #7*distance/4]
    _3_layer_inv_butterfly_light_fast_first pol0, pol1, pol2, pol3, pol4, pol5, pol6, pol7, s2, s3, s4, s5, s6, s7, s8, zeta, qinv, q, temp_h, temp_l
    
    ldm ptr_p, {pol0, pol1, pol2, pol3}
    _3_layer_inv_butterfly_light_fast_second pol0, pol1, pol2, pol3, pol4, pol5, pol6, pol7, s2, s3, s4, s5, s6, s7, s8, zeta, temp_l, q, temp_h
    
    str.w pol1, [ptr_p, #1*distance/4]
    str.w pol2, [ptr_p, #2*distance/4]
    str.w pol3, [ptr_p, #3*distance/4]
    str.w pol4, [ptr_p, #4*distance/4]
    str.w pol5, [ptr_p, #5*distance/4]
    str.w pol6, [ptr_p, #6*distance/4]
    str.w pol7, [ptr_p, #7*distance/4]
    str.w pol0, [ptr_p], #strincr
    vmov temp_l, s9
    cmp.w ptr_p, temp_l
  bne.w 1b
  
  sub ptr_p, #32*strincr

  // layer 4 - 6  
  .equ distance, 128
  .equ strincr, 256
  
  // iteration 0
  vmov ptr_zeta, s0
  add.w temp_l, ptr_p, #4*256 // 4 iterations
  vmov s10, temp_l
  vldm ptr_zeta!, {s2-s8}
  vmov s0, ptr_zeta

  2:
    // ptr_p is updated by the last ldr and the last str
    ldr.w pol4, [ptr_p, #4*distance/4]
    ldr.w pol1, [ptr_p, #5*distance/4]
    ldr.w pol6, [ptr_p, #6*distance/4]
    ldr.w pol3, [ptr_p, #7*distance/4]!
    _3_layer_inv_butterfly_light_fast_first pol0, pol1, pol2, pol3, pol4, pol5, pol6, pol7, s2, s3, s4, s5, s6, s7, s8, zeta, qinv, q, temp_h, temp_l
    
    ldr.w pol0, [ptr_p, #-7*distance/4]
    ldr.w pol1, [ptr_p, #-6*distance/4]
    ldr.w pol2, [ptr_p, #-5*distance/4]
    ldr.w pol3, [ptr_p, #-4*distance/4]
    _3_layer_inv_butterfly_light_fast_second pol0, pol1, pol2, pol3, pol4, pol5, pol6, pol7, s2, s3, s4, s5, s6, s7, s8, zeta, temp_l, q, temp_h

    str.w pol0, [ptr_p, #-7*distance/4]
    str.w pol1, [ptr_p, #-6*distance/4]
    str.w pol2, [ptr_p, #-5*distance/4]
    str.w pol3, [ptr_p, #-4*distance/4]
    str.w pol4, [ptr_p, #-3*distance/4]
    str.w pol5, [ptr_p, #-2*distance/4]
    str.w pol6, [ptr_p, #-1*distance/4]
    str.w pol7, [ptr_p], #strincr-7*distance/4

    vmov temp_l, s10
    cmp.w temp_l, ptr_p
  bne.w 2b

  sub.w ptr_p, #4*256-4

  // iteration 1-7
  add.w temp_l, ptr_p, #7*4 // 7 iterations
  vmov s9, temp_l
  1:
    vmov ptr_zeta, s0
    add.w temp_l, ptr_p, #4*strincr // 4 iterations
    vmov s10, temp_l
    vldm ptr_zeta!, {s2-s8}
    vmov s0, ptr_zeta
    vmov zeta0, s2 // xi0 is shared by the 4 blocks; qinv is reloaded after layer 4-6
    2:     
	    // ptr_p is updated by the last ldr and the last str
	    ldr.w pol0, [ptr_p]
	    ldr.w pol1, [ptr_p, #1*distance/4]
	    ldr.w pol2, [ptr_p, #2*distance/4]
	    ldr.w pol3, [ptr_p, #3*distance/4]
	    ldr.w pol4, [ptr_p, #4*distance/4]
	    ldr.w pol5, [ptr_p, #5*distance/4]
	    ldr.w pol6, [ptr_p, #6*distance/4]
	    ldr.w pol7, [ptr_p, #7*distance/4]!

	    _3_layer_inv_CT_32 pol0, pol1, pol2, pol3, pol4, pol5, pol6, pol7, zeta0, s3, s4, s5, s6, s7, s8, zeta, temp_l, q, temp_h

	    str.w pol0, [ptr_p, #-7*distance/4]
	    str.w pol1, [ptr_p, #-6*distance/4]
	    str.w pol2, [ptr_p, #-5*distance/4]
	    str.w pol3, [ptr_p, #-4*distance/4]
	    str.w pol4, [ptr_p, #-3*distance/4]
	    str.w pol5, [ptr_p, #-2*distance/4]
	    str.w pol6, [ptr_p, #-1*distance/4]
	    str.w pol7, [ptr_p], #strincr-7*distance/4

      vmov temp_l, s10
      cmp.w ptr_p, temp_l
    bne 2b
    sub.w ptr_p, #4*strincr-4

    vmov temp_l, s9
    cmp.w temp_l, ptr_p
  bne 1b
  
  sub ptr_p, #8*4
  vmov ptr_zeta, s0
  ldr.w qinv, inv_ntt_asm_smull_qinv
  
  //layer 7 and 8
  ldr.w zeta_l7, [ptr_zeta], #4
  1:
    ldr.w pol0, [ptr_p]
    ldr.w pol1, [ptr_p, #256]
    ldr.w pol2, [ptr_p, #512]
    ldr.w pol3, [ptr_p, #768]

    // layer 7
    smmulr omega_l7, zeta_l7, q
    ct_butterfly pol0, pol1, omega_l7, zeta_l7, q, temp_h
    ct_butterfly pol2, pol3, omega_l7, zeta_l7, q, temp_h

    // layer 8 fused with the final scaling
    _2_layer_inv_norm_32 pol0, pol2, temp_l, ptr_zeta, k0, k1, k2, k3, qinv, q, temp_h
    str.w temp_l, [ptr_p, #512]
    _2_layer_inv_norm_next_32 pol1, pol3, pol2, ptr_zeta, k0, zeta_l7, k1, k2, k3, qinv, q, temp_h
    str.w pol2, [ptr_p, #256]
    str.w pol1, [ptr_p, #768]
    str.w pol0, [ptr_p], #4

    cmp.w zeta_l7, #0
    bne.w 1b

    //restore registers
    pop {R4-R11, PC}

    //unbind aliases
    .unreq ptr_p
    .unreq ptr_zeta
    .unreq qinv
    .unreq zeta0
    .unreq q
    .unreq k0
    .unreq pol0
    .unreq pol1
    .unreq pol2
    .unreq pol3
    .unreq temp_h
    .unreq temp_l
    .unreq zeta_l7
    .unreq omega_l7
    .unreq k1
    .unreq k2
    .unreq k3

.align 2
inv_ntt_asm_smull_qinv:
.word 0xfc7fdfff
.align 2
inv_ntt_asm_smull_q:
.word 8380417

.section .rodata

.type Omegas_233, %object
// Omega = round(omega * 2^32 / q), omega in (-q/2, q/2)
// layer 1-2: 3 values; layer 3-5: 7 values per group
// layer 6-8: 7 values per block in the order _3_layer678_CT_32 loads them (0 at the end)
.align 2
Omegas_233:
.word -1830765815, 1929875198, 1927777021, -1640767044, -308362795, 1815525077, -1727305304, -2082316400, 1364982364, -858240904, -1477910808, 1374673747, 1091570561, -1806278032, -222489248, 346752664, -684667771, -1612161320, 1929495947, -515185417, -1654287830, 878576921, 1257667337, 748618600, -1640734244, 285697463, -625853735, -329347125, -1837364258, 1443016191, 1170414139, 1846138265, 1574918427, 898413, -991903578, 1631226336, 654783359, -1363007700, -746144248, -1350681039, 1363460238, -912367099, 1404529459, 1974159335, -30313375, 1420958686, 2143979939, 605900043, 44694137, -1838055109, -1651689966, 326425360, -2032221021, -1599739335, -2027833504, -1176904444, -1594295555, -140455867, -1683520342, -1904936414, 1285853323, -14253662, 421552614, 1076973524, 1039411342, 517299994, -1257750362, 993005454, -1014493059, 818371958, 1898723372, -1955560694, -2027935492, -1926727420, 1440787840, -863641633, -1747917558, 594436433, -1529189038, 1372618620, -1931587462, -568627424, -1819892093, 325927722, 202001019, 2131021878, -128353682, -1258381762, 783134478, -2124962073, -908452108, 475984260, 247357819, 1123881663, -885133339, 588790216, 1223601433, -1851023419, 561427818, -1518161567, -137583815, -1629985060, -289871779, 1920467227, 1176751719, -1797021249, 86965173, 635454918, -1967222129, 1262003603, 1637785316, 1354528380, 1061813248, -1708872713, 642772911, -6363718, -2135294594, 1536588520, 72690498, -2059733581, -1787797779, -45766801, 1287922800, 1018755525, -694382729, 314284737, 1661512036, -1638590967, -671509323, -1136965286, 889861155, -235104446, -985022747, 1104976547, 120646188, 2070602178, -1779436847, -1665705315, 1045062172, -963438279, 1750224323, 1669960606, -419615363, -1116720494, -1321868265, -831969619, 1078959975, 901666090, 916321552, -1216882040, -1042326957, -1225434135, 300448763, -604552167, -418987550, -1155548552, 270590488, -1405999311, 1784632064, -756955444, 1021949428, -1831915353, -2143745726, 1276805128, -713994583, -666258756, 260312805, -608791570, 1925356481, -1210558298, -371462360, -940195359, -675310538, -1554794072, -173440395, -992097815, 1261461890, 1357098057, 1542497137, 1555941048, -1339088280, 2126092136, -879957084, 318346816, 384158533, -2061661095, 1999506068, 2040058690, 1316619236, -2024403852, -628664287, -827959816, 883155599, 1499481951, 853476187, 1039370342, -1484874664, 1729304568, 596344473, -1726753853, 695180180, 2047270596, -6087993, 1636082790, -1422575624, -702390549, 1547952704, 1375177022, 1723816713, 110126092, 285388938, -1424130038, 279505433, -394851342, -1777179795, 1591599803, -565464272, 1983539117, 1185330464, 260424530, -283780712, -334803717, 440824168, 1758099917, 1495136972, -235321234, 71875110, -776003547, 178766299, -1119856484, 1600929361, 950076368, -168022240, 1208667171, -1123958025, 518252220, -1544891539, -879867909, 1714807468, -1206536194, 1499603926, -201262505, -1957047970, -155290192, 1809756372, 952438995, -985155484, -2036925262, -1934038751, -1146323031, 973777462, -400711272, 0, 894060583, 540420426, -374860238
.size Omegas_233,.-Omegas_233

.type Omegas_332inv, %object
// Omega = round(omega * 2^32 / q) for the 4-instruction butterflies, Montgomery for the light ones
// layer 1-3, layer 4-6: 7 values per group
// layer 7-8: 9 values per iteration in the order _2_layer_inv_norm*_32 load them (0 at the end)
.align 2
Omegas_332inv:
.word 4193792, 4193792, 1830765815, 4193792, 518909, -25847, 2608894, 4193792, 4193792, 1830765815, 4193792, 518909, -25847, 2608894, 1640734244, 625853735, -285697463, -1170414139, 1837364258, -1443016191, 329347125, -1927777021, 1640734244, 1612161320, 625853735, 515185417, -285697463, -1929495947, 1477910808, -1091570561, -1374673747, 684667771, 222489248, -346752664, 1806278032, 1830765815, -1927777021, -1929875198, 1640734244, 1477910808, 1612161320, 1640767044, 1612161320, 515185417, -1929495947, -748618600, -878576921, -1257667337, 1654287830, -1929875198, 1477910808, 1640767044, -1091570561, -1815525077, -1374673747, 308362795, 1640767044, -1815525077, 308362795, 858240904, 2082316400, -1364982364, 1727305304, 513, 3975713, -3975713, 41978, 41978, 3024400, -952438995, -1225192, -1225192, 3024400, 485110, -1859141, -1711436, -3658785, 3835778, -1170414139, -1607594, -3954267, 3512212, -908040, -1775852, -2831100, 1658328, -2698859, -1104976547, -2460465, -2292170, -1403403, 1859141, 4109898, -3658785, 3990128, 3512212, 625853735, 4092021, -1607594, -2137097, -1045894, 1908953, 715005, 1836700, 1483994, 2024403852, 729864, -980943, 2945615, 3933849, -2780552, -955715, 3355482, 3677139, 684667771, -3623330, 2719610, -1783485, 1775852, -2453526, 1658328, -214686, -1403403, -594436433, -2201920, -2460465, -1182619, 4179270, -2722529, 1067023, 1596950, 3847594, 1640734244, -554462, 1652689, 633578, 2507426, 661807, -2953811, -1829156, -284642, -1983539117, 1144558, -324139, -3707725, -4109898, 2414897, 3990128, 758741, -2137097, -748618600, -1613811, 4092021, 3917553, 3487504, -3988525, 1541634, -1821861, 3493410, 1797021249, 2048419, 2497815, 1920615, -2608226, -3589694, 1654972, -1342633, 1326223, -1091570561, -1929116, -2752209, -1115066, -1908953, 2718155, 1836700, 2977353, 2945615, 1831915353, -1544829, 729864, 2612035, -3471815, -2920588, 2080615, -993399, 1555380, 858240904, 252737, -1978758, -2220524, -3095038, 3367121, -892788, -3745105, -553664, 1838055109, 2734884, 658596, -1942293, 2780552, 1617107, 3355482, 3478676, -1783485, -1927777021, 2551364, -3623330, -2457992, -2847660, -2197148, -442683, 2062597, 2523147, -950076368, -1127864, -3683140, 4064335, 1877157, -2630979, 774207, 1219592, -3168108, 1837364258, -2134676, 3406477, -3853560, 2453526, -2538711, -214686, 1290746, -1182619, 2059733581, -1442830, -2201920, 3208584, 1459487, 79, 3614022, -2728561, 2136260, 515185417, 3844932, -2233803, -4168358, 4136064, -3850522, 394072, -2361217, -3933227, 992097815, 2337144, 156486, -1864453, 2722529, 2374824, 1596950, -3030761, 633578, 222489248, 1836319, -554462, -3082055, 3969463, 2292170, 1004840, -2698859, 191586, -1076973524, 2831100, 1161373, -908040, -3650125, -2719610, 3189243, 3677139, 3561667, 1477910808, 955715, 3490511, 3933849, -661807, 324139, -1829156, -284642, -3707725, -1636082790, 2953811, 1144558, 2507426, 1505516, 2752209, 1543095, 1326223, -2903948, -878576921, -1654972, -1500460, -2608226, -1203856, -658596, -2413330, -553664, 3908886, -475984260, 892788, 3570263, -3095038, -2414897, -3406477, 758741, -3168108, 3917553, -1815525077, -774207, -1613811, 1877157, 2718792, -156486, 990020, -3933227, -719638, -901666090, -394072, 2260310, 4136064, 2616547, -3490511, -783456, 3561667, -2089539, 2082316400, -3189243, 4060031, -3650125, 3988525, -3570263, -1821861, 3908886, 1920615, -1631226336, 2413330, 2048419, -1203856, 2311312, -4060031, -971504, -2089539, 2190617, 1830765815, 783456, -1170082, 2616547, -959585, -3948120, 1261528, -2073537, -2073537, -1714807468, -1261528, 3948120, -959585, 3589694, 1210546, -1342633, 3189673, -1115066, -1443016191, 1699982, -1929116, 3531558, -2306989, 1114140, 3360006, -4065084, 1758630, -1661512036, -1698289, -1841637, -644023, 3531558, -653128, -1699982, -2390327, 3189673, -285697463, 3302554, -1210546, -2749545, -2718155, 2601586, 2977353, -1325638, 2612035, 879957084, 2824548, -1544829, -2207625, 2383976, -632820, 2052582, 1424805, -2737802, -346752664, -3772814, -450259, -3391376, -644023, -3959371, 1698289, -674578, -4065084, -1898723372, -938441, -1114140, 2876837, 2920588, -1604944, -993399, 1387945, -2220524, 1612161320, 34852, 252737, 358956, -1212610, -2310528, 1490985, 592050, -34731, -285388938, -2050674, -3183745, -138487, -2749545, 1010481, -3302554, -23479, -2390327, -1257667337, -712597, 653128, 3729381, -3367121, -987079, -3745105, 2526550, -1942293, -561427818, -260345, 2734884, 2000777, 1786029, -1711436, 1393803, 485110, -2467905, -1374673747, -3835778, -1633410, -3954267, -2207625, 715005, -2824548, -1045894, -1325638, 418987550, -1483994, -2601586, -980943, -1617107, 1067023, 3478676, 4179270, -2457992, -1364982364, -3847594, 2551364, 1652689, -3366475, 1541634, 1593929, 3487504, 318899, -1404529459, -3493410, 3118416, 2497815, -3391376, 2080615, 3772814, -3471815, 1424805, -1929875198, -1555380, 632820, -1978758, 2197148, -442683, 2062597, -2847660, 4064335, -1495136972, -2523147, -1127864, -3683140, -1915773, 3614022, 2525341, 1459487, -896437, 329347125, -2136260, 1792087, -2233803, 2876837, 1004840, 938441, 3969463, -674578, -1061813248, -191586, 3959371, 1161373, 2630979, 1543095, 1219592, 1505516, -3853560, -1929495947, 2903948, -2134676, -1500460, 718593, 990020, -2432637, 2718792, 2746655, -1925356481, 719638, -2353280, 2260310, 358956, -971504, -34852, 2311312, 1387945, 1806278032, -2190617, 1604944, -1170082, 2538711, 3360006, 1290746, -2306989, 3208584, 1594295555, -1758630, -1442830, -1841637, 264382, 2052582, -367371, 2383976, -1308058, 1640767044, 2737802, 2614173, -450259, -138487, 1490985, 2050674, -1212610, 592050, 1484874664, 34731, 2310528, -3183745, -79, 1393803, -2728561, 1786029, -4168358, 1654287830, 2467905, 3844932, -1633410, 879633, 1593929, 500408, -3366475, 743398, -202001019, -318899, -3105206, 3118416, 3729381, 2525341, 712597, -1915773, -23479, 308362795, 896437, -1010481, 1792087, 3850522, -2432637, -2361217, 718593, -1864453, -1750224323, -2746655, 2337144, -2353280, -4032642, -367371, 3842267, 264382, 4181974, 1727305304, 1308058, 3983585, 2614173, 2000777, 500408, 260345, 879633, 2526550, -1846138265, -743398, 987079, -3105206, -2374824, 3842267, -3030761, -4032642, -3082055, 0, -4181974, 1836319, 3983585
.size Omegas_332inv,.-Omegas_332inv
