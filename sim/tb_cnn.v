module tb_cnn;

reg clk;
reg rst;
reg [7:0] pixel_in;

wire [31:0] out;
wire valid_out;

// ================= CLOCK =================
always #5 clk = ~clk;

// ================= DUT =================
cnn_top uut (
    .clk(clk),
    .rst(rst),
    .pixel_in(pixel_in),
    .out(out),
    .valid_out(valid_out)
);

// ================= STIMULUS =================
integer i;

initial begin

    // Initialize
    clk = 0;
    rst = 1;
    pixel_in = 0;

    // Hold reset
    #20;
    rst = 0;

    // Wait for BRAM weights to load
    #200;

    // Feed increasing pixel pattern
    for(i = 0; i < 200; i = i + 1) begin
        pixel_in = i[7:0];
        #10;
    end

    // Hold final value for some cycles
    #200;

    $finish;
end

endmodule