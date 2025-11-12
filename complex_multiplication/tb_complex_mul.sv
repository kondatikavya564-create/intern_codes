`timescale 1ns / 1ps

module complex_mult_acc_gen_27x27_tb;

  // Clock and Reset
  reg clk;
  reg clr;      // corresponds to reset
  reg acc;      // accumulation control, fixed to 0

  // DUT Inputs
  reg  signed [31:0] a, bi;  // corresponds to a_real, a_imag
  reg  signed [15:0] c, di;  // corresponds to b_real, b_imag

  // DUT Outputs
  wire signed [63:0] real_out, imag_out;

  // File variables
  integer infile_a, infile_b, outfile;
  integer status_a, status_b;
  integer i;

  // Pipeline latency estimate
  localparam PIPELINE_LAT = 8;

  // Instantiate DUT
  complex_mult_acc_gen_27x27 #(
    .I1WIDTH(32),
    .I2WIDTH(16),
    .OWIDTH(64),
    .CLEAR_TYPE("SCLR")
  ) dut (
    .clk(clk),
    .clr(clr),
    .acc(acc),
    .a(a),
    .bi(bi),
    .c(c),
    .di(di),
    .real_out(real_out),
    .imag_out(imag_out)
  );

  // Clock generation: 10 ns period 
  always #5 clk = ~clk;

  // Reset task
  task apply_reset;
  begin
    clr = 1;
    a = 0; bi = 0;
    c = 0; di = 0;
    acc = 0;
    repeat(3) @(posedge clk);
    clr = 0;
  end
  endtask

  
  // Task 1: Feed Inputs
  
  task feed_inputs;
  begin
    for (i = 0; i < 10; i = i + 1) begin
      status_a = $fscanf(infile_a, "%d %d\n", a, bi);
      status_b = $fscanf(infile_b, "%d %d\n", c, di);
      if (status_a != 2 || status_b != 2) begin
        $display("ERROR: Invalid data format at line %0d", i+1);
        $finish;
      end
      @(posedge clk);
      $display("Applied input %0d: A=(%0d + j%0d), B=(%0d + j%0d)", 
                i, a, bi, c, di);
    end

    // Hold zeros after last input
    a = 0; bi = 0;
    c = 0; di = 0;
  end
  endtask

  
  // Task 2: Capture Outputs
  
  task capture_outputs;
  integer j;
  begin
    repeat(PIPELINE_LAT) @(posedge clk);
    for (j = 0; j < 10; j = j + 1) begin
      @(posedge clk);
      $fwrite(outfile, "%0d %0d\n", real_out, imag_out);
      $display("Captured output %0d: (%0d + j%0d)", 
                j, real_out, imag_out);
    end
  end
  endtask

  
  // Main initial block
  
  initial begin
    clk = 0;
    clr = 0;
    acc = 0;

    infile_a = $fopen("input_a.csv", "r");
    infile_b = $fopen("input_b.csv", "r");
    outfile  = $fopen("output_results.csv", "w");

    if (infile_a == 0 || infile_b == 0 || outfile == 0) begin
      $display("ERROR: Cannot open one of the files");
      $finish;
    end

    apply_reset();

    $display("---- Starting pipelined complex multiply test ----");

    fork
      feed_inputs();
      capture_outputs();
    join

    repeat(3) @(posedge clk);

    $fclose(infile_a);
    $fclose(infile_b);
    $fclose(outfile);

    $display(" Simulation completed successfully.");
    $display("Results written to output_results.csv");
    $finish;
  end

endmodule
