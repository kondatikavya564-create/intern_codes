module mul_32x_16_top (
input clk,
input reset_n,
input logic signed [31:0] a_real,a_imag ,
input logic signed [15:0] b_real,b_imag ,
output logic signed [48:0] out_real,out_imag
) ;   

   (* altera_attribute = {" -name SYNCHRONIZER_IDENTIFICATION OFF "} *) logic signed [47:0] c_real_1 ,c_real_2,c_imag_1,c_imag_2 ; 
   (* altera_attribute = {" -name SYNCHRONIZER_IDENTIFICATION OFF "} *) logic signed[48:0]  out_real_reg,out_imag_reg ; 

 mul_32x_16 mul_32x_16_inst_1
(
.clk(clk),
.reset_n(reset_n),
.a(a_real),
.b(b_real) ,
.c(c_real_1)
 ) ; 
 
mul_32x_16 mul_32x_16_inst_2
(
.clk(clk),
.reset_n(reset_n),
.a(a_imag),
.b(b_imag) ,
.c(c_real_2)
 ) ; 

  mul_32x_16 mul_32x_16_inst_3
(
.clk(clk),
.reset_n(reset_n),
.a(a_real),
.b(b_imag) ,
.c(c_imag_1)
 ) ; 

  mul_32x_16 mul_32x_16_inst_4
(
.clk(clk),
.reset_n(reset_n),
.a(a_imag),
.b(b_real) ,
.c(c_imag_2)
 ) ; 

always_ff@(posedge clk) begin 
     if(!reset_n)begin 
          out_real_reg <= 0; 
          out_imag_reg <= 0 ;
     end 
     else begin 
          out_real_reg <=  c_real_1 - c_real_2 ; 
          out_imag_reg <=  c_imag_1 + c_imag_2 ; 
     end 
end

assign out_real = out_real_reg ; 
assign out_imag = out_imag_reg ; 


endmodule
