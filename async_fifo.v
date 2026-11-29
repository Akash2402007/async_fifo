`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 29.11.2026 13:21:49
// Design Name: 
// Module Name: async_fifo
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



module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 3
)(
    input wclk,
    input wrst_n,
    input w_en,
    input [DATA_WIDTH-1:0] data_in,
    output full,

    input rclk,
    input rrst_n,
    input r_en,
    output [DATA_WIDTH-1:0] data_out,
    output empty
);

    localparam PTR_WIDTH = ADDR_WIDTH + 1;

    // Binary and Gray pointers
    wire [PTR_WIDTH-1:0] b_wptr;
    wire [PTR_WIDTH-1:0] g_wptr;

    wire [PTR_WIDTH-1:0] b_rptr;
    wire [PTR_WIDTH-1:0] g_rptr;

    // Synchronized Gray pointers
    wire [PTR_WIDTH-1:0] g_rptr_sync;
    wire [PTR_WIDTH-1:0] g_wptr_sync;


    // 1. Synchronize read pointer into write domain

    synchronizer #(
        .PTR_WIDTH(PTR_WIDTH)
    ) sync_r2w (
        .clk(wclk),
        .rst_n(wrst_n),
        .d_in(g_rptr),
        .d_out(g_rptr_sync)
    );


    // 2. Synchronize write pointer into read domain

    synchronizer #(
        .PTR_WIDTH(PTR_WIDTH)
    ) sync_w2r (
        .clk(rclk),
        .rst_n(rrst_n),
        .d_in(g_wptr),
        .d_out(g_wptr_sync)
    );


    // 3. Write pointer handler

    wptr_handler #(
        .PTR_WIDTH(PTR_WIDTH)
    ) write_handler (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .w_en(w_en),
        .g_rptr_sync(g_rptr_sync),
        .b_wptr(b_wptr),
        .g_wptr(g_wptr),
        .full(full)
    );


    // 4. Read pointer handler

    rptr_handler #(
        .PTR_WIDTH(PTR_WIDTH)
    ) read_handler (
        .rclk(rclk),
        .rrst_n(rrst_n),
        .r_en(r_en),
        .g_wptr_sync(g_wptr_sync),
        .b_rptr(b_rptr),
        .g_rptr(g_rptr),
        .empty(empty)
    );


    // 5. FIFO memory

    fifo_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) memory (
        .wclk(wclk),
        .w_en(w_en),
        .full(full),
        .b_wptr(b_wptr[ADDR_WIDTH-1:0]),
        .b_rptr(b_rptr[ADDR_WIDTH-1:0]),
        .data_in(data_in),
        .data_out(data_out)
    );

endmodule

