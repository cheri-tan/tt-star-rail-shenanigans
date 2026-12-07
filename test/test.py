# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


@cocotb.test()
async def test_project(dut):
    dut._log.info("Start")

    # 20 ns clock period (50 MHz), matching the design's F_CLK.
    clock = Clock(dut.clk, 20, unit="ns")
    cocotb.start_soon(clock.start())

    # Reset
    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1

    dut._log.info("Check the audio pin is driven as an output")
    assert dut.uio_oe.value == 0x80
    assert (int(dut.uo_out.value) >> 7) == 0

    dut._log.info("Check the square wave toggles on uo_out[7] / uio_out[7]")
    # The first note is C4: half-period = 50e6 / (2 * 262) ~= 95k cycles, so the
    # wave takes ~95k cycles to toggle.  Sample over 600k cycles and look for it.
    seen = set()
    for _ in range(120):
        await ClockCycles(dut.clk, 5000)
        seen.add(int(dut.uo_out.value) >> 7)
        seen.add(int(dut.uio_out.value) >> 7)
    assert seen == {0, 1}, f"audio pin never toggled, saw {seen}"

    dut._log.info("Check mute forces the audio pin low")
    dut.ui_in.value = 0x80
    await ClockCycles(dut.clk, 2)
    assert (int(dut.uo_out.value) >> 7) == 0
    assert (int(dut.uio_out.value) >> 7) == 0
