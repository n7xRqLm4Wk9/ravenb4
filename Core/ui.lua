--!strict
--[[
    ravenb4 UI - Raven-inspired Roblox interface.

    The visual target is the classic compact Raven module board: many small
    text-only columns, tiny category headers, dense module rows, no watermark,
    no outlines, and a black/white monochrome palette.
]]

local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local UI = {}

local Theme = {
    Background = Color3.fromRGB(5, 5, 6),
    Column = Color3.fromRGB(12, 12, 14),
    Row = Color3.fromRGB(18, 18, 20),
    RowHover = Color3.fromRGB(28, 28, 31),
    Text = Color3.fromRGB(245, 245, 245),
    Muted = Color3.fromRGB(165, 165, 165),
    Active = Color3.fromRGB(255, 255, 255),
    Inactive = Color3.fromRGB(105, 105, 105),
}

local function make(className: string, props: {[string]: any}, children: {Instance}?)
    local object = Instance.new(className)
    for key, value in pairs(props) do
        object[key] = value
    end
    for _, child in ipairs(children or {}) do
        child.Parent = object
    end
    return object
end

local function textLabel(text: string, size: number?, color: Color3?)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Font = Enum.Font.Code,
        Text = text,
        TextColor3 = color or Theme.Text,
        TextSize = size or 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
end

local function bindConfig(config: any?, key: string?, default: any, callback: (any) -> ())
    if config and key then
        return config:Bind(key, default, callback)
    end
    callback(default)
    return function(value: any)
        callback(value)
    end
end

local Window = {}
Window.__index = Window

local Section = {}
Section.__index = Section

function UI.CreateWindow(options: {[string]: any})
    local playerGui = Players.LocalPlayer and Players.LocalPlayer:WaitForChild("PlayerGui")
    local parent = options.Parent or playerGui or game:GetService("CoreGui")
    local width = options.Width or 760
    local height = options.Height or 420

    local screen = make("ScreenGui", {
        Name = "ravenb4",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = parent,
    })

    local frame = make("Frame", {
        Name = "Window",
        Size = UDim2.fromOffset(width, height),
        Position = UDim2.new(0.5, -math.floor(width / 2), 0.18, 0),
        BackgroundColor3 = Theme.Background,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        Parent = screen,
    })

    local top = make("TextButton", {
        Name = "DragBar",
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundColor3 = Theme.Background,
        BackgroundTransparency = 0.18,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        Parent = frame,
    })

    local title = textLabel(options.Title or "ravenb4", 12, Theme.Text)
    title.Position = UDim2.fromOffset(8, 0)
    title.Size = UDim2.new(1, -16, 1, 0)
    title.Parent = top

    local content = make("ScrollingFrame", {
        Name = "Columns",
        Position = UDim2.fromOffset(6, 30),
        Size = UDim2.new(1, -12, 1, -36),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Muted,
        AutomaticCanvasSize = Enum.AutomaticSize.XY,
        CanvasSize = UDim2.fromOffset(0, 0),
        ScrollingDirection = Enum.ScrollingDirection.XY,
        Parent = frame,
    }, {
        make("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
            VerticalAlignment = Enum.VerticalAlignment.Top,
        }),
    })

    local self = setmetatable({
        Screen = screen,
        Frame = frame,
        Content = content,
        Config = options.Config,
        Sections = {},
        Theme = Theme,
    }, Window)

    local dragging = false
    local dragStart: Vector3? = nil
    local startPos: UDim2? = nil

    top.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and dragStart and startPos and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    return self
end

