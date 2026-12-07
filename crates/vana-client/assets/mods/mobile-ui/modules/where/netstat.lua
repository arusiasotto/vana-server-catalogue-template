-- Retail-style connection meter (hudtop net_tick): byte rates and quality from packet flow.

local M = {}

local sent_bytes, recv_bytes = 0, 0
local totals = { 0, 0 }
local pct = 100
local last_sample = nil
local last_rx = nil
local sent_rate, recv_rate = 0, 0
local trend = 0

packets.on_in(nil, function(p)
  recv_bytes = recv_bytes + #p.data
  last_rx = clock()
end)

packets.on_out(nil, function(p)
  sent_bytes = sent_bytes + #p.data
end)

local function level_for(p)
  if p >= 76 then return 3 end
  if p >= 51 then return 2 end
  if p >= 26 then return 1 end
  return 0
end

function M.reset()
  sent_bytes, recv_bytes = 0, 0
  totals = { 0, 0 }
  pct = 100
  last_sample, last_rx = nil, nil
  sent_rate, recv_rate = 0, 0
  trend = 0
end

function M.snapshot()
  local now = clock()
  if not last_rx then last_rx = now end
  if not last_sample then
    last_sample = now
    return M.reading()
  end
  if now - last_sample < 3 then return M.reading() end
  sent_rate = math.floor((sent_bytes - totals[1]) * 1000 / 3000)
  recv_rate = math.floor((recv_bytes - totals[2]) * 1000 / 3000)
  totals = { sent_bytes, recv_bytes }
  local quiet_ms = (now - last_rx) * 1000
  local new_pct = quiet_ms < 10000 and math.min(100, pct + 12) or math.max(0, pct - 6)
  trend = new_pct > pct and 1 or (new_pct < pct and -1 or 0)
  pct = new_pct
  last_sample = now
  return M.reading()
end

function M.reading()
  local quiet_ms = last_rx and (clock() - last_rx) * 1000 or 0
  return {
    pct = pct,
    sent = sent_rate,
    recv = recv_rate,
    level = level_for(pct),
    trend = trend,
    up = quiet_ms < 10000,
    step = math.floor(clock() * 3) % 4,
  }
end

return M