/*
 * Leaky integrate-and-fire neuron on a VGA screen - Ruikang Lin
 * SPDX-License-Identifier: Apache-2.0
 *
 * Button ui_in[0] = input spike (each press adds one unit of "charge").
 * The level (0-3) is drawn as water in a bucket. With no input, it leaks
 * one unit about every half second. A press when the bucket is full (level 3)
 * makes the neuron fire: the screen flashes yellow and the level resets to 0.
 */

`default_nettype none

module tt_um_ruikang_lif(
  input  wire [7:0] ui_in,    // Dedicated inputs
  output wire [7:0] uo_out,   // Dedicated outputs
  input  wire [7:0] uio_in,   // IOs: Input path
  output wire [7:0] uio_out,  // IOs: Output path
  output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
  input  wire       ena,      // always 1 when the design is powered, so you can ignore it
  input  wire       clk,      // clock
  input  wire       rst_n     // reset_n - low to reset
);

  // VGA signals
  wire hsync;
  wire vsync;
  wire [1:0] R;
  wire [1:0] G;
  wire [1:0] B;
  wire video_active;
  wire [9:0] pix_x;
  wire [9:0] pix_y;

  // TinyVGA PMOD
  assign uo_out = {hsync, B[0], G[0], R[0], vsync, B[1], G[1], R[1]};

  // Unused outputs assigned to 0.
  assign uio_out = 0;
  assign uio_oe  = 0;

  // Suppress unused signals warning
  wire _unused_ok = &{ena, ui_in[7:1], uio_in};

  hvsync_generator hvsync_gen(
    .clk(clk),
    .reset(~rst_n),
    .hsync(hsync),
    .vsync(vsync),
    .display_on(video_active),
    .hpos(pix_x),
    .vpos(pix_y)
  );

  // ---------------- the neuron (updates once per frame, 60 times a second) ----------------
  wire       frame_start = (pix_x == 0) && (pix_y == 0);
  // The button is not timed to our clock, so pass it through two flip-flops first
  // (a "synchronizer") to avoid metastability.
  reg  [1:0] btn_sync;
  always @(posedge clk) btn_sync <= {btn_sync[0], ui_in[0]};
  wire       btn = btn_sync[1];
  reg        btn_prev;        // button value last frame, to detect a new press
  reg  [1:0] level;           // "membrane voltage": 0..3
  reg  [4:0] leak_timer;      // counts frames since the last input or leak
  reg  [3:0] flash;           // frames left to show the spike flash
  wire       press = btn & ~btn_prev;

  always @(posedge clk) begin
    if (~rst_n) begin
      btn_prev   <= 1'b0;
      level      <= 2'd0;
      leak_timer <= 5'd0;
      flash      <= 4'd0;
    end else if (frame_start) begin
      btn_prev <= btn;
      if (flash != 4'd0)
        flash <= flash - 4'd1;

      if (press) begin                    // integrate
        leak_timer <= 5'd0;
        if (level == 2'd3) begin          // full: fire and reset
          level <= 2'd0;
          flash <= 4'd15;                 // flash for 15 frames (~0.25 s)
        end else
          level <= level + 2'd1;
      end else if (leak_timer == 5'd29) begin   // leak about every 0.5 s
        leak_timer <= 5'd0;
        if (level != 2'd0)
          level <= level - 2'd1;
      end else
        leak_timer <= leak_timer + 5'd1;
    end
  end

  // ---------------- drawing ----------------
  reg [9:0] water_top;
  always @(*) begin
    case (level)
      2'd0:    water_top = 10'd470;
      2'd1:    water_top = 10'd360;
      2'd2:    water_top = 10'd240;
      default: water_top = 10'd120;
    endcase
  end

  wire inside_x  = (pix_x >= 210) && (pix_x < 430);
  wire left_wall = (pix_x >= 200) && (pix_x < 210) && (pix_y >= 100);
  wire right_wall= (pix_x >= 430) && (pix_x < 440) && (pix_y >= 100);
  wire bottom    = (pix_x >= 200) && (pix_x < 440) && (pix_y >= 470);
  wire wall      = left_wall | right_wall | bottom;
  wire water     = inside_x && (pix_y >= water_top) && (pix_y < 470);
  wire threshold = (pix_x >= 180) && (pix_x < 460) && (pix_y >= 112) && (pix_y < 116);
  wire input_led = btn && (pix_x >= 20) && (pix_x < 60) && (pix_y >= 20) && (pix_y < 60);
  wire spike     = (flash != 4'd0);

  assign R = !video_active ? 2'b00 : spike ? 2'b11 : (threshold | input_led) ? 2'b11 : wall ? 2'b10 : 2'b00;
  assign G = !video_active ? 2'b00 : spike ? 2'b11 : input_led ? 2'b11 : wall ? 2'b10 : 2'b00;
  assign B = !video_active ? 2'b00 : spike ? 2'b00 : water ? 2'b11 : wall ? 2'b10 : 2'b00;

endmodule