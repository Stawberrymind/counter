/*
 * Copyright (c) 2026 Stawberrymind
 * SPDX-License-Identifier: Apache-2.0
 *
 * Decimal 0-9 counter driving a 7-segment display.
 *
 *   uo_out[6:0] = segments a..g (bit 0 = a ... bit 6 = g), active-high
 *   uo_out[7]   = decimal point (always off)
 *   ui_in[7:0]  = SPEED: the digit advances every ({ui_in, 16'h0000} + 1) clocks
 *                 ui_in = 0    -> every clock (simulation)
 *                 ui_in = 0xFF -> 16,711,681 clocks (0.33 s @ 50 MHz, 1.67 s @ 10 MHz)
 */

`default_nettype none

module tt_um_stawberrymind_counter (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

  // ------------------------------------------------------------------
  // Clock divider: 24-bit counter compared against {ui_in, 16'h0000}
  // ------------------------------------------------------------------
  localparam DIV_W = 24;

  wire [DIV_W-1:0] div_limit = {ui_in, 16'h0000};
  reg  [DIV_W-1:0] div_cnt;

  // ">=" rather than "==" so lowering ui_in mid-count never makes the
  // divider run all the way round 2^24 before the next tick.
  wire tick = (div_cnt >= div_limit);

  // ------------------------------------------------------------------
  // Decimal counter 0..9
  // ------------------------------------------------------------------
  reg  [3:0] digit;
  wire [3:0] digit_next = !tick           ? digit :
                          (digit == 4'd9) ? 4'd0  :
                                            digit + 4'd1;

  // ------------------------------------------------------------------
  // 7-segment decoder (gfedcba, active-high)
  // ------------------------------------------------------------------
  function [6:0] seg7;
    input [3:0] d;
    begin
      case (d)
        4'd0:    seg7 = 7'b0111111;
        4'd1:    seg7 = 7'b0000110;
        4'd2:    seg7 = 7'b1011011;
        4'd3:    seg7 = 7'b1001111;
        4'd4:    seg7 = 7'b1100110;
        4'd5:    seg7 = 7'b1101101;
        4'd6:    seg7 = 7'b1111101;
        4'd7:    seg7 = 7'b0000111;
        4'd8:    seg7 = 7'b1111111;
        4'd9:    seg7 = 7'b1101111;
        default: seg7 = 7'b0000000;
      endcase
    end
  endfunction

  // Segments are registered, decoded from digit_next so the display updates
  // on the same edge as the count: glitch-free outputs, no extra cycle of lag.
  reg [6:0] seg;

  always @(posedge clk) begin
    if (!rst_n) begin
      div_cnt <= {DIV_W{1'b0}};
      digit   <= 4'd0;
      seg     <= 7'b0111111;  // "0"
    end else begin
      div_cnt <= tick ? {DIV_W{1'b0}} : div_cnt + 1'b1;
      digit   <= digit_next;
      seg     <= seg7(digit_next);
    end
  end

  // All output pins must be assigned. If not used, assign to 0.
  assign uo_out  = {1'b0, seg};  // DP off
  assign uio_out = 8'h00;
  assign uio_oe  = 8'h00;

  // List all unused inputs to prevent warnings
  wire _unused = &{ena, uio_in, 1'b0};

endmodule
