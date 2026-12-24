// Copyright (C) 2026 smojeFPGA. SPDX-License-Identifier: GPL-3.0-or-later
// 50 MHz -> 44.8 MHz (video) and 22.4 MHz (system).
// Integer PLL: 50 / 5 * 112 = 1120 MHz VCO, / 25 and / 50.
`timescale 1ns/10ps
module pll(
	input  wire refclk,
	input  wire rst,
	output wire outclk_0,
	output wire outclk_1,
	output wire locked
);
// the pll_inst level is needed: sys_top.sdc matches *|pll|pll_inst|altera_pll_i|*
pll_0002 pll_inst(.refclk(refclk), .rst(rst), .outclk_0(outclk_0), .outclk_1(outclk_1), .locked(locked));
endmodule

module pll_0002(
	input  wire refclk,
	input  wire rst,
	output wire outclk_0,
	output wire outclk_1,
	output wire locked
);
altera_pll #(
	.fractional_vco_multiplier("false"),
	.reference_clock_frequency("50.0 MHz"),
	.operation_mode("direct"),
	.number_of_clocks(2),
	.output_clock_frequency0("44.800000 MHz"), .phase_shift0("0 ps"), .duty_cycle0(50),
	.output_clock_frequency1("22.400000 MHz"), .phase_shift1("0 ps"), .duty_cycle1(50),
	.pll_type("General"),
	.pll_subtype("General")
) altera_pll_i (
	.rst(rst), .outclk({outclk_1, outclk_0}), .locked(locked), .fboutclk(), .fbclk(1'b0), .refclk(refclk)
);
endmodule
