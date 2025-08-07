`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12.02.2025 16:42:13
// Design Name: 
// Module Name: Arith_shift_right
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
///////////////////////////////////////////////////////////////////////////////
`timescale 1ns / 1ps
module Arith_shift_right(
    input  signed [31:0] A, 
    input         [4:0]  n, 
    output signed [31:0] Y  
);
    assign Y = A >>> n;  // Arithmetic right shift operator handles sign extension
endmodule

