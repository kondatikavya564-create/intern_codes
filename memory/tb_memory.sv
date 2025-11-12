`timescale 1ns/1ps

module tb_mixed_width_fifo;

  // Parameters
  parameter DEPTH   = 8;
  parameter I_DW    = 1024;
  parameter O_DW    = I_DW/4;
  parameter LATENCY = 4;

  // DUT signals
  logic clk, rst_n;
  logic [I_DW-1:0] s_tdata;
  logic s_tvalid, s_tready;
  logic [O_DW-1:0] m_tdata;
  logic m_tvalid, m_tready;
  logic full, empty;

  // DUT instantiation
  mixed_width_fifo #(
    .DEPTH(DEPTH),
    .I_DW(I_DW),
    .O_DW(O_DW),
    .LATENCY(LATENCY)
  ) dut (
    .clk(clk),
    .rst_n(rst_n),
    .s_tdata(s_tdata),
    .s_tvalid(s_tvalid),
    .s_tready(s_tready),
    .m_tdata(m_tdata),
    .m_tvalid(m_tvalid),
    .m_tready(m_tready),
    .full(full),
    .empty(empty)
  );

  // Clock
  always #5 clk = ~clk;

  // Reset
  initial begin
    clk = 0;
    rst_n = 0;
    s_tvalid = 0;
    s_tdata  = 0;
   
    #20;
    rst_n = 1;
  end

  //----------------------------------------------
  // Input stimulus — 4 full 1024-bit words
  //----------------------------------------------
  always_ff @(posedge clk)
  if(!empty)
   m_tready <= 1;

  initial begin
    @(posedge rst_n);
    @(posedge clk);

    //  Input set 1 
    if (!full) begin
      s_tvalid <= 1;
      s_tdata  <= {256'h1111_1111_1111_1111, 256'hAAAA_AAAA_AAAA_AAAA, 256'hBBBB_BBBB_BBBB_BBBB, 256'hCCCC_CCCC_CCCC_CCCC};
      $display("[%0t] Input Set 1 sent", $time);
    end
    @(posedge clk);

    // Input set 2 
    if (!full) begin
      s_tvalid <= 1;
      s_tdata  <= {256'h2222_2222_2222_2222, 256'hDDDD_DDDD_DDDD_DDDD, 256'hEEEE_EEEE_EEEE_EEEE, 256'hFFFF_FFFF_FFFF_FFFF};
      $display("[%0t] Input Set 2 sent", $time);
    end
    @(posedge clk);

    // Input set 3 
    if (!full) begin
      s_tvalid <= 1;
      s_tdata  <= {256'h3333_3333_3333_3333, 256'hAAAA_BBBB_CCCC_DDDD, 256'hEEEE_FFFF_1111_2222, 256'h3333_4444_5555_6666};
      $display("[%0t] Input Set 3 sent", $time);
    end
    @(posedge clk);

    //  Input set 4 
    if (!full) begin
      s_tvalid <= 1;
      s_tdata  <= {256'h4444_4444_4444_4444, 256'h1234_5678_9ABC_DEF0, 256'hDEAD_BEEF_CAFE_FEED, 256'hABCD_ABCD_ABCD_ABCD};
      $display("[%0t] Input Set 4 sent", $time);
    end
    @(posedge clk);

    // Stop input after 4 sets
    s_tvalid <= 0;
  end

  //output monitor 
  initial begin
    wait(rst_n);
    #10;

    forever begin
      @(posedge clk);
      if (m_tvalid && m_tready) begin
        $display("[%0t] OUTPUT CHUNK = %h", $time, m_tdata);
      end
    end
  end

  initial begin
    #600;
    $display("==== TEST COMPLETE ====");
    $finish;
  end

endmodule
