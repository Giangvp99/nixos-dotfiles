-- Load the real entrypoint and capture application bindings without dispatching.
local function check(vars, dir, terminal, files, browser)
	local bindings, done = {}, {}
	local env = {
		os = { getenv = function(key) return vars[key] end },
		package = { path = "" },
		require = function() end,
		hl = {
			dsp = {
				exec_cmd = function(cmd) return cmd end,
				window = { close = function() end },
				global = function() end,
			},
			bind = function(key, action)
				bindings[key] = action
				if key == "SUPER + B" then error(done) end
			end,
		},
	}
	assert(loadfile("dots/hypr/hyprland.lua", "t", env))()
	assert(env.package.path == dir .. "/?.lua;" .. dir .. "/?/init.lua;")
	local ok, reason = pcall(assert(loadfile("dots/hypr/binds.lua", "t", env)))
	assert(not ok and reason == done, tostring(reason))
	assert(bindings["SUPER + SHIFT + Return"] == terminal)
	assert(bindings["SUPER + E"] == files)
	assert(bindings["SUPER + B"] == browser)
end

check({}, "/etc/nixos/dots/hypr", "kitty", "dolphin", "brave")
check({
	HYPR_CONFIG_DIR = "/tmp/custom/hypr",
	HYPR_TERMINAL = "term",
	HYPR_FILE_MANAGER = "files",
	HYPR_BROWSER = "web",
}, "/tmp/custom/hypr", "term", "files", "web")
print("PASS environment defaults and overrides")
