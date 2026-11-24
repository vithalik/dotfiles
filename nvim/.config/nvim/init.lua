local opt = vim.o
local map = vim.keymap.set
local hl = vim.api.nvim_set_hl
local autocmd = vim.api.nvim_create_autocmd

vim.g.mapleader = " "

opt.sessionoptions = "buffers,curdir,folds,help,tabpages,winsize,winpos,terminal"
opt.winborder = "rounded"
opt.pumborder = "rounded"
opt.cursorline = true
opt.breakindent = true
opt.linebreak = true
opt.breakat = " ^I!@*+;:,./?"
opt.clipboard = "unnamedplus"
opt.completeopt = "menuone,noselect"
opt.expandtab = false
opt.hlsearch = false
opt.ignorecase = true
opt.inccommand = "split"
opt.mouse = "a"
opt.pumheight = 10 -- Maximum number of entries in a popup
opt.scrolloff = 99
opt.shiftround = true
opt.shiftwidth = 4
opt.shortmess = opt.shortmess .. "I"
opt.showmode = false
opt.signcolumn = "yes"
opt.smartcase = true
opt.smartindent = true
opt.softtabstop = 4
opt.spell = false
opt.splitright = true
opt.swapfile = false
opt.tabstop = 4
opt.termguicolors = true
opt.timeoutlen = 500
opt.undofile = true
opt.updatetime = 200
opt.laststatus = 3
opt.foldcolumn = "0"
opt.foldlevel = 99
opt.foldmethod = "expr"
opt.foldexpr = "v:lua.vim.lsp.foldexpr()"
opt.langmap =
	"ФИСВУАПРШОЛДЬТЩЗЙКЫЕГМЦЧНЯ;ABCDEFGHIJKLMNOPQRSTUVWXYZ,фисвуапршолдьтщзйкыегмцчня;abcdefghijklmnopqrstuvwxyz"

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable",
		lazypath,
	})
end
vim.opt.rtp:prepend(lazypath)

local servers = {
	astro = {},
	bashls = {},
	clangd = { filetypes = { "c", "cpp", "arduino", "h", "hpp" } },
	cssls = {},
	elixirls = { cmd = { vim.fn.expand("~/.local/share/nvim/mason/packages/elixir-ls/language_server.sh") } },
	gopls = {},
	html = {},
	htmx = { filetypes = { "templ" } },
	jsonls = {
		settings = {
			json = {
				allowTrailingCommas = true,
				allowComments = true,
			},
		},
	},
	lua_ls = {
		settings = {
			Lua = {
				workspace = {
					library = {
						"/usr/share/hypr/stubs",
						vim.env.VIMRUNTIME,
					},
				},
				diagnostics = { globals = { "hl", "vim" } },
			},
		},
	},
	marksman = {},
	ols = {},
	openscad_lsp = {},
	phpactor = {},
	basedpyright = {
		settings = {
			basedpyright = {
				disableOrganizeImports = true,
				analysis = {
					typeCheckingMode = "standard",
				},
			},
		},
	},
	ruff = {},
	ruby_lsp = {},
	qmlls = {},
	rust_analyzer = {},
	sqls = {},
	svelte = {},
	tailwindcss = {},
	templ = {},
	tinymist = {},
	tsgo = {},
	vue_ls = {},
	yamlls = {},
}

local formatters = {
	"gofumpt",
	"kulala-fmt",
	"rustywind",
	"shfmt",
	"stylua",
	"templ",
	"typstyle",
	"prettierd",
	"biome",
	"xmlformatter",
	"oxfmt",
}

local linters = {
	"golangci-lint",
	"shellcheck",
	"oxlint",
}

