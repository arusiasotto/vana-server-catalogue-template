-- LuAshitacast profile per job if present; otherwise the set builder wears sets around outgoing actions.

local core = require("src.core")
local lac = require("src.lac")
local builder = require("src.build.run")
local builder_window = require("src.build.window")
local pick = require("src.build.pick")
local server = require("src.build.server")

builder_window.install()

-- Our sets as names (set name -> slot -> item name: what was built, then what we picked by hand).
-- Runs synchronously inside mods.call (short FILTER_CAP, cannot yield), so never call pick.pace() here.
local player_sets_cache, player_sets_key

mods.provide("player_sets", function()
  local st = builder.state
  local key = (st.owned_sig or "") .. "|" .. (st.job or "") .. "|" .. tostring(st.level or 0)
  for name in pairs(st.built or {}) do key = key .. "|" .. name end
  if key == player_sets_key and player_sets_cache then return player_sets_cache end
  local out = {}
  for name, r in pairs(st.built or {}) do
    local set = {}
    for slot, o in pairs(r.slots) do
      local rec = o.pick and pick.item(o.pick.id)
      if rec then set[slot] = rec.name end
    end
    out[name] = set
  end
  local job = st.job
  local saved = job and builder.H.storage().builder and builder.H.storage().builder.jobs[job] or {}
  for name, picks in pairs(saved) do
    out[name] = out[name] or {}
    for slot, slot_name in pairs(pick.SLOT_NAMES) do
      local h = picks[slot_name]
      if h and h.name then out[name][slot] = h.name end
    end
  end
  player_sets_key, player_sets_cache = key, out
  return out
end)

timer.after(0, function() builder.worker() end)

local function file_loaded()
  return lac.loaded()
end

local job_now

local TOAST_IDS = { "vg_conflict_bg", "vg_conflict_edge", "vg_conflict_title", "vg_conflict_msg" }
local toast_gen = 0
local conflict_notified = false

local function clear_conflict_toast()
  if not (hud and hud.remove) then return end
  for _, id in ipairs(TOAST_IDS) do hud.remove(id) end
end

local function show_conflict_toast()
  local msg = "VanaGear disabled: Gearshift is loaded. Turn Gearshift off to use VanaGear."
  if log and log.error then log.error(msg) end
  if chat and chat.add then chat.add(msg, { colour = 167 }) end
  if not (hud and hud.rect and hud.text and hud.screen) then return end
  local scr = hud.screen()
  local u = scr.ui_scale or 1
  local w = math.floor(420 * u)
  local h = math.floor(54 * u)
  local x = math.floor(((scr.w or 800) - w) / 2)
  local y = math.floor(24 * u)
  toast_gen = toast_gen + 1
  local gen = toast_gen
  hud.rect("vg_conflict_bg", { x = x, y = y, w = w, h = h, colour = { 56, 16, 16, 232 }, round = 6, layer = 190 })
  hud.rect("vg_conflict_edge", { x = x, y = y, w = w, h = h, line = 1.5, colour = { 220, 75, 75, 255 }, round = 6, layer = 191 })
  hud.text("vg_conflict_title", {
    x = x + math.floor(14 * u), y = y + math.floor(8 * u),
    text = "VanaGear Conflict", size = 1.0, font = "bold",
    colour = { 255, 190, 190, 255 }, layer = 192,
  })
  hud.text("vg_conflict_msg", {
    x = x + math.floor(14 * u), y = y + math.floor(29 * u),
    text = "Gearshift is loaded — turn Gearshift off to use VanaGear.", size = 0.9,
    colour = { 245, 232, 226, 255 }, layer = 192,
  })
  if timer and timer.after then
    timer.after(6, function()
      if toast_gen == gen then clear_conflict_toast() end
    end)
  end
end

local function gearshift_loaded()
  if not (mods and mods.list) then return false end
  for _, m in ipairs(mods.list()) do
    if m.id == "gearshift" then return true end
  end
  return false
end

local function guard_gearshift()
  if not settings.get("on") then
    conflict_notified = false
    return false
  end
  if not gearshift_loaded() then
    conflict_notified = false
    return false
  end
  lac.unload()
  settings.set("on", false)
  if not conflict_notified then
    conflict_notified = true
    show_conflict_toast()
  end
  return true
end

local function load_for_job()
  lac.unload()
  if not settings.get("on") or guard_gearshift() then return end
  local f = lac.find()
  if f then lac.load(f) end
end

local function main_job()
  local p = game.player()
  return p and p.main_job
end

local started = false
local function start()
  started = true
  job_now = main_job()
  if guard_gearshift() then return end
  load_for_job()
end

local function on_out(p)
  if p.injected then return end
  local act = core.parse_action(p)
  if not act then return end
  core.note_action(act)
  if lac.loaded() then return lac.action(act) end
  return builder.action(act)
end
packets.on_out(0x01A, on_out)
packets.on_out(0x037, on_out)

events.on("action", function(a)
  lac.on_action(a)
  if not file_loaded() then builder.on_action(a) end
end)
events.on("job_change", function(main)
  if main ~= job_now and main ~= 0 then
    started, job_now = true, main
    load_for_job()
  end
end)
events.on("zone_change", function()
  if not file_loaded() then builder.on_zone_change() end
end)
events.on("logout", function() builder.flush_cache() end)
events.on("unload", function()
  clear_conflict_toast()
  builder.flush_cache()
end)
events.on("settings_changed", start)
events.on("frame", function()
  core.decode_augments()
  if not started and main_job() and main_job() ~= 0 then start() end
end)

local bags_scanned = false
local function maybe_scan_bags()
  if not started or bags_scanned or not settings.get("on") or not server.ready() then return end
  bags_scanned = true
  player_sets_key, player_sets_cache = nil, nil
  builder.refresh_bags()
end

timer.every(0.4, function()
  if guard_gearshift() then return end
  builder.refresh_light()
  if started and not bags_scanned and settings.get("on") and server.ready() then
    timer.after(0, maybe_scan_bags)
  end
  core.retry()
  lac.tick()
  if not file_loaded() then
    builder.tick()
  end
end)
timer.every(0.25, function()
  if ui.is_open(builder_window.WIN) then builder_window.poll_tick() end
end)
events.on("settings_changed", function(key)
  if key == "grid_scale" then builder_window.redraw() end
  if key == "on" or key == "builder" then
    bags_scanned = false
    player_sets_key, player_sets_cache = nil, nil
  end
end)

mods.provide("gear_names", function()
  if lac.loaded() then return { file = lac.file, names = lac.gear_names() } end
  return nil
end)

commands.register("lac", function(...) lac.command({ ... }) end)
local vg = require("src.vg")
local vg_ctx = {
  window = function() builder_window.toggle() end,
  reload = function() start() end,
  file = function() return lac.file end,
}
commands.register("vg", function(...) vg.command({ ... }, vg_ctx) end)
commands.register("gs", function(...) vg.gs({ ... }, vg_ctx) end)