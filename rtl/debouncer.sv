module debouncer #(
    parameter int unsigned STABLE_CYCLES = 500_000
) (
    input  logic clk, reset_n, key_in,
    output logic key_pulse
);
    localparam int COUNT_BITS = (STABLE_CYCLES > 1) ? $clog2(STABLE_CYCLES) : 1;
    localparam logic [COUNT_BITS-1:0] LAST_COUNT = COUNT_BITS'(STABLE_CYCLES - 1);

    logic [1:0] key_sync;
    logic stable_key;
    logic [COUNT_BITS-1:0] count;

    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            key_sync <= 2'b11;
            stable_key <= 1'b1;
            count <= '0;
            key_pulse <= 1'b0;
        end else begin
            key_sync <= {key_sync[0], key_in};
            key_pulse <= 1'b0;

            // Require a stable release as well as a stable press before firing again.
            if (key_sync[1] == stable_key) begin
                count <= '0;
            end else if (count == LAST_COUNT) begin
                stable_key <= key_sync[1];
                count <= '0;
                key_pulse <= !key_sync[1];
            end else begin
                count <= count + 1'b1;
            end
        end
    end
endmodule
