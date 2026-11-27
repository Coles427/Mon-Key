#include "FreeRTOS.h"
#include "task.h"

#include <hal/nrf_gpio.h>

namespace {

constexpr uint32_t kLedPin = 13; // P0.13, active-low (LED1 on the nRF52840-DK)

constexpr size_t kBlinkStackWords = configMINIMAL_STACK_SIZE;
// The MPU region covering the stack must be aligned to its own (power-of-two)
// size: the ARMv7-M MPU ignores the low bits of the region base address
// rather than rejecting a misaligned one, so without this the task could run
// off the end of a stack region quietly pointed at the wrong memory.
alignas(kBlinkStackWords * sizeof(StackType_t)) StackType_t gBlinkStack[kBlinkStackWords];

void BlinkTask(void *) {
    nrf_gpio_cfg_output(kLedPin);

    for (;;) {
        nrf_gpio_pin_toggle(kLedPin);
        vTaskDelay(pdMS_TO_TICKS(500));
    }
}

// No entries in xRegions: BlinkTask only touches its own stack, read-only
// flash constants, and the GPIO0 peripheral, and the MPU setup already grants
// every task -- privileged or not -- unprivileged access to those by default
// (see the unprivileged-flash and general-peripherals regions set up in
// prvSetupMPU()). Leaving uxPriority without portPRIVILEGE_BIT is what makes
// this task run unprivileged.
const TaskParameters_t kBlinkTaskParameters = {
    BlinkTask,
    "Blink",
    kBlinkStackWords,
    nullptr,
    1,
    gBlinkStack,
    {},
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
    TaskHandle_t handle;
    xTaskCreateRestricted(&kBlinkTaskParameters, &handle);
    vTaskStartScheduler();

    for (;;) {
    }
}
