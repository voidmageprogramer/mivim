-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- Helpers Go: guardan, ejecutan en el directorio del paquete y reportan en quickfix.
local function go_pkg_dir()
  local file = vim.api.nvim_buf_get_name(0)
  return vim.fs.dirname(file)
end

local function go_qf_run(cmd, title, ok_msg)
  if vim.fn.executable("go") == 0 then
    vim.notify(title .. ": no se encontro 'go' en el PATH", vim.log.levels.ERROR)
    return
  end

  vim.cmd("silent! update")

  local dir = go_pkg_dir()
  vim.notify(title .. ": ejecutando...", vim.log.levels.INFO)

  vim.system(cmd, { cwd = dir, text = true }, function(res)
    vim.schedule(function()
      local raw = {}
      for _, s in ipairs({ res.stdout, res.stderr }) do
        if s and s ~= "" then
          for line in s:gmatch("[^\r\n]+") do
            raw[#raw + 1] = line
          end
        end
      end

      local lines = {}
      for _, line in ipairs(raw) do
        local relfile, lnum, col, msg = line:match("^%.?[/\\]?([^:]+):(%d+):(%d+):%s*(.*)$")
        if relfile then
          lines[#lines + 1] = dir .. "/" .. relfile .. ":" .. lnum .. ":" .. col .. ": " .. msg
        else
          local relfile2, lnum2, msg2 = line:match("^%.?[/\\]?([^:]+):(%d+):%s*(.*)$")
          if relfile2 then
            lines[#lines + 1] = dir .. "/" .. relfile2 .. ":" .. lnum2 .. ":1: " .. msg2
          end
        end
      end

      vim.fn.setqflist({}, " ", { title = title, lines = lines, efm = "%f:%l:%c: %m" })
      local items = vim.fn.getqflist()

      if #items == 0 then
        if res.code == 0 then
          vim.notify(ok_msg, vim.log.levels.INFO)
        else
          vim.notify(title .. ": fallo (code " .. res.code .. ")\n" .. table.concat(raw, "\n"), vim.log.levels.ERROR)
        end
      else
        vim.cmd("copen")
        vim.notify((title .. ": %d problema(s)"):format(#items), vim.log.levels.WARN)
      end
    end)
  end)
end

local function go_vet()
  go_qf_run({ "go", "vet", "." }, "go vet", "go vet: sin problemas")
end

local function go_build()
  go_qf_run({ "go", "build", "." }, "go build", "go build: compilacion exitosa")
end

local function go_run()
  if vim.fn.executable("go") == 0 then
    vim.notify("go run: no se encontro 'go' en el PATH", vim.log.levels.ERROR)
    return
  end

  vim.cmd("silent! update")

  local dir = go_pkg_dir()
  vim.cmd("botright 12split")
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_win_set_buf(0, buf)
  vim.fn.termopen({ "go", "run", "." }, { cwd = dir })
  vim.cmd("startinsert")
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("go-keymaps", { clear = true }),
  pattern = "go",
  callback = function(ev)
    local opts = { buffer = ev.buf }
    vim.keymap.set("n", "<F3>", go_vet, vim.tbl_extend("force", opts, { desc = "go vet (paquete actual)" }))
    vim.keymap.set("i", "<F3>", function()
      vim.cmd("stopinsert")
      go_vet()
    end, vim.tbl_extend("force", opts, { desc = "go vet (paquete actual)" }))

    vim.keymap.set("n", "\\rc", go_build, vim.tbl_extend("force", opts, { desc = "Go: guardar y compilar" }))
    vim.keymap.set("i", "\\rc", function()
      vim.cmd("stopinsert")
      go_build()
    end, vim.tbl_extend("force", opts, { desc = "Go: guardar y compilar" }))

    vim.keymap.set("n", "\\rr", go_run, vim.tbl_extend("force", opts, { desc = "Go: guardar y ejecutar" }))
    vim.keymap.set("i", "\\rr", function()
      vim.cmd("stopinsert")
      go_run()
    end, vim.tbl_extend("force", opts, { desc = "Go: guardar y ejecutar" }))
  end,
})

-- Helpers Rust: compilan/ejecutan con cargo desde la raiz del proyecto (Cargo.toml).
local function rust_root()
  local root = vim.fs.root(0, "Cargo.toml")
  if root then return root end
  return vim.fs.dirname(vim.api.nvim_buf_get_name(0))
end

local function rust_check(cmd, title, ok_msg)
  if vim.fn.executable("cargo") == 0 then
    vim.notify(title .. ": no se encontro 'cargo' en el PATH", vim.log.levels.ERROR)
    return
  end

  vim.cmd("silent! update")

  local dir = rust_root()
  vim.notify(title .. ": ejecutando...", vim.log.levels.INFO)

  vim.system(cmd, { cwd = dir, text = true }, function(res)
    vim.schedule(function()
      local raw = {}
      for _, s in ipairs({ res.stdout, res.stderr }) do
        if s and s ~= "" then
          for line in s:gmatch("[^\r\n]+") do
            raw[#raw + 1] = line
          end
        end
      end

      local lines = {}
      for _, line in ipairs(raw) do
        local relfile, lnum, col, msg = line:match("^(.-):(%d+):(%d+):%s*(.*)$")
        if relfile then
          local path = relfile:match("^/") and relfile or (dir .. "/" .. relfile)
          lines[#lines + 1] = path .. ":" .. lnum .. ":" .. col .. ": " .. msg
        end
      end

      vim.fn.setqflist({}, " ", { title = title, lines = lines, efm = "%f:%l:%c: %m" })
      local items = vim.fn.getqflist()

      if #items == 0 then
        if res.code == 0 then
          vim.notify(ok_msg, vim.log.levels.INFO)
        else
          vim.notify(title .. ": fallo (code " .. res.code .. ")\n" .. table.concat(raw, "\n"), vim.log.levels.ERROR)
        end
      else
        vim.cmd("copen")
        vim.notify((title .. ": %d problema(s)"):format(#items), vim.log.levels.WARN)
      end
    end)
  end)
end

local function rust_build()
  rust_check({ "cargo", "build" }, "cargo build", "cargo build: compilacion exitosa")
end

local function rust_run()
  if vim.fn.executable("cargo") == 0 then
    vim.notify("cargo run: no se encontro 'cargo' en el PATH", vim.log.levels.ERROR)
    return
  end

  vim.cmd("silent! update")

  local dir = rust_root()
  vim.cmd("botright 12split")
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_win_set_buf(0, buf)
  vim.fn.termopen({ "cargo", "run" }, { cwd = dir })
  vim.cmd("startinsert")
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("rust-keymaps", { clear = true }),
  pattern = "rust",
  callback = function(ev)
    local opts = { buffer = ev.buf }
    vim.keymap.set("n", "\\rc", rust_build, vim.tbl_extend("force", opts, { desc = "Rust: guardar y compilar" }))
    vim.keymap.set("i", "\\rc", function()
      vim.cmd("stopinsert")
      rust_build()
    end, vim.tbl_extend("force", opts, { desc = "Rust: guardar y compilar" }))

    vim.keymap.set("n", "\\rr", rust_run, vim.tbl_extend("force", opts, { desc = "Rust: guardar y ejecutar" }))
    vim.keymap.set("i", "\\rr", function()
      vim.cmd("stopinsert")
      rust_run()
    end, vim.tbl_extend("force", opts, { desc = "Rust: guardar y ejecutar" }))
  end,
})
