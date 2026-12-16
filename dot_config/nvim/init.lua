-- Base https://github.com/nvim-lua/kickstart.nvim

-- [[ Leader key ]]
vim.g.mapleader = ','

-- [[ Install `lazy.nvim` plugin manager ]]
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system {
    'git',
    'clone',
    '--filter=blob:none',
    'https://github.com/folke/lazy.nvim.git',
    '--branch=stable', -- latest stable release
    lazypath,
  }
end
vim.opt.rtp:prepend(lazypath)

-- [[ Configure plugins ]]
require('lazy').setup({
  {
    'rktjmp/lush.nvim',
    priority = 1000,
  },
  {
    'metalelf0/jellybeans-nvim',
    priority = 1000,
    config = function()
      vim.cmd.colorscheme 'jellybeans-nvim'
    end,
  },
  -- Fuzzy Finder (files, lsp, etc)
  {
    'nvim-telescope/telescope.nvim',
    branch = '0.1.x',
    dependencies = {
      'nvim-lua/plenary.nvim',
      -- Fuzzy Finder Algorithm which requires local dependencies to be built.
      -- Only load if `make` is available. Make sure you have the system
      -- requirements installed.
      {
        'nvim-telescope/telescope-fzf-native.nvim',
        -- NOTE: If you are having trouble with this installation,
        --       refer to the README for telescope-fzf-native for more instructions.
        build = 'make',
        cond = function()
          return vim.fn.executable 'make' == 1
        end,
      },
    },
  },
  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    lazy = false,
    dependencies = {
      { 'nvim-treesitter/nvim-treesitter-textobjects', branch = 'main' },
    },
    build = ':TSUpdate',
  },
  { "RRethy/nvim-treesitter-endwise" },
  {
    "nvim-tree/nvim-tree.lua",
    version = "*",
    lazy = false,
    config = function()
      require("nvim-tree").setup {
        sort =  {
          sorter = 'case_sensitive',
        },
        renderer = {
          group_empty = true,
        },
        filters = {
          dotfiles = false,
          git_ignored = false,
        },
      }
    end,
  },
  {
    'hrsh7th/nvim-cmp',
    event = 'InsertEnter',
    dependencies = {
      'hrsh7th/cmp-nvim-lsp',
      'hrsh7th/cmp-buffer',
      'hrsh7th/cmp-path',
      'hrsh7th/cmp-vsnip',
      'hrsh7th/cmp-cmdline',
      'hrsh7th/vim-vsnip',
    },
    config = function()
      local cmp = require("cmp")
      local has_words_before = function()
        if vim.api.nvim_buf_get_option(0, "buftype") == "prompt" then return false end
        local line, col = unpack(vim.api.nvim_win_get_cursor(0))
        return col ~= 0 and vim.api.nvim_buf_get_text(0, line-1, 0, line-1, col, {})[1]:match("^%s*$") == nil
      end
      cmp.setup({
        snippet = {
          expand = function(args)
            vim.fn["vsnip#anonymous"](args.body)
          end,
        },
        sources = {
          { name = "nvim_lsp", group_index = 1 },
          { name = "path", group_index = 1 },
          { name = "buffer", group_index = 2 },
        },
        mapping = cmp.mapping.preset.insert({
          ["<Tab>"] = cmp.mapping(vim.schedule_wrap(function(fallback)
            if cmp.visible() and has_words_before() then
              cmp.select_next_item({ behavior = cmp.SelectBehavior.Select })
            elseif vim.fn["vsnip#jumpable"](1) == 1 then
              vim.api.nvim_feedkeys(vim.keycode("<Plug>(vsnip-jump-next)"), "", false)
            else
              fallback()
            end
          end), { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_prev_item({ behavior = cmp.SelectBehavior.Select })
            elseif vim.fn["vsnip#jumpable"](-1) == 1 then
              vim.api.nvim_feedkeys(vim.keycode("<Plug>(vsnip-jump-prev)"), "", false)
            else
              fallback()
            end
          end, { "i", "s" }),
          ["<C-p>"] = cmp.mapping.select_prev_item(),
          ["<C-n>"] = cmp.mapping.select_next_item(),
          ['<C-l>'] = cmp.mapping.complete(),
          ['<C-e>'] = cmp.mapping.abort(),
          ["<CR>"] = cmp.mapping.confirm { select = false },
        }),
        experimental = {
          ghost_text = true,
        },
      })
    end,
  },
  { 'neovim/nvim-lspconfig' },
  { 'mason-org/mason.nvim', opts = {} },
  {
    'mason-org/mason-lspconfig.nvim',
    dependencies = { 'mason-org/mason.nvim', 'neovim/nvim-lspconfig' },
    opts = {
      ensure_installed = { 'gopls' },
      automatic_enable = true,
    },
  },
  { "m4xshen/autoclose.nvim" },
  {
    "cappyzawa/trim.nvim",
    opts = {
      trim_on_write = true,
      trim_trailing = true,
    }
  },
  { 'numToStr/Comment.nvim', opts = {} },
  { url = 'https://codeberg.org/andyg/leap.nvim.git' },
  {
    'kylechui/nvim-surround',
    version = "*",
    event = "VeryLazy",
    config = function()
      require("nvim-surround").setup({
      })
    end
  },
  {
    "nvim-neotest/neotest",
    lazy = true,
    dependencies = {
      "nvim-neotest/nvim-nio",
      "nvim-lua/plenary.nvim",
      "antoinemadec/FixCursorHold.nvim",
      "olimorris/neotest-rspec",
      { "fredrikaverpil/neotest-golang", version = "*" },
    }
  },
  { "vim-ruby/vim-ruby" },
  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    ---@module "ibl"
    ---@type ibl.config
    opts = function()
      require("ibl").setup({
        indent = {
          char = "|",
        },
        scope = {
          enabled = true,
          show_start = true,
          show_end = true,
          highlight = "Function"
        }
      })
    end
  },
  {
    "nvim-pack/nvim-spectre",
    dependencies = {
      "nvim-lua/plenary.nvim",
      keys = {
        { "<leader>S", "<cmd>Spectre<CR>", desc = "Toggle Spectre (file-wise search and replace)" },
      }
    }
  },
  {
    "lewis6991/gitsigns.nvim"
  }
})

