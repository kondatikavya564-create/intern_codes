// Create a complex multiply accumulate (generic) by handling the real and
// imaginary components separately. In 27x27 this uses two DSPs in cascade
// with the accumulator being present on the second DSP of each chain.
//
// (a+bi) * (c+di) = ac - bd + real_prev i(ad + bc + imag_prev)
//
module complex_mult_acc_gen_27x27
#(
    parameter I1WIDTH = 32,
     parameter I2WIDTH = 16,
    parameter OWIDTH = 50,
    parameter CLEAR_TYPE = "SCLR" /* NONE, ACLR, SCLR */
)
(
    input clk,
    input clr,
    input acc,
    input signed [I1WIDTH-1:0] a,
    input signed [I1WIDTH-1:0] bi,
    input signed [I2WIDTH-1:0] c,
    input signed [I2WIDTH-1:0] di,
    output signed [OWIDTH-1:0] real_out,
    output signed [OWIDTH-1:0] imag_out
);

    reg signed [OWIDTH-1:0] real_prev[1:0];
    reg signed [OWIDTH-1:0] imag_prev[1:0];

    wire signed [OWIDTH-1:0] real_res;
    wire signed [OWIDTH-1:0] imag_res;
     
     reg signed [OWIDTH-1:0] real_out_reg;
    reg signed [OWIDTH-1:0] imag_out_reg;

    assign real_res = acc ? real_prev[1] : {OWIDTH{1'b0}};
    assign imag_res = acc ? imag_prev[1] : {OWIDTH{1'b0}};

    generate if (CLEAR_TYPE == "ACLR") begin
        always @ (posedge clk, posedge clr) begin
            if (clr) begin
                real_prev[0] <= {OWIDTH{1'b0}};
                real_prev[1] <= {OWIDTH{1'b0}};
                imag_prev[0] <= {OWIDTH{1'b0}};
                imag_prev[1] <= {OWIDTH{1'b0}};
            end else begin
                real_prev[0] <= (a * c);
                real_prev[1] <= real_prev[0] - (bi * di) + real_res;
                imag_prev[0] <= (a * di);
                imag_prev[1] <= imag_prev[0] + (bi * c) + imag_res;
            end
        end
    end
    else if (CLEAR_TYPE == "SCLR") begin
        always @ (posedge clk) begin
            if (clr) begin
                real_prev[0] <= {OWIDTH{1'b0}};
                real_prev[1] <= {OWIDTH{1'b0}};
                imag_prev[0] <= {OWIDTH{1'b0}};
                imag_prev[1] <= {OWIDTH{1'b0}};
            end else begin
                real_prev[0] <= (a * c);
                real_prev[1] <= (a * c) - (bi * di) + real_res;
                imag_prev[0] <= (a * di);     
                imag_prev[1] <= (a * di) + (bi * c) + imag_res;
            end
        end
    end
    else begin
        always @ (posedge clk) begin
            real_prev[0] <= (a * c);
            real_prev[1] <= real_prev[0] - (bi * di) + real_res;
            imag_prev[0] <= (a * di);
            imag_prev[1] <= imag_prev[0] + (bi * c) + imag_res;
        end
    end
    endgenerate

     always_ff @(posedge clk) begin
     if (clr) begin
        real_out_reg<=0;
        imag_out_reg<=0;
     end
     else begin
        real_out_reg<=real_prev[1];
        imag_out_reg<=imag_prev[1];
     end
     end
     
    assign real_out = real_out_reg;
    assign imag_out = imag_out_reg;

endmodule