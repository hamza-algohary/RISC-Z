compile:
	verilator --trace --binary src/*.v --top-module Computer  -Wno-WIDTHEXPAND
run:
	./obj_dir/VComputer
wave:
	gtkwave wave.vcd

compile_and_run: compile run
compile_and_run_wave: compile run wave
run_and_wave: run wave