-- [[ Setting options ]]
vim.wo.number = true
vim.wo.signcolumn = 'yes'
vim.opt.mouse = 'a'
vim.opt.breakindent = true
vim.opt.cursorline = true
vim.opt.undofile = true
vim.opt.updatetime = 250
vim.opt.timeoutlen = 300
vim.opt.completeopt = 'menuone,noselect'
vim.opt.wrap = false
vim.opt.termguicolors = true
vim.opt.whichwrap = "b,s,h,l,[,],<,>"
vim.opt.backspace = "indent,eol,start"
vim.opt.wildignore = { '*/.git/*', '*/.bundle/*', '*/node_modules/*', '*/tmp/*' }

-- Tab
vim.opt.autoindent = true
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true

-- Search
vim.opt.incsearch = true
vim.opt.hlsearch = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.wrapscan = true

-- Clipboard
if vim.env.TERM == "xterm-rex" then
  vim.g.clipboard = "osc52"
end
vim.opt.clipboard = "unnamedplus"

-- [[ Keymap ]]
vim.keymap.set('n', '<Space>', 'jzz', { noremap = true, silent = true })
vim.keymap.set('i', 'jj', '<ESC>', { silent=true })
vim.keymap.set('n', '<Esc><Esc>', ':<C-u>set nohlsearch<Return>')

