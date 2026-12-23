return {
  dir = "~/.config/nvim/local-plugins/lazyvim-tutor",
  cmd = { "LVT", "LVTNext", "LVTReset", "LVTQuit" },
  config = function()
    require("lazyvim-tutor").setup()
  end,
}
