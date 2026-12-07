/*
 * Copyright (c) 2026 Cheri
 * SPDX-License-Identifier: Apache-2.0
 *
 * Tiny Tapeout - HSR Song Player (Honkai: Star Rail main theme, HOYO-MiX)
 *
 * Generates a square wave on uio_out[7] (and uo_out[7]) to drive the
 * TT Audio Pmod, or any piezo buzzer connected to that pin.
 *
 * How it works:
 *   - A "beat" counter generates one eighth-note timebase (F_CLK/4 cycles => 120 BPM quarter).
 *   - A small ROM holds the melody: for each step, a half-period divisor (pitch) and a duration in eighth notes.
 *   - A down-counter divides the clock by the note's half-period, toggling the output - that square wave is the tone.
 *   - When a note's eighth-notes run out, the sequencer advances and loops.
 *
 * Controls (ui_in):
 *   ui_in[0]      octave select bit 0
 *   ui_in[1]      octave select bit 1
 *   ui_in[7]      mute (1 = silent)
 *
 * Outputs:
 *   uio_out[7]    audio square wave  -> TT Audio Pmod / piezo
 *   uo_out[7]     same audio (alternate audio pin)
 *   uo_out[4:0]   current step index (visual / debug, e.g. on the 7-seg)
 *
 * F_CLK must match the clock you select in the Tiny Tapeout Commander.
 * 50 MHz matches the default CLOCK_PERIOD = 20 ns hardening target used by
 * this shuttle's src/config.json.
 */

