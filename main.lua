-- DaisyUI Integration Plugin
-- Downloads DaisyUI CSS and wires it into Tailwind's input stylesheet.

-- Configuration for the DaisyUI plugin is layered.
-- Precedence: command payload > hyde.daisyui.json > KV store > defaults.
--
-- Supported keys:
-- - `override_url` (string): A custom URL to download the DaisyUI CSS from, overriding the default CDN.
-- - `last_repo` (string, internal): The last repository this plugin was used on.
-- - `source` (string, internal): The URL from which the CSS was last downloaded.
local CONFIG_LAST_REPO = "daisyui.last_repo"
local CONFIG_SOURCE = "daisyui.source"
local CONFIG_OVERRIDE_URL = "daisyui.override_url"

local DEFAULT_DAISY_URL = "https://cdn.jsdelivr.net/npm/daisyui@latest/dist/full.css"

local function info(msg)
  hyde.log("info", msg)
  if hyde.ui and hyde.ui.console_append then hyde.ui.console_append(msg) end
end

local function warn(msg)
  hyde.log("warning", msg)
  if hyde.ui and hyde.ui.console_append then hyde.ui.console_append("WARN: " .. msg) end
end

local function dbg(msg)
  hyde.log("debug", msg)
end

local function result_ok(command, data, warnings)
  data = data or {}
  if command then data.command = command end
  local payload = { data = data }
  if warnings and #warnings > 0 then payload.warnings = warnings end
  return true, payload
end

local function result_err(command, message)
  local payload = { errors = { message } }
  if command then
    payload.data = { command = command }
  end
  return false, payload
end

local function json_decode(payload)
  if not payload or #payload == 0 then return nil end
  if hyde and hyde.json and hyde.json.decode then
    return hyde.json.decode(payload)
  end
  error("json_decode unavailable")
end

local function get_repo_config(repo_path)
    if not repo_path or type(repo_path) ~= "string" or #repo_path == 0 then
        return {}
    end
    if not hyde.site_read then
        warn('[daisyui] hyde.site_read is not available. Cannot read hyde.daisyui.json.')
        return {}
    end
    local file_config = {}
    local read_ok, content = hyde.site_read({ repo = repo_path, path = "hyde.daisyui.json" })
    if read_ok and content and #content > 0 then
        local config_ok, decoded = pcall(json_decode, content)
        if config_ok and type(decoded) == "table" then
            file_config = decoded
            info('[daisyui] Loaded configuration from hyde.daisyui.json')
        else
            warn('[daisyui] Failed to decode hyde.daisyui.json')
        end
    end
    return file_config
end

local function get_current_config(repo_path, payload)
    payload = payload or {}

    local config = {
        repo = repo_path,
        override_url = hyde.kv_get(CONFIG_OVERRIDE_URL),
    }

    if not config.repo or config.repo == "" then
      config.repo = hyde.kv_get(CONFIG_LAST_REPO)
    end

    local repo_config = get_repo_config(config.repo)
    for k, v in pairs(repo_config) do
        config[k] = v
    end

    for k, v in pairs(payload) do
        config[k] = v
    end
    
    return config
end


local function update_status(msg)
  hyde.kv_set("daisyui.status", msg)
  if hyde.ui and hyde.ui.status_set then hyde.ui.status_set("daisyui", msg) end
end

local function ensure_dirs(repo)
  local ok, err = hyde.site_mkdir{ repo = repo, path = "assets/css" }
  if not ok then
    warn("unable to create assets/css: " .. (err or ""))
    return false
  end
  return true
end

local function download_css(repo, config)
  if not ensure_dirs(repo) then return false end
  info("Fetching DaisyUI stylesheet…")
  
  local url = config.override_url or DEFAULT_DAISY_URL
  
  local ok, err = hyde.http_download{
    repo = repo,
    path = "assets/css/daisyui.css",
    url = url,
    overwrite = true,
    mode = 420,
    timeout_ms = 60000,
  }
  if not ok then
    warn("download failed: " .. (err or ""))
    return false
  end
  hyde.site_chmod{ repo = repo, path = "assets/css/daisyui.css", mode = 420 }
  hyde.kv_set(CONFIG_SOURCE, url)
  return true
end

local function ensure_import(repo)
  local css = hyde.site_read{ repo = repo, path = "assets/css/input.css" }
  if not css or #css == 0 then
    warn("assets/css/input.css not found; create it before installing DaisyUI")
    return false
  end
  if css:find("daisyui%.css") then
    return true
  end
  local updated = string.format("@import \"./daisyui.css\";\n%s", css)
  local ok, err = hyde.site_write{ repo = repo, path = "assets/css/input.css", content = updated, mode = 420 }
  if not ok then
    warn("unable to update input.css: " .. (err or ""))
    return false
  end
  return true
