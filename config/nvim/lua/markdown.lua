-- ==========================================================
-- Markdown con vista previa dentro de Neovim (render-markdown.nvim)
-- Títulos, listas, tablas, casillas, citas y bloques de código se dibujan
-- con la paleta del tema mientras lees; la línea donde está el cursor se
-- muestra como texto normal para poder editarla.
--
--   <leader>mp   activar / desactivar la vista previa
--
-- Usa los analizadores de Markdown que ya trae Neovim (no necesita
-- nvim-treesitter). Los iconos salen de la fuente Nerd (JetBrains Mono).
-- ==========================================================

vim.pack.add({
    {
        src = "https://github.com/MeanderingProgrammer/render-markdown.nvim",
        name = "render-markdown",
    },
})

require("render-markdown").setup({
    file_types = { "markdown" },
    -- Vista previa en modo normal y de comandos; al escribir se ve el texto
    render_modes = { "n", "c", "t" },
    heading = {
        -- Sin fondo de ancho completo: solo el ancho del título
        width = "block",
        left_pad = 1,
        right_pad = 2,
    },
    code = {
        width = "block",
        left_pad = 2,
        right_pad = 2,
        border = "thin",
    },
    bullet = { icons = { "●", "○", "◆", "◇" } },
    checkbox = {
        unchecked = { icon = "󰄱 " },
        checked = { icon = "󰄵 " },
    },
})

-- Resaltado de sintaxis con tree-sitter en los archivos Markdown
vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    callback = function(args)
        pcall(vim.treesitter.start, args.buf)
        -- Párrafos largos partidos en la ventana, sin cortar palabras
        vim.opt_local.wrap = true
        vim.opt_local.linebreak = true
    end,
})

vim.keymap.set("n", "<leader>mp", "<cmd>RenderMarkdown toggle<cr>", {
    desc = "Markdown: vista previa (activar / desactivar)",
})
