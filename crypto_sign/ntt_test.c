/* NTT unit test of m4f_4ins_ntt against the reference implementation (ntt_official.h) */
#include "hal.h"
#include "params.h"
#include "ntt.h"
#include "ntt_official.h"
#include "randombytes.h"
#include <stdint.h>
#include <stdio.h>

#define NTT_TEST_RANDOM 2000 /* random vectors per test */
#define SMALL 4 /* largest ETA (ML-DSA-65); s1 is in [-ETA, ETA], c in [-1, 1] */

static int failures;

/* randombytes of pqm4's testvectors.c */

typedef uint32_t uint32;

static uint32 seed[32] = { 3,1,4,1,5,9,2,6,5,3,5,8,9,7,9,3,2,3,8,4,6,2,6,4,3,3,8,3,2,7,9,5 } ;
static uint32 in[12];
static uint32 out[8];
static int outleft = 0;

#define ROTATE(x,b) (((x) << (b)) | ((x) >> (32 - (b))))
#define MUSH(i,b) x = t[i] += (((x ^ seed[i]) + sum) ^ ROTATE(x,b));

static void surf(void)
{
  uint32 t[12]; uint32 x; uint32 sum = 0;
  int r; int i; int loop;

  for (i = 0;i < 12;++i) t[i] = in[i] ^ seed[12 + i];
  for (i = 0;i < 8;++i) out[i] = seed[24 + i];
  x = t[11];
  for (loop = 0;loop < 2;++loop) {
    for (r = 0;r < 16;++r) {
      sum += 0x9e3779b9;
      MUSH(0,5) MUSH(1,7) MUSH(2,9) MUSH(3,13)
      MUSH(4,5) MUSH(5,7) MUSH(6,9) MUSH(7,13)
      MUSH(8,5) MUSH(9,7) MUSH(10,9) MUSH(11,13)
    }
    for (i = 0;i < 8;++i) out[i] ^= t[i + 4];
  }
}

int randombytes(uint8_t *x, size_t xlen)
{
  while (xlen > 0) {
    if (!outleft) {
      if (!++in[0]) if (!++in[1]) if (!++in[2]) ++in[3];
      surf();
      outleft = 8;
    }
    *x = out[--outleft];
    ++x;
    --xlen;
  }
  return 0;
}

static int32_t modQ(int32_t x)
{
    x %= Q;
    return x < 0 ? x + Q : x;
}

/* f(a) == ref(a) mod Q */
static int check(void (*f)(int32_t[N]), void (*ref)(int32_t[N]), const int32_t a[N])
{
    int32_t x[N], r[N];
    for (unsigned i = 0; i < N; i++)
        x[i] = r[i] = a[i];
    f(x);
    ref(r);
    for (unsigned i = 0; i < N; i++)
        if (modQ(x[i]) != modQ(r[i]))
            return 0;
    return 1;
}

/* every coefficient random in [lo, hi] */
static void fill_rand(int32_t a[N], int32_t lo, int32_t hi)
{
    randombytes((uint8_t *)a, sizeof(int32_t) * N);
    for (unsigned i = 0; i < N; i++)
        a[i] = lo + (int32_t)((uint32_t)a[i] % (uint32_t)(hi - lo + 1));
}

/* a[0..63] = v[0], a[64..127] = v[1], a[128..191] = v[2], a[192..255] = v[3] */
static void fill_quarters(int32_t a[N], const int32_t v[4])
{
    for (unsigned i = 0; i < N; i++)
        a[i] = v[i / (N / 4)];
}

static void report(const char *what, int ok)
{
    char str[128];
    sprintf(str, "%-21s %s", what, ok ? "PASS" : "FAIL");
    hal_send_str(str);
    if (!ok)
        failures++;
}

int main(void)
{
    int32_t a[N], v[4];
    int ok;

    hal_setup(CLOCK_FAST);
    hal_send_str("==========================");

    /* test NTT */
    ok = 1;
    for (unsigned r = 0; r < NTT_TEST_RANDOM; r++) {
        fill_rand(a, -(Q - 1), Q - 1);  ok &= check(ntt, ntt_official, a);
    }
    report("ntt:", ok);

    /* test INTT */
    ok = 1;
    for (unsigned r = 0; r < NTT_TEST_RANDOM; r++) {
        fill_rand(a, -(Q - 1), Q - 1);  ok &= check(invntt_tomont, invntt_tomont_official, a);
    }
    report("invntt_tomont:", ok);

    /* test layer12_noreduce_ntt with small inputs (every combination in [-SMALL, SMALL]^4) */
    ok = 1;
    for (v[0] = -SMALL; v[0] <= SMALL; v[0]++)
        for (v[1] = -SMALL; v[1] <= SMALL; v[1]++)
            for (v[2] = -SMALL; v[2] <= SMALL; v[2]++)
                for (v[3] = -SMALL; v[3] <= SMALL; v[3]++) {
                    fill_quarters(a, v);
                    ok &= check(layer12_noreduce_ntt, ntt_official, a);
                }
    report("layer12_noreduce_ntt:", ok);

    hal_send_str(failures ? "NTT TEST: FAIL" : "NTT TEST: PASS");
    hal_send_str("#");
    return 0;
}
