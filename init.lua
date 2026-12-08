-- Migrated from ~/.wezterm.lua: it has no key bindings to carry over.

rex.bind("ctrl+h", "pane.focus.left")
rex.bind("ctrl+j", "pane.focus.down")
rex.bind("ctrl+k", "pane.focus.up")
rex.bind("ctrl+l", "pane.focus.right")

rex.bind("cmd+shift+k", "session.previous")

rex.bind("ctrl+shift+j", "client.tab.next")
rex.bind("ctrl+shift+k", "client.tab.previous")

rex.bind("cmd+s", "session.switch")
rex.bind("ctrl+q", "session.close")

-- Let cmd+h/j/k/l reach the terminal so OpenCode can use them for pane focus
for _, key in ipairs({ "cmd+h", "cmd+j", "cmd+k", "cmd+l" }) do
  rex.unbind(key)
end

-- Shared helpers

local function trim(s)
  return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

-- Actions run inside the Rex server, whose PATH is only /usr/bin:/bin:/usr/sbin:/sbin
local EXEC_PATH = table.concat({
  "/opt/homebrew/bin",
  "/usr/local/bin",
  (os.getenv("HOME") or "") .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS",
  "/usr/bin", "/bin", "/usr/sbin", "/sbin",
}, ":")

--- Runs a command with a usable PATH. Always returns a result table.
local function run(argv)
  local cmd = { "/usr/bin/env", "PATH=" .. EXEC_PATH }
  for _, a in ipairs(argv) do cmd[#cmd + 1] = a end
  local r, err = rex.exec(cmd)
  return r or { ok = false, code = -1, stdout = "", stderr = tostring(err) }
end

local function notify(msg)
  rex.log("rex: " .. msg)
  run{ "osascript", "-e",
    string.format("display notification %q with title %q", msg, "Rex") }
end

local function url_decode(s)
  return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

--- Returns the working directory of the program in the given pane.
local function block_cwd(ctx)
  if not ctx.session_id or not ctx.block_id then return nil end
  local function call(method)
    local ok, res = pcall(rex.call, "block.method", {
      session_id = ctx.session_id, block_id = ctx.block_id, method = method,
    })
    if ok then return res end
  end
  local proc = call("process")
  if proc and proc.foreground and proc.foreground.cwd then
    return proc.foreground.cwd
  end
  local pwd = call("pwd")
  if pwd and pwd.pwd then
    return url_decode(pwd.pwd:gsub("^file://[^/]*", ""))
  end
end

-- AI naming: name the focused tab or its session from what's on screen, using a fast model

local AI_RENAME = (os.getenv("HOME") or "") .. "/.config/rex/scripts/ai-rename.sh"

local function ai_rename(kind)
  return function(ctx)
    if not ctx.session_id or not ctx.block_id then
      return notify("no focused pane to name")
    end
    -- Detached so the model call doesn't block the server
    run{ "sh", "-c", 'nohup "$0" "$@" >/dev/null 2>&1 &',
      AI_RENAME, kind, ctx.session_id, ctx.block_id, block_cwd(ctx) or "" }
  end
end

rex.action{
  name = "ai_regenerate_tab_name",
  title = "Regenerate Tab Name",
  run = ai_rename("tab"),
}

rex.action{
  name = "ai_regenerate_session_name",
  title = "Regenerate Session Name",
  run = ai_rename("session"),
}

rex.bind("cmd+r", "ai_regenerate_tab_name")
rex.bind("cmd+shift+r", "ai_regenerate_session_name")