-- Window
vim.keymap.set('n', '<leader>se', '<C-w>=')
vim.keymap.set('n', '<leader>sx', ':close<CR>')
vim.keymap.set('n', '<leader>sw', '<C-w>><C-w>><C-w>><C-w>><C-w>><C-w>><C-w>><C-w>>')
vim.keymap.set('n', '<leader>st', '<C-w><<C-w><<C-w><<C-w><<C-w><<C-w><<C-w><<C-w><')

-- Tab
vim.keymap.set('n', '<F5>', ':tabprevious<CR>')
vim.keymap.set('n', '<F6>', ':tabnext<CR>')
vim.keymap.set('n', 't', ':tabnew<CR>')
vim.keymap.set('n', 'T', ':tabclose<CR>')

-- Telescope
-- See `:help telescope.builtin`
vim.keymap.set('n', '<leader>?', require('telescope.builtin').oldfiles, { desc = '[?] Find recently opened files' })
vim.keymap.set('n', '<leader><space>', require('telescope.builtin').buffers, { desc = '[ ] Find existing buffers' })
vim.keymap.set('n', '<leader>/', function()
  -- You can pass additional configuration to telescope to change theme, layout, etc.
  require('telescope.builtin').current_buffer_fuzzy_find(require('telescope.themes').get_dropdown {
    winblend = 10,
    previewer = false,
  })
end, { desc = '[/] Fuzzily search in current buffer' })

local function telescope_live_grep_open_files()
  require('telescope.builtin').live_grep {
    grep_open_files = true,
    prompt_title = 'Live Grep in Open Files',
  }
end
vim.keymap.set('n', '<leader>f/', telescope_live_grep_open_files, { desc = '[F]ind [/] in Open Files' })
vim.keymap.set('n', '<leader>fs', require('telescope.builtin').builtin, { desc = '[F]ind [S]elect Telescope' })
vim.keymap.set('n', '<leader>gf', require('telescope.builtin').git_files, { desc = 'Search [G]it [F]iles' })
vim.keymap.set('n', '<leader>ff', require('telescope.builtin').find_files, { desc = '[F]ind [F]iles' })
vim.keymap.set('n', '<leader>fh', require('telescope.builtin').help_tags, { desc = '[F]ind [H]elp' })
vim.keymap.set('n', '<leader>fw', require('telescope.builtin').grep_string, { desc = '[F]ind current [W]ord' })
vim.keymap.set('n', '<leader>fg', require('telescope.builtin').live_grep, { desc = '[F]ind by [G]rep' })
vim.keymap.set('n', '<leader>fG', ':LiveGrepGitRoot<cr>', { desc = '[F]ind by [G]rep on Git Root' })
vim.keymap.set('n', '<leader>fd', require('telescope.builtin').diagnostics, { desc = '[F]ind [D]iagnostics' })
vim.keymap.set('n', '<leader>fr', require('telescope.builtin').resume, { desc = '[F]ind [R]esume' })
vim.keymap.set('n', '<leader>fb', require('telescope.builtin').buffers, { desc = '[F]ind [B]uffer' })

-- File type
vim.filetype.add({
  extension = {
    schema = 'ruby',
  }
})

-- nvim-tree
vim.keymap.set('n', '<F2>', ':NvimTreeToggle<CR>', { silent = true })

-- LSP
vim.diagnostic.config({ virtual_text = { current_line = true } })

-- neotest
vim.keymap.set('n', '<leader>rc', function ()
  require("neotest").run.run()
end, { desc = 'Run nearest test' })
vim.keymap.set('n', '<leader>rr', function ()
  require("neotest").run.run_last()
end, { desc = 'Run last test' })
vim.keymap.set('n', '<leader>rf', function ()
  require("neotest").run.run(vim.fn.expand("%"))
end, { desc = 'Run current file' })
vim.keymap.set('n', '<leader>rs', function ()
  require('neotest').summary.toggle()
end, { desc = 'Display summary' })
vim.keymap.set('n', '<leader>ro', function ()
  require('neotest').output.open({ enter = true })
end, { desc = 'Display output' })
vim.keymap.set('n', '<leader>rp', function ()
  require('neotest').output_panel.toggle()
end, { desc = 'Display output panel' })


