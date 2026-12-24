// Copyright (C) 2026 smojeFPGA. SPDX-License-Identifier: GPL-3.0-or-later
// RAM de doble puerto, un solo reloj (inferible como M10K)
module dpram #(parameter AW=13, DW=8)(
	input               clk,
	input      [AW-1:0] a_addr,
	input      [DW-1:0] a_d,
	input               a_we,
	output reg [DW-1:0] a_q,
	input      [AW-1:0] b_addr,
	input      [DW-1:0] b_d,
	input               b_we,
	output reg [DW-1:0] b_q
);
reg [DW-1:0] ram[0:(1<<AW)-1];
always @(posedge clk) if(a_we) begin ram[a_addr] <= a_d; a_q <= a_d; end else a_q <= ram[a_addr];
always @(posedge clk) if(b_we) begin ram[b_addr] <= b_d; b_q <= b_d; end else b_q <= ram[b_addr];
endmodule

// RAM/ROM con un puerto de escritura y otro de lectura
module sdpram #(parameter AW=13, DW=8)(
	input               clk,
	input      [AW-1:0] w_addr,
	input      [DW-1:0] w_d,
	input               w_we,
	input      [AW-1:0] r_addr,
	output reg [DW-1:0] r_q
);
reg [DW-1:0] ram[0:(1<<AW)-1];
always @(posedge clk) begin
	if(w_we) ram[w_addr] <= w_d;
	r_q <= ram[r_addr];
end
endmodule
