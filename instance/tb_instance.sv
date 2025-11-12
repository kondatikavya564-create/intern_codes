`timescale 1ns / 1ps
module tb_mat_inv1_8x8;

  parameter int MATRIX_SIZE = 8;
  localparam int NUM_INPUT_WORDS = 128;

  logic clk;
  logic resetn;
  logic inv_fsm_flag;
  logic [63:0] input_sdata;
  logic input_svalid;
  logic input_sready;
  logic [63:0] output_mdata;
  logic output_mvalid;
  logic output_mready;
  logic input_hold;

  // DUT instance
  mat_inv1_8x8 dut (
    .clk(clk),
    .resetn(resetn),
    .inv_fsm_flag(inv_fsm_flag),
    .input_hold(input_hold),
    .input_sdata(input_sdata),
    .input_svalid(input_svalid),
    .input_sready(input_sready),
    .output_mdata(output_mdata),
    .output_mvalid(output_mvalid),
    .output_mready(output_mready),
    .wr_data_real(),
    .wr_data_img(),
    .ch_idx(),
    .mat_idx(),
    .sop(),
    .eop(),
    .last_sample_flag()
  );

  always #2 clk = ~clk;

  task automatic reset_task(int cycles);
    begin
      resetn = 0;
      repeat(cycles) @(posedge clk);
      resetn = 1;
      $display("%t : Reset released", $time);
    end
  endtask

  task automatic write_input(input int set_offset);
    int fp;
    int count = 0;
    logic [63:0] data;
    int scan_result;
    begin
      fp = $fopen("./matix_inv1_input.csv", "r");
      if (fp == 0) begin
        $display("ERROR: Cannot open input file ./matix_inv1_input.csv");
        $stop;
      end

      for (int i = 0; i < set_offset; i++)
        scan_result = $fscanf(fp, "%h\n", data);

      wait(resetn);
      @(posedge clk);

      count = 0;
      while (($fscanf(fp, "%h\n", data) == 1) && (count < NUM_INPUT_WORDS)) begin
        input_sdata  <= data;
        input_svalid <= 1'b1;
        wait(input_sready == 1);
        @(posedge clk);
        $display("%t : Word %0d accepted, data=%h", $time, count + set_offset, data);
        count++;
      end

      input_svalid <= 0;
      input_sdata  <= 0;
      $fclose(fp);
      $display("%t : Finished sending %0d input words for set_offset %d.", $time, count, set_offset);
    end
  endtask

  task automatic read_output();
    int file;
    logic [31:0] ar, ai;
    begin
      file = $fopen("./matix_inv1_output.csv", "w");
      if (file == 0) begin
        $display("ERROR: Cannot open output file ./matix_inv1_output.csv");
        $stop;
      end

      @(posedge clk);
      forever begin
        @(posedge clk);
        if (output_mvalid && output_mready) begin
          {ar, ai} = output_mdata;
          $display("%t : Output -> AR=%h, AI=%h", $time, ar, ai);
          $fdisplay(file, "%h,%h", ar, ai);
        end
      end
    end
  endtask

  initial begin
    clk = 0;
    resetn = 0;
    input_sdata = 0;
    input_svalid = 0;
    inv_fsm_flag = 0;
    output_mready = 1'b1;
    input_hold = 0;

    reset_task(10);

    inv_fsm_flag = 1'b1;
    $display("%t : inv_fsm_flag set HIGH", $time);

    fork
      read_output();
    join_none

    // FIRST SET
    
    write_input(0);

    // Wait for last sample flag for hold trigger
    wait (dut.last_sample_flag == 1);
    $display("%t : First set done, holding last sample for 1000 cycles...", $time);

    input_hold = 1;
    repeat (1000) @(posedge clk);
    input_hold = 0;

    $display("%t : Starting second set of 128 samples", $time);
    write_input(128);

    #200000;
    $display("Simulation complete.");
    $finish;
  end

endmodule