-- [[ Plugins ]]
-- [[ Autoclose ]]
require("autoclose").setup()

-- [[ Telescope ]]
-- See `:help telescope` and `:help telescope.setup()`
require('telescope').setup {
  defaults = {
    -- Include hidden and gitignored files in live_grep / grep_string.
    -- Only `.git/` itself is excluded.
    vimgrep_arguments = {
      'rg',
      '--color=never',
      '--no-heading',
      '--with-filename',
      '--line-number',
      '--column',
      '--smart-case',
      '--hidden',
      '--no-ignore',
      '--glob',
      '!.git/',
    },
    preview = {
      treesitter = false,
    },
    mappings = {
      i = {
        ['<C-u>'] = false,
        ['<C-d>'] = false,
      },
    },
  },
  pickers = {
    -- find_files ignores vimgrep_arguments, so mirror the same policy here:
    -- include hidden and gitignored files, excluding only `.git/` itself.
    find_files = {
      hidden = true,
      no_ignore = true,
      file_ignore_patterns = { '^%.git/' },
    },
  },
}

-- Enable telescope fzf native, if installed
pcall(require('telescope').load_extension, 'fzf')

-- Telescope live_grep in git root
-- Function to find the git root directory based on the current buffer's path
local function find_git_root()
  -- Use the current buffer's path as the starting point for the git search
  local current_file = vim.api.nvim_buf_get_name(0)
  local current_dir
  local cwd = vim.fn.getcwd()
  -- If the buffer is not associated with a file, return nil
  if current_file == '' then
    current_dir = cwd
  else
    -- Extract the directory from the current file's path
    current_dir = vim.fn.fnamemodify(current_file, ':h')
  end

  -- Find the Git root directory from the current file's path
  local git_root = vim.fn.systemlist('git -C ' .. vim.fn.escape(current_dir, ' ') .. ' rev-parse --show-toplevel')[1]
  if vim.v.shell_error ~= 0 then
    print 'Not a git repository. Searching on current working directory'
    return cwd
  end
  return git_root
end

-- Custom live_grep function to search in git root
local function live_grep_git_root()
  local git_root = find_git_root()
  if git_root then
    require('telescope.builtin').live_grep {
      search_dirs = { git_root },
    }
  end
end

vim.api.nvim_create_user_command('LiveGrepGitRoot', live_grep_git_root, {})


-- Treesitter
require('nvim-treesitter').install({ 'go', 'lua', 'tsx', 'javascript', 'typescript', 'ruby', 'bash', 'markdown', 'markdown_inline' })

-- Enable treesitter highlighting via Neovim built-in
vim.api.nvim_create_autocmd('FileType', {
  callback = function(args)
    if vim.bo[args.buf].filetype ~= '' then
      pcall(vim.treesitter.start, args.buf)
    end
  end,
})

-- Textobjects
require('nvim-treesitter-textobjects').setup({
  select = {
    enable = true,
    lookahead = true,
    keymaps = {
      ['aa'] = '@parameter.outer',
      ['ia'] = '@parameter.inner',
      ['af'] = '@function.outer',
      ['if'] = '@function.inner',
      ['ac'] = '@class.outer',
      ['ic'] = '@class.inner',
    },
  },
  move = {
    enable = true,
    set_jumps = true,
    goto_next_start = {
      [']m'] = '@function.outer',
      [']]'] = '@class.outer',
    },
    goto_next_end = {
      [']M'] = '@function.outer',
      [']['] = '@class.outer',
    },
    goto_previous_start = {
      ['[m'] = '@function.outer',
      ['[['] = '@class.outer',
    },
    goto_previous_end = {
      ['[M'] = '@function.outer',
      ['[]'] = '@class.outer',
    },
  },
  swap = {
    enable = true,
    swap_next = {
      ['<leader>a'] = '@parameter.inner',
    },
    swap_previous = {
      ['<leader>A'] = '@parameter.inner',
    },
  },
})

