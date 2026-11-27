rex.bind("alt+1", "client.tab.goto", { index = 1 })
rex.bind("alt+2", "client.tab.goto", { index = 2 })
rex.bind("alt+3", "client.tab.goto", { index = 3 })
rex.bind("alt+4", "client.tab.goto", { index = 4 })
rex.bind("alt+5", "client.tab.goto", { index = 5 })
rex.bind("alt+6", "client.tab.goto", { index = 6 })
rex.bind("alt+7", "client.tab.goto", { index = 7 })
rex.bind("alt+8", "client.tab.goto", { index = 8 })
rex.bind("alt+9", "client.tab.goto", { index = 9 })
rex.bind("alt+h", "client.tab.previous")
rex.bind("alt+j", "client.tab.previous")
rex.bind("alt+k", "client.tab.next")
rex.bind("alt+l", "client.tab.next")
rex.bind("alt+.", "toggle_previous_session")

local last_session_id
rex.action{
  name = "toggle_previous_session",
  title = "Toggle Previous Session",
  description = "Switch to the session used before the current one, toggling between the last two sessions.",
  run = function(ctx)
    local current_session_id = ctx.session_id
    if current_session_id == nil then return end
    local target_session_id = last_session_id
    last_session_id = current_session_id
    if target_session_id == nil then
      rex.client.queue("session.previous")
    else
      rex.client.queue("session.select", { session_id = target_session_id })
    end
  end,
}


rex.action{
  name = "open_project_session",
  title = "Open Project Session",
  description = "Choose a folder with fzf and create or switch to its session.",
  run = function(ctx)
    local home = assert(os.getenv("HOME"), "HOME is not set")
    assert(ctx.session_id, "Open a session before choosing a project")
    assert(ctx.client_id, "A Rex client is required")
    local opened, err = rex.call("session.new_layer", {
      session_id = ctx.session_id,
      bounds = { 0.1, 0.15, 0.8, 0.7 },
      focus = true,
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        options = {
          cwd = home,
          command = { "/bin/bash", home .. "/.config/rex/project-picker.sh", ctx.client_id, ctx.session_id },
        },
      },
    })
    if not opened then error(err) end
  end,
}

rex.action{
  name = "select_project_session",
  title = "Select Project Session",
  description = "Create or switch to the project selected by fzf.",
  args = { dir = "string" },
  run = function(ctx, args)
    local dir = args.dir
    local label = dir:match("([^/]+)$"):gsub("%.", "_")
    local listing, list_err = rex.call("session.list", {})
    if not listing then error(list_err) end
    local session_id
    for _, session in ipairs(listing.sessions or {}) do
      if session.label == label then
        session_id = session.session_id
        break
      end
    end
    if not session_id then
      local created, create_err = rex.call("session.create", {
        label = label,
        initial_windows = {{
          window_label = "Terminal",
          layout = rex.layout.block{
            flavor = "com.superlogical.terminal.shell",
            options = { cwd = dir },
          },
        }},
      })
      if not created then error(create_err) end
      session_id = created.session_id
    end
    if ctx.session_id and session_id ~= ctx.session_id then
      last_session_id = ctx.session_id
    end
    rex.client.queue("session.select", { session_id = session_id })
  end,
}
rex.bind("ctrl+f", "open_project_session")

rex.bind("alt+c", "pane.copy_mode.enter")
