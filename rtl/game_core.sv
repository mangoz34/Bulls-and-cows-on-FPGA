module game_core (
    input  logic clk, reset_n,
    input  logic p0_pulse, p1_pulse,
    input  game_types::digit_t sw_val, lfsr_val,
    input  logic sw_valid,
    output game_types::state_t current_state,
    output game_types::code_t target, guess,
    output game_types::digit_t candidate,
    output logic [1:0] active_digit,
    output logic [2:0] chances,
    output logic [3:0] is_random
);
    import game_types::*;

    logic is_duplicate;
    code_t entered_code;

    assign candidate = sw_valid ? sw_val : lfsr_val;
    assign entered_code = (current_state == S_SET) ? target : guess;

    always_comb begin
        is_duplicate = 1'b0;
        for (int i = 0; i < 4; i++) begin
            if ((i > int'(active_digit)) && entered_code[i] == candidate)
                is_duplicate = 1'b1;
        end
    end

    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            current_state <= S_IDLE;
            active_digit <= 2'd3;
            chances <= MAX_CHANCES;
            is_random <= '0;
            target <= '0;
            guess <= '0;
        end else begin
            case (current_state)
                S_IDLE: if (p0_pulse) current_state <= S_SET;
                S_SET: begin
                    if (p0_pulse && !is_duplicate) begin
                        target[active_digit] <= candidate;
                        is_random[active_digit] <= !sw_valid;
                        if (active_digit == 0) begin
                            active_digit <= 2'd3;
                            current_state <= S_GUESS;
                        end else begin
                            active_digit <= active_digit - 1'b1;
                        end
                    end else if (p1_pulse && active_digit != 2'd3) begin
                        active_digit <= active_digit + 1'b1;
                    end
                end
                S_GUESS: begin
                    if (p0_pulse && sw_valid && !is_duplicate) begin
                        guess[active_digit] <= candidate;
                        if (active_digit != 0) begin
                            active_digit <= active_digit - 1'b1;
                        end else if ({guess[3:1], candidate} == target) begin
                            current_state <= S_WIN;
                        end else begin
                            chances <= chances - 1'b1;
                            current_state <= (chances == 3'd1) ? S_LOSE : S_SHOW_RESULT;
                        end
                    end else if (p1_pulse && active_digit != 2'd3) begin
                        active_digit <= active_digit + 1'b1;
                    end
                end
                S_SHOW_RESULT: if (p0_pulse) begin
                    active_digit <= 2'd3;
                    guess <= '0;
                    current_state <= S_GUESS;
                end
                S_WIN, S_LOSE: begin end
                default: current_state <= S_IDLE;
            endcase
        end
    end
endmodule
