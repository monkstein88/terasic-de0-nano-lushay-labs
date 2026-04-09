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
    
    // Test task for edge detection
    task test_edge_detection(input edge_type, input pulse_length, input ignore_rst);
        $display("\n=== Testing Edge Detection: Edge=%s, Pulse=%0d, IgnoreRst=%b ===", 
                 edge_type ? "RISING" : "FALLING", pulse_length, ignore_rst);
        
        // Reset sequence
        arst_n_i = 0;
        din_i = edge_type; // Start with opposite of expected edge
        repeat(5) @(posedge clk_i);
        arst_n_i = 1;
        repeat(2) @(posedge clk_i);
        
        // Check initial state
        check_result(1'b0, dpulse_o, "Initial state after reset");
        
        // Generate edge
        din_i = ~edge_type;
        @(posedge clk_i);
        din_i = edge_type;
        @(posedge clk_i);
        
        // Check pulse generation
        if (pulse_length <= 1) begin
            check_result(1'b1, dpulse_o, "Single cycle pulse detection");
            @(posedge clk_i);
            check_result(1'b0, dpulse_o, "Pulse should end after one cycle");
        end else begin
            // Check extended pulse
            for (int i = 0; i < pulse_length; i++) begin
                check_result(1'b1, dpulse_o, $sformatf("Extended pulse cycle %0d", i+1));
                @(posedge clk_i);
            end
            check_result(1'b0, dpulse_o, "Extended pulse should end");
        end
        
        // Test no false edges
        repeat(5) @(posedge clk_i);
        check_result(1'b0, dpulse_o, "No false edges");
        
        // Test reset during pulse (if applicable)
        if (!ignore_rst && pulse_length > 3) begin
            // Generate another edge
            din_i = ~edge_type;
            @(posedge clk_i);
            din_i = edge_type;
            @(posedge clk_i);
            
            // Reset in middle of pulse
            repeat(2) @(posedge clk_i);
            arst_n_i = 0;
            @(posedge clk_i);
            check_result(1'b0, dpulse_o, "Reset should terminate pulse");
            arst_n_i = 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting edge_detect testbench...");
        
        // Initialize signals
        arst_n_i = 0;
        din_i = 0;
        
        // Wait for initial reset
        repeat(10) @(posedge clk_i);
        
        // Test 1: Rising edge, single pulse, reset affects pulse
        edge_detect #(
            .IN_EDGE_TYPE(1'b1),
            .OUT_PULSE_EXTEND(1),
            .OUT_PULSE_IGNORE_RST(1'b0)
        ) dut1 (
            .clk_i(clk_i),
            .arst_n_i(arst_n_i),
            .din_i(din_i),
            .dpulse_o(dpulse_o)
        );
        
        test_edge_detection(1'b1, 1, 1'b0);
        
        $finish_dut1: $finish;
        
    end
    
    // Test multiple configurations
    initial begin
        #1000; // Wait for first test to complete
        
        // Test 2: Falling edge, extended pulse
        edge_detect #(
            .IN_EDGE_TYPE(1'b0),
            .OUT_PULSE_EXTEND(5),
            .OUT_PULSE_IGNORE_RST(1'b0)
        ) dut2 (
            .clk_i(clk_i),
            .arst_n_i(arst_n_i),
            .din_i(din_i),
            .dpulse_o(dpulse_o)
        );
        
        test_edge_detection(1'b0, 5, 1'b0);
        
        #1000;
        
        // Test 3: Rising edge, extended pulse, ignore reset
        edge_detect #(
            .IN_EDGE_TYPE(1'b1),
            .OUT_PULSE_EXTEND(8),
            .OUT_PULSE_IGNORE_RST(1'b1)
        ) dut3 (
            .clk_i(clk_i),
            .arst_n_i(arst_n_i),
            .din_i(din_i),
            .dpulse_o(dpulse_o)
        );
        
        test_edge_detection(1'b1, 8, 1'b1);
        
        // Final results
        #100;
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
        #50000;
        $display("ERROR: Testbench timeout!");
        $finish;
    end
    
    // Waveform dump
    initial begin
        $dumpfile("edge_detect_tb.vcd");
        $dumpvars(0, edge_detect_tb);
    end

endmodule
