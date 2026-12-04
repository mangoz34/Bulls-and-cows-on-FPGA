VERILATOR ?= verilator
BUILD_DIR := build/sim
RTL := $(shell cat rtl/files.f)
SIM := $(BUILD_DIR)/Vgame_tb

.PHONY: all lint test clean
all: lint test

lint:
	$(VERILATOR) --lint-only -Wall --top-module DE1_SoC -f rtl/files.f

test: $(SIM)
	./$(SIM)

$(SIM): rtl/files.f $(RTL) sim/game_tb.sv Makefile
	mkdir -p $(BUILD_DIR)
	$(VERILATOR) --binary --timing --timescale 1ns/1ps -Wall --top-module game_tb \
		--Mdir $(BUILD_DIR) -f rtl/files.f sim/game_tb.sv

clean:
	rm -rf $(BUILD_DIR)
