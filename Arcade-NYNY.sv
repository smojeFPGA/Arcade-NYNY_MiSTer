//============================================================================
//  Arcade: New York! New York! / Waga Seishun no Arcadia (Sigma, 1980-1982)
//  for MiSTer
//
//  Copyright (C) 2026 smojeFPGA
//
//  This program is free software; you can redistribute it and/or modify it
//  under the terms of the GNU General Public License as published by the Free
//  Software Foundation; either version 3 of the License, or (at your option)
//  any later version.
//============================================================================

module emu
(
	`include "sys/emu_ports.vh"
);

assign ADC_BUS  = 'Z;
assign USER_OUT = '1;
assign {UART_RTS, UART_TXD, UART_DTR} = 0;
assign {SD_SCK, SD_MOSI, SD_CS} = 'Z;
assign {SDRAM_DQ, SDRAM_A, SDRAM_BA, SDRAM_CLK, SDRAM_CKE, SDRAM_DQML, SDRAM_DQMH, SDRAM_nWE, SDRAM_nCAS, SDRAM_nRAS, SDRAM_nCS} = 'Z;

assign VGA_F1 = 0;
assign VGA_SCALER  = 0;
assign VGA_DISABLE = 0;
assign FB_FORCE_BLANK = 0;
assign HDMI_FREEZE = 0;
assign HDMI_BLACKOUT = 0;
assign HDMI_BOB_DEINT = 0;

assign LED_DISK  = 0;
assign LED_POWER = 0;
assign BUTTONS   = 0;

`include "build_id.v"
localparam CONF_STR = {
	"NYNY;;",
	"O[2:1],Aspect ratio,Original,Full Screen,[ARC1],[ARC2];",
	"H0O[3],Orientation,Vert,Horz;",
	"H0O[4],Flip image,Off,On;",
	"O[7:5],Scandoubler Fx,None,HQ2x,CRT 25%,CRT 50%,CRT 75%;",
	"-;",
	"DIP;",
	"-;",
	"O[8],Pause when OSD is open,Off,On;",
	"O[9],Autosave NVRAM,Off,On;",
	"O[11],Music volume,Normal,Low;",
	"T[10],Crosshatch test;",
	"-;",
	"R[0],Reset;",
	"J1,Fire,Coin,Start 1P,Start 2P,Pause,Service Coin,Test;",
	"jn,A,Select,Start,R,L;",
	"V,v",`BUILD_DATE
};

////////////////////   CLOCKS   ///////////////////

wire clk_sys, clk_vid, pll_locked;
pll pll(.refclk(CLK_50M), .rst(1'b0), .outclk_0(clk_vid), .outclk_1(clk_sys), .locked(pll_locked));

////////////////////   HPS   //////////////////////

wire [127:0] status;
wire   [1:0] buttons;
wire         forced_scandoubler, direct_video, video_rotated;
wire  [21:0] gamma_bus;
wire         ioctl_download, ioctl_upload, ioctl_upload_req, ioctl_wr;
wire   [7:0] ioctl_index, ioctl_dout, ioctl_din;
wire  [26:0] ioctl_addr;
wire  [31:0] joystick_0, joystick_1;
wire  [10:0] ps2_key;

hps_io #(.CONF_STR(CONF_STR)) hps_io
(
	.clk_sys(clk_sys),
	.HPS_BUS(HPS_BUS),
	.EXT_BUS(),
	.gamma_bus(gamma_bus),
	.direct_video(direct_video),
	.video_rotated(video_rotated),
	.forced_scandoubler(forced_scandoubler),
	.buttons(buttons),
	.status(status),
	.status_menumask({15'd0, direct_video}),

	.ioctl_download(ioctl_download),
	.ioctl_upload(ioctl_upload),
	.ioctl_upload_req(ioctl_upload_req),
	.ioctl_upload_index(8'd4),
	.ioctl_wr(ioctl_wr),
	.ioctl_addr(ioctl_addr),
	.ioctl_dout(ioctl_dout),
	.ioctl_din(ioctl_din),
	.ioctl_index(ioctl_index),

	.joystick_0(joystick_0),
	.joystick_1(joystick_1),
	.ps2_key(ps2_key)
);

assign LED_USER = ioctl_download;

// DIP switches (MRA <switches>, index 254)
reg [7:0] sw[3];
initial begin sw[0] = 8'h83; sw[1] = 8'hC3; sw[2] = 8'h00; end
always @(posedge clk_sys)
	if(ioctl_wr && ioctl_index == 8'd254 && ioctl_addr < 27'd3) sw[ioctl_addr[1:0]] <= ioctl_dout;

wire rom_dl = ioctl_download && ioctl_index == 8'd0;
wire nv_dl  = ioctl_download && ioctl_index == 8'd4;
wire reset  = RESET | status[0] | buttons[1] | rom_dl | nv_dl | ~pll_locked;

////////////////////   INPUTS   ///////////////////

reg  k_left, k_right, k_fire, k_coin, k_st1, k_st2, k_svc, k_test, k_pause, k_cross;
reg  k_left2, k_right2, k_fire2;
always @(posedge clk_sys) begin
	reg old_stb;
	old_stb <= ps2_key[10];
	if(old_stb != ps2_key[10]) case(ps2_key[8:0])
		9'h16B: k_left   <= ps2_key[9];  // left
		9'h174: k_right  <= ps2_key[9];  // right
		9'h014: k_fire   <= ps2_key[9];  // left ctrl
		9'h029: k_fire   <= ps2_key[9];  // space
		9'h023: k_left2  <= ps2_key[9];  // D
		9'h034: k_right2 <= ps2_key[9];  // G
		9'h01C: k_fire2  <= ps2_key[9];  // A
		9'h02E: k_coin   <= ps2_key[9];  // 5
		9'h016: k_st1    <= ps2_key[9];  // 1
		9'h01E: k_st2    <= ps2_key[9];  // 2
		9'h046: k_svc    <= ps2_key[9];  // 9
		9'h006: k_test   <= ps2_key[9];  // F2
		9'h005: k_cross  <= ps2_key[9];  // F1
		9'h04D: k_pause  <= ps2_key[9];  // P
		default:;
	endcase
end

// Upright cabinets have a single control panel, so pad 2 also drives it
wire        cocktail = sw[2][1];
wire [31:0] joy1 = cocktail ? joystick_0 : (joystick_0 | joystick_1);
wire [31:0] joya = joystick_0 | joystick_1;

wire m_coin  = k_coin | joya[5];
wire m_st1   = k_st1  | joya[6];
wire m_st2   = k_st2  | joya[7];
wire m_pause = k_pause| joya[8];
wire m_svc   = k_svc  | joya[9];
wire m_test  = k_test | joya[10];

wire [7:0] in0 = {1'b0, m_st2, m_st1, k_fire2 | joystick_1[4], k_fire | joy1[4], m_test, m_svc, m_coin};
wire [7:0] in1 = {4'd0, k_right | joy1[0], k_left | joy1[1], k_left2 | joystick_1[1], k_right2 | joystick_1[0]};

reg pause_tgl;
always @(posedge clk_sys) begin
	reg old_p;
	old_p <= m_pause;
	if(reset) pause_tgl <= 0;
	else if(m_pause & ~old_p) pause_tgl <= ~pause_tgl;
end
wire pause = pause_tgl | (status[8] & OSD_STATUS);

////////////////////   NVRAM   ////////////////////

wire [7:0] nv_save_addr, nv_dout;
reg  [1:0] run_d;
always @(posedge clk_sys) run_d <= {run_d[0], ~reset};

nvram #(.DUMPWIDTH(8)) nvram_save
(
	.clk(clk_sys),
	.paused(pause),
	.reset(reset),
	.autosave(status[9]),
	.ioctl_upload(ioctl_upload),
	.ioctl_upload_req(ioctl_upload_req),
	.ioctl_download(ioctl_download),
	.ioctl_wr(ioctl_wr),
	.ioctl_addr(ioctl_addr[24:0]),
	.ioctl_index(ioctl_index),
	.ioctl_din(ioctl_din),
	.ioctl_dout(ioctl_dout),
	.OSD_STATUS(OSD_STATUS & run_d[1]),
	.nvram_address(nv_save_addr),
	.nvram_data_out(nv_dout),
	.pause_cpu()                    // the board RAM has a second port: no need to stop the CPU
);

////////////////////   GAME   /////////////////////

wire               ce_pix, hblank, vblank, hs, vs;
wire         [2:0] rgb;
wire signed [15:0] audio;

nyny nyny
(
	.clk(clk_sys),
	.rst(reset),
	.pause(pause),

	.in0(in0),
	.in1(in1),
	.crosshatch(k_cross | status[10]),
	.music_low(status[11]),
	.sw1(sw[0]), .sw2(sw[1]), .sw3(sw[2]),

	.dl_addr(ioctl_addr[14:0]),
	.dl_data(ioctl_dout),
	.dl_wr(ioctl_wr & rom_dl & ioctl_addr < 27'h5800),

	.nv_addr(nv_dl ? ioctl_addr[7:0] : nv_save_addr),
	.nv_din(ioctl_dout),
	.nv_we(ioctl_wr & nv_dl & ioctl_addr < 27'h100),
	.nv_dout(nv_dout),

	.ce_pix(ce_pix),
	.rgb(rgb),
	.hblank(hblank), .vblank(vblank), .hsync(hs), .vsync(vs),
	.audio(audio)
);

assign AUDIO_L   = audio;
assign AUDIO_R   = audio;
assign AUDIO_S   = 1;
assign AUDIO_MIX = 0;

////////////////////   VIDEO   ////////////////////

wire [1:0] ar   = status[2:1];
wire       horz = status[3] | direct_video;
assign VIDEO_ARX = (!ar) ? (horz ? 12'd4 : 12'd3) : (ar - 1'd1);
assign VIDEO_ARY = (!ar) ? (horz ? 12'd3 : 12'd4) : 12'd0;

wire no_rotate  = horz;
wire rotate_ccw = 1;                // ROT270
wire flip       = status[4];
screen_rotate screen_rotate(.*);

arcade_video #(256,24) arcade_video
(
	.*,
	.clk_video(clk_vid),
	.RGB_in({{8{rgb[2]}}, {8{rgb[1]}}, {8{rgb[0]}}}),
	.HBlank(hblank),
	.VBlank(vblank),
	.HSync(hs),
	.VSync(vs),
	.fx(status[7:5])
);

endmodule
