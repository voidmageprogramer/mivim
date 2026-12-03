local M = {}

-- Equivalentes Rust de los snippets de Go/C-Support.
-- Los tabstops se manejan con el cursor final (como en go-snippets).
local snippets = {
  main       = { "fn main() {", "", "}" },
  func       = { "fn name() {", "", "}" },
  ["if"]     = { "if cond {", "", "}" },
  iferr      = { "if let Err(e) = result {", "\treturn Err(e);", "}" },
  ifelse     = { "if cond {", "", "} else {", "", "}" },
  ["elseif"] = { "} else if cond {", "", "}" },
  ["else"]   = { "else {", "", "}" },
  fori       = { "for i in 0..n {", "", "}" },
  forrange   = { "for v in items {", "", "}" },
  ["while"]  = { "while cond {", "", "}" },
  loop       = { "loop {", "", "}" },
  match      = { "match x {", "", "}" },
  ["case"]   = { "value => value," },
  block      = { "{", "", "}" },
  struct     = { "struct Name {", "\tfield: Type,", "}" },
  enum       = { "enum Name {", "\tVariant,", "}" },
  impl       = { "impl Name {", "", "}" },
  trait      = { "trait Name {", "\tfn method(&self);", "}" },
  printf     = { 'println!("{}", value);' },
  scanf      = {
    "let mut input = String::new();",
    "std::io::stdin().read_line(&mut input).unwrap();",
  },
  spawn      = { "std::thread::spawn(|| {", "", "});" },
  test       = { "#[test]", "fn test_name() {", "", "}" },
  bench      = {
    "fn bench_name() {",
    "\tlet start = std::time::Instant::now();",
    "",
    "\tprintln!(\"{:?}\", start.elapsed());",
    "}",
  },
  json       = { "serde_json::to_string(&value)?" },
  result     = { "fn name() -> Result<(), Box<dyn std::error::Error>> {", "", "}" },
  option     = { "let value: Option<i32> = Some(1);" },
  arc        = { "let value = std::sync::Arc::new(value);" },
  mutex      = { "let mu = std::sync::Mutex::new(());" },
  async      = { "async fn name() {", "", "}" },
  tokio      = { "#[tokio::main]", "async fn main() {", "", "}" },
}

local cursors = {
  main = { 1, -1 }, func = { 0, 5 }, ["if"] = { 0, 3 }, iferr = { 0, 7 },
  ifelse = { 0, 3 }, ["elseif"] = { 0, 10 }, ["else"] = { 1, -1 },
  fori = { 1, -1 }, forrange = { 1, -1 }, ["while"] = { 0, 6 },
  loop = { 1, -1 }, match = { 0, 6 }, ["case"] = { 0, 0 },
  block = { 1, -1 }, struct = { 0, 7 }, enum = { 0, 5 }, impl = { 0, 5 },
  trait = { 0, 6 }, printf = { 0, 10 }, scanf = { 0, 8 }, spawn = { 1, -1 },
  test = { 1, 3 }, bench = { 2, -1 }, json = { 0, 25 }, result = { 0, 3 },
  option = { 0, 4 }, arc = { 0, 4 }, mutex = { 0, 4 }, async = { 0, 10 },
  tokio = { 1, 10 },
}

-- Mismas teclas \... que los snippets de Go, con equivalences Rust.
local maps = {
  sm = "main", sf = "func", se = "iferr", sif = "if", sie = "ifelse",
  sei = "elseif", sel = "else", sfo = "fori", sfr = "forrange",
  sr = "forrange", so = "fori", sw = "while", ss = "match",
  sc = "case", sb = "block", si = "trait", sg = "spawn", sl = "loop",
  sd = "block", sh = "result", sch = "json", smu = "mutex", stt = "test",
  sbm = "bench", sj = "json", sen = "enum", simp = "impl", sres = "result",
  sopt = "option", sarc = "arc", saw = "async", stk = "tokio",
  ["if"] = "func", im = "main", is = "struct", ie = "enum",
  ipr = "printf", isc = "scanf",
}

local visual = {
  sif = { "if cond {", "}" },
  sw = { "while cond {", "}" },
  ss = { "match x {", "}" },
  sg = { "std::thread::spawn(|| {", "});" },
  sfo = { "for v in items {", "}" },
  sl = { "loop {", "}" },
}

function M.insert(name)
  local lines = snippets[name]
  if not lines then return end
  local crow, ccol = unpack(cursors[name] or { 1, -1 })
  local base = vim.fn.indent(".")
  local pref = string.rep(" ", base)
  local ln = vim.fn.line(".")

  local function insert_after(ln1, text)
    vim.api.nvim_buf_set_lines(0, ln1, ln1, false, { text })
  end
  local function replace_line(ln1, text)
    vim.api.nvim_buf_set_lines(0, ln1 - 1, ln1, false, { text })
  end

  local cur = vim.fn.getline(".")
  if cur:match("^%s*$") then
    replace_line(ln, pref .. lines[1])
  else
    insert_after(ln, pref .. lines[1])
    ln = ln + 1
  end
  for i = 2, #lines do
    insert_after(ln, pref .. lines[i])
    ln = ln + 1
  end

  local r = ln - (#lines - 1 - crow)
  local line = vim.fn.getline(r)
  local col
  if ccol >= 0 then
    col = ccol + base
  elseif ccol == -1 then
    local m = line:find("%S")
    col = m and (m - 1) or 0
  else
    col = #line
  end
  vim.api.nvim_win_set_cursor(0, { r, math.max(col, 0) })
  vim.cmd("startinsert")
end

function M.wrap(header, footer)
  local ln1 = math.min(vim.fn.getpos("v")[2], vim.fn.getpos(".")[2])
  local ln2 = math.max(vim.fn.getpos("v")[2], vim.fn.getpos(".")[2])
  local base = vim.fn.indent(ln1)
  local pref = string.rep(" ", base)
  local sel = vim.fn.getline(ln1, ln2)
  local new = { pref .. header }
  for _, l in ipairs(sel) do
    table.insert(new, pref .. l)
  end
  table.insert(new, pref .. footer)
  vim.api.nvim_buf_set_lines(0, ln1 - 1, ln2, false, new)
  vim.api.nvim_win_set_cursor(0, { ln1, #header })
  vim.cmd("startinsert")
end

local function setup()
  for k, v in pairs(maps) do
    vim.keymap.set({ "n", "i" }, "\\" .. k, function()
      M.insert(v)
    end, { buffer = true, desc = "Rust snippet " .. v })
  end
  for k, v in pairs(visual) do
    vim.keymap.set("x", "\\" .. k, function()
      M.wrap(v[1], v[2])
    end, { buffer = true, desc = "Rust wrap " .. k })
  end
end

function M.setup()
  if vim.o.timeoutlen > 400 then
    vim.opt.timeoutlen = 400
  end
  vim.api.nvim_create_autocmd("FileType", {
    pattern = "rust",
    callback = setup,
  })
end

return M
