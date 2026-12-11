vim.o.number = true
vim.o.relativenumber = true
vim.o.tabstop = 3
vim.o.shiftwidth = 3
vim.g.mapleader = " "
vim.o.wrap = false -- do not break lines to fit in screen
vim.o.scrolloff = 5
vim.o.undofile = true --guardar undo entre saves

vim.pack.add ({
		{ src="https://github.com/nvim-lua/plenary.nvim"},
		{ src="https://github.com/nvim-telescope/telescope.nvim"}, --telescope y dependencia
		{ src="https://github.com/goolord/alpha-nvim" },
		{ src="https://github.com/catppuccin/nvim", as = "catppuccin" },
		{ src = "https://github.com/barrettruth/live-server.nvim" }, -- html preview
		{ src = "https://github.com/twhlynch/notebook.nvim" }, -- jupyter notebook support
		{ src = "https://github.com/3rd/image.nvim" }, -- image rendering
})

local function safe_dofile(path)
	local ok, err = pcall(dofile, path)
	if not ok then vim.notify(("nvim: no se pudo cargar %s: %s"):format(path, err), vim.log.levels.WARN) end
end

local function safe_setup(mod, opts)
	local ok, lib = pcall(require, mod)
	if not ok then
		vim.notify(("nvim: plugin no disponible: %s"):format(mod), vim.log.levels.WARN)
		return
	end
	local setup_ok, err = pcall(lib.setup, opts or {})
	if not setup_ok then
		vim.notify(("nvim: fallo setup de %s: %s"):format(mod, err), vim.log.levels.WARN)
	end
end

safe_dofile(vim.fn.stdpath("config") .. "/alpha.lua")
local catppuccin_ok, catppuccin = pcall(require, "catppuccin")
if catppuccin_ok then
	catppuccin.setup({ transparent_background = true })
	pcall(vim.cmd, "colorscheme catppuccin")
else
	vim.notify("nvim: plugin no disponible: catppuccin", vim.log.levels.WARN)
end
safe_setup("image")
safe_setup("notebook")

local keymaps = {
		{{'n','v','x'}, '<leader>y', '"+y'}, -- copiar al portapapeles del sistema
		{{'n','v','x'}, '<leader>d', '"+d'}, -- cortar del portapapeles del sistema
		{{'n'}, '<Tab>', ':bnext<CR>'}, -- siguiente pestaña
		{{'n'}, '<leader>w', ':write<CR>'}, -- guardar archivo
		{{'n'}, '<leader>f', ':Telescope find_files<CR>'}, -- buscar archivos
		{{'n'}, '<leader>g', ':Telescope live_grep<CR>'}, -- buscar en archivos
		{{'n'}, '<leader>b', ':Telescope buffers<CR>'}, -- listar buffers
		{{'n'}, '<leader>r', ':Telescope oldfiles<CR>'}, -- listar recent
		{{'n'}, '<leader>z', ':set wrap!<CR>'}, -- break lines to fit screen
	   {{'v'}, 'J', ":m '>+1<CR>gv=gv"}, --mv lines
		{{'v'}, 'K', ":m '<-2<CR>gv=gv"},
		{{'n'}, 'n', 'nzzzv'}, --better next in lists
		{{'n'}, 'N', 'nzzzv'},
		{{'n'}, '<leader>l', ':LiveServerToggle<CR>'}, -- live preview
}

for _, k in ipairs(keymaps) do
	vim.keymap.set(k[1], k[2], k[3])
end

-- jupyter notebook quick actions
-- ja crear celda py
-- jt crear celda md
-- jd borrar celda
-- jx ejecutar celda
-- jX ejecutar todas las celdas
