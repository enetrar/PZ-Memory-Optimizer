-- PZ Memory Optimizer - diagnostic core
-- Build 42 / Single Player first. No forced garbage collection and no game-state mutation.

PZMemoryOptimizer = PZMemoryOptimizer or {}
local PZMO = PZMemoryOptimizer

PZMO.VERSION = "0.1.0"
PZMO.SAMPLE_INTERVAL_MS = 5000
PZMO.MAX_SAMPLES = 120
PZMO.LOG_INTERVAL_MS = 60000

PZMO.samples = PZMO.samples or {}
PZMO.state = PZMO.state or {
    started = false,
    lastSampleAt = 0,
    lastLogAt = 0,
    ticksSinceSample = 0,
    totalSamples = 0,
    lastLuaMemoryKB = nil,
    status = "Waiting for game start"
}

local function nowMs()
    if type(getTimestampMs) == "function" then
        local ok, value = pcall(getTimestampMs)
        if ok and type(value) == "number" then
            return value
        end
    end
    return os.time() * 1000
end

local function readLuaMemoryKB()
    if type(collectgarbage) ~= "function" then
        return nil, "collectgarbage unavailable"
    end

    -- Read-only query. Never call collectgarbage('collect') automatically.
    local ok, value = pcall(collectgarbage, "count")
    if ok and type(value) == "number" then
        return value
    end
    return nil, "Lua memory query unsupported"
end

local function appendSample(sample)
    local samples = PZMO.samples
    samples[#samples + 1] = sample
    if #samples > PZMO.MAX_SAMPLES then
        table.remove(samples, 1)
    end
end

function PZMO.GetLatestSample()
    local samples = PZMO.samples
    return samples[#samples]
end

function PZMO.GetSamples()
    return PZMO.samples
end

function PZMO.GetStatus()
    return PZMO.state
end

local function takeSample(timestamp)
    local memoryKB, memoryError = readLuaMemoryKB()
    local elapsed = timestamp - PZMO.state.lastSampleAt
    local tickRate = nil

    if elapsed > 0 then
        tickRate = (PZMO.state.ticksSinceSample * 1000) / elapsed
    end

    local previousMemory = PZMO.state.lastLuaMemoryKB
    local deltaKB = nil
    if memoryKB ~= nil and previousMemory ~= nil then
        deltaKB = memoryKB - previousMemory
    end

    local sample = {
        timestampMs = timestamp,
        luaMemoryKB = memoryKB,
        luaMemoryDeltaKB = deltaKB,
        ticksPerSecond = tickRate,
        memoryAvailable = memoryKB ~= nil
    }

    appendSample(sample)
    PZMO.state.totalSamples = PZMO.state.totalSamples + 1
    PZMO.state.lastLuaMemoryKB = memoryKB
    PZMO.state.lastSampleAt = timestamp
    PZMO.state.ticksSinceSample = 0
    PZMO.state.status = memoryKB and "Monitoring" or memoryError

    return sample
end

local function logSample(sample)
    local memoryText = sample.luaMemoryKB and string.format("%.1f MB", sample.luaMemoryKB / 1024) or "unavailable"
    local deltaText = sample.luaMemoryDeltaKB and string.format("%+.1f KB", sample.luaMemoryDeltaKB) or "n/a"
    local tickText = sample.ticksPerSecond and string.format("%.1f ticks/s", sample.ticksPerSecond) or "n/a"

    print(string.format(
        "[PZMO] Lua memory: %s | delta: %s | game ticks: %s | samples: %d",
        memoryText,
        deltaText,
        tickText,
        PZMO.state.totalSamples
    ))
end

local function onTick()
    if not PZMO.state.started then
        return
    end

    PZMO.state.ticksSinceSample = PZMO.state.ticksSinceSample + 1

    local timestamp = nowMs()
    if timestamp - PZMO.state.lastSampleAt < PZMO.SAMPLE_INTERVAL_MS then
        return
    end

    local sample = takeSample(timestamp)
    if timestamp - PZMO.state.lastLogAt >= PZMO.LOG_INTERVAL_MS then
        logSample(sample)
        PZMO.state.lastLogAt = timestamp
    end
end

local function onGameStart()
    if PZMO.state.started then
        return
    end

    local timestamp = nowMs()
    PZMO.state.started = true
    PZMO.state.lastSampleAt = timestamp
    PZMO.state.lastLogAt = timestamp
    PZMO.state.ticksSinceSample = 0
    PZMO.state.status = "Monitoring"

    print("[PZMO] PZ Memory Optimizer " .. PZMO.VERSION .. " diagnostic core started.")
    print("[PZMO] Read-only mode: automatic garbage collection and world changes are disabled.")

    local initial = takeSample(timestamp)
    logSample(initial)
end

if Events and Events.OnGameStart and Events.OnGameStart.Add then
    Events.OnGameStart.Add(onGameStart)
end

if Events and Events.OnTick and Events.OnTick.Add then
    Events.OnTick.Add(onTick)
end

print("[PZMO] Diagnostic core loaded (Build 42).")
