module cnn_top(
    input clk,
    input rst,
    input [7:0] pixel_in,
    output [31:0] out,
    output valid_out
);

// ================= Input Layer =================
wire conv_valid;

input_layer u_input (
    .clk(clk),
    .rst(rst),
    .pixel_in(pixel_in),
    .conv_out(),            // not used further
    .valid_out(conv_valid)
);

// ================= WEIGHT BRAM =================
wire [7:0] weight_data;
wire weight_valid;

reg [4:0] weight_addr;
reg [7:0] weights [0:24];
reg weights_ready;

weight_bram u_wb (
    .clk(clk),
    .en(1'b1),
    .addr(weight_addr),
    .data(weight_data),
    .valid(weight_valid)
);

// Load weights safely
always @(posedge clk or posedge rst) begin
    if (rst) begin
        weight_addr   <= 0;
        weights_ready <= 0;
    end
    else if (!weights_ready && weight_valid) begin
        weights[weight_addr] <= weight_data;
        weight_addr <= weight_addr + 1;

        if (weight_addr == 5'd24)
            weights_ready <= 1;
    end
end

// ================= ENABLE CONTROL =================
wire enable_pipeline = conv_valid && weights_ready;

// ================= SLIDING WINDOW =================
wire [7:0] w0,w1,w2,w3,w4;
wire [7:0] w5,w6,w7,w8,w9;
wire [7:0] w10,w11,w12,w13,w14;
wire [7:0] w15,w16,w17,w18,w19;
wire [7:0] w20,w21,w22,w23,w24;

sliding_window_bram_row u_sw (
    .clk(clk),
    .en(enable_pipeline),
    .pixel_in(pixel_in),

    .w0(w0),.w1(w1),.w2(w2),.w3(w3),.w4(w4),
    .w5(w5),.w6(w6),.w7(w7),.w8(w8),.w9(w9),
    .w10(w10),.w11(w11),.w12(w12),.w13(w13),.w14(w14),
    .w15(w15),.w16(w16),.w17(w17),.w18(w18),.w19(w19),
    .w20(w20),.w21(w21),.w22(w22),.w23(w23),.w24(w24)
);

// ================= CONVOLUTION (DSP READY) =================
wire [31:0] conv_out;

conv5x5 conv_inst (
    .clk(clk),
    .rst(rst),
    .en(enable_pipeline),

    .w0(w0), .w1(w1), .w2(w2), .w3(w3), .w4(w4),
    .w5(w5), .w6(w6), .w7(w7), .w8(w8), .w9(w9),
    .w10(w10), .w11(w11), .w12(w12), .w13(w13), .w14(w14),
    .w15(w15), .w16(w16), .w17(w17), .w18(w18), .w19(w19),
    .w20(w20), .w21(w21), .w22(w22), .w23(w23), .w24(w24),

    .k0(weights[0]), .k1(weights[1]), .k2(weights[2]), .k3(weights[3]), .k4(weights[4]),
    .k5(weights[5]), .k6(weights[6]), .k7(weights[7]), .k8(weights[8]), .k9(weights[9]),
    .k10(weights[10]), .k11(weights[11]), .k12(weights[12]), .k13(weights[13]), .k14(weights[14]),
    .k15(weights[15]), .k16(weights[16]), .k17(weights[17]), .k18(weights[18]), .k19(weights[19]),
    .k20(weights[20]), .k21(weights[21]), .k22(weights[22]), .k23(weights[23]), .k24(weights[24]),

    .result(conv_out)
);

// ================= RELU =================
wire [31:0] relu_out;

relu u_relu (
    .in(conv_out),
    .out(relu_out)
);

// ================= POOLING =================
wire [31:0] pool_out;
wire pool_valid;

max_pool u_pool (
    .clk(clk),
    .rst(rst),
    .in_pixel(relu_out),
    .valid_in(conv_valid),
    .max_out(pool_out),
    .valid_out(pool_valid)
);

// ================= OUTPUT =================
assign out = pool_out;
assign valid_out = pool_valid;

endmodule