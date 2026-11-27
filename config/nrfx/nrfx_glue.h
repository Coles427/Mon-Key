/* Project glue for nrfx, implementing third-party/nrfx/templates/nrfx_glue.h
 * against bare CMSIS (no nRF5 SDK, no Zephyr). */

#ifndef NRFX_GLUE_H__
#define NRFX_GLUE_H__

#include <assert.h>
#include <nrfx_bsp.h>

#ifdef __cplusplus
extern "C" {
#endif

#define NRFX_ASSERT(expression)        assert(expression)
#define NRFX_STATIC_ASSERT(expression) static_assert(expression, "nrfx static assertion failed")

#define NRFX_IRQ_PRIORITY_SET(irq_number, priority) NVIC_SetPriority((IRQn_Type)(irq_number), (priority))
#define NRFX_IRQ_ENABLE(irq_number)                 NVIC_EnableIRQ((IRQn_Type)(irq_number))
#define NRFX_IRQ_IS_ENABLED(irq_number)              (NVIC_GetEnableIRQ((IRQn_Type)(irq_number)) != 0)
#define NRFX_IRQ_DISABLE(irq_number)                 NVIC_DisableIRQ((IRQn_Type)(irq_number))
#define NRFX_IRQ_PENDING_SET(irq_number)             NVIC_SetPendingIRQ((IRQn_Type)(irq_number))
#define NRFX_IRQ_PENDING_CLEAR(irq_number)           NVIC_ClearPendingIRQ((IRQn_Type)(irq_number))
#define NRFX_IRQ_IS_PENDING(irq_number)              (NVIC_GetPendingIRQ((IRQn_Type)(irq_number)) != 0)

/* Nestable critical section, based on saving/restoring PRIMASK. Must be used
 * as a single statement (it opens/closes a block), matching the pattern
 * Nordic's own non-SDK nrfx_glue.h integrations use. */
#define NRFX_CRITICAL_SECTION_ENTER()                      \
    {                                                       \
        uint32_t nrfx_glue_primask = __get_PRIMASK();        \
        __disable_irq();

#define NRFX_CRITICAL_SECTION_EXIT()   \
        __set_PRIMASK(nrfx_glue_primask); \
    }

#define NRFX_COREDEP_DELAY_DWT_BASED 0

#define NRFX_DELAY_US(us_time) nrfx_coredep_delay_us(us_time)

#define nrfx_atomic_t uint32_t

#define NRFX_ATOMIC_FETCH_STORE(p_data, value) __atomic_exchange_n(p_data, value, __ATOMIC_SEQ_CST)
#define NRFX_ATOMIC_FETCH_OR(p_data, value)    __atomic_fetch_or(p_data, value, __ATOMIC_SEQ_CST)
#define NRFX_ATOMIC_FETCH_AND(p_data, value)   __atomic_fetch_and(p_data, value, __ATOMIC_SEQ_CST)
#define NRFX_ATOMIC_FETCH_XOR(p_data, value)   __atomic_fetch_xor(p_data, value, __ATOMIC_SEQ_CST)
#define NRFX_ATOMIC_FETCH_ADD(p_data, value)   __atomic_fetch_add(p_data, value, __ATOMIC_SEQ_CST)
#define NRFX_ATOMIC_FETCH_SUB(p_data, value)   __atomic_fetch_sub(p_data, value, __ATOMIC_SEQ_CST)

static inline bool nrfx_glue_atomic_cas(nrfx_atomic_t * p_data, uint32_t old_value, uint32_t new_value)
{
    return __atomic_compare_exchange_n(p_data, &old_value, new_value, false,
                                        __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
}
#define NRFX_ATOMIC_CAS(p_data, old_value, new_value) nrfx_glue_atomic_cas(p_data, old_value, new_value)

#define NRFX_CLZ(value) ((value) == 0 ? 32 : __builtin_clz(value))
#define NRFX_CTZ(value) ((value) == 0 ? 32 : __builtin_ctz(value))

#define NRFY_CACHE_WB(p_buffer, size)
#define NRFY_CACHE_INV(p_buffer, size)
#define NRFY_CACHE_WBINV(p_buffer, size)

#define NRFX_DPPI_CHANNELS_USED   0
#define NRFX_DPPI_GROUPS_USED     0
#define NRFX_PPI_CHANNELS_USED    0
#define NRFX_PPI_GROUPS_USED      0
#define NRFX_GPIOTE_CHANNELS_USED 0
#define NRFX_EGUS_USED            0
#define NRFX_TIMERS_USED          0

#ifdef __cplusplus
}
#endif

#include <nrfx_coredep.h>

#endif // NRFX_GLUE_H__
