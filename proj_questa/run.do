# Compiles the design, loads it with the memory images, puts the key signals
# on the waveform and runs the test to the end. This is the one command the
# package needs:
#
#   do run.do
#
# The three memory images are passed in as parameters, so the testbench finds
# them whatever directory the simulator was started in, and a different program
# can be run without editing any source.

if {[file exists ./paths.do]} { do ./paths.do } else { do ./proj_questa/paths.do }

do $here/compile.do

echo "--- loading the design ---"
# +acc keeps the internal signals visible, which the waveform needs
vsim -voptargs=+acc -onfinish stop -lib $here/work \
	-gIMEM_FILE=$root/mem/program.hex \
	-gDMEM_FILE=$root/mem/data.hex \
	-gRF_FILE=$root/mem/regfile.hex \
	work.cpu_tb

echo "--- loading the waveform ---"
do $here/wave.do

echo "--- running ---"
run -all

# frame the whole run, then put the cursor where the program finished
catch {wave zoom full}
echo "--- finished, read the transcript above for the pass or fail line ---"
