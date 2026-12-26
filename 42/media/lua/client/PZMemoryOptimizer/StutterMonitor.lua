-- PZ Memory Optimizer - stutter monitor
-- Measures time between OnTick callbacks. This is a game-loop gap indicator,
-- not a direct GPU/FPS measurement. Read-only: no world changes or forced GC.

PZMemoryOptimizer = PZMemoryOptimizer or {}
local PZMO = PZMemoryOptimizer

PZMO.STUTTER_THRESHOLD_MS = 250
PZMO.STUTTER_LOG_COOLDOWN_MS = 5000
PZMO.MAX_STUTTER_EVENTS = 50
PZMO.stutterEvents = PZMO.stutterEvents or {}
PZMO.stutterState = PZMO.stutterState or {
    started = false,
    lastTickAt = nil,
    totalEvents = 0,
    lastLogAt = 0,
    timerAvailable = false
}

local function nowMs()
    if type(getTimestampMs) ~= "function" then
        return nil
    end

    local ok, value = pcall(getTimestampMs)
    if ok and type(value) == "number" then
        return value
    end
    return nil
end

local function readLuaMemoryMB()
    if type(collectgarbage) ~= "function" then
        return nil
    end

    local ok, value = pcall(collectgarbage, "count")
    if ok and type(value) == "number" then
        return value / 1024
    end
    return nil
end

local function recordStutter(gapMs, timestamp)
    local memoryMB = readLuaMemoryMB()
    local event = {
        timestampMs = timestamp,
        gapMs = gapMs,
        luaMemoryMB = memoryMB,
        severity = gapMs >= 1000 and "long" or "stutter"
    }

    local events = PZMO.stutterEvents
    events[#events + 1] = event
    if #events > PZMO.MAX_STUTTER_EVENTS then
        table.remove(events, 1)
    end

    PZMO.stutterState.totalEvents = PZMO.stutterState.totalEvents + 1

    local state = PZMO.stutterState
    if timestamp - state.lastLogAt >= PZMO.STUTTER_LOG_COOLDOWN_MS then
        local memoryText = memoryMB and string.format("%.1f MB", memoryMB) or "unavailable"
        print(string.format(
            "[PZMO] STUTTER: game-loop gap %.0f ms | Lua memory %s | severity %s",
            gapMs,
            memoryText,
            event.severity
        ))
        state.lastLogAt = timestamp
    end
end

function PZMO.GetStutterEvents()
    return PZMO.stutterEvents
end

function PZMO.GetStutterStatus()
    return PZMO.stutterState
end

local function onGameStart()
    local state = PZMO.stutterState
    if state.started then
        return
    end

    local timestamp = nowMs()
    state.started = true
    state.lastTickAt = timestamp
    state.timerAvailable = timestamp ~= nil

    if state.timerAvailable then
        print("[PZMO] Stutter monitor started (threshold: " .. PZMO.STUTTER_THRESHOLD_MS .. " ms).")
    else
        print("[PZMO] Stutter monitor inactive: getTimestampMs() is unavailable; no reliable millisecond timer.")
    end
end

local function onTick()
    local state = PZMO.stutterState
    if not state.started or not state.timerAvailable then
        return
    end

    local timestamp = nowMs()
    if not timestamp then
        state.timerAvailable = false
        print("[PZMO] Stutter monitor stopped: millisecond timer became unavailable.")
        return
    end

    local previous = state.lastTickAt
    state.lastTickAt = timestamp
    if previous == nil then
        return
    end

    local gapMs = timestamp - previous
    if gapMs >= PZMO.STUTTER_THRESHOLD_MS then
        recordStutter(gapMs, timestamp)
    end
end

if Events and Events.OnGameStart and Events.OnGameStart.Add then
    Events.OnGameStart.Add(onGameStart)
end

if Events and Events.OnTick and Events.OnTick.Add then
    Events.OnTick.Add(onTick)
end

print("[PZMO] Stutter monitor loaded.")
