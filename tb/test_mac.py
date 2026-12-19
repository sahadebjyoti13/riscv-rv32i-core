import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

@cocotb.test()
async def test_custom_mac_dot_product(dut):
    """Verify custom-0 MAC_CLR and MAC instructions computing (2*3)+(4*5)+(6*7)=68."""
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())

    dut.rst_n.value = 0
    await RisingEdge(dut.clk)
    await RisingEdge(dut.clk)
    dut.rst_n.value = 1

    for _ in range(20):
        await RisingEdge(dut.clk)

    regs = dut.u_reg_file.regs
    assert int(regs[10].value) == 68, f"x10 expected 68, got {int(regs[10].value)}"
    assert int(regs[11].value) == 78, f"x11 expected 78, got {int(regs[11].value)}"
