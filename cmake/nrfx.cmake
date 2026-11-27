# Wires up third-party/nrfx (drivers + HAL) and third-party/CMSIS_6 (Core)
# for the nRF52840, and provides the MDK startup/system file and linker
# script nrfx ships for it. nrfx itself has no CMakeLists.txt -- it's a bare
# source/header drop -- so this file is the integration layer the nrfx
# "Getting started" docs expect every host project to write.

set(NRFX_DIR "${CMAKE_SOURCE_DIR}/third-party/nrfx")
set(CMSIS_DIR "${CMAKE_SOURCE_DIR}/third-party/CMSIS_6")
set(NRFX_SOC_DIR "${NRFX_DIR}/bsp/stable/mdk/nrf52/nrf52840")

enable_language(ASM)

# CMSIS_Core: register/intrinsic definitions (core_cm4.h) that the MDK
# device header and our nrfx_glue.h both need.
add_library(cmsis_core INTERFACE)
target_include_directories(cmsis_core INTERFACE "${CMSIS_DIR}/CMSIS/Core/Include")

# nrfx_mdk: Nordic's device header, SystemInit, and the GCC startup file
# (vector table + Reset_Handler) for the nRF52840. Reset_Handler copies
# .data/.sdata/.tdata/.fast out of flash itself (redundant but harmless),
# then falls through to picolibc's _start, which copies .data, zeroes .bss,
# runs __libc_init_array (so C++ static constructors run), and calls main.
add_library(nrfx_mdk STATIC
    "${NRFX_SOC_DIR}/system_nrf52840.c"
    "${NRFX_SOC_DIR}/gcc_startup_nrf52840.S"
)
target_compile_definitions(nrfx_mdk PUBLIC NRF52840_XXAA)
target_link_libraries(nrfx_mdk PUBLIC cmsis_core)
# mdk/nrf.h and friends are included as <mdk/nrf.h>, <soc/nrfx_mdk_fixups.h>,
# relative to bsp/stable; nrf.h then pulls in nrf52/nrf52840/nrf52840.h with
# a path relative to itself, so no deeper include dir is needed.
target_include_directories(nrfx_mdk PUBLIC "${NRFX_DIR}/bsp/stable")

# nrfx_hal: the header-only HAL/BSP surface (hal/nrf_*.h is all static
# inline), plus our nrfx_config.h/nrfx_glue.h/nrfx_log.h in config/nrfx.
# config/nrfx MUST come before third-party/nrfx/templates: both directories
# have an nrfx_glue.h and an nrfx_log.h, and nrfx.h includes them by bare
# <nrfx_glue.h>/<nrfx_log.h>, so whichever directory is earlier on the
# include path wins. Our versions need to be the ones found, not nrfx's
# blank templates.
add_library(nrfx_hal INTERFACE)
target_include_directories(nrfx_hal INTERFACE
    "${CMAKE_SOURCE_DIR}/config/nrfx"
    "${NRFX_DIR}"
    "${NRFX_DIR}/drivers/include"
    "${NRFX_DIR}/helpers"
    "${NRFX_DIR}/lib"
    "${NRFX_DIR}/templates"
    "${NRFX_DIR}/bsp/stable/templates"
)
target_link_libraries(nrfx_hal INTERFACE nrfx_mdk)

