-- Hyprland configuration (Lua) for Hyprland 0.57.x
-- Source of truth: ~/dotfiles/hyprland/.config/hypr/hyprland.lua
-- Linked from:     ~/.config/hypr/hyprland.lua

------------------
---- MONITORS ----
------------------

-- Match by EDID description so a different HDMI/DP port does not break the layout.
local EXTERNAL_DESC = "Xiaomi Corporation Mi Monitor"
local INTERNAL_DESC = "Chimei Innolux Corporation 0x15E7"
local EXTERNAL = "desc:" .. EXTERNAL_DESC
local INTERNAL = "desc:" .. INTERNAL_DESC

-- Fallback for any monitor without an explicit rule.
hl.monitor({ output = "", scale = 1 })

local function is_external(mon)
	return mon ~= nil and mon.description == EXTERNAL_DESC
end

local function apply_monitor_layout(external_connected)
	if external_connected == nil then
		external_connected = false
		for _, mon in ipairs(hl.get_monitors({ all = true })) do
			if is_external(mon) then
				external_connected = true
				break
			end
		end
	end

	if external_connected then
		hl.monitor({ output = EXTERNAL, position = "0x0", supports_hdr = -1, disabled = false })
		hl.monitor({ output = INTERNAL, disabled = true })
	else
		hl.monitor({ output = INTERNAL, scale = 1, supports_hdr = -1, disabled = false })
	end
end

local function refresh()
	apply_monitor_layout()
end

local function on_monitor(mon, connected)
	if is_external(mon) then
		apply_monitor_layout(connected)
	end
end

hl.on("hyprland.start", refresh)
-- `hyprctl reload` clears monitor rules and re-runs this file, so apply again.
hl.on("config.reloaded", refresh)
hl.on("monitor.added", function(mon)
	on_monitor(mon, true)
end)
hl.on("monitor.removed", function(mon)
	on_monitor(mon, false)
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
-- Hyprland renders on the Intel iGPU (card2/renderD129) and uses the NVIDIA GPU only
-- for the HDMI output. Do not force nvidia VA-API/GBM globally here: Chromium picks
-- renderD129 and then VA-API tries the nvidia driver, which crashes the GPU process
-- on video frames. Force nvidia per-app instead if needed.
hl.env("HYPRCURSOR_THEME", "macOS")
hl.env("HYPRCURSOR_SIZE", "28")
hl.env("XCURSOR_SIZE", "28")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("NVD_BACKEND", "direct")
hl.env(
	"PATH",
	"/home/h/.local/bin:/home/h/.pi/agent/bin:/home/h/.npm-global/bin:/home/h/.local/share/cargo/bin:/home/h/.local/share/go/bin:"
		.. "/home/h/.nix-profile/bin:/nix/var/nix/profiles/default/bin:/usr/local/sbin:/usr/local/bin:"
		.. "/usr/sbin:/usr/bin:/sbin:/bin"
)

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
	hl.exec_cmd("wlsunset -t 2800 -T 6500 -l 53.9 -L 27.6 -d 1800")
	hl.exec_cmd("darkman run")
	hl.exec_cmd("qs")
	hl.exec_cmd("udiskie")
	hl.exec_cmd("~/.config/hypr/scripts/kb_layout.sh")
	hl.exec_cmd("telegram-desktop")
	hl.exec_cmd("systemctl --user start rift.service")
end)

hl.on("hyprland.shutdown", function()
	hl.exec_cmd("rift clear")
end)

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
	general = {
		gaps_in = 2,
		gaps_out = 0,
		border_size = 2,
		col = {
			active_border = "rgb(b3b3b3)",
			inactive_border = "rgb(30302F)",
		},
	},

	decoration = {
		rounding = 9,

		blur = {
			enabled = false,
			size = 2,
			passes = 2,
		},

		shadow = {
			enabled = true,
			range = 40,
			render_power = 2,
			color = "rgba(00000050)",
			offset = { 0, 5 },
			scale = 0.99,
		},
	},

	misc = {
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		vrr = 0,
		middle_click_paste = false,
	},

	cursor = {
		hide_on_key_press = true,
		inactive_timeout = 3,
	},

	input = {
		kb_layout = "us,ru",
		kb_options = "grp:rctrl_toggle",
		follow_mouse = 1,
		repeat_delay = 450,
		accel_profile = "flat",
		numlock_by_default = true,
	},

	render = {
		cm_auto_hdr = 0,
	},

	xwayland = {
		force_zero_scaling = true,
	},

	animations = {
		enabled = false,
	},
})

----------------------------
---- WINDOWS AND LAYERS ----
----------------------------

hl.window_rule({
	name = "telegram",
	match = { class = "org.telegram.desktop" },
	workspace = "3 silent",
	pseudo = true,
	size = { 1002, 1392 },
})

hl.window_rule({
	name = "mumble",
	match = { class = "info.mumble.Mumble" },
	pseudo = true,
	size = { 773, 498 },
})

hl.window_rule({
	name = "signal",
	match = { class = "signal" },
	pseudo = true,
	size = { 874, 1212 },
})

hl.window_rule({
	name = "blueman",
	match = { class = "blueman-manager" },
	float = true,
	center = true,
	size = { 529, 344 },
})

hl.window_rule({ name = "steam", match = { class = "steam" }, workspace = "5" })
hl.window_rule({ name = "fop", match = { title = "^(File Operation Progress)$" }, float = true })
hl.window_rule({ name = "dev-linux", match = { class = "^(.*dev-linux-amd64)$" }, float = true })
hl.window_rule({ name = "qemu", match = { class = "^(qemu-system-x86_64)$" }, tile = true })
hl.window_rule({ name = "vtk", match = { class = "^(Vtk)$" }, tile = true })
hl.window_rule({
	name = "monstar",
	match = { class = "dev[.]rockorager[.]monstar" },
	size = { 1249, 1426 },
})

