// Copyright (C) 2026 smojeFPGA. SPDX-License-Identifier: GPL-3.0-or-later
// New York! New York! sound: two 6802s, three AY-3-8910s and an 8-bit DAC
module nyny_sound(
	input                    clk,
	input                    rst,
	input                    cen4,        // 4 MHz (both crystals)
	input                    cen1,        // 1 MHz (AY-3-8910)
	// from the main board
	input              [7:0] cmd1,
	input                    cmd1_wr,
	output reg         [7:0] answer,
	output reg               answer_wr,
	input              [7:0] pia_b,       // PIA2 port B: [7] CPU2 IRQ (active low), [6:5] data
	input              [7:0] sw1, sw2, sw3,
	input                    music_low,   // 0: MAME balance, 1: quieter AY3
	// ROM download
	input             [14:0] dl_addr,
	input              [7:0] dl_data,
	input                    dl_wr,

	output reg signed [15:0] audio
);

wire [15:0] a2;
wire  [7:0] do2;
wire        rw2, q2, x2;

// ------------------------------------------------------------------ CPU 1
wire [15:0] a1;
wire  [7:0] do1;
wire        rw1, q1, x1, vma1;
reg   [7:0] di1;
reg         irq1, q1_d;
wire        stb1 = q1_d & ~q1;         // once per E cycle, address and data stable

