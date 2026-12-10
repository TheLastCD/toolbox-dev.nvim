test:
	nvim --headless -u tests/minimal_init.lua -c "luafile tests/toolbox_compile_spec.lua" -c "qa!"

.PHONY: test
