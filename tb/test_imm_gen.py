import cocotb
from cocotb.triggers import Timer

@cocotb.test()
async def test_imm_formats(dut):
    """Verify sign extension for I, S, B, U, and J instruction encodings."""
    # 1. I-type: addi x1, x0, -15  -> 0xff100093
    dut.instr.value = 0xFF100093
    await Timer(2, units="ns")
    assert int(dut.imm_out.value) == 0xFFFFFFF1

    # 2. S-type: sw x2, -4(x1) -> 0xfe20ae23
    dut.instr.value = 0xFE20AE23
    await Timer(2, units="ns")
    assert int(dut.imm_out.value) == 0xFFFFFFFC

    # 3. B-type: beq x1, x2, -8 -> 0xfe208ce3
    dut.instr.value = 0xFE208CE3
    await Timer(2, units="ns")
    assert int(dut.imm_out.value) == 0xFFFFFFF8

    # 4. U-type: lui x1, 0x12345 -> 0x123450b7
    dut.instr.value = 0x123450B7
    await Timer(2, units="ns")
    assert int(dut.imm_out.value) == 0x12345000

    # 5. J-type: jal x1, -16 -> 0xff1ff0ef
    dut.instr.value = 0xFF1FF0EF
    await Timer(2, units="ns")
    assert int(dut.imm_out.value) == 0xFFFFFFF0
