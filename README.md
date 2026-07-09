# ravenb4

A premium, standalone Roblox UI library and secure module loader inspired by the Raven client style: compact module columns, text-first controls, black/white palette, no outlines, no watermark, and no bundled gameplay logic.

## What is included

- `init.lua` entry point
- `Core/ui.lua` Raven-style module-column UI framework
- `Core/loader.lua` manifest-based secure loader for developer-provided Luraph loadstrings
- `Core/config.lua` JSON config persistence
- `Core/compat.lua` executor compatibility detection
- `manifest.sample.json` example manifest format

The public repo contains only UI, config, compatibility helpers, and a generic loader. Your product modules live outside this repository and are delivered through your manifest.

## Quick start

```lua
local RavenB4 = require(path.to.ravenb4)

local app = RavenB4.new({
    Title = "my client",
    ConfigName = "my_product",
    ManifestUrl = "https://cdn.example.com/manifest.json",
    AutoLoadManifest = true,
})

local combat = app.window:CreateSection("combat")
combat:AddToggle({
    Text = "AutoClicker",
    Flag = "combat.autoclicker",
    Default = false,
    Callback = function(enabled)
        print("AutoClicker:", enabled)
    end,
})

combat:AddButton({
    Text = "Load Combat Pack",
    Callback = function()
        local ok, result = app.loader:Execute("CombatPack", {
            ui = app.window,
            config = app.config,
        })
        if not ok then warn(result) end
    end,
})

local movement = app.window:CreateSection("movement")
movement:AddSlider({
    Text = "Speed",
    Flag = "movement.speed",
    Min = 1,
    Max = 10,
    Default = 5,
    Round = 1,
})

movement:AddDropdown({
    Text = "Mode",
    Flag = "movement.mode",
    Values = { "Normal", "Fast", "Silent" },
    Default = "Normal",
})
```

## Creating your own modules

Modules are normal Lua chunks that you host separately from ravenb4. They should return a function. The loader calls that function with a `context` table that you provide when executing the module.

Example source before obfuscation:

```lua
return function(context)
    local ui = context.ui
    local config = context.config

    local render = ui:CreateSection("render")

    render:AddToggle({
        Text = "Ambience",
        Flag = "render.ambience",
        Default = false,
        Callback = function(enabled)
            print("Ambience toggled", enabled)
        end,
    })

    render:AddSlider({
        Text = "Brightness",
        Flag = "render.brightness",
        Min = 0,
        Max = 100,
        Default = config:Get("render.brightness", 50),
        Round = 5,
        Callback = function(value)
            print("Brightness", value)
        end,
    })
end
```

Recommended module workflow:

1. Write a module chunk like the example above.
2. Test it locally by loading it with `app.loader:Execute("ModuleName", context)` or by temporarily requiring/running the chunk in Studio.
3. Obfuscate the module source with Luraph.
4. Upload the obfuscated output to your CDN or API.
5. Calculate the SHA-256 hash of the exact uploaded source bytes.
6. Publish/update your `manifest.json` entry with the module `name`, `url` or inline `source`, `enabled`, and `sha256`.
7. In your UI, call `app.loader:Execute("ModuleName", { ui = app.window, config = app.config })` from a button or after manifest refresh.

Keep module names stable. Use config flags like `category.module.setting` to avoid collisions between independent modules.

## Manifest format

See `manifest.sample.json`. Each module can provide either:

- `url`: remote URL containing the obfuscated Lua/Luraph source, or
- `source`: inline obfuscated Lua/Luraph source.

When `sha256` is supplied, ravenb4 hashes the final source string before execution and refuses to run it if the hash does not match.
