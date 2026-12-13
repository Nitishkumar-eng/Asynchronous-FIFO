#!/bin/sh
set -eu
mkdir -p build
if [ -z "${ABC:-}" ]; then ABC=$(command -v berkeley-abc || command -v yosys-abc); fi
for a in 1 2; do
    prep="read_verilog -formal -sv async_fifo.sv formal/check.sv; chparam -set A $a check; prep -top check -flatten; memory_map; clk2fflogic; opt; techmap; opt"
    yosys -ql build/model-$a.log -p "$prep; delete -output w:reached; opt_clean; setundef -zero; aigmap; write_aiger -zinit build/fifo-$a.aig"
    "$ABC" -c "read_aiger build/fifo-$a.aig; pdr" >build/proof-$a.log
    cat build/proof-$a.log
    grep -q 'Property proved' build/proof-$a.log
done
# Non-vacuity witness and a separate bounded default-size check.
yosys -ql build/cover.log -p "$prep; sat -seq 32 -set-at 32 reached 1 -show-ports -dump_vcd build/cover.vcd"
grep 'SAT solving finished - model found' build/cover.log
yosys -ql build/default.log -p "read_verilog -formal -sv async_fifo.sv formal/check.sv; chparam -set A 3 -set W 16 check; prep -top check -flatten; memory_map; clk2fflogic; opt; sat -seq 16 -prove bad 0 -verify"
grep 'SUCCESS' build/default.log