hl.layer_rule({
	name = "quickshell-pickers",
	match = {
		namespace = "quickshell-(launcher|clipboard|bluetooth|power|emoji|network|audio|notification-center|polkit|calendar)",
	},
	blur = true,
	ignore_alpha = 0.5,
	no_anim = true,
})

local special_workspaces = {
	["special:notes"] = "[pseudo; size 950 1200] monstar --working-directory ~/Documents/notes -e nvim",
	["special:calculator"] = "[pseudo; size 700 800] monstar -e numr",
}

hl.on("workspace.created", function(ws)
	local command = special_workspaces[ws.addressable_name]
	if command and ws.is_empty then
		hl.exec_cmd(command)
	end
end)

---------------------
---- KEYBINDINGS ----
---------------------

local mod = "SUPER"

-- prevent Super_L keydown from leaking to Wayland clients (triggers Chromium :focus-visible bug)
hl.bind("Super_L", function() end, { ignore_mods = true })

-- programs
hl.bind(mod .. " + ESCAPE", hl.dsp.global("quickshell:power"))
hl.bind(mod .. " + Return", hl.dsp.exec_cmd("monstar"))
hl.bind(mod .. " + e", hl.dsp.exec_cmd("stuff"))
hl.bind(mod .. " + b", hl.dsp.exec_cmd("helium-browser"))
hl.bind(mod .. " + x", hl.dsp.exec_cmd("hyprctl kill"))
hl.bind(mod .. " + d", hl.dsp.global("quickshell:launcher"))
hl.bind(mod .. " + bracketleft", hl.dsp.global("quickshell:emoji"))

-- window actions
hl.bind(mod .. " + q", hl.dsp.window.close())
hl.bind(mod .. " + p", hl.dsp.window.pseudo())
hl.bind(mod .. " + f", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + f", hl.dsp.window.float({ action = "toggle" }))

-- shortcuts forwarded to the active window
hl.bind(mod .. " + c", hl.dsp.send_shortcut({ mods = "CTRL", key = "Insert" }))
hl.bind(mod .. " + v", hl.dsp.send_shortcut({ mods = "SHIFT", key = "Insert" }))
hl.bind(mod .. " + a", hl.dsp.send_shortcut({ mods = "CTRL", key = "a" }))
hl.bind(mod .. " + z", hl.dsp.send_shortcut({ mods = "CTRL", key = "z" }))
hl.bind(mod .. " + SHIFT + z", hl.dsp.send_shortcut({ mods = "CTRL SHIFT", key = "z" }))
hl.bind(mod .. " + SHIFT + v", hl.dsp.global("quickshell:clipboard"))

-- focus
hl.bind(mod .. " + h", hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + l", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + k", hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + j", hl.dsp.focus({ direction = "down" }))

-- move window
hl.bind(mod .. " + ctrl + h", hl.dsp.window.move({ direction = "left" }))
hl.bind(mod .. " + ctrl + l", hl.dsp.window.move({ direction = "right" }))
hl.bind(mod .. " + ctrl + k", hl.dsp.window.move({ direction = "up" }))
hl.bind(mod .. " + ctrl + j", hl.dsp.window.move({ direction = "down" }))

-- resize (repeatable)
hl.bind("ALT + h", hl.dsp.window.resize({ x = -25, y = 0 }), { repeating = true })
hl.bind("ALT + l", hl.dsp.window.resize({ x = 25, y = 0 }), { repeating = true })
hl.bind("ALT + k", hl.dsp.window.resize({ x = 0, y = -25 }), { repeating = true })
hl.bind("ALT + j", hl.dsp.window.resize({ x = 0, y = 25 }), { repeating = true })

-- workspaces 1-5
local ws_keys = { "g", "r", "t", "s", "w" }
for i, key in ipairs(ws_keys) do
	hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, silent = true }))
end

hl.bind(mod .. " + TAB", hl.dsp.focus({ workspace = "previous" }))

-- special workspaces
hl.bind(mod .. " + n", hl.dsp.workspace.toggle_special("notes"))
hl.bind(mod .. " + m", hl.dsp.workspace.toggle_special("calculator"))

-- move/resize with mouse
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- media keys
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- volume
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("~/dotfiles/scripts/volume down"), { repeating = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("~/dotfiles/scripts/volume up"), { repeating = true })

-- backlight
hl.bind(
	"XF86MonBrightnessDown",
	hl.dsp.exec_cmd("~/dotfiles/scripts/brightness down"),
	{ repeating = true }
)
hl.bind(
	"XF86MonBrightnessUp",
	hl.dsp.exec_cmd("~/dotfiles/scripts/brightness up"),
	{ repeating = true }
)
hl.bind(mod .. " + minus", hl.dsp.exec_cmd("~/dotfiles/scripts/brightness down"), { repeating = true })
hl.bind(mod .. " + equal", hl.dsp.exec_cmd("~/dotfiles/scripts/brightness up"), { repeating = true })

-- screenshots and recordings
hl.bind(mod .. " + comma", hl.dsp.global("quickshell:screenshot-fullscreen"))
hl.bind(mod .. " + period", hl.dsp.global("quickshell:screenshot-window"))
hl.bind(mod .. " + slash", hl.dsp.global("quickshell:screenshot"))

hl.bind(mod .. " + SHIFT + comma", hl.dsp.exec_cmd("~/dotfiles/scripts/rec -f"))
hl.bind(mod .. " + SHIFT + period", hl.dsp.exec_cmd("~/dotfiles/scripts/rec -w"))
hl.bind(mod .. " + SHIFT + slash", hl.dsp.exec_cmd("~/dotfiles/scripts/rec -s"))
