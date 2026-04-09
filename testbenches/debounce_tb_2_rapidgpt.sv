`timescale 1ns / 1ps

module debounce_tb;

  // Parameters for the DUT
  parameter CLK_FREQ = 50_000_000;
  parameter DEBOUNCE_TIME_MS = 1;
  parameter DEBOUNCE_INIT_VAL = 1'b0;
  
  // Testbench parameters
  parameter CLK_PERIOD = 20; // 50MHz clock (20ns period)
  parameter DEBOUNCE_CYCLES = (CLK_FREQ / 1000) * DEBOUNCE_TIME_MS; // 50,000 cycles
  
  // DUT signals
  logic arst_n_i;
  logic clk_i;
  logic din_i;
  logic deb_o;
  
  // Testbench variables
  int test_count = 0;
  int pass_count = 0;
  int fail_count = 0;
  
  // Clock generation
  always #(CLK_PERIOD/2) clk_i = ~clk_i;
  
  // DUT instantiation
  debounce #(
    .CLK_FREQ(CLK_FREQ),
    .DEBOUNCE_TIME_MS(DEBOUNCE_TIME_MS),
    .DEBOUNCE_INIT_VAL(DEBOUNCE_INIT_VAL)
  ) dut (
    .arst_n_i(arst_n_i),
    .clk_i(clk_i),
    .din_i(din_i),
    .deb_o(deb_o)
  );
  
  // Test result checking task
  task check_result(input logic expected, input string test_name);
    test_count++;
    if (deb_o === expected) begin
      $display("✓ PASS: %s - Expected: %b, Got: %b", test_name, expected, deb_o);
      pass_count++;
    end else begin
      $display("✗ FAIL: %s - Expected: %b, Got: %b", test_name, expected, deb_o);
      fail_count++;
    end
  endtask
  
  // Wait for specified number of clock cycles
  task wait_cycles(input int cycles);
    repeat(cycles) @(posedge clk_i);
  endtask
  
  // Apply reset
  task apply_reset();
    arst_n_i = 1'b0;
    wait_cycles(5);
    arst_n_i = 1'b1;
    wait_cycles(2);
  endtask
  
  // Main test sequence
  initial begin
    $display("=== Debounce Module Testbench ===");
    $display("CLK_FREQ: %0d Hz", CLK_FREQ);
    $display("DEBOUNCE_TIME: %0d ms", DEBOUNCE_TIME_MS);
    $display("DEBOUNCE_CYCLES: %0d", DEBOUNCE_CYCLES);
    $display("DEBOUNCE_INIT_VAL: %b", DEBOUNCE_INIT_VAL);
    $display("");
    
    // Initialize signals
    clk_i = 1'b0;
    arst_n_i = 1'b1;
    din_i = DEBOUNCE_INIT_VAL;
    
    wait_cycles(10);
    
    // Test 1: Reset functionality
    $display("--- Test 1: Reset Functionality ---");
    din_i = ~DEBOUNCE_INIT_VAL; // Set input opposite to init value
    wait_cycles(5);
    apply_reset();
    check_result(DEBOUNCE_INIT_VAL, "Reset sets output to DEBOUNCE_INIT_VAL");
    
    // Test 2: No debouncing for stable input
    $display("--- Test 2: Stable Input (No Debouncing Required) ---");
    din_i = ~DEBOUNCE_INIT_VAL;
    wait_cycles(DEBOUNCE_CYCLES + 10);
    check_result(~DEBOUNCE_INIT_VAL, "Stable input after debounce time");
    
    // Test 3: Input change detection and debouncing
    $display("--- Test 3: Input Change and Debouncing ---");
    din_i = DEBOUNCE_INIT_VAL; // Change input back
    wait_cycles(DEBOUNCE_CYCLES - 10); // Wait less than debounce time
    check_result(~DEBOUNCE_INIT_VAL, "Output unchanged before debounce time");
    
    wait_cycles(20); // Complete the debounce time
    check_result(DEBOUNCE_INIT_VAL, "Output changed after debounce time");
    
    // Test 4: Glitch rejection (input bouncing)
    $display("--- Test 4: Glitch Rejection ---");
    din_i = ~DEBOUNCE_INIT_VAL; // Start changing input
    wait_cycles(DEBOUNCE_CYCLES / 4); // Wait 1/4 of debounce time
    
    // Create glitches
    for (int i = 0; i < 5; i++) begin
      din_i = ~din_i;
      wait_cycles(DEBOUNCE_CYCLES / 10);
      din_i = ~din_i;
      wait_cycles(DEBOUNCE_CYCLES / 10);
    end
    
    // Settle on new value
    din_i = ~DEBOUNCE_INIT_VAL;
    check_result(DEBOUNCE_INIT_VAL, "Output unchanged during glitches");
    
    // Wait for debounce to complete
    wait_cycles(DEBOUNCE_CYCLES + 10);
    check_result(~DEBOUNCE_INIT_VAL, "Output changed after glitches settled");
    
    // Test 5: Counter reset on input change
    $display("--- Test 5: Counter Reset on Input Change ---");
    din_i = DEBOUNCE_INIT_VAL; // Change input
    wait_cycles(DEBOUNCE_CYCLES - 5); // Wait almost full debounce time
    din_i = ~DEBOUNCE_INIT_VAL; // Change back (should reset counter)
    wait_cycles(DEBOUNCE_CYCLES - 5); // Wait almost full debounce time again
    check_result(~DEBOUNCE_INIT_VAL, "Output unchanged when counter resets");
    
    wait_cycles(10); // Complete debounce time
    check_result(~DEBOUNCE_INIT_VAL, "Output remains stable after counter reset");
    
    // Test 6: Multiple rapid changes
    $display("--- Test 6: Multiple Rapid Changes ---");
    logic expected_output = deb_o;
    for (int i = 0; i < 10; i++) begin
      din_i = ~din_i;
      wait_cycles($urandom_range(1, DEBOUNCE_CYCLES/2));
    end
    check_result(expected_output, "Output stable during rapid changes");
    
    // Settle and wait for final debounce
    wait_cycles(DEBOUNCE_CYCLES + 10);
    check_result(din_i, "Final output matches settled input");
    
    // Test 7: Reset during debouncing
    $display("--- Test 7: Reset During Debouncing ---");
    din_i = ~deb_o; // Change input
    wait_cycles(DEBOUNCE_CYCLES / 2); // Wait halfway through debounce
    apply_reset();
    check_result(DEBOUNCE_INIT_VAL, "Reset during debouncing works correctly");
    
    // Test 8: Edge cases - very short pulses
    $display("--- Test 8: Short Pulse Rejection ---");
    logic initial_output = deb_o;
    din_i = ~din_i;
    wait_cycles(1); // Very short pulse
    din_i = ~din_i;
    wait_cycles(DEBOUNCE_CYCLES + 10);
    check_result(initial_output, "Short pulses rejected");
    
    // Final summary
    $display("");
    $display("=== Test Summary ===");
    $display("Total Tests: %0d", test_count);
    $display("Passed: %0d", pass_count);
    $display("Failed: %0d", fail_count);
    
    if (fail_count == 0) begin
      $display("🎉 ALL TESTS PASSED!");
    end else begin
      $display("❌ %0d TESTS FAILED", fail_count);
    end
    
    $display("");
    $display("Simulation completed at time: %0t", $time);
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #(CLK_PERIOD * DEBOUNCE_CYCLES * 50); // Generous timeout
    $display("ERROR: Testbench timeout!");
    $finish;
  end
  
  // Optional: Dump waveforms
  initial begin
    $dumpfile("debounce_tb.vcd");
    $dumpvars(0, debounce_tb);
  end

endmodule
