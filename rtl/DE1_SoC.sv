module DE1_SoC #(
    parameter int unsigned DEBOUNCE_CYCLES = 500_000,
    parameter int unsigned BLINK_HALF_PERIOD_CYCLES = 25_000_000
) (
    input logic CLOCK_50,
    input logic [3:0] KEY,
    input logic [9:0] SW,
    output logic [6:0] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0,
    output logic [9:0] LEDR
);
    import game_types::*;

    localparam int BLINK_BITS = (BLINK_HALF_PERIOD_CYCLES > 1)
        ? $clog2(BLINK_HALF_PERIOD_CYCLES) : 1;
    localparam logic [BLINK_BITS-1:0] LAST_BLINK_COUNT =
        BLINK_BITS'(BLINK_HALF_PERIOD_CYCLES - 1);

    logic [1:0] reset_sync;
    logic reset_n;
    logic [9:0] sw_meta, sw_sync;
    logic p0_pulse, p1_pulse, sw_valid, blink_on;
    logic [BLINK_BITS-1:0] blink_count;

    state_t current_state;
    code_t target, guess;
    digit_t sw_val, lfsr_val, candidate;
    logic [1:0] active_digit;
    logic [2:0] chances;
    logic [3:0] is_random;

    // Assert reset immediately and release it on a clock edge.
    always_ff @(posedge CLOCK_50 or negedge KEY[3]) begin
        if (!KEY[3]) reset_sync <= '0;
        else reset_sync <= {reset_sync[0], 1'b1};
    end
    assign reset_n = reset_sync[1];

    always_ff @(posedge CLOCK_50 or negedge reset_n) begin
        if (!reset_n) begin
            sw_meta <= '0;
            sw_sync <= '0;
            blink_count <= '0;
            blink_on <= 1'b0;
        end else begin
            sw_meta <= SW;
            sw_sync <= sw_meta;
            if (blink_count == LAST_BLINK_COUNT) begin
                blink_count <= '0;
                blink_on <= ~blink_on;
            end else begin
                blink_count <= blink_count + 1'b1;
            end
        end
    end

    // Preserve the board connector even though the game does not use KEY[2].
    wire unused_key = KEY[2];
    assign HEX1 = 7'b1111111;
    assign HEX0 = 7'b1111111;

    debouncer #(.STABLE_CYCLES(DEBOUNCE_CYCLES)) confirm_key (
        .clk(CLOCK_50), .reset_n(reset_n), .key_in(KEY[0]), .key_pulse(p0_pulse)
    );
    debouncer #(.STABLE_CYCLES(DEBOUNCE_CYCLES)) back_key (
        .clk(CLOCK_50), .reset_n(reset_n), .key_in(KEY[1]), .key_pulse(p1_pulse)
    );
    priority_encoder encoder (.sw(sw_sync), .hex_val(sw_val), .valid(sw_valid));
    lfsr_generator random_digits (.clk(CLOCK_50), .reset_n(reset_n), .rand_digit(lfsr_val));

    game_core core (
        .clk(CLOCK_50), .reset_n(reset_n), .p0_pulse(p0_pulse), .p1_pulse(p1_pulse),
        .sw_val(sw_val), .sw_valid(sw_valid), .lfsr_val(lfsr_val),
        .current_state(current_state), .target(target), .guess(guess),
        .candidate(candidate), .active_digit(active_digit), .chances(chances), .is_random(is_random)
    );

    display_ctrl display (
        .state(current_state), .blink_on(blink_on), .target(target), .guess(guess),
        .candidate(candidate), .active_digit(active_digit), .sw_valid(sw_valid),
        .chances(chances), .is_random(is_random),
        .HEX5(HEX5), .HEX4(HEX4), .HEX3(HEX3), .HEX2(HEX2), .LEDR(LEDR)
    );
endmodule
