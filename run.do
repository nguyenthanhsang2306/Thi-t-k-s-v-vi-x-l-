# ==============================================================================
# ModelSim Simulation Script (Compatible with ModelSim Intel FPGA 10.5b / 20.1)
# Run from project root:
#   GUI  : do run.do
#   CLI  : vsim -c -do run.do
# ==============================================================================

file mkdir testbench/results

if {[file exists work]} {
    vdel -lib work -all
}
vlib work
vmap work work

# Compile RTL (DUT)
vlog -sv -timescale 1ns/1ps \
    project/adder.sv \
    project/mux2.sv \
    project/flopr.sv \
    project/flopenr.sv \
    project/extend.sv \
    project/alu.sv \
    project/regfile.sv \
    project/decoder.sv \
    project/condlogic.sv \
    project/controller.sv \
    project/datapath.sv \
    project/arm.sv \
    project/imem.sv \
    project/dmem.sv \
    project/top.sv

# Compile Verification Environment
vlog -sv -timescale 1ns/1ps \
    testbench/tb_pkg.sv \
    testbench/reference_model.sv \
    testbench/monitor.sv \
    testbench/scoreboard.sv \
    testbench/coverage.sv \
    testbench/driver.sv \
    testbench/tb_top.sv

# Launch Simulation
vsim -voptargs="+acc" -wlf testbench/results/wave.wlf work.tb_top

if {[batch_mode]} {
    log -r /*
    run -all
    quit -f
} else {
    do testbench/wave.do
    log -r /*
    run -all
    wave zoom full
}
