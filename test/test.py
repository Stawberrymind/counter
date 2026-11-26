# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge

# 7-segment patterns for 0-9 (bit 0 = a ... bit 6 = g), active-high
SEG = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F]


async def start_and_reset(dut, speed):
    """Start a 100 MHz clock, hold reset for a few cycles, end on a falling edge."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ena.value = 1
    dut.ui_in.value = speed
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    await FallingEdge(dut.clk)


@cocotb.test()
async def test_reset_count_wrap(dut):
    """Reset shows 0, then counts 0..9 and wraps (ui_in = 0 -> one step per clock)."""
    dut._log.info("Reset")
    await start_and_reset(dut, 0)

    assert int(dut.uo_out.value) == SEG[0], f"reset: got {int(dut.uo_out.value):#04x}"
    assert int(dut.uio_out.value) == 0
    assert int(dut.uio_oe.value) == 0

    # Still in reset: display must hold "0"
    await ClockCycles(dut.clk, 3)
    await FallingEdge(dut.clk)
    assert int(dut.uo_out.value) == SEG[0]

    dut._log.info("Count 0-9 and wrap")
    dut.rst_n.value = 1

    # 25 steps = 1..9, 0..9, 0..5 -> wraps twice
    for i in range(25):
        await FallingEdge(dut.clk)
        expected = (i + 1) % 10
        got = int(dut.uo_out.value)
        assert got == SEG[expected], (
            f"step {i}: expected digit {expected} ({SEG[expected]:#04x}), got {got:#04x}"
        )
        assert got & 0x80 == 0, "decimal point must stay off"

    dut._log.info("Synchronous reset mid-count")
    dut.rst_n.value = 0
    await FallingEdge(dut.clk)
    assert int(dut.uo_out.value) == SEG[0]


@cocotb.test()
async def test_divider_period(dut):
    """ui_in = 1 -> digit advances every 0x10000 + 1 = 65537 clocks."""
    await start_and_reset(dut, 1)
    dut.rst_n.value = 1

    expected_period = (1 << 16) + 1
    for step in (1, 2):
        cycles = 0
        prev = int(dut.uo_out.value)
        while int(dut.uo_out.value) == prev:
            await FallingEdge(dut.clk)
            cycles += 1
            assert cycles <= expected_period, "divider too slow"
        assert cycles == expected_period, f"step {step}: period {cycles}, expected {expected_period}"
        assert int(dut.uo_out.value) == SEG[step]
