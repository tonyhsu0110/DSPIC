`timescale 1ns/1ps
module bw_multiplier_7x5 (
  input  logic signed [6:0] a,
  input  logic signed [4:0] b,
  output logic signed [11:0] p
);
integer i, j;
logic [11:0] result;
logic [1:0] stage1 [12:0];  // [1]: c, [0]: s
logic [1:0] stage2 [8:0];   // [1]: c, [0]: s
logic [1:0] stage3 [8:0];   // [1]: c, [0]: s
logic [1:0] stage4 [7:0];   // [1]: c, [0]: s


ha h0 ((a[1] & b[0]), (a[0] & b[1]), stage1[0][0], stage1[0][1]);
fa f0 ((a[2] & b[0]), (a[1] & b[1]), (a[0] & b[2]), stage1[1][0], stage1[1][1]);
fa f1 ((a[3] & b[0]), (a[2] & b[1]), (a[1] & b[2]), stage1[2][0], stage1[2][1]);
fa f2 ((a[4] & b[0]), (a[3] & b[1]), (a[2] & b[2]), stage1[3][0], stage1[3][1]);
fa f3 ((a[5] & b[0]), (a[4] & b[1]), (a[3] & b[2]), stage1[4][0], stage1[4][1]);
fa f4 ((~(a[6] & b[0])), (a[5] & b[1]), (a[4] & b[2]), stage1[5][0], stage1[5][1]);
ha h1 ((~(a[6] & b[1])), (a[5] & b[2]), stage1[6][0], stage1[6][1]);

fa f5 ((a[1] & b[3]), (~(a[0] & b[4])), 1, stage1[7][0], stage1[7][1]);
ha h2 ((a[2] & b[3]), (~(a[1] & b[4])), stage1[8][0], stage1[8][1]);
fa f6 ((a[3] & b[3]), (~(a[2] & b[4])), 1, stage1[9][0], stage1[9][1]);
ha h7 ((a[4] & b[3]), (~(a[3] & b[4])), stage1[10][0], stage1[10][1]);
ha h8 ((a[5] & b[3]), (~(a[4] & b[4])), stage1[11][0], stage1[11][1]);
ha h9 ((~(a[6] & b[3])), (~(a[5] & b[4])), stage1[12][0], stage1[12][1]);

ha h10 (stage1[1][0], stage1[0][1], stage2[0][0], stage2[0][1]);
fa f7  (stage1[2][0], stage1[1][1], (a[0] & b[3]), stage2[1][0], stage2[1][1]);
fa f8  (stage1[3][0], stage1[7][0], stage1[2][1], stage2[2][0], stage2[2][1]);
fa f9  (stage1[4][0], stage1[8][0], stage1[3][1], stage2[3][0], stage2[3][1]);
fa f10 (stage1[5][0], stage1[9][0], stage1[4][1], stage2[4][0], stage2[4][1]);
fa f11 (stage1[6][0], stage1[10][0], stage1[5][1], stage2[5][0], stage2[5][1]);
fa f12 (stage1[11][0], (~(a[6] & b[2])), stage1[6][1], stage2[6][0], stage2[6][1]);
ha h11 (stage1[12][0], stage1[11][1], stage2[7][0], stage2[7][1]);
ha h12 ((a[6] & b[4]), stage1[12][1], stage2[8][0], stage2[8][1]);

ha h13 (stage2[1][0], stage2[0][1], stage3[0][0], stage3[0][1]);
ha h14 (stage2[2][0], stage2[1][1], stage3[1][0], stage3[1][1]);
fa f13 (stage2[3][0], stage2[2][1], stage1[7][1], stage3[2][0], stage3[2][1]);
fa f14 (stage2[4][0], stage2[3][1], stage1[8][1], stage3[3][0], stage3[3][1]);
fa f15 (stage2[5][0], stage2[4][1], stage1[9][1], stage3[4][0], stage3[4][1]);
fa f16 (stage2[6][0], stage2[5][1], stage1[10][1], stage3[5][0], stage3[5][1]);
ha h15 (stage2[7][0], stage2[6][1], stage3[6][0], stage3[6][1]);
ha h16 (stage2[8][0], stage2[7][1], stage3[7][0], stage3[7][1]);
ha h17 (1, stage2[8][1], stage3[8][0], stage3[8][1]);

assign result[0] = (a[0] & b[0]);
assign result[1] = stage1[0][0];
assign result[2] = stage2[0][0];
assign  result[3] = stage3[0][0];
ha h18 (stage3[1][0], stage3[0][1], result[4], stage4[0][1]);
fa f17 (stage3[2][0], stage3[1][1], stage4[0][1], result[5], stage4[1][1]);
fa f18 (stage3[3][0], stage3[2][1], stage4[1][1], result[6], stage4[2][1]);
fa f19 (stage3[4][0], stage3[3][1], stage4[2][1], result[7], stage4[3][1]);
fa f20 (stage3[5][0], stage3[4][1], stage4[3][1], result[8], stage4[4][1]);
fa f21 (stage3[6][0], stage3[5][1], stage4[4][1], result[9], stage4[5][1]);
fa f22 (stage3[7][0], stage3[6][1], stage4[5][1], result[10], stage4[6][1]);
fa f23 (stage3[8][0], stage3[7][1], stage4[6][1], result[11], stage4[7][1]);
    
assign p = $signed(result);

endmodule

module ha (
  input logic a, b, 
  output logic s, c
);

always_comb begin
    s = a ^ b;
    c = a & b;
end
endmodule

module fa (
  input logic a, b, cin, 
  output logic s, c
);

always_comb begin
    s = a ^ b ^ cin;
    c = (a & b) | (b & cin) | (a & cin);  
end
endmodule
