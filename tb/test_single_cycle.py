import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

# Hand-assembled RV32I test program:
# 0x00: addi x1, x0, 10      -> x1 = 10
# 0x04: addi x2, x0, 20      -> x2 = 20
# 0x08: add  x3, x1, x2      -> x3 = 30
# 0x0C: sw   x3, 0(x0)       -> dmem[0] = 30
# 0x10: lw   x4, 0(x0)       -> x4 = 30
# 0x14: beq  x3, x4, +8      -> taken! skips 0x18, jumps to 0x1C
# 0x18: addi x5, x0, 99      -> SKIPPED
# 0x1C: addi x5, x0, 42      -> x5 = 42
# 0x20: beq  x0, x0, 0       -> halt loop
PROGRAM_HEX = [
    "00A00093",
    "01400113",
    "002081B3",
    "00302023",
    "00002203",
    "00418463",
    "06300293",
    "02A00293",
    "00000063",
]

with open("program.hex", "w") as f:
    for word in PROGRAM_HEX:
        f.write(word + "\n")

@cocotb.test()
async def test_basic_program(dut):
    """Run a full RV32I program testing ALU, memory load/store, and branching."""
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())

    dut.rst_n.value = 0
    await RisingEdge(dut.clk)
    await RisingEdge(dut.clk)
    dut.rst_n.value = 1

    # Run for 12 clock cycles
    for _ in range(12):
        await RisingEdge(dut.clk)

    regs = dut.u_reg_file.regs
    dmem = dut.u_dmem.mem

    assert int(regs[1].value) == 10, f"x1 expected 10, got {int(regs[1].value)}"
    assert int(regs[2].value) == 20, f"x2 expected 20, got {int(regs[2].value)}"
    assert int(regs[3].value) == 30, f"x3 expected 30, got {int(regs[3].value)}"
    assert int(dmem[0].value) == 30, f"dmem[0] expected 30, got {int(dmem[0].value)}"
    assert int(regs[4].value) == 30, f"x4 expected 30, got {int(regs[4].value)}"
    assert int(regs[5].value) == 42, f"x5 expected 42 (branch taken), got {int(regs[5].value)}"
    assert int(dut.pc_out.value) == 0x20, f"PC expected 0x20, got {hex(int(dut.pc_out.value))}"
