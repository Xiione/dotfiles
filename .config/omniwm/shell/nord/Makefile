.PHONY: keepassxc

provider := widgets/keepassxc/keepassxc-provider
source := widgets/keepassxc/provider.swift
build_dir := .build/keepassxc

keepassxc: $(provider)

$(provider): $(source) Makefile
	mkdir -p "$(build_dir)"
	set -e; \
	output="$(build_dir)/keepassxc-provider.$$$$"; \
	/usr/bin/xcrun --toolchain XcodeDefault swiftc -O -warnings-as-errors \
		-module-cache-path "$(build_dir)/module-cache" "$(source)" -o "$$output"; \
	mv -f "$$output" "$@"
