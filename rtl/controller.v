module controller(
    input clk, rst, start,
    output reg en_conv1, en_conv2,
    output reg done
);
    reg [1:0] state;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= 0;
            en_conv1 <= 0;
            en_conv2 <= 0;
            done <= 0;
        end else begin
            case(state)
                0: if (start) begin
                        en_conv1 <= 1;
                        state <= 1;
                   end
                1: begin
                        en_conv1 <= 0;
                        en_conv2 <= 1;
                        state <= 2;
                   end
                2: begin
                        en_conv2 <= 0;
                        done <= 1;
                        state <= 0;
                   end
            endcase
        end
    end
endmodule