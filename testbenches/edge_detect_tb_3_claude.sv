`timescale 1ns/1ps

// =============================================================================
//  Testbench: edge_detect_tb
//  Description: Comprehensive testbench for edge_detect module covering:
//    - Rising and falling edge detection
//    - Single-cycle and extended pulse outputs
//    - Asynchronous reset behaviour (OUT_PULSE_IGNORE_RST = 0 and 1)
//    - No phantom pulse at power-up
//    - Back-to-back edge events
// =============================================================================
module edge_detect_tb;

  // -------------------------------------------------------------------------
  //  Parameters & DUT instantiation helpers
  // -------------------------------------------------------------------------
  localparam CLK_PERIOD = 10; // ns

  // Shared clock/reset driven by the testbench
  logic clk;
  logic arst_n;
  logic din;

  // Outputs — one per DUT instance
  logic dpulse_rising_single;
  logic dpulse_falling_single;
  logic dpulse_rising_ext;
  logic dpulse_falling_ext;
  logic dpulse_rising_ignore_rst;

  // -------------------------------------------------------------------------
  //  DUT instances (five configurations)
  // -------------------------------------------------------------------------

  // 1. Rising edge, single-cycle pulse
  edge_detect #(
    .IN_EDGE_TYPE       (1'b1),
    .OUT_PULSE_EXTEND   (1),
    .OUT_PULSE_IGNORE_RST(1'b0)
  ) dut_rising_single (
    .clk_i    (clk),
    .arst_n_i (arst_n),
    .din_i    (din),
    .dpulse_o (dpulse_rising_single)
  );

  // 2. Falling edge, single-cycle pulse
  edge_detect #(
    .IN_EDGE_TYPE       (1'b0),
    .OUT_PULSE_EXTEND   (1),
    .OUT_PULSE_IGNORE_RST(1'b0)
  ) dut_falling_single (
    .clk_i    (clk),
    .arst_n_i (arst_n),
    .din_i    (din),
    .dpulse_o (dpulse_falling_single)
  );

  // 3. Rising edge, 4-cycle extended pulse
  edge_detect #(
    .IN_EDGE_TYPE       (1'b1),
    .OUT_PULSE_EXTEND   (4),
    .OUT_PULSE_IGNORE_RST(1'b0)
  ) dut_rising_ext (
    .clk_i    (clk),
    .arst_n_i (arst_n),
    .din_i    (din),
    .dpulse_o (dpulse_rising_ext)
  );

  // 4. Falling edge, 4-cycle extended pulse
  edge_detect #(
    .IN_EDGE_TYPE       (1'b0),
    .OUT_PULSE_EXTEND   (4),
    .OUT_PULSE_IGNORE_RST(1'b0)
  ) dut_falling_ext (
    .clk_i    (clk),
    .arst_n_i (arst_n),
    .din_i    (din),
    .dpulse_o (dpulse_falling_ext)
  );

  // 5. Rising edge, 4-cycle extended pulse, reset ignored during pulse
  edge_detect #(
    .IN_EDGE_TYPE       (1'b1),
    .OUT_PULSE_EXTEND   (4),
    .OUT_PULSE_IGNORE_RST(1'b1)
  ) dut_rising_ignore_rst (
    .clk_i    (clk),
    .arst_n_i (arst_n),
    .din_i    (din),
    .dpulse_o (dpulse_rising_ignore_rst)
  );

  // -------------------------------------------------------------------------
  //  Clock generation
  // -------------------------------------------------------------------------
  initial clk = 1'b0;
  always #(CLK_PERIOD/2) clk = ~clk;

  // -------------------------------------------------------------------------
  //  Task: apply reset
  // -------------------------------------------------------------------------
  task apply_reset(input int cycles = 3);
    arst_n = 1'b0;
    repeat(cycles) @(posedge clk);
    #1; // small offset to avoid setup issues
    arst_n = 1'b1;
  endtask

  // -------------------------------------------------------------------------
  //  Task: wait N clock cycles
  // -------------------------------------------------------------------------
  task wait_clk(input int n = 1);
    repeat(n) @(posedge clk);
    #1;
  endtask

  // -------------------------------------------------------------------------
  //  Checker tasks
  // -------------------------------------------------------------------------
  // Assert that a signal equals expected value, print PASS/FAIL
  task check(
    input string  label,
    input logic   actual,
    input logic   expected
  );
    if (actual === expected)
      $display("  [PASS] %0t  %s = %0b", $time, label, actual);
    else
      $display("  [FAIL] %0t  %s : expected %0b, got %0b", $time, label, expected, actual);
  endtask

  // -------------------------------------------------------------------------
  //  Main stimulus
  // -------------------------------------------------------------------------
  initial begin
    $dumpfile("edge_detect_tb.vcd");
    $dumpvars(0, edge_detect_tb);

    // Initialise
    arst_n = 1'b0;
    din    = 1'b0;

    // -----------------------------------------------------------------------
    //  TEST 1: Power-up / reset — no phantom pulses
    // -----------------------------------------------------------------------
    $display("\n=== TEST 1: Reset / no phantom pulses ===");
    apply_reset(5);
    @(posedge clk); #1;
    check("rising_single  no phantom", dpulse_rising_single,  1'b0);
    check("falling_single no phantom", dpulse_falling_single, 1'b0);
    check("rising_ext     no phantom", dpulse_rising_ext,     1'b0);
    check("falling_ext    no phantom", dpulse_falling_ext,    1'b0);
    check("rising_ign_rst no phantom", dpulse_rising_ignore_rst, 1'b0);

    // -----------------------------------------------------------------------
    //  TEST 2: Rising edge detection — single-cycle pulse
    // -----------------------------------------------------------------------
    $display("\n=== TEST 2: Rising edge — single-cycle pulse ===");
    din = 1'b0;
    wait_clk(2);
    din = 1'b1;          // Rising edge here
    @(posedge clk); #1;  // Capture cycle
    check("rising_single  pulse HIGH", dpulse_rising_single,  1'b1);
    check("falling_single pulse LOW ", dpulse_falling_single, 1'b0);
    @(posedge clk); #1;  // Next cycle — pulse should clear
    check("rising_single  pulse gone", dpulse_rising_single,  1'b0);

    // -----------------------------------------------------------------------
    //  TEST 3: Falling edge detection — single-cycle pulse
    // -----------------------------------------------------------------------
    $display("\n=== TEST 3: Falling edge — single-cycle pulse ===");
    din = 1'b1;
    wait_clk(2);
    din = 1'b0;          // Falling edge here
    @(posedge clk); #1;
    check("falling_single pulse HIGH", dpulse_falling_single, 1'b1);
    check("rising_single  pulse LOW ", dpulse_rising_single,  1'b0);
    @(posedge clk); #1;
    check("falling_single pulse gone", dpulse_falling_single, 1'b0);

    // -----------------------------------------------------------------------
    //  TEST 4: Rising edge — extended pulse (4 cycles)
    // -----------------------------------------------------------------------
    $display("\n=== TEST 4: Rising edge — 4-cycle extended pulse ===");
    din = 1'b0;
    wait_clk(2);
    din = 1'b1;          // Rising edge
    // Check output stays HIGH for 4 cycles, then goes LOW
    repeat(4) begin
      @(posedge clk); #1;
      check("rising_ext HIGH during extend", dpulse_rising_ext, 1'b1);
    end
    @(posedge clk); #1;
    check("rising_ext gone after extend", dpulse_rising_ext, 1'b0);

    // -----------------------------------------------------------------------
    //  TEST 5: Falling edge — extended pulse (4 cycles)
    // -----------------------------------------------------------------------
    $display("\n=== TEST 5: Falling edge — 4-cycle extended pulse ===");
    din = 1'b1;
    wait_clk(2);
    din = 1'b0;          // Falling edge
    repeat(4) begin
      @(posedge clk); #1;
      check("falling_ext HIGH during extend", dpulse_falling_ext, 1'b1);
    end
    @(posedge clk); #1;
    check("falling_ext gone after extend", dpulse_falling_ext, 1'b0);

    // -----------------------------------------------------------------------
    //  TEST 6: Reset terminates pulse (OUT_PULSE_IGNORE_RST = 0)
    // -----------------------------------------------------------------------
    $display("\n=== TEST 6: Reset terminates extended pulse (IGNORE_RST=0) ===");
    din = 1'b0;
    wait_clk(2);
    din = 1'b1;          // Trigger rising edge
    @(posedge clk); #1;
    check("rising_ext    pulse started", dpulse_rising_ext, 1'b1);
    // Assert reset during pulse
    arst_n = 1'b0;
    #1;
    check("rising_ext    pulse killed by rst", dpulse_rising_ext, 1'b0);
    arst_n = 1'b1;
    wait_clk(2);

    // -----------------------------------------------------------------------
    //  TEST 7: Reset ignored during pulse (OUT_PULSE_IGNORE_RST = 1)
    // -----------------------------------------------------------------------
    $display("\n=== TEST 7: Reset ignored during extended pulse (IGNORE_RST=1) ===");
    din = 1'b0;
    wait_clk(2);
    din = 1'b1;          // Trigger rising edge
    @(posedge clk); #1;
    check("rising_ign_rst pulse started", dpulse_rising_ignore_rst, 1'b1);
    // Assert reset — output should NOT be killed
    arst_n = 1'b0;
    #1;
    check("rising_ign_rst pulse survives rst", dpulse_rising_ignore_rst, 1'b1);
    // After reset release, let the pulse complete naturally
    arst_n = 1'b1;
    // Wait for pulse to finish (up to 4+2 extra cycles)
    wait_clk(6);
    check("rising_ign_rst pulse eventually gone", dpulse_rising_ignore_rst, 1'b0);

    // -----------------------------------------------------------------------
    //  TEST 8: Back-to-back edges
    // -----------------------------------------------------------------------
    $display("\n=== TEST 8: Back-to-back rising edges ===");
    din = 1'b0;
    wait_clk(2);
    // First rising edge
    din = 1'b1;
    @(posedge clk); #1;
    check("b2b: first rising detected", dpulse_rising_single, 1'b1);
    // Falling edge then immediately back high
    din = 1'b0;
    @(posedge clk); #1;
    din = 1'b1;
    @(posedge clk); #1;
    check("b2b: second rising detected", dpulse_rising_single, 1'b1);
    @(posedge clk); #1;
    check("b2b: pulse cleared", dpulse_rising_single, 1'b0);

    // -----------------------------------------------------------------------
    //  TEST 9: No output when input holds steady
    // -----------------------------------------------------------------------
    $display("\n=== TEST 9: No pulse when din is static ===");
    apply_reset(3);
    din = 1'b1;
    wait_clk(5);
    check("rising_single  static HIGH no pulse", dpulse_rising_single,  1'b0);
    check("falling_single static HIGH no pulse", dpulse_falling_single, 1'b0);
    din = 1'b0;
    apply_reset(3);
    wait_clk(5);
    check("rising_single  static LOW no pulse",  dpulse_rising_single,  1'b0);
    check("falling_single static LOW no pulse",  dpulse_falling_single, 1'b0);

    // -----------------------------------------------------------------------
    //  Done
    // -----------------------------------------------------------------------
    $display("\n=== Testbench complete ===\n");
    $finish;
  end

  // -------------------------------------------------------------------------
  //  Timeout watchdog
  // -------------------------------------------------------------------------
  initial begin
    #50000;
    $display("[TIMEOUT] Simulation exceeded limit — forcing stop.");
    $finish;
  end

endmodule