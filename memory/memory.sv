`timescale 1ns / 1ps

module mixed_width_fifo #(
    parameter DEPTH    = 512,
    parameter I_DW     = 1024,
    parameter O_DW     = I_DW/4,   // 256 bits
    parameter LATENCY  = 4
  )(
    input  logic         clk,
    input  logic         rst_n,

    // AXI Stream input
    input  logic [I_DW-1:0]  s_tdata,
    input  logic              s_tvalid,
    output logic              s_tready,

    // AXI Stream output
    output logic [O_DW-1:0]   m_tdata,
    output logic               m_tvalid,
    input  logic               m_tready,

    output logic               full,
    output logic               empty
  );

  logic [I_DW-1:0] fifo_mem [DEPTH-1:0];
  logic [$clog2(DEPTH):0] wr_ptr, rd_ptr;

  logic [1:0] read_count;  // 0–3 for 4 chunks
  logic [O_DW-1:0] m_tdata_temp;
  logic m_tvalid_temp;

  // Pipeline registers for latency
  logic [O_DW-1:0]  m_tdata_reg [LATENCY];
  logic [LATENCY-1:0]            m_tvalid_reg;
  logic [LATENCY-1:0] m_tready_reg;
  //write logic
  assign s_tready = !full;

  always_ff @(posedge clk)
  begin
    if (!rst_n)
    begin
      wr_ptr <= 0;
    end
    else if (s_tvalid && s_tready)
    begin
      fifo_mem[wr_ptr] <= s_tdata;
      wr_ptr <= wr_ptr + 1;
    end
  end
  //read logic
  always_ff @(posedge clk)
  begin
    if (!rst_n)
    begin
      rd_ptr        <= 0;
      read_count    <= 0;
      m_tvalid_temp <= 0;
      m_tdata_temp  <= '0;
    end
    else
    begin
      // Load next chunk when downstream is ready or not valid yet
      if (!empty && m_tready_reg[LATENCY-1])
      begin
        case (read_count)
          2'd0:
            m_tdata_temp <= fifo_mem[rd_ptr][255:0];
          2'd1:
            m_tdata_temp <= fifo_mem[rd_ptr][511:256];
          2'd2:
            m_tdata_temp <= fifo_mem[rd_ptr][767:512];
          2'd3:
            m_tdata_temp <= fifo_mem[rd_ptr][1023:768];
        endcase

        m_tvalid_temp <= 1;
        // Move to next chunk
        if (read_count == 2'd3)
        begin
          read_count <= 0;
          rd_ptr <= rd_ptr + 1;
        end
        else
        begin
          read_count <= read_count + 1;
        end
      end
      else
      begin
        // FIFO empty, clear valid
        m_tvalid_temp <= 0;
        m_tdata_temp <= 0;
      end
    end
  end
  //pipeline stages
always_ff @(posedge clk)
  begin
    if (!rst_n)
    begin
      m_tdata_reg[0]  <= '{default:'0};
      m_tvalid_reg[0] <= '0;
      m_tready_reg[0] <= '0;
    end
    else
    begin

      m_tdata_reg[0]  <=  m_tdata_temp;
      m_tvalid_reg[0] <=  m_tvalid_temp;
        m_tready_reg[0] <= m_tready;
end
  end

  always_ff @(posedge clk) begin 
   if (!rst_n) begin
  for(int i = 1; i < LATENCY ; i = i+1)begin 
      m_tdata_reg[i]  <= '{default:'0};
      m_tvalid_reg[i] <= '0;
      m_tready_reg[i] <= '0;
    end
  end
    else
    begin
        for(int i = 1; i < LATENCY ; i = i+1)
        begin
      m_tdata_reg[i]  <= m_tdata_reg[i-1];
      m_tvalid_reg[i] <= m_tvalid_reg[i-1];
      m_tready_reg[i] <=  m_tready_reg[i-1];
    end
end
  end
  //output
  always_ff @(posedge clk)
  begin
    if (!rst_n)
    begin
      m_tdata  <= '0;
      m_tvalid <= 0;
    end
    else
    begin
      m_tdata  <= m_tdata_reg[LATENCY-1];
      m_tvalid <= m_tvalid_reg[LATENCY-1];
    end
  end

  // STATUS FLAGS

  assign empty = (wr_ptr == rd_ptr && (read_count==3) || ( wr_ptr == rd_ptr &&( read_count== 0 )));
  assign full  = ((wr_ptr - rd_ptr) >= DEPTH);

endmodule
