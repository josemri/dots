vim.cmd 'set nu rnu ts=3 sw=3 nowrap so=5 udf'
vim.g.mapleader = ' '

local gh = 'https://github.com/'
vim.pack.add { gh..'nvim-lua/plenary.nvim', 
					gh..'nvim-telescope/telescope.nvim', 
					gh..'goolord/alpha-nvim', 
					gh..'catppuccin/nvim' }

dofile(vim.fn.stdpath 'config' .. '/alpha.lua')
require('catppuccin').setup { transparent_background = true }
vim.cmd 'colo catppuccin'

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
}

for _, k in ipairs(keymaps) do
	vim.keymap.set(k[1], k[2], k[3])
end
