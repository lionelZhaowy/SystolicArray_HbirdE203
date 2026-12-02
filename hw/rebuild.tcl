# vivado -mode batch -source hw/rebuild.tcl -tclargs ATK bit
if {$argc != 2} {error "Usage: rebuild.tcl ATK|MLK bit|sim"}
lassign $argv board action
set projects [dict create ATK E203_ATK_v2 MLK E203_ATKv4_to_MLK_size32]
set project [dict get $projects $board]
set hw [file dirname [file normalize [info script]]]
open_project [file join $hw $project ${project}.xpr]
if {$action eq "bit"} {
    generate_target all [get_ips]
    launch_runs impl_1 -to_step write_bitstream
    wait_on_run impl_1
    set bit [file join [get_property DIRECTORY [get_runs impl_1]] system.bit]
    if {[get_property PROGRESS [get_runs impl_1]] ne "100%" || ![file exists $bit]} {
        error "Implementation did not produce a bitstream. Inspect the impl_1 run log."
    }
    puts "Bitstream: $bit"
} elseif {$action eq "sim"} {
    if {![info exists ::env(MODELSIM_LIB)]} {error "Set MODELSIM_LIB to the compiled Xilinx simulation library directory."}
    if {![file isfile [file join $hw .. sw build $board firmware.mem]]} {
        error "Build the board's firmware with sw/build.py first."
    }
    set_property target_simulator ModelSim [current_project]
    set_property compxlib.modelsim_compiled_library_dir [file normalize $::env(MODELSIM_LIB)] [current_project]
    launch_simulation -simset sim_1 -mode behavioral
} else {error "Select bit or sim."}