-- [[ Configure LSP ]]
local capabilities = require('cmp_nvim_lsp').default_capabilities()

vim.lsp.config('*', {
  capabilities = capabilities,
  root_markers = { '.git' },
})

vim.lsp.config('gopls', {
  cmd = { 'gopls' },
  filetypes = { 'go', 'gomod', 'gowork', 'gotmpl' },
  root_markers = { 'go.work', 'go.mod', '.git' },
  settings = {
    gopls = {
      gofumpt = true,
      staticcheck = true,
      usePlaceholders = true,
      completeUnimported = true,
      semanticTokens = true,
      hoverKind = 'FullDocumentation',
      analyses = {
        unusedparams = true,
        shadow = true,
        nilness = true,
      },
      hints = {
        assignVariableTypes = true,
        parameterNames = true,
        compositeLiterals = true,
        functionTypeParameters = true,
      },
    },
  },
})

vim.lsp.enable('gopls')

vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(ev)
    local buf = ev.buf
    local map = function(lhs, rhs, desc)
      vim.keymap.set('n', lhs, rhs, { buffer = buf, desc = 'LSP: ' .. desc })
    end
    map('gf', function() vim.lsp.buf.format({ async = false }) end, 'Format')
    map('ge', vim.diagnostic.open_float, 'Diagnostic Float')
    map(']d', function() vim.diagnostic.jump({ count = 1, float = true }) end, 'Next Diagnostic')
    map('[d', function() vim.diagnostic.jump({ count = -1, float = true }) end, 'Prev Diagnostic')
  end,
})

vim.api.nvim_create_autocmd('BufWritePre', {
  pattern = '*.go',
  callback = function(ev)
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = ev.buf, name = 'gopls' })) do
      local params = vim.lsp.util.make_range_params(0, client.offset_encoding)
      params.context = { only = { 'source.organizeImports' }, diagnostics = {} }
      local response = client:request_sync('textDocument/codeAction', params, 2000, ev.buf)
      for _, action in ipairs(response and response.result or {}) do
        if action.edit then
          vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding)
        end
      end
    end
    vim.lsp.buf.format({ bufnr = ev.buf, name = 'gopls', async = false, timeout_ms = 2000 })
  end,
})

-- [[ Leap.nvim ]]
vim.keymap.set({'n', 'x', 'o'}, 's', '<Plug>(leap)')
vim.keymap.set('n', 'S', '<Plug>(leap-from-window)')

-- [[ Neotest ]]
require("neotest").setup({
  adapters = {
    require("neotest-golang")({
      runner = "gotestsum",
      go_test_args = { "-v", "-count=1" },
    }),
    require("neotest-rspec")({
      rspec_cmd = function()
        -- This is a hack to get the RSpec command to work with Docker Compose.
        -- Read the container name for running RSpec (default is `rails`).
        -- To customize, create a `neotest.conf` file in the `tmp` directory of each project and set the container name (e.g., `web`).
        local container_name = "rails"
        local file = io.open("tmp/neotest.conf", "r")
        if file then
          container_name = file:read("*all")
          container_name = container_name:gsub("[\n\r]", "")
          file:close()
        end

        return vim.iter({
          "docker",
          "compose",
          "exec",
          "-i",
          container_name,
          "rspec",
          "-f",
          "json",
          "-o",
          "log/rspec.output",
        }):flatten():totable()
      end,

      transform_spec_path = function(path)
        local prefix = require('neotest-rspec').root(path)
        return string.sub(path, string.len(prefix) + 2, -1)
      end,

      results_path = "log/rspec.output",
      formatter = "json"
    }),
  },
  output_panel = {
    open = 'botright vsplit'
  },
})