# nrfx_drivers: the nrfx driver sources for peripherals that exist on the
# nRF52840 (see the NRFX_<PERIPH>_ENABLED list in
# bsp/stable/templates/nrfx_config_nrf52840.h). Each is also guarded by its
# own NRFX_<PERIPH>_ENABLED check from nrfx_config.h, so compiling them all
# in costs nothing until a peripheral is switched on there. We can't just
# glob drivers/src/*.c: it also holds sources for peripherals later chips
# have and the nRF52840 doesn't (GRTC, CRACEN, IPC, MRAMC/RRAMC, KMU, TBM,
# TDM, VEVIF, BELLBOARD, the modular CLOCK_* files, legacy ADC/RTC), which
# don't fully compile out even when disabled, since their ENABLED macro
# isn't defined for this chip at all rather than defined to 0.
# drivers/src/prs/nrfx_prs.c is excluded for a different reason: it's
# textually #include'd by the drivers that need it, not its own
# translation unit. nrfx_usbreg.c is for the separate USBREG peripheral on
# newer chips (nRF5340/54); the nRF52840's USB regulator status lives in
# POWER instead, and nrfx_usbd.c already handles that natively.
# helpers/nrfx_memconf_trim.c is for the MEMCONF peripheral, which the
# nRF52840 doesn't have either (its own #error says as much), so it's
# listed explicitly rather than globbed in with the rest of helpers/*.c.
add_library(nrfx_drivers STATIC
    "${NRFX_DIR}/helpers/nrfx_flag32_allocator.c"
    "${NRFX_DIR}/helpers/nrfx_gppi_ppi.c"
    "${NRFX_DIR}/helpers/nrfx_gppi_dppi.c"
    "${NRFX_DIR}/helpers/nrfx_ram_ctrl.c"
    "${NRFX_DIR}/drivers/src/nrfx_clock.c"
    "${NRFX_DIR}/drivers/src/nrfx_comp.c"
    "${NRFX_DIR}/drivers/src/nrfx_egu.c"
    "${NRFX_DIR}/drivers/src/nrfx_gpiote.c"
    "${NRFX_DIR}/drivers/src/nrfx_i2s.c"
    "${NRFX_DIR}/drivers/src/nrfx_lpcomp.c"
    "${NRFX_DIR}/drivers/src/nrfx_nfct.c"
    "${NRFX_DIR}/drivers/src/nrfx_nvmc.c"
    "${NRFX_DIR}/drivers/src/nrfx_pdm.c"
    "${NRFX_DIR}/drivers/src/nrfx_power.c"
    "${NRFX_DIR}/drivers/src/nrfx_pwm.c"
    "${NRFX_DIR}/drivers/src/nrfx_qdec.c"
    "${NRFX_DIR}/drivers/src/nrfx_qspi.c"
    "${NRFX_DIR}/drivers/src/nrfx_rng.c"
    "${NRFX_DIR}/drivers/src/nrfx_rtc.c"
    "${NRFX_DIR}/drivers/src/nrfx_saadc.c"
    "${NRFX_DIR}/drivers/src/nrfx_spi.c"
    "${NRFX_DIR}/drivers/src/nrfx_spim.c"
    "${NRFX_DIR}/drivers/src/nrfx_spis.c"
    "${NRFX_DIR}/drivers/src/nrfx_systick.c"
    "${NRFX_DIR}/drivers/src/nrfx_temp.c"
    "${NRFX_DIR}/drivers/src/nrfx_timer.c"
    "${NRFX_DIR}/drivers/src/nrfx_twi.c"
    "${NRFX_DIR}/drivers/src/nrfx_twim.c"
    "${NRFX_DIR}/drivers/src/nrfx_twis.c"
    "${NRFX_DIR}/drivers/src/nrfx_twi_twim.c"
    "${NRFX_DIR}/drivers/src/nrfx_uart.c"
    "${NRFX_DIR}/drivers/src/nrfx_uarte.c"
    "${NRFX_DIR}/drivers/src/nrfx_usbd.c"
    "${NRFX_DIR}/drivers/src/nrfx_wdt.c"
)
target_link_libraries(nrfx_drivers PUBLIC nrfx_hal)

# The nRF52840 linker script (vectors, .data/.bss layout, stack/heap) that
# replaces picolibc's default one. This is project-owned at config/linker,
# not read out of the nrfx submodule: it's a copy of
# bsp/stable/mdk/nrf52/nrf52840/nrf52840_xxaa.ld (+ the common/nrf_common.ld
# it INCLUDEs) with two symbol aliases added -- __data_source and
# __interrupt_vector, which is what picolibc's crt0*.o looks for where
# nrf_common.ld instead defines __data_load_start/__vectors_start -- so it
# can be edited for this project (memory map, sections, ...) independent of
# nrfx. ld only finds the INCLUDE "nrf_common.ld" through -L, not relative
# to the including script, hence the -L on the same directory.
set(NRFX_LINKER_DIR "${CMAKE_SOURCE_DIR}/config/linker")
function(nrfx_target_link_options target)
    target_link_options(${target} PRIVATE
        "-T${NRFX_LINKER_DIR}/nrf52840_xxaa.ld"
        "-L${NRFX_LINKER_DIR}"
    )
    set_property(TARGET ${target} APPEND PROPERTY LINK_DEPENDS
        "${NRFX_LINKER_DIR}/nrf52840_xxaa.ld"
        "${NRFX_LINKER_DIR}/nrf_common.ld"
    )
endfunction()
