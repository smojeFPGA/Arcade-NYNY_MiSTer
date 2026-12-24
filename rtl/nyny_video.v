// Copyright (C) 2026 smojeFPGA. SPDX-License-Identifier: GPL-3.0-or-later
// New York! New York! video: two 256x224x1 bitmaps with per-character colour
// plus an LFSR star field. Bitmap and colour RAM live here.
module nyny_video(
	input             clk,
	input             rst,
	input             ce_pix,        // 5.6 MHz
	// main CPU
	input      [15:0] cpu_a,
	input       [7:0] cpu_d,
	input             cpu_we,        // one-clock write strobe
	output      [7:0] ram_q,
	input             crtc_wr,
	// control
	input             flipscreen,
	input             flipchars,
	input             star_en,
	input      [11:0] star_delay,

	output            crtc_de,       // raw DE, feeds the 74LS123
	output reg  [2:0] rgb,           // {R,G,B}
	output reg        hblank,
	output reg        vblank,
	output reg        hsync,
	output reg        vsync
);

reg  [2:0] pcnt;
wire       cclk_en = ce_pix & (pcnt == 3'd7);
always @(posedge clk) if(rst) pcnt <= 0; else if(ce_pix) pcnt <= pcnt + 3'd1;

wire [13:0] ma;
wire  [4:0] ra;
wire        hs, vs, hde, vde;

crtc6845 u_crtc(
	.clk(clk), .rst(rst), .cclk_en(cclk_en), .wr(crtc_wr), .rs(cpu_a[0]), .din(cpu_d),
	.ma(ma), .ra(ra), .de(crtc_de), .hs(hs), .vs(vs), .hde(hde), .vde(vde)
);

// the MA / RA lines reach the memories this way
wire [13:0] va = {ma[10:5], ra[2:0], ma[4:0]} ^ {14{flipscreen}};

// ---- memories. A13=0: bitmaps, A13=1 & A15=0: colour. A14 selects the plane
wire       sel_bmp = ~cpu_a[13];
wire       sel_col =  cpu_a[13] & ~cpu_a[15];
wire [7:0] b1_q, b2_q, c1_q, c2_q;
wire [7:0] b1_v, b2_v, c1_v, c2_v;

dpram #(14) u_bmp1(.clk(clk), .a_addr({cpu_a[15],cpu_a[12:0]}), .a_d(cpu_d), .a_we(cpu_we & sel_bmp & ~cpu_a[14]), .a_q(b1_q),
	.b_addr(va), .b_d(8'd0), .b_we(1'b0), .b_q(b1_v));
dpram #(14) u_bmp2(.clk(clk), .a_addr({cpu_a[15],cpu_a[12:0]}), .a_d(cpu_d), .a_we(cpu_we & sel_bmp &  cpu_a[14]), .a_q(b2_q),
	.b_addr(va), .b_d(8'd0), .b_we(1'b0), .b_q(b2_v));
dpram #(13) u_col1(.clk(clk), .a_addr(cpu_a[12:0]), .a_d(cpu_d), .a_we(cpu_we & sel_col & ~cpu_a[14]), .a_q(c1_q),
	.b_addr(va[12:0]), .b_d(8'd0), .b_we(1'b0), .b_q(c1_v));
dpram #(13) u_col2(.clk(clk), .a_addr(cpu_a[12:0]), .a_d(cpu_d), .a_we(cpu_we & sel_col &  cpu_a[14]), .a_q(c2_q),
	.b_addr(va[12:0]), .b_d(8'd0), .b_we(1'b0), .b_q(c2_v));

assign ram_q = cpu_a[13] ? (cpu_a[14] ? c2_q : c1_q) : (cpu_a[14] ? b2_q : b1_q);

// ---- pixel shifters, loaded at the end of the character that addressed them
reg [7:0] sh1, sh2;
reg [2:0] col1, col2;            // {B,G,R}
reg       hde_s, vde_s, hs_s, vs_s;
always @(posedge clk) if(ce_pix) begin
	if(pcnt == 3'd7) begin
		sh1  <= b1_v;
		sh2  <= b2_v;
		// there is no colour RAM behind the upper half: always pen 0
		col1 <= va[13] ? 3'd0 : c1_v[2:0];
		col2 <= va[13] ? 3'd0 : c2_v[2:0];
		{hde_s, vde_s, hs_s, vs_s} <= {hde, vde, hs, vs};
	end else begin
		sh1 <= flipchars ? {sh1[6:0], 1'b0} : {1'b0, sh1[7:1]};
		sh2 <= flipchars ? {sh2[6:0], 1'b0} : {1'b0, sh2[7:1]};
	end
end
wire bit1 = flipchars ? sh1[7] : sh1[0];
wire bit2 = flipchars ? sh2[7] : sh2[0];
wire [2:0] pen = bit1 ? col1 : bit2 ? col2 : 3'd0;   // plane 1 has priority

// ---- stars
reg [15:0] lfsr;
reg [11:0] dly;
reg  [7:0] px, py;
reg        vis_d;
wire       vis  = hde_s & vde_s;
wire       star = star_en & (pen == 0) & ~lfsr[15] & (&lfsr[7:0]) & (py[0] ^ px[3]);
wire [2:0] spen = {lfsr[12], lfsr[10], lfsr[8]};
wire [2:0] opix = star ? spen : pen;

always @(posedge clk) begin
	if(rst) begin
		lfsr <= 0; dly <= 0; px <= 0; py <= 0; vis_d <= 0;
	end else if(ce_pix) begin
		vis_d <= vis;
		if(vis) begin
			px <= px + 8'd1;
			if(dly == 0) lfsr <= {lfsr[14:0], ~lfsr[15] ^ lfsr[2]};
			else         dly  <= dly - 12'd1;
		end else begin
			px <= 0;
			if(vis_d) py <= py + 8'd1;
		end
		if(~vde_s) begin py <= 0; dly <= star_delay; end
	end
end

always @(posedge clk) if(ce_pix) begin
	rgb    <= vis ? {opix[0], opix[1], opix[2]} : 3'd0;
	hblank <= ~hde_s;
	vblank <= ~vde_s;
	hsync  <= hs_s;
end

// The games end up with R7 = 26 and 28 rows displayed, so the raw VSYNC starts
// inside the picture (line 208 of 224). Move it 16 lines down, never earlier
// than the first blanked line, and make it 4 lines long.
reg       vs_l, hb_l;
reg [4:0] vsd;                   // lines left before the pulse
reg       vs_pend;
reg [2:0] vsw;
always @(posedge clk) begin
	if(rst) begin vs_l <= 0; hb_l <= 0; vsd <= 0; vs_pend <= 0; vsw <= 0; vsync <= 0; end
	else if(ce_pix) begin
		hb_l <= hs_s;
		if(hs_s & ~hb_l) begin   // once per line
			vs_l <= vs_s;
			if(vs_s & ~vs_l) begin vsd <= 5'd15; vs_pend <= 1; end
			else if(vsd != 0) vsd <= vsd - 5'd1;
			else if(vs_pend & ~vde_s) begin vs_pend <= 0; vsync <= 1; vsw <= 3'd3; end
			else if(vsw != 0) vsw <= vsw - 3'd1;
			else vsync <= 0;
		end
	end
end
endmodule
