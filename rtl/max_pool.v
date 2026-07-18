module max_pool(
    input clk,
    input rst,
    input [31:0] in_pixel,
    input valid_in,

    output reg [31:0] max_out,
    output reg valid_out
);

// Simple 2-sample max pooling (streaming)

reg [31:0] buffer;
reg toggle;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        buffer <= 0;
        max_out <= 0;
        toggle <= 0;
        valid_out <= 0;
    end else begin
        if (valid_in) begin
            if (toggle == 0) begin
                buffer <= in_pixel;
                valid_out <= 0;
                toggle <= 1;
            end else begin
                // compare and output max
                if (in_pixel > buffer)
                    max_out <= in_pixel;
                else
                    max_out <= buffer;

                valid_out <= 1;
                toggle <= 0;
            end
        end else begin
            valid_out <= 0;
        end
    end
end

endmodule