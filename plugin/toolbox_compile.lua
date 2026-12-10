if vim.g.loaded_toolbox_compile then
  return
end
vim.g.loaded_toolbox_compile = 1

local toolbox_compile = require("toolbox_compile")

_G.ToolboxCompileComplete = function(arg_lead)
  return toolbox_compile.complete(arg_lead, vim.fn.getcmdline())
end

vim.api.nvim_create_user_command("ToolboxCompile", function(opts)
  local args = opts.fargs
  local method = table.remove(args, 1)
  local container, build_args = toolbox_compile.extract_container_and_args(args)
  toolbox_compile.compile({ method = method, container = container, args = build_args })
end, {
  nargs = "*",
  complete = "customlist,v:lua.ToolboxCompileComplete",
  desc = "Compile: :ToolboxCompile <method> [container] [build args...]",
})

for _, method in ipairs({ "CMake", "Make", "SCons" }) do
  vim.api.nvim_create_user_command("Toolbox" .. method, function(opts)
    local container, build_args = toolbox_compile.extract_container_and_args(opts.fargs)
    toolbox_compile.compile({ method = method:lower(), container = container, args = build_args })
  end, {
    nargs = "*",
    desc = "Compile with " .. method .. ": [container] [build args...]",
  })
end