end

local function remove_import(repo)
  local css = hyde.site_read{ repo = repo, path = "assets/css/input.css" }
  if not css or #css == 0 then return end
  if not css:find("daisyui%.css") then return end
  local updated = css:gsub("@import%s+\"./daisyui%.css\";%s*", "", 1)
  if updated == css then return end
  local ok, err = hyde.site_write{ repo = repo, path = "assets/css/input.css", content = updated, mode = 420 }
  if not ok then
    warn("failed to update input.css: " .. (err or ""))
  end
end

local function status_lines(repo)
  local lines = {}
  local exists = hyde.site_exists{ repo = repo, path = "assets/css/daisyui.css" }
  if exists then
    table.insert(lines, "DaisyUI stylesheet is present.")
    local src = hyde.kv_get(CONFIG_SOURCE)
    if src and #src > 0 then table.insert(lines, "Source: " .. src) end
  else
    table.insert(lines, "DaisyUI stylesheet not installed.")
  end
  local css = hyde.site_read{ repo = repo, path = "assets/css/input.css" }
  if css and css:find("daisyui%.css") then
    table.insert(lines, "input.css imports daisyui.css")
  else
    table.insert(lines, "input.css missing DaisyUI import")
  end
  return lines
end

local function show_modal(repo)
  if not hyde.ui or not hyde.ui.modal_show then return end
  local lines = status_lines(repo)
  table.insert(lines, "")
  table.insert(lines, "Commands:")
  table.insert(lines, "- DaisyUI: Install (downloads CSS, updates input.css)")
  table.insert(lines, "- DaisyUI: Remove (removes import and CSS file)")
  hyde.ui.modal_show{ id = "daisyui.manage", title = "DaisyUI Integration", lines = lines }
end

local function install(repo, config)
  hyde.kv_set(CONFIG_LAST_REPO, repo)
  if not download_css(repo, config) then return end
  if not ensure_import(repo) then return end
  update_status("daisyui: installed")
  info("DaisyUI ready. Rebuild Tailwind to include new components.")
end

local function remove(repo)
  hyde.kv_set(CONFIG_LAST_REPO, repo)
  remove_import(repo)
  local ok, err = hyde.site_remove{ repo = repo, path = "assets/css/daisyui.css" }
  if not ok then
    warn("unable to remove daisyui.css: " .. (err or ""))
  end
  update_status("daisyui: not installed")
end

local function status(repo)
  local lines = status_lines(repo)
  for _, line in ipairs(lines) do info(line) end
  if hyde.ui and hyde.ui.status_set then
    if lines[1] then
      update_status(lines[1])
    end
  end
end

function on_load()
  dbg("daisyui plugin loaded")
  hyde.register_command("daisyui:manage")
  hyde.register_command("daisyui:install")
  hyde.register_command("daisyui:remove")
  hyde.register_command("daisyui:status")
  if hyde.ui and hyde.ui.register_action then
    hyde.ui.register_action{ id = "daisyui.manage", label = "DaisyUI: Manage", command = "daisyui:manage", contexts = { "site" } }
    hyde.ui.register_action{ id = "daisyui.install", label = "DaisyUI: Install", command = "daisyui:install", contexts = { "site" } }
    hyde.ui.register_action{ id = "daisyui.remove", label = "DaisyUI: Remove", command = "daisyui:remove", contexts = { "site" } }
  end
  update_status("daisyui: unknown")
end

function on_unload()
  if hyde.ui and hyde.ui.status_clear then hyde.ui.status_clear("daisyui") end
end

function on_command(name, payload)
  local repo_from_payload = (payload and #payload > 0) and json_decode(payload).repo
  local config = get_current_config(repo_from_payload, payload and json_decode(payload))

  if not config.repo then
    warn("command missing repo payload")
    return result_err(name, "command missing repo payload")
  end

  if name == "daisyui:manage" then
    show_modal(config.repo)
    return result_ok("daisyui:manage")
  elseif name == "daisyui:install" then
    install(config.repo, config)
    return result_ok("daisyui:install")
  elseif name == "daisyui:remove" then
    remove(config.repo)
    return result_ok("daisyui:remove")
  elseif name == "daisyui:status" then
    status(config.repo)
    return result_ok("daisyui:status")
  end
  return result_err(nil, "unknown command")
end
