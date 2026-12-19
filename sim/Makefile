SIM ?= verilator
TOPLEVEL_LANG ?= verilog
EXTRA_ARGS += --trace --trace-fst --trace-structs -Wall

PWD := $(shell pwd)
RTL_DIR := $(PWD)/../rtl
export PYTHONPATH := $(PWD)/../tb:$(PYTHONPATH)

BASE_SRCS := $(RTL_DIR)/alu.sv $(RTL_DIR)/reg_file.sv $(RTL_DIR)/imm_gen.sv \
             $(RTL_DIR)/control_unit.sv $(RTL_DIR)/imem.sv $(RTL_DIR)/dmem.sv
PIPE_SRCS := $(BASE_SRCS) $(RTL_DIR)/hazard_unit.sv $(RTL_DIR)/custom_mac.sv \
             $(RTL_DIR)/riscv_pipelined.sv

include $(shell cocotb-config --makefiles)/Makefile.sim

.PHONY: test_alu test_reg test_imm all_m1 test_cpu test_pipe test_mac

test_alu:
	$(MAKE) SIM=$(SIM) SIM_BUILD=sim_build_alu TOPLEVEL=alu MODULE=test_alu VERILOG_SOURCES=$(RTL_DIR)/alu.sv

test_reg:
	$(MAKE) SIM=$(SIM) SIM_BUILD=sim_build_reg TOPLEVEL=reg_file MODULE=test_reg_file VERILOG_SOURCES=$(RTL_DIR)/reg_file.sv

test_imm:
	$(MAKE) SIM=$(SIM) SIM_BUILD=sim_build_imm TOPLEVEL=imm_gen MODULE=test_imm_gen VERILOG_SOURCES=$(RTL_DIR)/imm_gen.sv

all_m1: test_alu test_reg test_imm

test_cpu:
	$(MAKE) SIM=$(SIM) SIM_BUILD=sim_build_cpu TOPLEVEL=riscv_single_cycle MODULE=test_single_cycle VERILOG_SOURCES="$(BASE_SRCS) $(RTL_DIR)/riscv_single_cycle.sv"

test_pipe:
	$(MAKE) SIM=$(SIM) SIM_BUILD=sim_build_pipe TOPLEVEL=riscv_pipelined MODULE=test_pipelined VERILOG_SOURCES="$(PIPE_SRCS)"

test_mac:
	$(MAKE) SIM=$(SIM) SIM_BUILD=sim_build_mac TOPLEVEL=riscv_pipelined MODULE=test_mac VERILOG_SOURCES="$(PIPE_SRCS)" EXTRA_ARGS+='-GMEM_FILE=\"program_mac.hex\"'
