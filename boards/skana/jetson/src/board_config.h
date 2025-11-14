/****************************************************************************
 *
 *   Copyright (c) 2025 Skana / PX4 Development Team. All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions
 * are met:
 *
 * 1. Redistributions of source code must retain the above copyright
 *    notice, this list of conditions and the following disclaimer.
 * 2. Redistributions in binary form must reproduce the above copyright
 *    notice, this list of conditions and the following disclaimer in
 *    the documentation and/or other materials provided with the
 *    distribution.
 * 3. Neither the name PX4 nor the names of its contributors may be
 *    used to endorse or promote products derived from this software
 *    without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
 * "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
 * LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS
 * FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE
 * COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT,
 * INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING,
 * BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS
 * OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED
 * AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT
 * LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN
 * ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
 * POSSIBILITY OF SUCH DAMAGE.
 *
 ****************************************************************************/

/**
 * @file board_config.h
 * @brief Bullshark (Skana) POSIX Linux target minimal board configuration.
 *
 * This board intentionally exposes no local SPI/I2C peripherals; all state
 * is expected to arrive via MAVLink (external sensors/estimator) or HITL.
 */

#pragma once

#define BOARD_OVERRIDE_UUID "SKANAID00000000" // must be exactly 16 bytes
// Use an existing POSIX architecture ID (SITL) as a generic Linux target like ros2 board
#define PX4_SOC_ARCH_ID PX4_SOC_ARCH_ID_SITL

#define BOARD_MAX_LEDS 1

#define PX4_NUMBER_I2C_BUSES 1 // dummy single bus (unused)

// Disable brick/power sensing expectations for this minimal Linux target
#define BOARD_NUMBER_BRICKS 0

#include <system_config.h>
#include <px4_platform_common/board_common.h>
