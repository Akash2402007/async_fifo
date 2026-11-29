`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 29.11.2026 13:13:08
// Design Name: 
// Module Name: rptr_handler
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



module rptr_handler #(
    parameter PTR_WIDTH = 4
)(
    input rclk,
    input rrst_n,
    input r_en,

    input [PTR_WIDTH-1:0] g_wptr_sync,

    output reg [PTR_WIDTH-1:0] b_rptr,
    output reg [PTR_WIDTH-1:0] g_rptr,

    output reg empty
);

    reg [PTR_WIDTH-1:0] b_rptr_next;
    reg [PTR_WIDTH-1:0] g_rptr_next;

    wire rempty;

    // Calculate next binary read pointer
    always @(*) begin
        b_rptr_next = b_rptr + (r_en & ~empty);
    end

    // Binary to Gray conversion
    always @(*) begin
        g_rptr_next = (b_rptr_next >> 1) ^ b_rptr_next;
    end

    // FIFO empty condition
    assign rempty = (g_wptr_sync == g_rptr_next);

    // Update binary and Gray read pointers
    always @(posedge rclk or negedge rrst_n) begin

        if (!rrst_n) begin
            b_rptr <= 0;
            g_rptr <= 0;
        end

        else begin
            b_rptr <= b_rptr_next;
            g_rptr <= g_rptr_next;
        end

    end

    // Update EMPTY flag
    always @(posedge rclk or negedge rrst_n) begin

        if (!rrst_n)
            empty <= 1'b1;

        else
            empty <= rempty;

    end

endmodule

