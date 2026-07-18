module sliding_window_bram_row(
    input clk,
    input en,
    input [7:0] pixel_in,

    output reg [7:0] w0,w1,w2,w3,w4,
    output reg [7:0] w5,w6,w7,w8,w9,
    output reg [7:0] w10,w11,w12,w13,w14,
    output reg [7:0] w15,w16,w17,w18,w19,
    output reg [7:0] w20,w21,w22,w23,w24
);

reg [7:0] window [0:24];
integer i;

always @(posedge clk) begin
    if (en) begin
        for (i = 24; i > 0; i = i - 1)
            window[i] <= window[i-1];

        window[0] <= pixel_in;

        {w0,w1,w2,w3,w4,
         w5,w6,w7,w8,w9,
         w10,w11,w12,w13,w14,
         w15,w16,w17,w18,w19,
         w20,w21,w22,w23,w24} <= {
         window[0],window[1],window[2],window[3],window[4],
         window[5],window[6],window[7],window[8],window[9],
         window[10],window[11],window[12],window[13],window[14],
         window[15],window[16],window[17],window[18],window[19],
         window[20],window[21],window[22],window[23],window[24]
        };
    end
end

endmodule