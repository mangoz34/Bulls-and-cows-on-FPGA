module game_tb;
    import game_types::*;

    logic clk = 1'b0;
    logic [3:0] keys = 4'b0111;
    logic [9:0] switches = '0;
    logic [6:0] hex5, hex4, hex3, hex2, hex1, hex0;
    logic [9:0] leds;

    DE1_SoC #(.DEBOUNCE_CYCLES(4), .BLINK_HALF_PERIOD_CYCLES(20)) dut (
        .CLOCK_50(clk), .KEY(keys), .SW(switches),
        .HEX5(hex5), .HEX4(hex4), .HEX3(hex3), .HEX2(hex2),
        .HEX1(hex1), .HEX0(hex0), .LEDR(leds)
    );

    always #10 clk <= ~clk;

    initial begin
        #100_000;
        $fatal(1, "simulation timed out");
    end

    task automatic tick(input int cycles);
        repeat (cycles) @(negedge clk);
    endtask

    task automatic check(input logic condition, input string message);
        if (condition !== 1'b1) $fatal(1, "%s", message);
    endtask

    task automatic reset_board;
        keys = 4'b0111;
        switches = '0;
        tick(6);
        keys = '1;
        tick(8);
        check(dut.current_state == S_IDLE && dut.chances == 5, "reset must restore idle and five guesses");
        check({hex5, hex4, hex3, hex2} == {7'h79, 7'h08, 7'h24, 7'h03}, "idle must display 1A2b");
        check(hex0 == 7'h7f && hex1 == 7'h7f, "unused displays must be blank");
        check(!leds[5], "unused LED5 must be off");
    endtask

    task automatic push_key(input logic [1:0] key);
        keys[key] = 1'b0;
        tick(12);
        keys[key] = 1'b1;
        tick(8);
    endtask

    task automatic enter_digit(input digit_t digit);
        switches = 10'b1 << digit;
        tick(3);
        push_key(0);
    endtask

    task automatic enter_code(input code_t digits);
        for (int i = 3; i >= 0; i--) enter_digit(digits[i]);
    endtask

    initial begin
        reset_board();

        // A short low pulse must not start a game.
        keys[0] = 1'b0;
        tick(2);
        keys[0] = 1'b1;
        tick(10);
        check(dut.current_state == S_IDLE, "button bounce started the game");

        // A held key must start only once, without confirming a digit.
        keys[0] = 1'b0;
        tick(24);
        check(dut.current_state == S_SET && dut.active_digit == 3, "held confirm repeated");
        keys[0] = 1'b1;
        tick(8);
        push_key(0);
        check(dut.target[3] <= 9 && dut.is_random[3], "no switches must select a random decimal digit");
        check(hex5 == 7'h77, "random target digit must stay masked");
        $display("PASS: debounce, held key, and random target entry");

        reset_board();
        push_key(0);
        switches = 10'b0000000011; // SW1 wins over SW0
        tick(3);
        push_key(0);
        check(dut.target[3] == 1 && dut.active_digit == 2, "highest switch did not select digit one");
        enter_digit(1);
        check(dut.active_digit == 2, "duplicate target digit was accepted");
        push_key(1);
        check(dut.active_digit == 3, "back did not return to the previous target digit");
        enter_code(16'h1234);
        check(dut.current_state == S_GUESS && dut.target == 16'h1234, "manual target stored incorrectly");

        switches = '0;
        tick(3);
        push_key(0);
        check(dut.active_digit == 3, "guess accepted without a selected switch");
        enter_digit(1);
        enter_digit(1);
        check(dut.active_digit == 2, "duplicate guess digit was accepted");
        push_key(1);
        check(dut.active_digit == 3, "back did not return to the previous guess digit");

        enter_code(16'h1325);
        check(dut.current_state == S_SHOW_RESULT && dut.chances == 4, "failed guess did not consume one attempt");
        check(leds[4:0] == 5'b01111, "result attempt LEDs are incorrect");
        wait (!dut.blink_on);
        tick(1);
        check(leds[9:6] == 4'b1000, "only exact position should stay lit");
        wait (dut.blink_on);
        tick(1);
        check(leds[9:6] == 4'b1110, "misplaced digits should blink and absent digit should stay dark");
        push_key(0);
        enter_code(16'h1234);
        check(dut.current_state == S_WIN && dut.chances == 4, "matching guess did not win");
        check({hex5, hex4, hex3, hex2} == {7'h19, 7'h08, 7'h40, 7'h03}, "win must display 4A0b");
        $display("PASS: switch priority, backtracking, duplicate rejection, feedback, and win");

        reset_board();
        push_key(0);
        enter_code(16'h1234);
        for (logic [2:0] remaining = 3'd4; remaining != 3'd0; remaining--) begin
            enter_code(16'h5678);
            check(dut.current_state == S_SHOW_RESULT && dut.chances == remaining, "incorrect retry count");
            push_key(0);
        end
        enter_code(16'h5678);
        check(dut.current_state == S_LOSE && dut.chances == 0, "fifth incorrect guess did not lose");
        check({hex5, hex4, hex3, hex2} == {7'h47, 7'h40, 7'h12, 7'h06}, "loss must display LOSE");
        push_key(0);
        check(dut.current_state == S_LOSE, "terminal state should wait for reset");
        reset_board();
        $display("PASS: five guesses, loss display, and reset");
        $finish;
    end
endmodule
