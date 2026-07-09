--!strict
--[[
    Generic secure module loader.
    Fetches a JSON manifest, verifies SHA-256 hashes when provided, caches
    loadstrings, and executes only explicitly requested modules.
]]

local HttpService = game:GetService("HttpService")

local Loader = {}
Loader.__index = Loader

export type ModuleRecord = { name: string, source: string?, url: string?, sha256: string?, enabled: boolean? }
export type Manifest = { version: string?, modules: {ModuleRecord} }

local K = {
    0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
    0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
    0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
    0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
    0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
    0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
    0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
    0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2,
}

local function rrotate(x: number, n: number): number return bit32.rrotate(x, n) end
local function tohex(n: number): string return string.format("%08x", n) end

function Loader.sha256(message: string): string
    local bytes = { string.byte(message, 1, #message) }
    local bitLen = #bytes * 8
    table.insert(bytes, 0x80)
    while (#bytes % 64) ~= 56 do table.insert(bytes, 0) end
    for i = 7, 0, -1 do table.insert(bytes, math.floor(bitLen / (2 ^ (i * 8))) % 256) end

    local h = {0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19}
    for chunk = 1, #bytes, 64 do
        local w = {}
        for i = 0, 15 do
            local j = chunk + i * 4
            w[i] = bit32.bor(bit32.lshift(bytes[j],24), bit32.lshift(bytes[j+1],16), bit32.lshift(bytes[j+2],8), bytes[j+3])
        end
        for i = 16, 63 do
            local s0 = bit32.bxor(rrotate(w[i-15],7), rrotate(w[i-15],18), bit32.rshift(w[i-15],3))
            local s1 = bit32.bxor(rrotate(w[i-2],17), rrotate(w[i-2],19), bit32.rshift(w[i-2],10))
            w[i] = (w[i-16] + s0 + w[i-7] + s1) % 2^32
        end
        local a,b,c,d,e,f,g,hh = table.unpack(h)
        for i = 0, 63 do
            local S1 = bit32.bxor(rrotate(e,6), rrotate(e,11), rrotate(e,25))
            local ch = bit32.bxor(bit32.band(e,f), bit32.band(bit32.bnot(e),g))
            local temp1 = (hh + S1 + ch + K[i+1] + w[i]) % 2^32
            local S0 = bit32.bxor(rrotate(a,2), rrotate(a,13), rrotate(a,22))
            local maj = bit32.bxor(bit32.band(a,b), bit32.band(a,c), bit32.band(b,c))
            local temp2 = (S0 + maj) % 2^32
            hh,g,f,e,d,c,b,a = g,f,e,(d + temp1) % 2^32,c,b,a,(temp1 + temp2) % 2^32
        end
        h = {(h[1]+a)%2^32,(h[2]+b)%2^32,(h[3]+c)%2^32,(h[4]+d)%2^32,(h[5]+e)%2^32,(h[6]+f)%2^32,(h[7]+g)%2^32,(h[8]+hh)%2^32}
    end
    local out = {}
    for _, value in ipairs(h) do table.insert(out, tohex(value)) end
    return table.concat(out)
end

function Loader.new(options: {[string]: any}?)
    local self = setmetatable({}, Loader)
    options = options or {}
    self.manifestUrl = options.ManifestUrl
    self.compat = options.Compat
    self.cacheName = (options.CacheName or "ravenb4"):gsub("[^%w%._%-]", "_")
    self.manifest = nil
    self.cache = {}
    return self
end

function Loader:_request(url: string): (boolean, any)
    local request = self.compat and self.compat.request or (request or http_request or (syn and syn.request))
    if not request then return false, "No HTTP request function available" end
    local ok, response = pcall(request, { Url = url, Method = "GET", Headers = { ["Accept"] = "application/json, text/plain" } })
    if not ok then return false, response end
    if type(response) == "table" then
        local status = response.StatusCode or response.status_code or 200
        if status < 200 or status >= 300 then return false, "HTTP " .. tostring(status) end
        return true, response.Body or response.body or ""
    end
    return true, response
end

function Loader:RefreshManifest(url: string?): (boolean, any)
    self.manifestUrl = url or self.manifestUrl
    if not self.manifestUrl then return false, "ManifestUrl is required" end
    local ok, body = self:_request(self.manifestUrl)
    if not ok then return false, body end
    local decodedOk, decoded = pcall(function() return HttpService:JSONDecode(body) end)
    if not decodedOk or type(decoded) ~= "table" or type(decoded.modules) ~= "table" then
        return false, "Manifest must be JSON with a modules array"
    end
    self.manifest = decoded
    return true, decoded
end

function Loader:GetModule(name: string): ModuleRecord?
    if not self.manifest then return nil end
    for _, record in ipairs(self.manifest.modules) do
        if record.name == name then return record end
    end
    return nil
end

function Loader:_resolveSource(record: ModuleRecord): (boolean, string)
    if record.source then return true, record.source end
    if self.cache[record.name] then return true, self.cache[record.name] end
    if not record.url then return false, "Module has no source or url" end
    local ok, body = self:_request(record.url)
    if ok then self.cache[record.name] = body end
    return ok, body
end

function Loader:Execute(name: string, context: any?): (boolean, any)
    local record = self:GetModule(name)
    if not record then return false, "Unknown module: " .. name end
    if record.enabled == false then return false, "Module disabled by manifest: " .. name end

    local ok, source = self:_resolveSource(record)
    if not ok then return false, source end
    if record.sha256 and Loader.sha256(source):lower() ~= record.sha256:lower() then
        return false, "SHA-256 mismatch for " .. name
    end
    if type(loadstring) ~= "function" then return false, "loadstring is unavailable" end

    local compiledOk, fnOrErr = pcall(loadstring, source, "ravenb4/" .. name)
    if not compiledOk or type(fnOrErr) ~= "function" then return false, fnOrErr end
    return pcall(fnOrErr, context or {})
end

return Loader
