# quartus_sta_detail.tcl  -  called by quartus_run.tcl (do not run by hand)
#   quartus_sta -t quartus_sta_detail.tcl <project dir> <revision> <detail report> <count file>
# Writes the ten worst setup paths (full detail: logic levels, cell and
# interconnect delay) of the slow 1100 mV 85 C model and the number of
# endpoints with negative setup slack.
package require ::quartus::sta
package require ::quartus::project
lassign $quartus(args) pdir rev det cnt
cd $pdir
project_open $rev -revision $rev
create_timing_netlist -model slow
read_sdc
update_timing_netlist
catch {report_timing -setup -npaths 10 -detail full_path -file $det}
set n 0
catch {
    set paths [get_timing_paths -setup -npaths 100000 -less_than_slack 0.0]
    set n [get_collection_size $paths]
}
set fh [open $cnt w]; puts $fh $n; close $fh
delete_timing_netlist
project_close
