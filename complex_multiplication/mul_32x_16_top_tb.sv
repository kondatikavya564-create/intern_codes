`timescale 1ns / 1ps

module mul_32x_16_top_tb;

  // Clock and Reset
  reg clk;
  reg reset_n;

  // DUT Inputs
  reg  signed [31:0] a_real, a_imag;
  reg  signed [15:0] b_real, b_imag;

  // DUT Outputs
  wire signed [48:0] out_real, out_imag;

  // File variables
  integer infile_a, infile_b, outfile;
  integer status_a, status_b;
  integer i;

  // Pipeline latency of DUT (approx 8)
  localparam PIPELINE_LAT = 8;

  // Instantiate DUT
  mul_32x_16_top dut (
    .clk(clk),
    .reset_n(reset_n),
    .a_real(a_real),
    .a_imag(a_imag),
    .b_real(b_real),
    .b_imag(b_imag),
    .out_real(out_real),
    .out_imag(out_imag)
  );

  // Clock generation: 10 ns period
  always #5 clk = ~clk;

  // Reset task
  task apply_reset;
  begin
    reset_n = 0;
    a_real = 0; a_imag = 0;
    b_real = 0; b_imag = 0;
    repeat(3) @(posedge clk);
    reset_n = 1;
  end
  endtask

  // -----------------------------
  // Task 1: Feed Inputs
  // -----------------------------
  task feed_inputs;
  begin
    for (i = 0; i < 10; i = i + 1) begin
      status_a = $fscanf(infile_a, "%d %d\n", a_real, a_imag);
      status_b = $fscanf(infile_b, "%d %d\n", b_real, b_imag);
      if (status_a != 2 || status_b != 2) begin
        $display("ERROR: Invalid data format at line %0d", i+1);
        $finish;
      end
      @(posedge clk);  // apply each input for 1 clock
      $display("Applied input %0d: A=(%0d+j%0d), B=(%0d+j%0d)", 
                i, a_real, a_imag, b_real, b_imag);
    end

    // After last input, hold zeros
    a_real = 0; a_imag = 0;
    b_real = 0; b_imag = 0;
  end
  endtask

  // -----------------------------
  // Task 2: Capture Outputs
  // -----------------------------
  task capture_outputs;
  integer j;
  begin
    // Wait for pipeline to fill
    repeat(PIPELINE_LAT) @(posedge clk);

    for (j = 0; j < 10; j = j + 1) begin
      @(posedge clk);
      $fwrite(outfile, "%0d %0d\n", out_real, out_imag);
      $display("Captured output %0d: (%0d + j%0d)", 
                j, out_real, out_imag);
    end
  end
  endtask

  // -----------------------------
  // Main initial block
  // -----------------------------
  initial begin
    clk = 0;
    reset_n = 0;

    infile_a = $fopen("input_a.csv", "r");
    infile_b = $fopen("input_b.csv", "r");
    outfile  = $fopen("output_results.csv", "w");

    if (infile_a == 0 || infile_b == 0 || outfile == 0) begin
      $display("ERROR: Cannot open one of the files");
      $finish;
    end

    apply_reset();

    $display("---- Starting pipelined input/output test ----");

    // Run feed and capture tasks in parallel
    fork
      feed_inputs();
      capture_outputs();
    join

    // Allow a few more clocks for final output
    repeat(3) @(posedge clk);

    $fclose(infile_a);
    $fclose(infile_b);
    $fclose(outfile);

    $display("? Simulation completed successfully.");
    $display("Results written to output_results.csv");
    $finish;
  end

endmodule

