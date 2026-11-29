`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 29.11.2026 13:01:55
// Design Name: 
// Module Name: wptr_handler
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



module wptr_handler #(
    parameter PTR_WIDTH = 4
)(
    input wclk,
    input wrst_n,
    input w_en,

    input [PTR_WIDTH-1:0] g_rptr_sync,

    output reg [PTR_WIDTH-1:0] b_wptr,
    output reg [PTR_WIDTH-1:0] g_wptr,

    output reg full
);

    reg [PTR_WIDTH-1:0] b_wptr_next;
    reg [PTR_WIDTH-1:0] g_wptr_next;

    wire wfull;

    // Calculate next binary write pointer
    always @(*) begin
        b_wptr_next = b_wptr + (w_en & ~full);
    end

    // Binary to Gray conversion
    always @(*) begin
        g_wptr_next = (b_wptr_next >> 1) ^ b_wptr_next;
    end

    // FIFO full condition
    assign wfull =
        (g_wptr_next ==
        {~g_rptr_sync[PTR_WIDTH-1:PTR_WIDTH-2],
          g_rptr_sync[PTR_WIDTH-3:0]});

    // Update binary and Gray write pointers
    always @(posedge wclk or negedge wrst_n) begin

        if (!wrst_n) begin
            b_wptr <= 0;
            g_wptr <= 0;
        end

        else begin
            b_wptr <= b_wptr_next;
            g_wptr <= g_wptr_next;
        end

    end

    // Update FULL flag
    always @(posedge wclk or negedge wrst_n) begin

        if (!wrst_n)
            full <= 1'b0;

        else
            full <= wfull;

    end

endmodule

