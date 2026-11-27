#include "FreeRTOS.h"
#include "task.h"
#include "logo.h"

#include <hal/nrf_gpio.h>
#include <nrfx_uarte.h>

#include <cstdint>
#include <cstdio>


namespace {

// P0.06/P0.08: the nRF52840-DK's VCOM UART pins, wired to the on-board
// SEGGER J-Link's USB-serial bridge (TX/RX from the DK's own point of view).
constexpr uint32_t kUartTxPin = 6;
constexpr uint32_t kUartRxPin = 8;

nrfx_uarte_t gUarte0 = NRFX_UARTE_INSTANCE(NRF_UARTE0_BASE);

int UartPutChar(char c, FILE *) {
    uint8_t const byte = static_cast<uint8_t>(c);
    // UARTE0 is in the 0x40000000-0x5FFFFFFF range prvSetupMPU() already
    // grants every task -- privileged or not -- access to, so this is safe
    // to call from BlinkTask despite that task running unprivileged.
    nrfx_uarte_tx(&gUarte0, &byte, 1, 0);
    return c;
}

// picolibc's stdio globals (stdin/stdout/stderr) are `FILE * const`: the
// pointer can't be reassigned, but the FILE it points to isn't const, so
// retargeting means mutating *stdout in place rather than pointing it at a
// stream of our own. The build's existing --oslib=semihost already set
// stdout->put to its semihosting implementation; this overwrites it.
void InitUart() {
    nrfx_uarte_config_t config = NRFX_UARTE_DEFAULT_CONFIG(kUartTxPin, kUartRxPin);
    nrfx_uarte_init(&gUarte0, &config, nullptr);

    stdout->put = UartPutChar;
    stdout->flush = nullptr;
    stdout->flags = _FDEV_SETUP_WRITE;
}

constexpr uint32_t kLedPin = 13; // P0.13, active-low (LED1 on the nRF52840-DK)

constexpr size_t kBlinkStackWords = configMINIMAL_STACK_SIZE;
// The MPU region covering the stack must be aligned to its own (power-of-two)
// size: the ARMv7-M MPU ignores the low bits of the region base address
// rather than rejecting a misaligned one, so without this the task could run
// off the end of a stack region quietly pointed at the wrong memory.
alignas(kBlinkStackWords * sizeof(StackType_t)) StackType_t gBlinkStack[kBlinkStackWords];

void BlinkTask(void *) {
    nrf_gpio_cfg_output(kLedPin);


    printf("Welcome to the Mon-Key!\n");
    printf("%s", monkey_logo);

    for (;;) {
        nrf_gpio_pin_toggle(kLedPin);
        vTaskDelay(pdMS_TO_TICKS(500));
    }
}

// BlinkTask touches its own stack, read-only flash constants, and the
// GPIO0/UARTE0 peripherals -- all granted to every task, privileged or not,
// by default (see the unprivileged-flash and general-peripherals regions set
// up in prvSetupMPU()) -- plus, via the xRegions entry below, printf()'s
// write to stdout's FILE state and nrfx_uarte_tx()'s write to the gUarte0
// control block, neither of which is covered by any default region.
//
// That xRegions entry spans all of RAM, which sounds like it defeats the
// kernel's privileged-data carve-out, but doesn't: on the ARMv7-M MPU the
// highest-numbered region that matches an address wins on overlap, and
// portPRIVILEGED_RAM_REGION (region 7, the top of the 8 this MPU config
// uses) always outranks a task's configurable xRegions (0-2). The carve-out
// stays privileged-only regardless of this grant. 0x20000000/0x40000 must
// match the MEMORY block in config/linker/nrf52840_xxaa.ld.
//
// Leaving uxPriority without portPRIVILEGE_BIT is what makes this task run
// unprivileged.
const TaskParameters_t kBlinkTaskParameters = {
    BlinkTask,
    "Blink",
    kBlinkStackWords,
    nullptr,
    1,
    gBlinkStack,
    {
        // portMPU_REGION_*, not task.h's similarly-named tskMPU_REGION_*:
        // this port ORs ulParameters directly into the MPU's RASR attribute
        // register (see vPortStoreTaskMPUSettings() in port.c), so it wants
        // the already-shifted, port-specific encoding -- tskMPU_REGION_* is
        // a different, small-integer encoding meant for a different MPU
        // port (mpu_wrappers_v2) that translates it itself. Passing the
        // tsk-level flags here compiles but silently misconfigures the
        // region, since the bit patterns don't overlap at all.
        {reinterpret_cast<void *>(0x20000000), 0x40000,
         portMPU_REGION_READ_WRITE | portMPU_REGION_EXECUTE_NEVER |
             ((configTEX_S_C_B_SRAM & portMPU_RASR_TEX_S_C_B_MASK) << portMPU_RASR_TEX_S_C_B_LOCATION)},
    },
};

} // namespace

extern "C" void vApplicationGetIdleTaskMemory(StaticTask_t **ppxIdleTaskTCBBuffer, StackType_t **ppxIdleTaskStackBuffer,
                                               configSTACK_DEPTH_TYPE *pulIdleTaskStackSize) {
    static StaticTask_t xIdleTaskTCB;
    static StackType_t uxIdleTaskStack[configMINIMAL_STACK_SIZE];

    *ppxIdleTaskTCBBuffer = &xIdleTaskTCB;
    *ppxIdleTaskStackBuffer = uxIdleTaskStack;
    *pulIdleTaskStackSize = configMINIMAL_STACK_SIZE;
}

extern "C" void vApplicationGetTimerTaskMemory(StaticTask_t **ppxTimerTaskTCBBuffer, StackType_t **ppxTimerTaskStackBuffer,
                                                configSTACK_DEPTH_TYPE *pulTimerTaskStackSize) {
    static StaticTask_t xTimerTaskTCB;
    static StackType_t uxTimerTaskStack[configTIMER_TASK_STACK_DEPTH];

    *ppxTimerTaskTCBBuffer = &xTimerTaskTCB;
    *ppxTimerTaskStackBuffer = uxTimerTaskStack;
    *pulTimerTaskStackSize = configTIMER_TASK_STACK_DEPTH;
}

int main() {
    InitUart();

    TaskHandle_t handle;

    xTaskCreateRestricted(&kBlinkTaskParameters, &handle);
    vTaskStartScheduler();

    for (;;) {
    }
}
