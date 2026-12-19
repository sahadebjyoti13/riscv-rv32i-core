import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

@cocotb.test()
async def test_pipeline_hazards(dut):
    """Verify EX/MEM forwarding, load-use stalling, and branch flushing with zero NOPs."""
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())

    dut.rst_n.value = 0
    await RisingEdge(dut.clk)
    await RisingEdge(dut.clk)
    dut.rst_n.value = 1

    stall_seen = False
    flush_seen = False
    fwd_seen   = False

    for _ in range(25):
        await RisingEdge(dut.clk)
        if int(dut.stall_f.value) == 1:
            stall_seen = True
        if int(dut.flush_d.value) == 1:
            flush_seen = True
        if int(dut.forward_a_e.value) != 0 or int(dut.forward_b_e.value) != 0:
            fwd_seen = True

    regs = dut.u_reg_file.regs
    dmem = dut.u_dmem.mem

    assert fwd_seen,   "Forwarding never triggered!"
    assert stall_seen, "Load-use stall never triggered!"
    assert flush_seen, "Branch flush never triggered!"

    assert int(regs[1].value) == 10, f"x1 expected 10, got {int(regs[1].value)}"
    assert int(regs[2].value) == 15, f"x2 expected 15, got {int(regs[2].value)}"
    assert int(regs[3].value) == 25, f"x3 expected 25, got {int(regs[3].value)}"
    assert int(dmem[0].value) == 25, f"dmem[0] expected 25, got {int(dmem[0].value)}"
    assert int(regs[4].value) == 25, f"x4 expected 25, got {int(regs[4].value)}"
    assert int(regs[5].value) == 35, f"x5 expected 35, got {int(regs[5].value)}"
    assert int(regs[6].value) == 42, f"x6 expected 42, got {int(regs[6].value)}"
