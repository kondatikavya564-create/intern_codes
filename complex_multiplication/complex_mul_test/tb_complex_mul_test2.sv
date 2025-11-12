`timescale 1ns / 1ps

module tb_mul_32x_16_top;

  
  reg clk;
  reg reset_n;

  
  reg  signed [26:0] a, bi;   // input complex A = a + j*bi
  reg  signed [26:0] c, di;   // input complex B = c + j*di

  wire signed [54:0] q;       // real part of output
  wire signed [54:0] qi;      // imaginary part of output

  
  integer infile_a, infile_b, outfile;
  integer status_a, status_b;
  integer i;

  
  mul_32x_16_top #(
    .FAMILY("Other"),
    .LATENCY(4),
    .AX_WIDTH(27),
    .AY_WIDTH(27),
    .RESULT_A_WIDTH(54)
  ) dut (
    .clk(clk),
    .reset_n(reset_n),
    .a(a),
    .bi(bi),
    .c(c),
    .di(di),
    .q(q),
    .qi(qi)
  );

  always #5 clk = ~clk;

  // -------------------------------
  // Reset task
  // -------------------------------
  task apply_reset;
  begin
    reset_n = 0;
    a = 0; bi = 0;
    c = 0; di = 0;
    repeat(3) @(posedge clk);
    reset_n = 1;
  end
  endtask

  // -------------------------------
  // Task 1: Feed Inputs
  // -------------------------------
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

  // -------------------------------
  // Task 2: Capture Outputs
  // -------------------------------
  task capture_outputs;
  integer j;
  begin
    // wait few cycles for data to propagate
    repeat(5) @(posedge clk);
    for (j = 0; j < 10; j = j + 1) begin
      @(posedge clk);
      $fwrite(outfile, "%0d %0d\n", q, qi);
      $display("Captured output %0d: (%0d + j%0d)", 
                j, q, qi);
    end
  end
  endtask

  // -------------------------------
  // Main initial block
  // -------------------------------
  initial begin
    clk = 0;
    reset_n = 0;

    // open files (same as previous testbenches)
    infile_a = $fopen("input_a.csv", "r");
    infile_b = $fopen("input_b.csv", "r");
    outfile  = $fopen("output_results.csv", "w");

    if (infile_a == 0 || infile_b == 0 || outfile == 0) begin
      $display("ERROR: Cannot open one of the files");
      $finish;
    end

    apply_reset();

    $display("---- Starting Complex Multiplication Test (mul_32x_16_top) ----");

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

