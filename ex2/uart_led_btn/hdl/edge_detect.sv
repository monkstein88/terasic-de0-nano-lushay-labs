module edge_detect
#(
  parameter logic    IN_EDGE_TYPE = 1'b0, // What type of edge to detect: 0 = falling edge, 1 or else = rising edge
  parameter integer  OUT_PULSE_EXTEND = 10, // Once the (preset) edge is detected - what is the (minimum) output pulse length to be; 0, 1: 
                                           // 0, 1 - edge detection generate single cycle pulse; 
                                           // >1 - pulse extended for 
  parameter logic    OUT_PULSE_IGNORE_RST = 1'b0 // Should an asserted RST (input) affect the output, while the output pulse is being generated:
                                                 // 1 - reset has no effect on output pulse generation, reset will be considered when edge pulses expire
                                                 // 0 - reset will immediately terminate output pulse generation, 
)
(
  input  wire  clk_i,         // Clock input
  input  wire  arst_n_i,      // Asynchronous reset (active low)
  input  wire  din_i,         // Digital input signal to detect edges on based on specified edge type.
  output logic dpulse_o       // Digital output signal which indicate the detection of specified edge by pulse - active '1' 
);

logic din_prev;
logic rst_n_buf; // This signal must mimic/copy the active state of the module's reset input - (active low)

generate 
  
  if (OUT_PULSE_EXTEND > 1) begin: OUT_EDGE_PULSE_EXTENDED
    // Create  an a flip-flop chain - to contain the pulse extension
    logic [OUT_PULSE_EXTEND-1:0] pulse_extend;  
    // Generate selects WHICH always_ff block to create
    if(IN_EDGE_TYPE == 1'b0) begin : FALLING_EDGE_PULSE_EXTEND 
      always_ff @(negedge rst_n_buf, posedge clk_i) begin 
        if(rst_n_buf != 1'b1) begin 
          pulse_extend <= '0; // No pulse out 
          din_prev <= 1'b0; // Init at 0, to avoid any possibe 'phantom' edge pulse generation, at power up if input is already low. 
        end else begin 
          din_prev <= din_i;
          // Edge detection logic directly here:
          if((din_prev == 1'b1) && (din_i == 1'b0))  // If falling-edge is detected 
            pulse_extend <=  {pulse_extend[OUT_PULSE_EXTEND-2:0], 1'b1}; // ... shift in a pulse 
          else  // If no edge is present ...
            pulse_extend <=  {pulse_extend[OUT_PULSE_EXTEND-2:0], 1'b0}; // ... shift in a blank
        end       
      end         
    end else begin : RISING_EDGE_PULSE_EXTEND 
      always_ff @(negedge rst_n_buf, posedge clk_i) begin 
        if(rst_n_buf != 1'b1) begin 
          pulse_extend <= '0; // No pulse out 
          din_prev <= 1'b1; // Init at 1, to avoid any possibe 'phantom' edge pulse generation, at power up if input is already high. 
        end else begin
          din_prev <= din_i;
          // Edge detection logic directly here:        
          if((din_prev == 1'b0) && (din_i == 1'b1))  // If rising-edge is detected  
            pulse_extend <=  {pulse_extend[OUT_PULSE_EXTEND-2:0], 1'b1}; // ... shift in a pulse 
          else  // If no rising-edge is present
            pulse_extend <=  {pulse_extend[OUT_PULSE_EXTEND-2:0], 1'b0}; // ... shift in a blank
        end
      end
    end   
    
    // This will be the actual reset driving/controlling the edge detect circuit - dependent on 
    assign rst_n_buf = (OUT_PULSE_IGNORE_RST == 1'b0)? arst_n_i : ((|pulse_extend) | arst_n_i);
    // Continously assign - keep dpulse_o as long as edge pulses are present (collapse (bit-OR) the flip-flop chain into one bit): 
    assign dpulse_o = |pulse_extend; 
    
  end else begin : OUT_EDGE_PULSE_SINGLE
    // Create just a single flip-flop register - to output
    logic pulse_reg; 
    // Generate selects WHICH always_ff block to create
    if(IN_EDGE_TYPE == 1'b0) begin : FALLING_EDGE_PULSE_SINGLE // For Falling-Edge:
      always_ff @(negedge rst_n_buf, posedge clk_i) begin 
        if(rst_n_buf != 1'b1) begin 
          pulse_reg <= 1'b0; // No pulse out 
          din_prev <=  1'b0; // Init at 0, to avoid any possibe 'phantom' edge pulse generation, at power up if input is already low. 
        end else begin 
          din_prev <= din_i;
          // Edge detection logic directly here:
          if((din_prev == 1'b1) && (din_i == 1'b0)) // If falling-edge is detected 
            pulse_reg <= 1'b1; // Set edge pulse
          else  // If no edge is present
            pulse_reg <= 1'b0; // Clear edge pulse        
        end
      end        
    end else begin : RISING_EDGE_PULSE_SINGLE // For Rising-Edge:
      always_ff @(negedge rst_n_buf, posedge clk_i) begin 
        if(rst_n_buf != 1'b1) begin 
          pulse_reg <= 1'b0; // No pulse out 
          din_prev <= 1'b1; // Init at 1, to avoid any possibe 'phantom' edge pulse generation, at power up if input is already high. 
        end else begin  
          din_prev <= din_i;
          // Edge detection logic directly here:
          if((din_prev == 1'b0) && (din_i == 1'b1))  // If rising-edge is detected ...
            pulse_reg <= 1'b1; // ... shift in a pulse 
          else  // If no edge is present ...
            pulse_reg <= 1'b0; // ... shift in a blank           
        end 
      end  
    end 
   
    // This will be the actual reset driving/controlling the edge detect circuit - dependent on 
    assign rst_n_buf = (OUT_PULSE_IGNORE_RST == 1'b0)? arst_n_i : (pulse_reg | arst_n_i);
    // Continously assign - keep dpulse_o as long as edge pulses are present: 
    assign dpulse_o = pulse_reg; 
  end  
endgenerate

endmodule