# NTT benchmark (f_speed) and NTT unit test (ntt_test) of the ML-DSA
# implementations. The sources are in crypto_sign/; flags and dependencies are
# the ones of the scheme rules in mk/schemes.mk.

# Number of runs of f_speed. As in [HAZ+24], f_speed.c uses CRYPTO_ITERATIONS;
# it defaults to MUPQ_ITERATIONS. CRYPTO_ITERATIONS is not tracked by the
# build: delete the .elf/.hex before rebuilding with a new value
# (poly_benchmarks.py does).
CRYPTO_ITERATIONS ?= $(MUPQ_ITERATIONS)

define ntttests
elf/$(2)_%.elf: crypto_sign/%.c $$$$(LINKDEPS) $(call schemesrc,$(1)) $$(CONFIG)
	$$(compiletest)

elf/$(2)_f_speed.elf: CPPFLAGS+=-DCRYPTO_ITERATIONS=$$(CRYPTO_ITERATIONS)
endef

$(foreach scheme,$(filter crypto_sign/ml-dsa-%,$(SIGN_SCHEMES)), \
	$(eval $(call ntttests,$(scheme),$(call implname,$(scheme)))))

# ntt_test: ntt.S is the same for all parameter sets
NTT_TEST_IMPL := crypto_sign/ml-dsa-44/m4f_4ins_ntt

elf/ntt_test.elf: CPPFLAGS += -I$(NTT_TEST_IMPL)
# ntt_test.c has its own randombytes
elf/ntt_test.elf: NO_RANDOMBYTES = 1
ifeq ($(AIO),1)
elf/ntt_test.elf: crypto_sign/ntt_test.c $(NTT_TEST_IMPL)/ntt.S $$(LINKDEPS) $$(CONFIG)
	$(compiletest)
else
elf/ntt_test.elf: LDLIBS += -l$(call implname,$(NTT_TEST_IMPL))
elf/ntt_test.elf: crypto_sign/ntt_test.c obj/lib$(call implname,$(NTT_TEST_IMPL)).a $$(LINKDEPS) $$(CONFIG)
	$(compiletest)
endif
