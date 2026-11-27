/* Project nrfx_config.h: selects the common config plus the per-SoC config
 * template shipped with nrfx for our target (nRF52840). Per-peripheral
 * *_ENABLED overrides belong in this file, above the per-SoC include, so the
 * `#ifndef` guards in the template leave them untouched. */

#ifndef NRFX_CONFIG_H__
#define NRFX_CONFIG_H__

/* The CLOCK driver is on by default: nrfx_power_clock.h's shared IRQ-priority
 * setup hard #errors unless at least one of NRFX_POWER_ENABLED/
 * NRFX_CLOCK_ENABLED is set, and almost every nrfx peripheral depends on a
 * clock source being started. */
#define NRFX_CLOCK_ENABLED 1

/* UARTE0 backs printf's stdout (see src/main.cpp); enabled here rather than
 * relying on the per-SoC template's default of 0. */
#define NRFX_UARTE_ENABLED 1

#include <nrfx_config_common.h>
#include <nrfx_config_nrf52840.h>

#endif // NRFX_CONFIG_H__
