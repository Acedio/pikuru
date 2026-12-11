BUILD=build
ASSETS=assets
SPRITES=assets/sprites
SNESFORTH=LUA_PATH=forth/?.lua forth/snes-forth.lua -i forth/include

all: $(BUILD)/game.smc $(BUILD)/game.mlb

build:
	mkdir -p build

$(BUILD)/%.smc $(BUILD)/%.labels $(BUILD)/%.dbg: $(BUILD)/%.o $(BUILD)/init.o forth/lorom128.cfg $(BUILD)/tad-audio.o $(BUILD)/audio.o | build
# audio.o should come first to ensure that it gets precedence in its bank.
	ld65 -m link.mapfile -C forth/lorom128.cfg -Ln $(BUILD)/$*.labels --dbgfile $(BUILD)/$*.dbg -o $(BUILD)/$*.smc $(BUILD)/audio.o $(BUILD)/$*.o $(BUILD)/init.o $(BUILD)/tad-audio.o

$(BUILD)/tad-audio.o: tad-audio.s | build
	ca65 $< -g -o $@ -DLOROM

$(BUILD)/audio.o: $(BUILD)/audio.s | build
	ca65 $< -g -o $@ -DLOROM

$(BUILD)/%.o: $(BUILD)/%.out.s $(BUILD)/preamble.inc | build
	ca65 $< -g -o $@

# TODO: I feel like this should be handled entirely within the forth/Makefile.
$(BUILD)/init.o: forth/init.s $(BUILD)/preamble.inc | build
	ca65 $< -g -o $@

# A list of labels for use with Mesen.
$(BUILD)/%.mlb: $(BUILD)/%.labels | build
	< $< awk 'BEGIN {IFS=" "} {printf("SnesPrgRom:%x:%s\n", strtonum("0x" $$2) - 0x8000, substr($$3,2));}' > $@

.PRECIOUS: $(BUILD)/%.out.s
$(BUILD)/%.out.s: %.fth | build
	$(SNESFORTH) $< $@

$(BUILD)/%.out.s: tests/%.fth tests/test-util.fth tests/snes-test-util.fth cgram.fth oam.fth vram.fth | build 
	$(SNESFORTH) $< $@

ISOMAPS=level1 level2 level3
ISOMAPS_FTH=$(foreach name,$(ISOMAPS),$(BUILD)/$(name).map.fth)
4BMAPS=title tiled-bg
4BMAPS_FTH=$(foreach name,$(4BMAPS),$(BUILD)/$(name).map.fth)
4BSPRITES=sprites
4BSPRITES_FTH=$(foreach name,$(4BSPRITES),$(BUILD)/$(name).spr.fth)

$(BUILD)/game.out.s: joypad.fth sin-lut.fth oam.fth vram.fth cgram.fth wram.fth $(ISOMAPS_FTH) $(4BMAPS_FTH) $(4BSPRITES_FTH) font.fth audio.fth scrolling-bg.fth timer.fth steps.fth text-overlay.fth stage.fth title.fth end.fth map.fth math.fth times.fth

# TODO: Currently unused, the game itself doesn't have any tests.
tests: $(BUILD)/tests.smc $(BUILD)/tests.mlb

$(ASSETS)/audio.terrificaudio: $(ASSETS)/song.mml $(ASSETS)/FM_Harp.brr $(ASSETS)/sound_effects.txt

$(BUILD)/audio.s $(BUILD)/audio.bin: $(ASSETS)/audio.terrificaudio | build
	tad-compiler ca65-export $< --output-asm $(BUILD)/audio.s --output-bin $(BUILD)/audio.bin --segment BANK5 --lorom

$(BUILD)/audio.inc: $(ASSETS)/audio.terrificaudio | build
	tad-compiler ca65-enums $< --output $@

audio.fth: $(BUILD)/tad-audio.inc $(BUILD)/audio.inc

JUSTCOPY=tad-audio.inc forth/preamble.inc
$(foreach file,$(JUSTCOPY),$(BUILD)/$(file)): $(JUSTCOPY)
	cp $(JUSTCOPY) $(BUILD)

$(BUILD)/%.map.pal.out $(BUILD)/%.map.tiles.out $(BUILD)/%.map.map.out $(BUILD)/%.map.heightmap.out $(BUILD)/%.map.metadata.out: tiler.lua %.csv | build
	./tiler.lua $*.csv $(BUILD)/$*

