-- Ghostty
rex.bind("cmd+a>v", "pane.split", { direction = "right" })
rex.bind("cmd+a>s", "pane.split", { direction = "down" })
rex.bind("cmd+s", "session.switch", { direction = "left" })
rex.bind("alt+t", "client.tab.new")
rex.bind("alt+w", "pane.close")
rex.bind("ctrl+1", "client.tab.goto", { index = 1 })
rex.bind("ctrl+2", "client.tab.goto", { index = 2 })
rex.bind("ctrl+3", "client.tab.goto", { index = 3 })
rex.bind("ctrl+4", "client.tab.goto", { index = 4 })
rex.bind("ctrl+5", "client.tab.goto", { index = 5 })
rex.bind("ctrl+6", "client.tab.goto", { index = 6 })
rex.bind("ctrl+7", "client.tab.goto", { index = 7 })
rex.bind("alt+p", "client.palette.toggle")

-- WezTerm: leader is cmd+a
rex.bind("cmd+a>h", "pane.split", { direction = "down" })
rex.bind("cmd+a>q", "pane.close")

-- WezTerm: split_nav move (ctrl+hjkl) always moves Rex panes; nvim never sees these keys
rex.bind("cmd+h", "pane.focus", { direction = "left" })
rex.bind("cmd+j", "pane.focus", { direction = "down" })
rex.bind("cmd+k", "pane.focus", { direction = "up" })
rex.bind("cmd+l", "pane.focus", { direction = "right" })

-- WezTerm: split_nav resize (alt+hjkl) always resizes Rex panes; nvim never sees these keys
rex.bind("ctrl+alt+h", "pane.resize", { direction = "left", amount = 3 })
rex.bind("ctrl+alt+j", "pane.resize", { direction = "down", amount = 3 })
rex.bind("ctrl+alt+k", "pane.resize", { direction = "up", amount = 3 })
rex.bind("ctrl+alt+l", "pane.resize", { direction = "right", amount = 3 })

-- WezTerm: delete one word
rex.bind("alt+backspace", "pane.send_key", { key = "ctrl+w" })
