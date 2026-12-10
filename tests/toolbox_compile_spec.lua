local toolbox_compile = require("toolbox_compile")

local function assert_equal(actual, expected, message)
  if actual ~= expected then
    error((message or "assertion failed") .. ": expected " .. vim.inspect(expected) .. ", got " .. vim.inspect(actual))
  end
end

toolbox_compile.setup({ container = "dev", build_dir = "out" })
assert_equal(toolbox_compile.build_script("make", { "-j4" }), "make '-j4'", "make command")
assert_equal(toolbox_compile.build_script("scons", { "-j4" }), "scons '-j4'", "scons command")

local cmake = toolbox_compile.build_script("cmake", { "-GNinja" })
assert_equal(cmake, "cmake -S . -B 'out' '-GNinja' && cmake --build 'out'", "cmake command")

local cmd_default = toolbox_compile.toolbox_command("make", { "-j2" })
assert_equal(vim.inspect(cmd_default), vim.inspect({ "toolbox", "run", "--container", "dev", "bash", "-lc", "make '-j2'" }), "default container")

local cmd_override = toolbox_compile.toolbox_command("make", { "-j2" }, "custom")
assert_equal(vim.inspect(cmd_override), vim.inspect({ "toolbox", "run", "--container", "custom", "bash", "-lc", "make '-j2'" }), "override container")

local original_systemlist = vim.fn.systemlist
vim.fn.systemlist = function(_)
  return {
    "CONTAINER ID  CONTAINER NAME  CREATED",
    "1234abcd      devbox          now",
    "9876ffff      ci-env          now",
  }
end

local container, args = toolbox_compile.extract_container_and_args({ "devbox", "-j8", "clean" })
assert_equal(container, "devbox", "container extracted")
assert_equal(vim.inspect(args), vim.inspect({ "-j8", "clean" }), "build args after container extraction")

local container2, args2 = toolbox_compile.extract_container_and_args({ "-j8", "clean" })
assert_equal(container2, nil, "non-container first arg")
assert_equal(vim.inspect(args2), vim.inspect({ "-j8", "clean" }), "build args preserved without container")

vim.fn.systemlist = original_systemlist

local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")
vim.fn.writefile({ "project(foo-bar)," }, dir .. "/CMakeLists.txt")
assert_equal(toolbox_compile.detect(dir), "cmake", "cmake detection")
print("toolbox_compile tests passed")
