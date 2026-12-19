// Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
// Copyright 2022-2023 Advanced Micro Devices, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
// Date        : Fri Dec 18 21:37:52 2026
// Host        : LAPTOP-I4PE0NMP running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode funcsim
//               C:/Users/Legion/Downloads/Run7_package/results_run7/c_map/table_G4_netlist.v
// Design      : count_rom
// Purpose     : This verilog netlist is a functional simulation representation of the design and should not be modified
//               or synthesized. This netlist cannot be used for SDF annotated simulation.
// Device      : xczu5ev-sfvc784-1-e
// --------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

(* CW = "3" *) (* DEPTH = "256" *) (* G = "4" *) 
(* NotValidForBitStream *)
module count_rom
   (addr,
    count);
  input [7:0]addr;
  output [2:0]count;

  wire [7:0]addr;
  wire [2:0]count;
  wire \count[1]_INST_0_i_1_n_0 ;
  wire \count[1]_INST_0_i_2_n_0 ;
  wire \count[2]_INST_0_i_1_n_0 ;

  LUT6 #(
    .INIT(64'h6A959595956A6A6A)) 
    \count[0]_INST_0 
       (.I0(\count[1]_INST_0_i_1_n_0 ),
        .I1(addr[7]),
        .I2(addr[3]),
        .I3(addr[0]),
        .I4(addr[4]),
        .I5(\count[1]_INST_0_i_2_n_0 ),
        .O(count[0]));
  LUT6 #(
    .INIT(64'h7FEAEAEAEA808080)) 
    \count[1]_INST_0 
       (.I0(\count[1]_INST_0_i_1_n_0 ),
        .I1(addr[7]),
        .I2(addr[3]),
        .I3(addr[0]),
        .I4(addr[4]),
        .I5(\count[1]_INST_0_i_2_n_0 ),
        .O(count[1]));
  (* SOFT_HLUTNM = "soft_lutpair0" *) 
  LUT2 #(
    .INIT(4'h8)) 
    \count[1]_INST_0_i_1 
       (.I0(addr[6]),
        .I1(addr[2]),
        .O(\count[1]_INST_0_i_1_n_0 ));
  LUT2 #(
    .INIT(4'h8)) 
    \count[1]_INST_0_i_2 
       (.I0(addr[5]),
        .I1(addr[1]),
        .O(\count[1]_INST_0_i_2_n_0 ));
  LUT5 #(
    .INIT(32'h00008000)) 
    \count[2]_INST_0 
       (.I0(addr[0]),
        .I1(addr[4]),
        .I2(addr[5]),
        .I3(addr[1]),
        .I4(\count[2]_INST_0_i_1_n_0 ),
        .O(count[2]));
  (* SOFT_HLUTNM = "soft_lutpair0" *) 
  LUT4 #(
    .INIT(16'h7FFF)) 
    \count[2]_INST_0_i_1 
       (.I0(addr[3]),
        .I1(addr[7]),
        .I2(addr[2]),
        .I3(addr[6]),
        .O(\count[2]_INST_0_i_1_n_0 ));
endmodule
`ifndef GLBL
`define GLBL
`timescale  1 ps / 1 ps

module glbl ();

    parameter ROC_WIDTH = 100000;
    parameter TOC_WIDTH = 0;
    parameter GRES_WIDTH = 10000;
    parameter GRES_START = 10000;

//--------   STARTUP Globals --------------
    wire GSR;
    wire GTS;
    wire GWE;
    wire PRLD;
    wire GRESTORE;
    tri1 p_up_tmp;
    tri (weak1, strong0) PLL_LOCKG = p_up_tmp;

    wire PROGB_GLBL;
    wire CCLKO_GLBL;
    wire FCSBO_GLBL;
    wire [3:0] DO_GLBL;
    wire [3:0] DI_GLBL;
   
    reg GSR_int;
    reg GTS_int;
    reg PRLD_int;
    reg GRESTORE_int;

//--------   JTAG Globals --------------
    wire JTAG_TDO_GLBL;
    wire JTAG_TCK_GLBL;
    wire JTAG_TDI_GLBL;
    wire JTAG_TMS_GLBL;
    wire JTAG_TRST_GLBL;

    reg JTAG_CAPTURE_GLBL;
    reg JTAG_RESET_GLBL;
    reg JTAG_SHIFT_GLBL;
    reg JTAG_UPDATE_GLBL;
    reg JTAG_RUNTEST_GLBL;

    reg JTAG_SEL1_GLBL = 0;
    reg JTAG_SEL2_GLBL = 0 ;
    reg JTAG_SEL3_GLBL = 0;
    reg JTAG_SEL4_GLBL = 0;

    reg JTAG_USER_TDO1_GLBL = 1'bz;
    reg JTAG_USER_TDO2_GLBL = 1'bz;
    reg JTAG_USER_TDO3_GLBL = 1'bz;
    reg JTAG_USER_TDO4_GLBL = 1'bz;

    assign (strong1, weak0) GSR = GSR_int;
    assign (strong1, weak0) GTS = GTS_int;
    assign (weak1, weak0) PRLD = PRLD_int;
    assign (strong1, weak0) GRESTORE = GRESTORE_int;

    initial begin
	GSR_int = 1'b1;
	PRLD_int = 1'b1;
	#(ROC_WIDTH)
	GSR_int = 1'b0;
	PRLD_int = 1'b0;
    end

    initial begin
	GTS_int = 1'b1;
	#(TOC_WIDTH)
	GTS_int = 1'b0;
    end

    initial begin 
	GRESTORE_int = 1'b0;
	#(GRES_START);
	GRESTORE_int = 1'b1;
	#(GRES_WIDTH);
	GRESTORE_int = 1'b0;
    end

endmodule
`endif