$(BUILD)/%.map.fth: %.bank $(BUILD)/%.map.pal.out $(BUILD)/%.map.tiles.out $(BUILD)/%.map.map.out $(BUILD)/%.map.heightmap.out $(BUILD)/%.map.metadata.out | build
	NAME=$(shell echo '$*' | tr '[:lower:]' '[:upper:]'); \
	./bin-to-forth.lua "$$NAME-MAP" $(BUILD)/$*.map.map.out $$(cat $*.bank) > $@; \
	./bin-to-forth.lua "$$NAME-TILES" $(BUILD)/$*.map.tiles.out $$(cat $*.bank) >> $@; \
	./bin-to-forth.lua "$$NAME-PAL" $(BUILD)/$*.map.pal.out $$(cat $*.bank) >> $@; \
	./bin-to-forth.lua "$$NAME-HEIGHTMAP" $(BUILD)/$*.map.heightmap.out $$(cat $*.bank) >> $@; \
	./bin-to-forth.lua "$$NAME-METADATA" $(BUILD)/$*.map.metadata.out $$(cat $*.bank) >> $@

$(BUILD)/%.spr.pal.out $(BUILD)/%.spr.tiles.out: $(SPRITES)/%.png | build
	superfamiconv -i $^ -p $(BUILD)/$*.spr.pal.out -t $(BUILD)/$*.spr.tiles.out -S -B 4

$(BUILD)/%.spr.fth: $(BUILD)/%.spr.pal.out $(BUILD)/%.spr.tiles.out | build
	NAME=$(shell echo '$*' | tr '[:lower:]' '[:upper:]'); \
	./bin-to-forth.lua "$$NAME-TILES" $(BUILD)/$*.spr.tiles.out BANK2_UNSIZED > $@; \
	./bin-to-forth.lua "$$NAME-PAL" $(BUILD)/$*.spr.pal.out BANK2_UNSIZED >> $@

$(BUILD)/%.spr2b.pal.out $(BUILD)/%.spr2b.tiles.out: $(SPRITES)/%.png | build
	superfamiconv -i $^ -p $(BUILD)/$*.spr2b.pal.out -t $(BUILD)/$*.spr2b.tiles.out -S -B 2

$(BUILD)/%.spr2b.fth: $(BUILD)/%.spr2b.pal.out $(BUILD)/%.spr2b.tiles.out | build
	NAME=$(shell echo '$*' | tr '[:lower:]' '[:upper:]'); \
	./bin-to-forth.lua "$$NAME-TILES" $(BUILD)/$*.spr2b.tiles.out BANK1_UNSIZED > $@; \
	./bin-to-forth.lua "$$NAME-PAL" $(BUILD)/$*.spr2b.pal.out BANK1_UNSIZED >> $@

$(BUILD)/%.map.pal.out $(BUILD)/%.map.tiles.out $(BUILD)/%.map.map.out: $(ASSETS)/maps/%.png $(ASSETS)/maps/%.pal | build
	superfamiconv -i $^ -p $(BUILD)/$*.map.pal.out -t $(BUILD)/$*.map.tiles.out -m $(BUILD)/$*.map.map.out -B 4 -P $$(cat $(ASSETS)/maps/$*.pal)

$(BUILD)/%.map.fth: $(BUILD)/%.map.pal.out $(BUILD)/%.map.tiles.out $(BUILD)/%.map.map.out | build
	NAME=$(shell echo '$*' | tr '[:lower:]' '[:upper:]'); \
	./bin-to-forth.lua "$$NAME-MAP" $(BUILD)/$*.map.map.out BANK4_UNSIZED > $@; \
	./bin-to-forth.lua "$$NAME-TILES" $(BUILD)/$*.map.tiles.out BANK4_UNSIZED >> $@; \
	./bin-to-forth.lua "$$NAME-PAL" $(BUILD)/$*.map.pal.out BANK4_UNSIZED >> $@

$(BUILD)/%.map.csv: $(ASSETS)/%.tmx | build
	xvfb-run -a tiled --export-map csv $< $@

clean:
	$(RM) dataspace.dump link.mapfile
	$(RM) -r $(BUILD)