function Window:CreateSection(title: string, options: {[string]: any}?)
    options = options or {}
    local holder = make("Frame", {
        Name = title,
        BackgroundColor3 = Theme.Column,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromOffset(options.Width or 96, 0),
        Parent = self.Content,
    })

    local header = make("TextButton", {
        Name = "Header",
        Text = string.lower(title) .. "  -",
        Font = Enum.Font.Code,
        TextSize = 10,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundColor3 = Theme.Background,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Size = UDim2.new(1, 0, 0, 18),
        Parent = holder,
    })

    local rows = make("Frame", {
        Name = "Rows",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.fromOffset(0, 20),
        Size = UDim2.new(1, 0, 0, 0),
        Parent = holder,
    }, {
        make("UIListLayout", {
            Padding = UDim.new(0, 2),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    })

    local pad = make("UIPadding", {
        PaddingLeft = UDim.new(0, 4),
        PaddingRight = UDim.new(0, 4),
    })
    pad.Parent = header

    local section = setmetatable({ Window = self, Holder = holder, Header = header, Rows = rows, Collapsed = false }, Section)
    header.MouseButton1Click:Connect(function()
        section.Collapsed = not section.Collapsed
        rows.Visible = not section.Collapsed
        header.Text = string.lower(title) .. (section.Collapsed and "  +" or "  -")
    end)

    table.insert(self.Sections, section)
    return section
end

function Section:_row(height: number?)
    local row = make("TextButton", {
        BackgroundColor3 = Theme.Row,
        BackgroundTransparency = 0.10,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        Size = UDim2.new(1, 0, 0, height or 20),
        Parent = self.Rows,
    })
    row.MouseEnter:Connect(function()
        row.BackgroundColor3 = Theme.RowHover
    end)
    row.MouseLeave:Connect(function()
        row.BackgroundColor3 = Theme.Row
    end)
    return row
end

function Section:AddToggle(options: {[string]: any})
    local state = options.Default == true
    local row = self:_row(options.Height or 22)
    local marker = textLabel("○", 11, Theme.Inactive)
    marker.Position = UDim2.fromOffset(4, 0)
    marker.Size = UDim2.fromOffset(12, row.Size.Y.Offset)
    marker.Parent = row

    local text = textLabel(options.Text or "Toggle", 11, Theme.Muted)
    text.Position = UDim2.fromOffset(17, 0)
    text.Size = UDim2.new(1, -21, 1, 0)
    text.Parent = row

    local set = bindConfig(self.Window.Config, options.Flag, state, function(nextState)
        state = nextState == true
        marker.Text = state and "●" or "○"
        marker.TextColor3 = state and Theme.Active or Theme.Inactive
        text.TextColor3 = state and Theme.Active or Theme.Muted
        if options.Callback then
            task.spawn(options.Callback, state)
        end
    end)

    row.MouseButton1Click:Connect(function()
        set(not state)
    end)

    return { Set = set, Get = function() return state end }
end

function Section:AddButton(options: {[string]: any})
    local row = self:_row(options.Height or 22)
    local symbol = textLabel(options.Symbol or "›", 11, Theme.Muted)
    symbol.Position = UDim2.fromOffset(4, 0)
    symbol.Size = UDim2.fromOffset(10, row.Size.Y.Offset)
    symbol.Parent = row

    local text = textLabel(options.Text or "Button", 11, Theme.Text)
    text.Position = UDim2.fromOffset(17, 0)
    text.Size = UDim2.new(1, -21, 1, 0)
    text.Parent = row

    row.MouseButton1Click:Connect(function()
        if options.Callback then
            task.spawn(options.Callback)
        end
    end)

    return row
end

function Section:AddSlider(options: {[string]: any})
    local min = options.Min or 0
    local max = options.Max or 100
    local current = options.Default or min
    local row = self:_row(options.Height or 30)

    local text = textLabel(options.Text or "Slider", 11, Theme.Text)
    text.Position = UDim2.fromOffset(4, 0)
    text.Size = UDim2.new(1, -40, 0, 16)
    text.Parent = row

    local value = textLabel(tostring(current), 10, Theme.Muted)
    value.Position = UDim2.new(1, -36, 0, 0)
    value.Size = UDim2.fromOffset(32, 16)
    value.TextXAlignment = Enum.TextXAlignment.Right
    value.Parent = row

    local bar = make("Frame", {
        BackgroundColor3 = Theme.Inactive,
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(4, 20),
        Size = UDim2.new(1, -8, 0, 3),
        Parent = row,
    })
    local fill = make("Frame", {
        BackgroundColor3 = Theme.Active,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(0, 1),
        Parent = bar,
    })

    local set
    set = bindConfig(self.Window.Config, options.Flag, current, function(v)
        current = math.clamp(tonumber(v) or min, min, max)
        if options.Round then
            current = math.floor(current / options.Round + 0.5) * options.Round
        end
        value.Text = tostring(current)
        fill.Size = UDim2.fromScale((current - min) / math.max(max - min, 1), 1)
        if options.Callback then
            task.spawn(options.Callback, current)
        end
    end)

    local function update(x: number)
        set(min + math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1) * (max - min))
    end

    row.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            update(input.Position.X)
        end
    end)
    row.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            update(input.Position.X)
        end
    end)

    return { Set = set, Get = function() return current end }
end

function Section:AddDropdown(options: {[string]: any})
    local choices = options.Values or {}
    local selected = options.Default or choices[1]
    local index = table.find(choices, selected) or 1
    local row = self:_row(options.Height or 22)

    local text = textLabel(options.Text or "Dropdown", 11, Theme.Text)
    text.Position = UDim2.fromOffset(4, 0)
    text.Size = UDim2.new(0.55, -4, 1, 0)
    text.Parent = row

    local value = textLabel(tostring(selected or "none"), 10, Theme.Muted)
    value.Position = UDim2.new(0.55, 0, 0, 0)
    value.Size = UDim2.new(0.45, -4, 1, 0)
    value.TextXAlignment = Enum.TextXAlignment.Right
    value.Parent = row

    local set = bindConfig(self.Window.Config, options.Flag, selected, function(v)
        selected = v
        value.Text = tostring(v)
        local found = table.find(choices, v)
        if found then
            index = found
        end
        if options.Callback then
            task.spawn(options.Callback, v)
        end
    end)

    row.MouseButton1Click:Connect(function()
        if #choices == 0 then
            return
        end
        index = (index % #choices) + 1
        set(choices[index])
    end)

    return { Set = set, Get = function() return selected end }
end

function Window:Destroy()
    self.Screen:Destroy()
end

return UI
