# The same run with no waveform and no window, for a quick pass or fail check
# from a console:
#
#   vsim -c -do run_batch.do
#
if {[file exists ./paths.do]} { do ./paths.do } else { do ./proj_questa/paths.do }

do $here/compile.do

vsim -voptargs=+acc -lib $here/work \
	-gIMEM_FILE=$root/mem/program.hex \
	-gDMEM_FILE=$root/mem/data.hex \
	-gRF_FILE=$root/mem/regfile.hex \
	work.cpu_tb

run -all
quit -f
