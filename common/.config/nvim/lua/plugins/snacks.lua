local function pick(name, opts)
	return function()
		Snacks.picker[name](opts)
	end
end

return {
	"folke/snacks.nvim",
	priority = 1000,
	lazy = false,
	---@type snacks.Config
	opts = {
		---@type snacks.picker.Config
		picker = {
			enabled = true,
			layout = {
				hidden = { "preview" },
			},
		},
		image = { enabled = true },
		notifier = { enabled = true, style = "minimal" },
		lazygit = { enabled = true, env = { TERM = "xterm-256color" } },
		gitbrowse = { enabled = true },
		gh = { enabled = true },
		words = { enabled = true },
		bufdelete = { enabled = true },
		input = { enabled = true },
		rename = { enabled = true },
		scroll = { enabled = true },
		toggle = { enabled = true },
	},
	keys = {
		-- moonlander thumb keys (C-a / C-f); replaces increment and page-forward
		{ "<C-a>", pick("grep", { hidden = true }), desc = "grep" },
		{ "<C-a>", pick("grep_word"), mode = "x", desc = "grep selection" },
		{
			"<C-f>",
			function()
				if Snacks.git.get_root() then
					Snacks.picker.git_files({ untracked = true })
				else
					Snacks.picker.files({ hidden = true })
				end
			end,
			desc = "git files (files outside a repo)",
		},
		{ "<leader>,", pick("buffers"), desc = "buffers" },
		{ "<leader>/", pick("grep", { hidden = true }), desc = "grep" },
		{ "<leader>:", pick("command_history"), desc = "command history" },
		{ "<leader><space>", pick("files"), desc = "find files" },
		-- find
		{ "<leader>fc", pick("files", { cwd = vim.fn.stdpath("config") }), desc = "find config file" },
		{ "<leader>fg", pick("git_files"), desc = "find git files" },
		{ "<leader>fr", pick("recent"), desc = "recent" },
		-- toggles
		{
			"<leader>ud",
			function()
				Snacks.toggle.diagnostics():toggle()
			end,
			desc = "toggle diagnostics",
		},
		{
			"<leader>us",
			function()
				Snacks.toggle.option("spell"):toggle()
			end,
			desc = "toggle spell",
		},
		{
			"<leader>uw",
			function()
				Snacks.toggle.option("wrap"):toggle()
			end,
			desc = "toggle wrap",
		},
		{
			"<leader>uh",
			function()
				Snacks.toggle.inlay_hints():toggle()
			end,
			desc = "toggle inlay hints",
		},
		-- buffers
		{
			"<leader>Q",
			function()
				Snacks.bufdelete()
			end,
			desc = "delete buffer",
		},
		{
			"<leader>qh",
			function()
				Snacks.bufdelete.invisible()
			end,
			desc = "delete hidden buffers",
		},
		-- github
		{ "<leader>ghi", pick("gh_issue"), desc = "gh issues" },
		{ "<leader>ghp", pick("gh_pr"), desc = "gh pull requests" },
		{ "<leader>ghd", pick("gh_diff"), desc = "gh pr diff" },
		{
			"<leader>gB",
			function()
				Snacks.gitbrowse()
			end,
			desc = "open in browser",
			mode = { "n", "v" },
		},
		-- lazygit
		{
			"<leader>lg",
			function()
				Snacks.lazygit()
			end,
			desc = "lazygit",
		},
		-- git
		{ "<leader>gc", pick("git_log"), desc = "git commit log" },
		{ "<leader>gfc", pick("git_log_file"), desc = "git file commit log" },
		{ "<leader>gs", pick("git_status", { layout = { hidden = {} } }), desc = "git status" },
		-- Grep
		{ "<leader>sb", pick("lines"), desc = "buffer lines" },
		{ "<leader>sB", pick("grep_buffers"), desc = "grep open buffers" },
		{ "<leader>sw", pick("grep_word"), desc = "visual selection or word", mode = { "n", "x" } },
		-- search
		{ '<leader>s"', pick("registers"), desc = "registers" },
		{ "<leader>sa", pick("autocmds"), desc = "autocmds" },
		{ "<leader>sC", pick("commands"), desc = "commands" },
		{ "<leader>sd", pick("diagnostics"), desc = "diagnostics" },
		{ "<leader>sD", pick("diagnostics_buffer"), desc = "buffer diagnostics" },
		{ "<leader>sh", pick("help"), desc = "help pages" },
		{ "<leader>sH", pick("highlights"), desc = "highlights" },
		{ "<leader>sj", pick("jumps"), desc = "jumps" },
		{ "<leader>sk", pick("keymaps"), desc = "keymaps" },
		{ "<leader>sl", pick("loclist"), desc = "location list" },
		{ "<leader>sM", pick("man"), desc = "man pages" },
		{ "<leader>sm", pick("marks"), desc = "marks" },
		{ "<leader>sR", pick("resume"), desc = "resume" },
		{ "<leader>sq", pick("qflist"), desc = "quickfix list" },
		{ "<leader>su", pick("undo"), desc = "undo history" },
		{
			"]]",
			function()
				Snacks.words.jump(vim.v.count1)
			end,
			desc = "next reference",
		},
		{
			"[[",
			function()
				Snacks.words.jump(-vim.v.count1)
			end,
			desc = "previous reference",
		},
		{ "<leader>uC", pick("colorschemes"), desc = "colour schemes" },
		{ "<leader>qp", pick("projects"), desc = "projects" },
		-- LSP
		{ "gd", pick("lsp_definitions"), desc = "goto definition" },
		{ "grr", pick("lsp_references"), desc = "references" },
		{ "gI", pick("lsp_implementations"), desc = "goto implementation" },
		{ "gy", pick("lsp_type_definitions"), desc = "goto t[y]pe Definition" },
		{ "<leader>ss", pick("lsp_symbols"), desc = "lsp symbols" },
		{ "<leader>sp", pick("pickers"), desc = "snack pickers" },
	},
}
