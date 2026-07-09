--!strict
--[[
    ravenb4 - Raven-style Roblox UI Library + Secure Module Loader

    Public entry point. This file exposes a compact API for developers who want
    to mount the UI, persist settings, and load their own remote modules.

    No gameplay modules are bundled here. No whitelist. No backdoors.
]]

local Root = script
local Core = Root:WaitForChild("Core")

local Compat = require(Core:WaitForChild("compat"))
local Config = require(Core:WaitForChild("config"))
local UI = require(Core:WaitForChild("ui"))
local Loader = require(Core:WaitForChild("loader"))

local RavenB4 = {}
RavenB4.__index = RavenB4
RavenB4.Version = "1.0.0"
RavenB4.UI = UI
RavenB4.Loader = Loader
RavenB4.Config = Config
RavenB4.Compat = Compat

export type Options = {
    Title: string?,
    ConfigName: string?,
    ManifestUrl: string?,
    AutoLoadManifest: boolean?,
    Parent: Instance?,
}

function RavenB4.new(options: Options?)
    options = options or {}

    local self = setmetatable({}, RavenB4)
    self.compat = Compat.detect()
    Compat.patch(self.compat)

    self.config = Config.new(options.ConfigName or "ravenb4")
    self.window = UI.CreateWindow({
        Title = options.Title or "ravenb4",
        Parent = options.Parent,
        Config = self.config,
    })

    self.loader = Loader.new({
        ManifestUrl = options.ManifestUrl,
        CacheName = options.ConfigName or "ravenb4",
        Compat = self.compat,
    })

    if options.ManifestUrl and options.AutoLoadManifest then
        task.spawn(function()
            local ok, result = self.loader:RefreshManifest(options.ManifestUrl)
            if not ok then
                warn("[ravenb4] Manifest refresh failed: " .. tostring(result))
            end
        end)
    end

    return self
end

function RavenB4:Destroy()
    if self.window then
        self.window:Destroy()
    end
end

return RavenB4
