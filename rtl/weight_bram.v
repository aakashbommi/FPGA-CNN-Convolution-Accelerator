module weight_bram(
    input clk,
    input en,
    input [4:0] addr,
    output reg [7:0] data,
    output reg valid
);

(* ram_style = "block" *) reg [7:0] mem [0:24];

integer i;

initial begin
    for (i = 0; i < 25; i = i + 1)
        mem[i] = 8'd1;
end

initial begin
    data  = 0;
    valid = 0;
end

always @(posedge clk) begin
    if (en) begin
        data  <= mem[addr];
        valid <= 1'b1;
    end else begin
        valid <= 1'b0;
    end
end

endmodule