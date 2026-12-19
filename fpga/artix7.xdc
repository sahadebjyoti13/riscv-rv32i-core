# 100 MHz target clock constraint for Artix-7 synthesis & timing analysis
create_clock -period 10.000 -name sys_clk [get_ports clk]
