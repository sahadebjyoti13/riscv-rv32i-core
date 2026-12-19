import random
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer

@cocotb.test()
async def test_reg_file_rw_and_x0(dut):
    """Verify x0 stays 0 and all 31 general registers read/write accurately."""
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())

    dut.rst_n.value = 0
    dut.we.value = 0
    await RisingEdge(dut.clk)
    dut.rst_n.value = 1
    await RisingEdge(dut.clk)

    # Attempt to overwrite x0 (must remain 0)
    dut.we.value = 1
    dut.rd_addr.value = 0
    dut.rd_data.value = 0xDEADBEEF
    await RisingEdge(dut.clk)
    dut.we.value = 0
    dut.rs1_addr.value = 0
    await Timer(1, units="ns")
    assert int(dut.rs1_data.value) == 0, "CRITICAL: x0 was overwritten!"

    # Write random values to x1..x31 and read back simultaneously
    shadow = [0] * 32
    for reg in range(1, 32):
        val = random.getrandbits(32)
        shadow[reg] = val
        dut.we.value = 1
        dut.rd_addr.value = reg
        dut.rd_data.value = val
        await RisingEdge(dut.clk)

    dut.we.value = 0
    for r1 in range(32):
        r2 = 31 - r1
        dut.rs1_addr.value = r1
        dut.rs2_addr.value = r2
        await Timer(1, units="ns")
        assert int(dut.rs1_data.value) == shadow[r1]
        assert int(dut.rs2_data.value) == shadow[r2]
