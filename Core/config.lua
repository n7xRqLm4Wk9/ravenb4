--!strict
--[[ JSON-backed settings store for ravenb4. Falls back to memory when executor
     file APIs are unavailable. ]]

local HttpService = game:GetService("HttpService")

local Config = {}
Config.__index = Config

local memoryStore: {[string]: any} = {}

local function safeName(name: string): string
    return name:gsub("[^%w%._%-]", "_")
end

function Config.new(name: string?)
    local self = setmetatable({}, Config)
    self.name = safeName(name or "ravenb4")
    self.folder = "ravenb4"
    self.path = self.folder .. "/" .. self.name .. ".json"
    self.values = {}
    self:Load()
    return self
end

function Config:_ensureFolder()
    if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder(self.folder) then
        makefolder(self.folder)
    end
end

function Config:Load(): {[string]: any}
    if type(readfile) == "function" and type(isfile) == "function" and isfile(self.path) then
        local ok, decoded = pcall(function()
            return HttpService:JSONDecode(readfile(self.path))
        end)
        if ok and type(decoded) == "table" then
            self.values = decoded
            return self.values
        end
    end
    self.values = memoryStore[self.path] or {}
    return self.values
end

function Config:Save(): boolean
    memoryStore[self.path] = self.values
    if type(writefile) == "function" then
        self:_ensureFolder()
        local ok, encoded = pcall(function()
            return HttpService:JSONEncode(self.values)
        end)
        if ok then
            writefile(self.path, encoded)
            return true
        end
    end
    return false
end

function Config:Get(key: string, default: any): any
    local value = self.values[key]
    if value == nil then
        return default
    end
    return value
end

function Config:Set(key: string, value: any)
    self.values[key] = value
    self:Save()
end

function Config:Bind(key: string, default: any, callback: (any) -> ())
    local value = self:Get(key, default)
    callback(value)
    return function(nextValue: any)
        self:Set(key, nextValue)
        callback(nextValue)
    end
end

return Config
