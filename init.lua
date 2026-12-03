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

rex.action{
  name = "toggle_previous_session",
  title = "Toggle Previous Session",
  description = "Switch to the session used before the current one, toggling between the last two sessions.",
  run = function(ctx)
    if not ctx.session_id then return end
    local previous, err = rex.call("focus_history.reverse", {
      not_session_id = ctx.session_id,
    })
    if not previous then error(err) end
    if previous.reversed then
      rex.client.queue("session.select", {
        session_id = previous.session_id,
        window_id = previous.window_id,
      })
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
    rex.client.queue("session.select", { session_id = session_id })
  end,
}
rex.bind("ctrl+f", "open_project_session")

rex.action{
  name = "open_active_sessions",
  title = "Open Active Sessions",
  description = "Search existing sessions, press Enter to jump or x to close.",
  run = function(ctx)
    local home = assert(os.getenv("HOME"), "HOME is not set")
    assert(ctx.session_id, "Open a session before choosing a session")
    assert(ctx.client_id, "A Rex client is required")
    local opened, err = rex.call("session.new_layer", {
      session_id = ctx.session_id,
      bounds = { 0.1, 0.15, 0.8, 0.7 },
      focus = true,
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        options = {
          cwd = home,
          command = { "/bin/bash", home .. "/.config/rex/session-picker.sh", ctx.client_id, ctx.session_id },
        },
      },
    })
    if not opened then error(err) end
  end,
}
rex.bind("ctrl+s", "open_active_sessions")

rex.bind("ctrl+y", "pane.copy_mode.enter")

rex.action{
  name = "copy_block_reference",
  title = "Copy Rex Block Reference",
  description = "Copy the focused block ID with a rex block id: prefix for AI prompts.",
  run = function(ctx)
    assert(ctx.block_id, "Focus a pane before copying its block reference")
    assert(ctx.client_id, "A Rex client is required")
    -- Reuse the built-in copy confirmation before adding the AI prompt prefix.
    local confirmed, confirm_err = rex.call("client.perform", {
      client_id = ctx.client_id,
      session_id = ctx.session_id,
      block_id = ctx.block_id,
      action = "pane.copy_id",
    })
    if not confirmed then error(confirm_err) end
    local copied, err = rex.exec({ "/usr/bin/pbcopy" }, {
      stdin = "rex block id: " .. ctx.block_id,
      timeout = 5,
    })
    if not copied then error(err) end
    assert(copied.ok, copied.stderr or "Could not copy the block reference")
  end,
}
rex.bind("ctrl+b", "copy_block_reference")
