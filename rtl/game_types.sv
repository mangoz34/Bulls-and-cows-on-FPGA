package game_types;
    typedef enum logic [2:0] {
        S_IDLE, S_SET, S_GUESS, S_SHOW_RESULT, S_WIN, S_LOSE
    } state_t;

    typedef logic [3:0] digit_t;
    typedef logic [3:0][3:0] code_t;
    localparam logic [2:0] MAX_CHANCES = 3'd5;
endpackage
