# The key signals of the CPU, grouped the way the pipeline is laid out:
# what was fetched, what was dispatched and to which queue, what came back on
# the common data bus, and how far the program has got.
#
# Loaded for you by run.do. To load it by hand after a vsim, do wave.do

onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {CLOCK AND RESET}
add wave -noupdate /cpu_tb/clk
add wave -noupdate /cpu_tb/rst_n

add wave -noupdate -divider {FETCH}
add wave -noupdate -radix hexadecimal /cpu_tb/dut/u_front_end/ifetch_pc
add wave -noupdate -radix hexadecimal /cpu_tb/dut/u_front_end/ifetch_instruction
add wave -noupdate /cpu_tb/dut/u_front_end/ifetch_empty_flag
add wave -noupdate /cpu_tb/dut/u_front_end/dispatch_ren

add wave -noupdate -divider {RENAMED OPERANDS}
add wave -noupdate -radix unsigned /cpu_tb/dut/dispatch_rs1_data
add wave -noupdate /cpu_tb/dut/dispatch_rs1_data_val
add wave -noupdate -radix unsigned /cpu_tb/dut/dispatch_rs1_tag
add wave -noupdate -radix unsigned /cpu_tb/dut/dispatch_rs2_data
add wave -noupdate /cpu_tb/dut/dispatch_rs2_data_val
add wave -noupdate -radix unsigned /cpu_tb/dut/dispatch_rs2_tag
add wave -noupdate -radix unsigned /cpu_tb/dut/dispatch_rd_tag

add wave -noupdate -divider {ISSUE QUEUE SELECT}
add wave -noupdate /cpu_tb/dut/dispatch_en_integer
add wave -noupdate /cpu_tb/dut/dispatch_en_ld_st
add wave -noupdate /cpu_tb/dut/dispatch_en_mul
add wave -noupdate /cpu_tb/dut/dispatch_en_div
add wave -noupdate -radix unsigned /cpu_tb/dut/dispatch_opcode
add wave -noupdate /cpu_tb/dut/dispatch_opcode_ld_st
add wave -noupdate -radix decimal /cpu_tb/dut/dispatch_imm_ld_st

add wave -noupdate -divider {BACK PRESSURE}
add wave -noupdate /cpu_tb/dut/issueque_full_integer
add wave -noupdate /cpu_tb/dut/issueque_full_ld_st
add wave -noupdate /cpu_tb/dut/issueque_full_mul
add wave -noupdate /cpu_tb/dut/issueque_full_div

add wave -noupdate -divider {COMMON DATA BUS}
add wave -noupdate /cpu_tb/cdb_valid
add wave -noupdate -radix unsigned /cpu_tb/cdb_tag
add wave -noupdate -radix unsigned /cpu_tb/cdb_data
add wave -noupdate /cpu_tb/cdb_branch
add wave -noupdate /cpu_tb/cdb_branch_taken

add wave -noupdate -divider {PROGRESS}
add wave -noupdate -radix unsigned /cpu_tb/dispatch_count
add wave -noupdate -radix unsigned /cpu_tb/retire_count
add wave -noupdate /cpu_tb/program_done
add wave -noupdate -radix unsigned /cpu_tb/c1_fail_hits
add wave -noupdate -radix unsigned /cpu_tb/c2_fail_hits

quietly wave cursor active 1
configure wave -namecolwidth 260
configure wave -valuecolwidth 90
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -timelineunits ns
update
