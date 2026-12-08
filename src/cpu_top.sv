//////////////////////////////////////////////////////////////////////////////////
// Company: ITESO
// Engineers: Roberto Vazquez
//
// Date: 04/12/2026
//
// Description:
// Tomasulo CPU top level. Joins the front end, which fetches and renames, to
// the back end, which issues, executes and publishes on the common data bus.
// The three memory images are given as parameters so a testbench picks the
// program and its data without touching the RTL.
//
//////////////////////////////////////////////////////////////////////////////////
module cpu_top #(
	parameter			LAT_MUL   = 3,
	parameter			LAT_DIV   = 12,
	parameter string	IMEM_FILE = "",
	parameter string	DMEM_FILE = "",
	parameter string	RF_FILE   = ""
	)(
	//inputs
	input  logic			clk,
	input  logic			rst_n,
	//outputs, the retire stream, brought out so a waveform does not need to
	//reach into the hierarchy to see the program making progress
	output logic	[5:0]	cdb_tag,
	output logic	[31:0]	cdb_data,
	output logic			cdb_valid,
	output logic			cdb_branch,
	output logic			cdb_branch_taken
);

	//front end to back end: one dispatched instruction and its operands
	logic	[31:0]	dispatch_rs1_data;
	logic			dispatch_rs1_data_val;
	logic	[5:0]	dispatch_rs1_tag;
	logic	[31:0]	dispatch_rs2_data;
	logic			dispatch_rs2_data_val;
	logic	[5:0]	dispatch_rs2_tag;
	logic	[5:0]	dispatch_rd_tag;
	logic			dispatch_en_integer;
	logic			dispatch_en_ld_st;
	logic			dispatch_en_mul;
	logic			dispatch_en_div;
	logic	[2:0]	dispatch_opcode;
	logic			dispatch_opcode_ld_st;
	logic	[15:0]	dispatch_imm_ld_st;

	//back end to front end: back pressure and the common data bus
	logic			issueque_full_integer;
	logic			issueque_full_ld_st;
	logic			issueque_full_mul;
	logic			issueque_full_div;

	front_end_top #(	.IMEM_FILE	(IMEM_FILE),
						.RF_FILE	(RF_FILE)
					)
			u_front_end	(	.clk					(clk),
							.rst_n					(rst_n),
							.cdb_tag				(cdb_tag),
							.cdb_valid				(cdb_valid),
							.cdb_data				(cdb_data),
							.cdb_branch				(cdb_branch),
							.cdb_branch_taken		(cdb_branch_taken),
							.issueque_full_integer	(issueque_full_integer),
							.issueque_full_ld_st	(issueque_full_ld_st),
							.issueque_full_mul		(issueque_full_mul),
							.issueque_full_div		(issueque_full_div),
							.dispatch_rs1_data		(dispatch_rs1_data),
							.dispatch_rs1_data_val	(dispatch_rs1_data_val),
							.dispatch_rs1_tag		(dispatch_rs1_tag),
							.dispatch_rs2_data		(dispatch_rs2_data),
							.dispatch_rs2_data_val	(dispatch_rs2_data_val),
							.dispatch_rs2_tag		(dispatch_rs2_tag),
							.dispatch_rd_tag		(dispatch_rd_tag),
							.dispatch_en_integer	(dispatch_en_integer),
							.dispatch_en_ld_st		(dispatch_en_ld_st),
							.dispatch_en_mul		(dispatch_en_mul),
							.dispatch_en_div		(dispatch_en_div),
							.dispatch_opcode		(dispatch_opcode),
							.dispatch_opcode_ld_st	(dispatch_opcode_ld_st),
							.dispatch_imm_ld_st		(dispatch_imm_ld_st)
						);

	back_end_top #(	.LAT_MUL	(LAT_MUL),
					.LAT_DIV	(LAT_DIV),
					.DMEM_FILE	(DMEM_FILE)
				)
			u_back_end	(	.clk					(clk),
							.rst_n					(rst_n),
							.dispatch_rs1_data		(dispatch_rs1_data),
							.dispatch_rs1_tag		(dispatch_rs1_tag),
							.dispatch_rs1_data_val	(dispatch_rs1_data_val),
							.dispatch_rs2_data		(dispatch_rs2_data),
							.dispatch_rs2_tag		(dispatch_rs2_tag),
							.dispatch_rs2_data_val	(dispatch_rs2_data_val),
							.dispatch_rd_tag		(dispatch_rd_tag),
							.dispatch_opcode		(dispatch_opcode),
							.dispatch_imm_ld_st		(dispatch_imm_ld_st),
							.dispatch_opcode_ld_st	(dispatch_opcode_ld_st),
							.dispatch_en_integer	(dispatch_en_integer),
							.dispatch_en_ld_st		(dispatch_en_ld_st),
							.dispatch_en_mul		(dispatch_en_mul),
							.dispatch_en_div		(dispatch_en_div),
							.issueque_full_integer	(issueque_full_integer),
							.issueque_full_ld_st	(issueque_full_ld_st),
							.issueque_full_mul		(issueque_full_mul),
							.issueque_full_div		(issueque_full_div),
							.cdb_tag				(cdb_tag),
							.cdb_data				(cdb_data),
							.cdb_valid				(cdb_valid),
							.cdb_branch				(cdb_branch),
							.cdb_branch_taken		(cdb_branch_taken)
						);

endmodule
