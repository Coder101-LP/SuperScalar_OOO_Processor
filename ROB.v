
module ReorderBuffer#(
    parameter ROB_SIZE = 32 , ROB_INDEX_SIZE = 6 
    )(
        input clk ,
        input rst ,
        input entryAssign,
        input InstructionType,
        input [1:0]speculativeBlockIndex,
        input speculativeBit,
        input [4:0]RRF_Index,

        input [ROB_INDEX_SIZE-1]RobIndex,
        input finished_bit_entry,
        input finished_bit_update,

        input speculative_bit_entry,
        input speculative_bit_update,

        input issued_bit_entry,
        input issued_bit_update,

        output reg [ROB_INDEX_SIZE-1] RobEntryTag;

);

    reg busy_TagArray[ROB_SIZE-1:0];
    reg issued_TagArray[ROB_SIZE-1:0];
    reg finished_TagArray[ROB_SIZE-1:0];
    reg [2:0] instructionType_TagArray[ROB_SIZE-1:0];
    reg [4:0] RRF_TagArray[ROB_SIZE-1:0];
    reg [32:0] RRF_DataArray[ROB_SIZE-1:0];
    reg speculative_BitArray[ROB_SIZE-1:0];
    reg [1:0] speculativeBlock_IndexArray[ROB_SIZE-1:0];

    reg [ROB_INDEX_SIZE-1:0] head;
    reg [ROB_INDEX_SIZE-1:0] tail;

    reg [ROB_INDEX_SIZE-2:0] spaceLeft;

    always @(*) begin
        if(head[5]==tail[5])
            spaceLeft = tail[4:0]+(FIFO_SIZE-head[4:0]);
        else
            spaceLeft = tail[4:0] - head[4:0] ; 
    end

    always @(posedge clk) begin
        if(rst)begin
            
        end
        else begin
            if(entryAssign==1'b1)begin

                if(spaceLeft>2) begin
                RobEntryTag <= head;
                head <= head + 1;
                end
                busy_TagArray[head] <= 1;
                instructionType_TagArray[head] <=InstructionType;
                speculativeBlock_IndexArray[head] <=speculativeBlockIndex;
                speculative_BitArray[head] <= speculativeBit;
                RRF_TagArray[head]<=RRF_Index; 
            end

            if(finished_TagArray[tail]==1'b1 & speculative_BitArray[tail]==1'b0)begin
                tail <=  tail + 1; 
            end

            if(finished_bit_update)
                finished_TagArray[RobIndex]<=finished_bit_entry;
            if(speculative_bit_update)
                speculative_BitArray[RobIndex]<=speculative_bit_entry;
            if(issued_bit_update)
                issued_TagArray[RobIndex]<=issued_bit_entry;
                

        end
    end



endmodule