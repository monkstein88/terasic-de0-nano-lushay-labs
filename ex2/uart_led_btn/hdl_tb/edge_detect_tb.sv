/* Testbench for the edge detection module */
`timescale 1ns / 1ps // Note: The simulation time unit must be set to 1 [ns]

module edge_detect_tb;

  // =============================================================================
  // TESTBENCH PARAMETERS AND CONSTANTS
  // =============================================================================
  // Testbench parameters - matching DUT's:
  localparam CLK_FREQ = 50_000_000; // External Clock source, in [Hz]
  localparam CLK_PERIOD = 20; // External Clock source, in [ns]
  // Testbench parameters - for simulation:
  localparam SIMULATION_TIME = 100_000_000; // Simulation time in [ns] - used watchdog/timeout

  // =============================================================================
  // TESTBENCH SIGNALS
  // ============================================================================= 
  // UUT signals:
  logic clk;          // Clock signal 
  logic rst_n;        // (Asyncrhonous) reset input - active low 
  logic din;          // Edge detect: Digital signal input 
  logic dout_fall;    // Edge detect: Digital output - for falling edge
  logic dout_rise;    // Edge detect: Digital output - for rising edge

  // Testbench variables: 
  int test_count = 0;
  int fail_count = 0;
  int pass_count = 0; 

  // =============================================================================
  // CLOCK GENERATION
  // =============================================================================
  initial begin 
    clk = 1'b0; // Init state - low
    forever #(CLK_PERIOD/2) clk = ~clk; // Toggle clock every half period
  end

  // =============================================================================
  // UNIT UNDER TEST (UUT) INSTANTIATION
  // =============================================================================
  // UUT Instantiation - Detecting Falling Edge, Extended Pulse, Reset Not Ignored   
  edge_detect #(
    .IN_EDGE_TYPE(1'b0), 
    .OUT_PULSE_EXTEND(4),
    .OUT_PULSE_IGNORE_RST(1'b0) 
  ) uut_extend_fall_ignore_rst (
    .clk_i(clk),
    .arst_n_i(rst_n),
    .din_i(din),
    .dpulse_o(dout_fall)
  )

  // UUT Instantiation - Detecting Rising Edge, Extended Pulse, Reset Not Ignored  
  edge_detect #(
    .IN_EDGE_TYPE(1'b0), 
    .OUT_PULSE_EXTEND(4),
    .OUT_PULSE_IGNORE_RST(1'b0) 
  ) uut_extend_rise_ignore_rst (
    .clk_i(clk),
    .arst_n_i(rst_n),
    .din_i(din),
    .dpulse_o(dout_rise)
  )

  // =============================================================================
  // TASKS AND FUNCTIONS
  // =============================================================================
  // Task to wait for a number of tb time units - not clock cycles
  task automatic wait_period (input int num_time_units);
    #(num_time_units);
  endtask 

  // Task to wait for a number of clock cycles
  task automatic wait_cycles (input int num_cycles);
    repeat(num_cycles) @(posedge clk);
  endtask 

  // Task to check expected output
  task automatic check_output( input string test_descr
                               input logic actual_out, 
                               input logic expected_out);
    if(expected_out === actual_out) begin
         $display("  [PASS] %s - Expected: %b, Got: %b", test_descr, expected_out, actual_out);
         pass_count++;
    end else begin  
         $display("  [FAIL] %s - Expected: %b, Got: %b", test_descr, expected_out, actual_out);
         fail_count++;
    end 
  endtask

  task automatic apply_reset(input int cycles = 0);
    rst_n = 1'b0;
    wait_cycles(cycles);
    #1; // Leave some time minimum time 
    rst_n = 1'b1; 
  endtask

  // =============================================================================
  // TEST SEQUENCE 
  // =============================================================================
  // Main Test Sequence 
  initial begin  
    // Display testbench header information
    $display("\n========================================");
    $display("Edge Detect Testbench Starting...");
    $display("========================================");
    $display("Clock Frequency: %0d [Hz]", CLK_PERIOD);    
    $display("Clock Period: %0d [ns]", CLK_PERIOD);
    $display("Edge Detection Type: %s", "Both FALLING and RISING");
    $display("Edge Pulse Extension: %0d [clks]", 4);
    $display("Edge Pulse Ignoring Reset: %s", "No");
    $display("");

    // Wait for short time before initilization and executing test cases - to observe initial conditions/outputs stat
    wait_period(100); 

    //  TEST 1: At power-up/initial state — no phantom pulses
    test_count++;
    $display("\n=== TEST %0d: At Power-up - 'din': %0b and 'rst_n': %0b - checking for no phantom edge pulses ===", din, rst_n);
    apply_reset(0); // Don't wait for clock cycles, just utilize the internal minimal (time unit) delay
    check_output("Edge output (fall) at power-up: ", dout_fall, 1'b0);
    check_output("Edge output (rise) at power-up: ", dout_rise, 1'b0); 

    // Initialize signals
    rst_n = 1'b1; // Deassert reset
    din   = 1'b0; // Initial input value
 
    // Wait for a few clock cycles - again observe 
    wait_cycles(10); 

    //  TEST 2: Short reset asserted — no phantom pulses
    test_count++;
    $display("\n=== TEST %0d: Applying short reset and release - checking for no phantom edge pulses and after effects ===",);
    apply_reset(0); // Don't wait for clock cycles, just utilize the internal minimal (time unit) delay
    check_output("Edge output (fall) immediately after 'rst_n' pulse: ", dout_fall, 1'b0);
    check_output("Edge output (rise) immediately after 'rst_n' pulse: ", dout_rise, 1'b0);
    wait_cycles(1); 
    check_output("Edge output (fall) 1 clk after 'rst_n' pulse: ", dout_fall, 1'b0);
    check_output("Edge output (rise) 1 clk after 'rst_n' pulse: ", dout_rise, 1'b0);
    wait_cycles(1); 
    check_output("Edge output (fall) 1 clk after 'rst_n' pulse: ", dout_fall, 1'b0);
    check_output("Edge output (rise) 1 clk after 'rst_n' pulse: ", dout_rise, 1'b0);
    wait_cycles(1); 

     //  TEST 3: Power-up / reset — no phantom pulses
    test_count++;
    $display("\n=== TEST %0d: Applying  - no phantom pulses ===",);
    apply_reset(0); // Don't wait for clock cycles, just utilize the internal minimal (time unit) delay
    check_output("Edge output (fall) at 'rst_n': ", dout_fall, 1'b0);
    check_output("Edge output (rise) at 'rst_n': ", dout_rise, 1'b0);   


    // Test Summary
    $display("\n========================================");
    $display("Testbench Completed. Summary: ");
    $display("========================================");
    $display("Total tests run: %0d", test_count);
    if(fail_count == 0) begin 
      $display("Result: ALL TESTS PASSED!");
    end else begin   
      $display("Result: %0d failed tests detected!", fail_count);
    end 
    $display("========================================\n");

    $finish;
  end 
  // =============================================================================
  // WAVEFORM DUMPING 
  // =============================================================================
  initial begin 
    $dumpfile("edge_detect_tb.vcd");
    $dumpvars(0, edge_detect_tb);
  end  

  // =============================================================================
  // TIMEOUT WATCHDOG
  // =============================================================================
  initial begin 
    #(SIMULATION_TIME); // Generous timeout 
    $error("ERROR: Testbench simulation timeout!");
    $finish; 
  end


endmodule