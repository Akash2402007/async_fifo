`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 29.11.2026 13:26:30
// Design Name: 
// Module Name: tb_assync_fifo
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






module tb_async_fifo;

    parameter DATA_WIDTH = 8;
    parameter ADDR_WIDTH = 3;
    parameter DEPTH = 1 << ADDR_WIDTH;

    reg wclk, rclk;
    reg wrst_n, rrst_n;

    reg w_en, r_en;
    reg [DATA_WIDTH-1:0] data_in;

    wire [DATA_WIDTH-1:0] data_out;
    wire full, empty;

    reg [DATA_WIDTH-1:0] expected [0:DEPTH-1];

    integer i;
    integer errors;
    integer timeout_count;


    // DUT Instantiation

    async_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .wclk(wclk),
        .rclk(rclk),

        .wrst_n(wrst_n),
        .rrst_n(rrst_n),

        .w_en(w_en),
        .r_en(r_en),

        .data_in(data_in),
        .data_out(data_out),

        .full(full),
        .empty(empty)
    );


    // Write clock: 100 MHz

    initial wclk = 0;
    always #5 wclk = ~wclk;


    // Read clock: approximately 71.4 MHz

    initial rclk = 0;
    always #7 rclk = ~rclk;


    // Write task

    task write_data;
        input [DATA_WIDTH-1:0] din;

        begin
            @(negedge wclk);

            if (full !== 1'b0) begin
                $display("ERROR: Write attempted while FIFO FULL at %0t", $time);
                errors = errors + 1;
            end
            else begin

                w_en = 1'b1;
                data_in = din;

                @(posedge wclk);
                #1;

                w_en = 1'b0;

                $display("WRITE: Data = %h at time %0t", din, $time);

            end
        end
    endtask


    // Read task with data comparison

    task read_data;
        input [DATA_WIDTH-1:0] expected_data;

        begin

            @(negedge rclk);

            timeout_count = 0;

            // Wait for synchronized write pointer
            while ((empty !== 1'b0) && (timeout_count < 20)) begin
                @(negedge rclk);
                timeout_count = timeout_count + 1;
            end

            if (empty !== 1'b0) begin

                $display("ERROR: FIFO remained EMPTY");
                errors = errors + 1;

            end
            else begin

                r_en = 1'b1;

                // Capture data before read pointer advances
                #1;

                if (data_out !== expected_data) begin

                    $display(
                        "DATA MISMATCH: Expected = %h, Received = %h at %0t",
                        expected_data, data_out, $time
                    );

                    errors = errors + 1;

                end
                else begin

                    $display(
                        "READ SUCCESS: Data = %h at time %0t",
                        data_out, $time
                    );

                end

                @(posedge rclk);
                #1;

                r_en = 1'b0;

            end

        end
    endtask


    // Main Test Sequence

    initial begin

        wrst_n = 0;
        rrst_n = 0;

        w_en = 0;
        r_en = 0;

        data_in = 0;
        errors = 0;


        $display("\n================================");
        $display(" ASYNCHRONOUS FIFO VERIFICATION ");
        $display("================================\n");


        // TEST 1: RESET

        #32;

        wrst_n = 1;
        rrst_n = 1;

        #30;

        if (full === 0 && empty === 1)
            $display("TEST 1 PASSED: RESET");
        else begin
            $display("TEST 1 FAILED: RESET");
            errors = errors + 1;
        end


        // TEST 2: WRITE DEPTH WORDS

        $display("\nTEST 2: FIFO WRITE");

        for (i = 0; i < DEPTH; i = i + 1) begin

            expected[i] = 8'h10 + i;

            write_data(expected[i]);

        end


        // TEST 3: FULL DETECTION

        #1;

        if (full === 1'b1)
            $display("\nTEST 3 PASSED: FULL DETECTION");
        else begin
            $display("\nTEST 3 FAILED: FULL NOT DETECTED");
            errors = errors + 1;
        end


        // TEST 4: OVERFLOW PROTECTION

        $display("\nTEST 4: OVERFLOW PROTECTION");

        @(negedge wclk);

        w_en = 1'b1;
        data_in = 8'hEE;

        @(posedge wclk);
        #1;

        w_en = 1'b0;

        if (full === 1'b1)
            $display("TEST 4 PASSED: FIFO REJECTED EXTRA WRITE");
        else begin
            $display("TEST 4 FAILED: FULL FLAG LOST");
            errors = errors + 1;
        end


        // TEST 5: READ ALL STORED DATA

        $display("\nTEST 5: FIFO READ AND DATA INTEGRITY");

        for (i = 0; i < DEPTH; i = i + 1) begin

            read_data(expected[i]);

        end


        // TEST 6: EMPTY DETECTION

        #1;

        if (empty === 1'b1)
            $display("\nTEST 6 PASSED: EMPTY DETECTION");
        else begin
            $display("\nTEST 6 FAILED: EMPTY NOT DETECTED");
            errors = errors + 1;
        end


        // TEST 7: UNDERFLOW PROTECTION

        $display("\nTEST 7: UNDERFLOW PROTECTION");

        @(negedge rclk);

        r_en = 1'b1;

        @(posedge rclk);
        #1;

        r_en = 1'b0;

        if (empty === 1'b1)
            $display("TEST 7 PASSED: FIFO REJECTED EXTRA READ");
        else begin
            $display("TEST 7 FAILED: EMPTY FLAG LOST");
            errors = errors + 1;
        end


        // TEST 8: RECOVERY AFTER UNDERFLOW ATTEMPT

        $display("\nTEST 8: FIFO RECOVERY");

        write_data(8'h5A);

        read_data(8'h5A);

        #2;

        if (empty === 1'b1)
            $display("TEST 8 PASSED: FIFO RECOVERY");
        else begin
            $display("TEST 8 FAILED: FIFO RECOVERY");
            errors = errors + 1;
        end


        // FINAL RESULT

        #30;

        $display("\n================================");

        if (errors == 0)
            $display(" ALL TESTS PASSED SUCCESSFULLY ");
        else
            $display(" TEST FAILED: %0d ERRORS ", errors);

        $display("================================\n");

        $finish;

    end

endmodule

