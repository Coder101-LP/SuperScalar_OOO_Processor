
module registerRenamer #(
    parameter RRF_INDEX_SIZE = 5 , ARF_INDEX_SIZE = 4 , DATA_SIZE = 32 , RS_INDEX_SIZE = 4;
)(
    input clk , 
    input rst ,
    input [ARF_INDEX_SIZE-1:0] source1Index,
    input [ARF_INDEX_SIZE-1:0] source2Index,
    input [ARF_INDEX_SIZE-1:0] destinationIndex,

    output reg busy
);

    reg [1:0] state ;
    parameter IDLE = 2'b00;
    parameter SOURCE_UPDATE = 2'b01;
    parameter DESTINATION_UPDATE = 2'b10;
    parameter MEMORY_UPDATE = 2'b11;

    parameter BUSY_BIT_SIZE = 1;
    parameter VALID_BIT_SIZE = 1;
    parameter ARF_TOTAL_DATA_SIZE = BUSY_BIT_SIZE + DATA_SIZE + RRF_INDEX_SIZE ; //37:0
    parameter RRF_TOTAL_DATA_SIZE = BUSY_BIT_SIZE + DATA_SIZE + VALID_BIT_SIZE ; //33:0
    parameter RS_TOTAL_DATA_SIZE = BUSY_BIT_SIZE + 2*(DATA_SIZE+VALID_BIT_SIZE) + RRF_INDEX_SIZE; //71:0

    parameter ARF_REG_SIZE = 16 ;
    parameter RRF_REG_SIZE = 32 ;
    parameter RS_SIZE = 16 ;

    reg [ARF_TOTAL_DATA_SIZE-1:0] ARF_RegFile [ARF_REG_SIZE-1:0];
    reg [RRF_TOTAL_DATA_SIZE-1:0] RRF_RegFile [RRF_REG_SIZE-1:0];
    reg [RS_TOTAL_DATA_SIZE-1:0]  ReservationStation [RS_SIZE-1:0];

    wire [ARF_TOTAL_DATA_SIZE-1:0] ARF_dataOut1 ;
    wire [ARF_TOTAL_DATA_SIZE-1:0] ARF_dataOut2 ;
    wire [ARF_TOTAL_DATA_SIZE-1:0] RRF_dataOut1 ;
    wire [ARF_TOTAL_DATA_SIZE-1:0] RRF_dataOut2 ;

    reg [ARF_TOTAL_DATA_SIZE-1:0] ARF_dataIn ;
    reg [RRF_TOTAL_DATA_SIZE-1:0] RRF_dataIn ;
    reg [RS_TOTAL_DATA_SIZE-1:0]  RS_DataIn;

    reg [RRF_INDEX_SIZE-1:0] freeListReg;
    reg [RS_INDEX_SIZE-1:0] count;

    reg [ARF_INDEX_SIZE-1:0] ARF_Index1;
    reg [ARF_INDEX_SIZE-1:0] ARF_Index2;

    reg [RRF_INDEX_SIZE-1:0] RRF_Index1;
    reg [RRF_INDEX_SIZE-1:0] RRF_Index2;

    reg [RS_INDEX_SIZE-1:0] RS_WriteIndex;
    reg [RRF_INDEX_SIZE-1:0] RRF_WriteIndex;
    reg [ARF_INDEX_SIZE-1:0] ARF_WriteIndex;

    assign RS_BusyWire = RS_DataIn[38] & RS_DataIn[5];
    
    always @(posedge clk) begin
        if(rst)begin
            state<=IDLE;
            ARF_Index1<=0;
            ARF_dataIn<=0;
            RS_DataIn<=0;
            freeListReg<=0;
            ARF_Index2<=0;
            RRF_Index1<=0;
            RRF_Index2<=0;
            RS_WriteIndex<=0;
            RRF_WriteIndex<=0;
            ARF_WriteIndex<=0;
            busy<=0;
        end
        else begin
            case (state)
                IDLE: if(start_remapping)begin
                    state<=DESTINATION_ALLOCATE;
                    ARF_Index1<=source1Index;
                    ARF_Index2<=source2Index;
                    busy<=1;
                end

                SOURCE_UPDATE : begin
            
                    if(ARF_dataOut1[37] == 1'b0)begin  
                        RS_DataIn[70:39]<= ARF_dataOut1[36:5];
                        RS_DataIn[38]<=1;
                    end
                    else begin
                        RS_DataIn[38]<=0;
                        if(RRF_dataOut1[0]=0)begin
                            RS_DataIn[70:39]<= ARF_dataOut1[4:0];
                        end
                        else begin
                            RS_DataIn[70:39]<= RRF_dataOut1[32:1];
                        end
                    end

                    if(ARF_dataOut2[37] == 1'b0)begin  
                        RS_DataIn[37:6]<= ARF_dataOut2[36:5];
                        RS_DataIn[5]<=1;
                    end
                    else begin
                        RS_DataIn[5]<=0;
                        if(RRF_dataOut2[0]=0)begin
                            RS_DataIn[37:6]<= ARF_dataOut2[4:0];
                        end
                        else begin
                            RS_DataIn[37:6]<= RRF_dataOut2[32:1];
                        end
                    end
                    end

                DESTINATION_UPDATE : begin
                    
                        ARF_Index1<=destinationIndex;
                        ARF_dataIn[37] <= 1'b1; 
                        ARF_dataIn[36:5]<= ARF_dataOut1[36:5];
                        ARF_dataIn[4:0] <= freeListReg;
                        ARF_WriteIndex<=destinationIndex;

                        RRF_dataIn<= {1'b1,33'b0};
                        RRF_WriteIndex<=freeListReg;

                        freeListUpdate<=1;

                        RS_DataIn[71]<=RS_BusyWire;
                        RS_DataIn[4:0] <= freeListReg;
                        RS_WriteIndex <= count; // needs adjustment

                    end

                MEMORY_UPDATE : begin
                        freeListUpdate<=0;
                        ARF_WriteEn<=1;
                        RRF_WriteEn<=1;
                        RS_WriteEn<=1;
                        busy<=0;
                end                        
                default: state <= IDLE;
            endcase
        end
    end

    assign ARF_dataOut1 = ARF_RegFile[ARF_Index1];
    assign ARF_dataOut2 = ARF_RegFile[ARF_Index2];

    assign RRF_dataOut1 = RRF_RegFile[ARF_dataOut1[4:0]];
    assign RRF_dataOut2 = RRF_RegFile[ARF_dataOut2[4:0]];

    always @(posedge clk ) begin
        if(rst)begin
            ARF_RegFile <=0;
            RRF_RegFile <=0;
            ReservationStation <=0;
        end
        else begin
            if(ARF_WriteEn)
                ARF_RegFile[ARF_WriteIndex] <= ARF_dataIn;
            if(RRF_WriteEn)
                RRF_RegFile[ARF_WriteIndex] <= RRF_dataIn;
            if(RS_WriteEn)
                ARF_RegFile[RS_WriteIndex] <= RD_dataIn;
        end
    end

endmodule