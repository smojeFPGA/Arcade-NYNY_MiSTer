// Copyright (C) 2026 smojeFPGA. SPDX-License-Identifier: GPL-3.0-or-later
// New York! New York! / Waga Seishun no Arcadia (Sigma, 1980-82)
// Board logic after MAME's sigma/nyny.cpp (BSD-3-Clause, Darren Olafson, Zsolt Vasvari)
module nyny(
	input                clk,           // 22.4 MHz = 2 x 11.2 MHz crystal
	input                rst,
	input                pause,

	// inputs, active high
	input          [7:0] in0,           // {-, start2, start1, fire2, fire1, test, service, coin}
	input          [7:0] in1,           // {----, right1, left1, left2, right2}
	input                crosshatch,
	input                music_low,     // OSD option: quieter music (AY3)
	input          [7:0] sw1, sw2, sw3,

	// ROM download: main 0000-37FF, audio 1 3800-4FFF, audio 2 5000-57FF
	input         [14:0] dl_addr,
	input          [7:0] dl_data,
	input                dl_wr,

	// NVRAM second port
	input          [7:0] nv_addr,
	input          [7:0] nv_din,
	input                nv_we,
	output         [7:0] nv_dout,

	output               ce_pix,
	output         [2:0] rgb,           // {R,G,B}
	output               hblank, vblank, hsync, vsync,
	output signed [15:0] audio
);

// ------------------------------------------------------------------ clock enables
reg [1:0] div;
always @(posedge clk) if(rst) div <= 0; else div <= div + 2'd1;
assign ce_pix = div == 2'd0;                       // 5.6 MHz
wire   cen_m  = div == 2'd2 & ~pause;              // 5.6 MHz, E = 1.4 MHz

reg [4:0] sacc;                                    // 22.4 * 5/28 = 4 MHz
reg       cen4;
reg [1:0] s4;
reg       cen1;
always @(posedge clk) begin
	cen4 <= 0; cen1 <= 0;
	if(rst) begin sacc <= 0; s4 <= 0; end
	else if(~pause) begin
		if(sacc >= 5'd23) begin
			sacc <= sacc - 5'd23; cen4 <= 1;
			s4 <= s4 + 2'd1; cen1 <= s4 == 0;
		end else sacc <= sacc + 5'd5;
	end
end

// ------------------------------------------------------------------ main CPU
wire [15:0] a;
wire  [7:0] dout;
wire        rw, q, ba, bs;
reg   [7:0] din;
reg         q_d;
always @(posedge clk) q_d <= q;
wire        stb = q_d & ~q;                        // once per E cycle, address and data stable
wire        we  = stb & ~rw;

wire pia1_irqa, pia1_irqb, pia2_irqa, pia2_irqb;
reg  ans_irq;

m6809sv #(.MODEL("MC6809")) u_cpu(
	.clk(clk), .cen4(cen_m), .e_in(1'b0), .q_in(1'b0), .reset_n(~rst), .halt_n(1'b1), .nmi_n(1'b1),
	.firq_n(~pia2_irqa), .irq_n(~(pia1_irqa | pia1_irqb | pia2_irqb | ans_irq)),
	.mrdy(1'b1), .dmabreq_n(1'b1), .tsc(1'b0), .d(din), .a(a), .dout(dout), .rw(rw), .ba(ba), .bs(bs),
	.e(), .q(q), .lic(), .avma(), .busy(), .drive()
);

wire io      = a[15:11] == 5'b10100;               // A000-A7FF
wire nv_cs   = io & a[10:8] == 3'd0;
wire crtc_cs = io & a[10:8] == 3'd1;
wire pia_cs  = io & a[10:8] == 3'd2;
wire snd_cs  = io & a[10:8] == 3'd3;
wire rom_cs  = a[15] & a[13] & ~io;                // A800-BFFF, E000-FFFF
wire ram_cs  = ~a[13] | ~a[15];

wire [7:0] ram_q, rom_q, nv_q, pia1_q, pia2_q, answer;
wire       answer_wr;

wire [14:0] dlm = dl_addr + 15'h0800;
sdpram #(14) u_rom(.clk(clk), .w_addr(dlm[13:0]), .w_d(dl_data), .w_we(dl_wr & dl_addr < 15'h3800),
	.r_addr({a[14], a[12:0]}), .r_q(rom_q));

