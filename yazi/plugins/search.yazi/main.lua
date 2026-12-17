--- @since 26.1.22
--- search.yazi: fzf/ripgrep search from the current folder.
--- Based on kohane27's search.yazi (https://github.com/kohane27/dotfiles-yazi),
--- itself forked from https://github.com/DreamMaoMao/fg.yazi.
--- Changes for these dotfiles: commands run under POSIX sh (not $SHELL),
--- files open in helix instead of nvim, and the plocate mode is removed.
---
--- Modes (first argument): fzf_filename, fzf_content, ripgrep_content.
--- Needs: fzf, rg, fd, bat, eza, file, and fzf-bat-preview (~/.config/bin).
local get_cwd = ya.sync(function() return cx.active.current.cwd end)

local function fail(s, ...)
  ya.notify({ title = "search.yazi", content = string.format(s, ...), timeout = 5, level = "error" })
end

local function is_directory(filepath)
  local child = Command("test"):arg({ "-d", filepath }):spawn()
  if not child then
    return false
  end
  local output = child:wait_with_output()
  return output and output.status.code == 0
end

local function is_text_file(filepath)
  local child = Command("file"):arg({ "--mime-type", "-b", filepath }):stdout(Command.PIPED):spawn()
  if not child then
    return true
  end
  local output = child:wait_with_output()
  if not output then
    return true
  end
  local mime = output.stdout:gsub("%s+$", "")
  return mime:find("^text/") ~= nil or mime == "inode/x-empty" or mime == "application/json"
end

local function parse_line(line)
  -- format: path:row:content
  local relative_path, row = line:match("^(.-):(%d+):")
  return relative_path, row
end

local function build_ignores(dirs)
  local rg, fd = "", ""
  for _, d in ipairs(dirs) do
    rg = rg .. " -g '!" .. d .. "'"
    fd = fd .. " --exclude '" .. d .. "'"
  end
  return rg, fd
end

local ignore_dirs = { ".git", "node_modules", ".direnv" }
local rg_ignores, fd_ignores = build_ignores(ignore_dirs)

local rg_base_command = " rg --hidden" .. rg_ignores .. " --no-heading --smart-case --line-number --color=always "
local fzf_base_command = " fzf --no-multi --height 90% --margin 2% --padding 1% --border rounded --ansi "
-- Called by its full path, so it works whatever PATH the box has.
local fzf_bat_preview_command = " --preview '\"${XDG_CONFIG_HOME:-$HOME/.config}/bin/fzf-bat-preview\" {1} {2}' "
local bat_preview_command =
  " --preview='if [ -d {} ]; then eza -1 --icons --color=always {} || ls -la --color=always {}; else bat --color=always {}; fi' "

-- ctrl-s switches between fzf filtering and live ripgrep. fzf runs this with
-- $SHELL, which is set to /bin/sh below, so it is written in POSIX sh.
local toggle_bind = string.format(
  [[--bind='ctrl-s:transform:case "$FZF_PROMPT" in ]]
    .. [[rg*) echo "unbind(change)+change-prompt(fzf> )+enable-search+clear-query" ;; ]]
    .. [[*) echo "rebind(change)+change-prompt(rg> )+disable-search+clear-query+reload(%s {q} || true)" ;; ]]
    .. [[esac']],
  rg_base_command
)

local function entry(_, job)
  local mode = job.args[1]
  local cwd = get_cwd()
  local cmd_args

  if tostring(cwd) == os.getenv("HOME") then
    return fail("Searching from home is not allowed")
  end

  if mode == "fzf_content" then
    local rg_fzf_prefix = rg_base_command .. " --colors 'match:none' --colors 'match:fg:white' --colors 'match:style:bold' "
    cmd_args = rg_fzf_prefix .. " . | " .. fzf_base_command .. [[ \
      --color "hl:-1:underline,hl+:-1:underline:reverse" \
      --bind "start:unbind(change)" \
      --bind "change:reload:sleep 0.1; ]] .. rg_base_command .. [[ {q} || true" \
      --prompt 'fzf> ' \
      --delimiter : \
      ]] .. toggle_bind .. [[ \
      ]] .. fzf_bat_preview_command
  elseif mode == "fzf_filename" then
    cmd_args = "fd --color=always --follow --hidden --no-ignore-vcs" .. fd_ignores .. " | " .. fzf_base_command .. bat_preview_command
  elseif mode == "ripgrep_content" then
    cmd_args = [[FZF_DEFAULT_COMMAND="]] .. rg_base_command .. [[ ''" ]] .. fzf_base_command .. [[ \
      --color "hl:-1:underline,hl+:-1:underline:reverse" \
      --disabled \
      --bind "change:reload:sleep 0.1; ]] .. rg_base_command .. [[ {q} || true" \
      --prompt 'rg> ' \
      --delimiter : \
      ]] .. toggle_bind .. [[ \
      ]] .. fzf_bat_preview_command
  else
    return fail("Unknown mode `%s`", tostring(mode))
  end

  local _permit = ui.hide()
  local child, err = Command("sh")
    :arg({ "-c", cmd_args })
    :env("SHELL", "/bin/sh")
    :cwd(tostring(cwd))
    :stdin(Command.INHERIT)
    :stdout(Command.PIPED)
    :stderr(Command.INHERIT)
    :spawn()

  if not child then
    return fail("Spawning `search.yazi` failed with error code %s. Do you have it installed?", err)
  end

  local output, err2 = child:wait_with_output()
  if not output then
    return fail("Cannot read `search.yazi` output, error code %s", err2)
  elseif output.status.code == 130 then -- Ctrl-C/Esc
    return
  elseif output.status.code == 1 then -- no match
    return ya.notify({ title = "search.yazi", content = "No file selected", timeout = 5 })
  elseif output.status.code ~= 0 then
    return fail("`search.yazi` exited with error code %s", output.status.code)
  end

  local target = output.stdout:gsub("\n$", "")
  if target == "" then
    return
  end

  if mode == "fzf_content" or mode == "ripgrep_content" then
    local relative_path, row = parse_line(target)
    if relative_path and row then
      local absolute_path = cwd:join(Url(relative_path))
      -- take the string first: ya.emit consumes the Url
      local absolute_path_str = tostring(absolute_path)
      ya.emit("reveal", { absolute_path })
      ya.emit("shell", { block = true, "exec hx " .. ya.quote(absolute_path_str .. ":" .. row) })
    end
  else
    local absolute_path = cwd:join(Url(target))
    local absolute_path_str = tostring(absolute_path)
    if is_directory(absolute_path_str) then
      ya.emit("cd", { absolute_path })
    else
      ya.emit("reveal", { absolute_path })
      if is_text_file(absolute_path_str) then
        ya.emit("shell", { block = true, "exec hx " .. ya.quote(absolute_path_str) })
      end
    end
  end
end

return { entry = entry }