local filetypes = {
	"astro",
	"bash",
	"c",
	"comment",
	"cpp",
	"css",
	"desktop",
	"dockerfile",
	"git_config",
	"gitignore",
	"go",
	"html",
	"http",
	"hurl",
	"hyprlang",
	"ini",
	"javascript",
	"jq",
	"json",
	"jsx",
	"just",
	"lua",
	"make",
	"markdown",
	"odin",
	"python",
	"rasi",
	"regex",
	"rust",
	"sql",
	"ssh_config",
	"svelte",
	"swift",
	"templ",
	"tmux",
	"toml",
	"tsx",
	"typescript",
	"typst",
	"vue",
	"yaml",
}

require("lazy").setup({

	{
		"nvim-treesitter/nvim-treesitter",
		lazy = false,
		branch = "main",
		build = ":TSUpdate",
		config = function()
			require("nvim-treesitter").install(filetypes)

			for _, filetype in ipairs(vim.list_extend(filetypes, { "javascriptreact", "typescriptreact" })) do
				autocmd("FileType", {
					pattern = { filetype },
					callback = function()
						vim.treesitter.start()
					end,
				})
			end
		end,
	},

	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		branch = "main",
		config = function()
			require("nvim-treesitter-textobjects").setup({
				select = {
					lookahead = true,
					selection_modes = {
						["@parameter.outer"] = "v", -- charwise
						["@function.outer"] = "V", -- linewise
						["@class.outer"] = "<c-v>", -- blockwise
					},
					include_surrounding_whitespace = false,
				},
			})

			map({ "x", "o" }, "af", function()
				require("nvim-treesitter-textobjects.select").select_textobject("@function.outer", "textobjects")
			end)
			map({ "x", "o" }, "if", function()
				require("nvim-treesitter-textobjects.select").select_textobject("@function.inner", "textobjects")
			end)
			map({ "x", "o" }, "ac", function()
				require("nvim-treesitter-textobjects.select").select_textobject("@class.outer", "textobjects")
			end)
			map({ "x", "o" }, "ic", function()
				require("nvim-treesitter-textobjects.select").select_textobject("@class.inner", "textobjects")
			end)
		end,
	},

	{
		"ravsii/tree-sitter-d2",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		build = "make nvim-install",
	},

	{
		"hyperpuncher/tree-sitter-datastar",
		branch = "feat/jsx-support",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		build = "./install.sh nvim html,templ,jsx,tsx",
	},

	{
		"hyperpuncher/datastar-lsp",
		opts = {
			cmd = { "/home/igor/projects/datastar-lsp/target/release/datastar-lsp" },
		},
	},

	{ "nvim-tree/nvim-web-devicons", opts = {} },

	{
		"Mofiqul/dracula.nvim",
		opts = {
			colors = {
				black = "None",
				white = "None",
				bg = "None",
				menu = "None",
				comment = "#636363",
				selection = "#2D2D2D",
				visual = "#2D2D2D",
			},
			italic_comment = true,
			overrides = {
				LspInlayHint = { fg = "#636363", bg = "None", italic = true },
			},
		},
		setup = function()
			hl(0, "MiniStatuslineModeNormal", {
				fg = "#111111",
				bg = "#bd93f9",
				bold = true,
			})
			hl(0, "MiniStatuslineModeVisual", {
				fg = "#111111",
				bg = "#ff79c6",
				bold = true,
			})
			hl(0, "MiniStatuslineModeInsert", {
				fg = "#111111",
				bg = "#50fa7b",
				bold = true,
			})
			hl(0, "MiniStatuslineModeCommand", {
				fg = "#111111",
				bg = "#8be9fd",
				bold = true,
			})
			hl(0, "MiniStatuslineModeReplace", {
				fg = "#111111",
				bg = "#f1fa8c",
				bold = true,
			})
		end,
	},

	{
		"catppuccin/nvim",
		name = "catppuccin",
		priority = 1000,
		opts = {
			flavour = "auto",
			transparent_background = true,
			float = {
				transparent = true,
			},
			color_overrides = {
				mocha = {
					rosewater = "#f5e0dc",
					flamingo = "#f2cdcd",
					pink = "#f5c2e7",
					mauve = "#cba6f7",
					red = "#f38ba8",
					maroon = "#eba0ac",
					peach = "#fab387",
					yellow = "#f9e2af",
					green = "#a6e3a1",
					teal = "#94e2d5",
					sky = "#89dceb",
					sapphire = "#74c7ec",
					blue = "#89b4fa",
					lavender = "#b4befe",
					text = "#e1e1e1",
					subtext1 = "#c3c3c3",
					subtext0 = "#aeaeae",
					overlay2 = "#9a9a9a",
					overlay1 = "#858585",
					overlay0 = "#717171",
					surface2 = "#5c5c5c",
					surface1 = "#494949",
					surface0 = "#343434",
					base = "#202020",
					mantle = "#191919",
					crust = "#121212",
				},
			},
			custom_highlights = function(colors)
				return {
					Comment = { fg = colors.surface2 },
					CursorLine = { bg = colors.base },
					FloatBorder = { fg = colors.overlay2 },
					PmenuSel = { bg = colors.surface0 },
					Visual = { bg = colors.surface0 },
					VisualNOS = { bg = colors.surface0 },
					MiniStatuslineDevinfo = { bg = colors.base },
					MiniStatuslineFileinfo = { bg = colors.base },
					MiniStatuslineFilename = { bg = colors.base },
					MiniStatuslineInactive = { bg = colors.base },
				}
			end,
		},
	},

	-- {
	-- 	"f-person/auto-dark-mode.nvim",
	-- 	opts = {
	-- 		{
	-- 			set_dark_mode = function()
	-- 				vim.cmd.colorscheme("catppuccin-mocha")
	-- 			end,
	-- 			set_light_mode = function()
	-- 				vim.cmd.colorscheme("catppuccin-latte")
	-- 			end,
	-- 			update_interval = 3000,
	-- 			fallback = "dark",
	-- 		},
	-- 	},
	-- },

	{
		"neovim/nvim-lspconfig",
		dependencies = {
			{ "mason-org/mason.nvim", opts = { max_concurrent_installers = 10 } },
			{ "mason-org/mason-lspconfig.nvim", opts = {} },
			{
				"WhoIsSethDaniel/mason-tool-installer.nvim",
				opts = {
					ensure_installed = vim.list_extend(vim.list_extend(vim.tbl_keys(servers), formatters), linters),
					auto_update = true,
				},
			},

			{
				"stevearc/conform.nvim",
				opts = {
					format_on_save = {
						timeout_ms = 1000,
						lsp_format = "fallback",
					},
					formatters = {
						caddy = {
							command = "caddy",
							args = { "fmt", "-" },
							stdin = true,
						},
						oxfmt = {
							append_args = {
								"--config=" .. vim.fn.expand("~/.config/oxfmt/oxfmtrc.jsonc"),
							},
						},
						prettierd = {
							append_args = {
								"--config-precedence=file-override",
								"--print-width=90",
								"--use-tabs=true",
							},
						},
						dsfmt = {
							command = vim.fn.expand("~/projects/dsfmt/target/release/dsfmt"),
						},
					},
					formatters_by_ft = {
						astro = { "prettierd" },
						c = { "clang-format" },
						caddy = { "caddy" },
						cpp = { "clang-format" },
						css = { "oxfmt" },
						d2 = { "d2" },
						go = { "gofumpt" },
						html = { "oxfmt" },
						http = { "kulala-fmt" },
						ino = { "clang-format" },
						javascript = { "oxfmt" },
						javascriptreact = { "oxfmt" },
						json = { "oxfmt" },
						jsonc = { "oxfmt" },
						lua = { "stylua" },
						markdown = { "oxfmt" },
						python = { "ruff_format", "ruff_organize_imports" },
						sql = { "pg_format" },
						svelte = { "prettierd" },
						swift = { "swiftformat" },
						templ = { "templ", "rustywind" },
						toml = { "oxfmt" },
						typescript = { "oxfmt" },
						typescriptreact = { "dsfmt", "oxfmt" },
						typst = { "typstyle" },
						vue = { "oxfmt" },
						xml = { "xmlformatter" },
						yaml = { "oxfmt" },
					},
				},
			},

			{
				"mfussenegger/nvim-lint",
				config = function()
					local lint = require("lint")
					lint.linters.oxlint.args = {
						"--format",
						"unix",
						"-D",
						"suspicious",
						"-D",
						"perf",
					}
					lint.linters_by_ft = {
						go = { "golangcilint" },
						svelte = { "oxlint" },
						javascript = { "oxlint" },
						typescript = { "oxlint" },
						javascriptreact = { "oxlint" },
						typescriptreact = { "oxlint" },
					}

					-- Create autocommand which carries out the actual linting
					-- on the specified events.
					local lint_augroup = vim.api.nvim_create_augroup("lint", { clear = true })
					autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
						group = lint_augroup,
						callback = function()
							require("lint").try_lint()
						end,
					})
				end,
			},
		},
	},

	{
		"saghen/blink.cmp",
		version = "1.*",
		dependencies = {
			{ "rafamadriz/friendly-snippets" },
		},
		opts = {
			keymap = { preset = "default" },

			appearance = {
				nerd_font_variant = "normal",
			},

			completion = {
				menu = {
					draw = {
						components = {
							label = {
								width = { max = 20 },
							},
							label_description = {
								width = { max = 20 },
							},
						},
					},
				},

				documentation = {
					auto_show = true,
					auto_show_delay_ms = 200,
					window = {
						max_width = 50,
					},
				},
			},

			sources = {
				default = { "lsp", "path", "snippets", "buffer" },
			},

			fuzzy = { implementation = "prefer_rust_with_warning" },
		},
		opts_extend = { "sources.default" },
	},

	{
		"lewis6991/gitsigns.nvim",
		opts = {
			signs = {
				add = { text = "+" },
				change = { text = "~" },
				delete = { text = "-" },
				topdelete = { text = "‾" },
				changedelete = { text = "~" },
			},
		},
	},

	{ "nvim-mini/mini.surround", version = "*", opts = {} },

	{
		"rmagatti/auto-session",
		lazy = false,
		opts = {
			suppressed_dirs = { "/", "~/", "~/Desktop/", "~/Downloads" },
		},
	},

	{ "hiphish/rainbow-delimiters.nvim", submodules = false },

	{
		"codethread/qmk.nvim",
		lazy = true,
		config = function()
			local conf = {
				name = "ikiosuru",
				layout = {
					"x x x x x x _ x x x x x x",
					"x x x x x x _ x x x x x x",
					"x x x x x x _ x x x x x x",
					"_ _ _ x x x _ x x x _ _ _",
				},
				variant = "zmk",
			}
			require("qmk").setup(conf)
		end,
	},

	{
		"mistweaverco/kulala.nvim",
		version = "*",
		ft = { "http", "rest" },
		opts = {
			global_keymaps = true,
		},
	},

	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		opts = {
			bigfile = {},
			indent = {
				animate = { enabled = false },
				filter = function(buf)
					local excluded_filetypes = { markdown = true }
					return vim.g.snacks_indent ~= false
						and vim.b[buf].snacks_indent ~= false
						and vim.bo[buf].buftype == ""
						and not excluded_filetypes[vim.bo[buf].filetype]
				end,
			},
			input = {},
			picker = {
				hidden = true,
				formatters = {
					file = {
						truncate = 100,
					},
				},
				layout = {
					preset = "dropdown",
				},
			},
			lazygit = {},
			notifier = {},
			rename = {},
			zen = {
				toggles = {
					dim = false,
					git_signs = true,
				},
				show = {
					statusline = true,
				},
			},
		},
		keys = {
			{
				"<leader>:",
				function()
					Snacks.picker.command_history()
				end,
				desc = "Command History",
			},
			{
				"<leader>n",
				function()
					Snacks.picker.notifications()
				end,
				desc = "Notification History",
			},
			-- Grep
			{
				"<leader>sg",
				function()
					Snacks.picker.grep()
				end,
				desc = "Grep",
			},
			{
				"<leader>sw",
				function()
					Snacks.picker.grep_word()
				end,
				desc = "Visual selection or word",
				mode = { "n", "x" },
			},
			{
				"<leader>sC",
				function()
					Snacks.picker.commands()
				end,
				desc = "Commands",
			},
			{
				"<leader>sd",
				function()
					Snacks.picker.diagnostics()
				end,
				desc = "Diagnostics",
			},
			{
				"<leader>sD",
				function()
					Snacks.picker.diagnostics_buffer()
				end,
				desc = "Buffer Diagnostics",
			},
			{
				"<leader>sh",
				function()
					Snacks.picker.help()
				end,
				desc = "Help Pages",
			},
			{
				"<leader>si",
				function()
					Snacks.picker.icons()
				end,
				desc = "Icons",
			},
			{
				"<leader>sj",
				function()
					Snacks.picker.jumps()
				end,
				desc = "Jumps",
			},
			{
				"<leader>sk",
				function()
					Snacks.picker.keymaps()
				end,
				desc = "Keymaps",
			},
			{
				"<leader>sM",
				function()
					Snacks.picker.man()
				end,
				desc = "Man Pages",
			},
			{
				"<leader>sq",
				function()
					Snacks.picker.qflist()
				end,
				desc = "Quickfix List",
			},
			{
				"<leader>sr",
				function()
					Snacks.picker.resume()
				end,
				desc = "Resume",
			},
			{
				"<leader>su",
				function()
					Snacks.picker.undo()
				end,
				desc = "Undo History",
			},
			{
				"<leader>uC",
				function()
					Snacks.picker.colorschemes()
				end,
				desc = "Colorschemes",
			},
			-- LSP
			{
				"gd",
				function()
					Snacks.picker.lsp_definitions()
				end,
				desc = "Goto Definition",
			},
			{
				"gD",
				function()
					Snacks.picker.lsp_declarations()
				end,
				desc = "Goto Declaration",
			},
			{
				"gr",
				function()
					Snacks.picker.lsp_references()
				end,
				nowait = true,
				desc = "References",
			},
			{
				"gI",
				function()
					Snacks.picker.lsp_implementations()
				end,
				desc = "Goto Implementation",
			},
			{
				"gy",
				function()
					Snacks.picker.lsp_type_definitions()
				end,
				desc = "Goto T[y]pe Definition",
			},
			-- Other
			{
				"<leader>z",
				function()
					Snacks.zen()
				end,
				desc = "Toggle Zen Mode",
			},
			{
				"<leader>.",
				function()
					Snacks.scratch()
				end,
				desc = "Toggle Scratch Buffer",
			},
			{
				"<leader>S",
				function()
					Snacks.scratch.select()
				end,
				desc = "Select Scratch Buffer",
			},
			{
				"<leader>n",
				function()
					Snacks.notifier.show_history()
				end,
				desc = "Notification History",
			},
			{
				"<leader>bd",
				function()
					Snacks.bufdelete()
				end,
				desc = "Delete Buffer",
			},
			{
				"<leader>cR",
				function()
					Snacks.rename.rename_file()
				end,
				desc = "Rename File",
			},
			{
				"<leader>gg",
				function()
					Snacks.lazygit()
				end,
				desc = "Lazygit",
			},
		},
	},

	{
		"nvim-mini/mini.statusline",
		version = false,
		config = function()
			local statusline = require("mini.statusline")
			statusline.section_location = function()
				return "%2l:%-2v"
			end
			statusline.section_filename = function()
				return vim.fn.expand("%:.")
			end
			statusline.section_fileinfo = function()
				local filetype = vim.bo.filetype
				local icon = require("nvim-web-devicons").get_icon(vim.fn.expand("%:t"), nil, { default = true })
				filetype = icon .. " " .. filetype
				return filetype
			end
			statusline.setup()
		end,
	},

	{
		"dmtrKovalenko/fff.nvim",
		build = function()
			require("fff.download").download_or_build_binary()
		end,
		lazy = false,
		opts = {
			prompt = "> ",
			layout = {
				height = 0.5,
				width = 0.7,
				preview_position = "top",
			},
			preview = {
				enabled = false,
			},
			hl = {
				border = "Comment",
			},
			keymaps = {
				cycle_grep_modes = "<C-m>",
			},
			grep = {
				trim_whitespace = true,
			},
		},
		keys = {
			{
				"<leader>p",
				function()
					require("fff").find_files()
				end,
				desc = "Open file picker",
			},
			{
				"<leader>/",
				function()
					require("fff").live_grep({
						grep = {
							modes = { "plain", "fuzzy" },
						},
					})
				end,
				desc = "Live fffuzy grep",
			},
		},
	},

	{
		"nvim-mini/mini.files",
		version = false,
		opts = {
			mappings = {
				go_in_plus = "<CR>",
			},
		},
	},
}, {
	ui = {
		border = "rounded",
	},
})

