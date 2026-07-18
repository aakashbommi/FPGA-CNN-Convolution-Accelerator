module relu #(parameter DATA_WIDTH = 32)(
    input signed [DATA_WIDTH-1:0] in,
    output reg signed [DATA_WIDTH-1:0] out
);

always @(*) begin
    if (in > 0)
        out = in;
    else
        out = {DATA_WIDTH{1'b0}};  // force full 32-bit zero
end

endmodule