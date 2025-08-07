`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 13.03.2025 19:47:07
// Design Name: 
// Module Name: xoroper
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
//////////////////////////////////////////////////////////////////////////////////


module xoroper(
    input  wire [31:0] A,
    input  wire [31:0] B,
    output wire [31:0] Y
);
    assign Y = A ^ B;
endmodule