for name, config in pairs(servers) do
	vim.lsp.config(name, config)
end

map("n", "K", function()
	vim.lsp.buf.hover({
		max_width = 65,
	})
end)
map("n", "<leader>cp", vim.lsp.document_color.color_presentation)

map({ "n", "i" }, "<MiddleMouse>", "<Nop>")
map({ "n", "i", "v" }, "<RightMouse>", "<Nop>")
map({ "n", "i", "v" }, "<S-RightMouse>", "<Nop>")

map("n", "<C-h>", "<C-w><C-h>")
map("n", "<C-j>", "<C-w><C-j>")
map("n", "<C-k>", "<C-w><C-k>")
map("n", "<C-l>", "<C-w><C-l>")

map({ "n", "v" }, "<Space>", "<Nop>")
map("n", "<C-a>", "ggVG")
map({ "i", "c" }, "<C-v>", "<C-R><C-R>+")

map("n", "<C-s>", ":w<CR>")
map({ "i", "v", "c" }, "<C-s>", "<Esc>:w<CR>")

map({ "n", "v" }, "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
map({ "n", "v" }, "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

map("n", "-", function()
	MiniFiles.open(vim.api.nvim_buf_get_name(0), false)
	MiniFiles.reveal_cwd()
end)

map("x", "J", ":m '>+1<CR>gv=gv", { silent = true })
map("x", "K", ":m '<-2<CR>gv=gv", { silent = true })

map("n", "<leader>rn", vim.lsp.buf.rename, { desc = "Rename" })

map("n", "<C-f>", "<CMD>silent !tmux neww tmux-sessionizer<CR>")

map("n", "<leader>d", vim.diagnostic.open_float)

map("n", "x", '"_x')
map("n", "X", '"_X')

vim.diagnostic.config({
	float = {
		max_width = 65,
	},
})

hl(0, "YankHighlight", { fg = "#131412", bg = "#E2E3E3" })
autocmd("TextYankPost", {
	callback = function()
		vim.hl.on_yank({ higroup = "YankHighlight" })
	end,
})

autocmd({ "BufRead", "BufNewFile", "BufEnter" }, {
	pattern = { "ikiosuru.py", ".env" },
	callback = function(args)
		vim.diagnostic.enable(false, args.buf)
	end,
})

autocmd("InsertLeave", {
	callback = function()
		os.execute("hyprctl switchxkblayout current 0 >/dev/null 2>&1")
	end,
})

autocmd("FileType", {
	callback = function()
		vim.opt.formatoptions:remove({ "c", "r", "o" })
	end,
})

vim.filetype.add({
	extension = {
		d2 = "d2",
	},
	filename = {
		Caddyfile = "caddy",
	},
})

vim.cmd.colorscheme("catppuccin")

vim.lsp.document_color.enable(true, nil, {
	style = "virtual",
})

require("vim._core.ui2").enable({})
