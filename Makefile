PREFIX ?= /usr/local

.PHONY: install uninstall lint test

install:
	install -m 0755 brutjs.sh $(PREFIX)/bin/brutjs

uninstall:
	rm -f $(PREFIX)/bin/brutjs

lint:
	shellcheck -S warning brutjs.sh installer.sh tests/smoke_test.sh

test:
	bash tests/smoke_test.sh
