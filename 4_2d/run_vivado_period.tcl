if {[llength $argv] >= 1} {
    set clock_period_ns [lindex $argv 0]
} else {
    set clock_period_ns 20.000
}

set origin_dir [file normalize [file join [file dirname [info script]] ..]]
set period_tag [string map {. p} $clock_period_ns]
set report_dir [file join $origin_dir reports symmetric_tree_pipe_${period_tag}ns]
file mkdir $report_dir

set_param board.repoPaths {/home/tonyhsu/dspic/vivado-boards/new/board_files}

set part_name xc7a35tcpg236-1
set board_name digilentinc.com:basys3:part0:1.2
set top_name fir_symmetric_tree_pipe

create_project -in_memory -part $part_name
set_property board_part $board_name [current_project]

read_verilog [file join $origin_dir rtl fir_symmetric_tree_pipe.v]

synth_design -top $top_name -part $part_name

create_clock -period $clock_period_ns -name clk_test [get_ports clk]

report_utilization -file [file join $report_dir synth_utilization.rpt]
report_timing_summary -file [file join $report_dir synth_timing_summary.rpt]

opt_design
place_design
phys_opt_design
route_design

report_utilization -file [file join $report_dir impl_utilization.rpt]
report_timing_summary -file [file join $report_dir impl_timing_summary.rpt]
report_power -file [file join $report_dir impl_power.rpt]

write_checkpoint -force [file join $report_dir routed.dcp]

puts "Vivado run completed."
puts "Top: $top_name"
puts "Clock period ns: $clock_period_ns"
puts "Reports are in: $report_dir"