m6800sv #(.MODEL("MC6802")) u_cpu1(
	.clk(clk), .cen4(cen4), .reset_n(~rst), .halt_n(1'b1), .mr(1'b1), .re(1'b1),
	.irq_n(~irq1), .nmi_n(1'b1), .d(di1), .a(a1), .dout(do1), .rw(rw1), .vma(vma1), .ba(), .e(), .q(q1), .x_cs(x1),
	.rom_a(), .rom_d(8'hFF), .p1_in(8'hFF), .p2_in(5'h1F), .p3_in(8'hFF), .p4_in(8'hFF), .is3_n(1'b1),
	.p1_out(), .p1_ddr(), .p2_out(), .p2_ddr(), .p3_out(), .p3_ddr(), .p4_out(), .p4_ddr(), .os3_n(), .mode()
);

// A15 is not decoded
wire lat1_cs = x1 & a1[14:12] == 3'd1;
wire sw3_cs  = x1 & a1[14:12] == 3'd2;
wire ay_cs   = x1 & a1[14:12] == 3'd3;
wire rom1_cs = x1 & a1[14] & (a1[13:12] != 2'd0);

reg  [7:0] lat1;
always @(posedge clk) begin
	q1_d      <= q1;
	answer_wr <= 0;
	if(rst) begin
		lat1 <= 0; irq1 <= 0; answer <= 0;
	end else begin
		// the request is held until the CPU fetches the IRQ vector
		if(stb1 & vma1 & rw1 & a1 == 16'hFFF8) irq1 <= 0;
		if(cmd1_wr) begin lat1 <= cmd1; irq1 <= 1; end
		if(stb1 & lat1_cs & ~rw1) begin answer <= do1; answer_wr <= 1; end
	end
end

wire [7:0] rom1_q, rom2_q;
wire [14:0] dl1 = dl_addr - 15'h3000;    // 3800-4FFF -> 0800-1FFF
sdpram #(13) u_rom1(.clk(clk), .w_addr(dl1[12:0]), .w_d(dl_data), .w_we(dl_wr & dl_addr >= 15'h3800 & dl_addr < 15'h5000),
	.r_addr({a1[13:12], a1[10:0]}), .r_q(rom1_q));
sdpram #(11) u_rom2(.clk(clk), .w_addr(dl_addr[10:0]), .w_d(dl_data), .w_we(dl_wr & dl_addr >= 15'h5000 & dl_addr < 15'h5800),
	.r_addr(a2[10:0]), .r_q(rom2_q));

wire [7:0] ay1_q, ay2_q, ay3_q;
always @* begin
	di1 = 8'h00;
	if(lat1_cs) di1 = lat1;
	if(sw3_cs)  di1 = sw3;
	if(ay_cs)   di1 = a1[1:0] == 2'd0 ? ay1_q : a1[1:0] == 2'd2 ? ay2_q : 8'h00;
	if(rom1_cs) di1 = rom1_q;
end

// ------------------------------------------------------------------ CPU 2
reg         q2_d;
wire        stb2 = q2_d & ~q2;
always @(posedge clk) q2_d <= q2;
wire        lat2_cs = x2 & a2[14:12] == 3'd1;
wire        ay3_cs  = x2 & a2[14:12] == 3'd2;
wire        rom2_cs = x2 & a2[14:12] == 3'd7;
wire  [7:0] di2 = lat2_cs ? {6'd0, pia_b[6:5]} : (ay3_cs & ~a2[0]) ? ay3_q : rom2_cs ? rom2_q : 8'h00;

m6800sv #(.MODEL("MC6802")) u_cpu2(
	.clk(clk), .cen4(cen4), .reset_n(~rst), .halt_n(1'b1), .mr(1'b1), .re(1'b1),
	.irq_n(pia_b[7]), .nmi_n(1'b1), .d(di2), .a(a2), .dout(do2), .rw(rw2), .vma(), .ba(), .e(), .q(q2), .x_cs(x2),
	.rom_a(), .rom_d(8'hFF), .p1_in(8'hFF), .p2_in(5'h1F), .p3_in(8'hFF), .p4_in(8'hFF), .is3_n(1'b1),
	.p1_out(), .p1_ddr(), .p2_out(), .p2_ddr(), .p3_out(), .p3_ddr(), .p4_out(), .p4_ddr(), .os3_n(), .mode()
);

// ------------------------------------------------------------------ AY-3-8910s
// A0=0: data, A0=1: address latch. Reads are only decoded with A0=0.
wire ay1_wr = stb1 & ay_cs & ~rw1 & ~a1[1];
wire ay2_wr = stb1 & ay_cs & ~rw1 &  a1[1];
wire ay3_wr = stb2 & ay3_cs & ~rw2;

wire [9:0] snd1, snd2, snd3;
wire [7:0] pa1, pb1;
wire       pa1_oe, pb1_oe;

jt49_bus u_ay1(.rst_n(~rst), .clk(clk), .clk_en(cen1), .bdir(ay1_wr), .bc1(ay1_wr ? a1[0] : (ay_cs & rw1 & a1[1:0] == 2'd0)),
	.din(do1), .sel(1'b1), .dout(ay1_q), .sound(snd1), .A(), .B(), .C(), .sample(),
	.IOA_in(8'hFF), .IOA_out(pa1), .IOA_oe(pa1_oe), .IOB_in(8'hFF), .IOB_out(pb1), .IOB_oe(pb1_oe));
jt49_bus u_ay2(.rst_n(~rst), .clk(clk), .clk_en(cen1), .bdir(ay2_wr), .bc1(ay2_wr ? a1[0] : (ay_cs & rw1 & a1[1:0] == 2'd2)),
	.din(do1), .sel(1'b1), .dout(ay2_q), .sound(snd2), .A(), .B(), .C(), .sample(),
	.IOA_in(sw2), .IOA_out(), .IOA_oe(), .IOB_in(sw1), .IOB_out(), .IOB_oe());
jt49_bus u_ay3(.rst_n(~rst), .clk(clk), .clk_en(cen1), .bdir(ay3_wr), .bc1(ay3_wr ? a2[0] : (ay3_cs & rw2 & ~a2[0])),
	.din(do2), .sel(1'b1), .dout(ay3_q), .sound(snd3), .A(), .B(), .C(), .sample(),
	.IOA_in(8'hFF), .IOA_out(), .IOA_oe(), .IOB_in(8'hFF), .IOB_out(), .IOB_oe());

// ------------------------------------------------------------------ DAC and mix
// AY1 port A bit 3 low enables the DAC on port B
wire       dac_en = pa1_oe & ~pa1[3];
wire [7:0] dac    = dac_en ? (pb1_oe ? pb1 : 8'hFF) : 8'h80;

// Balance measured against MAME (AY1 / AY2 0.25, AY3 0.1, DAC 0.25); the output stage doubles it
reg [15:0] mix;
always @(posedge clk) mix <= {3'd0, snd1, 3'd0} + {3'd0, snd2, 3'd0} + (music_low == 0 ? ({6'd0, snd3} * 16'd3) : ({6'd0, snd3} * 16'd2)) + ({8'd0, dac} * 16'd29);

// DC removal, tau = 2^16 / 1 MHz = 65 ms (2.4 Hz)
reg         [31:0] dc;
wire signed [16:0] ac = {1'b0, mix} - {1'b0, dc[31:16]};
always @(posedge clk) begin
	if(rst) begin dc <= 0; audio <= 0; end
	else if(cen1) begin
		dc    <= dc + {{15{ac[16]}}, ac};
		audio <= (&ac[16:14] | ~|ac[16:14]) ? {ac[14:0], 1'b0} : {ac[16], {15{~ac[16]}}};
	end
end
endmodule
