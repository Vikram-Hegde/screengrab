BLOOD ?= blood
PREFIX ?= $(HOME)/.local
DESTDIR ?=
BIN := bin/screengrab
SOURCES := $(wildcard src/*.blood) package.blood blood-lint.json

.PHONY: all build dev deps test check lint install uninstall clean deb dist

all: build

deps:
	@./scripts/setup-libs.sh
	@$(BLOOD) pkg fetch

build: $(BIN)

$(BIN): $(SOURCES) | deps
	$(BLOOD) build -o $(BIN)
	@touch $@

dev: bin/screengrab-dev

bin/screengrab-dev: $(SOURCES) | deps
	$(BLOOD) build --dev -o $@
	@touch $@

test: deps
	$(BLOOD) test

check: deps
	$(BLOOD) check

lint: deps
	$(BLOOD) lint

install: build
	install -Dm755 $(BIN) $(DESTDIR)$(PREFIX)/bin/screengrab
	install -Dm644 packaging/screengrab.desktop $(DESTDIR)$(PREFIX)/share/applications/screengrab.desktop
	install -Dm644 packaging/screengrab.svg $(DESTDIR)$(PREFIX)/share/icons/hicolor/scalable/apps/screengrab.svg

uninstall:
	rm -f $(DESTDIR)$(PREFIX)/bin/screengrab
	rm -f $(DESTDIR)$(PREFIX)/share/applications/screengrab.desktop
	rm -f $(DESTDIR)$(PREFIX)/share/icons/hicolor/scalable/apps/screengrab.svg

deb: build
	@./scripts/package.sh deb

dist: build
	@./scripts/package.sh all

clean:
	rm -rf bin dist
