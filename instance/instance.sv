`timescale 1ns / 1ps
module mat_inv1_8x8 #(
  parameter int ROW_SIZE = 8
)(
  input  logic        clk,
  input  logic        resetn,
  input  logic        inv_fsm_flag,
  input  logic        input_hold,

  // AXI-Stream Input
  input  logic [63:0] input_sdata,
  input  logic        input_svalid,
  output logic        input_sready,

  // AXI-Stream Output
  output logic [63:0] output_mdata,
  output logic        output_mvalid,
  input  logic        output_mready,

  // Debug
  output logic [31:0] wr_data_real,
  output logic [31:0] wr_data_img,
  output logic [3:0]  ch_idx,
  output logic [3:0]  mat_idx,
  output logic        sop,
  output logic        eop,
  output logic        last_sample_flag
);

  localparam int NUM_MATRICES = 16;
  localparam int HOLD_CYCLES  = 1000;

  assign wr_data_real = input_sdata[63:32];
  assign wr_data_img  = input_sdata[31:0];

  // AXI ready follows output ready     
  assign input_sready  = output_mready;

  // --- Internal registers ---
  logic [63:0] last_valid_data;
  logic [3:0]  ch_idx_r, mat_idx_r;
  logic        last_sample_flag_r;
  logic [3:0]  hold_ch_idx, hold_mat_idx;
  logic [9:0]  hold_counter;
  logic        hold_active;

  // --- Index and hold control ---
  always_ff @(posedge clk or negedge resetn) begin
    if (!resetn) begin
      ch_idx_r          <= 0;
      mat_idx_r         <= 0;
      last_sample_flag_r<= 0;
      hold_ch_idx       <= 0;
      hold_mat_idx      <= 0;
      hold_counter      <= 0;
      hold_active       <= 0;
      last_valid_data   <= 64'd0;
    end else if (inv_fsm_flag) begin
      // Capture valid data for later hold
      if (input_svalid && input_sready)
        last_valid_data <= input_sdata;

      // Detect last sample and enter hold
      if (!hold_active && input_svalid && input_sready &&
          (mat_idx_r == NUM_MATRICES-1) && (ch_idx_r == ROW_SIZE-1)) begin
        hold_active       <= 1'b1;
        hold_counter      <= 0;
        last_sample_flag_r<= 1'b1;
        hold_ch_idx       <= 1'b0;
        hold_mat_idx      <= 1'b0;
      end 
      // During hold: freeze indices and maintain last sample
      else if (hold_active) begin
        ch_idx_r  <= hold_ch_idx;
        mat_idx_r <= hold_mat_idx;
        if (hold_counter < HOLD_CYCLES - 1)
          hold_counter <= hold_counter + 1;
        else begin
          hold_active       <= 0;
          hold_counter      <= 0;
          last_sample_flag_r<= 0;
          ch_idx_r          <= 0;
          mat_idx_r         <= 0;
        end
      end 
      // Normal increment (if not holding)
      else if (!input_hold && input_svalid && input_sready) begin
        if (ch_idx_r == ROW_SIZE - 1) begin
          ch_idx_r <= 0;
          if (mat_idx_r == NUM_MATRICES - 1) begin
            mat_idx_r <= NUM_MATRICES - 1; 
            last_sample_flag_r <= 1'b1;    
          end else begin
            mat_idx_r <= mat_idx_r + 1;
          end
        end else begin
          ch_idx_r <= ch_idx_r + 1;
        end
      end
    end
  end

  // --- Output data handling ---
  always_comb begin
    if (hold_active)
      output_mdata = last_valid_data;  // keep last data during hold
    else
      output_mdata = input_sdata;      // normal passthrough
  end

  assign output_mvalid = (hold_active) ? 1'b1 : input_svalid;

  // --- Debug flags ---
  assign ch_idx           = ch_idx_r;
  assign mat_idx          = mat_idx_r;
  assign last_sample_flag = last_sample_flag_r;
  assign sop              = (mat_idx == 0 && ch_idx == 0 && input_svalid && input_sready);
  assign eop              = (mat_idx == 15 && ch_idx == 7 && input_svalid && input_sready);

endmodule
