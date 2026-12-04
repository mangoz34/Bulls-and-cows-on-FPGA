module display_ctrl (
    input game_types::state_t state,
    input logic blink_on,
    input game_types::code_t target, guess,
    input game_types::digit_t candidate,
    input logic [1:0] active_digit,
    input logic sw_valid,
    input logic [2:0] chances,
    input logic [3:0] is_random,
    output logic [6:0] HEX5, HEX4, HEX3, HEX2,
    output logic [9:0] LEDR
);
    import game_types::*;

    localparam digit_t C_UNSET = 4'hC, C_BLANK = 4'hF;
    code_t characters;
    code_t entered_code;

    assign entered_code = (state == S_SET) ? target : guess;

    always_comb begin
        characters = {4{C_BLANK}};
        LEDR = '0;

        case (state)
            S_IDLE: begin
                characters = 16'h1A2B;
                LEDR = {10{blink_on}};
            end
            S_SET, S_GUESS: begin
                for (int i = 0; i < 4; i++) begin
                    if (i > int'(active_digit))
                        characters[i] = (state == S_SET && is_random[i]) ? C_UNSET : entered_code[i];
                    else if (i == int'(active_digit))
                        characters[i] = blink_on ? (sw_valid ? candidate : C_UNSET) : C_BLANK;
                    else
                        characters[i] = C_UNSET;
                end
            end
            S_SHOW_RESULT: begin
                characters = guess;
                for (int i = 0; i < 4; i++) begin
                    for (int j = 0; j < 4; j++) begin
                        if (guess[i] == target[j])
                            LEDR[6+i] = (i == j) ? 1'b1 : blink_on;
                    end
                end
            end
            S_WIN: begin
                characters = 16'h4A0B;
                LEDR = {10{blink_on}};
            end
            S_LOSE: begin
                characters = 16'hD05E; // Seven-segment rendering of LOSE
                LEDR = {10{blink_on}};
            end
            default: begin end
        endcase

        if (state == S_GUESS || state == S_SHOW_RESULT) begin
            for (int i = 0; i < int'(MAX_CHANCES); i++) begin
                if (i + 1 < int'(chances))
                    LEDR[i] = 1'b1;
                else if (i + 1 == int'(chances))
                    LEDR[i] = (state == S_SHOW_RESULT) || blink_on;
            end
        end
    end

    hex_decoder h5 (.hex_in(characters[3]), .hex_out(HEX5));
    hex_decoder h4 (.hex_in(characters[2]), .hex_out(HEX4));
    hex_decoder h3 (.hex_in(characters[1]), .hex_out(HEX3));
    hex_decoder h2 (.hex_in(characters[0]), .hex_out(HEX2));
endmodule
