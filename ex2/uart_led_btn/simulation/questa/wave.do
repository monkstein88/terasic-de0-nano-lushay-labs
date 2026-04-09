onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -divider TB_CONTROLS:
add wave -noupdate -divider CLKs:
add wave -noupdate -label CLK -radix binary /edge_detect_tb/clk
add wave -noupdate -divider INPUTs:
add wave -noupdate -label RST_N /edge_detect_tb/rst_n
add wave -noupdate -label DIN_I /edge_detect_tb/din
add wave -noupdate -divider {OUTPUTs (FALL-EDGE-DETECT):}
add wave -noupdate -label PULSE_FALL_O /edge_detect_tb/dout_fall
add wave -noupdate -label {  UUT Internal: pulse_extend} -radix binary -childformat {{{/edge_detect_tb/UUT_FALL_EDGE_DETECT/pulse_extend[3]} -radix unsigned} {{/edge_detect_tb/UUT_FALL_EDGE_DETECT/pulse_extend[2]} -radix unsigned} {{/edge_detect_tb/UUT_FALL_EDGE_DETECT/pulse_extend[1]} -radix unsigned} {{/edge_detect_tb/UUT_FALL_EDGE_DETECT/pulse_extend[0]} -radix unsigned}} -radixshowbase 0 -subitemconfig {{/edge_detect_tb/UUT_FALL_EDGE_DETECT/pulse_extend[3]} {-radix unsigned -radixshowbase 0} {/edge_detect_tb/UUT_FALL_EDGE_DETECT/pulse_extend[2]} {-radix unsigned -radixshowbase 0} {/edge_detect_tb/UUT_FALL_EDGE_DETECT/pulse_extend[1]} {-radix unsigned -radixshowbase 0} {/edge_detect_tb/UUT_FALL_EDGE_DETECT/pulse_extend[0]} {-radix unsigned -radixshowbase 0}} /edge_detect_tb/UUT_FALL_EDGE_DETECT/pulse_extend
add wave -noupdate -divider {OUTPUTs (RISE-EDGE-DETECT):}
add wave -noupdate -label PULSE_RISE_O /edge_detect_tb/dout_rise
add wave -noupdate -label {  UUT Internal: pulse_extend} -radix binary -childformat {{{/edge_detect_tb/UUT_RISE_EDGE_DETECT/pulse_extend[3]} -radix unsigned} {{/edge_detect_tb/UUT_RISE_EDGE_DETECT/pulse_extend[2]} -radix unsigned} {{/edge_detect_tb/UUT_RISE_EDGE_DETECT/pulse_extend[1]} -radix unsigned} {{/edge_detect_tb/UUT_RISE_EDGE_DETECT/pulse_extend[0]} -radix unsigned}} -radixshowbase 0 -subitemconfig {{/edge_detect_tb/UUT_RISE_EDGE_DETECT/pulse_extend[3]} {-radix unsigned -radixshowbase 0} {/edge_detect_tb/UUT_RISE_EDGE_DETECT/pulse_extend[2]} {-radix unsigned -radixshowbase 0} {/edge_detect_tb/UUT_RISE_EDGE_DETECT/pulse_extend[1]} {-radix unsigned -radixshowbase 0} {/edge_detect_tb/UUT_RISE_EDGE_DETECT/pulse_extend[0]} {-radix unsigned -radixshowbase 0}} /edge_detect_tb/UUT_RISE_EDGE_DETECT/pulse_extend
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {152567 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 297
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ps} {1480500 ps}
