import random
import cocotb
from cocotb.triggers import Timer

def to_signed32(val):
    val &= 0xFFFFFFFF
    return val - 0x100000000 if val & 0x80000000 else val

def golden_alu(a, b, op):
    a &= 0xFFFFFFFF
    b &= 0xFFFFFFFF
    shamt = b & 0x1F
    if op == 0:   res = (a + b) & 0xFFFFFFFF
    elif op == 1: res = (a - b) & 0xFFFFFFFF
    elif op == 2: res = (a << shamt) & 0xFFFFFFFF
    elif op == 3: res = 1 if to_signed32(a) < to_signed32(b) else 0
    elif op == 4: res = 1 if a < b else 0
    elif op == 5: res = a ^ b
    elif op == 6: res = a >> shamt
    elif op == 7: res = (to_signed32(a) >> shamt) & 0xFFFFFFFF
    elif op == 8: res = a | b
    elif op == 9: res = a & b
    else:         res = 0
    zero = 1 if res == 0 else 0
    return res, zero

@cocotb.test()
async def test_alu_randomized(dut):
    """Test all 10 ALU operations across 500 random edge-case vectors."""
    edge_cases = [0, 1, 0xFFFFFFFF, 0x7FFFFFFF, 0x80000000]
    
    for i in range(500):
        a = random.choice(edge_cases) if i < 50 else random.getrandbits(32)
        b = random.choice(edge_cases) if i < 50 else random.getrandbits(32)
        op = i % 10

        dut.a.value = a
        dut.b.value = b
        dut.alu_ctrl.value = op
        await Timer(2, units="ns")

        exp_res, exp_zero = golden_alu(a, b, op)
        got_res = int(dut.result.value)
        got_zero = int(dut.zero.value)

        assert got_res == exp_res, f"Op {op}: a={hex(a)}, b={hex(b)} -> Got {hex(got_res)}, Expected {hex(exp_res)}"
        assert got_zero == exp_zero, f"Zero flag mismatch on op {op}"
