WONDERFUL_TOOLCHAIN ?= /opt/wonderful
BLOCKSDS ?= $(WONDERFUL_TOOLCHAIN)/thirdparty/blocksds/core
export BLOCKSDS
ARM_PREFIX := $(WONDERFUL_TOOLCHAIN)/toolchain/gcc-arm-none-eabi/bin/arm-none-eabi-
CXX := $(ARM_PREFIX)g++
CC := $(ARM_PREFIX)gcc
SPECS := $(BLOCKSDS)/sys/crts/ds_arm9.specs
ARCH := -mthumb -mcpu=arm946e-s+nofp
INCLUDES := -Iinclude -I$(BLOCKSDS)/libs/libnds/include -I$(BLOCKSDS)/libs/maxmod/include -Ivendor/dswifi/include
COMMON_FLAGS := $(ARCH) -O2 -g -std=gnu++17 -Wall -Wextra -ffunction-sections -fdata-sections -fno-exceptions -fno-rtti -fstack-usage -D__NDS__ -D__BLOCKSDS__ -DARM9 $(INCLUDES) -specs=$(SPECS) $(EXTRA_CXXFLAGS)
# The no-IP library signals local wireless updates through FIFO interrupts.
# Reserve headroom for SDK interrupt dispatch during local wireless play.
LDFLAGS := $(ARCH) -specs=$(SPECS) -Wl,--defsym=__irq_stack_size=0x800 -L$(BLOCKSDS)/libs/libnds/lib -Lvendor/dswifi/lib -Wl,--start-group -ldswifi9_noip -lnds9 -lstdc++ -Wl,-lc -Wl,--end-group
SOURCES := source/core.cpp source/download_play.cpp source/download_broadcast.cpp source/station_codec.cpp source/transport.cpp
ARM7 := build/arm7.elf
WIFI_INPUTS := vendor/dswifi/Makefile.arm7 vendor/dswifi/Makefile.arm9 $(shell find vendor/dswifi/include vendor/dswifi/source vendor/dswifi/mbedtls -type f)
WIFI9 := vendor/dswifi/lib/libdswifi9_noip.a
WIFI7 := vendor/dswifi/lib/libdswifi7.a
NDSTOOL := $(BLOCKSDS)/tools/ndstool/ndstool
HOST := release/host.nds
GUEST := release/guest.nds
DOWNLOAD_STATION ?=
DOWNLOAD_BUNDLE ?=
FLAGS := $(COMMON_FLAGS) -Os -flto -DPICOLIBC_INTEGER_PRINTF_SCANF
.PHONY: all clean test FORCE
all: $(HOST) $(GUEST)
build/guest.elf: examples/minimal/guest.cpp $(SOURCES) $(WIFI9) $(wildcard include/*.hpp)
	@mkdir -p build
	$(CXX) $(FLAGS) $(filter %.cpp,$^) $(filter-out -specs=%,$(LDFLAGS)) -Wl,-Map,build/guest.map -o $@
build/host.elf: examples/minimal/host.cpp $(SOURCES) build/download_resource.o $(WIFI9) $(wildcard include/*.hpp)
	@mkdir -p build
	$(CXX) $(FLAGS) $(filter %.cpp %.o,$^) $(filter-out -specs=%,$(LDFLAGS)) -Wl,-Map,build/host.map -o $@
$(GUEST): build/guest.elf $(ARM7) examples/minimal/icon.gif
	@mkdir -p release
	$(NDSTOOL) -c $@ -9 $< -7 $(ARM7) -b examples/minimal/icon.gif "DP Demo"
$(HOST): build/host.elf $(ARM7) examples/minimal/icon.gif
	@mkdir -p release
	$(NDSTOOL) -c $@ -9 $< -7 $(ARM7) -b examples/minimal/icon.gif "DP Demo"
build/download_resource.s: $(GUEST) $(wildcard tools/*.py) FORCE
	python3 tools/embed_download_play.py --guest "$(GUEST)" --output "$@" --station "$(DOWNLOAD_STATION)" --bundle "$(DOWNLOAD_BUNDLE)"
build/download_resource.o: build/download_resource.s
	$(CC) $(ARCH) -c $< -o $@
clean:
	rm -rf build release vendor/dswifi/build vendor/dswifi/lib
$(WIFI9): $(WIFI_INPUTS)
	$(MAKE) -C vendor/dswifi -f Makefile.arm9 BLOCKSDS=$(BLOCKSDS) WONDERFUL_TOOLCHAIN=$(WONDERFUL_TOOLCHAIN)
$(WIFI7): $(WIFI_INPUTS)
	$(MAKE) -C vendor/dswifi -f Makefile.arm7 BLOCKSDS=$(BLOCKSDS) WONDERFUL_TOOLCHAIN=$(WONDERFUL_TOOLCHAIN)
build/arm7.elf: source/arm7/main.c $(WIFI7) Makefile
	@mkdir -p build
	$(CC) -mcpu=arm7tdmi -mthumb -Os -DARM7 -D__NDS__ -DUSE_DSWIFI -Ivendor/dswifi/include -I$(BLOCKSDS)/libs/libnds/include -I$(BLOCKSDS)/libs/maxmod/include -specs=$(BLOCKSDS)/sys/crts/ds_arm7.specs $< -Lvendor/dswifi/lib -L$(BLOCKSDS)/libs/libnds/lib -L$(BLOCKSDS)/libs/maxmod/lib -Wl,--start-group -ldswifi7 -lnds7 -lc -Wl,--end-group -o $@
test: $(GUEST)
	@mkdir -p build
	python3 tests/prepare_download_play_tests.py
	python3 tests/embed_download_play_tests.py
	g++ -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -Iinclude source/core.cpp source/download_play.cpp source/station_codec.cpp tests/download_play_tests.cpp -o build/download_play_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_play_tests build/download_play_test_fixture.bin
	g++ -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -Iinclude source/core.cpp source/download_play.cpp source/station_codec.cpp source/download_broadcast.cpp tests/download_broadcast_tests.cpp -o build/download_broadcast_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_broadcast_tests
	g++ -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -Iinclude source/core.cpp source/download_play.cpp source/station_codec.cpp tests/download_bootstrap_tests.cpp -o build/download_bootstrap_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_bootstrap_tests build/download_play_test_fixture.bin
	gcc -std=gnu11 -O1 -g -Wall -Wextra -Werror -Wno-pointer-to-int-cast -fsanitize=address,undefined -fno-omit-frame-pointer -DARM9 -Itests/dswifi_stubs -Ivendor/dswifi/include -Ivendor/dswifi/source vendor/dswifi/source/arm9/ntr/multiplayer.c tests/dswifi_tests.c -o build/dswifi_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/dswifi_tests
	python3 tests/prepare_download_play_tests.py
	g++ -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -Iinclude source/core.cpp source/download_play.cpp source/station_codec.cpp source/download_broadcast.cpp tests/full_download_audit.cpp -o build/full_download_audit
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/full_download_audit $(if $(DOWNLOAD_BUNDLE),$(DOWNLOAD_BUNDLE),build/download_play_test_fixture.bin)
	g++ -std=c++17 -O1 -g -Wall -Wextra -Werror -fno-access-control -fsanitize=address,undefined -fno-omit-frame-pointer -Iinclude source/core.cpp source/download_play.cpp source/station_codec.cpp source/download_broadcast.cpp tests/download_control_ack_tests.cpp -o build/download_control_ack_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_control_ack_tests
	g++ -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -Iinclude tests/download_pacing_tests.cpp -o build/download_pacing_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_pacing_tests
	@mkdir -p build
	gcc -std=gnu11 -O1 -g -Wall -Wextra -Werror -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined -fno-omit-frame-pointer -DARM7 -Itests/dswifi_stubs -Ivendor/dswifi/include -Ivendor/dswifi/source tests/download_queue_race_tests.c -o build/download_queue_race_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_queue_race_tests
	@mkdir -p build
	python3 tests/station_codec_tests.py
	g++ -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -Iinclude source/core.cpp source/station_codec.cpp source/download_play.cpp tests/station_codec_tests.cpp -o build/station_codec_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/station_codec_tests
	@mkdir -p build
	g++ -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -Iinclude tests/download_cadence_tests.cpp -o build/download_cadence_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_cadence_tests
	gcc -std=gnu11 -O1 -g -Wall -Wextra -Werror -Wno-pointer-to-int-cast -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined -fno-omit-frame-pointer -Wno-int-to-pointer-cast -DARM9 -Itests/dswifi_stubs -Ivendor/dswifi/include -Ivendor/dswifi/source tests/download_tx_tests.c -o build/download_tx_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_tx_tests
	gcc -std=gnu11 -O1 -g -Wall -Wextra -Werror -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined -fno-omit-frame-pointer -DARM7 -Itests/dswifi_stubs -Ivendor/dswifi/include -Ivendor/dswifi/source tests/download_cmd_tests.c -o build/download_cmd_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_cmd_tests
	gcc -std=gnu11 -O1 -g -Wall -Wextra -Werror -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined -fno-omit-frame-pointer -DARM7 -Itests/dswifi_stubs -Ivendor/dswifi/include -Ivendor/dswifi/source tests/download_association_tests.c -o build/download_association_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_association_tests
	gcc -std=gnu11 -O1 -g -Wall -Wextra -Werror -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined -fno-omit-frame-pointer -DARM7 -Itests/dswifi_stubs -Ivendor/dswifi/include -Ivendor/dswifi/source tests/download_filter_tests.c -o build/download_filter_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_filter_tests
	gcc -std=gnu11 -O1 -g -Wall -Wextra -Werror -ffunction-sections -fdata-sections -Wl,--gc-sections -fsanitize=address,undefined -fno-omit-frame-pointer -DARM7 -Itests/dswifi_stubs -Ivendor/dswifi/include -Ivendor/dswifi/source tests/download_rx_tests.c -o build/download_rx_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/download_rx_tests
	g++ -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -Iinclude source/core.cpp source/transport.cpp tests/transport_tests.cpp -o build/transport_tests
	ASAN_OPTIONS=$${ASAN_OPTIONS:-detect_leaks=0} ./build/transport_tests
