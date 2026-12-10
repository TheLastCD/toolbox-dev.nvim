local M = {}

function M.source()
  local ok, toolbox_compile = pcall(require, "toolbox_compile")
  if not ok then
    return function(_, _)
      return {}
    end
  end

  return function(ctx, callback)
    callback(toolbox_compile.complete(ctx.input or ""))
  end
end

function M.setup()
  local ok, wilder = pcall(require, "wilder")
  if not ok then
    return false
  end

  wilder.set_option("use_python_remote_plugin", 0)
  wilder.set_option("pipeline", {
    wilder.branch(
      wilder.cmdline_pipeline({
        fuzzy = 1,
      }),
      wilder.search_pipeline()
    ),
  })
  return true
end

return M
