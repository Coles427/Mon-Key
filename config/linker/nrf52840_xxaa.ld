/* Local copy of third-party/nrfx/bsp/stable/mdk/nrf52/nrf52840/nrf52840_xxaa.ld,
 * kept here (rather than used straight out of the submodule) so it can be
 * edited for this project without patching nrfx. Keep nrf_common.ld in this
 * same directory in sync with it if you pull a newer nrfx. */

/* Linker script to configure memory regions. */

SEARCH_DIR(.)
GROUP(-lgcc -lc)

MEMORY
{
  FLASH (rx) : ORIGIN = 0x00000000, LENGTH = 0x100000
  EXTFLASH (rx) : ORIGIN = 0x12000000, LENGTH = 0x8000000
  RAM (rwx) : ORIGIN = 0x20000000, LENGTH = 0x40000
  CODE_RAM (rwx) : ORIGIN = 0x800000, LENGTH = 0x40000
}

/* project addition: required by FreeRTOS's GCC/ARM_CM4_MPU port (see
 * portable/GCC/ARM_CM4_MPU/port.c, prvSetupMPU() and
 * vPortStoreTaskMPUSettings()) when configENABLE_MPU is 1. These are the
 * two whole-memory MPU regions the kernel sets up as the "everyone can
 * read/execute flash, read/write RAM" background; FLASH and RAM are both
 * already power-of-two sized and naturally aligned to their own size, so
 * no extra ALIGN() is needed here (unlike the privileged_functions/
 * privileged_data regions in nrf_common.ld, which carve out a sub-range
 * and do need it). */
__FLASH_segment_start__ = ORIGIN(FLASH);
__FLASH_segment_end__   = ORIGIN(FLASH) + LENGTH(FLASH);
__SRAM_segment_start__  = ORIGIN(RAM);
__SRAM_segment_end__    = ORIGIN(RAM) + LENGTH(RAM);

/* project addition: sizes of the two MPU-protected sub-regions nrf_common.ld
 * carves out of FLASH/RAM for the FreeRTOS kernel's own code/data
 * (PRIVILEGED_FUNCTION/PRIVILEGED_DATA). Each must be a power of two --
 * the Cortex-M MPU can only express power-of-two-sized, power-of-two-
 * aligned regions -- and big enough that the kernel's privileged
 * functions/data actually fit inside one (nrf_common.ld's ALIGN() just
 * rounds up to the next multiple of this value from an already-aligned
 * base, so if real usage ever grows past this budget, the resulting
 * region silently becomes the next multiple -- still a power of two, but
 * worth rechecking if these ever need to grow (the quickest way: build,
 * then `arm-none-eabi-objdump -h` the result and read the *un-padded*
 * size objdump reports for .privileged_functions -- with
 * PRIVILEGED_FUNCTIONS_REGION_SIZE temporarily set to 4 so ALIGN() doesn't
 * mask the real figure with padding; same idea for .privileged_data via
 * `nm` on __privileged_data_start__/__privileged_data_end__).
 *
 * Measured with every nRF52840-applicable nrfx driver built in (see
 * cmake/nrfx.cmake) plus a task and vTaskStartScheduler(): the kernel's
 * privileged_functions content is ~43.1K (of the 64K budget below) and
 * privileged_data ~4.92K (of 8K). freertos_system_calls needs no budget
 * here -- it isn't a hardware MPU region (see nrf_common.ld) -- and came
 * to ~1.3K for FreeRTOS's 70 SVC wrapper trampolines. */
PRIVILEGED_FUNCTIONS_REGION_SIZE = 64K;
PRIVILEGED_DATA_REGION_SIZE      = 8K;

INCLUDE "nrf_common.ld"
