module input_layer(
    input clk,
    input rst,
    input [7:0] pixel_in,

    output [31:0] conv_out,
    output valid_out
);

// Sliding window outputs
wire [7:0] w0,w1,w2,w3,w4;
wire [7:0] w5,w6,w7,w8,w9;
wire [7:0] w10,w11,w12,w13,w14;
wire [7:0] w15,w16,w17,w18,w19;
wire [7:0] w20,w21,w22,w23,w24;

// Sliding window instance
sliding_window_bram_row u_window (
    .clk(clk),
    .pixel_in(pixel_in),
    .w0(w0), .w1(w1), .w2(w2), .w3(w3), .w4(w4),
    .w5(w5), .w6(w6), .w7(w7), .w8(w8), .w9(w9),
    .w10(w10), .w11(w11), .w12(w12), .w13(w13), .w14(w14),
    .w15(w15), .w16(w16), .w17(w17), .w18(w18), .w19(w19),
    .w20(w20), .w21(w21), .w22(w22), .w23(w23), .w24(w24)
);

// Conv layer 1
wire [31:0] conv1_out;

conv5x5 conv1 (
    .clk(clk),
	.rst(rst),
    .w0(w0), .w1(w1), .w2(w2), .w3(w3), .w4(w4),
    .w5(w5), .w6(w6), .w7(w7), .w8(w8), .w9(w9),
    .w10(w10), .w11(w11), .w12(w12), .w13(w13), .w14(w14),
    .w15(w15), .w16(w16), .w17(w17), .w18(w18), .w19(w19),
    .w20(w20), .w21(w21), .w22(w22), .w23(w23), .w24(w24),
    .result(conv1_out)
);

// Conv layer 2 (reuse same window for simplicity)
wire [31:0] conv2_out;

conv5x5 conv2 (
    .clk(clk),
	.rst(rst),
    .w0(w0), .w1(w1), .w2(w2), .w3(w3), .w4(w4),
    .w5(w5), .w6(w6), .w7(w7), .w8(w8), .w9(w9),
    .w10(w10), .w11(w11), .w12(w12), .w13(w13), .w14(w14),
    .w15(w15), .w16(w16), .w17(w17), .w18(w18), .w19(w19),
    .w20(w20), .w21(w21), .w22(w22), .w23(w23), .w24(w24),
    .result(conv2_out)
);

// Output combine
assign conv_out = conv1_out + conv2_out;
assign valid_out = 1'b1;

endmodule