module load_bram #(
    parameter IMAGE_WIDTH  = 28,
    parameter IMAGE_HEIGHT = 28,
    parameter DATA_WIDTH   = 32
)(
    input wire clk,
    input wire reset,
    input wire image_load_enable,
    input wire [DATA_WIDTH-1:0] pixel_data_in,
    input wire pixel_data_valid,
    output reg done
);
(* ram_style = "block" *) reg [IMAGE_WIDTH*DATA_WIDTH-1:0] bram_mem [0:IMAGE_HEIGHT-1];
reg [IMAGE_WIDTH*DATA_WIDTH-1:0] bram_mem [0:IMAGE_HEIGHT-1];

reg [1:0] load_state;
reg [4:0] write_addr;
reg [4:0] column_addr;
reg [IMAGE_WIDTH*DATA_WIDTH-1:0] shift_reg;

localparam IDLE = 2'b00;
localparam LOADING = 2'b01;
localparam LOAD_DONE = 2'b10;

always @(posedge clk or posedge reset) begin
    if (reset) begin
        load_state <= IDLE;
        write_addr <= 0;
        column_addr <= 0;
        done <= 0;
        shift_reg <= 0;
    end else begin
        case (load_state)
            IDLE: begin
                if (image_load_enable) begin
                    load_state <= LOADING;
                end
            end

            LOADING: begin
                if (pixel_data_valid) begin
                    shift_reg <= {shift_reg[IMAGE_WIDTH*DATA_WIDTH-DATA_WIDTH-1:0], pixel_data_in};

                    if (column_addr == IMAGE_WIDTH-1) begin
                        bram_mem[write_addr] <= shift_reg;
                        write_addr <= write_addr + 1;
                        column_addr <= 0;

                        if (write_addr == IMAGE_HEIGHT-1)
                            load_state <= LOAD_DONE;
                    end else begin
                        column_addr <= column_addr + 1;
                    end
                end
            end

            LOAD_DONE: begin
                done <= 1;
            end
        endcase
    end
end

endmodule