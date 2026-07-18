module input_router(
    input clk,
    input [7:0] data_in,
    output [31:0] out
);

assign out = {24'b0, data_in};

endmodule