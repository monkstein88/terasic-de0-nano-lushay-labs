/* Testbench for the edge detection module */
`timescale 1ns / 1ps // Note: The simulation time unit must be set to 1 [ns]

module edge_detect_tb;

  // =============================================================================
  // TESTBENCH PARAMETERS AND CONSTANTS
  // =============================================================================
  // Testbench parameters - matching UUT's:
  localparam CLK_FREQ = 50_000_000; // External Clock source, in [Hz]
  localparam CLK_PERIOD = 20; // External Clock source, in [ns]
  localparam EXTEND_OUT_PULSE = 4;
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
  int i = 0;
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
    .OUT_PULSE_EXTEND(EXTEND_OUT_PULSE),
    .OUT_PULSE_IGNORE_RST(1'b0) 
  ) UUT_FALL_EDGE_DETECT (
    .clk_i(clk),
    .arst_n_i(rst_n),
    .din_i(din),
    .dpulse_o(dout_fall)
  );

  // UUT Instantiation - Detecting Rising Edge, Extended Pulse, Reset Not Ignored  
  edge_detect #(
    .IN_EDGE_TYPE(1'b1), 
    .OUT_PULSE_EXTEND(EXTEND_OUT_PULSE),
    .OUT_PULSE_IGNORE_RST(1'b0) 
  ) UUT_RISE_EDGE_DETECT (
    .clk_i(clk),
    .arst_n_i(rst_n),
    .din_i(din),
    .dpulse_o(dout_rise)
  );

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
  task automatic check_output( input string test_descr,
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
    $display("Edge Pulse Extension: %0d [clks]", EXTEND_OUT_PULSE);
    $display("Edge Pulse Ignoring Reset: %s", "No");
    $display("");

    // Wait for short time before initilization and executing test cases - to observe initial conditions/outputs stat
    wait_period(2*EXTEND_OUT_PULSE * CLK_PERIOD); 

    //  TEST 1: At power-up/initial state — no phantom pulses
    test_count++;
    $display("\n=== TEST %0d: At Power-up - 'din': %0b and 'rst_n': %0b - checking for no phantom edge pulses ===", test_count, din, rst_n);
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
    $display("\n=== TEST %0d: Applying short reset and release - checking for no phantom edge pulses after effects ===", test_count);
    apply_reset(0); // Don't wait for clock cycles, just utilize the internal minimal (time unit) delay
    check_output("Edge output (fall) immediately after 'rst_n' pulse: ", dout_fall, 1'b0);
    check_output("Edge output (rise) immediately after 'rst_n' pulse: ", dout_rise, 1'b0);
    wait_cycles(1); 
    check_output("Edge output (fall) 1 [clk] after 'rst_n' pulse: ", dout_fall, 1'b0);
    check_output("Edge output (rise) 1 [clk] after 'rst_n' pulse: ", dout_rise, 1'b0);
    wait_cycles(1); 
    check_output("Edge output (fall) 2 [clk] after 'rst_n' pulse: ", dout_fall, 1'b0);
    check_output("Edge output (rise) 2 [clk] after 'rst_n' pulse: ", dout_rise, 1'b0);
    wait_cycles(1); 
    check_output("Edge output (fall) 3 [clk] after 'rst_n' pulse: ", dout_fall, 1'b0);
    check_output("Edge output (rise) 3 [clk] after 'rst_n' pulse: ", dout_rise, 1'b0);
    wait_cycles(1); 

    //  TEST 3: Test Pulse Out for Rising Edge input scenario
    test_count++;
    $display("\n=== TEST %0d: Applying '0 -> '1 Input Transition  - observe that pulse is generated ===", test_count);
    wait_cycles(1); // Align to the clock edge, before making the transition
    din = 1'b1; // Simulate rising-edge 
    #1; // Allow for a minimal time to pass, before sampling any outputs
    check_output("Edge output (fall) at 'din' going 0 -> 1: ", dout_fall, 1'b0);
    check_output("Edge output (rise) at 'din' going 0 -> 1: ", dout_rise, 1'b0);   
    for(i = 0; i < EXTEND_OUT_PULSE; i = i + 1) begin 
      wait_cycles(1); #1; // Align to the clock edge — at that precise simulation moment, the DUT's flip-flop outputs haven't updated yet. In simulation, RTL registers update after the clock edge via delta cycles, not instantly.
                          // Without the #1, you're sampling dout_fall/dout_rise at the same simulation timestep as the clock edge, before the sequential logic has resolved its new values. You essentially read the old/stale output.
                          // The #1 advances simulation time by 1ns, which is enough to let all delta cycles settle and the DUT's registered outputs stabilize to their new values — so you read the correct, post-clock-edge state.
      check_output($sformatf("Edge output (fall) %0d [clk] after 'din' going 0 -> 1, within pulse extension: ", i+1), dout_fall, 1'b0);
      check_output($sformatf("Edge output (rise) %0d [clk] after 'din' going 0 -> 1, within pulse extension: ", i+1), dout_rise, 1'b1);   
    end
    wait_cycles(1); #1;
    check_output($sformatf("Edge output (fall) %0d [clk] after 'din' going 0 -> 1, outside pulse extension: ", i+1), dout_fall, 1'b0);
    check_output($sformatf("Edge output (rise) %0d [clk] after 'din' going 0 -> 1, outside pulse extension: ", i+1), dout_rise, 1'b0);  

    //  TEST 4: Test Pulse Out for Falling Edge input scenario
    test_count++;
    $display("\n=== TEST %0d: Applying '1 -> '0 Input Transition - observe that pulse is generated ===", test_count);
    wait_cycles(1); // Align to the clock edge, before making the transition
    din = 1'b0; // Simulate falling-edge
    #1; // Allow for some small time 
    check_output("Edge output (fall) at 'din' going 1 -> 0: ", dout_fall, 1'b0);
    check_output("Edge output (rise) at 'din' going 1 -> 0: ", dout_rise, 1'b0);   
    for(i = 0; i < EXTEND_OUT_PULSE; i = i + 1) begin 
      wait_cycles(1); #1;
      check_output($sformatf("Edge output (fall) %0d [clk] after 'din' going 1 -> 0, within pulse extension: ", i+1), dout_fall, 1'b1);
      check_output($sformatf("Edge output (rise) %0d [clk] after 'din' going 1 -> 0, within pulse extension: ", i+1), dout_rise, 1'b0);   
    end
    wait_cycles(1); #1;
    check_output($sformatf("Edge output (fall) %0d [clk] after 'din' going 1 -> 0, outside pulse extension: ", i+1), dout_fall, 1'b0);
    check_output($sformatf("Edge output (rise) %0d [clk] after 'din' going 1 -> 0, outside pulse extension: ", i+1), dout_rise, 1'b0);  

    wait_cycles(EXTEND_OUT_PULSE*10);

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