`default_nettype none

module tt_um_cheri_tan_hsr_song (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    // ---------------------------------------------------------------
    // Configuration - change F_CLK to match your demo board clock.
    // ---------------------------------------------------------------
    localparam integer F_CLK        = 50_000_000;      // Hz
    localparam [23:0]  TICKS_EIGHTH = F_CLK / 4;        // one 8th note
    localparam integer N_STEPS      = 24;               // melody length

    // half-period divisor for a note of frequency f (f == 0 is a rest)
    function [19:0] note_div;
        input integer f;
        begin
            if (f == 0) note_div = 20'd0;
            else        note_div = F_CLK / (2 * f);
        end
    endfunction

    // Pitch table (Hz, rounded) - melody transposed down 2 octaves (A3..G4)
    localparam [19:0] D_G3   = note_div(196);
    localparam [19:0] D_A3   = note_div(220);
    localparam [19:0] D_B3   = note_div(247);
    localparam [19:0] D_C4   = note_div(262);
    localparam [19:0] D_D4   = note_div(294);
    localparam [19:0] D_E4   = note_div(330);
    localparam [19:0] D_F4   = note_div(349);
    localparam [19:0] D_Fs4  = note_div(370);
    localparam [19:0] D_G4   = note_div(392);
    localparam [19:0] D_REST = 20'd0;

    // ---------------------------------------------------------------
    // Sequencer state
    // ---------------------------------------------------------------
    reg [4:0]  note_idx;
    reg [2:0]  beats_left;     // 8th notes left in the current step
    reg [23:0] beat_cnt;       // 8th-note timebase
    reg [19:0] div_cnt;        // pitch half-period counter
    reg        wave;           // square wave
    reg        load_pending;   // request to load the next note

    // ---------------------------------------------------------------
    // Melody ROM (index -> pitch + duration in 8th notes)
    //   Honkai: Star Rail main theme, opening phrase, transposed down
    //   2 octaves.  C4 D4 B3 A3 | G3 G3 A3 A3 | C4 D4 B3 A3 |
    //               A3 E4 F#4 D4 | D4 E4 F4 G4 | E4 C4 B3 D4
    // ---------------------------------------------------------------
    reg [19:0] pitch_cur;
    reg [2:0]  dur_cur;

    always @(*) begin
        case (note_idx)
            5'd0:  begin pitch_cur = D_C4;  dur_cur = 3'd1; end // C4
            5'd1:  begin pitch_cur = D_D4;  dur_cur = 3'd1; end // D4
            5'd2:  begin pitch_cur = D_B3;  dur_cur = 3'd1; end // B3
            5'd3:  begin pitch_cur = D_A3;  dur_cur = 3'd2; end // A3
            5'd4:  begin pitch_cur = D_G3;  dur_cur = 3'd1; end // G3
            5'd5:  begin pitch_cur = D_G3;  dur_cur = 3'd1; end // G3
            5'd6:  begin pitch_cur = D_A3;  dur_cur = 3'd2; end // A3
            5'd7:  begin pitch_cur = D_A3;  dur_cur = 3'd1; end // A3
            5'd8:  begin pitch_cur = D_C4;  dur_cur = 3'd1; end // C4
            5'd9:  begin pitch_cur = D_D4;  dur_cur = 3'd1; end // D4
            5'd10: begin pitch_cur = D_B3;  dur_cur = 3'd1; end // B3
            5'd11: begin pitch_cur = D_A3;  dur_cur = 3'd2; end // A3
            5'd12: begin pitch_cur = D_A3;  dur_cur = 3'd1; end // A3
            5'd13: begin pitch_cur = D_E4;  dur_cur = 3'd1; end // E4
            5'd14: begin pitch_cur = D_Fs4; dur_cur = 3'd2; end // F#4
            5'd15: begin pitch_cur = D_D4;  dur_cur = 3'd1; end // D4
            5'd16: begin pitch_cur = D_D4;  dur_cur = 3'd1; end // D4
            5'd17: begin pitch_cur = D_E4;  dur_cur = 3'd1; end // E4
            5'd18: begin pitch_cur = D_F4;  dur_cur = 3'd1; end // F4
            5'd19: begin pitch_cur = D_G4;  dur_cur = 3'd1; end // G4
            5'd20: begin pitch_cur = D_E4;  dur_cur = 3'd1; end // E4
            5'd21: begin pitch_cur = D_C4;  dur_cur = 3'd1; end // C4
            5'd22: begin pitch_cur = D_B3;  dur_cur = 3'd1; end // B3
            5'd23: begin pitch_cur = D_D4;  dur_cur = 3'd4; end // D4 (half note)
            default:
                begin pitch_cur = D_REST; dur_cur = 3'd2; end
        endcase
    end

    // Octave shift (ui_in[1:0]): 00 normal, 01 +1, 10 -1, 11 -2
    wire [1:0]  oct    = ui_in[1:0];
    wire [19:0] period = (pitch_cur == 20'd0) ? 20'd0            :
                         (oct == 2'b01)       ? (pitch_cur >> 1) :
                         (oct == 2'b10)       ? (pitch_cur << 1) :
                         (oct == 2'b11)       ? (pitch_cur << 2) :
                                                pitch_cur;

    wire        beat_tick   = (beat_cnt == 24'd0);
    wire        end_of_note = beat_tick && (beats_left <= 3'd1);
    wire [4:0]  next_note   = (note_idx == N_STEPS - 1) ? 5'd0 : (note_idx + 5'd1);

    always @(posedge clk) begin
        if (!rst_n) begin
            note_idx     <= 5'd0;
            beats_left   <= 3'd1;
            beat_cnt     <= TICKS_EIGHTH - 24'd1;
            div_cnt      <= 20'd1;
            wave         <= 1'b0;
            load_pending <= 1'b1;
        end else if (ena) begin
            // ---- 8th-note timebase + note advance ----
            if (beat_tick) begin
                beat_cnt <= TICKS_EIGHTH - 24'd1;
                if (end_of_note) begin
                    note_idx     <= next_note;
                    load_pending <= 1'b1;
                end else begin
                    beats_left <= beats_left - 3'd1;
                end
            end else begin
                beat_cnt <= beat_cnt - 24'd1;
            end

            // ---- load the next note (pitch + duration) ----
            if (load_pending) begin
                load_pending <= 1'b0;
                beats_left   <= dur_cur;
                div_cnt      <= (period == 20'd0) ? 20'd0 : (period - 20'd1);
                wave         <= (period == 20'd0) ? 1'b0  : wave;
            end
            // ---- square-wave generation ----
            else if (period != 20'd0) begin
                if (div_cnt == 20'd0) begin
                    div_cnt <= period - 20'd1;
                    wave    <= ~wave;
                end else begin
                    div_cnt <= div_cnt - 20'd1;
                end
            end
        end
    end

    // ---------------------------------------------------------------
    // Outputs
    // ---------------------------------------------------------------
    wire audio = ui_in[7] ? 1'b0 : wave;      // ui_in[7] = mute

    assign uo_out  = {audio, 2'b00, note_idx};
    assign uio_out = {audio, 7'b0};
    assign uio_oe  = 8'b1000_0000;

    // keep the unused input from floating
    wire _unused = &{1'b0, uio_in};

endmodule

`default_nettype wire
