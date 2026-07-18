module conv5x5 #(
    parameter DATA_W = 8,
    parameter ACC_W  = 32
)(
    input clk,
    input rst,
    input en,

    // ================= INPUT PIXELS =================
    input [DATA_W-1:0] w0,w1,w2,w3,w4,
    input [DATA_W-1:0] w5,w6,w7,w8,w9,
    input [DATA_W-1:0] w10,w11,w12,w13,w14,
    input [DATA_W-1:0] w15,w16,w17,w18,w19,
    input [DATA_W-1:0] w20,w21,w22,w23,w24,

    // ================= WEIGHTS =================
    input [DATA_W-1:0] k0,k1,k2,k3,k4,
    input [DATA_W-1:0] k5,k6,k7,k8,k9,
    input [DATA_W-1:0] k10,k11,k12,k13,k14,
    input [DATA_W-1:0] k15,k16,k17,k18,k19,
    input [DATA_W-1:0] k20,k21,k22,k23,k24,

    // ================= OUTPUT =================
    output reg [ACC_W-1:0] result
);



// =====================================================
// DSP MULTIPLIERS
// =====================================================

(* use_dsp = "yes" *) wire [15:0] m0  = w0  * k0;
(* use_dsp = "yes" *) wire [15:0] m1  = w1  * k1;
(* use_dsp = "yes" *) wire [15:0] m2  = w2  * k2;
(* use_dsp = "yes" *) wire [15:0] m3  = w3  * k3;
(* use_dsp = "yes" *) wire [15:0] m4  = w4  * k4;

(* use_dsp = "yes" *) wire [15:0] m5  = w5  * k5;
(* use_dsp = "yes" *) wire [15:0] m6  = w6  * k6;
(* use_dsp = "yes" *) wire [15:0] m7  = w7  * k7;
(* use_dsp = "yes" *) wire [15:0] m8  = w8  * k8;
(* use_dsp = "yes" *) wire [15:0] m9  = w9  * k9;

(* use_dsp = "yes" *) wire [15:0] m10 = w10 * k10;
(* use_dsp = "yes" *) wire [15:0] m11 = w11 * k11;
(* use_dsp = "yes" *) wire [15:0] m12 = w12 * k12;
(* use_dsp = "yes" *) wire [15:0] m13 = w13 * k13;
(* use_dsp = "yes" *) wire [15:0] m14 = w14 * k14;

(* use_dsp = "yes" *) wire [15:0] m15 = w15 * k15;
(* use_dsp = "yes" *) wire [15:0] m16 = w16 * k16;
(* use_dsp = "yes" *) wire [15:0] m17 = w17 * k17;
(* use_dsp = "yes" *) wire [15:0] m18 = w18 * k18;
(* use_dsp = "yes" *) wire [15:0] m19 = w19 * k19;

(* use_dsp = "yes" *) wire [15:0] m20 = w20 * k20;
(* use_dsp = "yes" *) wire [15:0] m21 = w21 * k21;
(* use_dsp = "yes" *) wire [15:0] m22 = w22 * k22;
(* use_dsp = "yes" *) wire [15:0] m23 = w23 * k23;
(* use_dsp = "yes" *) wire [15:0] m24 = w24 * k24;



// =====================================================
// PIPELINE STAGE 1
// =====================================================

reg [31:0] s0,s1,s2,s3,s4,s5;
reg [31:0] s6,s7,s8,s9,s10,s11;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        s0<=0; s1<=0; s2<=0; s3<=0; s4<=0; s5<=0;
        s6<=0; s7<=0; s8<=0; s9<=0; s10<=0; s11<=0;
    end
    else if (en) begin
        s0  <= m0  + m1;
        s1  <= m2  + m3;
        s2  <= m4  + m5;
        s3  <= m6  + m7;
        s4  <= m8  + m9;
        s5  <= m10 + m11;

        s6  <= m12 + m13;
        s7  <= m14 + m15;
        s8  <= m16 + m17;
        s9  <= m18 + m19;
        s10 <= m20 + m21;
        s11 <= m22 + m23;
    end
end



// =====================================================
// PIPELINE STAGE 2
// =====================================================

reg [31:0] t0,t1,t2,t3,t4,t5;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        t0<=0; t1<=0; t2<=0;
        t3<=0; t4<=0; t5<=0;
    end
    else if (en) begin
        t0 <= s0 + s1;
        t1 <= s2 + s3;
        t2 <= s4 + s5;

        t3 <= s6 + s7;
        t4 <= s8 + s9;
        t5 <= s10 + s11;
    end
end



// =====================================================
// PIPELINE STAGE 3
// =====================================================

reg [31:0] u0,u1,u2;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        u0<=0; u1<=0; u2<=0;
    end
    else if (en) begin
        u0 <= t0 + t1;
        u1 <= t2 + t3;
        u2 <= t4 + t5;
    end
end



// =====================================================
// PIPELINE STAGE 4
// =====================================================

reg [31:0] v0,v1;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        v0<=0;
        v1<=0;
    end
    else if (en) begin
        v0 <= u0 + u1;
        v1 <= u2 + m24;
    end
end



// =====================================================
// FINAL OUTPUT STAGE
// =====================================================

always @(posedge clk or posedge rst) begin
    if (rst)
        result <= 0;
    else if (en)
        result <= v0 + v1;
end

endmodule