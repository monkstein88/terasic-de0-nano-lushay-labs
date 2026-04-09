`timescale 1ns / 1ps

module edge_detect_tb;

    // Test parameters
    localparam CLK_PERIOD = 10; // 10ns clock period (100MHz)
    
    // DUT signals
    logic clk_i;
    logic arst_n_i;
    logic din_i;
    logic dpulse_o;
    
    // Test control
    int test_count = 0;
    int pass_count = 0;
    int fail_count = 0;
    
    // Clock generation
    initial begin
        clk_i = 0;
        forever #(CLK_PERIOD/2) clk_i = ~clk_i;
    end
    
    // DUT instantiation - we'll test one configuration at a time
    edge_detect #(
        .IN_EDGE_TYPE(1'b1),        // Rising edge
        .OUT_PULSE_EXTEND(1),       // Single cycle pulse
        .OUT_PULSE_IGNORE_RST(1'b0) // Reset affects pulse
    ) dut (
        .clk_i(clk_i),
        .arst_n_i(arst_n_i),
        .din_i(din_i),
        .dpulse_o(dpulse_o)
    );
    
    // Test task to check results
    task check_result(input expected, input actual, input string test_name);
        test_count++;
        if (expected === actual) begin
            $display("PASS: %s - Expected: %b, Got: %b", test_name, expected, actual);
            pass_count++;
        end else begin
            $display("FAIL: %s - Expected: %b, Got: %b", test_name, expected, actual);
            fail_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting edge_detect testbench...");
        $display("Testing Rising Edge Detection with Single Pulse");
        
        // Initialize signals
        arst_n_i = 0;
        din_i = 0;
        
        // Reset sequence
        repeat(5) @(posedge clk_i);
        arst_n_i = 1;
        repeat(2) @(posedge clk_i);
        
        // Test 1: Check initial state
        check_result(1'b0, dpulse_o, "Initial state after reset");
        
        // Test 2: Generate rising edge
        din_i = 0;
        @(posedge clk_i);
        din_i = 1;
        @(posedge clk_i);
        check_result(1'b1, dpulse_o, "Rising edge detection");
        
        // Test 3: Pulse should end after one cycle
        @(posedge clk_i);
        check_result(1'b0, dpulse_o, "Pulse ends after one cycle");
        
        // Test 4: No pulse when input stays high
        repeat(3) @(posedge clk_i);
        check_result(1'b0, dpulse_o, "No pulse when input stays high");
        
        // Test 5: Generate falling edge (should not trigger)
        din_i = 0;
        @(posedge clk_i);
        check_result(1'b0, dpulse_o, "Falling edge should not trigger");
        
        // Test 6: Another rising edge
        din_i = 1;
        @(posedge clk_i);
        check_result(1'b1, dpulse_o, "Second rising edge detection");
        
        // Test 7: Reset during operation
        arst_n_i = 0;
        @(posedge clk_i);
        check_result(1'b0, dpulse_o, "Reset clears output");
        
        // Test 8: Recovery from reset
        arst_n_i = 1;
        din_i = 0;
        repeat(2) @(posedge clk_i);
        din_i = 1;
        @(posedge clk_i);
        check_result(1'b1, dpulse_o, "Recovery from reset works");
        
        // Test 9: Multiple rapid edges
        din_i = 0;
        @(posedge clk_i);
        check_result(1'b0, dpulse_o, "Output low between edges");
        
        din_i = 1;
        @(posedge clk_i);
        check_result(1'b1, dpulse_o, "Rapid edge 1");
        
        din_i = 0;
        @(posedge clk_i);
        din_i = 1;
        @(posedge clk_i);
        check_result(1'b1, dpulse_o, "Rapid edge 2");
        
        // Final results
        repeat(5) @(posedge clk_i);
        
        $display("\n=== TEST SUMMARY ===");
        $display("Total Tests: %0d", test_count);
        $display("Passed: %0d", pass_count);
        $display("Failed: %0d", fail_count);
        
        if (fail_count == 0) begin
            $display("ALL TESTS PASSED!");
        end else begin
            $display("SOME TESTS FAILED!");
        end
        
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $display("ERROR: Testbench timeout!");
        $finish;
    end
    
    // Waveform dump
    initial begin
        $dumpfile("edge_detect_tb.vcd");
        $dumpvars(0, edge_detect_tb);
    end

endmodule

