# DE1-SoC Code-Breaking Game

A two-player SystemVerilog game for the Terasic DE1-SoC. One player sets a four-digit code, and the other has five attempts to guess it. The FPGA handles switch input, button debouncing, game state, LED feedback, and the seven-segment display.

## Run the simulation

Use Verilator 5.x, GNU Make, and a C++ compiler with coroutine support, such as GCC 12 or newer. From the repository root, run:

```sh
make lint
make test
```

The self-checking testbench drives the same top-level ports as the board. It verifies reset, button bounce and hold behavior, switch priority, random code entry, duplicate rejection, backtracking, feedback LEDs, wins, and running out of attempts. It shortens the debounce and blink counters for simulation.

## Play on the board

| Input | Action |
| --- | --- |
| KEY0 | Start from idle, confirm the current digit, or move from feedback to the next guess |
| KEY1 | Move back one digit while entering the code or a guess |
| KEY3 | Reset the game |
| SW0–SW9 | Choose a digit. If multiple switches are on, the highest switch wins. |
| All switches off | Use a pseudo-random digit while setting the code. Guesses require a selected switch. |

Set and guess the digits from left to right without duplicates. During code setup, randomly chosen digits stay masked. After an incorrect guess with attempts remaining, HEX5–HEX2 show the guess and LEDR9–LEDR6 give feedback in digit order. A steady LED marks an exact match, a blinking LED marks a correct digit in another position, and an unlit LED marks a digit absent from the code. LEDR4–LEDR0 show the attempts remaining.

The display shows `4A0b` on a win and `LOSE` once all five attempts are used. Press KEY3 to start over. HEX1 and HEX0 are blank.

### Quartus setup

1. Create a Quartus project for your DE1-SoC revision using the [Terasic board resources](https://www.terasic.com.tw/cgi-bin/page/archive.pl?CategoryNo=17&Language=English&No=870&PartNo=4).
2. Set the top-level entity to `DE1_SoC`. Add the SystemVerilog files in [rtl/files.f](rtl/files.f) order, beginning with the `game_types` package.
3. Use Terasic's pin assignments for `CLOCK_50`, `KEY`, `SW`, `HEX0`–`HEX5`, and `LEDR`. Add [constraints/clock.sdc](constraints/clock.sdc) for the 50 MHz clock, or use the equivalent clock definition in the board project.
4. Compile and program the board. Quartus synthesis and physical board behavior have not been verified for this revision.

## Repository layout

| Path | Purpose |
| --- | --- |
| [rtl/DE1_SoC.sv](rtl/DE1_SoC.sv) | Board I/O, input synchronization, and blink timing |
| [rtl/game_core.sv](rtl/game_core.sv) | Code entry, guesses, duplicate checks, and game state |
| [rtl/display_ctrl.sv](rtl/display_ctrl.sv) | Seven-segment patterns and feedback LEDs |
| [rtl/](rtl/) | Shared types, button debouncer, switch encoder, and random digit generator |
| [sim/game_tb.sv](sim/game_tb.sv) | Self-checking board-level simulation |
| [constraints/](constraints/) | Clock timing constraint |
