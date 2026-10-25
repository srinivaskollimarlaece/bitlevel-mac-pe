# ==============================================================================
# gui_highlight.tcl
# Run in the Vivado GUI with a routed array open (make_figures.tcl does it):
#   - each PE of the array in its own colour (device view = floorplan figure)
#   - the slowest timing path in red
#   - power re-estimated from the saved simulation activity
# For a single PE, open results_figures/checkpoints/pe_prop_g3p_routed.dcp
# and source this file again: only the slowest path is highlighted then.
# ==============================================================================

set HL_ROOT [file normalize [file join [file dirname [info script]] ..]]
catch {unhighlight_objects}

# 1. one colour per PE (colour index 1 .. 9 are distinct in the device view)
set ci 0
foreach pe [lsort [get_cells -quiet -hierarchical -filter {NAME =~ "*u_array/g_r*.g_c*.u_pe" && IS_PRIMITIVE == 0}]] {
    incr ci
    set cells [get_cells -quiet -hierarchical -filter "NAME =~ \"$pe/*\" && IS_PRIMITIVE == 1"]
    if {[llength $cells] == 0} {
        # second way, in case the name pattern was not accepted
        catch {current_instance -quiet $pe}
        set cells [get_cells -quiet -hierarchical -filter {IS_PRIMITIVE == 1}]
        catch {current_instance -quiet}
    }
    if {[llength $cells] > 0} {
        catch {highlight_objects -color_index [expr {($ci - 1) % 20 + 1}] $cells}
        puts "PE $ci : $pe : [llength $cells] cells highlighted"
    }
}

# 2. slowest path in red
set p [get_timing_paths -quiet -max_paths 1 -nworst 1 -setup]
if {[llength $p] > 0} {
    catch {highlight_objects -color red [get_cells -quiet -of_objects $p]}
    catch {highlight_objects -color red [get_nets  -quiet -of_objects $p]}
    puts "Slowest path: slack [get_property SLACK $p] ns, [get_property LOGIC_LEVELS $p] logic levels (red)"
}

# 3. power from the saved activity, if it exists
set top [get_property TOP [current_design]]
foreach d [glob -nocomplain -directory [file join $HL_ROOT results_figures saif] *] {
    set s [file join $d activity.saif]
    if {[file exists $s] && [string match "*[expr {$ci > 0 ? "array" : "pe_"}]*" [file tail $d]]} {
        catch {read_saif -strip_path tb_top/u/dut $s}
        puts "Activity read from $s"
        break
    }
}

puts ""
puts "Now take the screenshots (see README section 13):"
puts "  Window > Device           floorplan with the PEs in colour and the red path"
puts "  Reports > Timing > Report Timing Summary   then double-click the worst path"
puts "  Reports > Report Utilization               (table and hierarchy)"
puts "  Reports > Report Power                     (summary page and on-chip pie chart)"
