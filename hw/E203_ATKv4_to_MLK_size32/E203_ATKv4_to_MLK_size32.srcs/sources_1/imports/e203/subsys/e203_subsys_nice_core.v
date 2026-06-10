/*                                                                      
 Copyright 2018-2020 Nuclei System Technology, Inc.                
                                                                         
 Licensed under the Apache License, Version 2.0 (the "License");         
 you may not use this file except in compliance with the License.        
 You may obtain a copy of the License at                                 
                                                                         
     http://www.apache.org/licenses/LICENSE-2.0                          
                                                                         
  Unless required by applicable law or agreed to in writing, software    
 distributed under the License is distributed on an "AS IS" BASIS,       
 WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 See the License for the specific language governing permissions and     
 limitations under the License.                                          
 */

//=====================================================================
//
// Designer   : ZhaoWenyao
//
// Description:
//  The Module to realize a simple NICE core
//
// ====================================================================
`include "e203_defines.v"

`ifdef E203_HAS_NICE//{
module e203_subsys_nice_core (
    // System	
    input                         nice_clk             ,
    input                         nice_rst_n	       ,
    output                        nice_active	      ,
    output                        nice_mem_holdup	  ,
    // Control cmd_req
    input                         nice_req_valid       ,
    output                        nice_req_ready       ,
    input  [`E203_XLEN-1:0]       nice_req_inst        ,
    input  [`E203_XLEN-1:0]       nice_req_rs1         ,
    input  [`E203_XLEN-1:0]       nice_req_rs2         ,
    // Control cmd_rsp	
    output                        nice_rsp_valid       ,
    input                         nice_rsp_ready       ,
    output [`E203_XLEN-1:0]       nice_rsp_rdat        ,
    output                        nice_rsp_err    	  ,
    // Memory lsu_req	
    output                        nice_icb_cmd_valid   ,
    input                         nice_icb_cmd_ready   ,
    output [`E203_ADDR_SIZE-1:0]  nice_icb_cmd_addr    ,
    output                        nice_icb_cmd_read    ,
    output [`E203_XLEN-1:0]       nice_icb_cmd_wdata   ,
    output [1:0]                  nice_icb_cmd_size    ,
    // Memory lsu_rsp	
    input                         nice_icb_rsp_valid   ,
    output                        nice_icb_rsp_ready   ,
    input  [`E203_XLEN-1:0]       nice_icb_rsp_rdata   ,
    input                         nice_icb_rsp_err	

);
    localparam ARRAY_SIZE       = 32;
    localparam DATA_WIDTH       = 8;
    localparam ROW_IN_WIDTH     = ARRAY_SIZE * DATA_WIDTH;
    localparam OFF_VALUE        = `E203_XLEN / DATA_WIDTH; // 打包的元素个数 (32/8 = 4)
    localparam OFF_ARRAY        = ARRAY_SIZE / OFF_VALUE;
    localparam OFF_WIDTH        = $clog2(OFF_ARRAY);
    localparam CNT_IN_MAX       = (ARRAY_SIZE * ARRAY_SIZE) / OFF_VALUE;
    localparam CNT_IN_WIDTH     = $clog2(CNT_IN_MAX);
    localparam CNT_OUT_MAX      = ARRAY_SIZE * ARRAY_SIZE;
    localparam CNT_OUT_WIDTH    = $clog2(CNT_OUT_MAX);
    localparam CNTBUFW_WIDTH    = $clog2(ARRAY_SIZE);
    localparam CNTBUFA_WIDTH    = $clog2(2*ARRAY_SIZE);
    localparam WORD_CNT_MAX     = CNT_OUT_MAX / OFF_VALUE; 
    localparam WORD_CNT_WIDTH   = $clog2(WORD_CNT_MAX);
    localparam MULT_RES_WIDTH   = `E203_XLEN + (`E203_XLEN / 2);
    localparam Q_MAX_VAL        = (1 << (DATA_WIDTH - 1)) - 1;
    localparam Q_MIN_VAL        = -(1 << (DATA_WIDTH - 1));

    // here we only use custom3: 
    // CUSTOM0 = 7'h0b, R type
    // CUSTOM1 = 7'h2b, R tpye
    // CUSTOM2 = 7'h5b, R type
    // CUSTOM3 = 7'h7b, R type

    ////////////////////////////////////////////////////////////
    // decode
    ////////////////////////////////////////////////////////////
    wire [6:0] opcode      = {7{nice_req_valid}} & nice_req_inst[6:0];
    wire [2:0] rv32_func3  = {3{nice_req_valid}} & nice_req_inst[14:12];
    wire [6:0] rv32_func7  = {7{nice_req_valid}} & nice_req_inst[31:25];

    //   wire opcode_custom0 = (opcode == 7'b0001011); 
    //   wire opcode_custom1 = (opcode == 7'b0101011); 
    //   wire opcode_custom2 = (opcode == 7'b1011011); 
    wire opcode_custom3 = (opcode == 7'b1111011); 

    // wire rv32_func3_000 = (rv32_func3 == 3'b000); 
    // wire rv32_func3_001 = (rv32_func3 == 3'b001); 
    wire rv32_func3_010 = (rv32_func3 == 3'b010); 
    wire rv32_func3_011 = (rv32_func3 == 3'b011); 
    // wire rv32_func3_100 = (rv32_func3 == 3'b100); 
    // wire rv32_func3_101 = (rv32_func3 == 3'b101); 
    // wire rv32_func3_110 = (rv32_func3 == 3'b110); 
    // wire rv32_func3_111 = (rv32_func3 == 3'b111); 

    // wire rv32_func7_0000000 = (rv32_func7 == 7'b0000000); 
    wire rv32_func7_0000001 = (rv32_func7 == 7'b0000001); 
    wire rv32_func7_0000010 = (rv32_func7 == 7'b0000010); 
    wire rv32_func7_0000011 = (rv32_func7 == 7'b0000011); 
    wire rv32_func7_0000100 = (rv32_func7 == 7'b0000100); 
    wire rv32_func7_0000101 = (rv32_func7 == 7'b0000101); 
    // wire rv32_func7_0000110 = (rv32_func7 == 7'b0000110); 
    // wire rv32_func7_0000111 = (rv32_func7 == 7'b0000111); 

    ////////////////////////////////////////////////////////////
    // custom3:
    // Supported format: only R type here
    //     .insn r opcode, func3, func7, rd, rs1, rs2    
    // Supported instr:
    //  1. custom3 lwbuf: load data(in_memory) to buf_w
    //     lwbuf (a1)
    //  2. custom3 sybuf: store data in buf_y to memory
    //     sybuf (a1, a2)
    //     a2 = {ReLU_en_r, 10’d0, out_N_r, out_M_r}
    //  3. custom3 matmul: load data(in_memory) to buf_w, calculate matmul of matrices in buf_a and buf_w, write back to buf_y
    //     matmul (a1)
    //  4. custom3 lybuf: load data(in_memory) to buf_y
    //     lwbuf (a1)
    ////////////////////////////////////////////////////////////
    wire custom3_lwbuf    = opcode_custom3 & rv32_func3_011 & rv32_func7_0000001;
    wire custom3_lybuf    = opcode_custom3 & rv32_func3_010 & rv32_func7_0000011;
    wire custom3_matmul   = opcode_custom3 & rv32_func3_011 & rv32_func7_0000100;
    wire custom3_sybuf    = opcode_custom3 & rv32_func3_011 & rv32_func7_0000010;
    wire custom3_sparam   = opcode_custom3 & rv32_func3_010 & rv32_func7_0000101;

    ////////////////////////////////////////////////////////////
    //  multi-cyc op 
    ////////////////////////////////////////////////////////////
    wire custom_multi_cyc_op = custom3_lwbuf | custom3_sybuf | custom3_lybuf | custom3_matmul | custom3_sparam;
    // need access memory
    wire custom_mem_op = custom3_lwbuf | custom3_sybuf | custom3_lybuf | custom3_matmul;

    ////////////////////////////////////////////////////////////
    // NICE FSM 
    ////////////////////////////////////////////////////////////
    localparam IDLE  = 3'd0;
    localparam LWBUF = 3'd1;
    localparam LABUF = 3'd2;
    localparam SYBUF = 3'd3;
    localparam LYBUF = 3'd4;
    localparam MMUL  = 3'd5;
    localparam PARAM = 3'd6;
    localparam FSM_WIDTH = 3;

    reg [FSM_WIDTH-1:0] cur_state, nxt_state;

    wire state_is_idle  = (cur_state == IDLE); 
    wire state_is_lwbuf = (cur_state == LWBUF); 
    wire state_is_labuf = (cur_state == LABUF); 
    wire state_is_lybuf = (cur_state == LYBUF); 
    wire state_is_sybuf = (cur_state == SYBUF); 
    wire state_is_mmul  = (cur_state == MMUL); 
    wire state_is_sparam  = (cur_state == PARAM); 

    wire nice_req_hsked;
    wire nice_rsp_hsked;
    wire nice_icb_rsp_hsked;
    wire nice_icb_cmd_hsked;
    wire illegal_instr = ~(custom_multi_cyc_op);

    // state transition
    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            cur_state <= IDLE;
        end
        else begin
            cur_state <= nxt_state;
        end
    end

    // next state logic
    wire lwbuf_icb_rsp_hsked_last; 
    wire labuf_icb_rsp_hsked_last;
    wire lybuf_icb_rsp_hsked_last;
    wire sybuf_icb_rsp_hsked_last; 
    wire mmul_done;

    always@(*) begin
        case(cur_state)
            IDLE: begin
                if(nice_req_hsked & ~illegal_instr) begin
                    if(custom3_lwbuf) begin
                        nxt_state = LWBUF;
                    end
                    else if(custom3_sybuf) begin
                        nxt_state = SYBUF;
                    end
                    else if(custom3_lybuf) begin
                        nxt_state = LYBUF;
                    end
                    else if(custom3_matmul) begin
                        nxt_state = LABUF; // first load data to buf_a in LABUF, then start matmul after loading is done
                    end
                    else if(custom3_sparam) begin
                        nxt_state = PARAM;
                    end
                    else begin
                        nxt_state = IDLE;
                    end
                end
                else begin
                    nxt_state = IDLE;
                end
            end
            LWBUF: begin
                if(lwbuf_icb_rsp_hsked_last) begin
                    nxt_state = IDLE;
                end
                else begin
                    nxt_state = LWBUF;
                end
            end
            LABUF: begin
                if(labuf_icb_rsp_hsked_last) begin
                    nxt_state = MMUL;
                end
                else begin
                    nxt_state = LABUF;
                end
            end
            LYBUF: begin
                if(lybuf_icb_rsp_hsked_last) begin
                    nxt_state = IDLE;
                end
                else begin
                    nxt_state = LYBUF;
                end
            end
            SYBUF: begin
                if(sybuf_icb_rsp_hsked_last) begin
                    nxt_state = IDLE;
                end
                else begin
                    nxt_state = SYBUF;
                end
            end
            MMUL: begin
                if(mmul_done) begin
                    nxt_state = IDLE;
                end
                else begin
                    nxt_state = MMUL;
                end
            end
            PARAM: begin
                nxt_state = IDLE;
            end
            default: begin
                nxt_state = IDLE;
            end
        endcase 
    end

    ////////////////////////////////////////////////////////////
    // matmul EXU
    ////////////////////////////////////////////////////////////
    reg sa_weight_valid, sa_activation_valid;
    wire [ROW_IN_WIDTH-1:0] sa_weight_in;
    reg [ROW_IN_WIDTH-1:0] sa_activation_in;
    wire [ARRAY_SIZE*`E203_XLEN-1:0] sa_partial_sum_out;
    wire sa_psum_valid, sa_psum_error;

    Systolic_Array #(
        .DI_WIDTH(DATA_WIDTH),
        .DO_WIDTH(`E203_XLEN),
        .ARRAY_SIZE(ARRAY_SIZE)
    ) u_Systolic_Array (
        .clk(nice_clk), 
        .rstn(nice_rst_n),
        .weight_valid(sa_weight_valid),
        .activation_valid(sa_activation_valid),
        .activation_in(sa_activation_in),
        .weight_in(sa_weight_in),
        .partial_sum_out(sa_partial_sum_out),
        .psum_valid(sa_psum_valid),
        .psum_error(sa_psum_error)
    );

    ////////////////////////////////////////////////////////////
    // control
    ////////////////////////////////////////////////////////////
    //////////// 1. custom3_lwbuf
    reg [CNT_IN_WIDTH-1:0] lwbuf_cnt;
    wire lwbuf_cnt_last = (lwbuf_cnt == CNT_IN_MAX-1);
    wire lwbuf_icb_rsp_hsked;

    assign lwbuf_icb_rsp_hsked = state_is_lwbuf & nice_icb_rsp_hsked;
    assign lwbuf_icb_rsp_hsked_last = lwbuf_icb_rsp_hsked & lwbuf_cnt_last;

    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            lwbuf_cnt <= {CNT_IN_WIDTH{1'b0}};
        end
        else if(custom3_lwbuf & nice_req_hsked) begin
            lwbuf_cnt <= {CNT_IN_WIDTH{1'b0}};
        end
        else if(lwbuf_icb_rsp_hsked & ~lwbuf_cnt_last) begin
            lwbuf_cnt <= lwbuf_cnt + 1;
        end
        else begin
            lwbuf_cnt <= lwbuf_cnt;
        end
    end

    wire nice_rsp_valid_lwbuf;
    wire nice_icb_cmd_valid_lwbuf;

    // nice_rsp_valid wait for nice_icb_rsp_valid in LWBUF
    assign nice_rsp_valid_lwbuf = state_is_lwbuf & lwbuf_cnt_last & nice_icb_rsp_valid;
    // nice_icb_cmd_valid sets when lwbuf_cnt is not full in LWBUF
    assign nice_icb_cmd_valid_lwbuf = state_is_lwbuf & (lwbuf_cnt < CNT_IN_MAX);

    reg [`E203_XLEN-1:0] lwbuf_length;
    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            lwbuf_length <= {`E203_XLEN{1'b0}};
        end
        else if(state_is_idle & custom3_lwbuf) begin
            lwbuf_length <= (nice_req_rs2 - (OFF_ARRAY-1));
        end
        else begin
            lwbuf_length <= lwbuf_length;
        end
    end

    //////////// wbuf
    reg [ROW_IN_WIDTH-1:0] wbuf [ARRAY_SIZE-1:0];
    wire [CNT_IN_WIDTH-1:0] wbuf_idx = lwbuf_cnt >> OFF_WIDTH;
    wire [OFF_WIDTH-1:0] wbuf_offset = lwbuf_cnt[OFF_WIDTH-1:0];

    integer i;
    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            for(i=0; i<ARRAY_SIZE; i=i+1) begin
                wbuf[i] <= {ROW_IN_WIDTH{1'b0}};
            end
        end
        else if(lwbuf_icb_rsp_hsked) begin
            wbuf[wbuf_idx][(ROW_IN_WIDTH-1)-wbuf_offset*`E203_XLEN -: `E203_XLEN] <= nice_icb_rsp_rdata;
        end
        else begin
            for(i=0; i<ARRAY_SIZE; i=i+1) begin
                wbuf[i] <= wbuf[i];
            end
        end
    end

    //////////// 2. custom3_mmul
    reg [CNT_IN_WIDTH-1:0] labuf_cnt;
    wire labuf_cnt_last = (labuf_cnt == CNT_IN_MAX-1);
    wire labuf_icb_rsp_hsked;

    assign labuf_icb_rsp_hsked = state_is_labuf & nice_icb_rsp_hsked;
    assign labuf_icb_rsp_hsked_last = labuf_icb_rsp_hsked & labuf_cnt_last;

    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            labuf_cnt <= {CNT_IN_WIDTH{1'b0}};
        end
        else if(custom3_matmul & nice_req_hsked) begin
            labuf_cnt <= {CNT_IN_WIDTH{1'b0}};
        end
        else if(labuf_icb_rsp_hsked & ~labuf_cnt_last) begin
            labuf_cnt <= labuf_cnt + 1;
        end
        else begin
            labuf_cnt <= labuf_cnt;
        end
    end

    wire nice_rsp_valid_labuf;
    wire nice_icb_cmd_valid_labuf;

    // nice_rsp_valid wait for nice_icb_rsp_valid in LWBUF
    assign nice_rsp_valid_labuf = state_is_labuf & labuf_cnt_last & nice_icb_rsp_valid;
    // nice_icb_cmd_valid sets when lwbuf_cnt is not full in LWBUF
    assign nice_icb_cmd_valid_labuf = state_is_labuf & (labuf_cnt < CNT_IN_MAX);

    reg [`E203_XLEN-1:0] labuf_length;
    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            labuf_length <= {`E203_XLEN{1'b0}};
        end
        else if(state_is_idle & custom3_matmul) begin
            labuf_length <= (nice_req_rs2 - (OFF_ARRAY-1));
        end
        else begin
            labuf_length <= labuf_length;
        end
    end

    //////////// abuf
    reg [ROW_IN_WIDTH-1:0] abuf [ARRAY_SIZE-1:0];
    wire [CNT_IN_WIDTH-1:0] abuf_idx = labuf_cnt >> OFF_WIDTH;
    wire [OFF_WIDTH-1:0] abuf_offset = labuf_cnt[OFF_WIDTH-1:0];

    integer j;
    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            for(j=0; j<ARRAY_SIZE; j=j+1) begin
                abuf[j] <= {ROW_IN_WIDTH{1'b0}};
            end
        end
        else if(labuf_icb_rsp_hsked) begin
            abuf[abuf_idx][(ROW_IN_WIDTH-1)-abuf_offset*`E203_XLEN -: `E203_XLEN] <= nice_icb_rsp_rdata;
        end
        else begin
            for(j=0; j<ARRAY_SIZE; j=j+1) begin
                abuf[j] <= abuf[j];
            end
        end
    end

    wire mmul_rsp_hsked;
    wire nice_rsp_valid_mmul;

    assign mmul_rsp_hsked = nice_rsp_valid_mmul & nice_rsp_ready;

    ////////////////////////////////////////////////////////////
    // load weight from wbuf to systolic array
    ////////////////////////////////////////////////////////////
    reg [CNTBUFW_WIDTH-1:0] wbuf_rd_cnt;
    wire wbuf_rd_cnt_last = (wbuf_rd_cnt == 0);

    always @(posedge nice_clk or negedge nice_rst_n) begin
        if (!nice_rst_n) begin
            wbuf_rd_cnt <= ARRAY_SIZE-1;
        end
        else if (wbuf_rd_cnt_last) begin
            wbuf_rd_cnt <= ARRAY_SIZE-1;
        end
        else if (sa_weight_valid) begin
            wbuf_rd_cnt <= wbuf_rd_cnt - 1;
        end
        else begin
            wbuf_rd_cnt <= wbuf_rd_cnt;
        end
    end

    always @(posedge nice_clk or negedge nice_rst_n) begin
        if (!nice_rst_n) begin
            sa_weight_valid <= 1'b0;
        end
        else if (wbuf_rd_cnt_last) begin
            sa_weight_valid <= 1'b0;
        end
        else if (nice_rsp_valid_lwbuf) begin
            sa_weight_valid <= 1'b1;
        end
        else begin
            sa_weight_valid <= sa_weight_valid;
        end
    end

    assign sa_weight_in = wbuf[wbuf_rd_cnt];

    ////////////////////////////////////////////////////////////
    // load activation from abuf to systolic array and start matmul
    ////////////////////////////////////////////////////////////
    reg [CNTBUFA_WIDTH-1:0] abuf_rd_cnt;
    wire abuf_rd_cnt_last = (abuf_rd_cnt == ARRAY_SIZE*2 - 2);

    always @(posedge nice_clk or negedge nice_rst_n) begin
        if (!nice_rst_n) begin
            abuf_rd_cnt <= {(CNTBUFA_WIDTH-1){1'b0}};
        end
        else if (abuf_rd_cnt_last) begin
            abuf_rd_cnt <= {(CNTBUFA_WIDTH-1){1'b0}};
        end
        else if (sa_activation_valid) begin
            abuf_rd_cnt <= abuf_rd_cnt + 1;
        end
        else begin
            abuf_rd_cnt <= abuf_rd_cnt;
        end
    end

    always @(posedge nice_clk or negedge nice_rst_n) begin
        if (!nice_rst_n) begin
            sa_activation_valid <= 1'b0;
        end
        else if (abuf_rd_cnt_last) begin
            sa_activation_valid <= 1'b0;
        end
        else if (nice_rsp_valid_labuf) begin
            sa_activation_valid <= 1'b1;
        end
        else begin
            sa_activation_valid <= sa_activation_valid;
        end
    end

    integer k;
    integer row_idx;
    always @(*) begin
        for (k = 0; k < ARRAY_SIZE; k = k + 1) begin
            row_idx = abuf_rd_cnt - k;
            if (row_idx >= 0 && row_idx < ARRAY_SIZE)
                sa_activation_in[k*DATA_WIDTH +: DATA_WIDTH] = abuf[row_idx][(ARRAY_SIZE - 1 - k)*DATA_WIDTH +: DATA_WIDTH];
            else
                sa_activation_in[k*DATA_WIDTH +: DATA_WIDTH] = 8'd0;
        end
    end

    reg [CNTBUFA_WIDTH-1:0] obuf_rcv_cnt;
    wire obuf_rcv_cnt_last = (obuf_rcv_cnt == ARRAY_SIZE*2 - 2);
    assign mmul_done = sa_psum_valid & obuf_rcv_cnt_last;
    assign nice_rsp_valid_mmul = state_is_mmul & obuf_rcv_cnt_last;

    always @(posedge nice_clk or negedge nice_rst_n) begin
        if (!nice_rst_n) begin
            obuf_rcv_cnt <= {(CNTBUFA_WIDTH-1){1'b0}};
        end
        else if (obuf_rcv_cnt_last) begin
            obuf_rcv_cnt <= {(CNTBUFA_WIDTH-1){1'b0}};
        end
        else if (sa_psum_valid) begin
            obuf_rcv_cnt <= obuf_rcv_cnt + 1;
        end
        else begin
            obuf_rcv_cnt <= obuf_rcv_cnt;
        end
    end

    //////////// split psum_out_col from sa_partial_sum_out
    reg signed [`E203_XLEN-1:0] psum_out_col [0:ARRAY_SIZE-1];
    integer t;
    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            for (t = 0; t < ARRAY_SIZE; t = t + 1) begin
                psum_out_col[t] <= {`E203_XLEN{1'b0}};
            end
        end
        else if (sa_psum_valid) begin
            for (t = 0; t < ARRAY_SIZE; t = t + 1) begin
                psum_out_col[t] <= sa_partial_sum_out[t*`E203_XLEN +: `E203_XLEN];
            end
        end
        else begin
            for (t = 0; t < ARRAY_SIZE; t = t + 1) begin
                psum_out_col[t] <= psum_out_col[t];
            end
        end
    end

    //////////// 4. custom3_lybuf
    reg [CNTBUFW_WIDTH-1:0] lybuf_cnt;
    wire lybuf_cnt_last = (lybuf_cnt == ARRAY_SIZE-1);
    wire lybuf_icb_rsp_hsked;

    assign lybuf_icb_rsp_hsked = state_is_lybuf & nice_icb_rsp_hsked;
    assign lybuf_icb_rsp_hsked_last = lybuf_icb_rsp_hsked & lybuf_cnt_last;

    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            lybuf_cnt <= {CNTBUFW_WIDTH{1'b0}};
        end
        else if(custom3_lybuf & nice_req_hsked) begin
            lybuf_cnt <= {CNTBUFW_WIDTH{1'b0}};
        end
        else if(lybuf_icb_rsp_hsked & ~lybuf_cnt_last) begin
            lybuf_cnt <= lybuf_cnt + 1;
        end
        else begin
            lybuf_cnt <= lybuf_cnt;
        end
    end

    wire nice_rsp_valid_lybuf;
    wire nice_icb_cmd_valid_lybuf;

    // nice_rsp_valid wait for nice_icb_rsp_valid in LYBUF
    assign nice_rsp_valid_lybuf = state_is_lybuf & lybuf_cnt_last & nice_icb_rsp_valid;
    // nice_icb_cmd_valid sets when lybuf_cnt is not full in LYBUF
    assign nice_icb_cmd_valid_lybuf = state_is_lybuf & (lybuf_cnt < CNT_IN_MAX);

    //////////// obuf
    reg [`E203_XLEN-1:0] obuf [ARRAY_SIZE-1:0][ARRAY_SIZE-1:0];
    wire obuf_wr_en = sa_psum_valid & (~obuf_rcv_cnt[CNTBUFA_WIDTH-1]);
    reg [ARRAY_SIZE-1:0] obuf_wr_sft;

    always@(posedge nice_clk or negedge nice_rst_n) begin
        if (!nice_rst_n) begin
            obuf_wr_sft <= {ARRAY_SIZE{1'b0}};
        end
        else begin
            obuf_wr_sft <= {obuf_wr_sft[ARRAY_SIZE-2:0], obuf_wr_en};
        end
    end

    reg [CNTBUFW_WIDTH-1:0] obuf_idx [ARRAY_SIZE-1:0];
    wire [ARRAY_SIZE-1:0]obuf_idx_last;

    genvar m;
    generate
        for (m = 0; m < ARRAY_SIZE; m = m + 1) begin : gen_obuf_idx_last
            assign obuf_idx_last[m] = (obuf_idx[m] == ARRAY_SIZE-1);
        end
    endgenerate

    integer n;
    always@(posedge nice_clk or negedge nice_rst_n) begin
        if (!nice_rst_n) begin
            for(n=0; n<ARRAY_SIZE; n=n+1) begin
                obuf_idx[n] <= {CNTBUFW_WIDTH{1'b0}};
            end
        end
        else begin
            for(n=0; n<ARRAY_SIZE; n=n+1) begin
                if(obuf_wr_sft[n]) begin
                    if(obuf_idx_last[n]) begin
                        obuf_idx[n] <= {CNTBUFW_WIDTH{1'b0}};
                    end else begin
                        obuf_idx[n] <= obuf_idx[n] + 1;
                    end
                end
                else begin
                    obuf_idx[n] <= obuf_idx[n];
                end
            end
        end
    end

    integer s;
    integer u;
    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            for(s=0; s<ARRAY_SIZE; s=s+1) begin
                for(u=0; u<ARRAY_SIZE; u=u+1) begin
                    obuf[s][u] <= {`E203_XLEN{1'b0}};
                end
            end
        end
        else begin
            for(s=0; s<ARRAY_SIZE; s=s+1) begin
                if (state_is_lybuf) begin
                    for(u=0; u<ARRAY_SIZE; u=u+1) begin
                        if(s == lybuf_cnt) begin
                            obuf[s][u] <= nice_icb_rsp_rdata;
                        end
                        else begin
                            obuf[s][u] <= obuf[s][u];
                        end
                    end
                end
                else if(obuf_wr_sft[s]) begin
                    obuf[s][obuf_idx[s]] <= obuf[s][obuf_idx[s]] + psum_out_col[s];
                end
                else begin
                    for(u=0; u<ARRAY_SIZE; u=u+1) begin
                        obuf[s][u] <= obuf[s][u];
                    end
                end
            end
        end
    end

    //////////// 5. custom3_sparam
    reg ReLU_en_r;
    reg [$clog2(`E203_XLEN)-1:0] out_N_r;
    reg signed [`E203_XLEN/2-1:0] out_M_r;

    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            ReLU_en_r <= 1'b0;
            out_N_r <= {`E203_XLEN{1'b0}};
            out_M_r <= {(`E203_XLEN/2){1'b0}};
        end
        else if(state_is_idle & custom3_sparam) begin
            ReLU_en_r <= nice_req_rs1[`E203_XLEN-1];
            out_N_r <= nice_req_rs1[`E203_XLEN/2+:$clog2(`E203_XLEN)];
            out_M_r <= nice_req_rs1[(`E203_XLEN/2)-1:0];
        end
        else begin
            ReLU_en_r <= ReLU_en_r;
            out_N_r <= out_N_r;
            out_M_r <= out_M_r;
        end
    end

    assign nice_rsp_valid_sparam = state_is_sparam;
    
    //////////// 3. custom3_sybuf
    reg [WORD_CNT_WIDTH-1:0] sybuf_cnt;
    wire sybuf_cnt_last = (sybuf_cnt == WORD_CNT_MAX-1);

    reg [WORD_CNT_WIDTH-1:0] sybuf_cmd_cnt;
    wire sybuf_cmd_cnt_last = (sybuf_cmd_cnt == WORD_CNT_MAX-1);

    wire sybuf_icb_cmd_hsked;
    wire sybuf_icb_rsp_hsked;
    wire nice_rsp_valid_sybuf;
    wire nice_icb_cmd_valid_sybuf;
    
    assign sybuf_icb_cmd_hsked = (state_is_sybuf | (state_is_idle & custom3_sybuf)) & nice_icb_cmd_hsked;
    assign sybuf_icb_rsp_hsked = state_is_sybuf & nice_icb_rsp_hsked;
    assign sybuf_icb_rsp_hsked_last = sybuf_icb_rsp_hsked & sybuf_cnt_last;

    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            sybuf_cnt <= {WORD_CNT_WIDTH{1'b0}};
        end
        else if(sybuf_icb_rsp_hsked_last) begin
            sybuf_cnt <= {WORD_CNT_WIDTH{1'b0}};
        end
        else if(sybuf_icb_rsp_hsked & ~sybuf_cnt_last) begin
            sybuf_cnt <= sybuf_cnt + 1;
        end
        else begin
            sybuf_cnt <= sybuf_cnt;
        end
    end

    // nice_rsp_valid wait for nice_icb_rsp_valid in SYBUF
    assign nice_rsp_valid_sybuf = state_is_sybuf & sybuf_cnt_last & nice_icb_rsp_valid;

    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            sybuf_cmd_cnt <= {WORD_CNT_WIDTH{1'b0}};
        end
        else if(sybuf_icb_rsp_hsked_last) begin
            sybuf_cmd_cnt <= {WORD_CNT_WIDTH{1'b0}};
        end
        else if(sybuf_icb_cmd_hsked & ~sybuf_cmd_cnt_last) begin
            sybuf_cmd_cnt <= sybuf_cmd_cnt + 1;
        end
        else begin
            sybuf_cmd_cnt <= sybuf_cmd_cnt;
        end
    end

    // nice_icb_cmd_valid sets when sybuf_cmd_cnt is not full in SBUF
    assign nice_icb_cmd_valid_sybuf = state_is_sybuf & (sybuf_cmd_cnt <= WORD_CNT_MAX-1) & (sybuf_cnt != WORD_CNT_MAX-1);

    wire [`E203_XLEN-1:0] sybuf_wdata_packed;
    genvar i_quant;
    generate
        for (i_quant = 0; i_quant < 4; i_quant = i_quant + 1) begin : gen_quant
            // 计算一维元素索引：每个 cmd_cnt 对应 4 个元素
            wire [WORD_CNT_WIDTH+1:0] elem_idx = {sybuf_cmd_cnt, 2'b00} + i_quant;
            
            // 映射回二维数组 obuf 的行列索引
            wire [CNTBUFW_WIDTH-1:0] r_idx = elem_idx >> CNTBUFW_WIDTH;
            wire [CNTBUFW_WIDTH-1:0] c_idx = elem_idx & (ARRAY_SIZE-1);

            // 乘法与量化计算
            wire signed [`E203_XLEN-1:0] psum_val = obuf[c_idx][r_idx];
            wire signed [MULT_RES_WIDTH-1:0] mult_res = $signed(psum_val) * $signed(out_M_r);
            
            // 使用局部 wire 常量 1 避免直接写带位宽的数字字面量，方便左移
            wire signed [MULT_RES_WIDTH-1:0] round_one = 1;
            wire signed [MULT_RES_WIDTH-1:0] round_offset = (out_N_r > 0) ? (round_one <<< (out_N_r - 1)) : {MULT_RES_WIDTH{1'b0}};
            
            wire signed [MULT_RES_WIDTH-1:0] mult_rounded = mult_res + round_offset;
            wire signed [MULT_RES_WIDTH-1:0] shifted_res  = mult_rounded >>> out_N_r;

            wire signed [MULT_RES_WIDTH-1:0] max_val = $signed(Q_MAX_VAL);
            wire signed [MULT_RES_WIDTH-1:0] min_val = ReLU_en_r ? $signed({MULT_RES_WIDTH{1'b0}}) : $signed(Q_MIN_VAL); 
            
            wire signed [DATA_WIDTH-1:0] q_out_int = (shifted_res > max_val) ? max_val[DATA_WIDTH-1:0] :
                                                     (shifted_res < min_val) ? min_val[DATA_WIDTH-1:0] :
                                                     shifted_res[DATA_WIDTH-1:0];
            
            // 大端序打包
            // 参数化: [(OFF_VALUE - 1 - i_quant) * DATA_WIDTH +: DATA_WIDTH]
            assign sybuf_wdata_packed[(OFF_VALUE - 1 - i_quant) * DATA_WIDTH +: DATA_WIDTH] = q_out_int;
        end
    endgenerate

    reg [`E203_XLEN-1:0] sybuf_length;
    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            sybuf_length <= {`E203_XLEN{1'b0}};
        end
        else if(state_is_idle & custom3_sybuf) begin
            sybuf_length <= (nice_req_rs2 - (OFF_ARRAY-1));
        end
        else begin
            sybuf_length <= sybuf_length;
        end
    end


    //////////// mem access addr management
    reg [`E203_XLEN-1:0] maddr_acc_r;
    assign nice_icb_cmd_hsked = nice_icb_cmd_valid & nice_icb_cmd_ready;

    always@(posedge nice_clk or negedge nice_rst_n) begin
        if(!nice_rst_n) begin
            maddr_acc_r <= {`E203_XLEN{1'b0}};
        end
        else if(nice_icb_cmd_hsked) begin
            if (state_is_idle & (custom3_lwbuf | custom3_matmul | custom3_lybuf | custom3_sybuf)) begin
                maddr_acc_r <= nice_req_rs1 + `E203_XLEN'h4;
            end
            else if (state_is_lwbuf) begin
                if(wbuf_offset == (OFF_ARRAY - 2)) begin
                    maddr_acc_r <= maddr_acc_r + lwbuf_length*`E203_XLEN'h4;
                end
                else begin
                    maddr_acc_r <= maddr_acc_r + `E203_XLEN'h4;
                end
            end
            else if (state_is_labuf) begin
                if(abuf_offset == (OFF_ARRAY - 2)) begin
                    maddr_acc_r <= maddr_acc_r + labuf_length*`E203_XLEN'h4;
                end
                else begin
                    maddr_acc_r <= maddr_acc_r + `E203_XLEN'h4;
                end
            end
            else if (state_is_sybuf) begin
                if(sybuf_cmd_cnt[OFF_WIDTH-1:0] == (OFF_ARRAY - 1)) begin
                    maddr_acc_r <= maddr_acc_r + sybuf_length*`E203_XLEN'h4;
                end
                else begin
                    maddr_acc_r <= maddr_acc_r + `E203_XLEN'h4;
                end
            end
            else if (state_is_lybuf) begin
                maddr_acc_r <= maddr_acc_r + `E203_XLEN'h4;
            end
            else begin
                maddr_acc_r <= maddr_acc_r;
            end
        end
        else begin
            maddr_acc_r <= maddr_acc_r;
        end
    end

    ////////////////////////////////////////////////////////////
    // Control cmd_req
    ////////////////////////////////////////////////////////////
    assign nice_req_hsked = nice_req_valid & nice_req_ready;
    assign nice_req_ready = state_is_idle & (custom_mem_op ? nice_icb_cmd_ready : 1'b1);

    ////////////////////////////////////////////////////////////
    // Control cmd_rsp
    ////////////////////////////////////////////////////////////
    assign nice_rsp_hsked = nice_rsp_valid & nice_rsp_ready; 
    assign nice_icb_rsp_hsked = nice_icb_rsp_valid & nice_icb_rsp_ready;
    assign nice_rsp_valid = nice_rsp_valid_lwbuf | nice_rsp_valid_mmul | nice_rsp_valid_sybuf | nice_rsp_valid_lybuf | nice_rsp_valid_sparam;
    assign nice_rsp_rdat  = {`E203_XLEN{1'b0}};

    // memory access bus error
    assign nice_rsp_err   =   (nice_icb_rsp_hsked & nice_icb_rsp_err);

    ////////////////////////////////////////////////////////////
    // Memory lsu
    ////////////////////////////////////////////////////////////
    // rsp always ready
    assign nice_icb_rsp_ready = 1'b1; 

    assign nice_icb_cmd_valid = (state_is_idle & nice_req_valid & custom_mem_op)
                                | nice_icb_cmd_valid_lwbuf
                                | nice_icb_cmd_valid_labuf
                                | nice_icb_cmd_valid_lybuf
                                | nice_icb_cmd_valid_sybuf;
    assign nice_icb_cmd_addr  = (state_is_idle & custom_mem_op) ? nice_req_rs1 : maddr_acc_r;
    assign nice_icb_cmd_read  = (state_is_idle & custom_mem_op) ? (custom3_lwbuf | custom3_matmul | custom3_lybuf) : state_is_sybuf ? 1'b0 : 1'b1;
    assign nice_icb_cmd_wdata = ((state_is_idle & custom3_sybuf) | state_is_sybuf) ? sybuf_wdata_packed : `E203_XLEN'b0;

    // size = 0 ($2^0$) -> 8-bit (1 Byte)
    // size = 1 ($2^1$) -> 16-bit (2 Bytes)
    // size = 2 ($2^2$) -> 32-bit (4 Bytes)
    // size = 3 ($2^3$) -> 64-bit (8 Bytes)
    assign nice_icb_cmd_size  = 2'b10;
    assign nice_mem_holdup    =  state_is_lwbuf | state_is_labuf| state_is_lybuf | state_is_sybuf;

    ////////////////////////////////////////////////////////////
    // nice_active
    ////////////////////////////////////////////////////////////
    assign nice_active = state_is_idle ? nice_req_valid : 1'b1;


endmodule
`endif//}


