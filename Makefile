# Dragon Isles rebuild. The toolchain and the original game files are not in this repository:
# see README.md (Building) for what goes in toolchain/ and orig/.
#
#   make            build build/ISLE/ISLE.EXE and build/SETUP/SETUP.EXE
#   make check      build, then require both equal to the files in orig/released/ (see scripts/release-delta)
#   make compare    build, then compare it routine by routine (scripts/tpcmp --gate)
#   make runtime    build the runtime harness RTL0 and check its runtime segments (tpcmp, rtl-rawcheck)
#   make test       run the test suites (tpcmp, rsc-dump)
#   make resources  check and decode the data files into build/resources/ (scripts/rsc-dump)
#   make run        build, then play it in DOSBox-X (in build/run/, so orig/ is never written to)
#   make clean      remove build/

SRC     := src
EXE     := build/ISLE/ISLE.EXE
SETUP   := build/SETUP/SETUP.EXE
SOURCES := $(filter-out $(SRC)/SETUP.PAS,$(wildcard $(SRC)/*.PAS $(SRC)/*.INC))
OBJ     := build/obj/TIMER.OBJ
RUN     := build/run
DOSBOX  ?= $(or $(TPFIDB_DOSBOX),toolchain/dosbox-x/dosbox-x)
DATA    := IMAGES.RSC IMAGE2.RSC EARTH.RSC TERA.RSC GSMALL.FNT MUSIC.MBK

.PHONY: all check compare runtime test resources run clean

all: $(EXE) $(SETUP)

$(EXE): $(SOURCES) $(OBJ)
	scripts/pasbuild $(SRC)/ISLE.PAS --units build/obj --out $(dir $@)

$(SETUP): $(SRC)/SETUP.PAS
	scripts/pasbuild $< --out $(dir $@)

# The sound unit links one assembler module ({$L TIMER.OBJ}), assembled with TASM 2.0.
build/obj/%.OBJ: $(SRC)/%.ASM
	scripts/asmbuild $< --out $(dir $@)

check: $(EXE) $(SETUP)
	scripts/release-delta $(EXE) build/ISLE/RELEASED.EXE
	cmp build/ISLE/RELEASED.EXE orig/released/ISLE.EXE
	scripts/release-delta $(SETUP) build/SETUP/RELEASED.EXE
	cmp build/SETUP/RELEASED.EXE orig/released/SETUP.EXE
	@echo "ISLE.EXE and SETUP.EXE, with the known difference applied, are byte-identical to the released files."

compare: $(EXE)
	scripts/tpcmp $(EXE) --gate

runtime:
	scripts/pasbuild $(SRC)/harness/RTL0.PAS --out build/RTL0
	scripts/tpcmp build/RTL0/RTL0.EXE --no-routines --segment DOS --segment CRT --segment SYSTEM
	scripts/rtl-rawcheck build/RTL0/RTL0.EXE

test:
	scripts/tests/tpcmp/run-tests
	scripts/tests/rsc-dump/run-tests

resources:
	scripts/rsc-dump build/resources

# The game reads its data files, and reads and writes SETUP.DAT, SCORE.DAT and SLOT1-5.SAV, in its current directory.
# SETUP.DAT is copied only once, so the settings persist. Extra DOSBox-X options: make run DOSBOX_ARGS='...'
run: $(EXE)
	mkdir -p $(RUN)
	cp -f $< $(addprefix orig/released/,$(DATA)) $(RUN)/
	if [ ! -e $(RUN)/SETUP.DAT ]; then cp orig/released/SETUP.DAT $(RUN)/; fi
	@# the game opens every file for writing too, so a read-only copy would stop it
	chmod u+w $(RUN)/*
	$(DOSBOX) -defaultconf -nopromptfolder $(DOSBOX_ARGS) \
	  -c "mount c $(abspath $(RUN))" -c "c:" -c "ISLE.EXE" -c "exit"

clean:
	rm -rf build
