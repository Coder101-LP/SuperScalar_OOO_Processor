
module Store_executeUnit #(
    parameter DATA_SIZE = 32 , ROB_INDEX_SIZE = 5
) (
    input clk ,
    input rst ,

    input opcode ,
    input [DATA_SIZE-1:0] baseRegisterValue,
    input [DATA_SIZE-1:0] offset,
    input [DATA_SIZE-1:0] data,

    input [ROB_INDEX_SIZE-1:0] Cdb_Rob_Entry_ID,
    input speculative_bit,

    input memoryBusFree ,

    output reg SU_Busy,
    output reg LU_Busy,
    output reg [DATA_SIZE-1:0] SU_Translated_Address ,
    output reg [DATA_SIZE-1:0] LU_Translated_Address ,
    output [DATA_SIZE-1:0] data_out

);

    reg [DATA_SIZE-1:0] Computed_Address;
    
    assign lookUpAddress = Computed_Address;
    wire [DATA_SIZE-1:0] physicalAddress;
    wire hit;

    reg beginning = 0;
    reg [DATA_SIZE-1:0] dataRegister ;
    reg [DATA_SIZE-1:0] dataRegister_out ;

    assign data_out = dataRegister_out;


    TLB U1(
        .clk(clk),
        .rst(rst),
        .va(lookUpAddress),
        .pa(physicalAddress),
        .hit(hit)
    );

    always @(posedge clk) begin
        if(rst)begin
            StoreUnit_State <= IDLE;
            Computed_Address <= 0;
            SU_Translated_Address <= 0;
            SU_Busy<=0;
            LU_Busy<=0;
            LU_Translated_Address<=0; 
            dataRegister_out<=0;
            dataRegister<=0;
        end
        else begin 

        if(beginning==0)begin
            Computed_Address <= baseRegisterValue + offset ;
            beginning <=1;
            dataRegister<=data;
        end

        if(opcode==1)begin
            if(hit==1'b1)begin
                Computed_Address <= baseRegisterValue + offset ;
                SU_Translated_Address <= physicalAddress; 
                dataRegister <= data;
                dataRegister_out <= dataRegister;
                SU_Busy<=0; 
            end
            else
                SU_Busy<=1;   
        end
        else begin
           if(hit==1'b1)begin
                Computed_Address <= baseRegisterValue + offset ;
                LU_Translated_Address <= physicalAddress; 
                LU_Busy<=0; 
            end
            else
                LU_Busy<=1; 
        end
        end
    end

endmodule

module TLB #(
    parameter ENTRY_COUNT = 8,
    parameter ADDR_WIDTH  = 32,
    parameter VPN_WIDTH   = 20,
    parameter PPN_WIDTH   = 20
)(
    input  logic                     clk,
    input  logic                     rst,

    // Lookup Interface
    input  logic [ADDR_WIDTH-1:0]    va,           // virtual address
    output logic [ADDR_WIDTH-1:0]    pa,           // physical address
    output logic                     hit,          // lookup hit

    // TLB Write Interface (for page table walker or OS)
    //input  logic                     wr_en,
    //input  logic [$clog2(ENTRY_COUNT)-1:0] wr_idx,
    //input  logic [VPN_WIDTH-1:0]     wr_vpn,
    //input  logic [PPN_WIDTH-1:0]     wr_ppn,
    //input  logic                     wr_valid
);

    // Internal TLB entries
    logic [VPN_WIDTH-1:0] vpn_table [0:ENTRY_COUNT-1];
    logic [PPN_WIDTH-1:0] ppn_table [0:ENTRY_COUNT-1];
    logic                 valid     [0:ENTRY_COUNT-1];

    logic [VPN_WIDTH-1:0] input_vpn;
    logic [PPN_WIDTH-1:0] matched_ppn;
    logic                 matched;

    assign input_vpn = va[31:12];  // Extract VPN from input VA
    assign pa        = (hit) ? {matched_ppn, va[11:0]} : 32'hDEADBEEF;
    assign hit       = matched;

    integer i;
    always_comb begin
        matched = 0;
        matched_ppn = 0;
        for (i = 0; i < ENTRY_COUNT; i++) begin
            if (valid[i] && vpn_table[i] == input_vpn) begin
                matched = 1;
                matched_ppn = ppn_table[i];
            end
        end
    end

    // Write logic for updating TLB
    /*
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < ENTRY_COUNT; i++) begin
                vpn_table[i] <= 0;
                ppn_table[i] <= 0;
                valid[i]     <= 0;
            end
        end
        else if (wr_en) begin
            vpn_table[wr_idx] <= wr_vpn;
            ppn_table[wr_idx] <= wr_ppn;
            valid[wr_idx]     <= wr_valid;
        end
    end
    */
endmodule

module FinishBuffer#(
    parameter DATA_SIZE = 32 , STORE_BUFFER_SIZE = 16 , STORE_BUFFER_INDEX_SIZE = 5
)(
    input [DATA_SIZE-1:0] data ,
    input [DATA_SIZE-1:0] address ,
    input commitStore,
    input ROB_Data_Valid,
    input [4:0] ROB_Entry_ID,
    input ROB_Speculation_Bit,
    input clk,
    input rst ,
    input memoryBusFree,

    input [31:0] loadQueueData,
    input initiateAssociativeSearch,

    output full , 
    output empty , 
    output [31:0] memoryBusData,
    output [31:0] memoryBusAddress,
    output [31:0] matchedData,
    output matchedDataValid,

);

    reg [STORE_BUFFER_INDEX_SIZE-1:0] head;
    reg [STORE_BUFFER_INDEX_SIZE-1:0] tail;
    reg [STORE_BUFFER_INDEX_SIZE-1:0] storetail;

    reg [DATA_SIZE-1:0] addressArray [STORE_BUFFER_SIZE-1:0];
    reg [DATA_SIZE-1:0] dataArray [STORE_BUFFER_SIZE-1:0];
    reg [DATA_SIZE-1:0] ROBiDArray [STORE_BUFFER_SIZE-1:0];
    reg speculativeBitArray [STORE_BUFFER_SIZE-1:0];

    always @(posedge clk ) begin
        if(rst)begin
            //add reg initialisation 
            head<=0;
            tail<=0;
            storetail<0;
        end
        else begin

            if(commitStore)begin
                addressArray[head]<=address;
                dataArray[head]<=data;
                ROBiDArray[head]<=ROB_Entry_ID;
                speculativeBitArray[head]<=1;
                head <= head + 1;
            end

            if(ROB_Data_Valid)begin
                if(ROBiDArray[tail]==ROB_Entry_ID)begin
                    speculativeBitArray[tail]=speculative_bit;
                    tail <= tail + 1;
                end
            end

            if(memoryBusFree)begin
                if(speculative_bit[storetail]==0)
                    memoryBusData <= dataArray[storetail];
                    memoryBusAddress <= addressArray[storetail];
                storetail<=storetail+1;
            end

            if(storetail[4]!=head[4]&storetail[3:0]==head[3:0])
                full<=1;
            else
                full<=0;
            
            if(storetail==head)
                empty <=1;
            else
                empty <=0;

        end
    end
endmodule

module dataLoader(
    input storeBufferMatch,
    input [31:0] storeBufferData,
    input [31:0] DcacheData,
    input dcacheValidData,

    input clk,
    input rst,
    

    output busy,
    output [31:0] WritebackData,
    output WBdataValid

);

    always @(posedge clk ) begin
        if(rst)begin
            WritebackData<=0;
            busy<=0;
            WBdataValid<=0;
        end
        else begin
           if(storeBufferMatch)begin
                WritebackData <= storeBufferData;
                busy<=0;
                WBdataValid<=1;
           end 
           else begin
            if(dcacheValidData==1'b1)begin
                WritebackData <= DcacheData;
                busy<=0;
                WBdataValid<=1;
            end
           end 
           else
                busy<=1;
                WBdataValid<=0;
        end
    end

endmodule

