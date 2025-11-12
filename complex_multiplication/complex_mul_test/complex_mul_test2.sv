// Quartus Prime SystemVerilog Template
//
// DSP wrapper for 27 by 27 signed multiplication. LATENCY specifies exactly how many registers will be packed into the DSP.
// FAMILY is by default "AUTO" where Quartus will attempt to use the relevant dsp for the current FAMILY.
// The range of valid latencies depends on the FAMILY.



module mul_32x_16_top  //complex mult
  (
    input clk,
    input reset_n,
    input signed [27-1:0] a,
    input signed [27-1:0] bi,
    input signed [27-1:0] c,
    input signed [27-1:0] di,
    output signed [54:0] q,
    output signed [54:0] qi
  );

  parameter string FAMILY = "AUTO"; // Valid values: "AUTO", "Agilex", "Stratix 10", "Arria 10", "Other"
  parameter int LATENCY = 4;
  parameter int AX_WIDTH = 27;
  parameter int AY_WIDTH = 27;
  parameter int RESULT_A_WIDTH = 54;

  logic signed [RESULT_A_WIDTH-1:0] ac_reg;
  logic signed [RESULT_A_WIDTH-1:0] bd_reg;
  logic signed [RESULT_A_WIDTH-1:0] ad_reg;
  logic signed [RESULT_A_WIDTH-1:0] bc_reg;

  logic signed [RESULT_A_WIDTH:0] real_reg;
  logic signed [RESULT_A_WIDTH:0] imag_reg;

  mul_32x_16 # (
               .FAMILY(FAMILY),
               .LATENCY(LATENCY),
               .AX_WIDTH(AX_WIDTH),
               .AY_WIDTH(AY_WIDTH),
               .RESULT_A_WIDTH(RESULT_A_WIDTH)
             )
             mul_dsp_27x27_ac (
               .clk(clk),
               .ax(a),
               .ay(c),
               .resulta(ac_reg)
             );

  mul_32x_16 # (
               .FAMILY(FAMILY),
               .LATENCY(LATENCY),
               .AX_WIDTH(AX_WIDTH),
               .AY_WIDTH(AY_WIDTH),
               .RESULT_A_WIDTH(RESULT_A_WIDTH)
             )
             mul_dsp_27x27_bd (
               .clk(clk),
               .ax(bi),
               .ay(di),
               .resulta(bd_reg)
             );

  mul_32x_16 # (
               .FAMILY(FAMILY),
               .LATENCY(LATENCY),
               .AX_WIDTH(AX_WIDTH),
               .AY_WIDTH(AY_WIDTH),
               .RESULT_A_WIDTH(RESULT_A_WIDTH)
             )
             mul_dsp_27x27_ad (
               .clk(clk),
               .ax(a),
               .ay(di),
               .resulta(ad_reg)
             );

  mul_32x_16 # (
               .FAMILY(FAMILY),
               .LATENCY(LATENCY),
               .AX_WIDTH(AX_WIDTH),
               .AY_WIDTH(AY_WIDTH),
               .RESULT_A_WIDTH(RESULT_A_WIDTH)
             )
             mul_dsp_27x27_bc (
               .clk(clk),
               .ax(bi),
               .ay(c),
               .resulta(bc_reg)
             );

  always_ff @(posedge clk)
  begin
    if (~reset_n)
    begin
      real_reg <= 0;
      imag_reg <= 0;
    end
    else
    begin
      real_reg <= ac_reg - bd_reg;
      imag_reg<= ad_reg + bc_reg;
    end
  end

  assign q = real_reg;
  assign qi = imag_reg;
endmodule
module mul_32x_16 #(
    parameter FAMILY = "AUTO", // Valid values: "AUTO", "Agilex", "Stratix 10", "Arria 10", "Other"
    parameter LATENCY = 4,
    parameter AX_WIDTH = 27,
    parameter AY_WIDTH = 27,
    parameter RESULT_A_WIDTH = 54
) (
    input clk,
    input signed [AX_WIDTH-1:0] ax,
    input signed [AY_WIDTH-1:0] ay,
    output signed [RESULT_A_WIDTH-1:0] resulta
);


 reg signed [RESULT_A_WIDTH-1:0] resulta_r[0:LATENCY-1];
    integer i;
    always @(posedge clk) begin
        resulta_r[0] <= ax * ay;
        for (i = 1; i < LATENCY; i=i+1) begin
            resulta_r[i] <= resulta_r[i-1];
        end
    end
    assign resulta = resulta_r[LATENCY-1];