dpram #(8) u_nvram(.clk(clk), .a_addr(a[7:0]), .a_d(dout), .a_we(we & nv_cs), .a_q(nv_q),
	.b_addr(nv_addr), .b_d(nv_din), .b_we(nv_we), .b_q(nv_dout));

always @* begin
	din = 8'h00;
	if(ram_cs)          din = ram_q;
	if(rom_cs)          din = rom_q;
	if(nv_cs)           din = nv_q;
	if(pia_cs & a[2])   din = pia1_q;
	if(pia_cs & a[3])   din = pia2_q;
	if(snd_cs)          din = answer;
end

// the answer IRQ is held until the CPU acknowledges an IRQ (vector FFF8)
always @(posedge clk) begin
	if(rst) ans_irq <= 0;
	else begin
		if(stb & bs & ~ba & a == 16'hFFF8) ans_irq <= 0;
		if(answer_wr) ans_irq <= 1;
	end
end

// ------------------------------------------------------------------ PIAs
wire [7:0] p2a_o, p2a_oe, p2b_o, p2b_oe;
wire       ca2_o, ca2_oe, cb2_o, cb2_oe;
wire       crtc_de;
reg [10:0] mono;
reg        de_d;
wire       vb_mono = mono != 0;

pia6821 u_pia1(
	.clk(clk), .rst(rst), .ce(stb), .cs(pia_cs & a[2]), .rw(rw), .rs(a[1:0]), .din(dout), .dout(pia1_q),
	.irqa(pia1_irqa), .irqb(pia1_irqb),
	.pa_i(in0), .pa_pins(1'b0), .pa_o(), .pa_oe(), .ca1(in0[0]), .ca2_i(in0[1]), .ca2_o(), .ca2_oe(),
	.pb_i(in1), .pb_o(), .pb_oe(), .cb1(~crosshatch), .cb2_i(1'b0), .cb2_o(), .cb2_oe()
);

// RS0 and RS1 are swapped on this one
pia6821 u_pia2(
	.clk(clk), .rst(rst), .ce(stb), .cs(pia_cs & a[3]), .rw(rw), .rs({a[0], a[1]}), .din(dout), .dout(pia2_q),
	.irqa(pia2_irqa), .irqb(pia2_irqb),
	.pa_i(8'h00), .pa_pins(1'b0), .pa_o(p2a_o), .pa_oe(p2a_oe), .ca1(vb_mono), .ca2_i(1'b0), .ca2_o(ca2_o), .ca2_oe(ca2_oe),
	.pb_i(8'h00), .pb_o(p2b_o), .pb_oe(p2b_oe), .cb1(1'b0), .cb2_i(1'b0), .cb2_o(cb2_o), .cb2_oe(cb2_oe)
);

wire [7:0] p2a = p2a_o & p2a_oe;
wire [7:0] p2b = p2b_o & p2b_oe;
wire       flipscreen = ca2_oe & ~ca2_o;
wire       flipchars  = cb2_oe &  cb2_o;

// 74LS123: retriggered by the end of every active line, 0.32 * 22k * 10nF * (1 + 0.7/22) = 72.6 us.
// A line is shorter than that, so CA1 only falls in vertical blank.
always @(posedge clk) begin
	de_d <= crtc_de;
	if(rst) mono <= 0;
	else if(de_d & ~crtc_de) mono <= 11'd1627;
	else if(vb_mono) mono <= mono - 11'd1;
end

nyny_video u_video(
	.clk(clk), .rst(rst), .ce_pix(ce_pix),
	.cpu_a(a), .cpu_d(dout), .cpu_we(we), .ram_q(ram_q), .crtc_wr(we & crtc_cs),
	.flipscreen(flipscreen), .flipchars(flipchars), .star_en(p2b[4]), .star_delay({p2b[3:0], p2a}),
	.crtc_de(crtc_de), .rgb(rgb), .hblank(hblank), .vblank(vblank), .hsync(hsync), .vsync(vsync)
);

nyny_sound u_sound(
	.clk(clk), .rst(rst), .cen4(cen4), .cen1(cen1),
	.cmd1(dout), .cmd1_wr(we & snd_cs), .answer(answer), .answer_wr(answer_wr), .pia_b(p2b),
	.sw1(sw1), .sw2(sw2), .sw3(sw3), .music_low(music_low),
	.dl_addr(dl_addr), .dl_data(dl_data), .dl_wr(dl_wr), .audio(audio)
);
endmodule
