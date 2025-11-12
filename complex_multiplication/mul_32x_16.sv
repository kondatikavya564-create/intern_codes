module mul_32x_16
(
input clk,
input reset_n,
input logic signed [31:0] a,
input logic signed [15:0] b ,
output logic signed [47:0] c
) ; 

 (* altera_attribute = {" -name SYNCHRONIZER_IDENTIFICATION OFF "} *) logic  [15:0] a_reg_lsb,a_reg_lsb_1 ,b_1; 
 (* altera_attribute = {" -name SYNCHRONIZER_IDENTIFICATION OFF "} *) logic  [15:0] a_reg_msb,a_reg_msb_1 ;
 (* altera_attribute = {" -name SYNCHRONIZER_IDENTIFICATION OFF "} *)  logic   [32:0] lsb_mul,lsb_mul_1,lsb_mul_2,lsb_mul_3 ; 
 (* altera_attribute = {" -name SYNCHRONIZER_IDENTIFICATION OFF "} *)  logic   [32:0] msb_mul,msb_mul_1,msb_mul_2,msb_mul_3 ; 
 
  (* altera_attribute = {" -name SYNCHRONIZER_IDENTIFICATION OFF "} *)  logic  [31:0] a_d ; 
  (* altera_attribute = {" -name SYNCHRONIZER_IDENTIFICATION OFF "} *)  logic  [15:0] b_d ; 
  (* altera_attribute = {" -name SYNCHRONIZER_IDENTIFICATION OFF "} *)  logic a_msb_sign_1 [8] ; 
  (* altera_attribute = {" -name SYNCHRONIZER_IDENTIFICATION OFF "} *)  logic b_msb_sign_1 [8] ; 
  (* altera_attribute = {" -name SYNCHRONIZER_IDENTIFICATION OFF "} *) logic [47:0] out_1,c_1,c_2 ; 




 assign a_d = a[31] ? ~a + 1 : a ; 
 assign b_d   = b[15] ? ~b + 1 : b ; 


assign a_reg_lsb  = a_d[15:0] ;
assign a_reg_msb =  a_d[31:16] ;  

always_ff@(posedge clk)begin 
    if(!reset_n)begin 
        a_reg_lsb_1 <=  0 ; 
        a_reg_msb_1 <=  0 ; 
        b_1         <=  0 ; 
    end 
    else begin 
        a_reg_lsb_1 <=  a_reg_lsb ; 
        a_reg_msb_1 <=  a_reg_msb ; 
        b_1         <=  b_d ; 
    end 
end

always_ff@(posedge clk)begin 
    if(!reset_n) begin 
        lsb_mul <= 0 ;
        msb_mul <= 0 ; 
    end 
    else begin 
        lsb_mul <= a_reg_lsb_1 * b_1 ; 
        msb_mul <= a_reg_msb_1 * b_1 ; 
    end 
end 

always_ff@(posedge clk)begin 
    if(!reset_n) begin 
        lsb_mul_1 <= 0 ;
        lsb_mul_2 <= 0 ; 
        lsb_mul_3 <= 0 ; 
        msb_mul_1 <= 0 ; 
        msb_mul_2 <= 0 ; 
        msb_mul_3 <= 0 ; 
    end 
    else begin 
        lsb_mul_1 <= lsb_mul   ; 
        lsb_mul_2 <= lsb_mul_1 ; 
        lsb_mul_3 <= lsb_mul_2 ; 
        msb_mul_1 <= msb_mul   ; 
        msb_mul_2 <= msb_mul_1 ; 
        msb_mul_3 <= msb_mul_2 ;
    end 
 end 
 
always_ff@(posedge clk)begin 
    if(!reset_n)begin 
         out_1 <=  0 ; 
         c_1 <=    0 ; 
         c_2 <=    0 ;    
    end 
    else begin 
         out_1 <= ((msb_mul_3) << 16) + lsb_mul_3 ; 
         c_1 <= out_1 ;
         c_2 <= c_1 ;    
    end 
end 

integer i ; 
always_ff@(posedge clk) begin 

      if(!reset_n)begin 
         a_msb_sign_1[0] <= 0  ; 
         b_msb_sign_1[0] <= 0  ; 
    end 
    else begin 
        a_msb_sign_1[0] <= a[31] ; 
        b_msb_sign_1[0] <= b[15] ;   
    end 
    if(!reset_n)begin 
        for(i = 0 ; i < 7 ;i++) begin 
	      a_msb_sign_1[i+1] <= 0 ; 
	      b_msb_sign_1[i+1] <= 0 ;  
        end 
    end 
    else begin 
       for(i = 0 ; i < 7 ;i++) begin 
	     a_msb_sign_1[i+1]  <=a_msb_sign_1[i] ; 
	     b_msb_sign_1[i+1] <= b_msb_sign_1[i]  ; 
       end 
   end    
end 

// always_ff@(posedge clk) begin 
  
// end 


assign c = (a_msb_sign_1[7] ^ b_msb_sign_1[7]) ? ~c_2 + 1  : c_2 ; 

endmodule 


