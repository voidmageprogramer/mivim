return {
  {
    dir = vim.fn.stdpath("config") .. "/lua/rust-snippets",
    name = "rust-snippets",
    lazy = false,
    config = function()
      require("rust-snippets").setup()
    end,
  },
}
