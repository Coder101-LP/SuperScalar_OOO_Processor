module riscv_Fetch(
    input clk_i,                        // Global Clock signal
    input rst_i,                        // Global Reset signal
    input fetch_branch_i,               // Signal to indicate if a branch needs to be taken
    input [31:0] fetch_branch_pc_i,     // Address of the branch target
    input fetch_accept_i,               // Signal indicating if the decode unit is ready to accept data
    input icache_accept_i,              // Signal indicating if the icache unit is ready to accept data
    input icache_valid_i,               // Signal indicating a valid instruction from icache
    input [31:0] icache_inst_i,         // The instruction fetched by the icache
    input icache_error_i,               // Signal indicating an icache error
    input fetch_invalidate_i,           // Signal from the decode unit to invalidate the current fetched instruction
    input [31:0] inst_fault,
    output reg fetch_valid_o=0,           // Valid instruction and PC signal for decode unit
    output reg [31:0] fetch_instr_o=0,    // The fetched instruction
    output reg [31:0] fetch_pc_o=0,       // The PC of the fetched instruction
    output reg icache_rd_o=0,             // Read request to icache (used for branches)
    output reg icache_flush_o=0,          // Signal to flush the icache
    output icache_invalidate_o,         // Unused in this module
    output reg [31:0] icache_pc_o=0       // PC for the next instruction fetch
);

    parameter INST_ERR = 32'h53;        // Hardcoded ERROR instruction
    parameter SETUP_Icache = 1'b0;      // FSM state
    parameter WAIT_Icache = 1'b1;       // FSM state

    parameter SETUP_fetchUnit = 2'b00;  // FSM state
    parameter WAIT_fetchUnit = 2'b01;   // FSM state
    parameter FINAL_fetchUnit = 2'b10;  // FSM state

    wire stall;                          // Stall signal (1 = stall, 0 = no stall)
   
    reg state_req_signal;               // FSM control for fetch_valid_o
    reg [1:0] state_valid_signal;       // FSM control for icache_rd_o
    reg [31:0] CurrentInstruction;      // Holds the last instruction sent out
    reg [31:0] CurrentPC;               // Holds the last PC sent out

    assign icache_invalidate_o = 1'b0;  // Not needed in module

    assign stall = ~fetch_accept_i | ~icache_valid_i | fetch_invalidate_i|~icache_accept_i;

    always @(posedge clk_i ) begin
        if(rst_i) begin
            fetch_valid_o <= 1'b0;
            fetch_pc_o <= 32'b0;
            CurrentPC <= 32'b0;
            fetch_instr_o <= 32'b0;
            CurrentInstruction <= 32'b0;
        end
        else begin
            if(fetch_branch_i==1'b0 & icache_valid_i == 1'b1)begin
                fetch_valid_o <= 1'b1;
                if(fetch_accept_i==1'b1)

                begin
                    fetch_pc_o <= icache_pc_o;
                    CurrentPC <= icache_pc_o;

                    if (icache_error_i == 1'b1) begin
                        fetch_instr_o <= INST_ERR;
                    end else begin
                        fetch_instr_o <= icache_inst_i;
                        CurrentInstruction <= icache_inst_i;
                    end 
                end

                else 
                    begin
                        fetch_instr_o <= CurrentInstruction;
                        fetch_pc_o <= CurrentPC;
                    end
            end
            else begin
                    fetch_valid_o <= 1'b0;
            end
        end
    end

    // Initialize fetch_pc_o properly on reset
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            icache_pc_o <= 32'h00000000;
        end
        else if (fetch_branch_i == 1'b1) begin
            icache_pc_o <= fetch_branch_pc_i;
        end
        else if (stall == 1'b0) begin
            icache_pc_o <= icache_pc_o + 4;
        end
    end

    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            icache_rd_o <= 1'b0;
            state_req_signal <= SETUP_Icache;
        end else begin
            case (state_req_signal)
                SETUP_Icache: begin
                    if (fetch_accept_i == 1'b1 && icache_accept_i == 1'b1 && fetch_branch_i == 1'b1 && icache_valid_i == 1'b0) begin
                        icache_rd_o <= 1'b1;
                        state_req_signal <= WAIT_Icache;
                    end
                end
                WAIT_Icache: begin
                    if (icache_valid_i == 1'b1) begin
                        icache_rd_o <= 1'b0;
                        state_req_signal <= SETUP_Icache;
                    end
                end
                default: state_req_signal <= WAIT_Icache;
            endcase
        end
    end

    always @(posedge clk_i) begin
        if (rst_i) begin
            icache_flush_o <= 1'b0;
        end
        else if (fetch_invalidate_i == 1'b1) begin
            icache_flush_o <= 1'b1;
        end
        else begin
            icache_flush_o <= 1'b0;
        end
    end

endmodule