// // Auto defaults to other if family missing
// `ifndef ALTERA_RESERVED_QIS_FAMILY
// localparam string FAMILY_STR = "Other";
// `else
// localparam string FAMILY_STR = `ALTERA_RESERVED_QIS_FAMILY;
// `endif
// // All Agilex devices are supported the same way
// localparam AUTO_FAMILY = (FAMILY_STR == "Agilex 5" || FAMILY_STR == "Agilex 7" || FAMILY_STR == "Agilex 9") ? "Agilex" : FAMILY_STR;
// localparam SELECTED_FAMILY = (FAMILY == "AUTO") ? AUTO_FAMILY : FAMILY;

// // initial begin
// //     if ((FAMILY != "AUTO") && (FAMILY != "Agilex") && (FAMILY != "Stratix 10") && (FAMILY != "Arria 10") && (FAMILY != "Other"))
// //          $fatal(0, "FAMILY %s is invalid", FAMILY);
// //     if ((SELECTED_FAMILY == "Agilex") && ((LATENCY < 2) || (LATENCY > 4)))
// //         $fatal(0, "(LATENCY < %d) || (LATENCY > %d): %d", 2, 4, LATENCY);
// //     if ((SELECTED_FAMILY == "Stratix 10") && ((LATENCY < 2) || (LATENCY > 4)))
// //         $fatal(0, "(LATENCY < %d) || (LATENCY > %d): %d", 2, 4, LATENCY);
// //     if ((SELECTED_FAMILY == "Arria 10") && ((LATENCY < 2) || (LATENCY > 3)))
// //         $fatal(0, "(LATENCY < %d) || (LATENCY > %d): %d", 2, 3, LATENCY);
// // end

// generate

// if (SELECTED_FAMILY == "Agilex") begin
//     (* altera_attribute = "-name DSP_REGISTER_PACKING Disable" *)
//     tennm_mac  #(
//         .ax_width (AX_WIDTH),
//         .ay_scan_in_width (AY_WIDTH),
//         .signed_max("true"),
//         .signed_may("true"),        
//         .operation_mode ("m27x27"),
//         .ax_clken ("0"),
//         .ay_scan_in_clken ("0"),
//         .input_pipeline_clken ((LATENCY == 4) ? "0" : "no_reg"),
//         .second_pipeline_clken ((LATENCY >= 3) ? "0" : "no_reg"),
//         .output_clken ("0"),
//         .scan_out_width (AY_WIDTH),
//         .result_a_width (RESULT_A_WIDTH)
//     ) dsp (
//         .clr (2'b0),
//         .ax (ax),
//         .ay (ay),
//         .clk (clk),
//         .ena (3'b111),
//         .resulta (resulta)
//     );
// end else if (SELECTED_FAMILY == "Stratix 10") begin
//     (* altera_attribute = "-name DSP_REGISTER_PACKING Disable" *)
//     fourteennm_mac  #(
//         .ax_width (AX_WIDTH),
//         .ay_scan_in_width (AY_WIDTH),
//         .signed_max("true"),
//         .signed_may("true"),        
//         .operation_mode ("m27x27"),
//         .ax_clock ("0"),
//         .ay_scan_in_clock ("0"),
//         .input_pipeline_clock ((LATENCY >= 3) ? "0" : "none"),
//         .second_pipeline_clock ((LATENCY == 4) ? "0" : "none"),
//         .output_clock ("0"),
//         .scan_out_width (AY_WIDTH),
//         .result_a_width (RESULT_A_WIDTH)
//     ) dsp (
//         .clr (2'b0),
//         .ax (ax),
//         .ay (ay),
//         .clk ({clk, clk, clk}),
//         .ena (3'b111),
//         .resulta (resulta)
//     );
// end else if (SELECTED_FAMILY == "Arria 10") begin
//     (* altera_attribute = "-name DSP_REGISTER_PACKING Disable" *)
//     twentynm_mac  #(
//         .ax_width (AX_WIDTH),
//         .ay_scan_in_width (AY_WIDTH),
//         .signed_max("true"),
//         .signed_may("true"),        
//         .operation_mode ("m27x27"),
//         .ax_clock ("0"),
//         .ay_scan_in_clock ("0"),
//         .input_pipeline_clock ((LATENCY == 3) ? "0" : "none"),
//         .output_clock ("0"),
//         .scan_out_width (AY_WIDTH),
//         .result_a_width (RESULT_A_WIDTH)
//     ) dsp (
//         .aclr (2'b0),
//         .ax (ax),
//         .ay (ay),
//         .clk ({clk, clk, clk}),
//         .ena (3'b111),
//         .resulta (resulta)
//     );
// end else begin
//     reg signed [RESULT_A_WIDTH-1:0] resulta_r[0:LATENCY-1];
//     integer i;
//     always @(posedge clk) begin
//         resulta_r[0] <= ax * ay;
//         for (i = 1; i < LATENCY; i=i+1) begin
//             resulta_r[i] <= resulta_r[i-1];
//         end
//     end
//     assign resulta = resulta_r[LATENCY-1];
// end

// endgenerate

endmodule
// Quartus Prime SystemVerilog Template