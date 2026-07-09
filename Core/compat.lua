--!strict
--[[
    Executor compatibility layer.
    Detects common executor capabilities without depending on any one vendor.
]]

local Compat = {}

export type Environment = {
    name: string,
    request: ((any) -> any)?,
    hasFileSystem: boolean,
    canLoadstring: boolean,
    queueOnTeleport: ((string) -> ())?,
    setClipboard: ((string) -> ())?,
}

local function firstGlobal(names: {string}): any
    local env = (getgenv and getgenv()) or _G
    for _, name in ipairs(names) do
        local value = rawget(env, name) or rawget(_G, name)
        if value ~= nil then
            return value
        end
    end
    return nil
end

function Compat.detect(): Environment
    local env = (getgenv and getgenv()) or _G
    local request = firstGlobal({ "request", "http_request", "syn.request", "fluxus.request" })
    local queueOnTeleport = firstGlobal({ "queue_on_teleport", "syn.queue_on_teleport" })
    local setClipboard = firstGlobal({ "setclipboard", "toclipboard" })

    local name = "Unknown"
    if rawget(env, "syn") then
        name = "Synapse X"
        request = request or env.syn.request
        queueOnTeleport = queueOnTeleport or env.syn.queue_on_teleport
    elseif identifyexecutor then
        local ok, detected = pcall(identifyexecutor)
        if ok and type(detected) == "string" then
            name = detected
        end
    elseif rawget(env, "KRNL_LOADED") then
        name = "KRNL"
    elseif rawget(env, "is_delta") or rawget(env, "Delta") then
        name = "Delta"
    end

    local hasFileSystem = type(readfile) == "function"
        and type(writefile) == "function"
        and type(isfile) == "function"

    return {
        name = name,
        request = request,
        hasFileSystem = hasFileSystem,
        canLoadstring = type(loadstring) == "function",
        queueOnTeleport = queueOnTeleport,
        setClipboard = setClipboard,
    }
end

function Compat.patch(environment: Environment?)
    environment = environment or Compat.detect()

    if not environment.request then
        warn("[ravenb4] No executor HTTP request function found. Remote loading will be unavailable.")
    end
    if not environment.canLoadstring then
        warn("[ravenb4] loadstring is unavailable. Modules cannot be executed in this environment.")
    end
    if not environment.hasFileSystem then
        warn("[ravenb4] File APIs unavailable. Config/cache will remain in memory only.")
    end

    return environment
end

return Compat
