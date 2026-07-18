// ============================================================================
// basys3_top.v — Board wrapper for CNN Accelerator on Basys 3
//
// Maps physical board I/O to cnn_top ports:
//   clk         ← W5  (100 MHz oscillator)
//   btnC        ← U18 (Center button = Reset)
//   sw[7:0]     ← V17..W13 (Switches = pixel input)
//   led[15:0]   → U16..L1 (LEDs = CNN output display)
//
// LED assignment:
//   led[0]      = valid_out (CNN producing valid output)
//   led[15:1]   = out[14:0] (lower 15 bits of CNN result)
// ============================================================================
module basys3_top(
    input         clk,        // 100 MHz board clock (W5)
    input         btnC,       // Center button → Reset
    input  [7:0]  sw,         // Switches → pixel_in
    output [15:0] led         // LEDs → CNN output
);

    // Reset synchronizer (async assert, sync release)
    reg rst_ff1, rst;
    always @(posedge clk or posedge btnC) begin
        if (btnC) begin
            rst_ff1 <= 1'b1;
            rst     <= 1'b1;
        end else begin
            rst_ff1 <= 1'b0;
            rst     <= rst_ff1;
        end
    end

    // CNN core instance
    wire [31:0] cnn_out;
    wire        valid;

    cnn_top u_cnn (
        .clk      (clk),
        .rst      (rst),
        .pixel_in (sw),
        .out      (cnn_out),
        .valid_out(valid)
    );

    // LED output mapping
    assign led[0]    = valid;           // Valid indicator
    assign led[15:1] = cnn_out[14:0];   // Lower 15 bits of result

endmodule
