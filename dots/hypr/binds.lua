local mainMod = "SUPER" -- Sets "Windows" key as main modifier
local returnKey = "Return"

local terminal = os.getenv("HYPR_TERMINAL") or "kitty"
local fileManager = os.getenv("HYPR_FILE_MANAGER") or "dolphin"
local browser = os.getenv("HYPR_BROWSER") or "brave"

-- Example binds, see https://wiki.hypr.land/Configuring/Basics/Binds/ for more
hl.bind(mainMod .. " + SHIFT + " .. returnKey, hl.dsp.exec_cmd(terminal), { description = "Open terminal" })
local closeWindowBind = hl.bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Close window" })
-- closeWindowBind:set_enabled(false)
hl.bind(
	mainMod .. " + SHIFT + M",
	hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"),
	{ description = "Exit desktop session" }
)

hl.bind(mainMod .. " + SPACE", hl.dsp.global("quickshell:launcher"), { description = "Open application launcher" })
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager), { description = "Open file manager" })
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser), { description = "Open browser" })
-- hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
-- hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo(), { description = "Toggle pseudo tiling" })
-- hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit")) -- dwindle only
-- hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd("fuzzel"))
-- Move focus with mainMod + arrow keys
-- hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
-- hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }), { description = "Focus window above" })
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }), { description = "Focus window below" })

-- ============================================================================
-- Minimize state
-- ============================================================================

-- ============================================================================
-- Minimize / Restore
-- ============================================================================

local minimized_origin = nil
local origin_prefix = "minimized-from-"

local function origin_tag(window)
	local tags = window.tags or {}
	if type(tags) == "string" then
		local list = {}
		for tag in tags:gmatch("[^,%s]+") do
			table.insert(list, tag)
		end
		tags = list
	end
	for _, tag in pairs(tags) do
		if type(tag) == "string" and tag:sub(1, #origin_prefix) == origin_prefix then
			return tag
		end
	end
	return nil
end

local function workspace_selector(workspace)
	if workspace == nil then
		return nil
	end

	local name = workspace.name

	if name == nil then
		return nil
	end

	-- Named workspace:
	--
	-- mode-writing-primary
	-- ->
	-- name:mode-writing-primary
	if not name:match("^%d+$") then
		return "name:" .. name
	end

	-- Numeric workspace:
	--
	-- "1"
	-- ->
	-- "1"
	return name
end

hl.bind(mainMod .. " + M", function()
	local minimized = hl.get_window("tag:minimized")

	-- ========================================================================
	-- RESTORE
	-- ========================================================================

	if minimized ~= nil then
		-- Workspace gốc đã được lưu lúc minimize.
		local marker = origin_tag(minimized)
		local target = marker and marker:sub(#origin_prefix + 1) or minimized_origin

		-- Fallback chỉ dùng khi state bị mất do reload config.
		if target == nil then
			target = workspace_selector(hl.get_active_workspace())
		end

		if target == nil then
			return
		end

		-- Đưa window về đúng workspace gốc.
		hl.dispatch(hl.dsp.window.move({
			window = minimized,
			workspace = target,
			follow = false,
		}))

		-- Chuyển người dùng về workspace gốc.
		hl.dispatch(hl.dsp.focus({
			workspace = target,
		}))

		-- Focus window vừa restore.
		hl.dispatch(hl.dsp.focus({
			window = minimized,
		}))

		-- Bỏ tag minimize.
		hl.dispatch(hl.dsp.window.tag({
			window = minimized,
			tag = "-minimized",
		}))

		if marker then
			hl.dispatch(hl.dsp.window.tag({ window = minimized, tag = "-" .. marker }))
		end
		minimized_origin = nil

		return
	end

	-- ========================================================================
	-- MINIMIZE
	-- ========================================================================

	local active_window = hl.get_active_window()

	local active_workspace = hl.get_active_workspace()

	if active_window == nil or active_workspace == nil then
		return
	end

	-- QUAN TRỌNG:
	-- lưu workspace TRƯỚC KHI move window.
	minimized_origin = workspace_selector(active_workspace)

	-- Ví dụ:
	--
	-- mode-writing-primary
	-- ->
	-- name:mode-writing-primary

	hl.dispatch(hl.dsp.window.tag({
		window = active_window,
		tag = "+minimized",
	}))

	hl.dispatch(hl.dsp.window.tag({
		window = active_window,
		tag = "+" .. origin_prefix .. minimized_origin,
	}))

	hl.dispatch(hl.dsp.window.move({
		window = active_window,
		workspace = "special:minimized",
		follow = false,
	}))
end, { description = "Minimize or restore window" })

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
-- for i = 1, 10 do
-- 	local key = i % 10 -- 10 maps to key 0
-- 	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
-- 	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
-- end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"), { description = "Toggle special workspace" })
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }), { description = "Move window to special workspace" })

-- Scroll through existing workspaces with mainMod + scroll
-- hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
-- hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
-- hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
-- hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),
	{ locked = true, repeating = true, description = "Increase output volume" }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
	{ locked = true, repeating = true, description = "Decrease output volume" }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
	{ locked = true, repeating = true, description = "Toggle output mute" }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
	{ locked = true, repeating = true, description = "Toggle microphone mute" }
)
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true, description = "Increase brightness" })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true, description = "Decrease brightness" })

-- Requires playerctl
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, description = "Next media track" })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Play or pause media" })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Play or pause media" })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "Previous media track" })

-- Screenshot selected area -> Swappy
hl.bind("Print", hl.dsp.exec_cmd("screenshot-area"), { description = "Capture screen region" })
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("screenshot-output"), { description = "Capture current output" })

-- Read-only shortcut reference in Quickshell.
hl.bind(mainMod .. " + slash", hl.dsp.global("quickshell:keybinds"), { description = "Show keyboard shortcuts" })
