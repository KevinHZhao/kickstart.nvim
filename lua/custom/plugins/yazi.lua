vim.pack.add {"https://github.com/mikavilpas/yazi.nvim"}

-- (Obtain yazi.nvim and its dependencies using your preferred method first)
--
-- Next, map a key to open yazi.nvim
vim.keymap.set("n", "\\", function()
  require("yazi").yazi()
end)

-- 👇 if you use `open_for_directories=true`, this is recommended.
--
-- mark netrw as loaded so it's not loaded at all.
-- More details: https://github.com/mikavilpas/yazi.nvim/issues/802
vim.g.loaded_netrwPlugin = 1
vim.api.nvim_create_autocmd("UIEnter", {
  callback = function()
    require("yazi").setup({
      open_for_directories = true,
    })
  end,
})

local pending_tab_path

local function open_file_in_tab(path)
  local target = vim.fn.fnamemodify(path, ":p")

  for _, tabpage in ipairs(vim.api.nvim_list_tabpages()) do
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tabpage)) do
      local buffer_path = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
      if buffer_path ~= "" and vim.fn.fnamemodify(buffer_path, ":p") == target then
        vim.api.nvim_set_current_tabpage(tabpage)
        vim.api.nvim_set_current_win(win)
        return
      end
    end
  end

  vim.cmd("tabedit " .. vim.fn.fnameescape(target))
end

require("yazi").setup {
  -- Also:
  -- - use e.g. `open_file_in_tab = false` to disable a keymap
  -- - you can customize only some of the keymaps (not all of them)
  -- - you can opt out of all keymaps by setting `keymaps = false`
  keymaps = {
    show_help = "<f1>",
    open_file_in_vertical_split = "|",
    open_file_in_horizontal_split = "-",
    -- The `t` binding is handled by Yazi's manager-mode keymap so it
    -- remains available when typing in Yazi prompts.
    open_file_in_tab = false,
    grep_in_directory = "<c-s>",
    replace_in_directory = "<c-g>",
    cycle_open_buffers = "<tab>",
    copy_relative_path_to_selected_files = "<c-y>",
    send_to_quickfix_list = "<c-q>",
    change_working_directory = "<c-\\>",
    open_and_pick_window = "<c-o>",
  },
  forwarded_dds_events = { "nvim-cycle-buffer", "nvim-open-file-in-tab" },
  hooks = {
    yazi_closed_successfully = function()
      if not pending_tab_path then return end

      local path = pending_tab_path
      pending_tab_path = nil
      open_file_in_tab(path)
    end,
  },
}

vim.api.nvim_create_autocmd("User", {
  pattern = "YaziDDSCustom",
  callback = function(event)
    if event.data.type ~= "nvim-open-file-in-tab" then return end

    local path = event.data.raw_data
    if path == "" then return end

    -- Yazi's shell placeholder may arrive quoted; Ex treats quotes as literal path chars.
    local quote = path:sub(1, 1)
    if (quote == '"' or quote == "'") and path:sub(-1) == quote then
      path = path:sub(2, -2)
    end
    path = vim.fn.fnamemodify(path, ":p")

    if vim.fn.isdirectory(path) == 1 then return end

    local context = require("yazi").active_contexts:current()
    if context and context.api then
      pending_tab_path = path
      context.api:emit_to_yazi({ "quit" })
    else
      open_file_in_tab(path)
    end
  end,
})
