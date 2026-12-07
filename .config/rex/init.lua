-- Worktree pickers driven by worktrunk (wt).
-- picker = "native": switch in the command palette, the fzf float only creates and removes.
-- group = "tab": one session per repository, one tab per worktree.
require("rex-worktrunk").setup {
  base = "@",
  picker = "native",
  group = "tab",
}
rex.bind("ctrl+space>g", "worktree")
rex.bind("ctrl+space>d", "worktree_remove")

-- Project picker in the command palette, over the projects of bin/rex-core.sh.
-- The native picker needs no Remote Control when run from a key.
require("rex-sessionizer").setup {
  work_dir = "~/Projects",
  picker = "native",
  script = "~/Projects/dotfiles/bin/rex-core.sh",
}
rex.bind("ctrl+space>p", "sessionizer")
