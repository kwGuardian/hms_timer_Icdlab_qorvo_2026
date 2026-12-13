module reset_sync (
    input  wire clk,
    input  wire rst_n_in,

    output wire rst_n_out
);
    reg rst_ff_1;
    reg rst_ff_2;

    always @(posedge clk or negedge rst_n_in) begin
        if (!rst_n_in) begin
            rst_ff_1 <= 1'b0;
            rst_ff_2 <= 1'b0;
        end else begin
            rst_ff_1 <= 1'b1;
            rst_ff_2 <= rst_ff_1;
        end
    end

    assign rst_n_out = rst_ff_2;
endmodule
