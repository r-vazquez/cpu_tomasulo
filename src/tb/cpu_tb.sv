//////////////////////////////////////////////////////////////////////////////////
// Company: ITESO
// Engineers: Roberto Vazquez
//
// Date: 04/12/2026
//
// Description:
// Testbench for the Tomasulo CPU. Loads the sort program and its data, lets
// the CPU run, and checks the result three ways: the program's own checkers
// must not trap, the program must reach its last instruction, and the data
// memory must match a reference sort carried out here in the testbench.
//
//////////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps

module cpu_tb;

	//the memory images. All three are plain hex files under mem/
	parameter string	IMEM_FILE = "../mem/program.hex";
	parameter string	DMEM_FILE = "../mem/data.hex";
	parameter string	RF_FILE   = "../mem/regfile.hex";

	//addresses the program's own listing gives to its traps and to its end
	localparam	C1_FAIL = 32'h0000_0074,
				C2_FAIL = 32'h0000_0124,
				C2_DONE = 32'h0000_0138;

	//the two ranges the program sorts, in words
	localparam	BUBBLE_LO = 0, BUBBLE_HI = 4,
				SELECT_LO = 5, SELECT_HI = 9;

	localparam	TIMEOUT_CLKS = 50_000;

	logic			clk;
	logic			rst_n;
	logic	[5:0]	cdb_tag;
	logic	[31:0]	cdb_data;
	logic			cdb_valid;
	logic			cdb_branch;
	logic			cdb_branch_taken;

	int	errors;
	int	checks;
	int	clk_count;
	int	retire_count;
	int	dispatch_count;
	int	c1_fail_hits;
	int	c2_fail_hits;
	bit	program_done;

	//reference copy of the data memory, sorted here for comparison
	logic	[31:0]	ref_mem [0:255];
	logic	[31:0]	data_in [0:255];

	cpu_top #(	.LAT_MUL	(3),
				.LAT_DIV	(12),
				.IMEM_FILE	(IMEM_FILE),
				.DMEM_FILE	(DMEM_FILE),
				.RF_FILE	(RF_FILE)
			)
		dut	(	.clk				(clk),
				.rst_n				(rst_n),
				.cdb_tag			(cdb_tag),
				.cdb_data			(cdb_data),
				.cdb_valid			(cdb_valid),
				.cdb_branch			(cdb_branch),
				.cdb_branch_taken	(cdb_branch_taken)
			);

	//the front end signals the checks lean on
	wire	[31:0]	dispatch_pc = dut.u_front_end.ifetch_pc;
	wire			dispatch_en = dut.u_front_end.dispatch_ren;

//////////////////////////////////////////////////////////////////////////////////
//
// CLOCK, RESET AND COUNTERS
//
//////////////////////////////////////////////////////////////////////////////////

	initial begin
		clk = 1'b0;
		forever #5 clk = ~clk;
	end

	//every counter is driven from this one block, so reset is the only place
	//they are cleared. A trap is a one instruction self loop, so it shows up
	//as the same address being dispatched again and again
	always_ff @(posedge clk or negedge rst_n) begin
		if (!rst_n) begin
			clk_count      <= 0;
			retire_count   <= 0;
			dispatch_count <= 0;
			c1_fail_hits   <= 0;
			c2_fail_hits   <= 0;
			program_done   <= 1'b0;
		end
		else begin
			clk_count <= clk_count + 1;
			if (cdb_valid) retire_count <= retire_count + 1;
			if (dispatch_en) begin
				dispatch_count <= dispatch_count + 1;
				if (dispatch_pc == C1_FAIL) c1_fail_hits <= c1_fail_hits + 1;
				if (dispatch_pc == C2_FAIL) c2_fail_hits <= c2_fail_hits + 1;
				if (dispatch_pc == C2_DONE) program_done <= 1'b1;
			end
		end
	end

//////////////////////////////////////////////////////////////////////////////////
//
// CHECKING HELPERS
//
//////////////////////////////////////////////////////////////////////////////////

	task automatic check(input bit cond, input string what);
		checks++;
		if (!cond) begin
			errors++;
			$display("  FAIL  %s   [t=%0d ns]", what, $time);
		end
	endtask

	//plain bubble sort over a range of the reference copy
	task automatic ref_sort(input int lo, input int hi);
		logic [31:0] tmp;
		for (int p = lo; p < hi; p++)
			for (int q = lo; q < hi - (p - lo); q++)
				if (ref_mem[q+1] < ref_mem[q]) begin
					tmp           = ref_mem[q];
					ref_mem[q]    = ref_mem[q+1];
					ref_mem[q+1]  = tmp;
				end
	endtask

	task automatic show_range(input string label, input int lo, input int hi);
		string s;
		s = "";
		for (int k = lo; k <= hi; k++)
			s = {s, $sformatf("%0d ", dut.u_back_end.u_dcache.mem[k])};
		$display("  %s words %0d to %0d : %s", label, lo, hi, s);
	endtask

