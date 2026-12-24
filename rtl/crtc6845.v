// Copyright (C) 2026 smojeFPGA. SPDX-License-Identifier: GPL-3.0-or-later
// Motorola 6845 / Hitachi HD46505 CRT controller, written from the datasheet
// behaviour. Non-interlaced only; cursor and light pen are not implemented
// (the New York! New York! board does not use them).
module crtc6845(
	input             clk,
	input             rst,
	input             cclk_en,   // character clock enable
	// host bus: write strobe only, the board never reads the chip
	input             wr,
	input             rs,
	input       [7:0] din,

	output reg [13:0] ma,
	output reg  [4:0] ra,
	output            de,
	output            hs,
	output            vs,
	output            hde,       // horizontal display window
	output            vde        // vertical display window
);
reg [4:0] ar;
reg [7:0] r0, r1, r2, r3;
reg [6:0] r4, r6, r7;
reg [4:0] r5, r9;
reg [5:0] r12;
reg [7:0] r13;

always @(posedge clk) begin
	if(rst) begin
		// harmless raster until the CPU programs the chip
		ar <= 0;
		r0 <= 8'd44; r1 <= 8'd32; r2 <= 8'd35; r3 <= 8'h04;
		r4 <= 7'd33; r5 <= 5'd4;  r6 <= 7'd28; r7 <= 7'd30;
		r9 <= 5'd7;  r12 <= 0;    r13 <= 0;
	end else if(wr) begin
		if(!rs) ar <= din[4:0];
		else case(ar)
			5'd0:  r0  <= din;
			5'd1:  r1  <= din;
			5'd2:  r2  <= din;
			5'd3:  r3  <= din;
			5'd4:  r4  <= din[6:0];
			5'd5:  r5  <= din[4:0];
			5'd6:  r6  <= din[6:0];
			5'd7:  r7  <= din[6:0];
			5'd9:  r9  <= din[4:0];
			5'd12: r12 <= din[5:0];
			5'd13: r13 <= din;
			default:;
		endcase
	end
end

reg  [7:0] hcc;
reg  [6:0] row;
reg        adj;                 // vertical total adjust lines
reg [13:0] ma_row;
reg  [3:0] hsw, vsw;
reg        hs_r, vs_r, vde_r, hde_r;

wire       h_end   = hcc == r0;
wire       ra_end  = ra == r9;
wire       row_end = row == r4;
wire       f_end   = adj ? (ra + 5'd1 == r5) : (ra_end & row_end & r5 == 0);
wire       h_disp_end = hcc + 8'd1 == r1;

wire [6:0] row_n = f_end ? 7'd0 : (ra_end & ~adj) ? row + 7'd1 : row;
wire [4:0] ra_n  = (f_end | (ra_end & ~adj)) ? 5'd0 : ra + 5'd1;
wire       new_row = ~f_end & ra_end & ~adj;

always @(posedge clk) begin
	if(rst) begin
		hcc <= 0; row <= 0; ra <= 0; adj <= 0; ma <= 0; ma_row <= 0;
		hsw <= 0; vsw <= 0; hs_r <= 0; vs_r <= 0; vde_r <= 1; hde_r <= 1;
	end else if(cclk_en) begin
		// horizontal
		if(h_end) begin
			hcc   <= 0;
			hde_r <= r1 != 0;
		end else begin
			hcc <= hcc + 8'd1;
			ma  <= ma + 14'd1;
			if(h_disp_end) hde_r <= 0;
		end

		if(hs_r) begin
			hsw <= hsw + 4'd1;
			if(hsw + 4'd1 == r3[3:0]) hs_r <= 0;
		end
		if(hcc + 8'd1 == r2 && !h_end && r3[3:0] != 0) begin hs_r <= 1; hsw <= 0; end

		// vertical, once per line
		if(h_end) begin
			ra  <= ra_n;
			row <= row_n;
			if(f_end) begin
				adj    <= 0;
				ma_row <= {r12, r13};
				ma     <= {r12, r13};
				vde_r  <= r6 != 0;
			end else begin
				if(ra_end & row_end & ~adj) adj <= 1;
				if(new_row) begin
					ma_row <= ma_row + {6'd0, r1};
					ma     <= ma_row + {6'd0, r1};
					if(row_n == r6) vde_r <= 0;
				end else ma <= ma_row;
			end

			if(vs_r) begin
				vsw <= vsw + 4'd1;
				if(vsw + 4'd1 == r3[7:4]) vs_r <= 0;   // 0 = 16 lines
			end
			if((f_end | new_row) && row_n == r7) begin vs_r <= 1; vsw <= 0; end
		end
	end
end

assign hde = hde_r;
assign vde = vde_r;
assign de  = hde_r & vde_r;
assign hs  = hs_r;
assign vs  = vs_r;
endmodule
