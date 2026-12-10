local M = {}

M.defaults = {
  container = nil,
  build_dir = "build",
  float = true,
  float_width = 0.8,
  float_height = 0.7,
  close_on_success = false,
  cmake_args = {},
  make_args = {},
  scons_args = {},
}

M.config = vim.deepcopy(M.defaults)

local function file_exists(path)
  return vim.fn.filereadable(path) == 1
end

local function shell_join(args)
  local out = {}
  for _, arg in ipairs(args or {}) do
    table.insert(out, vim.fn.shellescape(tostring(arg)))
  end
  return table.concat(out, " ")
end

local function starts_with(s, prefix)
  return s:sub(1, #prefix) == prefix
end

local function list_toolbox_containers()
  if vim.fn.executable("toolbox") ~= 1 then
    return {}
  end

  local lines = vim.fn.systemlist({ "toolbox", "list", "--containers" })
  if not lines then
    return {}
  end

  local containers = {}
  local seen = {}
  for _, line in ipairs(lines) do
    local trimmed = vim.trim(line)
    if trimmed ~= "" and not starts_with(trimmed, "CONTAINER ID") and not starts_with(trimmed, "---") then
      local cols = vim.split(trimmed, "%s+", { trimempty = true })
      local name = cols[2] or cols[1]
      if name and name ~= "" and not seen[name] then
        seen[name] = true
        table.insert(containers, name)
      end
    end
  end

  table.sort(containers)
  return containers
end

function M.extract_container_and_args(args)
  local out_args = vim.deepcopy(args or {})
  local candidate = out_args[1]
  if not candidate or candidate == "" then
    return nil, out_args
  end

  for _, name in ipairs(list_toolbox_containers()) do
    if name == candidate then
      table.remove(out_args, 1)
      return candidate, out_args
    end
  end

  return nil, out_args
end

function M.detect(cwd)
  cwd = cwd or vim.fn.getcwd()
  if file_exists(cwd .. "/CMakeLists.txt") then
    return "cmake"
  elseif file_exists(cwd .. "/Makefile") or file_exists(cwd .. "/makefile") or file_exists(cwd .. "/GNUmakefile") then
    return "make"
  elseif file_exists(cwd .. "/SConstruct") or file_exists(cwd .. "/SConscript") then
    return "scons"
  end
  return nil
end

function M.build_script(method, extra_args)
  method = tostring(method):lower()
  local cmake_args = vim.list_extend(vim.deepcopy(M.config.cmake_args), extra_args or {})
  local make_args = vim.list_extend(vim.deepcopy(M.config.make_args), extra_args or {})
  local scons_args = vim.list_extend(vim.deepcopy(M.config.scons_args), extra_args or {})

  if method == "cmake" then
    local configure = string.format(
      "cmake -S . -B %s%s",
      vim.fn.shellescape(M.config.build_dir),
      #cmake_args > 0 and " " .. shell_join(cmake_args) or ""
    )
    local build = string.format("cmake --build %s", vim.fn.shellescape(M.config.build_dir))
    return configure .. " && " .. build
  elseif method == "make" then
    return "make" .. (#make_args > 0 and " " .. shell_join(make_args) or "")
  elseif method == "scons" then
    return "scons" .. (#scons_args > 0 and " " .. shell_join(scons_args) or "")
  end

  error("Unknown build method: " .. tostring(method))
end

function M.toolbox_command(method, extra_args, container)
  local cmd = { "toolbox", "run" }
  local selected_container = container
  if not selected_container or selected_container == "" then
    selected_container = M.config.container
  end
  if selected_container and selected_container ~= "" then
    vim.list_extend(cmd, { "--container", selected_container })
  end
  vim.list_extend(cmd, { "bash", "-lc", M.build_script(method, extra_args) })
  return cmd
end

local function open_float()
  local width = math.floor(vim.o.columns * M.config.float_width)
  local height = math.floor(vim.o.lines * M.config.float_height)
  local row = math.floor((vim.o.lines - height) / 2)
  local col = math.floor((vim.o.columns - width) / 2)

  local buf = vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = "rounded",
    title = " Toolbox compile ",
    title_pos = "center",
  })
  vim.api.nvim_set_option_value("winblend", 0, { win = win })
  vim.api.nvim_buf_set_keymap(buf, "t", "q", "<C-\\><C-n>:close<CR>", { silent = true, noremap = true })
  vim.api.nvim_buf_set_keymap(buf, "n", "q", "<Cmd>close<CR>", { silent = true, noremap = true })
  return buf, win
end

function M.complete(arg_lead, cmd_line)
  local candidates = { "cmake", "make", "scons" }

  if not cmd_line or cmd_line == "" then
    local out = {}
    for _, candidate in ipairs(candidates) do
      if candidate:find(arg_lead, 1, true) == 1 then
        table.insert(out, candidate)
      end
    end
    return out
  end

  local words = {}
  for word in cmd_line:gmatch("%S+") do
    table.insert(words, word)
  end

  if #words == 0 then
    return candidates
  end

  local user_args_count = math.max(#words - 1, 0)
  local trailing_space = cmd_line:find("%s$") ~= nil
  local current_arg_index = trailing_space and (user_args_count + 1) or user_args_count

  if current_arg_index <= 1 then
    local out = {}
    for _, candidate in ipairs(candidates) do
      if candidate:find(arg_lead, 1, true) == 1 then
        table.insert(out, candidate)
      end
    end
    return out
  elseif current_arg_index == 2 then
    local containers = list_toolbox_containers()
    local out = {}
    for _, container in ipairs(containers) do
      if arg_lead == "" or container:find(arg_lead, 1, true) == 1 then
        table.insert(out, container)
      end
    end
    return out
  end

  return {}
end

function M.compile(opts)
  opts = opts or {}
  local method = opts.method
  local container = opts.container
  local cwd = opts.cwd or vim.fn.getcwd()

  if vim.fn.executable("toolbox") ~= 1 then
    vim.notify("toolbox is not installed or is not in PATH", vim.log.levels.ERROR)
    return
  end

  if not method or method == "" then
    method = M.detect(cwd)
  end
  if not method then
    vim.notify("Could not detect CMakeLists.txt, Makefile, or SConstruct", vim.log.levels.ERROR)
    return
  end

  method = tostring(method):lower()
  if not vim.tbl_contains({ "cmake", "make", "scons" }, method) then
    vim.notify("Unsupported build method: " .. method, vim.log.levels.ERROR)
    return
  end

  local cmd
  local ok, err = pcall(M.toolbox_command, method, opts.args, container)
  if not ok then
    vim.notify(err, vim.log.levels.ERROR)
    return
  end
  cmd = err

  local buf
  if M.config.float then
    buf = open_float()
  else
    vim.cmd("split")
    buf = vim.api.nvim_get_current_buf()
  end

  local selected_container = container
  if not selected_container or selected_container == "" then
    selected_container = M.config.container
  end
  local title = (selected_container and ("toolbox:" .. selected_container) or "toolbox") .. " - " .. method
  vim.api.nvim_buf_set_name(buf, title)

  vim.fn.termopen(cmd, {
    cwd = cwd,
    on_exit = function(_, exit_code, _)
      local level = exit_code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR
      vim.schedule(function()
        vim.notify((exit_code == 0 and "Build succeeded" or "Build failed") .. " (" .. method .. ")", level)
        if exit_code == 0 and M.config.close_on_success then
          pcall(vim.api.nvim_win_close, 0, true)
        end
      end)
    end,
  })
  vim.cmd("startinsert")
end

function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts or {})
end

return M
