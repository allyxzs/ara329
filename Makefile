# ARA 329 — Teoria dos Jogos (Nim 2.2.4)
NIM ?= $(HOME)/nim-2.2.4/bin/nim

.PHONY: build test clean run demo

build:
	$(NIM) c -d:release --out:nim-out/ara329 src/main.nim

test:
	$(NIM) c -r tests/test_ara329.nim

clean:
	rm -rf nim-out nimcache

run: build
	./nim-out/ara329

demo: build
	./nim-out/ara329 demo
