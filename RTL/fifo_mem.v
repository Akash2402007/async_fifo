`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 29.11.2026 13:17:35
// Design Name: 
// Module Name: fifo_mem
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



module fifo_mem #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 3
)(
    input wclk,
    input w_en,
    input full,

    input [ADDR_WIDTH-1:0] b_wptr,
    input [ADDR_WIDTH-1:0] b_rptr,

    input [DATA_WIDTH-1:0] data_in,

    output [DATA_WIDTH-1:0] data_out
);

    localparam DEPTH = 1 << ADDR_WIDTH;

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    // Read operation
    assign data_out = mem[b_rptr];

    // Write operation
    always @(posedge wclk) begin

        if (w_en && !full)
            mem[b_wptr] <= data_in;

    end

endmodule

