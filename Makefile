NASM ?= nasm
.PHONY: all selftest clean
all: build/pong.com
build:
	mkdir -p build
build/pong.com: src/pong.asm | build
	$(NASM) -f bin -w+all -Werror -w-reloc-abs-word -o $@ $<
build/selftest.com: src/pong.asm tests/selftest.inc | build
	$(NASM) -DSELF_TEST=1 -f bin -w+all -Werror -w-reloc-abs-word -o $@ $<
selftest: build/selftest.com
clean:
	rm -f build/pong.com build/selftest.com build/RESULT.TXT
