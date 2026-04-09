`timescale 1ns/1ps

module debounce_tb;

  // Testbench parameters - using faster clock for simulation
  localparam CLK_FREQ = 1_000_000;      // 1 MHz for faster simulation
  localparam DEBOUNCE_TIME_MS = 10;     // 10 ms debounce time
  localparam CLK_PERIOD = 1_000_000_000 / CLK_FREQ; // in ns
  localparam DEBOUNCE_CYCLES = (CLK_FREQ / 1000) * DEBOUNCE_TIME_MS;
  
  // Testbench signals
  logic arst_n;
  logic clk;
  logic din;
  logic deb_o;
  
  // Test control
  int test_num = 0;
  int errors = 0;
  
  // Instantiate DUT with default init value
  debounce #(
    .CLK_FREQ(CLK_FREQ),
    .DEBOUNCE_TIME_MS(DEBOUNCE_TIME_MS),
    .DEBOUNCE_INIT_VAL(1'b0)
  ) dut (
    .arst_n_i(arst_n),
    .clk_i(clk),
    .din_i(din),
    .deb_o(deb_o)
  );
  
  // Clock generation
  initial begin
    clk = 0;
    forever #(CLK_PERIOD/2) clk = ~clk;
  end
  
  // Task to wait for a number of clock cycles
  task wait_cycles(int num_cycles);
    repeat(num_cycles) @(posedge clk);
  endtask
  
  // Task to apply glitches (brief pulses)
  task apply_glitch(logic value, int duration_cycles);
    din = value;
    wait_cycles(duration_cycles);
    din = ~value;
  endtask
  
  // Task to check expected output
  task check_output(logic expected, string test_name);
    if (deb_o !== expected) begin
      $display("ERROR [%0t ns] %s: Expected deb_o=%b, got %b", 
               $time, test_name, expected, deb_o);
      errors++;
    end else begin
      $display("PASS [%0t ns] %s: deb_o=%b as expected", 
               $time, test_name, deb_o);
    end
  endtask
  
  // Main test sequence
  initial begin
    $display("\n========================================");
    $display("Starting Debounce Testbench");
    $display("CLK_FREQ = %0d Hz", CLK_FREQ);
    $display("DEBOUNCE_TIME_MS = %0d ms", DEBOUNCE_TIME_MS);
    $display("DEBOUNCE_CYCLES = %0d", DEBOUNCE_CYCLES);
    $display("CLK_PERIOD = %0d ns", CLK_PERIOD);
    $display("========================================\n");
    
    // Initialize signals
    arst_n = 1;
    din = 0;
    
    // Test 1: Apply reset
    test_num++;
    $display("\n--- Test %0d: Reset Test ---", test_num);
    arst_n = 0;
    wait_cycles(5);
    check_output(1'b0, "Reset state");
    arst_n = 1;
    wait_cycles(5);
    check_output(1'b0, "After reset release");
    
    // Test 2: Short glitches should be filtered out
    test_num++;
    $display("\n--- Test %0d: Glitch Filtering (short pulses) ---", test_num);
    din = 0;
    wait_cycles(10);
    
    // Apply several short glitches
    for (int i = 0; i < 5; i++) begin
      apply_glitch(1'b1, 3); // 3-cycle glitch
      wait_cycles(5);
    end
    wait_cycles(10);
    check_output(1'b0, "After short glitches");
    
    // Test 3: Stable transition from 0 to 1
    test_num++;
    $display("\n--- Test %0d: Clean Transition 0->1 ---", test_num);
    din = 0;
    wait_cycles(10);
    din = 1;
    
    // Should still be 0 before debounce completes
    wait_cycles(DEBOUNCE_CYCLES - 5);
    check_output(1'b0, "Before debounce complete");
    
    // Wait for debounce to complete
    wait_cycles(10);
    check_output(1'b1, "After debounce complete");
    
    // Test 4: Glitches during debouncing should restart counter
    test_num++;
    $display("\n--- Test %0d: Glitch During Debounce ---", test_num);
    din = 1;
    wait_cycles(10);
    din = 0; // Start transition to 0
    
    // Midway through debounce, apply a glitch
    wait_cycles(DEBOUNCE_CYCLES / 2);
    din = 1; // Glitch back to 1
    wait_cycles(5);
    din = 0; // Back to 0 (counter should restart)
    
    // Output should still be 1
    wait_cycles(DEBOUNCE_CYCLES - 10);
    check_output(1'b1, "Glitch restarted counter");
    
    // Now wait full debounce time
    wait_cycles(20);
    check_output(1'b0, "After full debounce from glitch");
    
    // Test 5: Stable transition from 1 to 0
    test_num++;
    $display("\n--- Test %0d: Clean Transition 1->0 ---", test_num);
    din = 0;
    wait_cycles(10);
    din = 1;
    wait_cycles(DEBOUNCE_CYCLES + 10);
    check_output(1'b1, "Stable at 1");
    
    din = 0;
    wait_cycles(DEBOUNCE_CYCLES + 10);
    check_output(1'b0, "Transitioned to 0");
    
    // Test 6: Multiple rapid transitions (bouncing)
    test_num++;
    $display("\n--- Test %0d: Rapid Bouncing ---", test_num);
    din = 0;
    wait_cycles(10);
    
    // Simulate button bouncing
    for (int i = 0; i < 10; i++) begin
      din = ~din;
      wait_cycles($urandom_range(5, 20));
    end
    din = 1; // Settle to 1
    
    wait_cycles(DEBOUNCE_CYCLES + 10);
    check_output(1'b1, "After bouncing settled to 1");
    
    // Test 7: Reset during debouncing
    test_num++;
    $display("\n--- Test %0d: Reset During Debounce ---", test_num);
    din = 1;
    wait_cycles(10);
    din = 0; // Start transition
    wait_cycles(DEBOUNCE_CYCLES / 2); // Halfway through
    
    arst_n = 0; // Apply reset
    wait_cycles(3);
    check_output(1'b0, "During reset");
    arst_n = 1;
    wait_cycles(5);
    check_output(1'b0, "After reset with din=0");
    
    // Test 8: Verify timing accuracy
    test_num++;
    $display("\n--- Test %0d: Timing Verification ---", test_num);
    din = 0;
    wait_cycles(20);
    
    din = 1;
    fork
      begin
        wait_cycles(DEBOUNCE_CYCLES - 3);
        if (deb_o !== 1'b0) begin
          $display("ERROR: Output changed too early");
          errors++;
        end
      end
      begin
        wait_cycles(DEBOUNCE_CYCLES + 5);
        if (deb_o !== 1'b1) begin
          $display("ERROR: Output didn't change in time");
          errors++;
        end else begin
          $display("PASS: Timing accurate");
        end
      end
    join
    
    wait_cycles(20);
    
    // Test Summary
    $display("\n========================================");
    $display("Test Summary");
    $display("========================================");
    $display("Total tests run: %0d", test_num);
    if (errors == 0) begin
      $display("Result: ALL TESTS PASSED!");
    end else begin
      $display("Result: %0d ERRORS DETECTED", errors);
    end
    $display("========================================\n");
    
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #(CLK_PERIOD * DEBOUNCE_CYCLES * 100);
    $display("\nERROR: Simulation timeout!");
    $finish;
  end
  
  // Optional: Dump waveforms
  initial begin
    $dumpfile("debounce_tb.vcd");
    $dumpvars(0, debounce_tb);
  end

endmodule