//////////////////////////////////////////////////////////////////////////////////
//
// THE RUN
//
//////////////////////////////////////////////////////////////////////////////////

	initial begin
		errors = 0; checks = 0;

		$display("\n================================================================");
		$display(" Tomasulo CPU, RV32I bubble sort and selection sort");
		$display("   program : %s", IMEM_FILE);
		$display("   data    : %s", DMEM_FILE);
		$display("   regfile : %s", RF_FILE);
		$display("================================================================");

		//the reference model starts from the same image the d-cache loaded
		for (int k = 0; k < 256; k++) ref_mem[k] = 32'd0;
		$readmemh(DMEM_FILE, ref_mem);
		for (int k = 0; k < 256; k++) data_in[k] = ref_mem[k];

		$display("\n=== 1. Reset and program load ===  [t=%0d ns]", $time);
		rst_n = 1'b0;
		repeat (4) @(posedge clk);
		#1;
		check(dut.u_front_end.u_dispatch.regfile[1]  == 32'd1,
			  "x1 preloaded to 1");
		check(dut.u_front_end.u_dispatch.regfile[5]  == 32'd5,
			  "x5 preloaded to 5");
		check(dut.u_front_end.u_dispatch.regfile[31] == 32'd31,
			  "x31 preloaded to 31");
		check(dut.u_front_end.u_dispatch.regfile[0]  == 32'd0,
			  "x0 reads as zero");
		check(dut.u_back_end.u_dcache.mem[0] == data_in[0],
			  "data memory loaded");
		$display("  register file and both memories are loaded");
		show_range("unsorted", BUBBLE_LO, SELECT_HI);

		@(posedge clk);
		rst_n = 1'b1;

		$display("\n=== 2. The program runs ===  [t=%0d ns]", $time);

		//run until the program reaches its last instruction, it traps, or the
		//clock budget runs out
		fork : run_watch
			begin
				wait (program_done);
				$display("  reached the last instruction at t=%0d ns", $time);
			end
			begin
				wait (c1_fail_hits > 4);
				$display("  the first checker trapped: words %0d to %0d came out unsorted",
						 BUBBLE_LO, BUBBLE_HI);
			end
			begin
				wait (c2_fail_hits > 4);
				$display("  the second checker trapped: words %0d to %0d came out unsorted",
						 SELECT_LO, SELECT_HI);
			end
			begin
				repeat (TIMEOUT_CLKS) @(posedge clk);
				$display("  the clock budget of %0d clocks ran out", TIMEOUT_CLKS);
			end
		join_any
		disable run_watch;

		//let the last stores drain out of the load store queue
		repeat (50) @(posedge clk);

		$display("\n=== 3. The program's own checkers ===  [t=%0d ns]", $time);
		check(c1_fail_hits == 0, "the first checker never trapped");
		check(c2_fail_hits == 0, "the second checker never trapped");
		check(program_done, "the program reached its last instruction");
		$display("  %0d instructions dispatched, %0d results published on the CDB",
				 dispatch_count, retire_count);
		$display("  %0d clocks used of a %0d clock budget", clk_count, TIMEOUT_CLKS);

		$display("\n=== 4. Data memory against a reference sort ===  [t=%0d ns]", $time);
		ref_sort(BUBBLE_LO, BUBBLE_HI);
		ref_sort(SELECT_LO, SELECT_HI);
		show_range("sorted  ", BUBBLE_LO, SELECT_HI);
		for (int k = BUBBLE_LO; k <= SELECT_HI; k++)
			check(dut.u_back_end.u_dcache.mem[k] == ref_mem[k],
				  $sformatf("word %0d is %0d, expected %0d", k,
							dut.u_back_end.u_dcache.mem[k], ref_mem[k]));

		$display("\n=== 5. Memory outside the sorted ranges ===  [t=%0d ns]", $time);
		for (int k = SELECT_HI + 1; k < 32; k++)
			check(dut.u_back_end.u_dcache.mem[k] == 32'd0,
				  $sformatf("word %0d was left alone", k));
		$display("  words %0d to 31 are still zero", SELECT_HI + 1);

		$display("\n================================================================");
		if (errors == 0)
			$display(" PASS   %0d checks, 0 errors", checks);
		else
			$display(" FAIL   %0d checks, %0d errors", checks, errors);
		$display("================================================================\n");

		$finish;
	end

endmodule
