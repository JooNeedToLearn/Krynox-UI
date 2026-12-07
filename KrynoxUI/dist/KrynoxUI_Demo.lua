-- Generated from the library and factory. Do not edit directly.
local UI = (function()

-- ===== SOURCE UNIT: 00_core.lua =====


-- KrynoxUI client UI library
-- Window({Title, Parent?, Size?, Draggable?, Resizable?, Searchable?, Footer?, MinimizeKey?}).
-- A tab accepts AddSection("name") or AddSection({Title, Collapsible, Collapsed}).
-- Optional Flag identifies a control within one window. Window:GetControl(flag) returns its handle.
-- OnChanged(fn) subscribes to future value changes and returns a connection with Disconnect().
-- RightShift toggles the panel. Ctrl+K opens search. The color picker also accepts six-digit HEX input.
-- Mouse, touch and keyboard share the same state. No UI is mounted until Window() is called.
local KrynoxUI = {}
local windows = {}
local buttonActions = setmetatable({}, {__mode = "k"})
local Window, Tab, Section = {}, {}, {}
Window.__index, Tab.__index, Section.__index = Window, Tab, Section
local refreshKeybindLists
local defaultPalette, animateScale, destroyNotices
local function removeItem(items, item)
    local index = table.find(items, item)
    if index then table.remove(items, index) end
end

local bg = Color3.fromRGB(13, 13, 14)
local rail = Color3.fromRGB(18, 18, 19)
local field = Color3.fromRGB(31, 31, 32)
local ink = Color3.fromRGB(243, 243, 243)
local muted = Color3.fromRGB(178, 178, 182)
local accent = Color3.fromRGB(224, 34, 34)
local full = UDim2.fromScale(1, 1)
local glyphs = {
    activity = "⌁", alert = "!", ["alert-circle"] = "ⓘ", ["arrow-left"] = "←", ["arrow-right"] = "→",
    check = "✓", ["chevron-down"] = "⌄", ["chevron-left"] = "‹", ["chevron-right"] = "›", ["chevron-up"] = "⌃",
    clock = "◷", code = "‹›", copy = "▣", crosshair = "⊙", database = "▤", download = "↓",
    ["external-link"] = "↗", file = "▤", filter = "▽", folder = "▱", globe = "◎", grid = "▦",
    heart = "♡", ["help-circle"] = "?", home = "⌂", house = "⌂", image = "▧", info = "ⓘ",
    keyboard = "⌨", layout = "▦", list = "☷", lock = "▣", menu = "≡", monitor = "▣",
    moon = "◐", next = "›", palette = "◒", pause = "Ⅱ", play = "▷", refresh = "↻",
    search = "⌕", settings = "⚙", shield = "⬡", sliders = "≡", star = "☆", table = "▦",
    terminal = "›_", ["toggle-left"] = "○", ["toggle-right"] = "●", trash = "⌫", unlock = "◇",
    user = "◉", users = "◎", warning = "△", zap = "ϟ",
}
KrynoxUI.Icons = glyphs
local obsidianIcons = {home="10723407389",grid="10723424838",sliders="10734963191",palette="10734910430",settings="10734950309",search="10734943674",minus="10734896206",maximize="10734886735",minimize="10734895698",close="10747384394",down="10709790948",right="10709791437",check="10709790644",bell="10709775704",layers="10723424505",keyboard="10723416765",monitor="10734896881",box="10709782497",command="10709811365",activity="10709752035"}
for k,v in pairs({diamond="10723396000",arrow="10709768787",checkcircle="10709790387",reset="10734933222"}) do obsidianIcons[k] = v end
for alias, key in pairs({house="home", layout="grid", ["chevron-down"]="down", ["chevron-right"]="right", ["arrow-right"]="arrow", ["check-circle"]="checkcircle"}) do obsidianIcons[alias] = obsidianIcons[key] end
KrynoxUI.AssetIcons = obsidianIcons

local styleOverrides = setmetatable({}, {__mode = "k"})
local colorRoles = setmetatable({}, {__mode = "k"})
local screenOwners = setmetatable({}, {__mode = "k"})
local tokenOrder = {"Background", "Surface", "SurfaceSecondary", "SurfaceElevated", "Rail", "Field",
    "Border", "Divider", "Text", "TextSecondary", "Muted", "Accent", "AccentHover", "AccentPressed",
    "Selected", "Focus", "Disabled", "Success", "Warning", "Error", "Info"}
local function colorRole(color, palette)
    if palette and typeof(color) == "Color3" then
        for _, role in ipairs(tokenOrder) do if palette[role] == color then return role end end
    end
end
local function new(class, parent, props)
    local object = Instance.new(class)
    local owner = parent and screenOwners[parent]
    if owner then screenOwners[object] = owner end
    for key, value in pairs(props or {}) do
        if typeof(value) == "Color3" and (key:match("Color3$") or key == "Color") and props.Name ~= "Swatch" then
            local role = colorRole(value, defaultPalette) or colorRole(value, owner and owner.theme)
            if role then
                local roles = colorRoles[object] or {}
                roles[key], colorRoles[object] = role, roles
                if owner and owner.theme then value = owner.theme[role] end
            end
        end
        object[key] = value
    end
    object.Parent = parent
    if owner and (object:IsA("GuiButton") or object:IsA("TextBox")) then
        object.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                owner:Focus()
            end
        end)
    end
    return object
end

local function frame(parent, name, size, color)
    return new("Frame", parent, {
        Name = name, Size = size, BackgroundColor3 = color or bg,
        BackgroundTransparency = color and 0 or 1, BorderSizePixel = 0,
    })
end

local function pad(parent, x, y)
    return new("UIPadding", parent, {
        PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x),
        PaddingTop = UDim.new(0, y), PaddingBottom = UDim.new(0, y),
    })
end

local function list(parent, gap)
    return new("UIListLayout", parent, {
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap),
    })
end

local function stack(parent, name, order, gap)
    local box = frame(parent, name, UDim2.new(1, 0, 0, 0))
    box.LayoutOrder = order
    box.AutomaticSize = Enum.AutomaticSize.Y
    list(box, gap)
    return box
end

local function scroll(parent, name)
    return new("ScrollingFrame", parent, {
        Name = name, Size = full, CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
        BorderSizePixel = 0, BackgroundTransparency = 1, ScrollBarThickness = 3,
        ScrollBarImageColor3 = muted, ClipsDescendants = true, Selectable = false,
    })
end

local function label(parent, name, text, order, size, color)
    return new("TextLabel", parent, {
        Name = name, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, Text = text, TextSize = size, TextColor3 = color or ink,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
    })
end

local function button(parent, name, title, order, action)
    local b = new("TextButton", parent, {
        Name = name, Text = title, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 32),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = field, BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = ink, TextWrapped = true,
        AutoButtonColor = false, Selectable = true, TextXAlignment = Enum.TextXAlignment.Left,
    })
    new("UICorner", b, {CornerRadius = UDim.new(0, 7)})
    b:SetAttribute("KrynoxEnabled", true)
    pad(b, 10, 4)
    local outline = new("UIStroke", b, {Name="ControlOutline", Color = defaultPalette.Border, Thickness = 1, Transparency = .35,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
    b.MouseEnter:Connect(function() if outline.Parent and b.Active and b.BackgroundTransparency < 1 then KrynoxUI:_Tween(outline, 0.12, {Transparency = 0.05}) end end)
    b.MouseLeave:Connect(function() if outline.Parent then KrynoxUI:_Tween(outline, 0.12, {Transparency = b.BackgroundTransparency == 1 and 1 or .35}) end end)
    if action then
        buttonActions[b] = action
        b.Activated:Connect(function(...)
            if b.Active and b.Selectable then action(...) end
        end)
        b.Destroying:Connect(function() buttonActions[b] = nil end)
    end
    return b
end

-- Theme roles are explicit for the redesigned shell and stateful accents.
local function visualRole(object, property, role, palette)
    local roles = colorRoles[object] or {}
    roles[property] = role
    colorRoles[object] = roles
    object[property] = palette[role]
end

local function chromeStroke(object, palette, role, transparency, thickness)
    local stroke = new("UIStroke", object, {Thickness = thickness or 1,
        Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
    visualRole(stroke, "Color", role, palette)
    return stroke
end

local function assetIcon(parent, key, size, role)
    if type(key) ~= "string" then return nil end
    local id = obsidianIcons[key] or key:match("^rbxassetid://(%d+)$")
    if not id then return nil end
    local image = new("ImageLabel", parent, {Name="Icon", BackgroundTransparency=1, Size=UDim2.fromOffset(size,size),
        Image="rbxassetid://"..id, ScaleType=Enum.ScaleType.Fit})
    visualRole(image, "ImageColor3", role or "Muted", (screenOwners[parent] and screenOwners[parent].theme) or defaultPalette)
    return image
end

local function fixedButton(parent, name, title, action)
    local b = button(parent, name, title, 0, action)
    b.AutomaticSize, b.TextWrapped = Enum.AutomaticSize.None, false
    b.TextTruncate = Enum.TextTruncate.AtEnd
    b.TextXAlignment = Enum.TextXAlignment.Center
    local inset = b:FindFirstChildOfClass("UIPadding")
    if inset then inset:Destroy() end
    return b
end

local function textbox(parent, name, hint, order)
    local box = new("TextBox", parent, {
        Name = name, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 28),
        BackgroundColor3 = field, BorderSizePixel = 0, Font = Enum.Font.Gotham,
        TextColor3 = ink, PlaceholderColor3 = muted, TextSize = 12,
        Text = "", PlaceholderText = hint, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, Selectable = true,
    })
    new("UICorner", box, {CornerRadius = UDim.new(0, 7)})
    local outline = chromeStroke(box, defaultPalette, "Border", .2)
    box.Focused:Connect(function() visualRole(outline, "Color", "Accent", (screenOwners[box] and screenOwners[box].theme) or defaultPalette) end)
    box.FocusLost:Connect(function() visualRole(outline, "Color", "Border", (screenOwners[box] and screenOwners[box].theme) or defaultPalette) end)
    box:SetAttribute("KrynoxEditable", true)
    pad(box, 12, 0)
    return box
end

local function invoke(fn, ...)
    if not fn then return end
    local ok, message = pcall(fn, ...)
    if not ok then warn("[Krynox UI] " .. tostring(message)) end
end

local function runtimeEnvironment()
    local environment = _G
    if type(getgenv) == "function" then
        local ok, candidate = pcall(getgenv)
        if ok and type(candidate) == "table" then environment = candidate end
    end
    return environment
end

local function runtimeFunction(name)
    local environment = runtimeEnvironment()
    local candidate = environment and environment[name]
    if type(candidate) ~= "function" and _G then candidate = _G[name] end
    if type(candidate) == "function" then return candidate end
    return nil
end

local function sharedWindowRegistry()
    local environment = runtimeEnvironment()
    if type(environment) ~= "table" then return nil end
    local key = "__KrynoxUIWindowRegistry_v1"
    local registry = environment[key]
    if type(registry) ~= "table" then
        registry = {}
        pcall(function() environment[key] = registry end)
    end
    return registry
end

local function guiParentCandidates(mode)
    local candidates, failures = {}, {}
    local function add(name, parent)
        if typeof(parent) == "Instance" then
            for _, item in ipairs(candidates) do if item.Parent == parent then return end end
            candidates[#candidates + 1] = {Name = name, Parent = parent}
        else
            failures[#failures + 1] = name .. ": unavailable"
        end
    end
    local getHui = runtimeFunction("gethui") or runtimeFunction("get_hidden_gui")
    local protectedGui
    if getHui then
        local ok, value = pcall(getHui)
        if ok then protectedGui = value else failures[#failures + 1] = "gethui: " .. tostring(value) end
    else
        failures[#failures + 1] = "gethui: unavailable"
    end
    local coreGui
    local coreOk, coreValue = pcall(function() return game:GetService("CoreGui") end)
    if coreOk then coreGui = coreValue else failures[#failures + 1] = "CoreGui: " .. tostring(coreValue) end
    local playerGui
    local playerOk, playerValue = pcall(function()
        local player = game:GetService("Players").LocalPlayer
        if not player then error("LocalPlayer unavailable") end
        local found
        if type(player.FindFirstChildOfClass) == "function" then
            local findOk, value = pcall(player.FindFirstChildOfClass, player, "PlayerGui")
            if findOk then found = value end
        end
        if found then return found end
        return player:WaitForChild("PlayerGui", 10)
    end)
    if playerOk then playerGui = playerValue else failures[#failures + 1] = "PlayerGui: " .. tostring(playerValue) end

    if mode == "PlayerGui" then
        add("PlayerGui", playerGui)
    elseif mode == "CoreGui" then
        add("CoreGui", coreGui)
    elseif mode == "ProtectedGui" or mode == "GetHui" then
        add("gethui", protectedGui)
        if mode == "ProtectedGui" then add("CoreGui", coreGui) end
    else
        add("gethui", protectedGui)
        add("CoreGui", coreGui)
        add("PlayerGui", playerGui)
    end
    return candidates, failures, {
        GetHui = typeof(protectedGui) == "Instance",
        CoreGui = typeof(coreGui) == "Instance",
        PlayerGui = typeof(playerGui) == "Instance",
    }
end

local function resolveGuiParent(config)
    local mode = config.ParentMode or "Auto"
    assert(mode == "Auto" or mode == "PlayerGui" or mode == "ProtectedGui"
        or mode == "GetHui" or mode == "CoreGui", "ParentMode must be Auto, PlayerGui, ProtectedGui, GetHui or CoreGui")
    local candidates, failures, capabilities
    if config.Parent ~= nil then
        assert(typeof(config.Parent) == "Instance", "Parent must be an Instance")
        candidates, failures, capabilities = {{Name = "Explicit", Parent = config.Parent}}, {}, {}
    else
        candidates, failures, capabilities = guiParentCandidates(mode)
    end
    local preferredName = config.Parent ~= nil and "Explicit"
        or ((mode == "Auto" or mode == "ProtectedGui" or mode == "GetHui") and "gethui"
        or (mode == "CoreGui" and "CoreGui" or "PlayerGui"))
    local report = {
        ParentMode = mode,
        PreferredParentName = preferredName,
        DetectedEnvironment = (runtimeFunction("gethui") or runtimeFunction("get_hidden_gui") or runtimeFunction("getgenv")
            or runtimeFunction("readfile") or runtimeFunction("writefile")) and "Executor" or "RobloxClient",
        Available = capabilities or {},
        FailedChecks = failures,
        FallbackUsed = false,
    }
    for index, candidate in ipairs(candidates) do
        local screen = Instance.new("ScreenGui")
        local ok, err = pcall(function() screen.Parent = candidate.Parent end)
        if ok and screen.Parent == candidate.Parent then
            report.SelectedParentName = candidate.Name
            report.SelectedParent = candidate.Parent
            report.FallbackUsed = candidate.Name ~= preferredName
            return candidate.Parent, screen, report
        end
        pcall(function() screen:Destroy() end)
        report.FailedChecks[#report.FailedChecks + 1] = candidate.Name .. ": " .. tostring(err or "parent assignment rejected")
    end
    error("KrynoxUI could not parent its ScreenGui. Provide a valid explicit Parent or use ParentMode='PlayerGui'. "
        .. table.concat(report.FailedChecks, "; "), 2)
end

local function finite(x)
    return type(x) == "number" and x == x and math.abs(x) < math.huge
end

local function arrayCopy(values)
    if typeof(values) ~= "table" then return values end
    local copy = {}
    for i, v in ipairs(values) do copy[i] = v end
    return copy
end

local function same(a, b)
    if a == b then return true end
    if typeof(a) ~= "table" or typeof(b) ~= "table" or #a ~= #b then return false end
    for i, value in ipairs(a) do if value ~= b[i] then return false end end
    return true
end

local function optionList(values)
    assert(type(values) == "table", "Options must be an array of strings")
    local options, seen = {}, {}
    for _, v in ipairs(values) do
        assert(type(v) == "string", "Dropdown options must be strings")
        if not seen[v] then
            seen[v] = true
            options[#options + 1] = v
        end
    end
    return options
end

local function selection(options, multi, value)
    if not multi then
        for _, option in ipairs(options) do if option == value then return option end end
        return nil
    end
    assert(value == nil or type(value) == "table", "Multi selection must be an array")
    local wanted, selected = {}, {}
    for _, option in ipairs(value or {}) do wanted[option] = true end
    for _, option in ipairs(options) do
        if wanted[option] then selected[#selected + 1] = option end
    end
    return selected
end

local function keyCode(value)
    if value == nil or value == "" then return nil end
    if typeof(value) == "EnumItem" and value.EnumType == Enum.KeyCode then return value end
    assert(type(value) == "string", "Expected a KeyCode or key name")
    local ok, key = pcall(function() return Enum.KeyCode[value] end)
    assert(ok and key, "Unknown KeyCode: " .. value)
    return key
end

local mouseKeys = {MouseButton1 = Enum.UserInputType.MouseButton1, MouseButton2 = Enum.UserInputType.MouseButton2,
    MouseButton3 = Enum.UserInputType.MouseButton3}
local function bindingKey(value)
    if typeof(value) == "EnumItem" and value.EnumType == Enum.UserInputType then
        assert(mouseKeys[value.Name], "Expected a mouse button")
        return value
    end
    return mouseKeys[value] or keyCode(value)
end

local function inputKey(input)
    if input.UserInputType == Enum.UserInputType.Keyboard then return input.KeyCode end
    return mouseKeys[input.UserInputType.Name]
end

local function bindingConflict(w, record, key)
    if not key then return nil end
    if key == w.minKey or key == Enum.KeyCode.Escape then return "Window shortcut" end
    for _, overlay in ipairs(w.keybindLists) do
        if overlay.key == key then return "Keybind List" end
    end
    for _, bind in ipairs(w.binds) do
        if bind ~= record and bind.value == key and not bind.destroyed then return bind.title end
    end
end

local function releaseBinding(c)
    if not c.active or c.mode ~= "Hold" then return end
    c.active = false
    invoke(c.onReleased, c.value, false)
    invoke(c.activationCallback, false, c.value)
end

local function readValue(c, value)
    if c.kind == "Toggle" or c.kind == "Checkbox" then
        assert(type(value) == "boolean", c.kind .. " expects a boolean")
    elseif c.kind == "Input" then
        assert(type(value) == "string", "Input expects text")
    elseif c.kind == "NumberInput" then
        assert(finite(value), "NumberInput expects a finite number")
        value = math.clamp(value, c.min, c.max)
        if value == c.min or value == c.max then return value end
        local steps = math.floor((value - c.min) / c.step + 0.5)
        local snapped = math.clamp(c.min + steps * c.step, c.min, c.max)
        return c.max - value < math.abs(snapped - value) and c.max or snapped
    elseif c.kind == "RangeSlider" then
        assert(type(value) == "table" and finite(value[1]) and finite(value[2]), "RangeSlider expects {min, max}")
        local low = math.clamp(value[1], c.min, c.max)
        local high = math.clamp(value[2], c.min, c.max)
        if low > high then low, high = high, low end
        local function snap(number)
            local steps = math.floor((number - c.min) / c.step + 0.5)
            return math.clamp(c.min + steps * c.step, c.min, c.max)
        end
        return {snap(low), snap(high)}
    elseif c.kind == "Slider" then
        assert(finite(value), "Slider expects a finite number")
        if value <= c.min then return c.min end
        if value >= c.max then return c.max end
        local steps = math.floor((value - c.min) / c.step + 0.5)
        local snapped = math.clamp(c.min + steps * c.step, c.min, c.max)
        if c.max - value < math.abs(snapped - value) then return c.max end
        return snapped
    elseif c.kind == "ColorPicker" then
        assert(typeof(value) == "Color3", "Color picker expects a Color3")
    elseif c.kind == "Dropdown" then
        return selection(c.options, c.multi, value)
    elseif c.kind == "Keybind" then
        return bindingKey(value)
    end
    return value
end

local function notifyChanged(c)
    if c.destroyed or c.window.dead then return end
    if not c.callback and not c.pending and (not c.listeners or #c.listeners == 0) then
        if c.callback then invoke(c.callback, arrayCopy(c.value)) end
        return
    end
    -- Queue nested updates so every observer sees the same order, even when a callback calls SetValue.
    local event = {value = arrayCopy(c.value), listeners = arrayCopy(c.listeners or {})}
    if c.pending then
        table.insert(c.pending, event)
        return
    end
    c.pending = {event}
    local index = 1
    while not c.window.dead and index <= #c.pending do
        local current = c.pending[index]
        if c.destroyed then break end
        invoke(c.callback, arrayCopy(current.value))
        for _, listener in ipairs(current.listeners) do
            if c.window.dead or c.destroyed then break end
            if listener.Connected then invoke(listener.fn, arrayCopy(current.value)) end
        end
        index = index + 1
    end
    c.pending = nil
end

local function clearDependencyLinks(state)
    if state.dependencyConnection then
        pcall(function() state.dependencyConnection:Disconnect() end)
        state.dependencyConnection = nil
    end
    for _, connection in ipairs(state.dependencyConnections or {}) do
        pcall(function() connection:Disconnect() end)
    end
    state.dependencyConnections = {}
end

local function bindDependencies(state, dependencies, mode, isAlive, applyVisibility)
    assert(type(dependencies) == "table" and #dependencies > 0, "Dependencies must be a nonempty array")
    mode = mode or "All"
    assert(mode == "All" or mode == "Any", "Dependency mode must be All or Any")
    local normalized = {}
    local seenParents = {}
    for _, item in ipairs(dependencies) do
        assert(type(item) == "table", "Each dependency must be a table")
        local parent = item.Control or item.Parent
        assert(type(parent) == "table" and type(parent.GetValue) == "function"
            and type(parent.OnChanged) == "function", "Dependency requires a value control handle")
        assert(parent ~= state and parent ~= state.handle, "A control cannot depend on itself")
        assert(parent.window == state.window, "Dependencies must belong to the same window")
        assert(not parent.destroyed, "Dependency parent is destroyed")
        assert(not seenParents[parent], "Duplicate dependency parent")
        seenParents[parent] = true
        local expected = item.Value
        if expected == nil then expected = item.Expected end
        if expected == nil then expected = true end
        normalized[#normalized + 1] = {control = parent, expected = expected}
    end
    -- Replace old subscriptions only after the new dependency set validates fully.
    clearDependencyLinks(state)
    local function evaluate()
        if not isAlive() then return end
        local matched, anyMatched = true, false
        for _, item in ipairs(normalized) do
            local ok, value = pcall(item.control.GetValue, item.control)
            local current = ok and same(value, item.expected)
            matched = matched and current
            anyMatched = anyMatched or current
        end
        applyVisibility(mode == "Any" and anyMatched or matched)
    end
    for _, item in ipairs(normalized) do
        state.dependencyConnections[#state.dependencyConnections + 1] = item.control:OnChanged(evaluate)
    end
    evaluate()
    return state.dependencyConnections
end

local function subscribe(c, fn)
    assert(not c.window.dead and not c.destroyed and type(fn) == "function",
        "Expected a live control, live window, and change listener")
    c.listeners = c.listeners or {}
    local connection = {Connected = true, fn = fn}
    function connection:Disconnect()
        if not self.Connected then return end
        self.Connected, self.fn = false, nil
        local i = table.find(c.listeners, self)
        if i then table.remove(c.listeners, i) end
    end
    table.insert(c.listeners, connection)
    return connection
end

local function setValue(c, value)
    if c.window.dead or c.destroyed then return false, "Control is destroyed" end
    value = readValue(c, value)
    if same(c.value, value) then return false end
    c.value = value
    if c.paint then c.paint() end
    notifyChanged(c)
    if c.kind == "Keybind" and refreshKeybindLists then refreshKeybindLists(c.window) end
    return true
end

local function stopCapture(w)
    local previous = w.capture
    w.capture = nil
    if previous and previous.paint then previous.paint() end
end

local function closeDropdown(w)
    local previous = w.dropdown
    w.dropdown = nil
    if previous and previous.popup then
        w.drag = nil
        local edit = w.input:GetFocusedTextBox()
        if edit and edit:IsDescendantOf(previous.popup) then edit:ReleaseFocus(false) end
        local selected = w.gui.SelectedObject
        if selected and selected:IsDescendantOf(previous.popup) then
            w.gui.SelectedObject = previous.trigger
        end
        previous.popup:Destroy()
        for _, connection in ipairs(previous.popupConnections or {}) do pcall(function() connection:Disconnect() end) end
        if previous.popupConnections then table.clear(previous.popupConnections) end
        previous.popup, previous.refresh, previous.mark = nil, nil, nil
    end
end

-- Surface-level overlays (tooltips, info cards and context menus) are not
-- descendants of the main panel. Track them explicitly so minimize/hide/tab
-- changes cannot leave orphaned floating UI on screen.
local function sectionIsWithin(candidate, root)
    while candidate do
        if candidate == root then return true end
        candidate = candidate.groupParent
    end
    return false
end

local function sectionIsDisabled(section)
    local current = section
    while current do
        if current.disabled == true then return true end
        current = current.groupParent
    end
    return false
end

local function usableBinding(c)
    return not c.destroyed and c.visible ~= false and not c.disabled and
        c.section.tab.visible ~= false and not sectionIsDisabled(c.section)
end

local function applyDisabledState(root, parentDisabled, controlDisabled)
    if not root then return end
    local objects = {root}
    for _, descendant in ipairs(root:GetDescendants()) do objects[#objects + 1] = descendant end
    for _, object in ipairs(objects) do
        if parentDisabled ~= nil then object:SetAttribute("KrynoxParentDisabled", parentDisabled == true) end
        if controlDisabled ~= nil then object:SetAttribute("KrynoxControlDisabled", controlDisabled == true) end
        local allowed = object:GetAttribute("KrynoxEnabled") ~= false
            and object:GetAttribute("KrynoxParentDisabled") ~= true
            and object:GetAttribute("KrynoxControlDisabled") ~= true
        if object:IsA("GuiButton") then
            object.Active, object.Selectable, object.AutoButtonColor = allowed, allowed, false
        elseif object:IsA("TextBox") then
            if not allowed then
                -- TextBox is not a GuiButton: never touch AutoButtonColor here.
                object.Active, object.Selectable, object.TextEditable = false, false, false
            else
                object.Active, object.Selectable = true, true
                object.TextEditable = object:GetAttribute("KrynoxEditable") ~= false
            end
        end
    end
end

local function refreshSectionDisabled(section)
    if not section then return end
    for _, record in ipairs(section.controls or {}) do
        local owner = record.section or section
        local inheritedDisabled = sectionIsDisabled(owner)
        local handle = record.handle
        if record.row then
            local isContainer = record.kind == "Groupbox" or record.kind == "HStack"
                or record.kind == "VStack" or record.kind == "Grid" or record.kind == "Tabbox"
            if isContainer then
                applyDisabledState(record.row, inheritedDisabled, nil)
                if handle and handle.heading and record.kind == "Groupbox" then
                    applyDisabledState(handle.heading, inheritedDisabled, handle.disabled == true)
                end
                if handle and record.kind == "Tabbox" then
                    for _, tab in ipairs(handle.tabs or {}) do
                        if tab.button then
                            local tabDisabled = tab.section and sectionIsDisabled(tab.section) or inheritedDisabled
                            applyDisabledState(tab.button, tabDisabled, handle.disabled == true)
                        end
                    end
                end
            else
                applyDisabledState(record.row, inheritedDisabled, handle and handle.disabled == true or nil)
            end
        end
        if handle and handle.popup then
            applyDisabledState(handle.popup, inheritedDisabled, handle.disabled == true)
        end
        if handle and handle.groupSection then refreshSectionDisabled(handle.groupSection) end
        for _, nested in ipairs(handle and handle.groupSections or {}) do refreshSectionDisabled(nested) end
    end
end

local function applyNestedOverlayDisabled(w, rootSections, disabled)
    for handle in pairs(w.overlays or {}) do
        if handle and not handle.destroyed and handle.section and handle.popup then
            for _, root in ipairs(rootSections or {}) do
                if sectionIsWithin(handle.section, root) then
                    applyDisabledState(handle.popup, disabled, nil)
                    break
                end
            end
        end
    end
end

local function closeWindowOverlays(w, rootSection)
    for handle in pairs(w.overlays or {}) do
        if handle and not handle.destroyed
            and (not rootSection or (handle.section and handle.section.tab == rootSection)
                or sectionIsWithin(handle.section, rootSection)) then
            if type(handle.Close) == "function" then
                invoke(handle.Close, handle)
            elseif handle.popup then
                handle.popup.Visible = false
            end
        end
    end
end

local function sectionCanShowPopout(section, w)
    if not section or section.tab ~= w.active then return false end
    local current = section
    while current do
        if current.disabled == true or current.collapsed == true then return false end
        current = current.groupParent
    end
    return true
end

local function setFloatingPopoutsVisible(w, visible, rootSection)
    for handle, panel in pairs(w.floatingPopouts or {}) do
        if handle and not handle.destroyed and handle.popout == panel and panel.Parent then
            local inScope = rootSection == nil
            if rootSection and handle.groupSection then
                inScope = handle.groupSection.tab == rootSection or sectionIsWithin(handle.groupSection, rootSection)
            end
            if inScope then
                panel.Visible = visible == true and handle.row ~= nil and handle.row.Visible
                    and w.panel ~= nil and w.panel.Visible and not w.dialog and not w.searchView
                    and sectionCanShowPopout(handle.groupSection, w)
            end
        else
            w.floatingPopouts[handle] = nil
        end
    end
end

local function setColorTransparency(c, value)
    assert(c.kind == "ColorPicker", "Transparency is only available for ColorPicker")
    assert(not c.destroyed and not c.window.dead, "ColorPicker is destroyed")
    assert(finite(value), "Transparency must be a finite number")
    value = math.clamp(value, 0, 1)
    if c.transparency == value then return value end
    c.transparency = value
    if c.paint then c.paint() end
    invoke(c.transparencyCallback, value, c.value)
    local listeners = arrayCopy(c.transparencyListeners or {})
    for _, listener in ipairs(listeners) do
        if c.destroyed or c.window.dead then break end
        if listener.Connected then invoke(listener.fn, value, c.value) end
    end
    return value
end

-- One shared Heartbeat connection services every active rainbow picker.
-- The connection is paused while all owning windows are hidden and resumes
-- when a window becomes visible again. This avoids an idle per-frame loop.
local rainbowControls = setmetatable({}, {__mode = "k"})
local rainbowConnection

local function stopRainbowScheduler()
    if rainbowConnection then
        rainbowConnection:Disconnect()
        rainbowConnection = nil
    end
end

local function refreshRainbowScheduler()
    local hasVisible = false
    for control in pairs(rainbowControls) do
        if control.destroyed or control.window.dead then
            rainbowControls[control] = nil
        elseif control.window.panel and control.window.panel.Visible then
            hasVisible = true
        end
    end
    if not hasVisible then
        stopRainbowScheduler()
        return
    end
    if rainbowConnection then return end

    rainbowConnection = game:GetService("RunService").Heartbeat:Connect(function(dt)
        local visible = false
        for control in pairs(rainbowControls) do
            if control.destroyed or control.window.dead then
                rainbowControls[control] = nil
            elseif control.window.panel and control.window.panel.Visible then
                visible = true
                control.rainbowElapsed = (control.rainbowElapsed or 0) + dt
                local rate = tonumber(control.rainbowRate)
                if not finite(rate) then rate = 20 end
                local interval = 1 / math.clamp(rate, 1, 30)
                if control.rainbowElapsed >= interval then
                    control.rainbowElapsed %= interval
                    local speed = tonumber(control.rainbowSpeed)
                    if not finite(speed) then speed = 0.18 end
                    speed = math.clamp(speed, 0.001, 2)
                    control.rainbowHue = ((control.rainbowHue or 0) + speed * interval) % 1
                    setValue(control, Color3.fromHSV(control.rainbowHue, 1, 1))
                end
            end
        end
        if not visible then stopRainbowScheduler() end
    end)
end

local function setColorRainbow(c, enabled)
    assert(c.kind == "ColorPicker", "Rainbow is only available for ColorPicker")
    assert(not c.destroyed and not c.window.dead, "ColorPicker is destroyed")
    enabled = enabled == true
    c.rainbow = enabled
    if not enabled then
        rainbowControls[c] = nil
        if c.paint then c.paint() end
        refreshRainbowScheduler()
        return false
    end
    if rainbowControls[c] then
        refreshRainbowScheduler()
        return true
    end
    c.rainbowHue = select(1, c.value:ToHSV())
    c.rainbowElapsed = 0
    rainbowControls[c] = true
    refreshRainbowScheduler()
    if c.paint then c.paint() end
    return true
end

local PAGE_SIZE = 12

local function pageNav(parent, order, turn)
    local bar = frame(parent, "Pagination", UDim2.new(1, 0, 0, 44))
    bar.LayoutOrder = order
    local prev = button(bar, "Previous", "‹", 1, function() turn(-1) end)
    local nextButton = button(bar, "Next", "›", 3, function() turn(1) end)
    prev.AutomaticSize, nextButton.AutomaticSize = Enum.AutomaticSize.None, Enum.AutomaticSize.None
    prev.Size, nextButton.Size = UDim2.fromOffset(48, 44), UDim2.fromOffset(48, 44)
    nextButton.Position = UDim2.new(1, -48, 0, 0)
    prev.TextXAlignment, nextButton.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
    local count = label(bar, "PageNumber", "", 2, 14, muted)
    count.AutomaticSize = Enum.AutomaticSize.None
    count.Position, count.Size = UDim2.fromOffset(48, 0), UDim2.new(1, -96, 1, 0)
    count.TextXAlignment = Enum.TextXAlignment.Center
    return function(page, total)
        bar.Visible = total > 1
        prev.Visible, nextButton.Visible = page > 1, page < total
        count.Text = ("%d / %d"):format(page, total)
    end
end

local function isPointer(input)
    return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function trackPointer(w, input, update)
    if w.dead or w.drag or not isPointer(input) then return end
    w.drag = {input = input, update = update}
    update(input.Position.X, input.Position.Y)
end

local function dropdownOptionDisabled(c, option)
    local disabled = c.disabledOptions
    if type(disabled) ~= "table" then return false end
    return disabled[option] == true or table.find(disabled, option) ~= nil
end

local function dropdownMatches(query, option, labelText, fuzzy)
    if query == "" then return true end
    local target = string.lower(tostring(labelText or option))
    if string.find(target, query, 1, true) then return true end
    if not fuzzy then return false end
    local cursor = 1
    for index = 1, #query do
        local found = string.find(target, string.sub(query, index, index), cursor, true)
        if not found then return false end
        cursor = found + 1
    end
    return true
end

local function openDropdown(c, row)
    local w = c.window
    if c.destroyed or c.disabled or sectionIsDisabled(c.section) or c.visible == false then return end
    local alreadyOpen = w.dropdown == c
    closeDropdown(w)
    if alreadyOpen then return end
    w.dropdown = c
    local popup = stack(row, "Choices", 4, 4)
    c.popup = popup
    animateScale(popup, 0.985)
    local query = textbox(popup, "Search", "Cari pilihan", 1)
    local slots, matches, checked = {}, {}, {}
    local toolbar = frame(popup, "SelectionActions", UDim2.new(1, 0, 0, 34))
    toolbar.LayoutOrder = 2
    toolbar.Visible = c.multi
    local selectAll = button(toolbar, "SelectAll", "Select all", 1, function()
        if w.dropdown ~= c or not c.multi then return end
        local values = arrayCopy(c.value)
        for _, option in ipairs(matches) do
            if not dropdownOptionDisabled(c, option) and not table.find(values, option) then
                table.insert(values, option)
            end
        end
        setValue(c, values)
    end)
    selectAll.AutomaticSize=Enum.AutomaticSize.None
    selectAll.Size = UDim2.new(0.5, -3, 1, 0)
    selectAll.TextXAlignment = Enum.TextXAlignment.Center
    local clearSelection = button(toolbar, "ClearSelection", "Clear", 2, function()
        if w.dropdown == c and c.multi then setValue(c, {}) end
    end)
    clearSelection.Position = UDim2.new(0.5, 3, 0, 0)
    clearSelection.AutomaticSize=Enum.AutomaticSize.None
    clearSelection.Size = UDim2.new(0.5, -3, 1, 0)
    clearSelection.TextXAlignment = Enum.TextXAlignment.Center
    local items = scroll(popup, "Results")
    items.LayoutOrder = 3
    list(items, 2)
    local empty = label(items, "Empty", "", 0, 14, muted)
    local page = 1
    local pageSize = c.maxVisibleItems or PAGE_SIZE
    local lastSelectedIndex, dragStartOption, dragMoved = nil, nil, false
    local selecting = false
    c.popupConnections = c.popupConnections or {}

    local function addSelected(option)
        if not option or dropdownOptionDisabled(c, option) or table.find(c.value, option) then return end
        local values = arrayCopy(c.value)
        table.insert(values, option)
        setValue(c, values)
    end

    local function selectRange(firstIndex, lastIndex)
        if not firstIndex or not lastIndex then return end
        local values = arrayCopy(c.value)
        local low, high = math.min(firstIndex, lastIndex), math.max(firstIndex, lastIndex)
        for index = low, high do
            local option = c.options[index]
            if option and not dropdownOptionDisabled(c, option) and not table.find(values, option) then
                table.insert(values, option)
            end
        end
        setValue(c, values)
    end
    local updatePager

    local function paintPage()
        local total = math.max(1, math.ceil(#matches / pageSize))
        page = math.clamp(page, 1, total)
        for i, slot in ipairs(slots) do
            slot.value = matches[(page - 1) * pageSize + i]
            slot.button.Visible = slot.value ~= nil
            if slot.value ~= nil then
                local option = slot.value
                local on = checked[option]
                local disabled = dropdownOptionDisabled(c, option)
                local text = c.optionLabels[option] or option
                slot.button.Text = (on and "✓  " or "") .. tostring(text)
                slot.button.TextColor3 = disabled and muted or (on and accent or ink)
                slot.button.Active = not disabled and not c.disabled
                slot.button.Selectable = not disabled and not c.disabled
            end
        end
        empty.Visible = #matches == 0
        empty.Text = #c.options == 0 and "Belum ada pilihan" or "Pilihan tidak ditemukan"
        local remaining = #matches - (page - 1) * pageSize
        items.Size = UDim2.new(1, 0, 0, math.min(180, math.clamp(remaining, 1, pageSize) * 34))
        updatePager(page, total)
    end

    local function filter()
        local needle = query.Visible and string.lower(query.Text) or ""
        table.clear(matches)
        for _, option in ipairs(c.options) do
            local optionLabel = c.optionLabels[option] or option
            if dropdownMatches(needle, option, optionLabel, c.fuzzySearch) then
                matches[#matches + 1] = option
            end
        end
        page = 1
        items.CanvasPosition = Vector2.new(0, 0)
        paintPage()
    end

    updatePager = pageNav(popup, 4, function(delta)
        page = page + delta
        items.CanvasPosition = Vector2.new(0, 0)
        paintPage()
    end)
    c.mark = function()
        table.clear(checked)
        if c.multi then
            for _, value in ipairs(c.value) do checked[value] = true end
        elseif c.value ~= nil then
            checked[c.value] = true
        end
        paintPage()
    end

    c.refresh = function()
        local selected = w.gui.SelectedObject
        if selected and selected:IsDescendantOf(items) then w.gui.SelectedObject = c.trigger end
        query.Visible = c.searchable and (c.searchAlwaysVisible or #c.options >= c.searchThreshold)
        toolbar.Visible = c.multi
        local capacity = math.min(#c.options, pageSize)
        for i = #slots, capacity + 1, -1 do
            slots[i].button:Destroy()
            slots[i] = nil
        end
        for i = #slots + 1, capacity do
            local slot = {}
            slots[i] = slot
            slot.button = button(items, "Option", "", i, function()
                local option = slot.value
                if option == nil or w.dropdown ~= c or dropdownOptionDisabled(c, option) or c.disabled then return end
                if c.multi then
                    if dragMoved then
                        dragMoved = false
                    else
                        local optionIndex = table.find(c.options, option)
                        local shift = w.input:IsKeyDown(Enum.KeyCode.LeftShift)
                            or w.input:IsKeyDown(Enum.KeyCode.RightShift)
                        if shift and lastSelectedIndex then
                            selectRange(lastSelectedIndex, optionIndex)
                        else
                            local values = arrayCopy(c.value)
                            local index = table.find(values, option)
                            if index then table.remove(values, index) else table.insert(values, option) end
                            setValue(c, values)
                        end
                        lastSelectedIndex = optionIndex
                    end
                else
                    closeDropdown(w)
                    setValue(c, option)
                end
            end)
            slot.button.InputBegan:Connect(function(input)
                if c.multi and isPointer(input) and not dropdownOptionDisabled(c, slot.value) then
                    selecting = true
                    dragStartOption = slot.value
                    dragMoved = false
                end
            end)
            slot.button.MouseEnter:Connect(function()
                if not selecting or not c.multi or not slot.value or dropdownOptionDisabled(c, slot.value) then return end
                if slot.value ~= dragStartOption then
                    dragMoved = true
                    local firstIndex = table.find(c.options, dragStartOption)
                    local currentIndex = table.find(c.options, slot.value)
                    if firstIndex then addSelected(dragStartOption) end
                    if firstIndex and currentIndex then selectRange(firstIndex, currentIndex)
                    else addSelected(slot.value) end
                    lastSelectedIndex = currentIndex or lastSelectedIndex
                end
            end)
        end
        filter()
    end
    c.popupConnections[#c.popupConnections + 1] = w.input.InputEnded:Connect(function(input)
        if isPointer(input) then selecting = false; dragStartOption = nil end
    end)
    c.popupConnections[#c.popupConnections + 1] = query:GetPropertyChangedSignal("Text"):Connect(filter)
    c.refresh()
    c.mark()
end

local function parseHex(value)
    if type(value) ~= "string" then return nil end
    local hex = value:match("^%s*#?(%x%x%x%x%x%x)%s*$")
    return hex and Color3.fromHex(hex) or nil
end

local function openColorPicker(c, row)
    local w = c.window
    if c.destroyed or c.disabled or sectionIsDisabled(c.section) or c.visible == false then return end
    local wasOpen = w.dropdown == c
    closeDropdown(w)
    if wasOpen then return end
    w.dropdown = c
    local popup = stack(row, "ColorEditor", 4, 8)
    c.popup = popup
    animateScale(popup, 0.985)
    local white, black = Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 0, 0)
    local plane = frame(popup, "SaturationValue", UDim2.new(1, 0, 0, 110), white)
    plane.Active, plane.LayoutOrder = true, 1
    local tint = new("UIGradient", plane)
    local shade = frame(plane, "Shade", full, black)
    new("UIGradient", shade, {Rotation = 90, Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0),
    })})
    local cursor = frame(plane, "Selection", UDim2.fromOffset(9, 9), white)
    cursor.AnchorPoint = Vector2.new(0.5, 0.5)
    new("UIStroke", cursor, {Color = black, Thickness = 1})
    local hue = frame(popup, "Hue", UDim2.new(1, 0, 0, 44))
    hue.Active, hue.LayoutOrder = true, 2
    local strip = frame(hue, "Spectrum", UDim2.new(1, 0, 0, 12), white)
    strip.Position = UDim2.fromOffset(0, 16)
    local stops = {}
    for i = 0, 6 do
        stops[#stops + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1))
    end
    new("UIGradient", strip, {Color = ColorSequence.new(stops)})
    local tick = frame(strip, "HueMarker", UDim2.fromOffset(3, 18), white)
    tick.AnchorPoint = Vector2.new(0.5, 0.5)
    new("UIStroke", tick, {Color = black, Thickness = 1})

    label(popup, "AlphaLabel", "Transparansi", 3, 13, muted)
    local alphaTrack = frame(popup, "Alpha", UDim2.new(1, 0, 0, 12), c.value)
    alphaTrack.LayoutOrder = 4
    alphaTrack.Active = true
    local alphaGradient = new("UIGradient", alphaTrack, {
        Color = ColorSequence.new(c.value, c.value),
        Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)}),
    })
    local alphaThumb = frame(alphaTrack, "AlphaMarker", UDim2.fromOffset(4, 18), ink)
    alphaThumb.AnchorPoint = Vector2.new(0.5, 0.5)
    new("UIStroke", alphaThumb, {Color = black, Thickness = 1})
    local rainbowButton = button(popup, "Rainbow", "Rainbow: Off", 5, function()
        if c.handle then c.handle:SetRainbow(not c.handle:IsRainbow()) end
    end)
    rainbowButton.LayoutOrder = 5
    label(popup, "HexLabel", "Kode HEX", 6, 13, muted)
    local hex = textbox(popup, "Hex", "#RRGGBB", 7)
    local errorText = label(popup, "HexError", "Gunakan enam digit HEX, misalnya #7755AA.", 8, 13, ink)
    errorText.Visible = false
    local h, s, v = c.value:ToHSV()
    local changing = false

    c.mark = function()
        if not changing then
            local nh, ns, nv = c.value:ToHSV()
            if ns > 0 then h = nh end
            if nv > 0 then s = ns end
            v = nv
        end
        tint.Color = ColorSequence.new(white, Color3.fromHSV(h, 1, 1))
        tick.Position = UDim2.fromScale(h, 0.5)
        cursor.Position = UDim2.fromScale(s, 1 - v)
        alphaThumb.Position = UDim2.fromScale(c.transparency or 0, 0.5)
        alphaGradient.Color = ColorSequence.new(c.value, c.value)
        rainbowButton.Text = c.rainbow and "Rainbow: On" or "Rainbow: Off"
        hex.Text = "#" .. string.upper(c.value:ToHex())
        errorText.Visible = false
    end
    local function apply()
        changing = true
        local rgb = Color3.fromHSV(h, s, v)
        if rgb == c.value then c.mark() else setValue(c, rgb) end
        changing = false
        -- A callback can replace the color or close the editor.
        if c.mark and c.value ~= rgb then c.mark() end
    end
    plane.InputBegan:Connect(function(input)
        trackPointer(w, input, function(x, y)
            if plane.AbsoluteSize.X <= 0 or plane.AbsoluteSize.Y <= 0 then return end
            s = math.clamp((x - plane.AbsolutePosition.X) / plane.AbsoluteSize.X, 0, 1)
            v = 1 - math.clamp((y - plane.AbsolutePosition.Y) / plane.AbsoluteSize.Y, 0, 1)
            apply()
        end)
    end)
    hue.InputBegan:Connect(function(input)
        trackPointer(w, input, function(x)
            if hue.AbsoluteSize.X <= 0 then return end
            h = math.clamp((x - hue.AbsolutePosition.X) / hue.AbsoluteSize.X, 0, 1)
            apply()
        end)
    end)
    alphaTrack.InputBegan:Connect(function(input)
        trackPointer(w, input, function(x)
            if alphaTrack.AbsoluteSize.X <= 0 then return end
            local transparency = math.clamp((x - alphaTrack.AbsolutePosition.X) / alphaTrack.AbsoluteSize.X, 0, 1)
            if c.handle then c.handle:SetTransparency(transparency) end
        end)
    end)
    local function commit()
        local rgb = parseHex(hex.Text)
        if not rgb then errorText.Visible = true return end
        setValue(c, rgb)
        if w.dropdown == c then c.mark() end
    end
    hex.FocusLost:Connect(function(confirmed) if confirmed then commit() end end)
    hex.ReturnPressedFromOnScreenKeyboard:Connect(commit)
    c.mark()
end

-- ===== SOURCE UNIT: 01_control_engine.lua =====
local function renderControl(c, parent, order)
    local w = c.window
    local row = stack(parent, c.kind, order, 4)
    c.row = row
    local kind = c.kind
    local function interactive()
        return not w.dead and not c.destroyed and not c.disabled and c.visible ~= false and not sectionIsDisabled(c.section)
    end
    local palette = w.theme or defaultPalette
    local compact = kind == "Toggle" or kind == "Checkbox"
    local titleParent = row
    if compact then
        titleParent = frame(row, "ControlLine", UDim2.new(1, 0, 0, 25))
        titleParent.LayoutOrder = 1
    end
    if kind ~= "Button" then
        local title = label(titleParent, "Title", c.title, 1, 12)
        if compact then
            title.Size, title.AutomaticSize = UDim2.new(1, -48, 1, 0), Enum.AutomaticSize.None
            title.TextWrapped = false
            title.TextTruncate = Enum.TextTruncate.AtEnd
        end
        title.Font = Enum.Font.GothamMedium
        c.caption = title
    end
    if c.content ~= "" or kind == "Paragraph" then
        c.description = label(row, "Content", c.content, kind == "Button" and 4 or 2, 11, muted)
    end
    if kind == "Button" then
        c.caption = button(row, "Action", c.title, 3, function() if not c.disabled and not sectionIsDisabled(c.section) then invoke(c.callback) end end)
        c.caption.Size = UDim2.new(1,0,0,30)
        c.caption.AutomaticSize=Enum.AutomaticSize.Y
        if c.primary then
            visualRole(c.caption,"BackgroundColor3","AccentPressed",palette)
            visualRole(c.caption,"TextColor3","Text",palette)
            local edge=c.caption:FindFirstChild("ControlOutline"); if edge then visualRole(edge,"Color","Accent",palette) end
        end
        if c.bounceEnabled then c.bounceHandle = KrynoxUI:AddBounce(c.caption, c.bounceScale) end
    elseif compact then
        local b = fixedButton(titleParent, kind == "Checkbox" and "Checkbox" or "Switch", "", function() setValue(c, not c.value) end)
        local width = kind == "Checkbox" and 20 or 38
        b.Size, b.Position = UDim2.fromOffset(width,20), UDim2.new(1,-width-2,.5,-10)
        local outline = b:FindFirstChild("ControlOutline")
        local round = b:FindFirstChildOfClass("UICorner")
        if round then round.CornerRadius = UDim.new(0, kind == "Checkbox" and 5 or 10) end
        local thumb
        if kind == "Toggle" then
            thumb = frame(b,"SwitchThumb",UDim2.fromOffset(14,14),ink)
            new("UICorner",thumb,{CornerRadius=UDim.new(1,0)})
        else
            thumb = assetIcon(b,"check",14,"Text")
            thumb.Position = UDim2.fromOffset(3,3)
        end
        c.paint = function()
            local colors = w.theme or defaultPalette
            visualRole(b,"BackgroundColor3",c.value and "Accent" or "Field",colors)
            if outline then visualRole(outline,"Color",c.value and "Accent" or "Border",colors) end
            if kind == "Toggle" then
                visualRole(thumb,"BackgroundColor3","Text",colors)
                KrynoxUI:_Tween(thumb,.13,{Position=UDim2.fromOffset(c.value and 21 or 3,3)})
            else thumb.Visible=c.value end
        end
    elseif kind == "Input" then
        local box = textbox(row, "Input", c.placeholder, 3)
        c.paint = function() box.Text = c.value end
        box.FocusLost:Connect(function(enterPressed)
            if interactive() and (enterPressed or c.commitOnBlur) then setValue(c, box.Text) end
            if not w.dead then c.paint() end
        end)
        box.ReturnPressedFromOnScreenKeyboard:Connect(function()
            if interactive() then setValue(c, box.Text) end
        end)
    elseif kind == "NumberInput" then
        local boxParent = row
        if c.stepper then
            boxParent = frame(row,"StepperLine",UDim2.new(1,0,0,30)); boxParent.LayoutOrder=3
        end
        local box = textbox(boxParent, "NumberInput", c.placeholder ~= "" and c.placeholder or "Enter number", 3)
        if c.stepper then
            box.Size=UDim2.new(1,-68,0,30); box.Position=UDim2.fromOffset(34,0)
            box.TextXAlignment=Enum.TextXAlignment.Center
            local minus = fixedButton(boxParent,"Decrement","−",function()
                if interactive() then setValue(c, c.value >= c.max and c.min + math.max(0,math.ceil((c.max-c.min)/c.step)-1)*c.step or c.value-c.step) end
            end)
            minus.Size=UDim2.fromOffset(28,30)
            local plus = fixedButton(boxParent,"Increment","+",function()
                if interactive() then setValue(c,c.value+c.step) end
            end)
            plus.Size=UDim2.fromOffset(28,30); plus.Position=UDim2.new(1,-28,0,0)
        end
        c.paint = function() box.Text = tostring(c.value) end
        local function commit()
            if not interactive() then return end
            local parsed = tonumber(box.Text)
            if parsed ~= nil and finite(parsed) then
                setValue(c, parsed)
            else
                box.Text = tostring(c.value)
                warn("[Krynox UI] NumberInput requires a valid finite number")
            end
        end
        box.FocusLost:Connect(function(enterPressed)
            if enterPressed or c.commitOnBlur then commit() else c.paint() end
        end)
        box.ReturnPressedFromOnScreenKeyboard:Connect(commit)
    elseif kind == "Keybind" then
        local b = button(row, "Bind", "", 3, function()
            stopCapture(w)
            w.capture = c
            c.paint()
        end)
        b.Font = Enum.Font.Code
        c.paint = function()
            if w.capture == c then b.Text = "Tekan tombol · Esc batal"
            else b.Text = c.value and c.value.Name or "Pilih tombol" end
        end
    elseif kind == "Slider" then
        local b = fixedButton(row,"Slider","",nil)
        b.LayoutOrder=3; b.Size=UDim2.new(1,0,0,18); b.BackgroundTransparency=1
        local outline=b:FindFirstChild("ControlOutline"); if outline then outline:Destroy() end
        local line=frame(b,"Track",UDim2.new(1,-14,0,4),palette.Border)
        line.Position=UDim2.new(0,7,.5,-2)
        new("UICorner",line,{CornerRadius=UDim.new(1,0)})
        local fill=frame(line,"Fill",UDim2.fromScale(0,1),accent)
        new("UICorner",fill,{CornerRadius=UDim.new(1,0)})
        local thumb=frame(line,"Thumb",UDim2.fromOffset(12,12),ink)
        thumb.AnchorPoint=Vector2.new(.5,.5)
        new("UICorner",thumb,{CornerRadius=UDim.new(1,0)})
        local value = label(row,"Value","",2,11,ink)
        value.TextXAlignment=Enum.TextXAlignment.Right
        -- Reserve value width by placing title and value in a fixed-height header.
        local caption=c.caption
        local head=frame(row,"SliderHeading",UDim2.new(1,0,0,17))
        head.LayoutOrder=1
        caption.Parent=head; caption.AutomaticSize=Enum.AutomaticSize.None; caption.Size=UDim2.new(1,-92,1,0)
        caption.TextWrapped=false; caption.TextTruncate=Enum.TextTruncate.AtEnd
        value.Parent=head; value.AutomaticSize=Enum.AutomaticSize.None; value.Size=UDim2.fromOffset(86,17); value.Position=UDim2.new(1,-86,0,0)
        c.paint=function()
            local ratio=(c.value-c.min)/(c.max-c.min)
            fill.Size=UDim2.fromScale(ratio,1); thumb.Position=UDim2.fromScale(ratio,.5)
            value.Text=string.format("%.8g",c.value)
        end
        c.sliderButton=b
        c.slide=function(x)
            if interactive() and line.AbsoluteSize.X>0 then setValue(c,c.min+math.clamp((x-line.AbsolutePosition.X)/line.AbsoluteSize.X,0,1)*(c.max-c.min)) end
        end
        b.InputBegan:Connect(function(input) if interactive() then trackPointer(w,input,c.slide) end end)
    elseif kind == "RangeSlider" then
        local b = fixedButton(row, "RangeSlider", "", nil)
        b.LayoutOrder=4; b.Size=UDim2.new(1,0,0,20); b.BackgroundTransparency=1
        local outline=b:FindFirstChild("ControlOutline"); if outline then outline:Destroy() end
        local valueLabel=label(row,"RangeValue","",3,11,muted); valueLabel.TextXAlignment=Enum.TextXAlignment.Right
        local track = frame(b, "Track", UDim2.new(1,-14,0,4), palette.Border)
        track.Position = UDim2.new(0, 7, 0.5, -2)
        new("UICorner",track,{CornerRadius=UDim.new(1,0)})
        local fill = frame(track, "SelectedRange", UDim2.fromScale(0, 1), accent)
        local lowThumb = frame(track, "LowThumb", UDim2.fromOffset(12, 12), ink)
        lowThumb.AnchorPoint = Vector2.new(0.5, 0.5)
        local highThumb = frame(track, "HighThumb", UDim2.fromOffset(12, 12), ink)
        highThumb.AnchorPoint = Vector2.new(0.5, 0.5)
        new("UICorner", lowThumb, {CornerRadius=UDim.new(1,0)})
        new("UICorner", highThumb, {CornerRadius=UDim.new(1,0)})
        local activeThumb = "low"
        local function ratio(value) return math.clamp((value - c.min) / (c.max - c.min), 0, 1) end
        c.paint = function()
            local low, high = c.value[1], c.value[2]
            local a, z = ratio(low), ratio(high)
            fill.Position = UDim2.fromScale(a, 0)
            fill.Size = UDim2.fromScale(z - a, 1)
            lowThumb.Position = UDim2.fromScale(a, 0.5)
            highThumb.Position = UDim2.fromScale(z, 0.5)
            valueLabel.Text = string.format("%.8g  -  %.8g", low, high)
        end
        c.rangeButton = b
        c.rangeTrack = track
        c.slideRange = function(x)
            if not interactive() or track.AbsoluteSize.X <= 0 then return end
            local t = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            local nextValue = c.min + t * (c.max - c.min)
            local values = {c.value[1], c.value[2]}
            if activeThumb == "low" then values[1] = math.min(nextValue, values[2]) else values[2] = math.max(nextValue, values[1]) end
            setValue(c, values)
        end
        b.InputBegan:Connect(function(input)
            if not interactive() or not isPointer(input) or track.AbsoluteSize.X <= 0 then return end
            local x = input.Position.X
            local lowX = track.AbsolutePosition.X + ratio(c.value[1]) * track.AbsoluteSize.X
            local highX = track.AbsolutePosition.X + ratio(c.value[2]) * track.AbsoluteSize.X
            activeThumb = math.abs(x - lowX) <= math.abs(x - highX) and "low" or "high"
            c.activeRangeThumb = activeThumb
            trackPointer(w, input, c.slideRange)
        end)
    elseif kind == "ColorPicker" then
        local b = button(row, "ColorPicker", "", 3, function() openColorPicker(c, row) end)
        b.Font = Enum.Font.Code
        c.trigger = b
        local swatch = frame(b, "Swatch", UDim2.fromOffset(24, 18), c.value)
        swatch.AnchorPoint = Vector2.new(1, 0.5)
        swatch.Position = UDim2.fromScale(1, 0.5)
        c.paint = function()
            b.Text = "#" .. string.upper(c.value:ToHex())
            swatch.BackgroundColor3 = c.value
            swatch.BackgroundTransparency = c.transparency or 0
            if c.mark then c.mark() end
        end
    elseif kind == "Dropdown" then
        local b = fixedButton(row, "Dropdown", "", function() openDropdown(c, row) end)
        b.LayoutOrder=3; b.Size=UDim2.new(1,0,0,28); b.TextXAlignment=Enum.TextXAlignment.Left
        local readout=label(b,"SelectionText","",0,12,ink)
        readout.Position=UDim2.fromOffset(9,0); readout.Size=UDim2.new(1,-36,1,0); readout.AutomaticSize=Enum.AutomaticSize.None
        readout.TextWrapped=false; readout.TextTruncate=Enum.TextTruncate.AtEnd
        b.TextTransparency=1
        local arrow=assetIcon(b,"down",13,"Muted"); arrow.AnchorPoint=Vector2.new(1,.5); arrow.Position=UDim2.new(1,-10,.5,0)
        c.trigger = b
        c.paint = function()
            local value = c.value
            if c.multi then
                value = table.concat(c.value, ", ", 1, math.min(2, #c.value))
                if #c.value > 2 then value = value .. "  +" .. (#c.value - 2) end
            end
            b.Text = (value and value ~= "" and value or "Select an option")
            readout.Text=b.Text
            if c.mark then c.mark() end
        end
    end
    if c.paint then c.paint() end
    if c.visible == false then row.Visible = false end
    if c.disabled then applyDisabledState(row, nil, true) end
    if sectionIsDisabled(c.section) then applyDisabledState(row, true, nil) end
end

local function addControl(section, kind, config)
    local w = section.window
    assert(not w.dead and not section.dead and not section.tab.dead, "Container is destroyed")
    if type(config) == "table" and (config.Name or config.Description) then
        config = table.clone(config)
        config.Title = config.Title or config.Name
        config.Content = config.Content or config.Description
    end
    assert(type(config) == "table" and type(config.Title) == "string", "Expected a control Title")
    assert(config.Callback == nil or type(config.Callback) == "function", "Invalid Callback")
    local flag = config.Flag
    if flag ~= nil then
        assert(type(flag) == "string" and flag ~= "" and not w.flags[flag], "Expected a unique nonempty Flag")
    end
    local c = {
        window = w, section = section, kind = kind, title = config.Title, content = tostring(config.Content or ""),
        callback = config.Callback, placeholder = tostring(config.Placeholder or ""),
        mode = kind == "Keybind" and (config.Mode or "Press") or nil,
        activationCallback = kind == "Keybind" and config.ActivationCallback or nil,
        active = kind == "Keybind" and (config.Mode == "Always") or false,
        toggled = false,
        primary = config.Primary == true,
        stepper = config.Stepper == true,
        commitOnBlur = config.CommitOnBlur == true,
        bounceEnabled = kind == "Button" and config.Bounce == true or false,
        bounceScale = config.BounceScale,
        transparency = kind == "ColorPicker" and (finite(tonumber(config.Transparency)) and math.clamp(tonumber(config.Transparency), 0, 1) or 0) or nil,
        transparencyCallback = kind == "ColorPicker" and config.TransparencyCallback or nil,
        transparencyListeners = {},
        rainbow = kind == "ColorPicker" and config.Rainbow == true or false,
        rainbowSpeed = kind == "ColorPicker" and config.RainbowSpeed or nil,
        rainbowRate = kind == "ColorPicker" and config.RainbowRate or nil,
        disabled = config.Disabled == true, visible = config.Visible ~= false,
    }
    local handle = {destroyed = false, window = w}
    function handle:SetTitle(text)
        if w.dead or c.destroyed then return false, "Control is destroyed" end
        assert(type(text) == "string", "Expected title text")
        c.title, handle.title = text, text
        if c.attached then c.attached:SetTitle(text) end
        if c.caption then c.caption.Text = text end
        if w.refreshSearch then w.refreshSearch() end
        if kind == "Keybind" and refreshKeybindLists then refreshKeybindLists(w) end
    end
    function handle:SetContent(text)
        if w.dead or c.destroyed then return false, "Control is destroyed" end
        c.content = tostring(text or "")
        if c.description then
            c.description.Text = c.content
            c.description.Visible = c.content ~= "" or kind == "Paragraph"
        elseif c.row and c.content ~= "" then
            c.description = label(c.row, "Content", c.content, kind == "Button" and 4 or 2, 13, muted)
        end
    end
    function handle:SetVisible(state)
        if w.dead or c.destroyed then return false, "Control is destroyed" end
        c.visible = state == true
        if c.row then c.row.Visible = c.visible end
        if not c.visible then
            if w.drag then w.drag = nil end
            if w.capture == c then stopCapture(w) end
            if w.dropdown == c then closeDropdown(w) end
            if kind == "Keybind" then releaseBinding(c) end
        end
        if c.attached then c.attached:SetVisible(c.visible) end
        if w.refreshSearch then w.refreshSearch() end
        if kind == "Keybind" and refreshKeybindLists then refreshKeybindLists(w) end
    end
    function handle:SetEnabled(state)
        if w.dead or c.destroyed then return false, "Control is destroyed" end
        c.disabled = state ~= true
        if c.attached then c.attached:SetEnabled(state) end
        if c.disabled then
            if w.drag then w.drag = nil end
            if w.capture == c then stopCapture(w) end
            if w.dropdown == c then closeDropdown(w) end
            if kind == "Keybind" then releaseBinding(c) end
        end
        if c.row then applyDisabledState(c.row, nil, c.disabled) end
        if kind == "Keybind" and refreshKeybindLists then refreshKeybindLists(w) end
    end
    function handle:SetDependencies(dependencies, mode)
        assert(not c.destroyed and not w.dead, "Control is destroyed")
        return bindDependencies(c, dependencies, mode, function() return not c.destroyed and not w.dead end,
            function(visible) handle:SetVisible(visible) end)
    end
    function handle:SetDependency(parentHandle, expectedValue)
        local links = handle:SetDependencies({{Control = parentHandle, Value = expectedValue}}, "All")
        return links[1]
    end
    function handle:Destroy()
        if c.destroyed then return end
        if c.ownerConnection then c.ownerConnection:Disconnect(); c.ownerConnection = nil end
        if c.pressTask then task.cancel(c.pressTask); c.pressTask = nil end
        if c.attached then c.attached:Destroy(); c.attached = nil end
        c.destroyed = true
        if kind == "Keybind" then releaseBinding(c) end
        self.destroyed = true
        if kind == "ColorPicker" and c.rainbow then
            c.rainbow = false
            rainbowControls[c] = nil
            refreshRainbowScheduler()
        end
        if c.transparencyListeners then
            for _, listener in ipairs(c.transparencyListeners) do listener.Connected, listener.fn = false, nil end
            table.clear(c.transparencyListeners)
        end
        if w.dropdown == c then closeDropdown(w) end
        if w.capture == c then stopCapture(w) end
        clearDependencyLinks(c)
        if flag and w.flags[flag] == handle then w.flags[flag] = nil end
        for _, listRef in ipairs({c.section.controls, w.binds, w.sliders}) do
            local index = table.find(listRef, c)
            if index then table.remove(listRef, index) end
        end
        if c.listeners then
            for _, listener in ipairs(c.listeners) do
                listener.Connected, listener.fn = false, nil
            end
            table.clear(c.listeners)
        end
        if c.bounceHandle then c.bounceHandle:Destroy(); c.bounceHandle = nil end
        if c.row then c.row:Destroy() end
        c.callback, c.onPressed, c.onReleased, c.activationCallback, c.paint, c.mark, c.refresh, c.slide, c.slideRange = nil, nil, nil, nil, nil, nil, nil, nil, nil
        if w.refreshSearch then w.refreshSearch() end
        if kind == "Keybind" and refreshKeybindLists then refreshKeybindLists(w) end
    end
    if kind ~= "Paragraph" and kind ~= "Button" then
        local default = config.Default
        if (kind == "Toggle" or kind == "Checkbox") and default == nil then default = false end
        if kind == "Input" and default == nil then default = "" end
        if kind == "ColorPicker" then
            if default == nil then default = accent end
            assert(config.TransparencyCallback == nil or type(config.TransparencyCallback) == "function",
                "TransparencyCallback must be a function")
        end
        if kind == "Slider" or kind == "RangeSlider" or kind == "NumberInput" then
            c.min, c.max, c.step = config.Min or 0, config.Max or 100, config.Step or 1
            assert(finite(c.min) and finite(c.max) and finite(c.step)
                and c.max > c.min and c.step > 0, "Slider needs Min < Max and Step > 0")
            if kind == "RangeSlider" then
                if default == nil then default = {c.min, c.max} end
            elseif kind == "NumberInput" then
                if default == nil then default = c.min end
            elseif default == nil then
                default = c.min
            end
        elseif kind == "Dropdown" then
            c.multi = config.Multi == true
            c.options = optionList(config.Options or {})
            assert(config.OptionLabels == nil or type(config.OptionLabels) == "table", "OptionLabels must be a table")
            assert(config.DisabledOptions == nil or type(config.DisabledOptions) == "table", "DisabledOptions must be a table")
            c.optionLabels = config.OptionLabels or {}
            c.disabledOptions = config.DisabledOptions or {}
            c.searchable = config.Searchable ~= false
            c.searchAlwaysVisible = config.SearchAlwaysVisible == true
            c.searchThreshold = math.clamp(math.floor(tonumber(config.SearchThreshold) or 8), 1, 100)
            c.fuzzySearch = config.FuzzySearch == true
            c.maxVisibleItems = math.clamp(math.floor(tonumber(config.MaxVisibleItems) or 12), 1, 20)
        elseif kind == "Keybind" then
            assert(config.OnPressed == nil or type(config.OnPressed) == "function", "Invalid OnPressed")
            assert(config.OnReleased == nil or type(config.OnReleased) == "function", "Invalid OnReleased")
            assert(config.ActivationCallback == nil or type(config.ActivationCallback) == "function", "Invalid ActivationCallback")
            assert(c.mode == "Press" or c.mode == "Toggle" or c.mode == "Hold" or c.mode == "Always",
                "Keybind Mode must be Press, Toggle, Hold, or Always")
            c.onPressed, c.onReleased = config.OnPressed, config.OnReleased
        end
        c.value = readValue(c, default)
        if kind == "Dropdown" then
            if c.multi then
                local filtered = {}
                for _, option in ipairs(c.value) do
                    if not dropdownOptionDisabled(c, option) then filtered[#filtered + 1] = option end
                end
                c.value = filtered
            elseif c.value ~= nil and dropdownOptionDisabled(c, c.value) then
                c.value = nil
                for _, option in ipairs(c.options) do
                    if not dropdownOptionDisabled(c, option) then c.value = option; break end
                end
            end
        end
        if kind == "Keybind" and c.value and w.conflictPolicy == "Reject" then
            local owner = bindingConflict(w, c, c.value)
            assert(not owner, "Key already assigned to " .. tostring(owner))
        end
        function handle:ValidateValue(value)
            readValue(c, value)
            return true
        end
        function handle:GetValue()
            if c.destroyed or w.dead then return nil end
            return arrayCopy(c.value)
        end
        function handle:OnChanged(fn) return subscribe(c, fn) end
        function handle:SetValue(value)
            if c.destroyed or w.dead then return false, "Control is destroyed" end
            if kind == "Dropdown" then
                local candidate = readValue(c, value)
                if c.multi then
                    for _, option in ipairs(candidate) do
                        if dropdownOptionDisabled(c, option) then return false, "Option is disabled: " .. tostring(option) end
                    end
                elseif candidate ~= nil and dropdownOptionDisabled(c, candidate) then
                    return false, "Option is disabled: " .. tostring(candidate)
                end
                value = candidate
            end
            if kind == "Keybind" then
                value = bindingKey(value)
                if c.value == value then return true end
                local owner = bindingConflict(w, c, value)
                if owner and w.conflictPolicy == "Reject" then return false, "Key already assigned to " .. owner end
            end
            if kind == "Keybind" and c.mode == "Hold" and c.active then
                c.active = false
                invoke(c.onReleased, c.value, false)
                invoke(c.activationCallback, false, c.value)
            end
            if kind == "Keybind" then
                c.toggled = false
                c.active = c.mode == "Always" or (c.mode == "Toggle" and c.owner and c.owner.value == true) or false
                c.toggled = c.active and c.mode == "Toggle"
                c.pressToken = (c.pressToken or 0) + 1
            end
            setValue(c, value)
            return true
        end
        if kind == "Toggle" or kind == "Checkbox" then handle.Set = handle.SetValue end
        if kind == "ColorPicker" then
            function handle:GetTransparency()
                if c.destroyed or w.dead then return nil end
                return c.transparency or 0
            end
            function handle:SetTransparency(value) return setColorTransparency(c, value) end
            handle.GetAlpha = handle.GetTransparency
            handle.SetAlpha = handle.SetTransparency
            function handle:OnTransparencyChanged(fn)
                assert(not c.destroyed and type(fn) == "function", "Expected a live ColorPicker and callback")
                local connection = {Connected = true, fn = fn}
                function connection:Disconnect()
                    if not self.Connected then return end
                    self.Connected, self.fn = false, nil
                    local index = table.find(c.transparencyListeners, self)
                    if index then table.remove(c.transparencyListeners, index) end
                end
                table.insert(c.transparencyListeners, connection)
                return connection
            end
            function handle:SetRainbow(enabled) return setColorRainbow(c, enabled) end
            function handle:IsRainbow() return not c.destroyed and c.rainbow == true end
        end
        if kind == "Keybind" then
            function handle:GetMode() if c.destroyed or w.dead then return nil end; return c.mode end
            function handle:SetMode(mode)
                assert(not c.destroyed and not w.dead, "Keybind is destroyed")
                assert(mode == "Press" or mode == "Toggle" or mode == "Hold" or mode == "Always",
                    "Keybind Mode must be Press, Toggle, Hold, or Always")
                if c.mode == "Hold" and c.active then
                    invoke(c.onReleased, c.value, false)
                    invoke(c.activationCallback, false, c.value)
                end
                if c.owner then assert(mode == "Toggle" or mode == "Hold", "Attached binding expects Toggle or Hold") end
                c.mode = mode
                c.toggled = mode == "Toggle" and c.owner ~= nil and c.owner.value == true
                c.active = mode == "Always" or c.toggled
                c.pressToken = (c.pressToken or 0) + 1
                if refreshKeybindLists then refreshKeybindLists(w) end
                return c.mode
            end
            function handle:IsActive() return not w.dead and usableBinding(c) and c.active == true end
            function handle:SetOnPressed(fn)
                assert(not c.destroyed and not w.dead, "Keybind is destroyed")
                assert(fn == nil or type(fn) == "function", "OnPressed must be a function")
                c.onPressed = fn
            end
            function handle:SetOnReleased(fn)
                assert(not c.destroyed and not w.dead, "Keybind is destroyed")
                assert(fn == nil or type(fn) == "function", "OnReleased must be a function")
                c.onReleased = fn
            end
            function handle:SetActivationCallback(fn)
                assert(not c.destroyed and not w.dead, "Keybind is destroyed")
                assert(fn == nil or type(fn) == "function", "ActivationCallback must be a function")
                c.activationCallback = fn
            end
        end
        if kind == "Dropdown" then
            function handle:SetOptions(values)
                if w.dead or c.destroyed then return false, "Dropdown is destroyed" end
                local options = optionList(values)
                if same(options, c.options) then return end
                local previous = c.value
                c.options = options
                c.value = selection(options, c.multi, previous)
                if c.multi then
                    local filtered = {}
                    for _, option in ipairs(c.value) do
                        if not dropdownOptionDisabled(c, option) then filtered[#filtered + 1] = option end
                    end
                    c.value = filtered
                elseif c.value ~= nil and dropdownOptionDisabled(c, c.value) then
                    c.value = nil
                    for _, option in ipairs(options) do
                        if not dropdownOptionDisabled(c, option) then c.value = option; break end
                    end
                end
                if c.refresh then c.refresh() end
                if c.paint then c.paint() end
                if not same(previous, c.value) then notifyChanged(c) end
            end
            handle.SetValues = handle.SetOptions
            function handle:SetDisabledOptions(values)
                if w.dead or c.destroyed then return false, "Dropdown is destroyed" end
                assert(type(values)=="table", "DisabledOptions must be a table")
                local disabled={}
                for key, value in pairs(values) do
                    if type(key)=="number" and type(value)=="string" then disabled[value]=true
                    elseif type(key)=="string" and type(value)=="boolean" then disabled[key]=value
                    else error("Expected array of option names or map of booleans",2) end
                end
                local previous=arrayCopy(c.value)
                c.disabledOptions=disabled
                if c.multi then
                    local allowed={}
                    for _, option in ipairs(c.value) do if not dropdownOptionDisabled(c,option) then allowed[#allowed+1]=option end end
                    c.value=allowed
                elseif c.value~=nil and dropdownOptionDisabled(c,c.value) then
                    c.value=nil
                    for _, option in ipairs(c.options) do if not dropdownOptionDisabled(c,option) then c.value=option; break end end
                end
                if c.refresh then c.refresh() end
                if c.paint then c.paint() end
                if not same(previous,c.value) then notifyChanged(c) end
                return true
            end
            function handle:GetDisabledOptions()
                if c.destroyed or w.dead then return nil end
                local result={}
                for _, option in ipairs(c.options) do if dropdownOptionDisabled(c,option) then result[#result+1]=option end end
                return result
            end
        end
    end
    handle.title = c.title
    c.handle = handle
    if flag then w.flags[flag] = handle end
    table.insert(section.controls, c)
    if kind == "Keybind" then
        table.insert(w.binds, c)
        if refreshKeybindLists then refreshKeybindLists(w) end
    end
    if kind == "Slider" or kind == "RangeSlider" then table.insert(w.sliders, c) end
    if section.body then
        renderControl(c, section.body, #section.controls)
        if w.theme and KrynoxUI.ApplyThemeToObject then KrynoxUI.ApplyThemeToObject(c.row, w.theme) end
    end
    if kind == "ColorPicker" and c.rainbow then setColorRainbow(c, true) end
    if w.refreshSearch then w.refreshSearch() end
    if kind == "Toggle" or kind == "Checkbox" then
        function handle:AttachKeybind(options)
            assert(not c.destroyed and not w.dead, "Toggle is destroyed")
            assert(not c.attached or c.attached.destroyed, "Toggle already has a keybind")
            local settings = type(options) == "table" and table.clone(options) or {Default = options}
            settings.Title = settings.Title or c.title
            settings.Mode = settings.Mode or "Toggle"
            assert(settings.Mode == "Toggle" or settings.Mode == "Hold", "AttachKeybind expects Toggle or Hold")
            settings.Visible, settings.Disabled = c.visible, c.disabled
            local callback = settings.ActivationCallback
            settings.ActivationCallback = function(active, key)
                if not c.destroyed then handle:SetValue(active) end
                invoke(callback, active, key)
            end
            local bind = addControl(section, "Keybind", settings)
            local record = w.binds[#w.binds]
            local function synchronize(value)
                if bind.destroyed or record.mode ~= "Toggle" then return end
                record.active, record.toggled = value, value
                refreshKeybindLists(w)
            end
            record.owner = c
            record.ownerConnection = handle:OnChanged(synchronize)
            c.attached = bind
            synchronize(c.value)
            return bind
        end
        if config.Keybind then
            local ok, message = pcall(handle.AttachKeybind, handle, config.Keybind)
            if not ok then handle:Destroy(); error(message, 2) end
        end
    end
    return handle
end

for _, kind in ipairs({"Paragraph", "Button", "Toggle", "Checkbox", "Input", "NumberInput", "Slider", "RangeSlider", "Dropdown", "Keybind", "ColorPicker"}) do
    Section["Add" .. kind] = function(section, config) return addControl(section, kind, config) end
end

Section.AddColorpicker = Section.AddColorPicker

function Section:AddStepper(config)
    assert(type(config)=="table", "Expected Stepper configuration")
    local copy=table.clone(config)
    copy.Stepper=true
    if copy.CommitOnBlur == nil then copy.CommitOnBlur=true end
    return addControl(self,"NumberInput",copy)
end

-- ===== SOURCE UNIT: 02_navigation_search.lua =====
local function mountSection(s)
    if s.body then return end
    s.body = stack(s.container, "Controls", 2, 5)
    pad(s.body,10,7)
    s.body.Visible = not s.collapsed
    for i, c in ipairs(s.controls) do renderControl(c, s.body, i) end
end

function Section:IsCollapsed()
    return self.collapsed
end

function Section:IsEnabled()
    return not self.dead and not self.window.dead and not sectionIsDisabled(self)
end

function Section:SetEnabled(enabled)
    if self.dead or self.window.dead then return false, "Container is destroyed" end
    self.disabled = enabled ~= true
    local inheritedDisabled = sectionIsDisabled(self)
    if inheritedDisabled then
        if self.window.dropdown and sectionIsWithin(self.window.dropdown.section, self) then
            closeDropdown(self.window)
        end
        if self.window.capture and sectionIsWithin(self.window.capture.section, self) then
            stopCapture(self.window)
        end
        closeWindowOverlays(self.window, self)
        setFloatingPopoutsVisible(self.window, false, self)
        local focused = self.window.input:GetFocusedTextBox()
        local function containsFocused(section)
            if not section then return false end
            if section.body and focused and focused:IsDescendantOf(section.body) then return true end
            for _, record in ipairs(section.controls or {}) do
                if record.row and focused and focused:IsDescendantOf(record.row) then return true end
                local handle = record.handle
                if handle and handle.popout and focused and focused:IsDescendantOf(handle.popout) then return true end
                if handle and handle.groupSection and containsFocused(handle.groupSection) then return true end
                for _, nested in ipairs(handle and handle.groupSections or {}) do
                    if containsFocused(nested) then return true end
                end
            end
            return false
        end
        if focused and containsFocused(self) then focused:ReleaseFocus(false) end
    end
    if self.container then
        applyDisabledState(self.container, inheritedDisabled, nil)
        if self.heading then applyDisabledState(self.heading, inheritedDisabled, nil) end
    end
    if self.tabboxTab and self.tabboxTab.button then
        applyDisabledState(self.tabboxTab.button, inheritedDisabled, nil)
    end
    refreshSectionDisabled(self)
    for _, bind in ipairs(self.window.binds) do if not usableBinding(bind) then releaseBinding(bind) end end
    refreshKeybindLists(self.window)
    applyNestedOverlayDisabled(self.window, {self}, inheritedDisabled)
    if not inheritedDisabled and self.window.panel.Visible and not self.window.dialog and not self.window.searchView
        and not self.collapsed and self.tab == self.window.active then
        setFloatingPopoutsVisible(self.window, true, self)
    end
    return true
end

function Section:SetDisabled(disabled)
    return self:SetEnabled(disabled ~= true)
end

function Section:SetCollapsed(state)
    if self.window.dead or not self.collapsible then return end
    state = state == true
    if self.collapsed == state then return end
    self.collapsed = state
    if not self.container then return end
    local w = self.window
    if state and self.body then
        if w.dropdown and sectionIsWithin(w.dropdown.section, self) then closeDropdown(w) end
        if w.capture and sectionIsWithin(w.capture.section, self) then stopCapture(w) end
        closeWindowOverlays(w, self)
        setFloatingPopoutsVisible(w, false, self)
        w.drag = nil
        local focused = w.input:GetFocusedTextBox()
        if focused and focused:IsDescendantOf(self.body) then focused:ReleaseFocus(false) end
        local selected = w.gui.SelectedObject
        if selected and selected:IsDescendantOf(self.body) then w.gui.SelectedObject = self.heading end
    elseif not state then
        mountSection(self)
    end
    if self.body then self.body.Visible = not state end
    if not state then setFloatingPopoutsVisible(w, w.panel.Visible and not sectionIsDisabled(self), self) end
    self.heading.Text = self.name
    if self.headingArrow then self.headingArrow.Rotation = state and -90 or 0 end
    if self.headingLine then self.headingLine.Visible = not state end
end

local function renderSection(s)
    local parent = s.tab.page
    if s.tab.columnWide and s.tab.columnHosts then parent = s.tab.columnHosts[s.column or 1] end
    s.container = stack(parent, "Section", s.order, 0)
    local colors = s.window.theme or defaultPalette
    visualRole(s.container, "BackgroundColor3", "Surface", colors)
    s.container.BackgroundTransparency = 0
    new("UICorner", s.container, {CornerRadius = UDim.new(0, 9)})
    chromeStroke(s.container, colors, "Border", 0.12)
    local head=frame(s.container,"SectionHeader",UDim2.new(1,0,0,32)); head.LayoutOrder=0
    local glyph=assetIcon(head,s.icon or "layers",16,"Accent")
    if glyph then glyph.Position=UDim2.fromOffset(11,8) end
    local left=glyph and 36 or 11
    if s.collapsible then
        s.heading = fixedButton(head, "Heading", s.name, function() s:SetCollapsed(not s.collapsed) end)
        s.heading.BackgroundTransparency = 1
        local outline=s.heading:FindFirstChild("ControlOutline"); if outline then outline:Destroy() end
        s.heading.TextXAlignment=Enum.TextXAlignment.Left
        s.headingArrow=assetIcon(head,"down",13,"Muted")
        s.headingArrow.AnchorPoint=Vector2.new(1,.5); s.headingArrow.Position=UDim2.new(1,-11,.5,0); s.headingArrow.Rotation=s.collapsed and -90 or 0
        s.headingArrow.Active=true
        s.headingArrow.InputBegan:Connect(function(input) if isPointer(input) and not sectionIsDisabled(s) then s:SetCollapsed(not s.collapsed) end end)
    else
        s.heading = label(head,"Heading",s.name,0,13)
        s.heading.AutomaticSize=Enum.AutomaticSize.None
    end
    s.heading.Position=UDim2.fromOffset(left,0); s.heading.Size=UDim2.new(1,-left-(s.collapsible and 30 or 10),1,0)
    s.heading.TextSize=13; s.heading.Font=Enum.Font.GothamBold; s.heading.TextWrapped=false; s.heading.TextTruncate=Enum.TextTruncate.AtEnd
    s.headingLine=frame(s.container,"SectionDivider",UDim2.new(1,0,0,1),colors.Border); s.headingLine.LayoutOrder=1; s.headingLine.Visible=not s.collapsed
    if sectionIsDisabled(s) then
        applyDisabledState(s.container, true, nil)
        applyDisabledState(s.heading, true, nil)
    end
    if not s.collapsed then mountSection(s) end
    if s.window.theme then KrynoxUI.ApplyThemeToObject(s.container,s.window.theme) end
end

function Tab:AddSection(config)
    assert(not self.dead and not self.window.dead, "Tab is destroyed")
    if type(config) == "string" then config = {Title = config} end
    assert(type(config) == "table" and type(config.Title) == "string", "Expected a section Title")
    local section = setmetatable({
        name = config.Title, icon = config.Icon, tab = self, window = self.window, order = #self.sections + 1,
        controls = {}, collapsible = config.Collapsible == true or config.Collapsed == true,
        column = config.Column == 2 and 2 or (config.Column == 1 and 1 or ((#self.sections % 2) + 1)),
        collapsed = config.Collapsed == true, disabled = config.Disabled == true,
    }, Section)
    table.insert(self.sections, section)
    if self.page then renderSection(section) end
    return section
end

local function paintTab(tab, active)
    local palette = tab.window.theme or defaultPalette
    tab.marker.Visible = active
    if tab.image then visualRole(tab.image,"ImageColor3",active and "Accent" or "Muted",palette) end
    tab.button.BackgroundTransparency = active and 0 or 1
    visualRole(tab.button, "BackgroundColor3", active and "Selected" or "Field", palette)
    visualRole(tab.button, "TextColor3", active and "Text" or "Muted", palette)
    if tab.navTitle then visualRole(tab.navTitle,"TextColor3",active and "Text" or "Muted",palette) end
    visualRole(tab.marker, "BackgroundColor3", "Accent", palette)
    if tab.activeStroke then
        visualRole(tab.activeStroke, "Color", "Accent", palette)
        tab.activeStroke.Transparency = active and 0.7 or 1
    end
end

local function updateTabColumns(tab)
    if not tab.columnHosts or not tab.page then return end
    local w = tab.window
    local width = w.bounds and w.bounds.width or 760
    local contentWidth = width - 16 - (w.mobile and 0 or 160) - 16
    local wide = tab.columns == 2 and contentWidth * math.min(tab.columnRatio,1-tab.columnRatio) - 4 >= 230
    if tab.columnWide == wide then return end
    tab.columnWide = wide
    tab.columnsHost.Visible = wide
    for _, section in ipairs(tab.sections) do
        if section.container then
            section.container.Parent = wide and tab.columnHosts[section.column or 1] or tab.page
        end
    end
end

local function mountTabPage(tab)
    if tab.page then return end
    local w = tab.window
    tab.page = scroll(w.pages, "Page")
    tab.page.Visible = false
    pad(tab.page, 7, 4)
    list(tab.page, 8)
    local intro = stack(tab.page, "PageIntro", 0, 2)
    tab.pageTitle = label(intro, "PageTitle", tab.name, 1, 22, ink)
    tab.pageTitle.Font = Enum.Font.GothamBold
    tab.pageDescription=label(intro, "PageDescription", tab.description, 2, 12, muted)
    tab.pageDescription.Visible=tab.description ~= ""
    do
        local host = stack(tab.page, "SectionColumns", 1, 8)
        local horizontal = host:FindFirstChildOfClass("UIListLayout")
        horizontal.FillDirection = Enum.FillDirection.Horizontal
        horizontal.VerticalAlignment = Enum.VerticalAlignment.Top
        tab.columnsHost = host
        tab.columnHosts = {}
        for column = 1, 2 do
            local box = stack(host, "Column" .. column, column, 8)
            box.Size = UDim2.new(column == 1 and tab.columnRatio or 1 - tab.columnRatio, -4, 0, 0)
            tab.columnHosts[column] = box
        end
        updateTabColumns(tab)
    end
    for _, section in ipairs(tab.sections) do renderSection(section) end
end

local function selectTab(w, tab)
    if w.active == tab or (tab and (tab.dead or not tab.visible)) then return end
    closeDropdown(w)
    local old = w.active
    if old then
        closeWindowOverlays(w, old)
        setFloatingPopoutsVisible(w, false, old)
    end
    stopCapture(w)
    w.drag = nil
    if old then
        local selected = w.gui.SelectedObject
        if selected and selected:IsDescendantOf(old.page) then w.gui.SelectedObject = tab and tab.button or nil end
        old.page.Visible = false
        paintTab(old, false)
    end
    w.active = tab
    if w.statusLabel then w:SetStatus(tab and tab.name or "Ready") end
    if w.emptyState then w.emptyState.Visible = tab == nil end
    if not tab then return end
    paintTab(tab, true)
    mountTabPage(tab)
    tab.page.Visible = true
    if w.theme then KrynoxUI.ApplyThemeToObject(tab.page, w.theme) end
    -- Page changes do not scale the scroll viewport.
    setFloatingPopoutsVisible(w, true, tab)
    invoke(tab.onSelected, tab)
    if not w.dead and w.active == tab then invoke(w.onTabSelected, tab) end
end

function Tab:Select()
    if not self.dead and not self.window.dead then selectTab(self.window, self) end
end

function Window:CloseSearch()
    if not self.searchView then return end
    if self.input:GetFocusedTextBox() == self.searchInput then self.searchInput:ReleaseFocus(false) end
    local selected = self.gui.SelectedObject
    if selected and selected:IsDescendantOf(self.searchView) then self.gui.SelectedObject = self.findButton end
    self.searchView:Destroy()
    self.searchView, self.searchInput, self.refreshSearch = nil, nil, nil
    self.workspace.Visible = true
    setFloatingPopoutsVisible(self, self.panel.Visible and not self.dialog)
end

local function reveal(c)
    if c.tabTarget then
        local t = c.tabTarget
        if not t.dead and t.visible then t.window:CloseSearch(); t:Select() end
        return
    end
    local controlSection = c.section
    local w=c.window
    local chain, s={},controlSection
    while s do table.insert(chain,1,s); s=s.groupParent end
    s=chain[1]
    w:CloseSearch()
    s.tab:Select()
    for i, section in ipairs(chain) do
        if section.SetCollapsed then section:SetCollapsed(false) end
        if i>1 then
            for _, record in ipairs(chain[i-1].controls or {}) do
                local h=record.handle
                if h and (h.groupSection==section or table.find(h.groupSections or {},section)) and h.SetCollapsed then h:SetCollapsed(false) end
            end
        end
        if section.tabbox and section.tabboxTab then section.tabbox:Select(section.tabboxTab.name) end
    end
    local row, page = c.row, s.tab.page
    if not row then return end
    -- Position can settle one scheduler turn after mounting a previously unopened page.
    local function scrollToRow()
        if w.dead or w.active ~= s.tab or s.collapsed or not row.Parent then return end
        local y = page.CanvasPosition.Y + row.AbsolutePosition.Y - page.AbsolutePosition.Y - 12
        page.CanvasPosition = Vector2.new(0, math.max(0, y))
    end
    scrollToRow()
    if w.revealTask then task.cancel(w.revealTask) end
    w.revealTask = task.defer(function()
        w.revealTask = nil
        scrollToRow()
    end)
    for _, item in ipairs(row:GetChildren()) do
        if item:IsA("GuiObject") and item.Selectable then
            w.gui.SelectedObject = item
            return
        end
    end
    w.gui.SelectedObject = s.tab.button
end

function Window:OpenSearch(initial)
    if self.dead or not self.findButton or self.dialog then return end
    if self.commandPaletteView then self:CloseCommandPalette() end
    self:Restore()
    if self.searchView then
        if initial ~= nil then self.searchInput.Text = tostring(initial) end
        self.searchInput:CaptureFocus()
        return
    end
    closeDropdown(self)
    closeWindowOverlays(self)
    setFloatingPopoutsVisible(self, false)
    stopCapture(self)
    self.drag = nil
    local view = frame(self.panel, "FeatureSearch", UDim2.new(1,-16,1,-16), bg)
    view.Position=UDim2.fromOffset(8,8); new("UICorner",view,{CornerRadius=UDim.new(0,10)})
    self.searchView = view
    self.workspace.Visible = false

    local bar = frame(view, "Header", UDim2.new(1, 0, 0, 48), rail)
    local heading = label(bar, "Title", KrynoxUI:Translate("Search"), 0, 18)
    heading.Font, heading.AutomaticSize = Enum.Font.GothamBold, Enum.AutomaticSize.None
    heading.Position, heading.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -100, 1, 0)
    local back = button(bar, "Back", KrynoxUI:Translate("Back"), 0, function() self:CloseSearch() end)
    back.Size, back.Position = UDim2.fromOffset(84, 44), UDim2.new(1, -88, 0, 2)

    local query = textbox(view, "Query", KrynoxUI:Translate("SearchHint"), 0)
    query.Size, query.Position = UDim2.new(1, -24, 0, 44), UDim2.fromOffset(12, 56)
    self.searchInput = query
    local results = scroll(view, "Matches")
    results.Position, results.Size = UDim2.fromOffset(12, 108), UDim2.new(1, -24, 1, -158)
    list(results, 2)
    local empty = label(results, "Empty", "", 0, 14, muted)
    local footer = frame(view, "Footer", UDim2.new(1, -24, 0, 44))
    footer.Position = UDim2.new(0, 12, 1, -48)

    local matches, slots = {}, {}
    local page = 1
    local updatePager
    local function paint()
        local total = math.max(1, math.ceil(#matches / PAGE_SIZE))
        page = math.clamp(page, 1, total)
        local n = math.min(PAGE_SIZE, #matches - (page - 1) * PAGE_SIZE)
        for i = #slots + 1, n do
            local slot = {}
            slot.button = button(results, "Match", "", i, function()
                if slot.control then reveal(slot.control) end
            end)
            slots[i] = slot
        end
        for i, slot in ipairs(slots) do
            local c = matches[(page - 1) * PAGE_SIZE + i]
            slot.control = c
            slot.button.Visible = c ~= nil
            if c then
                if c.tabTarget then slot.button.Text = c.title .. "  ·  Tab"
                else slot.button.Text = c.title .. "\n" .. c.section.tab.name .. "  /  " .. c.section.name end
            end
        end
        empty.Visible = #matches == 0
        empty.Text = query.Text == "" and KrynoxUI:Translate("EmptyControls") or KrynoxUI:Translate("NoResults")
        results.CanvasPosition = Vector2.new(0, 0)
        updatePager(page, total)
    end

    updatePager = pageNav(footer, 0, function(delta)
        page = page + delta
        paint()
    end)
    self.refreshSearch = function()
        local needle = query.Text:lower():match("^%s*(.-)%s*$")
        table.clear(matches)
        local seenControls, seenSections = {}, {}

        local function collect(section, inheritedMatch)
            if not section or seenSections[section] then return end
            seenSections[section] = true
            local sectionMatch = inheritedMatch or needle == ""
                or string.find(tostring(section.name or ""):lower(), needle, 1, true) ~= nil
            for _, control in ipairs(section.controls or {}) do
                if not seenControls[control] and control.visible ~= false and (not control.row or control.row.Visible) and (not control.handle or not control.handle.destroyed) then
                    local titleMatch = string.find(tostring(control.title or ""):lower(), needle, 1, true) ~= nil
                    local controlMatch = sectionMatch or titleMatch
                    if controlMatch then
                        seenControls[control] = true
                        matches[#matches + 1] = control
                    end
                    local handle = control.handle
                    if handle then
                        if handle.groupSection then collect(handle.groupSection, controlMatch) end
                        for _, nestedSection in ipairs(handle.groupSections or {}) do
                            collect(nestedSection, controlMatch)
                        end
                    end
                end
            end
        end

        for _, tab in ipairs(self.tabs) do
            local tabMatch = needle == ""
                or string.find(tostring(tab.name or ""):lower(), needle, 1, true) ~= nil
            if tab.visible then
                if needle ~= "" and (tabMatch or tab.description:lower():find(needle, 1, true)) then
                    table.insert(matches, {title = tab.name, tabTarget = tab})
                end
                for _, section in ipairs(tab.sections) do collect(section, tabMatch) end
            end
        end
        page = 1
        paint()
    end
    query.Text = tostring(initial or "")
    query:GetPropertyChangedSignal("Text"):Connect(self.refreshSearch)
    local function enterResult()
        local first = matches[(page - 1) * PAGE_SIZE + 1]
        if self.searchView == view and first then reveal(first) end
    end
    query.FocusLost:Connect(function(confirmed)
        if confirmed then enterResult() end
    end)
    query.ReturnPressedFromOnScreenKeyboard:Connect(enterResult)
    self.refreshSearch()
    self.gui.SelectedObject = query
    query:CaptureFocus()
end

local function sizeTab(tab, mobile)
    local b = tab.button
    if mobile then
        b.Size = UDim2.fromOffset(118, 34)
        b.AutomaticSize = Enum.AutomaticSize.None
        b.TextWrapped = false
        tab.marker.Size, tab.marker.Position = UDim2.new(1, -14, 0, 2), UDim2.new(0, 7, 1, -3)
    else
        b.Size = UDim2.new(1, -3, 0, 34)
        b.AutomaticSize = Enum.AutomaticSize.None
        b.TextWrapped = false
        tab.marker.Size, tab.marker.Position = UDim2.fromOffset(3, 20), UDim2.new(0, 1, 0.5, -10)
    end
    b.TextTruncate = Enum.TextTruncate.AtEnd
    tab:UpdateLabel()
end

function Window:AddTab(config)
    assert(not self.dead and type(config) == "table" and type(config.Name) == "string", "Expected a tab Name")
    local group = config.Group
    assert(group == nil or (group.window == self and group.children and not group.dead), "Invalid tab group")
    local tab = setmetatable({name = config.Name, window = self, sections = {}, group = group,
        visible = config.Visible ~= false, onSelected = config.OnSelected,
        columns = config.Columns == 1 and 1 or 2,
        columnRatio = math.clamp(tonumber(config.ColumnRatio) or 0.5, 0.4, 0.6),
        description = tostring(config.Description or ""), badge = tostring(config.Badge or "")}, Tab)
    local icon = config.Icon
    local prefix = ""
    if type(icon) == "string" then
        local glyph = KrynoxUI.Icons[icon] or (utf8.len(icon) == 1 and icon)
        if glyph then prefix = glyph .. "  " end
    end
    tab.button = button(self.nav, "Tab", prefix .. config.Name, #self.tabs + 1, function()
        tab:Select()
    end)
    tab.prefix = prefix
    tab.image = assetIcon(tab.button,icon,16,"Muted")
    if tab.image then tab.prefix=""; tab.image.Position=UDim2.fromOffset(10,9) end
    local inset=tab.button:FindFirstChildOfClass("UIPadding"); if inset then inset:Destroy() end
    tab.navTitle=label(tab.button,"TabTitle","",0,12,muted)
    local left=tab.image and 33 or 11
    tab.navTitle.Position=UDim2.fromOffset(left,0); tab.navTitle.Size=UDim2.new(1,-left-7,1,0)
    tab.navTitle.AutomaticSize=Enum.AutomaticSize.None; tab.navTitle.TextWrapped=false; tab.navTitle.TextTruncate=Enum.TextTruncate.AtEnd
    tab.navTitle.Font=Enum.Font.GothamMedium
    local outline=tab.button:FindFirstChild("ControlOutline"); if outline then outline:Destroy() end
    tab.button.RichText = false
    tab:UpdateLabel()
    tab.button.TextColor3, tab.button.BackgroundTransparency = muted, 1
    tab.marker = frame(tab.button, "Active", UDim2.fromOffset(3, 23), accent)
    new("UICorner", tab.marker, {CornerRadius = UDim.new(0, 2)})
    tab.activeStroke = chromeStroke(tab.button, self.theme or defaultPalette, "Accent", 1)
    paintTab(tab, false)
    sizeTab(tab, self.mobile)
    table.insert(self.tabs, tab)
    table.insert(group and group.children or self.navItems, tab)
    self:FilterTabs(self.tabFilter)
    if not self.active and tab.visible then selectTab(self, tab) end
    return tab
end

local function checkedSize(size)
    if typeof(size) == "Vector2" then
        assert(finite(size.X) and finite(size.Y) and size.X > 0 and size.Y > 0, "Expected a positive Size")
        return UDim2.fromOffset(size.X, size.Y)
    end
    assert(typeof(size) == "UDim2", "Size must be a Vector2 or UDim2")
    local sx, sy = size.X.Scale, size.Y.Scale
    local ox, oy = size.X.Offset, size.Y.Offset
    assert(finite(sx) and finite(sy) and finite(ox) and finite(oy)
        and sx >= 0 and sy >= 0 and (sx > 0 or ox > 0) and (sy > 0 or oy > 0),
        "UDim2 Size must contain finite, nonnegative dimensions")
    return size
end

local function layout(w)
    local viewport = w.surface.AbsoluteSize
    if viewport.X < 1 or viewport.Y < 1 then return end
    local maxW, maxH = math.max(1, viewport.X - 16), math.max(1, viewport.Y - 16)
    local size = w.requestedSize
    local width = math.clamp(viewport.X * size.X.Scale + size.X.Offset, math.min(300, maxW), maxW)
    local height = math.clamp(viewport.Y * size.Y.Scale + size.Y.Offset, math.min(210, maxH), maxH)
    local x = w.x or (viewport.X - width) / 2
    local y = w.y or (viewport.Y - height) / 2
    x = math.clamp(x, 0, viewport.X - width)
    y = math.clamp(y, 0, viewport.Y - height)
    w.bounds = {x = x, y = y, width = width, height = height}
    w.panel.Size = UDim2.fromOffset(width, height)
    w.panel.Position = UDim2.fromOffset(x, y)
    local mobile = width < 570 or (w.input.TouchEnabled and height < 390)
    local headerWidth=math.max(1,width-16)
    local right=8
    local actionWidth=width<380 and 24 or 30
    for _,control in ipairs({w.closeButton,w.maxButton,w.minus,w.menuButton}) do
        control.Size=UDim2.fromOffset(actionWidth,30)
        right += actionWidth
        control.Position=UDim2.new(1,-right,0,9)
        right += 5
    end
    if w.findButton then
        local available=headerWidth-right-w.titleLeft-90
        local searchWidth=available>=130 and math.min(270,available) or 30
        right += searchWidth
        w.findButton.Size=UDim2.fromOffset(searchWidth,30)
        w.findButton.Position=UDim2.new(1,-right,0,9)
        if w.searchCaption then
            w.searchCaption.Visible=searchWidth>=130
            w.searchKey.Visible=searchWidth>=200
            w.searchCaption.Size=UDim2.new(1,-(searchWidth>=200 and 84 or 34),1,0)
            w.searchIcon.Position=searchWidth>=130 and UDim2.fromOffset(9,7) or UDim2.fromOffset(7,7)
        end
        right += 7
    end
    w.titleRight=right
    local titleWidth=math.max(0,headerWidth-right-w.titleLeft)
    w.titleLabel.Position=UDim2.fromOffset(w.titleLeft,w.subtitleLabel and 1 or 0)
    w.titleLabel.Size=UDim2.fromOffset(titleWidth,w.subtitleLabel and 26 or 48)
    if w.subtitleLabel then
        w.subtitleLabel.Position=UDim2.fromOffset(w.titleLeft,27)
        w.subtitleLabel.Size=UDim2.fromOffset(titleWidth,16)
    end
    if w.statusLabel then
        local wide=width>=600
        w.footerNote.Visible=wide
        w.statusLabel.Position=UDim2.fromOffset(wide and 155 or 22,0)
        w.statusLabel.Size=UDim2.new(1,-(wide and 310 or 56),1,0)
        w.footerShortcut.Visible=wide
    end
    if w.mobile == mobile then
        for _, tab in ipairs(w.tabs) do updateTabColumns(tab) end
        return
    end
    w.mobile = mobile
    if w.navCaption then w.navCaption.Visible = not mobile end
    for _, item in ipairs(w.navTools or {}) do item.Visible=not mobile end
    w.nav.CanvasPosition = Vector2.new(0, 0)
    if mobile then
        w.nav.Size = UDim2.new(1, 0, 0, 46)
        w.nav.AutomaticCanvasSize = Enum.AutomaticSize.X
        w.nav.ScrollingDirection = Enum.ScrollingDirection.X
        w.navList.FillDirection = Enum.FillDirection.Horizontal
        w.pages.Position, w.pages.Size = UDim2.fromOffset(0, 52), UDim2.new(1, 0, 1, -52)
    else
        w.nav.Size = UDim2.new(0, 150, 1, 0)
        w.nav.AutomaticCanvasSize = Enum.AutomaticSize.Y
        w.nav.ScrollingDirection = Enum.ScrollingDirection.Y
        w.navList.FillDirection = Enum.FillDirection.Vertical
        w.pages.Position, w.pages.Size = UDim2.fromOffset(160, 0), UDim2.new(1, -160, 1, 0)
    end
    for _, tab in ipairs(w.tabs) do
        sizeTab(tab, mobile)
        updateTabColumns(tab)
    end
end

function Window:SetStatus(value)
    if self.dead then return false end
    if self.statusTimer then task.cancel(self.statusTimer); self.statusTimer=nil end
    self.statusGeneration=(self.statusGeneration or 0)+1
    if self.statusLabel then self.statusLabel.Text=tostring(value or "Ready") end
    return self.statusLabel ~= nil
end

function Window:GetStatus()
    return not self.dead and self.statusLabel and self.statusLabel.Text or nil
end

function Tab:SetColumns(columns, ratio)
    assert(not self.dead and not self.window.dead, "Tab is destroyed")
    assert(columns==1 or columns==2,"Columns must be 1 or 2")
    if ratio~=nil then assert(finite(ratio) and ratio>=.4 and ratio<=.6,"ColumnRatio must be 0.4–0.6"); self.columnRatio=ratio end
    self.columns=columns
    if self.columnHosts then
        for i, host in ipairs(self.columnHosts) do host.Size=UDim2.new(i==1 and self.columnRatio or 1-self.columnRatio,-4,0,0) end
        updateTabColumns(self)
    end
    return self
end

function Tab:SetDescription(value)
    assert(not self.dead and not self.window.dead,"Tab is destroyed")
    self.description=tostring(value or "")
    if self.pageDescription then self.pageDescription.Text=self.description; self.pageDescription.Visible=self.description~="" end
    self.window:FilterTabs(self.window.tabFilter)
    if self.window.refreshSearch then self.window.refreshSearch() end
end

function Section:SetColumn(column)
    assert(not self.dead and not self.window.dead and (column==1 or column==2),"Expected live section and column 1 or 2")
    self.column=column
    if self.container and self.tab.columnWide and self.tab.columnHosts then self.container.Parent=self.tab.columnHosts[column] end
    return self
end

function Window:GetControl(flag)
    return self.flags[flag]
end

function Window:SetSize(size)
    if self.dead then return end
    self.requestedSize = checkedSize(size)
    layout(self)
end

function Window:Center()
    if self.dead then return end
    self.x, self.y = nil, nil
    layout(self)
end

-- ===== SOURCE UNIT: 03_window_runtime.lua =====
local function manipulateWindow(w, input, resize)
    w:Focus()
    local bounds = w.bounds
    if w.maximized or not bounds or not isPointer(input) then return end
    local fromX, fromY = input.Position.X, input.Position.Y
    trackPointer(w, input, function(x, y)
        local dx, dy = x - fromX, y - fromY
        if resize then
            w.x, w.y = bounds.x, bounds.y
            local viewport = w.surface.AbsoluteSize
            w.requestedSize = UDim2.fromOffset(
                math.min(bounds.width + dx, viewport.X - bounds.x),
                math.min(bounds.height + dy, viewport.Y - bounds.y))
        else
            w.x, w.y = bounds.x + dx, bounds.y + dy
        end
        layout(w)
    end)
end

local function closeDialog(w)
    if not w.dialog then return end
    w.dialog:Destroy()
    w.dialog = nil
    w.workspace.Visible = true
    setFloatingPopoutsVisible(w, w.panel.Visible and not w.searchView)
    local focus = w.priorFocus
    w.priorFocus = nil
    if focus and focus.Parent and w.panel.Visible then w.gui.SelectedObject = focus end
end

function Window:Dialog(config)
    assert(not self.dead and type(config) == "table", "Expected a dialog configuration")
    local actions = config.Buttons or {}
    assert(type(actions) == "table", "Expected dialog Buttons")
    for _, item in ipairs(actions) do
        assert(type(item) == "table" and type(item.Title) == "string"
            and (item.Callback == nil or type(item.Callback) == "function"), "Invalid dialog button")
    end
    self:Restore()
    self:CloseSearch()
    if self.commandPaletteView then self:CloseCommandPalette() end
    closeDialog(self)
    closeDropdown(self)
    closeWindowOverlays(self)
    setFloatingPopoutsVisible(self, false)
    stopCapture(self)
    self.drag = nil
    local focused = self.gui.SelectedObject
    if focused and focused:IsDescendantOf(self.panel) then self.priorFocus = focused end
    local box = self.input:GetFocusedTextBox()
    if box and box:IsDescendantOf(self.panel) then box:ReleaseFocus(false) end
    self.workspace.Visible = false
    local dialog = scroll(self.panel, "Dialog")
    dialog.Position=UDim2.fromOffset(8,8); dialog.Size=UDim2.new(1,-16,1,-16)
    self.dialog = dialog
    pad(dialog, 18, 16)
    list(dialog, 10)
    local heading = label(dialog, "Title", tostring(config.Title or "Konfirmasi"), 1, 19)
    heading.Font = Enum.Font.GothamBold
    label(dialog, "Content", tostring(config.Content or ""), 2, 15, muted)
    if #actions == 0 then actions = {{Title = "Tutup"}} end
    for i, item in ipairs(actions) do
        local b = button(dialog, "Choice", item.Title, i + 2, function()
            if self.dialog ~= dialog then return end
            closeDialog(self)
            invoke(item.Callback)
        end)
        if i == 1 then self.gui.SelectedObject = b end
    end
end

function Window:Minimize()
    if self.dead or not self.panel.Visible then return end
    self:CancelClose()
    self:CloseSearch()
    if self.commandPaletteView then self:CloseCommandPalette() end
    closeDropdown(self)
    closeWindowOverlays(self)
    setFloatingPopoutsVisible(self, false)
    stopCapture(self)
    self.drag = nil
    local released = false
    for _, bind in ipairs(self.binds) do
        if bind.mode == "Hold" and bind.active then
            bind.active = false
            invoke(bind.onReleased, bind.value, false)
            invoke(bind.activationCallback, false, bind.value)
            released = true
        end
    end
    if released and refreshKeybindLists then refreshKeybindLists(self) end
    local focused = self.input:GetFocusedTextBox()
    if focused and focused:IsDescendantOf(self.panel) then focused:ReleaseFocus(false) end
    local selected = self.gui.SelectedObject
    if self.blur then self.blur.Enabled = false end
    self.panel.Visible, self.reopen.Visible = false, true
    if selected and selected:IsDescendantOf(self.panel) then self.gui.SelectedObject = self.reopen end
end

function Window:Restore()
    if self.dead then return end
    if self.restoreInput then self.restoreInput.cancel() end
    self:CancelClose()
    if self.blur then self.blur.Enabled = true end
    self.panel.Visible, self.reopen.Visible = true, false
    setFloatingPopoutsVisible(self, not self.dialog and not self.searchView)
    refreshRainbowScheduler()
    animateScale(self.panel, 0.985)
    if self.gui.SelectedObject == self.reopen then
        self.gui.SelectedObject = self.dialog and self.dialog:FindFirstChild("Choice") or self.minus
    end
end

local function visibleUnder(object, root)
    while object and object ~= root do
        if not object.Visible then return false end
        object = object.Parent
    end
    return object == root
end

local function focusNext(w, backward)
    local root = w.dialog or w.commandPaletteView or w.searchView or w.workspace
    local choices = {}
    for _, child in ipairs(root:GetDescendants()) do
        if child:IsA("GuiObject") and child.Selectable and visibleUnder(child, root) then
            table.insert(choices, child)
        end
    end
    if #choices == 0 then return end
    table.sort(choices, function(a, b)
        local ap, bp = a.AbsolutePosition, b.AbsolutePosition
        if ap.Y ~= bp.Y then return ap.Y < bp.Y end
        if ap.X ~= bp.X then return ap.X < bp.X end
        return a.LayoutOrder < b.LayoutOrder
    end)
    local i = table.find(choices, w.gui.SelectedObject)
    local nextIndex = i and ((i - 1 + (backward and -1 or 1)) % #choices + 1)
        or (backward and #choices or 1)
    w.gui.SelectedObject = choices[nextIndex]
end

local function keyInput(w, input, used)
    if w.dead or windows[#windows] ~= w or w.gui.MenuIsOpen then return end
    local key = inputKey(input)
    if not key then return end
    if w.commandPaletteView then
        if key == Enum.KeyCode.Escape then w:CloseCommandPalette(); return end
        if key == Enum.KeyCode.Down then w:MoveCommandSelection(1); return end
        if key == Enum.KeyCode.Up then w:MoveCommandSelection(-1); return end
        if key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
            w:ExecuteSelectedCommand()
            return
        end
    end
    if w.searchView and key == Enum.KeyCode.Escape then w:CloseSearch() return end
    if w.input:GetFocusedTextBox() then return end
    if w.capture then
        local capture = w.capture
        stopCapture(w)
        if key ~= Enum.KeyCode.Escape and key ~= w.minKey then
            local ok, message = capture.handle:SetValue(key)
            if ok == false then w:Notify({Type = "Warning", Title = "Keybind", Content = message}) end
        end
        return
    end
    if used then return end
    local modifierDown = w.input:IsKeyDown(Enum.KeyCode.LeftControl) or w.input:IsKeyDown(Enum.KeyCode.RightControl)
    local listToggled = false
    if not modifierDown then
        for _, listHandle in ipairs(w.keybindLists or {}) do
            if not listHandle.destroyed and listHandle.key == key then
                listHandle:Toggle()
                listToggled = true
            end
        end
    end
    if key == w.minKey then
        if w.panel.Visible then w:Minimize() else w:Restore() end
        return
    end
    if listToggled then return end
    if not w.panel.Visible then return end
    if w.dialog then
        if key == Enum.KeyCode.Escape then closeDialog(w) end
        return
    end
    if w.searchView then return end
    local controlDown = w.input:IsKeyDown(Enum.KeyCode.LeftControl) or w.input:IsKeyDown(Enum.KeyCode.RightControl)
    local shiftDown = w.input:IsKeyDown(Enum.KeyCode.LeftShift) or w.input:IsKeyDown(Enum.KeyCode.RightShift)
    if key == Enum.KeyCode.P and controlDown and shiftDown then
        w:OpenCommandPalette()
        return
    end
    if key == Enum.KeyCode.K and controlDown and w.findButton then
        w:OpenSearch()
        return
    end
    if w.commandPaletteView then return end
    if key == Enum.KeyCode.Escape and w.contextMenu then w.contextMenu:Close() return end
    if key == Enum.KeyCode.Escape and w.dropdown then closeDropdown(w) return end
    if w.grip and w.gui.SelectedObject == w.grip and w.bounds then
        local dx, dy = 0, 0
        if key == Enum.KeyCode.Left then dx = -16 elseif key == Enum.KeyCode.Right then dx = 16 end
        if key == Enum.KeyCode.Up then dy = -16 elseif key == Enum.KeyCode.Down then dy = 16 end
        if dx ~= 0 or dy ~= 0 then
            local bounds = w.bounds
            w.x, w.y = bounds.x, bounds.y
            w:SetSize(Vector2.new(math.max(1, bounds.width + dx), math.max(1, bounds.height + dy)))
            return
        end
    end
    if key == Enum.KeyCode.Left or key == Enum.KeyCode.Right then
        local selected = w.gui.SelectedObject
        for _, c in ipairs(w.sliders) do
            if selected and c.sliderButton == selected and not c.disabled and c.visible ~= false and not sectionIsDisabled(c.section) then
                local index = math.floor((c.value - c.min) / c.step + 0.5)
                local delta = key == Enum.KeyCode.Right and 1 or -1
                setValue(c, c.min + (index + delta) * c.step)
                return
            elseif selected and c.rangeButton == selected and not c.disabled and c.visible ~= false and not sectionIsDisabled(c.section) then
                local delta = key == Enum.KeyCode.Right and c.step or -c.step
                local values = {c.value[1], c.value[2]}
                if c.activeRangeThumb == "high" then
                    values[2] = math.clamp(values[2] + delta, values[1], c.max)
                else
                    values[1] = math.clamp(values[1] + delta, c.min, values[2])
                end
                setValue(c, values)
                return
            end
        end
    end
    local changed = false
    for _, bind in ipairs(table.clone(w.binds)) do
        if usableBinding(bind) and bind.value == key then
            local mode = bind.mode or "Press"
            if mode == "Hold" then
                if not bind.active then
                    bind.active = true
                    invoke(bind.onPressed, key, true)
                    invoke(bind.activationCallback, true, key)
                    changed = true
                end
            elseif mode == "Toggle" then
                bind.toggled = not bind.toggled
                bind.active = bind.toggled
                invoke(bind.onPressed, key, bind.active)
                invoke(bind.activationCallback, bind.active, key)
                changed = true
            elseif mode == "Always" then
                bind.active = true
                invoke(bind.onPressed, key, true)
                invoke(bind.activationCallback, true, key)
                changed = true
            else
                bind.pressToken = (bind.pressToken or 0) + 1
                local token = bind.pressToken
                bind.active = true
                invoke(bind.onPressed, key)
                invoke(bind.activationCallback, key)
                changed = true
                if bind.pressTask then task.cancel(bind.pressTask) end
                if w.dead or bind.destroyed then break end
                bind.pressTask = task.delay(0.22, function()
                    bind.pressTask = nil
                    if not w.dead and not bind.destroyed and bind.mode == "Press" and bind.pressToken == token then
                        bind.active = false
                        if refreshKeybindLists then refreshKeybindLists(w) end
                    end
                end)
            end
        end
        if w.dead then break end
    end
    if changed and refreshKeybindLists then refreshKeybindLists(w) end
end

local function keyRelease(w, input)
    if w.dead then return end
    local key = inputKey(input)
    if not key then return end
    local changed = false
    for _, bind in ipairs(table.clone(w.binds)) do
        if not bind.destroyed and bind.value == key and bind.mode == "Hold" and bind.active then
            bind.active = false
            invoke(bind.onReleased, key, false)
            invoke(bind.activationCallback, false, key)
            changed = true
        end
        if w.dead then break end
    end
    if changed and refreshKeybindLists then refreshKeybindLists(w) end
end

local function own(w, signal, fn)
    table.insert(w.connections, signal:Connect(fn))
end

local function installInput(w)
    own(w, w.input.InputBegan, function(input, used) keyInput(w, input, used) end)
    own(w, w.input.InputChanged, function(input)
        if w.restoreInput and w.restoreInput.changed(input) then return end
        local drag = w.drag
        if not drag then return end
        if input == drag.input or (drag.input.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement) then
            drag.update(input.Position.X, input.Position.Y)
        end
    end)
    own(w, w.input.InputEnded, function(input)
        keyRelease(w, input)
        if w.dead then return end
        if w.restoreInput and w.restoreInput.ended(input) then return end
        local drag = w.drag
        if drag and (input == drag.input or (input.UserInputType == Enum.UserInputType.MouseButton1
            and drag.input.UserInputType == Enum.UserInputType.MouseButton1)) then w.drag = nil end
    end)
    own(w, w.input.WindowFocusReleased, function()
        if w.restoreInput then w.restoreInput.cancel() end
        w.drag = nil
        stopCapture(w)
        local changed = false
        for _, bind in ipairs(table.clone(w.binds)) do
            if bind.mode == "Hold" and bind.active then
                bind.active = false
                invoke(bind.onReleased, bind.value, false)
                invoke(bind.activationCallback, false, bind.value)
                changed = true
            end
        end
        if changed and refreshKeybindLists then refreshKeybindLists(w) end
    end)

    -- Sink the matching release as well, so default navigation cannot activate the same button twice.
    local claimed = {}
    w.context:BindActionAtPriority(w.actionName, function(_, state, input)
        local key = input.KeyCode
        local pass, sink = Enum.ContextActionResult.Pass, Enum.ContextActionResult.Sink
        if state ~= Enum.UserInputState.Begin then
            if not claimed[key] then return pass end
            if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
                claimed[key] = nil
            end
            return sink
        end
        if w.dead or windows[#windows] ~= w or w.gui.MenuIsOpen or w.capture
            or w.input:GetFocusedTextBox() then return pass end
        if key == Enum.KeyCode.Tab then
            if not w.panel.Visible then return pass end
            claimed[key] = true
            local back = w.input:IsKeyDown(Enum.KeyCode.LeftShift) or w.input:IsKeyDown(Enum.KeyCode.RightShift)
            focusNext(w, back)
            return sink
        end
        local selected = w.gui.SelectedObject
        local root = w.panel.Visible and (w.dialog or w.commandPaletteView or w.searchView or w.workspace) or w.reopen
        if not selected or (selected ~= root and not selected:IsDescendantOf(root))
            or not visibleUnder(selected, root) then return pass end
        if selected:IsA("TextBox") then
            if not selected.Active or not selected.Selectable or selected.TextEditable == false then return pass end
            claimed[key] = true
            selected:CaptureFocus()
            return sink
        end
        if not selected.Active or not selected.Selectable then return pass end
        local action = buttonActions[selected]
        if action then
            claimed[key] = true
            action()
            return sink
        end
        return pass
    end, false, Enum.ContextActionPriority.High.Value + 1, Enum.KeyCode.Tab, Enum.KeyCode.Return,
        Enum.KeyCode.KeypadEnter, Enum.KeyCode.Space)
end

local function dispose(w, external)
    if w.dead then return end
    w.dead = true
    for _, listener in ipairs(table.clone(w.destroyListeners or {})) do
        if listener.Connected then
            local callback = listener.fn
            listener:Disconnect()
            invoke(callback, w)
        end
    end
    if w.registry and w.registryId and w.registry[w.registryId] == w then
        w.registry[w.registryId] = nil
    end
    for _, listHandle in ipairs(arrayCopy(w.keybindLists or {})) do
        if listHandle and listHandle.Destroy then pcall(listHandle.Destroy, listHandle) end
    end
    if w.keybindLists then table.clear(w.keybindLists) end
    closeWindowOverlays(w)
    if w.commandPaletteView then pcall(function() w:CloseCommandPalette() end) end
    setFloatingPopoutsVisible(w, false)
    if w.contextMenu then pcall(function() w.contextMenu:Close() end) end
    local editing = w.input:GetFocusedTextBox()
    if editing and editing:IsDescendantOf(w.screen) then editing:ReleaseFocus(false) end
    local index = table.find(windows, w)
    if index then table.remove(windows, index) end
    w.context:UnbindAction(w.actionName)
    for _, link in ipairs(w.connections) do link:Disconnect() end
    table.clear(w.connections)
    local selected = w.gui.SelectedObject
    if selected and selected:IsDescendantOf(w.screen) then w.gui.SelectedObject = nil end
    if w.revealTask then task.cancel(w.revealTask) end
    if w.statusTimer then task.cancel(w.statusTimer); w.statusTimer=nil end
    w.revealTask, w.refreshSearch, w.searchView, w.searchInput, w.findButton = nil, nil, nil, nil, nil
    w.commandPaletteView, w.commandPaletteInput, w.commandPaletteRows = nil, nil, nil
    destroyNotices(w)
    if w.blur then w.blur:Destroy(); w.blur = nil end
    table.clear(w.navItems)
    table.clear(w.headerActions)
    w.onTabSelected = nil
    if w.watermark and w.watermark.Destroy then w.watermark:Destroy() end
    if w.backgroundHandle and w.backgroundHandle.Destroy then w.backgroundHandle:Destroy() end

    for _, tab in ipairs(table.clone(w.tabs)) do
        for _, section in ipairs(table.clone(tab.sections)) do
            for _, record in ipairs(table.clone(section.controls)) do record.handle:Destroy() end
            section.dead = true
        end
        tab.dead = true
        tab.page, tab.button, tab.marker, tab.onSelected = nil, nil, nil, nil
        table.clear(tab.sections)
    end
    table.clear(w.tabs)
    table.clear(w.flags)
    table.clear(w.overlays or {})
    table.clear(w.floatingPopouts or {})
    table.clear(w.binds)
    table.clear(w.sliders)
    table.clear(w.keybindLists or {})
    for _, command in pairs(w.commands or {}) do
        if command.Handle then command.Handle.destroyed = true end
        command.Callback = nil
    end
    table.clear(w.commands or {})
    table.clear(w.commandOrder or {})
    table.clear(w.commandRecent or {})
    if not external then w.screen:Destroy() end
    w.titleLabel, w.subtitleLabel, w.menuButton = nil, nil, nil
    w.screen, w.surface, w.panel, w.workspace, w.nav, w.pages = nil, nil, nil, nil, nil, nil
    w.active, w.dropdown, w.capture, w.drag, w.dialog, w.priorFocus = nil, nil, nil, nil, nil, nil
    if w.reopen then buttonActions[w.reopen] = nil end
    w.restoreInput = nil
    w.brandImage, w.brandMarks = nil, nil
    w.navList, w.reopen, w.minus, w.grip = nil, nil, nil, nil
    w.navCaption, w.emptyState, w.maxButton, w.closeButton = nil, nil, nil, nil
    table.clear(w.destroyListeners or {})
end

function Window:Destroy() dispose(self, false) end

function Window:OnDestroy(callback)
    assert(not self.dead and type(callback) == "function", "OnDestroy requires a live window and callback")
    self.destroyListeners = self.destroyListeners or {}
    local listeners = self.destroyListeners
    local connection = {Connected = true, fn = callback}
    function connection:Disconnect()
        if not self.Connected then return end
        self.Connected, self.fn = false, nil
        removeItem(listeners, self)
    end
    table.insert(listeners, connection)
    return connection
end
Window.OnUnloaded = Window.OnDestroy

-- Branding defaults to the official logo; UseBrandLogo=false disables the automatic request.
KrynoxUI.Brand = {
    Name = "Krynox UI",
    LogoURL = "https://raw.githubusercontent.com/JooNeedToLearn/KrynoxHub-PNG/refs/heads/main/Logo%20Krynox.png",
}
function KrynoxUI:ResolveBrandLogo()
    if self._brandAsset then return self._brandAsset end
    local loader = runtimeFunction("getcustomasset") or runtimeFunction("getsynasset")
    local writer = runtimeFunction("writefile")
    if not loader or not writer then return nil, "Custom image loading is unavailable" end
    local ok, result = pcall(function()
        local bytes = game:HttpGet(self.Brand.LogoURL)
        assert(type(bytes) == "string" and #bytes >= 24 and #bytes <= 4 * 1024 * 1024,
            "Invalid logo size")
        assert(bytes:sub(1, 8) == string.char(137,80,78,71,13,10,26,10)
            and bytes:sub(13,16) == "IHDR", "Logo is not a PNG")
        local path = "KrynoxUI_Brand_Logo.png"
        writer(path, bytes)
        local asset = loader(path)
        assert(type(asset) == "string" and asset ~= "", "No custom asset URI returned")
        return asset
    end)
    if not ok then return nil, tostring(result) end
    self._brandAsset = result
    return result
end

function Window:SetLogo(asset)
    if self.dead or not self.brandImage then return false, "Window is destroyed" end
    if asset ~= nil then
        assert(type(asset) == "string" and asset ~= "", "Logo must be a Roblox image URI or nil")
        assert(not asset:match("^https?://"), "Use a Roblox image URI, not a web URL")
    end
    self.logoGeneration = (self.logoGeneration or 0) + 1
    self.logoAsset = asset
    self.brandImage.Image = asset or ""
    self.brandImage.Visible = asset ~= nil
    local loaded = asset ~= nil and self.brandImage.IsLoaded == true
    for _, mark in ipairs(self.brandMarks) do mark.Visible = not loaded end
    return true
end
function Window:GetLogo()
    return self.logoAsset
end

function KrynoxUI:Window(config)
    config = config or {}
    assert(type(config) == "table", "Expected window configuration")
    local policy = config.ConflictPolicy or "Allow"
    assert(policy == "Allow" or policy == "Reject", "ConflictPolicy expects Allow or Reject")
    if config.Id then assert(type(config.Id) == "string" and config.Id ~= "", "Id requires a nonempty string") end
    local parent, screen, runtimeReport = resolveGuiParent(config)
    local registry = config.Id and sharedWindowRegistry() or nil
    if config.Id and registry then
        local previous = registry[config.Id]
        if previous and previous.Destroy then pcall(previous.Destroy, previous) end
    end
    if config.Id then
        for _, window in ipairs(table.clone(windows)) do
            if window.screen and window.screen.Parent == parent
                and window.screen:GetAttribute("KrynoxWindowId") == config.Id then window:Destroy() end
        end
        for _, prior in ipairs(parent:GetChildren()) do
            if prior ~= screen and prior:IsA("ScreenGui")
                and prior:GetAttribute("KrynoxWindowId") == config.Id then prior:Destroy() end
        end
    end
    local w = setmetatable({
        navItems = {}, headerActions = {}, onTabSelected = config.OnTabSelected, conflictPolicy = policy,
        parent = parent, runtimeReport = runtimeReport, registry = registry, registryId = config.Id,
        tabs = {}, binds = {}, keybindLists = {}, sliders = {}, flags = {}, connections = {},
        overlays = setmetatable({}, {__mode = "k"}),
        floatingPopouts = setmetatable({}, {__mode = "k"}),
        requestedSize = checkedSize(config.Size or UDim2.fromOffset(800, 490)),
        minKey = keyCode(config.MinimizeKey or "RightShift"),
        gui = game:GetService("GuiService"), input = game:GetService("UserInputService"),
        context = game:GetService("ContextActionService"),
        actionName = "KrynoxNavigation_" .. game:GetService("HttpService"):GenerateGUID(false),
    }, Window)

    w.screen = screen
    w.screen.Name = "KrynoxUI"
    w.screen.ResetOnSpawn = false
    w.screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenOwners[w.screen] = w
    if config.Id then w.screen:SetAttribute("KrynoxWindowId", config.Id) end
    w.surface = frame(w.screen, "Surface", full)
    w.panel = frame(w.surface, "Panel", UDim2.fromOffset(640, 420), bg)
    w.panel.ClipsDescendants = true
    new("UICorner", w.panel, {CornerRadius = UDim.new(0, 16)})
    chromeStroke(w.panel, defaultPalette, "Border", .08, 1)
    w.workspace = frame(w.panel, "Workspace", full)
    local header = frame(w.workspace,"Header",UDim2.new(1,-16,0,48),rail)
    header.Position=UDim2.fromOffset(8,8)
    new("UICorner",header,{CornerRadius=UDim.new(0,10)})
    local brand=frame(header,"BrandMark",UDim2.fromOffset(34,34),defaultPalette.Selected)
    brand.Position=UDim2.fromOffset(8,7)
    new("UICorner",brand,{CornerRadius=UDim.new(0,9)})
    chromeStroke(brand,defaultPalette,"AccentPressed",.25)
    w.brandMarks = {}
    for _,spec in ipairs({{9,8,4,18,0},{18,6,4,14,43},{18,16,4,14,-43}}) do
        local bar=frame(brand,"Mark",UDim2.fromOffset(spec[3],spec[4]),accent)
        bar.Position=UDim2.fromOffset(spec[1],spec[2]); bar.Rotation=spec[5]
        new("UICorner",bar,{CornerRadius=UDim.new(0,2)})
        table.insert(w.brandMarks,bar)
    end
    w.brandImage = new("ImageLabel", brand, {Name="OfficialLogo", Image="", Visible=false,
        BackgroundTransparency=1, Position=UDim2.fromOffset(3,3), Size=UDim2.fromOffset(28,28),
        ScaleType=Enum.ScaleType.Fit, ZIndex=2})
    own(w,w.brandImage:GetPropertyChangedSignal("IsLoaded"),function()
        if w.dead then return end
        local loaded=w.logoAsset~=nil and w.brandImage.IsLoaded==true
        for _,mark in ipairs(w.brandMarks) do mark.Visible=not loaded end
    end)
    if config.Logo then
        local asset=tostring(config.Logo)
        if asset:match("^%d+$") then asset="rbxassetid://"..asset end
        if not asset:match("^https?://") and asset~="" then w:SetLogo(asset) end
    end
    local title = label(header, "Title", tostring(config.Title or "KRYNOX UI"), 0, 18)
    title.AutomaticSize, title.TextWrapped = Enum.AutomaticSize.None, false
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.Size, title.Position = UDim2.new(1, -72, 1, 0), UDim2.fromOffset(14, 0)
    title.Font = Enum.Font.GothamBold
    w.titleLabel = title
    local titleRight = config.Searchable == false and 152 or 280
    w.titleLeft = 52
    w.titleRight = titleRight
    if type(config.Subtitle) == "string" and config.Subtitle ~= "" then
        title.Position = UDim2.fromOffset(14, 1)
        title.Size = UDim2.new(1, -titleRight, 0, 27)
        title.TextSize = 17
        title.TextYAlignment = Enum.TextYAlignment.Bottom
        w.subtitleLabel = label(header, "Subtitle", config.Subtitle, 0, 11, muted)
        w.subtitleLabel.Position = UDim2.fromOffset(14, 27)
        w.subtitleLabel.Size = UDim2.new(1, -titleRight, 0, 17)
        w.subtitleLabel.AutomaticSize = Enum.AutomaticSize.None
        w.subtitleLabel.TextWrapped=false; w.subtitleLabel.TextTruncate=Enum.TextTruncate.AtEnd
        w.subtitleLabel.TextYAlignment = Enum.TextYAlignment.Top
    end
    title.Size = UDim2.new(1, -titleRight, 0, w.subtitleLabel and 27 or 48)
    if not w.subtitleLabel then title.Position = UDim2.fromOffset(14, 0) end
    title.Position = UDim2.fromOffset(w.titleLeft, w.subtitleLabel and 1 or 0)
    title.Size = UDim2.new(1, -titleRight - w.titleLeft, 0, w.subtitleLabel and 27 or 48)
    if w.subtitleLabel then
        w.subtitleLabel.Position = UDim2.fromOffset(w.titleLeft, 27)
        w.subtitleLabel.Size = UDim2.new(1, -titleRight - w.titleLeft, 0, 17)
    end
    if config.Draggable ~= false then
        title.Active = true
        title.InputBegan:Connect(function(input) manipulateWindow(w, input, false) end)
        brand.Active=true; brand.InputBegan:Connect(function(input) manipulateWindow(w,input,false) end)
    end
    if config.Searchable ~= false then
        w.findButton=fixedButton(header,"SearchControls","",function() w:OpenSearch() end)
        w.searchIcon=assetIcon(w.findButton,"search",16,"Muted")
        w.searchCaption=label(w.findButton,"SearchCaption","Search controls...",0,12,muted)
        w.searchCaption.AutomaticSize=Enum.AutomaticSize.None; w.searchCaption.TextWrapped=false; w.searchCaption.TextTruncate=Enum.TextTruncate.AtEnd
        w.searchCaption.Position=UDim2.fromOffset(32,0)
        w.searchKey=frame(w.findButton,"Shortcut",UDim2.fromOffset(42,18),rail)
        w.searchKey.Position=UDim2.new(1,-48,.5,-9)
        new("UICorner",w.searchKey,{CornerRadius=UDim.new(0,4)})
        local hint=label(w.searchKey,"Key","Ctrl K",0,10,muted); hint.Size=full; hint.AutomaticSize=Enum.AutomaticSize.None; hint.TextXAlignment=Enum.TextXAlignment.Center
    end
    w.minus = fixedButton(header,"Minimize","",function() w:Minimize() end)
    w.menuButton = fixedButton(header,"WindowActions","⋯",function() w:OpenWindowMenu() end); w.menuButton.TextSize=17
    w.maxButton = fixedButton(header,"Maximize","",function() if w.maximized then w:Unmaximize() else w:Maximize() end end)
    w.closeButton = fixedButton(header,"Close","",function() w:Close() end)
    for _,spec in ipairs({{w.minus,"minus"},{w.maxButton,"maximize"},{w.closeButton,"close"}}) do
        local img=assetIcon(spec[1],spec[2],16,"Text"); img.AnchorPoint=Vector2.new(.5,.5); img.Position=UDim2.fromScale(.5,.5)
        if spec[1]==w.maxButton then w.maxIcon=img end
    end
    for _, action in ipairs(config.HeaderActions or {}) do w:AddHeaderAction(action) end
    local footerHeight=0
    local gripParent=header
    if config.Footer ~= false and config.Footer ~= "" then
        footerHeight=20
        gripParent=frame(w.workspace,"Footer",UDim2.new(1,-16,0,20),rail)
        gripParent.Position=UDim2.new(0,8,1,-28)
        new("UICorner",gripParent,{CornerRadius=UDim.new(0,6)})
        local dot=frame(gripParent,"StatusDot",UDim2.fromOffset(6,6),accent); dot.Position=UDim2.fromOffset(9,7); new("UICorner",dot,{CornerRadius=UDim.new(1,0)})
        local note=label(gripParent,"FooterText",tostring(config.Footer or "Krynox UI"),0,10,muted)
        note.AutomaticSize=Enum.AutomaticSize.None; note.TextWrapped=false; note.TextTruncate=Enum.TextTruncate.AtEnd
        note.Position=UDim2.fromOffset(22,0); note.Size=UDim2.fromOffset(125,20); w.footerNote=note
        w.statusLabel=label(gripParent,"Status","Ready",0,11,muted); w.statusLabel.AutomaticSize=Enum.AutomaticSize.None; w.statusLabel.TextWrapped=false; w.statusLabel.TextTruncate=Enum.TextTruncate.AtEnd
        w.footerShortcut=label(gripParent,"Shortcut",(w.minKey and w.minKey.Name or "Unbound").." / Toggle",0,10,muted); w.footerShortcut.AutomaticSize=Enum.AutomaticSize.None; w.footerShortcut.TextWrapped=false; w.footerShortcut.TextXAlignment=Enum.TextXAlignment.Right
        w.footerShortcut.Position=UDim2.new(1,-148,0,0); w.footerShortcut.Size=UDim2.fromOffset(120,20)
    end
    if config.Resizable ~= false then
        w.grip = fixedButton(gripParent, "Resize", "◢", nil)
        local gripOutline=w.grip:FindFirstChild("ControlOutline"); if gripOutline then gripOutline:Destroy() end
        w.grip.Size = UDim2.fromOffset(44, 44)
        w.grip.TextXAlignment = Enum.TextXAlignment.Center
        w.grip.BackgroundTransparency = 1
        if footerHeight == 0 then
            w.grip.Parent = w.panel
            w.grip.Size, w.grip.AnchorPoint = UDim2.fromOffset(28, 28), Vector2.new(1, 1)
            w.grip.Position, w.grip.ZIndex = UDim2.fromScale(1, 1), 3
            w.grip.AutomaticSize = Enum.AutomaticSize.None
        else
            w.grip.Position = UDim2.new(1, -24, 0, 0)
            w.grip.Size = UDim2.fromOffset(24, 20)
            w.grip.AutomaticSize = Enum.AutomaticSize.None
        end
        w.grip.InputBegan:Connect(function(input) manipulateWindow(w, input, true) end)
    end
    local body = frame(w.workspace, "Body", UDim2.new(1, -16, 1, -80 - footerHeight))
    body.Position = UDim2.fromOffset(8, 64)
    body.ClipsDescendants=true
    w.nav = scroll(body, "Tabs")
    w.nav.BackgroundColor3, w.nav.BackgroundTransparency = rail, 0
    new("UICorner",w.nav,{CornerRadius=UDim.new(0,10)})
    pad(w.nav, 8, 7)
    w.navList = list(w.nav, 4)
    w.navCaption = label(w.nav, "NavCaption", "WORKSPACE", -100, 10, muted)
    w.navCaption.Font = Enum.Font.GothamBold
    w.navCaption.Size = UDim2.new(1, 0, 0, 24)
    w.navCaption.AutomaticSize = Enum.AutomaticSize.None
    w.navTools={}
    if config.QuickTools ~= false then
        local tools=label(w.nav,"ToolsCaption","TOOLS",100001,10,muted)
        tools.Size=UDim2.new(1,0,0,24); tools.AutomaticSize=Enum.AutomaticSize.None; tools.Font=Enum.Font.GothamBold
        table.insert(w.navTools,tools)
        local function quick(title, key, callback, order)
            local item=fixedButton(w.nav,"QuickTool","",callback)
            item.Size=UDim2.new(1,-3,0,30); item.LayoutOrder=order
            local glyph=assetIcon(item,key,15,"Muted"); glyph.Position=UDim2.fromOffset(10,7)
            local caption=label(item,"Caption",title,0,11,ink)
            caption.Position=UDim2.fromOffset(32,0); caption.Size=UDim2.new(1,-38,1,0); caption.AutomaticSize=Enum.AutomaticSize.None
            caption.TextWrapped=false; caption.TextTruncate=Enum.TextTruncate.AtEnd
            table.insert(w.navTools,item)
        end
        if w.findButton then quick("Find controls","search",function() w:OpenSearch() end,100002) end
        quick("Commands","command",function() w:OpenCommandPalette() end,100003)
    end
    w.pages = frame(body, "Pages", full)
    w.pages.ClipsDescendants=true
    w.emptyState = frame(w.pages, "EmptyWorkspace", UDim2.new(1, -28, 0, 126), rail)
    w.emptyState.Position = UDim2.fromOffset(14, 14)
    new("UICorner", w.emptyState, {CornerRadius = UDim.new(0, 8)})
    chromeStroke(w.emptyState, defaultPalette, "Border", 0.15)
    pad(w.emptyState, 16, 12)
    list(w.emptyState, 8)
    local emptyTitle = label(w.emptyState, "Title", "Workspace ready", 1, 19, ink)
    emptyTitle.Font = Enum.Font.GothamBold
    label(w.emptyState, "Help", "No visible tabs. Add a tab with Window:AddTab({Name = ...}). If a script stopped here, inspect its console error.", 2, 13, muted)
    -- Krynox RC5: floating launcher routed through the existing window input lifecycle.
    do
        local b = fixedButton(w.surface, "Restore", "K", nil)
        w.reopen = b
        chromeStroke(b, defaultPalette, "Accent", 0.2)
        local requested = config.RestoreButtonSize
        local buttonSize = type(requested) == "number" and requested == requested
            and math.floor(math.clamp(requested, 40, 80) + 0.5) or 54
        b.Size = UDim2.fromOffset(buttonSize, buttonSize)
        b.Position = UDim2.new(0, 8, 0.5, -buttonSize / 2)
        b.AnchorPoint = Vector2.new(0, 0)
        b.TextSize = 24
        b.Active, b.Selectable, b.Visible = true, true, false
        local corner = b:FindFirstChildOfClass("UICorner")
        if corner then corner.CornerRadius = UDim.new(0, 14) end
        local image = new("ImageLabel", b, {
            Name = "RestoreLogo", Image = "", BackgroundTransparency = 1,
            Position = UDim2.new(0.1, 0, 0.1, 0), Size = UDim2.fromScale(0.8, 0.8),
            ScaleType = Enum.ScaleType.Fit, Active = false, Selectable = false,
            ZIndex = b.ZIndex + 1, Visible = false,
        })
        local inputService = w.input
        local mouse = Enum.UserInputType.MouseButton1
        local touch = Enum.UserInputType.Touch
        local movement = Enum.UserInputType.MouseMovement
        local gesture, desiredPosition, position = nil, nil, nil
        local threshold = 7
        local draggable = config.RestoreDraggable ~= false

        local function live()
            return not w.dead and w.surface ~= nil and w.panel ~= nil and b.Parent ~= nil
        end
        local function paintLogo()
            if not live() then return end
            local loaded = image.Image ~= "" and image.IsLoaded == true
            image.Visible = loaded
            b.Text = loaded and "" or "K"
        end
        local function syncLogo()
            if not live() then return end
            local asset = w.brandImage and w.brandImage.Image or ""
            if image.Image ~= asset then
                image.Visible = false
                b.Text = "K"
                image.Image = asset
            end
            paintLogo()
        end
        own(w, image:GetPropertyChangedSignal("IsLoaded"), paintLogo)
        if w.brandImage then
            own(w, w.brandImage:GetPropertyChangedSignal("Image"), syncLogo)
        end
        syncLogo()

        local function pointer(input)
            if input.UserInputType == mouse or input.UserInputType == movement then
                return inputService:GetMouseLocation()
            end
            return Vector2.new(input.Position.X, input.Position.Y)
        end
        local function place(target, remember)
            if not live() then return end
            local view = w.surface.AbsoluteSize
            if view.X < 1 or view.Y < 1 then return end
            local edge = math.max(1, math.min(buttonSize, view.X, view.Y))
            local mx = math.min(8, math.max(0, (view.X - edge) / 2))
            local my = math.min(8, math.max(0, (view.Y - edge) / 2))
            b.Size = UDim2.fromOffset(edge, edge)
            local p = target or desiredPosition or Vector2.new(mx, (view.Y - edge) / 2)
            position = Vector2.new(
                math.clamp(p.X, mx, view.X - edge - mx),
                math.clamp(p.Y, my, view.Y - edge - my)
            )
            if remember then desiredPosition = position end
            b.Position = UDim2.fromOffset(position.X, position.Y)
        end
        local function cancel()
            gesture = nil
        end
        local function restore()
            if live() and b.Visible and not w.panel.Visible then
                cancel()
                w:Restore()
            end
        end
        local function update(p)
            if not gesture then return end
            local delta = p - gesture.origin
            if delta.Magnitude >= threshold then gesture.moved = true end
            if gesture.moved and draggable then
                place(gesture.start + delta, true)
            end
        end
        local function contains(p)
            -- Input deltas are independent of GUI inset. Test release in the same
            -- coordinate system as the start by comparing against the original hit.
            local current = b.AbsolutePosition - w.surface.AbsolutePosition
            local localRelease = gesture.hit + (p - gesture.origin) + gesture.start - current
            local size = b.AbsoluteSize
            return localRelease.X >= 0 and localRelease.Y >= 0
                and localRelease.X <= size.X and localRelease.Y <= size.Y
        end
        own(w, b.InputBegan, function(input)
            if not live() or not b.Visible or gesture or w.panel.Visible then return end
            if input.UserInputType ~= mouse and input.UserInputType ~= touch then return end
            -- The existing GUI owner focuses buttons on InputBegan.
            local p = pointer(input)
            local start = b.AbsolutePosition - w.surface.AbsolutePosition
            -- Use InputObject.Position for GUI-local hit testing, GetMouseLocation
            -- for the mouse delta. Their constant offset does not affect movement.
            local hit = Vector2.new(input.Position.X, input.Position.Y) - b.AbsolutePosition
            -- Roblox inset conventions can differ; a GUI InputBegan already
            -- confirms a valid hit, so bound the initial coordinates.
            local size = b.AbsoluteSize
            hit = Vector2.new(math.clamp(hit.X, 0, size.X), math.clamp(hit.Y, 0, size.Y))
            gesture = {input = input, kind = input.UserInputType, origin = p,
                start = start, hit = hit, moved = false}
        end)
        local function changed(input)
            if not gesture then return false end
            if not live() or not b.Visible or w.panel.Visible then cancel(); return false end
            if (gesture.kind == mouse and input.UserInputType == movement)
                or (gesture.kind == touch and input == gesture.input) then
                if input.UserInputState == Enum.UserInputState.Cancel then cancel(); return true end
                update(pointer(input))
                return true
            end
            return false
        end
        local function ended(input)
            if not gesture then return false end
            if not ((gesture.kind == mouse and input.UserInputType == mouse)
                or (gesture.kind == touch and input == gesture.input)) then return false end
            if not live() or not b.Visible or w.panel.Visible or input.UserInputState == Enum.UserInputState.Cancel then
                cancel(); return true
            end
            local p = pointer(input)
            update(p)
            local clicked = not gesture.moved and contains(p)
            cancel()
            if clicked then restore() end
            return true
        end
        w.restoreInput = {changed = changed, ended = ended, cancel = cancel}
        own(w, b:GetPropertyChangedSignal("Visible"), function()
            cancel()
            if b.Visible then place() end
        end)
        own(w, w.surface:GetPropertyChangedSignal("AbsoluteSize"), function()
            cancel()
            place()
        end)
        own(w, w.surface:GetPropertyChangedSignal("AbsolutePosition"), cancel)
        -- Keep the original keyboard dispatch without a second pointer callback.
        buttonActions[b] = restore
        own(w, b.Activated, function(input)
            if input and input.UserInputType ~= mouse and input.UserInputType ~= touch then restore() end
        end)
        own(w, b.Destroying, function()
            cancel()
            buttonActions[b] = nil
            w.restoreInput = nil
        end)
        place()
    end
    layout(w)
    own(w, w.surface:GetPropertyChangedSignal("AbsoluteSize"), function() layout(w) end)
    own(w, parent.ChildRemoved, function(child) if child == w.screen then dispose(w, true) end end)
    own(w, w.screen.Destroying, function() dispose(w, true) end)
    installInput(w)
    table.insert(windows, w)
    if registry and config.Id then registry[config.Id] = w end
    w.screen.DisplayOrder = #windows
    if config.Blur then w:SetBlur(config.Blur) end
    w.theme = defaultPalette
    if config.Theme ~= nil then w:SetTheme(config.Theme) end
    animateScale(w.panel, 0.985)
    if config.UseBrandLogo ~= false and not w.logoAsset and type(task.spawn)=="function" then
        local generation=w.logoGeneration or 0
        task.spawn(function()
            local asset=KrynoxUI:ResolveBrandLogo()
            if asset and not w.dead and (w.logoGeneration or 0)==generation then w:SetLogo(asset) end
        end)
    end
    return w
end

-- ===== SOURCE UNIT: 04_containers.lua =====
-- Section containers, compatibility methods, and window visibility.
-- These additions are implemented independently of executor-only APIs.
local function ensureSectionMounted(section)
    assert(not section.dead and not section.tab.dead and not section.window.dead, "Container is destroyed")
    if section.body then return end
    if section.container then mountSection(section); return end
    local tab = section.tab
    if not tab or not tab.window or tab.window.dead then return end
    local w = tab.window
    if not tab.page then
        mountTabPage(tab)
        tab.page.Visible = w.active == tab
    elseif not section.container then
        renderSection(section)
    end
    if not section.body and section.container then mountSection(section) end
end

local function addAuxiliary(section, kind, config)
    local w = section.window
    assert(not w.dead, "Window is destroyed")
    assert(type(config) == "table", "Expected a configuration table")
    assert(config.Callback == nil or type(config.Callback) == "function", "Control Callback must be a function")
    ensureSectionMounted(section)
    assert(section.body, "The target section could not be mounted")
    local row = stack(section.body, kind, #section.controls + 1, 4)
    local title = tostring(config.Title or "")
    local content = tostring(config.Content or config.Description or "")
    local handle = {window = w, section = section, kind = kind, title = title, destroyed = false,
        disabled = config.Disabled == true, groupSections = {}}
    local record
    local groupSection
    local function ensureLive()
        assert(not handle.destroyed and not w.dead, "Control is destroyed")
    end
    function handle:SetDependencies(dependencies, mode)
        ensureLive()
        return bindDependencies(handle, dependencies, mode, function() return not handle.destroyed and not w.dead end,
            function(visible) handle:SetVisible(visible) end)
    end
    function handle:SetDependency(parentHandle, expectedValue)
        local links = handle:SetDependencies({{Control = parentHandle, Value = expectedValue}}, "All")
        return links[1]
    end
    function handle:SetVisible(value)
        ensureLive()
        local visible = value == true
        if not visible and groupSection then
            if w.dropdown and sectionIsWithin(w.dropdown.section, groupSection) then closeDropdown(w) end
            if w.capture and sectionIsWithin(w.capture.section, groupSection) then stopCapture(w) end
            closeWindowOverlays(w, groupSection)
        end
        row.Visible = visible
        if w.refreshSearch then w.refreshSearch() end
        if self.popout then setFloatingPopoutsVisible(w, visible, groupSection) end
    end
    function handle:SetEnabled(value)
        ensureLive()
        local enabled = value == true
        self.disabled = not enabled
        local isContainer = kind == "Groupbox"
        if isContainer and groupSection then groupSection.disabled = not enabled end
        applyDisabledState(row, sectionIsDisabled(section), nil)
        if isContainer then
            if self.heading then applyDisabledState(self.heading, sectionIsDisabled(section), not enabled) end
            if groupSection then refreshSectionDisabled(groupSection) end
            for _, nested in ipairs(self.groupSections or {}) do refreshSectionDisabled(nested) end
            if kind == "Groupbox" then setFloatingPopoutsVisible(w, enabled, groupSection) end
        else
            applyDisabledState(row, sectionIsDisabled(section), not enabled)
        end
    end
    function handle:SetTitle(value)
        ensureLive()
        assert(type(value) == "string", "Title must be a string")
        self.title = value
        if self.heading then self.heading.Text = value end
        if w.refreshSearch then w.refreshSearch() end
    end
    if kind == "Tag" then
        local tag = label(row, "Tag", title ~= "" and title or content, 1, config.TextSize or 12, config.Color or accent)
        tag.Font = Enum.Font.GothamMedium
        tag.BackgroundColor3 = config.BackgroundColor or field
        tag.BackgroundTransparency = 0
        tag.Size = UDim2.new(0, math.max(36, tag.TextBounds.X + 18), 0, config.Height or 26)
        handle.SetText = function(_, value) ensureLive(); tag.Text = tostring(value); tag.Size = UDim2.new(0, math.max(36, tag.TextBounds.X + 18), 0, config.Height or 26) end
        handle.SetTitle = handle.SetText
    elseif kind == "Label" then
        local textLabel = label(row, "Text", title ~= "" and title or content, 1, config.TextSize or 14, config.Color or ink)
        handle.SetText = function(_, value) ensureLive(); textLabel.Text = tostring(value) end
        handle.SetTitle = handle.SetText
    elseif kind == "Divider" then
        local line = frame(row, "DividerLine", UDim2.new(1, 0, 0, 1), config.Color or field)
        line.LayoutOrder = 1
        handle.SetVisible = function(_, value) ensureLive(); row.Visible = value == true; if w.refreshSearch then w.refreshSearch() end end
    elseif kind == "Spacer" then
        local height = math.clamp(tonumber(config.Size) or 8, 0, 128)
        row.Size = UDim2.new(1, 0, 0, height)
        row.AutomaticSize = Enum.AutomaticSize.None
        handle.SetSize = function(_, value) ensureLive(); row.Size = UDim2.new(1, 0, 0, math.clamp(tonumber(value) or 0, 0, 128)) end
    elseif kind == "ProgressBar" then
        local minValue = tonumber(config.Min) or 0
        local maxValue = tonumber(config.Max) or 100
        assert(finite(minValue) and finite(maxValue) and maxValue > minValue, "ProgressBar requires Min < Max")
        local value = math.clamp(tonumber(config.Default) or minValue, minValue, maxValue)
        local heading = label(row, "Title", title, 1, 14, ink)
        local track = frame(row, "Track", UDim2.new(1, 0, 0, 8), field)
        local fill = frame(track, "Fill", UDim2.new((value-minValue)/(maxValue-minValue), 0, 1, 0), config.Color or accent)
        local readout = label(row, "Value", "", 3, 12, muted)
        local function paint()
            local ratio = (value-minValue)/(maxValue-minValue)
            fill.Size = UDim2.new(ratio, 0, 1, 0)
            readout.Text = config.ShowPercent == false and tostring(value) or (string.format("%d%%", math.floor(ratio*100+0.5)))
        end
        local listeners = {}
        handle.listeners = listeners
        function handle:GetValue()
            if handle.destroyed or w.dead then return nil end
            return value
        end
        function handle:SetValue(nextValue)
            ensureLive()
            assert(finite(nextValue), "ProgressBar value must be finite")
            nextValue = math.clamp(nextValue, minValue, maxValue)
            if nextValue == value then return end
            value = nextValue; paint()
            invoke(config.Callback, value)
            for _, listener in ipairs(listeners) do if listener.Connected then invoke(listener.fn, value) end end
        end
        function handle:OnChanged(fn)
            ensureLive(); assert(type(fn) == "function", "Expected callback")
            local connection = {Connected = true, fn = fn}
            function connection:Disconnect()
                if not self.Connected then return end
                self.Connected, self.fn = false, nil
                local index = table.find(listeners, self)
                if index then table.remove(listeners, index) end
            end
            table.insert(listeners, connection); return connection
        end
        function handle:SetTitle(nextTitle) ensureLive(); heading.Text = tostring(nextTitle) end
        paint()
    elseif kind == "Groupbox" then
        local body
        local collapsed = config.Collapsed == true
        handle.collapsed = collapsed
        local heading
        if config.Collapsible == true or config.Collapsed == true then
            heading = button(row, "Heading", (collapsed and "▸  " or "▾  ") .. title, 1, function()
                collapsed = not collapsed
                body.Visible = not collapsed
                heading.Text = (collapsed and "▸  " or "▾  ") .. title
            end)
            heading.BackgroundTransparency = 1
            heading.TextSize = 16
            heading.Font = Enum.Font.GothamBold
        else
            heading = label(row, "Heading", title, 1, 16, config.Color or ink)
            heading.Font = Enum.Font.GothamBold
        end
        body = stack(row, "GroupboxContent", 2, 8)
        body.BackgroundColor3 = config.BackgroundColor or rail
        body.BackgroundTransparency = config.BackgroundTransparency or 0
        body.Visible = not collapsed
        pad(body, 10, 8)
        handle.heading = heading
        function handle:SetTitle(value)
            ensureLive()
            assert(type(value) == "string", "Groupbox title must be a string")
            title = value
            self.title = value
            heading.Text = (collapsed and "▸  " or "▾  ") .. title
            if self.popout then
                local popoutHeader = self.popout:FindFirstChild("PopoutHeader")
                local popoutTitle = popoutHeader and popoutHeader:FindFirstChild("PopoutTitle")
                if popoutTitle then popoutTitle.Text = title end
            end
            if w.refreshSearch then w.refreshSearch() end
        end
        function handle:SetCollapsed(value)
            ensureLive()
            if config.Collapsible ~= true and config.Collapsed ~= true then
                return false, "Groupbox is not collapsible"
            end
            collapsed = value == true
            self.collapsed = collapsed
            if groupSection then groupSection.collapsed = collapsed end
            if collapsed and groupSection then
                if w.dropdown and sectionIsWithin(w.dropdown.section, groupSection) then closeDropdown(w) end
                if w.capture and sectionIsWithin(w.capture.section, groupSection) then stopCapture(w) end
                closeWindowOverlays(w, groupSection)
                local focused = w.input:GetFocusedTextBox()
                if focused and focused:IsDescendantOf(body) then focused:ReleaseFocus(false) end
                local selected = w.gui.SelectedObject
                if selected and selected:IsDescendantOf(body) then w.gui.SelectedObject = heading end
            end
            body.Visible = not collapsed
            if self.popout then setFloatingPopoutsVisible(w, not collapsed, groupSection) end
            heading.Text = (collapsed and "▸  " or "▾  ") .. title
            return true
        end
        function handle:IsCollapsed() return collapsed end
        -- The common SetVisible implementation already closes nested popups and captures.
        handle.body = body
        handle.popout = nil
        function handle:IsPoppedOut() return self.popout ~= nil end
        function handle:PopOut()
            ensureLive()
            if self.popout then return self.popout end
            local panelSize = config.PopoutSize
            if typeof(panelSize) ~= "UDim2" then panelSize = UDim2.fromOffset(360, 320) end
            local panel = frame(w.surface, "KrynoxGroupboxPopout", panelSize, bg)
            panel.ZIndex = 110
            panel.Position = UDim2.new(0.5, -panelSize.X.Offset / 2, 0.5, -panelSize.Y.Offset / 2)
            local top = frame(panel, "PopoutHeader", UDim2.new(1, 0, 0, 36), rail)
            top.ZIndex = 111
            local caption = label(top, "PopoutTitle", title, 1, 13, ink)
            caption.ZIndex = 112
            caption.Position = UDim2.fromOffset(10, 0)
            caption.Size = UDim2.new(1, -54, 1, 0)
            caption.AutomaticSize = Enum.AutomaticSize.None
            local close = button(top, "Dock", "↙", 1, function() handle:Dock() end)
            close.ZIndex = 113
            close.Size = UDim2.fromOffset(36, 32)
            close.Position = UDim2.new(1, -38, 0, 2)
            close.TextXAlignment = Enum.TextXAlignment.Center
            local viewport = new("ScrollingFrame", panel, {
                Name = "PopoutContent", Position = UDim2.fromOffset(6, 42),
                Size = UDim2.new(1, -12, 1, -48), BackgroundTransparency = 1,
                BorderSizePixel = 0, ScrollBarThickness = 4,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            })
            viewport.ZIndex = 111
            body.Parent = viewport
            body.Size = UDim2.new(1, 0, 0, 0)
            body.AutomaticSize = Enum.AutomaticSize.Y
            body.Visible = not collapsed
            self.popout = panel
            panel.Visible = false
            w.floatingPopouts = w.floatingPopouts or setmetatable({}, {__mode = "k"})
            w.floatingPopouts[handle] = panel
            setFloatingPopoutsVisible(w, true, groupSection)
            local dragInput, dragOrigin, panelOrigin
            local function beginDrag(input)
                if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
                dragInput = input
                dragOrigin = input.Position
                panelOrigin = panel.AbsolutePosition
            end
            local function changed(input)
                if not dragInput then return end
                if input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
                    local delta = input.Position - dragOrigin
                    local surfaceSize = w.surface.AbsoluteSize
                    local panelSize = panel.AbsoluteSize
                    local x = math.clamp(panelOrigin.X + delta.X, 0, math.max(0, surfaceSize.X - panelSize.X))
                    local y = math.clamp(panelOrigin.Y + delta.Y, 0, math.max(0, surfaceSize.Y - panelSize.Y))
                    panel.Position = UDim2.fromOffset(x, y)
                end
            end
            local function ended(input)
                if dragInput and (input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1
                    and input.UserInputType == Enum.UserInputType.MouseButton1)) then dragInput = nil end
            end
            self.popoutConnections = {
                top.InputBegan:Connect(beginDrag),
                w.input.InputChanged:Connect(changed),
                w.input.InputEnded:Connect(ended),
            }
            if w.theme and KrynoxUI.ApplyThemeToObject then KrynoxUI.ApplyThemeToObject(panel, w.theme) end
            return panel
        end
        function handle:Dock()
            if not self.popout then return false end
            for _, connection in ipairs(self.popoutConnections or {}) do pcall(function() connection:Disconnect() end) end
            table.clear(self.popoutConnections or {})
            body.Parent = row
            body.Size = UDim2.new(1, 0, 0, 0)
            body.AutomaticSize = Enum.AutomaticSize.Y
            self.popout:Destroy()
            self.popout = nil
            if w.floatingPopouts then w.floatingPopouts[self] = nil end
            return true
        end
        groupSection = {window = w, controls = {}, body = body, tab = section.tab,
            name = section.name .. " / " .. title, groupParent = section,
            collapsed = collapsed, disabled = handle.disabled == true,
            tabbox = section.tabbox, tabboxTab = section.tabboxTab}
        handle.groupSection = groupSection
        local function addNested(kindName, cfg)
            return addControl(groupSection, kindName, cfg)
        end
        -- Forward every public Section:Add* method to the nested section.
        -- This keeps Groupbox/Panel/DependencyBox feature parity automatic as
        -- new controls are added, instead of maintaining a fragile hand list.
        for methodName, method in pairs(Section) do
            if type(method) == "function" and methodName:sub(1, 3) == "Add" then
                local capturedMethod = method
                handle[methodName] = function(_, cfg)
                    return capturedMethod(groupSection, cfg)
                end
            end
        end
        handle.AddSection = function(_, name)
            local childBody = stack(body, "NestedSection", #groupSection.controls + 1, 6)
            local heading = label(childBody, "NestedSectionTitle", tostring(name or "Section"), 1, 14, accent)
            heading.Font = Enum.Font.GothamBold
            local child = {window = w, tab = section.tab, name = groupSection.name .. " / " .. tostring(name),
                controls = {}, body = childBody, groupParent = groupSection, disabled = handle.disabled == true}
            table.insert(handle.groupSections, child)
            return setmetatable(child, {__index = Section})
        end
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        for _, listener in ipairs(self.listeners or {}) do listener.Connected, listener.fn = false, nil end
        if self.listeners then table.clear(self.listeners) end
        if self.popout then
            for _, connection in ipairs(self.popoutConnections or {}) do pcall(function() connection:Disconnect() end) end
            self.popout:Destroy()
            self.popout = nil
        end
        if w.floatingPopouts then w.floatingPopouts[self] = nil end
        local function destroyNestedSection(nested)
            if not nested then return end
            local children = table.clone(nested.controls or {})
            for _, child in ipairs(children) do
                if child.handle and child.handle.Destroy then child.handle:Destroy()
                elseif child.row then child.row:Destroy() end
            end
            for _, childSection in ipairs(nested.groupSections or {}) do
                destroyNestedSection(childSection)
            end
            nested.dead = true
            table.clear(nested.controls or {})
            table.clear(nested.groupSections or {})
        end
        destroyNestedSection(self.groupSection)
        for _, nested in ipairs(self.groupSections or {}) do destroyNestedSection(nested) end
        table.clear(self.groupSections or {})
        if row then row:Destroy() end
        if record then
            local index = table.find(section.controls, record)
            if index then table.remove(section.controls, index) end
        end
        if w.refreshSearch then w.refreshSearch() end
    end
    record = {kind=kind, title=title, section=section, window=w, row=row, handle=handle}
    table.insert(section.controls, record)
    if w.theme and KrynoxUI.ApplyThemeToObject then KrynoxUI.ApplyThemeToObject(row, w.theme) end
    if handle.disabled then handle:SetEnabled(false) end
    if sectionIsDisabled(section) then applyDisabledState(row, true, nil) end
    return handle
end

Section.AddCheckbox = function(section, config) return addControl(section, "Checkbox", config) end
Section.AddMultiDropdown = function(section, config)
    assert(type(config) == "table", "Expected a configuration table")
    local copy = table.clone(config)
    copy.Multi = true
    return addControl(section, "Dropdown", copy)
end
Section.AddMultiSelect = Section.AddMultiDropdown
Section.AddLabel = function(section, config) return addAuxiliary(section, "Label", config) end
Section.AddDivider = function(section, config) return addAuxiliary(section, "Divider", config or {}) end
Section.AddSpacer = function(section, config) return addAuxiliary(section, "Spacer", config or {}) end
Section.AddProgressBar = function(section, config) return addAuxiliary(section, "ProgressBar", config) end
Section.AddTag = function(section, config) return addAuxiliary(section, "Tag", config) end
Section.AddBadge = Section.AddTag
Section.AddGroupbox = function(section, config) return addAuxiliary(section, "Groupbox", config) end
Section.AddDependencyBox = Section.AddGroupbox

function Window:SetVisible(state)
    if self.dead then return end
    if self.restoreInput then self.restoreInput.cancel() end
    state = state == true
    if not state then
        if self.commandPaletteView then self:CloseCommandPalette() end
        closeDropdown(self)
        closeWindowOverlays(self)
        setFloatingPopoutsVisible(self, false)
        stopCapture(self)
        self.drag = nil
        local released = false
        for _, bind in ipairs(self.binds) do
            if bind.mode == "Hold" and bind.active then
                bind.active = false
                invoke(bind.onReleased, bind.value, false)
                invoke(bind.activationCallback, false, bind.value)
                released = true
            end
        end
        if released and refreshKeybindLists then refreshKeybindLists(self) end
    end
    self:CancelClose()
    if self.blur then self.blur.Enabled = state end
    self.panel.Visible = state
    self.reopen.Visible = not self.panel.Visible
    if state then
        setFloatingPopoutsVisible(self, not self.dialog and not self.searchView)
        refreshRainbowScheduler()
    end
end

function Window:IsVisible()
    return not self.dead and self.panel.Visible
end

function Window:GetTabs()
    local result = {}
    for i, tab in ipairs(self.tabs) do result[i] = tab.name end
    return result
end

-- ===== SOURCE UNIT: 04_themes.lua =====
defaultPalette = {
    Background=bg, Surface=Color3.fromRGB(22,22,23), SurfaceSecondary=Color3.fromRGB(24,24,25),
    SurfaceElevated=Color3.fromRGB(39,39,40), Rail=rail, Field=field,
    Border=Color3.fromRGB(48,48,50), Divider=Color3.fromRGB(42,42,43),
    Text=ink, TextSecondary=Color3.fromRGB(196,196,198), Muted=muted,
    Accent=accent, AccentHover=Color3.fromRGB(205,30,30), AccentPressed=Color3.fromRGB(185,25,25),
    Selected=Color3.fromRGB(43,18,18), Focus=Color3.fromRGB(200,37,37), Disabled=Color3.fromRGB(105,105,108),
    Success=Color3.fromRGB(91,190,135), Warning=Color3.fromRGB(224,176,92), Error=Color3.fromRGB(210,42,42), Info=Color3.fromRGB(105,164,224),
}
local themePresets = {
    Krynox = defaultPalette,
    Obsidian = defaultPalette,
    Classic = {
        Background = Color3.fromRGB(20, 20, 24), Rail = Color3.fromRGB(29, 29, 35),
        Field = Color3.fromRGB(42, 41, 49), Text = Color3.fromRGB(241, 243, 249),
        Muted = Color3.fromRGB(157, 164, 183), Accent = Color3.fromRGB(174, 148, 255),
        Border = Color3.fromRGB(61, 59, 72), Divider = Color3.fromRGB(43, 43, 51),
        Selected = Color3.fromRGB(58, 49, 82),
    },
    Dark = defaultPalette,
    Light = {
        Background = Color3.fromRGB(246, 247, 250), Rail = Color3.fromRGB(232, 235, 241),
        Field = Color3.fromRGB(220, 224, 232), Text = Color3.fromRGB(30, 34, 43),
        Muted = Color3.fromRGB(92, 99, 112), Accent = Color3.fromRGB(105, 76, 190),
        Border = Color3.fromRGB(199, 204, 214), Divider = Color3.fromRGB(218, 222, 230),
        Selected = Color3.fromRGB(220, 212, 242),
    },
    Midnight = {
        Background = Color3.fromRGB(15, 20, 32), Rail = Color3.fromRGB(22, 30, 47),
        Field = Color3.fromRGB(33, 44, 65), Text = Color3.fromRGB(235, 241, 250),
        Muted = Color3.fromRGB(157, 171, 193), Accent = Color3.fromRGB(91, 174, 255),
        Border = Color3.fromRGB(51, 65, 88), Divider = Color3.fromRGB(38, 51, 72),
        Selected = Color3.fromRGB(34, 65, 99),
    },
    Aqua = {
        Background = Color3.fromRGB(17, 29, 34), Rail = Color3.fromRGB(23, 43, 49),
        Field = Color3.fromRGB(35, 61, 67), Text = Color3.fromRGB(233, 248, 246),
        Muted = Color3.fromRGB(160, 192, 189), Accent = Color3.fromRGB(77, 215, 190),
        Border = Color3.fromRGB(54, 83, 87), Divider = Color3.fromRGB(37, 62, 67),
        Selected = Color3.fromRGB(35, 82, 79),
    },
}

local function validPalette(palette)
    assert(type(palette) == "table", "Theme must be a preset name or token table")
    local base = {
        Background = palette.Background or defaultPalette.Background,
        Rail = palette.Rail or defaultPalette.Rail,
        Field = palette.Field or defaultPalette.Field,
        Text = palette.Text or defaultPalette.Text,
        Muted = palette.Muted or palette.TextSecondary or defaultPalette.Muted,
        Accent = palette.Accent or defaultPalette.Accent,
    }
    local fallback = {
        Surface = base.Background,
        SurfaceSecondary = base.Rail,
        SurfaceElevated = base.Field,
        Border = defaultPalette.Border,
        Divider = defaultPalette.Divider,
        TextSecondary = base.Muted,
        AccentHover = base.Accent:Lerp(Color3.fromRGB(255, 255, 255), 0.12),
        AccentPressed = base.Accent:Lerp(Color3.fromRGB(0, 0, 0), 0.12),
        Selected = base.Accent:Lerp(base.Background, 0.76),
        Focus = base.Accent,
        Disabled = defaultPalette.Disabled,
        Success = defaultPalette.Success,
        Warning = defaultPalette.Warning,
        Error = defaultPalette.Error,
        Info = defaultPalette.Info,
    }
    local nextPalette = {}
    for key, defaultValue in pairs(defaultPalette) do
        local value = palette[key]
        if value == nil then value = base[key] or fallback[key] or defaultValue end
        assert(typeof(value) == "Color3", "Theme token " .. key .. " must be Color3")
        nextPalette[key] = value
    end
    return nextPalette
end

local function applyObjectTheme(object, previous, palette)
    if object.Name == "Swatch" then return end
    local roles = colorRoles[object] or {}
    local function apply(property)
        if styleOverrides[object] and styleOverrides[object][property] then return end
        local value = object[property]
        local role = roles[property]
        if not role or (value ~= previous[role] and value ~= palette[role]) then
            role = colorRole(value, previous) or colorRole(value, defaultPalette)
        end
        if role then
            roles[property] = role
            object[property] = palette[role]
        end
    end
    if object:IsA("GuiObject") then apply("BackgroundColor3") end
    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then apply("TextColor3") end
    if object:IsA("TextBox") then apply("PlaceholderColor3") end
    if object:IsA("ScrollingFrame") then apply("ScrollBarImageColor3") end
    if object:IsA("ImageLabel") or object:IsA("ImageButton") then apply("ImageColor3") end
    if object:IsA("UIStroke") then apply("Color") end
    if next(roles) then colorRoles[object] = roles end
end

local function recolorWindow(w, previous, nextPalette)
    if w.dead then return end
    w.theme = nextPalette
    for _, object in ipairs(w.screen:GetDescendants()) do applyObjectTheme(object, previous, nextPalette) end
    w.panel.BackgroundColor3 = nextPalette.Background
    for _, tab in ipairs(w.tabs) do paintTab(tab, w.active == tab) end
    if refreshKeybindLists then refreshKeybindLists(w) end
end

function KrynoxUI:SetTheme(theme)
    local palette = type(theme) == "string" and themePresets[theme] or theme
    assert(palette ~= nil, "Unknown theme preset: " .. tostring(theme))
    local nextPalette = validPalette(palette)
    local previous = defaultPalette
    self.CurrentTheme = type(theme) == "string" and theme or nil
    bg, rail, field = nextPalette.Background, nextPalette.Rail, nextPalette.Field
    ink, muted, accent = nextPalette.Text, nextPalette.Muted, nextPalette.Accent
    defaultPalette = nextPalette
    for _, w in ipairs(windows) do
        if w.themeScope ~= "Window" then
            w.themeName = type(theme) == "string" and theme or nil
            recolorWindow(w, w.theme or previous, nextPalette)
            w.themeScope = "Global"
        end
    end
    return true
end

function KrynoxUI:GetThemeTokens()
    return validPalette(defaultPalette)
end

function KrynoxUI:GetThemes()
    local result = {}
    for name in pairs(themePresets) do result[#result + 1] = name end
    table.sort(result)
    return result
end

function KrynoxUI.ApplyThemeToObject(root, palette)
    if not root or not palette then return end
    applyObjectTheme(root, defaultPalette, palette)
    for _, object in ipairs(root:GetDescendants()) do applyObjectTheme(object, defaultPalette, palette) end
end

function Window:SetTheme(theme)
    assert(not self.dead, "Window is destroyed")
    local palette = type(theme) == "string" and themePresets[theme] or theme
    assert(palette ~= nil, "Unknown theme preset: " .. tostring(theme))
    palette = validPalette(palette)
    recolorWindow(self, self.theme or defaultPalette, palette)
    self.theme = palette
    self.themeName = type(theme) == "string" and theme or nil
    self.themeScope = "Window"
    return true
end

function Window:UseGlobalTheme()
    assert(not self.dead, "Window is destroyed")
    recolorWindow(self, self.theme or defaultPalette, defaultPalette)
    self.theme = defaultPalette
    self.themeName = nil
    self.themeScope = "Global"
    return true
end

function Window:GetTheme()
    if self.dead then return nil end
    return {Name = self.themeName, Scope = self.themeScope or "Global", Tokens = validPalette(self.theme or defaultPalette)}
end

-- ===== SOURCE UNIT: 04_z_profiles.lua =====
local function encodeConfigValue(value)
    local valueType = typeof(value)
    if valueType == "Color3" then
        return {__krynoxType = "Color3", hex = value:ToHex()}
    elseif valueType == "EnumItem" then
        return {__krynoxType = "EnumItem", enum = tostring(value.EnumType), name = value.Name}
    elseif type(value) == "table" then
        local output = {}
        for key, item in pairs(value) do output[key] = encodeConfigValue(item) end
        return output
    end
    local luaType = type(value)
    if luaType == "string" or luaType == "number" or luaType == "boolean" then return value end
    return nil
end

local function decodeConfigValue(value)
    if type(value) ~= "table" then return value end
    if value.__krynoxType == "Color3" and type(value.hex) == "string" then
        local ok, color = pcall(Color3.fromHex, value.hex)
        return ok and color or nil
    elseif value.__krynoxType == "EnumItem" and (value.enum == "Enum.UserInputType" or value.enum == "UserInputType") then
        return mouseKeys[value.name]
    elseif value.__krynoxType == "EnumItem" and (value.enum == "Enum.KeyCode" or value.enum == "KeyCode") and type(value.name) == "string" then
        local ok, key = pcall(function() return Enum.KeyCode[value.name] end)
        return ok and key or nil
    end
    local output = {}
    for key, item in pairs(value) do output[key] = decodeConfigValue(item) end
    return output
end

function Window:GetFlags()
    local result = {}
    for flag in pairs(self.flags) do result[#result + 1] = flag end
    table.sort(result)
    return result
end

function Window:ExportConfig()
    assert(not self.dead, "Window is destroyed")
    local values, transparencies = {}, {}
    for flag, control in pairs(self.flags) do
        if control.GetValue then
            local ok, value = pcall(control.GetValue, control)
            if ok then values[flag] = value == nil and {__krynoxType = "Unset"} or encodeConfigValue(value) end
        end
        if control.GetTransparency then
            local ok, alpha = pcall(control.GetTransparency, control)
            if ok then transparencies[flag] = alpha end
        end
    end
    local payload = {schema = 1, library = "KrynoxUI", values = values, transparencies = transparencies}
    local tokens = self:GetTheme().Tokens
    payload.appearance = {scope = self.themeScope or "Global", name = self.themeName,
        tokens = encodeConfigValue(tokens), transparency = self:GetTransparency()}
    return game:GetService("HttpService"):JSONEncode(payload)
end

function Window:ImportConfig(data)
    assert(not self.dead, "Window is destroyed")
    local payload = data
    if type(data) == "string" then
        local ok, decoded = pcall(function() return game:GetService("HttpService"):JSONDecode(data) end)
        if not ok then return false, {error = "Invalid JSON: " .. tostring(decoded)} end
        payload = decoded
    end
    if type(payload) ~= "table" or type(payload.values) ~= "table" then
        return false, {error = "Invalid Krynox configuration structure"}
    end
    local seen = {}
    local function validTree(node, depth)
        if type(node) ~= "table" then return true end
        if depth > 16 or seen[node] then return false end
        seen[node] = true
        for _, child in pairs(node) do if not validTree(child, depth + 1) then return false end end
        seen[node] = nil
        return true
    end
    if not validTree(payload, 0) then return false, {error = "Cyclic or deeply nested configuration"} end
    if payload.schema ~= 1 then return false, {error = "Unsupported configuration schema"} end
    local report = {applied = {}, skipped = {}, errors = {}}
    local writes, keyChanges = {}, {}
    local bindByControl = {}
    for _, bind in ipairs(self.binds) do bindByControl[bind.handle] = bind end
    local function stage(flag, method, value, label)
        local control = self.flags[flag]
        if not control or not control[method] then table.insert(report.skipped, flag); return end
        local validate = method == "SetValue" and control.ValidateValue or nil
        if validate then
            local ok, message = pcall(validate, control, value)
            if not ok then table.insert(report.errors, {flag = flag, message = tostring(message)}); return end
        end
        local bind = method == "SetValue" and bindByControl[control]
        local change = {flag = flag, control = control, method = method, value = value, label = label or flag, bind = bind}
        if bind then
            change.value = bindingKey(value)
            change.previous, change.wasHeld = bind.value, bind.active and bind.mode == "Hold"
            keyChanges[bind] = change
        end
        table.insert(writes, change)
    end
    if payload.transparencies ~= nil and type(payload.transparencies) ~= "table" then
        return false, {error = "Invalid transparency map"}
    end
    local appearance = payload.appearance
    local palette
    if appearance ~= nil then
        if type(appearance) ~= "table" or (appearance.scope ~= "Window" and appearance.scope ~= "Global")
            or not finite(appearance.transparency) or appearance.transparency < 0 or appearance.transparency > 1 then
            return false, {error = "Invalid appearance"}
        end
        local ok, result = pcall(function() return validPalette(decodeConfigValue(appearance.tokens)) end)
        if not ok then return false, {error = "Invalid theme tokens"} end
        palette = result
    end
    for flag, rawValue in pairs(payload.values) do
        if type(flag) ~= "string" then return false, {error = "Invalid flag name"} end
        local value = decodeConfigValue(rawValue)
        if type(rawValue) == "table" and rawValue.__krynoxType then
            if rawValue.__krynoxType == "Unset" then value = nil
            elseif value == nil or (rawValue.__krynoxType ~= "EnumItem" and rawValue.__krynoxType ~= "Color3") then
                return false, {error = "Invalid tagged value for " .. tostring(flag)}
            end
        end
        stage(flag, "SetValue", value)
    end
    for flag, alpha in pairs(payload.transparencies or {}) do
        if type(flag) ~= "string" then return false, {error = "Invalid transparency flag"} end
        if not finite(alpha) or alpha < 0 or alpha > 1 then return false, {error = "Invalid alpha for " .. tostring(flag)} end
        stage(flag, "SetTransparency", alpha, flag .. ":Transparency")
    end
    if #report.errors > 0 then return false, report end
    if self.conflictPolicy == "Reject" then
        local used = {[Enum.KeyCode.Escape] = true}
        if self.minKey then used[self.minKey] = true end
        for _, overlay in ipairs(self.keybindLists) do if overlay.key then used[overlay.key] = true end end
        for _, bind in ipairs(self.binds) do
            local change, key = keyChanges[bind], bind.value
            if change then key = change.value end
            if key and used[key] then return false, {error = "Key conflict: " .. key.Name} end
            if key then used[key] = true end
        end
    end
    -- Commit the complete binding map before any callbacks can inspect a swapped pair.
    for bind, change in pairs(keyChanges) do
        if bind.value ~= change.value then
            bind.value = change.value
            bind.pressToken = (bind.pressToken or 0) + 1
            bind.toggled = bind.mode == "Toggle" and bind.owner ~= nil and bind.owner.value == true
            bind.active = bind.toggled or bind.mode == "Always"
            if bind.paint then bind.paint() end
        end
    end
    table.sort(writes, function(a, b) return a.label < b.label end)
    for _, write in ipairs(writes) do
        local ok, result, detail = true, true, nil
        if write.bind then
            local bind = write.bind
            if self.dead or bind.destroyed then
                ok, result = false, "Control destroyed during import"
            elseif write.previous ~= write.value then
                if write.wasHeld then
                    invoke(bind.onReleased, write.previous, false)
                    invoke(bind.activationCallback, false, write.previous)
                end
                notifyChanged(bind)
            end
        else
            ok, result, detail = pcall(write.control[write.method], write.control, write.value)
        end
        if not ok or (result == false and detail) then
            table.insert(report.errors, {flag = write.flag, message = tostring(detail or result)})
            break
        end
        table.insert(report.applied, write.label)
    end
    if next(keyChanges) then refreshKeybindLists(self) end
    if appearance and not self.dead and #report.errors == 0 then
        if appearance.scope == "Global" then self:UseGlobalTheme()
        else self:SetTheme(palette); self.themeName = appearance.name end
        self:SetTransparency(appearance.transparency)
    end
    return #report.errors == 0, report
end

function KrynoxUI:CreateConfigManager(window, adapter)
    assert(getmetatable(window) == Window and not window.dead, "Expected a live Krynox window")
    adapter = adapter or KrynoxUI.CreateMemoryAdapter()
    assert(type(adapter) == "table", "Invalid config adapter")
    assert(type(adapter.Write) == "function" and type(adapter.Read) == "function", "Adapter requires Write and Read")
    local manager = {window = window, adapter = adapter}
    local function safeName(name)
        assert(type(name) == "string", "Config name must be a string")
        name = name:match("^%s*(.-)%s*$")
        assert(name ~= "" and #name <= 48 and name:match("^[%w _%-]+$"), "Config name contains unsupported characters")
        assert(name ~= "__krynox_auto", "Reserved profile name")
        return name
    end
    function manager:Save(name)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        local exportOk, payload = pcall(self.window.ExportConfig, self.window)
        if not exportOk then return false, tostring(payload) end
        local writeOk, writeResult, writeError = pcall(self.adapter.Write, normalized, payload)
        if not writeOk then return false, tostring(writeResult) end
        if writeResult == false then return false, tostring(writeError or "Adapter Write returned false") end
        return true
    end
    function manager:Load(name)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        local readOk, data = pcall(self.adapter.Read, normalized)
        if not readOk then return false, tostring(data) end
        if type(data) ~= "string" then return false, "Adapter Read must return a string" end
        return self.window:ImportConfig(data)
    end
    function manager:List()
        if self.window.dead then return false, "Window destroyed" end
        if type(self.adapter.List) ~= "function" then return false, "Adapter List is not implemented" end
        local ok, result = pcall(self.adapter.List)
        if not ok then return false, tostring(result) end
        if type(result) ~= "table" then return false, "Adapter List must return an array" end
        local names = {}
        for _, name in ipairs(result) do if name ~= "__krynox_auto" then table.insert(names, name) end end
        table.sort(names)
        return true, names
    end
    function manager:Exists(name)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        if type(self.adapter.Exists) ~= "function" then
            local listed, values = self:List()
            if not listed then return false, values end
            return table.find(values, normalized) ~= nil
        end
        local ok, result = pcall(self.adapter.Exists, normalized)
        if not ok then return false, tostring(result) end
        if result == nil then
            local listed, values = self:List()
            if not listed then return false, values end
            return table.find(values, normalized) ~= nil
        end
        return result == true
    end
    function manager:Delete(name)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        if type(self.adapter.Delete) ~= "function" then return false, "Adapter Delete is not implemented" end
        local ok, result, detail = pcall(self.adapter.Delete, normalized)
        if not ok then return false, tostring(result) end
        if result == false then return false, tostring(detail or "Adapter Delete returned false") end
        local readOk, selected = pcall(adapter.Read, "__krynox_auto")
        if readOk and selected == normalized then
            local cleared, message = self:SetAutoload(nil)
            if not cleared then return false, "Profile deleted; autoload update failed: " .. tostring(message) end
        end
        return true
    end
    function manager:Rename(oldName, newName)
        if self.window.dead then return false, "Window destroyed" end
        local valid, old, new = pcall(function() return safeName(oldName), safeName(newName) end)
        if not valid then return false, tostring(old) end
        if type(adapter.Rename) ~= "function" then return false, "Adapter does not support atomic rename" end
        local ok, result, detail = pcall(adapter.Rename, old, new)
        if not ok or result == false then return false, tostring(detail or result) end
        local loaded, current = pcall(adapter.Read, "__krynox_auto")
        if loaded and current == old then
            local updated, message = self:SetAutoload(new)
            if not updated then return false, "Profile renamed; autoload update failed: " .. tostring(message) end
        end
        return true
    end
    function manager:SetAutoload(name)
        if self.window.dead then return false, "Window destroyed" end
        if name ~= nil then
            local valid, normalized = pcall(safeName, name)
            if not valid then return false, tostring(normalized) end
            local exists, reason = self:Exists(normalized)
            if not exists then return false, reason or "Profile does not exist" end
            name = normalized
        end
        local ok, result, detail = pcall(adapter.Write, "__krynox_auto", name or "")
        return ok and result ~= false, detail or (not ok and tostring(result) or nil)
    end
    function manager:Autoload()
        if self.window.dead then return false, "Window destroyed" end
        local ok, name = pcall(adapter.Read, "__krynox_auto")
        if not ok or type(name) ~= "string" or name == "" then return false, "Autoload is unset or unavailable" end
        return self:Load(name)
    end
    function manager:Export(name)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        local ok, raw = pcall(self.adapter.Read, normalized)
        if not ok then return false, tostring(raw) end
        if type(raw) ~= "string" then return false, "Adapter Read must return a string" end
        return true, raw
    end
    function manager:Import(name, raw, overwrite)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        if type(raw) ~= "string" or raw == "" then return false, "Import payload must be a nonempty JSON string" end
        local decodeOk, payload = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
        if not decodeOk or type(payload) ~= "table" or payload.schema ~= 1 or type(payload.values) ~= "table" then
            return false, "Invalid Krynox configuration payload"
        end
        if payload.library ~= nil and payload.library ~= "KrynoxUI" then return false, "Configuration belongs to another library" end
        if payload.transparencies ~= nil and type(payload.transparencies) ~= "table" then return false, "Invalid transparency map" end
        if payload.appearance ~= nil then
            local appearance = payload.appearance
            if type(appearance) ~= "table" or (appearance.scope ~= "Window" and appearance.scope ~= "Global")
                or not finite(appearance.transparency) or appearance.transparency < 0 or appearance.transparency > 1 then
                return false, "Invalid appearance settings"
            end
            local ok = pcall(validPalette, decodeConfigValue(appearance.tokens))
            if not ok then return false, "Invalid appearance theme tokens" end
        end
        for flag, rawValue in pairs(payload.values) do
            if type(flag) ~= "string" then return false, "Invalid config flag name" end
            local value = decodeConfigValue(rawValue)
            if type(rawValue) == "table" and rawValue.__krynoxType then
                if rawValue.__krynoxType == "Unset" then value = nil
                elseif value == nil or (rawValue.__krynoxType ~= "EnumItem" and rawValue.__krynoxType ~= "Color3") then
                    return false, "Invalid tagged value for " .. flag
                end
            elseif type(rawValue) == "number" and not finite(rawValue) then
                return false, "Non-finite value for " .. flag
            end
            local control = self.window.flags[flag]
            if control and control.ValidateValue and value ~= nil then
                local validValue = pcall(control.ValidateValue, control, value)
                if not validValue then return false, "Invalid value for " .. flag end
            end
        end
        for flag, alpha in pairs(payload.transparencies or {}) do
            if type(flag) ~= "string" or not finite(alpha) or alpha < 0 or alpha > 1 then
                return false, "Invalid transparency value"
            end
        end
        local exists, existsError = self:Exists(normalized)
        if existsError then return false, existsError end
        if exists and overwrite ~= true then return false, "Profile already exists; enable overwrite to replace it" end
        local writeOk, result, detail = pcall(self.adapter.Write, normalized, raw)
        if not writeOk then return false, tostring(result) end
        if result == false then return false, tostring(detail or "Adapter Write returned false") end
        return true
    end
    function manager:Duplicate(sourceName, targetName, overwrite)
        local ok, raw = self:Export(sourceName)
        if not ok then return false, raw end
        return self:Import(targetName, raw, overwrite)
    end
    function manager:GetAutoload()
        if self.window.dead then return false, "Window destroyed" end
        local ok, name = pcall(self.adapter.Read, "__krynox_auto")
        if not ok then return false, tostring(name) end
        if type(name) ~= "string" or name == "" then return true, nil end
        return true, name
    end
    function manager:SaveDefault() return self:Save("default") end
    function manager:LoadDefault() return self:Load("default") end
    return manager
end

function Window:CreateWatermark(config)
    assert(not self.dead, "Window is destroyed")
    config = config or {}
    assert(type(config) == "table", "Watermark config must be a table")
    if self.watermark then self.watermark:Destroy() end
    local box = frame(self.surface, "KrynoxWatermark", UDim2.fromOffset(220, 30), rail)
    box.AnchorPoint = Vector2.new(1, 0)
    box.Position = UDim2.new(1, -12, 0, 12)
    local text = label(box, "WatermarkText", tostring(config.Text or "KrynoxUI"), 1, 12, ink)
    text.AutomaticSize = Enum.AutomaticSize.None
    text.Position = UDim2.fromOffset(10, 0)
    text.Size = UDim2.new(1, -20, 1, 0)
    local watermark = {frame = box, label = text, destroyed = false}
    box.Visible = config.Visible ~= false
    function watermark:SetVisible(visible) if not self.destroyed then box.Visible = visible == true end end
    function watermark:IsVisible() return not self.destroyed and box.Visible end
    function watermark:SetText(value)
        if self.destroyed then return end
        self.label.Text = tostring(value)
    end
    function watermark:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        if self.connection then self.connection:Disconnect(); self.connection = nil end
        if self.frame then self.frame:Destroy() end
        self.frame, self.label = nil, nil
        if self.window then self.window.watermark = nil end
    end
    watermark.window = self
    if config.ShowFPS == true then
        local runService = game:GetService("RunService")
        local elapsed, frames, fps = 0, 0, 0
        local connection = runService.RenderStepped:Connect(function(dt)
            if self.dead or watermark.destroyed then return end
            elapsed, frames = elapsed + dt, frames + 1
            if elapsed >= 0.5 then
                fps = math.floor(frames / elapsed + 0.5)
                text.Text = tostring(config.Text or "KrynoxUI") .. "  |  " .. fps .. " FPS"
                elapsed, frames = 0, 0
            end
        end)
        watermark.connection = connection
    end
    self.watermark = watermark
    return watermark
end

-- ===== SOURCE UNIT: 05_media_layouts.lua =====
-- Media, nested layouts, localization, and capability inventory.

local function registerVisual(section, kind, title, row, handle)
    local record = {kind = kind, title = tostring(title or kind), section = section,
        window = section.window, row = row, handle = handle}
    handle.title = record.title
    handle.section = section
    if kind == "Tooltip" or kind == "ContextMenu" or kind == "InfoIcon" then
        section.window.overlays = section.window.overlays or setmetatable({}, {__mode = "k"})
        section.window.overlays[handle] = true
    end
    table.insert(section.controls, record)
    function handle:SetTitle(value)
        if self.destroyed then return end
        record.title = tostring(value)
        handle.title = record.title
        if handle.heading then handle.heading.Text = record.title end
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    function handle:SetVisible(value)
        if self.destroyed then return end
        local visible = value == true
        if not visible then
            if type(self.Close) == "function" then pcall(self.Close, self)
            elseif self.popup then self.popup.Visible = false end
            local roots = {}
            if self.groupSection then roots[#roots + 1] = self.groupSection end
            for _, nested in ipairs(self.groupSections or {}) do roots[#roots + 1] = nested end
            for _, nested in ipairs(roots) do
                if section.window.dropdown and sectionIsWithin(section.window.dropdown.section, nested) then closeDropdown(section.window) end
                if section.window.capture and sectionIsWithin(section.window.capture.section, nested) then stopCapture(section.window) end
                closeWindowOverlays(section.window, nested)
            end
        end
        row.Visible = visible
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    function handle:SetEnabled(value)
        if self.destroyed then return end
        local enabled = value == true
        self.disabled = not enabled
        local isContainer = kind == "HStack" or kind == "VStack" or kind == "Grid" or kind == "Tabbox"
        if isContainer then
            for _, nested in ipairs(self.groupSections or {}) do nested.disabled = not enabled end
            if self.groupSection then self.groupSection.disabled = not enabled end
        end
        applyDisabledState(row, sectionIsDisabled(section), nil)
        if isContainer and kind == "Tabbox" then
            for _, tab in ipairs(self.tabs or {}) do
                if tab.button then applyDisabledState(tab.button, sectionIsDisabled(section), not enabled) end
            end
        end
        if isContainer then
            for _, nested in ipairs(self.groupSections or {}) do refreshSectionDisabled(nested) end
            if self.groupSection then refreshSectionDisabled(self.groupSection) end
        else
            applyDisabledState(row, sectionIsDisabled(section), not enabled)
            if self.popup then applyDisabledState(self.popup, sectionIsDisabled(section), not enabled) end
        end
    end
    function handle:SetDependencies(dependencies, mode)
        return bindDependencies(handle, dependencies, mode, function() return not handle.destroyed and not section.window.dead end,
            function(visible) handle:SetVisible(visible) end)
    end
    function handle:SetDependency(parentHandle, expectedValue)
        local links = handle:SetDependencies({{Control = parentHandle, Value = expectedValue}}, "All")
        return links[1]
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        if section.window.overlays then section.window.overlays[self] = nil end
        if self.connections then
            for _, connection in ipairs(self.connections) do pcall(function() connection:Disconnect() end) end
            table.clear(self.connections)
        end
        if self.connection then self.connection:Disconnect(); self.connection = nil end
        if self.popup then self.popup:Destroy(); self.popup = nil end
        if self.entries then
            for _, entry in pairs(self.entries) do pcall(function() entry:Destroy() end) end
            table.clear(self.entries)
        end
        if self.rows then table.clear(self.rows) end
        local index = table.find(section.controls, record)
        if index then table.remove(section.controls, index) end
        row:Destroy()
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    handle.connections = handle.connections or {}
    if handle.disabled == true then handle:SetEnabled(false) end
    if sectionIsDisabled(section) then applyDisabledState(row, true, nil) end
    if section.window.theme and KrynoxUI.ApplyThemeToObject then
        KrynoxUI.ApplyThemeToObject(row, section.window.theme)
    end
    return record
end

local function makeNestedSection(window, tab, name, body)
    return {window = window, tab = tab, name = name, controls = {}, body = body,
        collapsed = false, collapsible = false}
end

local function addMedia(section, kind, config)
    assert(type(config) == "table", kind .. " expects a configuration table")
    local w = section.window
    assert(not w.dead, "Window is destroyed")
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, kind, #section.controls + 1, 6)
    local title = tostring(config.Title or kind)
    local heading = label(row, "Title", title, 1, 14, ink)
    heading.Font = Enum.Font.GothamMedium
    local handle = {window = w, destroyed = false, heading = heading, disabled = config.Disabled == true}
    local record = registerVisual(section, kind, title, row, handle)
    if kind == "Image" then
        local image = new("ImageLabel", row, {
            Name = "ContentImage", LayoutOrder = 2,
            Size = UDim2.new(1, 0, 0, math.clamp(tonumber(config.Height) or 160, 48, 720)),
            BackgroundColor3 = field, BorderSizePixel = 0,
            Image = tostring(config.Image or ""), ScaleType = config.ScaleType or Enum.ScaleType.Fit,
            ImageTransparency = math.clamp(tonumber(config.ImageTransparency) or 0, 0, 1),
        })
        handle.image = image
        function handle:SetImage(value)
            assert(not self.destroyed and type(value) == "string", "Image must be an asset URI")
            image.Image = value
        end
        function handle:SetHeight(value)
            assert(not self.destroyed, "Image is destroyed")
            image.Size = UDim2.new(1, 0, 0, math.clamp(tonumber(value) or 160, 48, 720))
        end
    elseif kind == "Video" then
        local video = new("VideoFrame", row, {
            Name = "VideoContent", LayoutOrder = 2,
            Size = UDim2.new(1, 0, 0, math.clamp(tonumber(config.Height) or 180, 64, 720)),
            BackgroundColor3 = field, BorderSizePixel = 0,
            Video = tostring(config.Video or config.Asset or ""),
            Looped = config.Looped == true,
            Volume = math.clamp(tonumber(config.Volume) or 0.5, 0, 10),
        })
        handle.video = video
        function handle:Play() if not self.destroyed then video:Play() end end
        function handle:Pause() if not self.destroyed then video:Pause() end end
        function handle:Stop() if not self.destroyed then video:Pause(); video.TimePosition = 0 end end
        function handle:SetVideo(asset)
            assert(type(asset) == "string", "Video must be an asset URI")
            video:Pause(); video.Video = asset
        end
        if config.AutoPlay == true then task.defer(function() if not handle.destroyed then pcall(function() video:Play() end) end end) end
    elseif kind == "Viewport" then
        local viewport = new("ViewportFrame", row, {
            Name = "ModelViewport", LayoutOrder = 2,
            Size = UDim2.new(1, 0, 0, math.clamp(tonumber(config.Height) or 220, 80, 720)),
            BackgroundColor3 = config.BackgroundColor or field, BorderSizePixel = 0,
            Ambient = config.Ambient or Color3.fromRGB(190, 190, 190),
            LightColor = config.LightColor or Color3.fromRGB(255, 255, 255),
            LightDirection = config.LightDirection or Vector3.new(-1, -1, -1),
        })
        local world = new("WorldModel", viewport, {})
        local camera = new("Camera", viewport, {FieldOfView = math.clamp(tonumber(config.FieldOfView) or 35, 1, 120)})
        viewport.CurrentCamera = camera
        handle.viewport, handle.world, handle.camera = viewport, world, camera
        local function setModel(model)
            for _, child in ipairs(world:GetChildren()) do child:Destroy() end
            if not model then return end
            assert(typeof(model) == "Instance" and (model:IsA("Model") or model:IsA("BasePart")),
                "Viewport Model must be a Model or BasePart")
            local ok, clone = pcall(function() return model:Clone() end)
            if not ok then return nil, tostring(clone) end
            clone.Parent = world
            if clone:IsA("Model") then
                local bounds, size = clone:GetBoundingBox()
                local center = bounds.Position
                local radius = math.max(size.X, size.Y, size.Z, 1)
                local distance = radius / math.tan(math.rad(camera.FieldOfView / 2)) * 0.65
                camera.CFrame = CFrame.lookAt(center + Vector3.new(0, radius * 0.12, distance), center)
            else
                local center = clone.Position
                local radius = math.max(clone.Size.X, clone.Size.Y, clone.Size.Z, 1)
                local distance = radius / math.tan(math.rad(camera.FieldOfView / 2)) * 1.8
                camera.CFrame = CFrame.lookAt(center + Vector3.new(0, 0, distance), center)
            end
            return clone
        end
        handle.SetModel = function(_, model) return setModel(model) end
        function handle:SetCamera(cframe)
            assert(typeof(cframe) == "CFrame", "Camera transform must be a CFrame")
            camera.CFrame = cframe
        end
        function handle:SetFieldOfView(value)
            camera.FieldOfView = math.clamp(tonumber(value) or 35, 1, 120)
        end
        if config.Model then setModel(config.Model) end
    elseif kind == "Code" then
        local height = math.clamp(tonumber(config.Height) or 180, 72, 720)
        local gutterWidth = config.ShowLineNumbers == true and 34 or 0
        local editor = frame(row, "CodeEditor", UDim2.new(1, 0, 0, height), config.BackgroundColor or field)
        editor.LayoutOrder = 2
        editor.ClipsDescendants = true
        local code = new("TextBox", editor, {
            Name = "CodeContent", LayoutOrder = 2,
            Position = UDim2.fromOffset(gutterWidth, 0),
            Size = UDim2.new(1, -gutterWidth, 1, 0),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Font = Enum.Font.Code, TextSize = math.clamp(tonumber(config.TextSize) or 13, 9, 24),
            TextColor3 = config.TextColor or ink, PlaceholderColor3 = muted,
            Text = tostring(config.Code or config.Content or ""),
            PlaceholderText = tostring(config.Placeholder or ""),
            ClearTextOnFocus = false, MultiLine = true, TextWrapped = config.Wrap == true,
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
            TextEditable = config.Editable == true, Selectable = true,
        })
        code:SetAttribute("KrynoxEditable", config.Editable == true)
        pad(code, 8, 8)
        handle.code, handle.editor = code, editor
        function handle:GetCode() if not self.destroyed then return code.Text end end
        function handle:SetCode(value) assert(not self.destroyed and type(value) == "string", "Code must be a string"); code.Text = value end
        function handle:SetEditable(value) assert(not self.destroyed, "Code viewer is destroyed"); code.TextEditable = value == true; code:SetAttribute("KrynoxEditable", code.TextEditable) end
        handle.connections[#handle.connections + 1] = code.FocusLost:Connect(function(enterPressed)
            invoke(config.Callback, code.Text, enterPressed)
        end)
        if config.ShowLineNumbers then
            local gutter = label(editor, "LineNumbers", "", 1, 11, muted)
            gutter.Font = Enum.Font.Code
            gutter.Position = UDim2.fromOffset(4, 8)
            gutter.Size = UDim2.new(0, 26, 1, -16)
            gutter.AutomaticSize = Enum.AutomaticSize.None
            gutter.TextXAlignment = Enum.TextXAlignment.Right
            gutter.TextYAlignment = Enum.TextYAlignment.Top
            local function updateLines()
                local count = select(2, code.Text:gsub("\n", "")) + 1
                local lines = {}
                for i = 1, count do lines[i] = tostring(i) end
                gutter.Text = table.concat(lines, "\n")
            end
            updateLines()
            handle.connections[#handle.connections + 1] = code:GetPropertyChangedSignal("Text"):Connect(updateLines)
        end
    end
    if w.theme and KrynoxUI.ApplyThemeToObject then KrynoxUI.ApplyThemeToObject(row, w.theme) end
    if handle.disabled == true then handle:SetEnabled(false) end
    if sectionIsDisabled(section) then applyDisabledState(row, true, nil) end
    return handle
end

Section.AddImage = function(section, config) return addMedia(section, "Image", config) end
Section.AddVideo = function(section, config) return addMedia(section, "Video", config) end
Section.AddViewport = function(section, config) return addMedia(section, "Viewport", config) end
Section.AddCode = function(section, config) return addMedia(section, "Code", config) end
Section.AddCodeBlock = Section.AddCode

local function addTooltip(section, config)
    config = config or {}
    assert(type(config) == "table" and type(config.Text or config.Content) == "string", "Tooltip requires Text")
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, "Tooltip", #section.controls + 1, 2)
    local trigger = button(row, "TooltipTrigger", tostring(config.Title or "ⓘ  Info"), 1)
    trigger.Size = UDim2.new(1, 0, 0, 34)
    local popup = frame(section.window.surface, "TooltipPopup", UDim2.fromOffset(240, 0), rail)
    popup.Visible = false
    popup.ZIndex = 80
    popup.AutomaticSize = Enum.AutomaticSize.Y
    pad(popup, 10, 8)
    local text = label(popup, "TooltipText", tostring(config.Text or config.Content), 1, 13, ink)
    text.ZIndex = 81
    text.Size = UDim2.new(1, 0, 0, 0)
    local function show()
        if section.window.dead or not trigger.Active or sectionIsDisabled(section) then return end
        local surfaceSize = section.window.surface.AbsoluteSize
        local width = 240
        local x = math.clamp(trigger.AbsolutePosition.X, 0, math.max(0, surfaceSize.X - width))
        local y = trigger.AbsolutePosition.Y + trigger.AbsoluteSize.Y + 4
        if y + popup.AbsoluteSize.Y > surfaceSize.Y then y = math.max(0, trigger.AbsolutePosition.Y - popup.AbsoluteSize.Y - 4) end
        popup.Position = UDim2.fromOffset(x, y)
        popup.Visible = true
        animateScale(popup, 0.98)
    end
    local function hide() popup.Visible = false end
    local handle = {window = section.window, popup = popup, trigger = trigger, heading = trigger,
        disabled = config.Disabled == true}
    local record = registerVisual(section, "Tooltip", config.Title or "Tooltip", row, handle)
    handle.connections[#handle.connections + 1] = trigger.MouseEnter:Connect(show)
    handle.connections[#handle.connections + 1] = trigger.MouseLeave:Connect(function()
        if not section.window.input.TouchEnabled then hide() end
    end)
    local function toggleTooltip()
        if popup.Visible then hide() else show() end
    end
    buttonActions[trigger] = toggleTooltip
    handle.connections[#handle.connections + 1] = trigger.Activated:Connect(toggleTooltip)
    function handle:SetText(value)
        assert(not self.destroyed, "Tooltip is destroyed")
        text.Text = tostring(value)
    end
    return handle
end
Section.AddTooltip = addTooltip

local function addContextMenu(section, config)
    config = config or {}
    assert(type(config.Options) == "table", "ContextMenu requires Options")
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, "ContextMenu", #section.controls + 1, 4)
    local trigger = button(row, "ContextMenuTrigger", tostring(config.Title or "Actions  ⋯"), 1)
    trigger.Size = UDim2.new(1, 0, 0, 36)
    local popup = frame(section.window.surface, "ContextMenuPopup", UDim2.fromOffset(210, 0), rail)
    popup.Visible = false
    popup.ZIndex = 90
    popup.AutomaticSize = Enum.AutomaticSize.Y
    pad(popup, 6, 6)
    list(popup, 3)
    local handle = {window = section.window, popup = popup, trigger = trigger, heading = trigger,
        options = {}, disabled = config.Disabled == true}
    local priorFocus
    local function close()
        popup.Visible = false
        if section.window.contextMenu == handle then section.window.contextMenu = nil end
        if priorFocus and priorFocus.Parent and section.window.gui then section.window.gui.SelectedObject = priorFocus end
        priorFocus = nil
    end
    local function open()
        if section.window.dropdown then closeDropdown(section.window) end
        local surfaceSize = section.window.surface.AbsoluteSize
        local width = 210
        local x = math.clamp(trigger.AbsolutePosition.X, 0, math.max(0, surfaceSize.X - width))
        local y = trigger.AbsolutePosition.Y + trigger.AbsoluteSize.Y + 3
        if y + popup.AbsoluteSize.Y > surfaceSize.Y then y = math.max(0, trigger.AbsolutePosition.Y - popup.AbsoluteSize.Y - 3) end
        popup.Position = UDim2.fromOffset(x, y)
        popup.Visible = true
        priorFocus = section.window.gui.SelectedObject
        section.window.contextMenu = handle
        if handle.options[1] then section.window.gui.SelectedObject = handle.options[1] end
    end
    local function toggleMenu() if popup.Visible then close() else open() end end
    buttonActions[trigger] = toggleMenu
    handle.connections = handle.connections or {}
    handle.connections[#handle.connections + 1] = trigger.Activated:Connect(toggleMenu)
    handle.connections[#handle.connections + 1] = section.window.input.InputBegan:Connect(function(input)
        if not popup.Visible or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then return end
        local point = Vector2.new(input.Position.X, input.Position.Y)
        local function inside(gui)
            local pos, size = gui.AbsolutePosition, gui.AbsoluteSize
            return point.X >= pos.X and point.X <= pos.X + size.X and point.Y >= pos.Y and point.Y <= pos.Y + size.Y
        end
        if not inside(popup) and not inside(trigger) then close() end
    end)
    for index, option in ipairs(config.Options) do
        assert(type(option) == "table" and type(option.Title or option.Name) == "string"
            and (option.Callback == nil or type(option.Callback) == "function"), "Context menu option needs Title and a valid Callback")
        local selectedOption = option
        local item = button(popup, "ContextAction", tostring(selectedOption.Title or selectedOption.Name), index, function()
            close(); invoke(selectedOption.Callback, handle)
        end)
        item.ZIndex = 91
        if handle.disabled then applyDisabledState(item, nil, true) end
        if sectionIsDisabled(section) then applyDisabledState(item, true, nil) end
        if option.Disabled == true then item:SetAttribute("KrynoxEnabled", false); item.Active = false; item.Selectable = false; item.AutoButtonColor = false; item.TextTransparency = 0.5; buttonActions[item] = nil end
        handle.options[#handle.options + 1] = item
    end
    registerVisual(section, "ContextMenu", config.Title or "Context Menu", row, handle)
    function handle:SetOptions(options)
        assert(not self.destroyed and type(options) == "table", "A live context menu and options table are required")
        for _, item in ipairs(handle.options) do item:Destroy() end
        table.clear(handle.options)
        for index, option in ipairs(options) do
            assert(type(option) == "table" and type(option.Title or option.Name) == "string"
            and (option.Callback == nil or type(option.Callback) == "function"), "Context menu option needs Title and a valid Callback")
            local selectedOption = option
            local item = button(popup, "ContextAction", tostring(selectedOption.Title or selectedOption.Name), index, function()
                close(); invoke(selectedOption.Callback, handle)
            end)
            item.ZIndex = 91
            if handle.disabled then applyDisabledState(item, nil, true) end
            if sectionIsDisabled(section) then applyDisabledState(item, true, nil) end
            if selectedOption.Disabled == true then item:SetAttribute("KrynoxEnabled", false); item.Active = false; item.Selectable = false; item.AutoButtonColor = false; item.TextTransparency = 0.5; buttonActions[item] = nil end
            handle.options[#handle.options + 1] = item
        end
    end
    function handle:Open() open() end
    function handle:Close() close() end
    return handle
end
Section.AddContextMenu = addContextMenu

local function addLayout(section, kind, config)
    config = config or {}
    assert(type(config) == "table", "Layout config must be a table")
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, kind, #section.controls + 1, tonumber(config.Gap) or 8)
    row.Name = kind .. "Container"
    local layout = row:FindFirstChildOfClass("UIListLayout")
    if layout then layout:Destroy() end
    local columns = math.clamp(math.floor(tonumber(config.Columns) or 2), 1, 6)
    local layoutConnections = {}
    if kind == "Grid" then
        row.AutomaticSize = Enum.AutomaticSize.None
        local grid = new("UIGridLayout", row, {
            SortOrder = Enum.SortOrder.LayoutOrder,
            CellPadding = UDim2.fromOffset(tonumber(config.Gap) or 8, tonumber(config.Gap) or 8),
            CellSize = config.CellSize or UDim2.new(1 / columns, -8, 0, tonumber(config.CellHeight) or 78),
        })
        row.AutomaticSize = Enum.AutomaticSize.Y
        local layoutConnection = grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            if not row.Parent then return end
            row.Size = UDim2.new(1, 0, 0, grid.AbsoluteContentSize.Y)
        end)
        table.insert(layoutConnections, layoutConnection)
    else
        new("UIListLayout", row, {
            SortOrder = Enum.SortOrder.LayoutOrder,
            FillDirection = kind == "HStack" and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
            Padding = UDim.new(0, tonumber(config.Gap) or 8),
            HorizontalAlignment = config.HorizontalAlignment or Enum.HorizontalAlignment.Left,
            VerticalAlignment = config.VerticalAlignment or Enum.VerticalAlignment.Top,
        })
    end
    local nested = makeNestedSection(section.window, section.tab, section.name .. " / " .. kind, row)
    nested.tabbox, nested.tabboxTab = section.tabbox, section.tabboxTab
    nested.groupParent = section
    local handle = {window = section.window, body = row, nested = nested, kind = kind, connections = layoutConnections,
        destroyed = false, disabled = config.Disabled == true}
    handle.groupSections = {nested}
    local record = registerVisual(section, kind, config.Title or kind, row, handle)
    local addMethods = {"Button", "Toggle", "Checkbox", "Input", "NumberInput", "Slider", "RangeSlider",
        "Dropdown", "MultiDropdown", "MultiSelect", "Keybind", "ColorPicker", "Paragraph",
        "Label", "Divider", "Spacer", "ProgressBar", "Tag", "Badge", "Groupbox", "Image", "Video",
        "Viewport", "Code", "CodeBlock", "Tooltip", "ContextMenu", "RadioGroup", "Radio", "TextArea",
        "MultilineInput", "Table", "DataTable", "Stat", "Card", "PlayerList", "SegmentedControl",
        "ThemeSelector", "LocaleSelector", "CopyButton", "Copy", "SearchableDropdown", "ToggleSwitch"}
    local function addChild(method, cfg)
        assert(not handle.destroyed and not section.window.dead, "Layout is destroyed")
        local fn = Section["Add" .. method]
        assert(type(fn) == "function", "Unsupported layout control: " .. method)
        local child = fn(nested, cfg or {})
        local childRecord = nested.controls[#nested.controls]
        if childRecord and childRecord.row then
            if kind == "HStack" then
                childRecord.row.Size = config.ItemSize or UDim2.new(0.5, -4, 0, 0)
            elseif kind == "Grid" then
                childRecord.row.Size = config.CellSize or UDim2.new(1 / columns, -8, 0, tonumber(config.CellHeight) or 78)
            else
                childRecord.row.Size = UDim2.new(1, 0, 0, 0)
            end
        end
        return child
    end
    for _, method in ipairs(addMethods) do
        local methodName = method
        handle["Add" .. methodName] = function(_, cfg) return addChild(methodName, cfg) end
    end
    function handle:AddSection(title)
        local body = stack(row, "Subsection", #nested.controls + 1, 6)
        local heading = label(body, "SubsectionTitle", tostring(title or "Section"), 1, 14, accent)
        heading.Font = Enum.Font.GothamBold
        local sub = makeNestedSection(section.window, section.tab, nested.name .. " / " .. tostring(title), body)
        sub.tabbox, sub.tabboxTab = nested.tabbox, nested.tabboxTab
        sub.groupParent = nested
        sub.disabled = handle.disabled == true
        table.insert(handle.groupSections, sub)
        local proxy = setmetatable(sub, {__index = Section})
        return proxy
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        if section.window.overlays then section.window.overlays[self] = nil end
        for _, connection in ipairs(self.connections or {}) do pcall(function() connection:Disconnect() end) end
        if self.connections then table.clear(self.connections) end
        for _, group in ipairs(self.groupSections) do
            for _, child in ipairs(table.clone(group.controls)) do
                if child.handle and child.handle.Destroy then child.handle:Destroy()
                elseif child.row then child.row:Destroy() end
            end
            group.dead = true
            table.clear(group.controls)
        end
        row:Destroy()
        local index = table.find(section.controls, record)
        if index then table.remove(section.controls, index) end
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    return handle
end
Section.AddHStack = function(section, config) return addLayout(section, "HStack", config) end
Section.AddVStack = function(section, config) return addLayout(section, "VStack", config) end
Section.AddGrid = function(section, config) return addLayout(section, "Grid", config) end
Section.AddPanel = Section.AddGroupbox

local function addTabbox(section, config)
    config = config or {}
    assert(type(config) == "table", "Tabbox config must be a table")
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, "Tabbox", #section.controls + 1, 6)
    local title = tostring(config.Title or "")
    local heading = title ~= "" and label(row, "TabboxTitle", title, 1, 14, ink) or nil
    local nav = scroll(row, "TabboxNavigation")
    nav.Size = UDim2.new(1, 0, 0, 36)
    nav.AutomaticCanvasSize = Enum.AutomaticSize.X
    nav.ScrollingDirection = Enum.ScrollingDirection.X
    nav.ScrollBarThickness = 0
    nav.BackgroundColor3, nav.BackgroundTransparency = rail, 0
    local navLayout = new("UIListLayout", nav, {FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3)})
    local pages = frame(row, "TabboxPages", UDim2.new(1, 0, 0, 0))
    pages.AutomaticSize = Enum.AutomaticSize.Y
    local handle = {window = section.window, tabs = {}, groupSections = {}, destroyed = false,
        disabled = config.Disabled == true}
    local record = registerVisual(section, "Tabbox", title ~= "" and title or "Tabbox", row, handle)
    local function select(tab)
        if handle.destroyed then return end
        for _, item in ipairs(handle.tabs) do
            item.page.Visible = item == tab
            item.button.BackgroundTransparency = item == tab and 0 or 1
            item.button.TextColor3 = item == tab and ink or muted
        end
        handle.active = tab
    end
    function handle:AddTab(name, icon)
        assert(not self.destroyed and type(name) == "string" and name ~= "", "Tabbox tab requires a name")
        local tab = {name = name}
        tab.button = button(nav, "TabboxTab", (icon and tostring(icon) .. "  " or "") .. name, #self.tabs + 1, function() select(tab) end)
        tab.button.Size = UDim2.new(0, math.max(76, #name * 9 + 24), 1, 0)
        tab.button.TextXAlignment = Enum.TextXAlignment.Center
        tab.button.BackgroundTransparency = 1
        if handle.disabled then applyDisabledState(tab.button, sectionIsDisabled(section), true) end
        tab.page = stack(pages, "TabboxPage", #self.tabs + 1, 8)
        tab.page.Visible = false
        local nested = makeNestedSection(section.window, section.tab, section.name .. " / " .. name, tab.page)
        nested.tabbox, nested.tabboxTab = handle, tab
        nested.groupParent = section
        nested.disabled = handle.disabled == true
        tab.section = nested
        table.insert(self.tabs, tab)
        table.insert(self.groupSections, nested)
        if #self.tabs == 1 then select(tab) end
        local proxy = setmetatable(nested, {__index = Section})
        proxy.Tabbox = self
        return proxy
    end
    function handle:Select(name)
        for _, tab in ipairs(self.tabs) do
            if tab.name == name then
                if sectionIsDisabled(tab.section) or self.disabled then return false end
                select(tab)
                return true
            end
        end
        return false
    end
    function handle:GetTabs()
        local names = {}; for i, tab in ipairs(self.tabs) do names[i] = tab.name end; return names
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        if section.window.overlays then section.window.overlays[self] = nil end
        for _, connection in ipairs(self.connections or {}) do pcall(function() connection:Disconnect() end) end
        if self.connections then table.clear(self.connections) end
        for _, group in ipairs(self.groupSections) do
            for _, child in ipairs(table.clone(group.controls)) do
                if child.handle and child.handle.Destroy then child.handle:Destroy() end
            end
            group.dead = true
            table.clear(group.controls)
        end
        row:Destroy()
        local index = table.find(section.controls, record)
        if index then table.remove(section.controls, index) end
        table.clear(self.tabs); table.clear(self.groupSections)
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    if type(config.Tabs) == "table" then
        for _, item in ipairs(config.Tabs) do
            local page = handle:AddTab(item.Name or item.Title, item.Icon)
            if type(item.Build) == "function" then invoke(item.Build, page) end
        end
    end
    return handle
end
Section.AddTabbox = addTabbox
Section.AddTabBox = addTabbox
Section.AddSubtabs = addTabbox

-- Common aliases found across the reference APIs.
Section.AddSwitch = Section.AddToggle
Section.AddTextBox = Section.AddInput
Section.AddTextbox = Section.AddInput
Section.AddKeyPicker = Section.AddKeybind
Section.AddColorPicker = Section.AddColorPicker
Section.AddSelect = Section.AddDropdown
Section.AddSeparator = Section.AddDivider
Section.AddProgress = Section.AddProgressBar
Section.AddImagePreview = Section.AddImage
Section.AddVideoPlayer = Section.AddVideo
Section.AddViewportFrame = Section.AddViewport
Section.AddCodeViewer = Section.AddCode

local locales = {
    en = {Search = "Search", SearchHint = "Control, section, or tab name", EmptyControls = "No controls yet", Active = "On", Inactive = "Off", Back = "Back", NoResults = "No controls found", Settings = "Settings"},
    id = {Search = "Cari", SearchHint = "Nama kontrol, bagian, atau tab", EmptyControls = "Belum ada kontrol", Active = "Aktif", Inactive = "Nonaktif", Back = "Kembali", NoResults = "Kontrol tidak ditemukan", Settings = "Pengaturan"},
}
KrynoxUI.Locales = locales
KrynoxUI.CurrentLocale = "en"
function KrynoxUI:RegisterLocale(name, dictionary)
    assert(type(name) == "string" and name ~= "" and type(dictionary) == "table", "Locale requires a name and dictionary")
    locales[name] = table.clone(dictionary)
    return true
end
function KrynoxUI:Translate(key, fallback)
    local active = locales[self.CurrentLocale] or {}
    local english = locales.en or {}
    return active[key] or english[key] or fallback or key
end
function KrynoxUI:SetLocale(name)
    assert(locales[name], "Unknown locale: " .. tostring(name))
    self.CurrentLocale = name
    for _, window in ipairs(windows) do
        if window.findButton and window.bounds then layout(window) end
        for _, tab in ipairs(window.tabs) do
            for _, section in ipairs(tab.sections) do
                for _, record in ipairs(section.controls) do
                    if record.kind == "Toggle" and record.paint then record.paint() end
                end
            end
        end
        if window.searchView then
            window.searchInput.PlaceholderText = self:Translate("SearchHint")
            if window.refreshSearch then window.refreshSearch() end
            local header = window.searchView:FindFirstChild("Header")
            local title = header and header:FindFirstChild("Title")
            if title then title.Text = self:Translate("Search", "Search controls") end
            local back = header and header:FindFirstChild("Back")
            if back then back.Text = self:Translate("Back", "Back") end
        end
    end
    return true
end

function Section:AddThemeSelector(config)
    config = config or {}
    local names = KrynoxUI:GetThemes()
    local scoped = config.Scope == "Window" or config.PerWindow == true
    if scoped then table.insert(names, "Global") end
    local current = config.Default or (scoped and (self.window.themeName or "Global")) or KrynoxUI.CurrentTheme or "Krynox"
    return self:AddDropdown({Title = config.Title or "Theme", Options = names, Default = current,
        Flag = config.Flag, Callback = function(value)
            if value then
                if scoped then
                    if value == "Global" then self.window:UseGlobalTheme() else self.window:SetTheme(value) end
                else
                    KrynoxUI:SetTheme(value)
                end
            end
            invoke(config.Callback, value)
        end})
end

function Section:AddLocaleSelector(config)
    config = config or {}
    local names = {}; for name in pairs(locales) do names[#names + 1] = name end; table.sort(names)
    return self:AddDropdown({Title = config.Title or "Language", Options = names,
        Default = config.Default or KrynoxUI.CurrentLocale, Flag = config.Flag,
        Callback = function(value) if value then KrynoxUI:SetLocale(value) end; invoke(config.Callback, value) end})
end

function Window:CreateInterfaceManager(adapter)
    assert(not self.dead and type(adapter) == "table", "InterfaceManager requires a live window and adapter")
    assert(type(adapter.Write) == "function" and type(adapter.Read) == "function", "Interface adapter requires Write and Read")
    local manager = {window = self, adapter = adapter}
    function manager:Save(name)
        if self.window.dead then return false, "Window destroyed" end
        local data = game:GetService("HttpService"):JSONEncode({schema = 1,
            size = {x = self.window.panel.AbsoluteSize.X, y = self.window.panel.AbsoluteSize.Y},
            visible = self.window:IsVisible(), locale = KrynoxUI.CurrentLocale})
        local ok, result, detail = pcall(self.adapter.Write, tostring(name or "interface"), data)
        if not ok then return false, tostring(result) end
        if result == false then return false, tostring(detail or "Adapter Write returned false") end
        return true
    end
    function manager:Load(name)
        if self.window.dead then return false, "Window destroyed" end
        local ok, raw = pcall(self.adapter.Read, tostring(name or "interface"))
        if not ok or type(raw) ~= "string" then return false, tostring(raw or "Read did not return text") end
        local decodedOk, data = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
        if not decodedOk or type(data) ~= "table" or data.schema ~= 1 then return false, "Invalid interface configuration" end
        if type(data.size) == "table" and finite(data.size.x) and finite(data.size.y) then
            if data.size.x <= 0 or data.size.y <= 0 then return false, "Invalid stored window size" end
            self.window:SetSize(Vector2.new(data.size.x, data.size.y))
        end
        if type(data.locale) == "string" and locales[data.locale] then KrynoxUI:SetLocale(data.locale) end
        if type(data.visible) == "boolean" then self.window:SetVisible(data.visible) end
        return true
    end
    return manager
end

function Window:BuildSettingsTab(config)
    config = config or {}
    local tab = self:AddTab({Name = config.Name or KrynoxUI:Translate("Settings", "Settings"), Icon = config.Icon or "settings"})
    local general = tab:AddSection(config.SectionTitle or "Interface")
    general:AddThemeSelector({Title = config.ThemeTitle or "Theme"})
    general:AddLocaleSelector({Title = config.LocaleTitle or "Language"})
    general:AddButton({Title = "Center window", Callback = function() self:Center() end})
    general:AddButton({Title = "Restore window", Callback = function() self:Restore() end})
    return tab
end

function KrynoxUI:GetCapabilities()
    return {
        Core = {"Window", "MultipleWindows", "Tabs", "Sections", "Search", "CommandPalette", "Dialog", "Notification",
            "TabGroups", "TabFilter", "HeaderActions", "Maximize", "NotificationQueue", "ResponsiveLayout",
            "KeyboardNavigation", "WindowPosition", "WindowSubtitle", "WindowBackground", "WindowTransparency", "ToggleUI", "OnDestroy", "ResponsiveSectionColumns"},
        Controls = {"Button", "Toggle", "Switch", "Checkbox", "Input", "TextBox", "NumberInput", "Slider",
            "RangeSlider", "Dropdown", "SearchableDropdown", "MultiSelect", "Keybind", "ColorPicker", "ColorPickerAlpha",
            "RainbowColorPicker", "Paragraph", "Label", "Divider", "Spacer", "ProgressBar", "Tag", "Badge", "Image",
            "Video", "Viewport", "Code", "Tooltip", "InfoIcon", "ContextMenu", "RichText", "LoadingIndicator",
            "SearchBar", "CopyButton", "BounceMicroInteraction", "RadioGroup", "SegmentedControl", "TextArea",
            "DataTable", "Stat", "Card", "PlayerList"},
        Layouts = {"Groupbox", "DependencyBox", "HStack", "VStack", "Grid", "Tabbox", "Subtabs"},
        Managers = {"ThemeManager", "ThemeEditor", "ConfigManager", "ConfigPanel", "InterfaceManager", "Localization",
            "Watermark", "KeybindList", "PerWindowThemes"},
        Appearance = {"SemanticColorTokens", "ThemePresets", "CustomThemeTokens", "BackgroundImage", "IconRegistry", "PanelTransparency", "BrandLogo"},
        Adapters = {"RobloxNative", "OptionalExecutorFilesystem", "PotassiumFilesystem", "ClipboardAdapter"},
        Status = {
            Complete = {"ConfigProfilesCRUD", "KeybindList", "NotificationQueue"},
            Partial = {"CommandPalette", "CommandRegistry", "SearchableDropdown", "SegmentedControl", "GUIParentResolver",
                "DataTable", "ThemeEditor", "ConfigPanel", "SemanticColorTokens", "Watermark", "PlayerList", "CodeViewer"},
            Experimental = {"CoreGuiParenting", "GetHuiParenting"},
            Unavailable = {"VirtualizedDataTable", "LuauSyntaxHighlighter", "GamepadNavigation", "NestedContextMenu"},
        },
    }
end

-- ===== SOURCE UNIT: 06_adapters.lua =====
local function managerFilesystem(root)
    root = tostring(root or "KrynoxUI")
    assert(root ~= "" and not root:find("..", 1, true) and root:sub(1, 1) ~= "/" and root:sub(1, 1) ~= "\\"
        and not root:find("//", 1, true) and root:sub(-1) ~= "/", "Invalid filesystem root")
    assert(root:match("^[%w_/%-]+$"), "Filesystem root may contain only letters, digits, underscore, dash and slash")
    local function safe(name)
        assert(type(name) == "string" and name:match("^[%w _%-]+$") and #name <= 48, "Invalid config name")
        return name
    end
    local function ensure()
        local isFolder = runtimeFunction("isfolder")
        local makeFolder = runtimeFunction("makefolder")
        if not makeFolder then
            if isFolder and isFolder(root) then return end
            error("makefolder is unavailable", 2)
        end
        local current = ""
        for segment in root:gmatch("[^/]+") do
            current = current == "" and segment or (current .. "/" .. segment)
            local exists = false
            if isFolder then
                local ok, result = pcall(isFolder, current)
                exists = ok and result == true
            end
            if not exists then
                local ok, err = pcall(makeFolder, current)
                if not ok then
                    local confirmed = false
                    if isFolder then
                        local checkOk, result = pcall(isFolder, current)
                        confirmed = checkOk and result == true
                    end
                    if not confirmed then error(err, 2) end
                end
            end
        end
    end
    local adapter = {
        Name = "Filesystem",
        Root = root,
        Ensure = ensure,
        ResolveAsset = function(path)
            assert(type(path) == "string", "Asset path must be a string")
            local getAsset = runtimeFunction("getcustomasset")
            if getAsset then
                local ok, asset = pcall(getAsset, path)
                if ok and type(asset) == "string" then return asset end
            end
            return path
        end,
        Write = function(name, data)
            local write = runtimeFunction("writefile")
            assert(write, "writefile is unavailable")
            assert(type(data) == "string", "Configuration payload must be a string")
            ensure(); write(root .. "/" .. safe(name) .. ".json", data)
        end,
        Read = function(name)
            local read = runtimeFunction("readfile")
            assert(read, "readfile is unavailable")
            return read(root .. "/" .. safe(name) .. ".json")
        end,
        Exists = function(name)
            local isFile = runtimeFunction("isfile")
            if not isFile then return nil end
            local path = root .. "/" .. safe(name) .. ".json"
            local ok, result = pcall(isFile, path)
            if not ok then error(result, 2) end
            return result == true
        end,
        List = function()
            local listFiles = runtimeFunction("listfiles")
            assert(listFiles, "listfiles is unavailable")
            ensure()

            local ok, paths = pcall(listFiles, root)
            if not ok then error(paths, 2) end
            assert(type(paths) == "table", "listfiles must return an array")

            local isFile = runtimeFunction("isfile")
            local found, names = {}, {}
            for _, item in ipairs(paths) do
                if type(item) == "string" then
                    local normalized = item:gsub("\\", "/")
                    local base = normalized:match("([^/]+)$")
                    local name = base and base:match("^(.-)%.json$")
                    if name and name ~= "" and not found[name] then
                        local candidate = root .. "/" .. name .. ".json"
                        local isConfig = true
                        if isFile then
                            local checkOk, result = pcall(isFile, candidate)
                            isConfig = checkOk and result == true
                        end
                        if isConfig then
                            local validName = pcall(safe, name)
                            if validName then
                                found[name] = true
                                names[#names + 1] = name
                            end
                        end
                    end
                end
            end
            table.sort(names, function(a, b) return a:lower() < b:lower() end)
            return names
        end,
        Delete = function(name)
            local deleteFile = runtimeFunction("delfile")
            assert(deleteFile, "delfile is unavailable")
            local path = root .. "/" .. safe(name) .. ".json"
            local isFile = runtimeFunction("isfile")
            if isFile then
                local checkOk, exists = pcall(isFile, path)
                if not checkOk then error(exists, 2) end
                if not exists then return true end
            end
            local ok, err = pcall(deleteFile, path)
            if not ok then error(err, 2) end
            return true
        end,
    }
    return adapter
end
KrynoxUI.CreateFilesystemAdapter = managerFilesystem
KrynoxUI.CreateUNCFilesystemAdapter = managerFilesystem

function KrynoxUI.CreatePotassiumAdapter(root)
    local adapter = managerFilesystem(root)
    adapter.Name = "Potassium"
    adapter.Copy = function(text)
        local writer = runtimeFunction("setclipboard") or runtimeFunction("toclipboard")
        if not writer then return false, "Potassium clipboard API is unavailable" end
        local ok, err = pcall(writer, tostring(text or ""))
        if not ok then return false, tostring(err) end
        return true
    end
    adapter.GetCapabilities = function()
        local names = {"readfile", "writefile", "appendfile", "listfiles", "makefolder",
            "isfile", "isfolder", "delfile", "getcustomasset", "setclipboard", "toclipboard"}
        local result = {}
        for _, name in ipairs(names) do result[name] = runtimeFunction(name) ~= nil end
        result.FolderSupport = result.makefolder or result.isfolder
        result.Filesystem = result.readfile and result.writefile and result.FolderSupport
        result.List = result.listfiles == true
        result.Delete = result.delfile == true
        result.Clipboard = result.setclipboard or result.toclipboard
        result.AssetResolver = result.getcustomasset == true
        return result
    end
    return adapter
end

function Window:CreatePotassiumConfigManager(root)
    assert(not self.dead, "Window is destroyed")
    local adapter = KrynoxUI.CreatePotassiumAdapter(root)
    local ok, err = pcall(adapter.Ensure)
    if not ok then return nil, tostring(err) end
    return KrynoxUI:CreateConfigManager(self, adapter), adapter
end

-- ===== SOURCE UNIT: 06_advanced_widgets.lua =====
-- Additional widgets: radio groups, multiline text, data tables, statistics and cards.
local function addRadioGroup(section, config)
    config = config or {}
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    assert(type(config.Options) == "table" and #config.Options > 0, "RadioGroup requires Options")
    assert(type(config.Title) == "string", "RadioGroup requires Title")
    assert(config.Callback == nil or type(config.Callback) == "function", "RadioGroup Callback must be a function")
    local w = section.window
    local flag = config.Flag
    if flag ~= nil then assert(type(flag) == "string" and flag ~= "" and not w.flags[flag], "Flag must be unique") end
    local row = stack(section.body, "RadioGroup", #section.controls + 1, 5)
    local heading = label(row, "Title", config.Title, 1, 14, ink)
    local horizontal = config.Layout == "Horizontal"
    local choices = horizontal and scroll(row, "Choices") or frame(row, "Choices", UDim2.new(1, 0, 0, 0))
    if horizontal then
        choices.Size = UDim2.new(1, 0, 0, 40)
        choices.AutomaticCanvasSize = Enum.AutomaticSize.X
        choices.ScrollingDirection = Enum.ScrollingDirection.X
        choices.ScrollBarThickness = 0
    else
        choices.AutomaticSize = Enum.AutomaticSize.Y
    end
    new("UIListLayout", choices, {FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5)})
    local options, buttons = optionList(config.Options), {}
    local value = config.Default
    if not table.find(options, value) then value = options[1] end
    local handle = {window = w, section = section, destroyed = false, listeners = {}, title = config.Title,
        heading = heading, disabled = config.Disabled == true}
    local record
    local function paint()
        local colors = w.theme or defaultPalette
        for option, b in pairs(buttons) do
            local active = option == value
            b.BackgroundColor3 = active and colors.Accent or colors.Field
            b.TextColor3 = active and colors.Background or colors.Text
        end
    end
    local function set(nextValue, silent)
        assert(not handle.destroyed and not w.dead, "RadioGroup is destroyed")
        assert(table.find(options, nextValue), "RadioGroup value is not an available option")
        if value == nextValue then return end
        value = nextValue; paint()
        if not silent then
            invoke(config.Callback, value)
            local listeners = table.clone(handle.listeners)
            for _, listener in ipairs(listeners) do
                if handle.destroyed or w.dead then break end
                if listener.Connected then invoke(listener.fn, value) end
            end
        end
    end
    for i, option in ipairs(options) do
        local selectedOption = option
        local b = button(choices, "RadioOption", selectedOption, i, function() set(selectedOption) end)
        if horizontal then b.Size = UDim2.new(0, math.max(90, #option * 9 + 24), 0, 36) end
        buttons[option] = b
    end
    function handle:GetValue()
        if self.destroyed or w.dead then return nil end
        return value
    end
    function handle:ValidateValue(v) assert(table.find(options, v), "Unknown option") end
    function handle:SetValue(nextValue) return set(nextValue) end
    function handle:SetTitle(nextTitle)
        assert(not self.destroyed and not w.dead and type(nextTitle) == "string", "RadioGroup is destroyed or title is invalid")
        self.title, heading.Text = nextTitle, nextTitle
        if w.refreshSearch then w.refreshSearch() end
    end
    function handle:SetVisible(visible)
        assert(not self.destroyed and not w.dead, "RadioGroup is destroyed")
        row.Visible = visible == true
    end
    function handle:SetDependencies(dependencies, mode)
        assert(not self.destroyed and not w.dead, "RadioGroup is destroyed")
        return bindDependencies(self, dependencies, mode, function() return not self.destroyed and not w.dead end,
            function(visible) row.Visible = visible end)
    end
    function handle:SetDependency(parentHandle, expectedValue)
        local links = self:SetDependencies({{Control = parentHandle, Value = expectedValue}}, "All")
        return links[1]
    end
    function handle:OnChanged(fn)
        assert(not self.destroyed and not w.dead and type(fn) == "function", "RadioGroup is destroyed or listener is invalid")
        local connection = {Connected = true, fn = fn}
        function connection:Disconnect()
            if not self.Connected then return end
            self.Connected, self.fn = false, nil
            local index = table.find(handle.listeners, self)
            if index then table.remove(handle.listeners, index) end
        end
        table.insert(self.listeners, connection); return connection
    end
    function handle:SetEnabled(enabled)
        assert(not self.destroyed and not w.dead, "RadioGroup is destroyed")
        self.disabled = not enabled
        applyDisabledState(row, sectionIsDisabled(section), not enabled)
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        for _, listener in ipairs(self.listeners) do listener.Connected = false; listener.fn = nil end
        table.clear(self.listeners)
        if flag and w.flags[flag] == self then w.flags[flag] = nil end
        local i = table.find(section.controls, record); if i then table.remove(section.controls, i) end
        row:Destroy(); if w.refreshSearch then w.refreshSearch() end
    end
    record = {kind = "RadioGroup", title = config.Title, section = section, window = w, row = row, handle = handle}
    table.insert(section.controls, record)
    if flag then w.flags[flag] = handle end
    if handle.disabled then handle:SetEnabled(false) end
    if sectionIsDisabled(section) then applyDisabledState(row, true, nil) end
    paint()
    return handle
end
Section.AddRadioGroup = addRadioGroup
Section.AddRadio = addRadioGroup

local function normalizeSegments(values)
    assert(type(values) == "table" and #values > 0, "SegmentedControl requires Options")
    local result, seen = {}, {}
    for index, item in ipairs(values) do
        local option
        if type(item) == "table" then
            local optionValue = item.Value
            if optionValue == nil then optionValue = item.Name or item.Title end
            option = {
                Value = optionValue,
                Label = tostring(item.Label or item.Title or item.Name or optionValue or "Option " .. index),
                Icon = item.Icon,
                Disabled = item.Disabled == true,
            }
        else
            option = {Value = item, Label = tostring(item), Disabled = false}
        end
        assert(option.Value ~= nil, "Segmented option " .. index .. " requires Value")
        assert(not seen[option.Value], "SegmentedControl option values must be unique")
        seen[option.Value] = true
        result[#result + 1] = option
    end
    return result
end

local function addSegmentedControl(section, config)
    config = config or {}
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    assert(type(config.Title) == "string", "SegmentedControl requires Title")
    assert(config.Callback == nil or type(config.Callback) == "function", "SegmentedControl Callback must be a function")
    local w = section.window
    local flag = config.Flag
    if flag ~= nil then assert(type(flag) == "string" and flag ~= "" and not w.flags[flag], "Flag must be unique") end
    local options = normalizeSegments(config.Options)
    local hasEnabledOption = false
    for _, option in ipairs(options) do if not option.Disabled then hasEnabledOption = true; break end end
    assert(hasEnabledOption, "SegmentedControl requires at least one enabled option")
    local value = config.Default
    local found = false
    for _, option in ipairs(options) do if option.Value == value then found = true end end
    if not found then value = options[1].Value end
    for _,option in ipairs(options) do if option.Value==value and option.Disabled then for _,candidate in ipairs(options) do if not candidate.Disabled then value=candidate.Value; break end end; break end end
    local row = stack(section.body, "SegmentedControl", #section.controls + 1, 6)
    local heading = label(row, "Title", config.Title, 1, 14, ink)
    local choices = scroll(row, "Segments")
    choices.LayoutOrder = 2
    choices.Size = UDim2.new(1, 0, 0, 30)
    choices.AutomaticSize = Enum.AutomaticSize.None
    choices.AutomaticCanvasSize = Enum.AutomaticSize.X
    choices.ScrollingDirection = Enum.ScrollingDirection.X
    choices.ScrollBarThickness = 0
    local layoutObject = list(choices, 4)
    layoutObject.FillDirection = Enum.FillDirection.Horizontal
    layoutObject.VerticalAlignment = Enum.VerticalAlignment.Center
    local palette = w.theme or defaultPalette
    -- Each segment owns its selection surface; no sibling indicator in UIListLayout.
    local buttons, offsets, widths = {}, {}, {}
    local handle = {window = w, section = section, destroyed = false, listeners = {}, title = config.Title,
        disabled = config.Disabled == true}
    local record

    local function paint()
        local colors = w.theme or defaultPalette
        local offset = 0
        for index, option in ipairs(options) do
            local buttonHandle = buttons[index]
            local width = widths[index]
            offsets[index] = offset
            if buttonHandle then
                visualRole(buttonHandle,"TextColor3",(option.Disabled or handle.disabled) and "Muted" or "Text",colors)
                buttonHandle.Active = not handle.disabled and not option.Disabled
                buttonHandle.Selectable = not handle.disabled and not option.Disabled
                visualRole(buttonHandle,"BackgroundColor3",option.Value==value and "Selected" or "Field",colors)
                buttonHandle.BackgroundTransparency = 0
            end
            offset += width + 4
        end
    end

    local function set(nextValue, silent)
        assert(not handle.destroyed and not w.dead, "SegmentedControl is destroyed")
        local target
        for _, option in ipairs(options) do if option.Value == nextValue then target = option; break end end
        assert(target, "SegmentedControl value is not an available option")
        assert(not target.Disabled and not handle.disabled, "SegmentedControl option is disabled")
        if value == nextValue then return true end
        value = nextValue
        paint()
        if not silent then
            invoke(config.Callback, value)
            for _, listener in ipairs(table.clone(handle.listeners)) do
                if handle.destroyed or w.dead then break end
                if listener.Connected then invoke(listener.fn, value) end
            end
        end
        return true
    end

    local function renderOptions()
        for _, item in ipairs(buttons) do if item then item:Destroy() end end
        table.clear(buttons); table.clear(offsets); table.clear(widths)
        local offset = 0
        for index, option in ipairs(options) do
            local width = math.clamp(#option.Label * 8 + (option.Icon and 36 or 26), 76, 168)
            widths[index], offsets[index] = width, offset
            local title = option.Icon and (tostring(option.Icon) .. "  " .. option.Label) or option.Label
            local item = button(choices, "Segment", title, index, function()
                if not option.Disabled and not handle.disabled then set(option.Value) end
            end)
            item.Size = UDim2.fromOffset(width, 28)
            item.AutomaticSize=Enum.AutomaticSize.None
            item.BackgroundTransparency = 1
            item.ZIndex = 2
            item.TextXAlignment = Enum.TextXAlignment.Center
            item.TextTruncate = Enum.TextTruncate.AtEnd
            buttons[index] = item
            offset += width + 4
        end
        choices.CanvasSize = UDim2.fromOffset(math.max(0, offset - 4), 0)
        paint()
    end

    function handle:GetValue() if self.destroyed or w.dead then return nil end; return value end
    function handle:ValidateValue(nextValue)
        for _, option in ipairs(options) do
            if option.Value == nextValue then
                assert(not option.Disabled and not self.disabled, "SegmentedControl option is disabled")
                return true
            end
        end
        error("SegmentedControl value is not an available option")
    end
    function handle:SetValue(nextValue) return set(nextValue) end
    function handle:SetTitle(nextTitle)
        assert(not self.destroyed and not w.dead and type(nextTitle) == "string", "Invalid SegmentedControl title")
        self.title, heading.Text = nextTitle, nextTitle
        if w.refreshSearch then w.refreshSearch() end
    end
    function handle:SetOptions(nextOptions)
        assert(not self.destroyed and not w.dead, "SegmentedControl is destroyed")
        local normalized = normalizeSegments(nextOptions)
        local hasEnabled = false
        for _, option in ipairs(normalized) do if not option.Disabled then hasEnabled = true; break end end
        assert(hasEnabled, "SegmentedControl requires at least one enabled option")
        local previous = value
        options = normalized
        local valid = false
        for _, option in ipairs(options) do if option.Value == previous and not option.Disabled then valid = true end end
        if not valid then
            value = options[1].Value
            for _, option in ipairs(options) do if not option.Disabled then value = option.Value; break end end
        end
        renderOptions()
        if previous ~= value then invoke(config.Callback, value) end
        return true
    end
    function handle:SetVisible(visible)
        assert(not self.destroyed and not w.dead, "SegmentedControl is destroyed")
        row.Visible = visible == true
    end
    function handle:SetEnabled(enabled)
        assert(not self.destroyed and not w.dead, "SegmentedControl is destroyed")
        self.disabled = not enabled
        paint()
        applyDisabledState(row, sectionIsDisabled(section), not enabled)
    end
    function handle:SetDependencies(dependencies, mode)
        assert(not self.destroyed and not w.dead, "SegmentedControl is destroyed")
        return bindDependencies(self, dependencies, mode, function() return not self.destroyed and not w.dead end,
            function(visible) row.Visible = visible end)
    end
    function handle:SetDependency(parentHandle, expectedValue)
        local links = self:SetDependencies({{Control = parentHandle, Value = expectedValue}}, "All")
        return links[1]
    end
    function handle:OnChanged(fn)
        assert(not self.destroyed and not w.dead and type(fn) == "function", "Invalid SegmentedControl listener")
        local connection = {Connected = true, fn = fn}
        function connection:Disconnect()
            if not self.Connected then return end
            self.Connected, self.fn = false, nil
            local index = table.find(handle.listeners, self)
            if index then table.remove(handle.listeners, index) end
        end
        table.insert(self.listeners, connection)
        return connection
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        for _, listener in ipairs(self.listeners) do listener.Connected = false; listener.fn = nil end
        table.clear(self.listeners)
        if flag and w.flags[flag] == self then w.flags[flag] = nil end
        local index = table.find(section.controls, record)
        if index then table.remove(section.controls, index) end
        row:Destroy()
        if w.refreshSearch then w.refreshSearch() end
    end

    record = {kind = "SegmentedControl", title = config.Title, section = section, window = w, row = row, handle = handle}
    table.insert(section.controls, record)
    if flag then w.flags[flag] = handle end
    renderOptions()
    if handle.disabled then handle:SetEnabled(false) end
    if sectionIsDisabled(section) then applyDisabledState(row, true, nil) end
    return handle
end

Section.AddSegmentedControl = addSegmentedControl

local function addTextArea(section, config)
    config = config or {}
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    assert(type(config.Title) == "string", "TextArea requires Title")
    assert(config.Callback == nil or type(config.Callback) == "function", "TextArea Callback must be a function")
    local flag = config.Flag
    if flag ~= nil then assert(type(flag) == "string" and flag ~= "" and not section.window.flags[flag], "Flag must be unique") end
    local row = stack(section.body, "TextArea", #section.controls + 1, 5)
    local heading = label(row, "Title", config.Title, 1, 14, ink)
    local box = new("TextBox", row, {
        Name = "MultilineInput", LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, math.clamp(tonumber(config.Height) or 120, 48, 720)),
        BackgroundColor3 = field, BorderSizePixel = 0, Font = Enum.Font.Gotham,
        TextSize = math.clamp(tonumber(config.TextSize) or 14, 10, 24), TextColor3 = ink,
        PlaceholderColor3 = muted, PlaceholderText = tostring(config.Placeholder or ""),
        Text = tostring(config.Default or ""), MultiLine = true, ClearTextOnFocus = false,
        TextWrapped = config.Wrap ~= false, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, TextEditable = config.Editable ~= false,
    })
    box:SetAttribute("KrynoxEditable", config.Editable ~= false)
    pad(box, 10, 8)
    local handle = {window = section.window, section = section, box = box, heading = heading, title = config.Title,
        destroyed = false, listeners = {}, disabled = config.Disabled == true}
    local record
    function handle:GetValue() if self.destroyed or section.window.dead then return nil end; return box.Text end
    function handle:ValidateValue(v) assert(type(v) == "string", "Expected text") end
    function handle:SetValue(value)
        assert(not self.destroyed and not section.window.dead, "TextArea is destroyed")
        assert(type(value) == "string", "TextArea value must be a string")
        if box.Text == value then return end
        box.Text = value
    end
    function handle:SetTitle(value)
        assert(not self.destroyed and not section.window.dead and type(value) == "string", "TextArea is destroyed or title is invalid")
        self.title, heading.Text = value, value
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    function handle:SetVisible(value)
        assert(not self.destroyed and not section.window.dead, "TextArea is destroyed")
        row.Visible = value == true
    end
    function handle:SetEnabled(value)
        assert(not self.destroyed and not section.window.dead, "TextArea is destroyed")
        local enabled = value == true
        self.disabled = not enabled
        applyDisabledState(row, sectionIsDisabled(section), not enabled)
    end
    function handle:SetDependencies(dependencies, mode)
        assert(not self.destroyed and not section.window.dead, "TextArea is destroyed")
        return bindDependencies(self, dependencies, mode, function() return not self.destroyed and not section.window.dead end,
            function(visible) row.Visible = visible end)
    end
    function handle:SetDependency(parentHandle, expectedValue)
        local links = self:SetDependencies({{Control = parentHandle, Value = expectedValue}}, "All")
        return links[1]
    end
    function handle:OnChanged(fn)
        assert(not self.destroyed and not section.window.dead and type(fn) == "function", "TextArea is destroyed or listener is invalid")
        local connection = {Connected = true, fn = fn}
        function connection:Disconnect()
            if not self.Connected then return end
            self.Connected, self.fn = false, nil
            local index = table.find(handle.listeners, self)
            if index then table.remove(handle.listeners, index) end
        end
        table.insert(self.listeners, connection); return connection
    end
    record = {kind = "TextArea", title = config.Title, section = section, window = section.window, row = row, handle = handle}
    table.insert(section.controls, record)
    if flag then section.window.flags[flag] = handle end
    if handle.disabled then handle:SetEnabled(false) end
    if sectionIsDisabled(section) then applyDisabledState(row, true, nil) end
    handle.connection = box:GetPropertyChangedSignal("Text"):Connect(function()
        if not handle.destroyed then
            invoke(config.Callback, box.Text)
            local listeners = table.clone(handle.listeners)
            for _, listener in ipairs(listeners) do
                if handle.destroyed or section.window.dead then break end
                if listener.Connected then invoke(listener.fn, box.Text) end
            end
        end
    end)
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true; self.connection:Disconnect()
        clearDependencyLinks(self)
        for _, listener in ipairs(self.listeners) do listener.Connected = false; listener.fn = nil end
        table.clear(self.listeners); row:Destroy()
        if flag and section.window.flags[flag] == self then section.window.flags[flag] = nil end
        local i = table.find(section.controls, record); if i then table.remove(section.controls, i) end
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    return handle
end
Section.AddTextArea = addTextArea
Section.AddMultilineInput = addTextArea

local function addStat(section, config)
    config = config or {}
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, "Stat", #section.controls + 1, 3)
    local title = label(row, "StatTitle", tostring(config.Title or "Statistic"), 1, 12, muted)
    local value = label(row, "StatValue", tostring(config.Value or "0"), 2, tonumber(config.TextSize) or 22, config.Color or ink)
    value.Font = Enum.Font.GothamBold
    local delta = label(row, "StatDelta", tostring(config.Delta or ""), 3, 12, config.DeltaColor or muted)
    local handle = {window = section.window, heading = title, value = value, delta = delta,
        destroyed = false, disabled = config.Disabled == true}
    local record
    function handle:SetValue(v)
        assert(not self.destroyed and not section.window.dead, "Stat is destroyed")
        value.Text = tostring(v)
    end
    function handle:GetValue() if not self.destroyed then return value.Text end end
    function handle:SetDelta(v, color)
        assert(not self.destroyed and not section.window.dead, "Stat is destroyed")
        delta.Text = tostring(v)
        if color then assert(typeof(color) == "Color3", "Delta color must be Color3"); delta.TextColor3 = color end
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        if self.connections then for _, connection in ipairs(self.connections) do pcall(function() connection:Disconnect() end) end; table.clear(self.connections) end
        row:Destroy()
        local i = table.find(section.controls, record); if i then table.remove(section.controls, i) end
    end
    record = registerVisual(section, "Stat", config.Title or "Statistic", row, handle)
    return handle
end
Section.AddStat = addStat

local function addCard(section, config)
    config = config or {}
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, "Card", #section.controls + 1, 6)
    row.BackgroundColor3 = config.BackgroundColor or rail
    row.BackgroundTransparency = 0
    pad(row, 12, 10)
    new("UICorner", row, {CornerRadius = UDim.new(0, 8)})
    chromeStroke(row, section.window.theme or defaultPalette, "Border", 0.12)
    local stripe = frame(row, "CardAccent", UDim2.new(1, 0, 0, 2), accent)
    stripe.LayoutOrder = 0
    new("UIGradient", stripe, {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})})
    local title = label(row, "CardTitle", tostring(config.Title or "Card"), 1, 15, config.TitleColor or ink)
    title.Font = Enum.Font.GothamBold
    local body = label(row, "CardContent", tostring(config.Content or config.Description or ""), 2, 13, config.TextColor or muted)
    local handle = {window = section.window, row = row, heading = title, content = body,
        destroyed = false, disabled = config.Disabled == true}
    function handle:SetContent(v)
        assert(not self.destroyed and not section.window.dead, "Card is destroyed")
        body.Text = tostring(v)
    end
    function handle:SetColor(v)
        assert(not self.destroyed and not section.window.dead, "Card is destroyed")
        assert(typeof(v) == "Color3", "Card color must be Color3")
        row.BackgroundColor3 = v
    end
    local record = registerVisual(section, "Card", config.Title or "Card", row, handle)
    return handle
end
Section.AddCard = addCard

local function addDataTable(section, config)
    config = config or {}
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    assert(type(config.Columns) == "table" and #config.Columns > 0, "Table requires Columns")
    local columns = {}
    for index, item in ipairs(config.Columns) do
        if type(item) == "table" then
            columns[index] = {
                Key = item.Key or item.Name or tostring(index),
                Title = tostring(item.Title or item.Name or item.Key or ("Column " .. index)),
                Width = tonumber(item.Width) or 1,
                Sortable = item.Sortable ~= false,
                Render = item.Render,
            }
        else
            columns[index] = {Key = tostring(item), Title = tostring(item), Width = 1, Sortable = true}
        end
        assert(columns[index].Width > 0, "Table column width must be positive")
        assert(columns[index].Render == nil or type(columns[index].Render) == "function", "Column Render must be a function")
    end
    local row = stack(section.body, "DataTable", #section.controls + 1, 5)
    local heading = label(row, "TableTitle", tostring(config.Title or ""), 1, 14, ink)
    local search = textbox(row, "TableSearch", config.SearchPlaceholder or "Search rows...", 2)
    search.Visible = config.Searchable ~= false
    local tableBody = stack(row, "TableBody", 3, 3)
    local header = frame(tableBody, "HeaderRow", UDim2.new(1, 0, 0, 32), (section.window.theme or defaultPalette).Rail)
    header.LayoutOrder = 1
    new("UICorner", header, {CornerRadius = UDim.new(0, 6)})
    local dataRows = stack(tableBody, "DataRows", 2, 2)
    local empty = label(tableBody, "EmptyState", "No rows", 3, 13, muted)
    empty.TextXAlignment = Enum.TextXAlignment.Center
    local pager = frame(tableBody, "Pagination", UDim2.new(1, 0, 0, 34))
    pager.LayoutOrder = 4
    local handle
    local previous = button(pager, "Previous", "‹", 1, function() handle:SetPage(handle.page - 1) end)
    previous.Size = UDim2.fromOffset(40, 32)
    previous.TextXAlignment = Enum.TextXAlignment.Center
    local nextButton = button(pager, "Next", "›", 3, function() handle:SetPage(handle.page + 1) end)
    nextButton.Size = UDim2.fromOffset(40, 32)
    nextButton.Position = UDim2.new(1, -40, 0, 0)
    nextButton.TextXAlignment = Enum.TextXAlignment.Center
    local pageLabel = label(pager, "PageLabel", "1 / 1", 2, 12, muted)
    pageLabel.AutomaticSize = Enum.AutomaticSize.None
    pageLabel.Position = UDim2.fromOffset(44, 0)
    pageLabel.Size = UDim2.new(1, -88, 1, 0)
    pageLabel.TextXAlignment = Enum.TextXAlignment.Center
    handle = {window = section.window, body = tableBody, heading = heading, rows = {}, data = {},
        selected = {}, page = 1, pageSize = math.clamp(math.floor(tonumber(config.PageSize) or 10), 1, 100),
        sortColumn = nil, sortAscending = true, searchText = "", loading = config.Loading == true,
        selectable = config.Selectable == true, multiSelect = config.MultiSelect == true,
        destroyed = false, disabled = config.Disabled == true}
    local record
    local totalWeight = 0
    for _, column in ipairs(columns) do totalWeight += column.Width end

    local function cellValue(values, index)
        return values[index]
    end

    local function displayValue(values, index, sourceIndex)
        local column = columns[index]
        local value = cellValue(values, index)
        if column.Render then
            local ok, rendered = pcall(column.Render, value, values, sourceIndex)
            if ok and rendered ~= nil then return tostring(rendered) end
        end
        return value == nil and "" or tostring(value)
    end

    local function filteredRows()
        local result = {}
        local needle = string.lower(handle.searchText or "")
        for index, values in ipairs(handle.data) do
            local include = needle == ""
            if not include then
                for columnIndex = 1, #columns do
                    if string.find(string.lower(displayValue(values, columnIndex, index)), needle, 1, true) then
                        include = true
                        break
                    end
                end
            end
            if include then result[#result + 1] = {Index = index, Values = values} end
        end
        if handle.sortColumn then
            local sortIndex = handle.sortColumn
            table.sort(result, function(a, b)
                local av, bv = a.Values[sortIndex], b.Values[sortIndex]
                local less
                if type(av) == "number" and type(bv) == "number" then less = av < bv
                else less = tostring(av or ""):lower() < tostring(bv or ""):lower() end
                if av == bv then return a.Index < b.Index end
                return handle.sortAscending and less or not less
            end)
        end
        return result
    end

    local function paintHeader()
        for _, child in ipairs(header:GetChildren()) do child:Destroy() end
        local offset = 0
        for index, column in ipairs(columns) do
            local width = column.Width / totalWeight
            local title = column.Title
            if handle.sortColumn == index then title ..= handle.sortAscending and "  ↑" or "  ↓" end
            local cell = button(header, "ColumnHeader", title, index, function()
                if not column.Sortable or handle.disabled then return end
                if handle.sortColumn == index then handle.sortAscending = not handle.sortAscending
                else handle.sortColumn, handle.sortAscending = index, true end
                handle.page = 1
                handle:Refresh()
            end)
            cell.Position = UDim2.new(offset, 2, 0, 0)
            cell.Size = UDim2.new(width, -4, 1, 0)
            cell.AutomaticSize = Enum.AutomaticSize.None
            cell.BackgroundTransparency = 1
            cell.TextSize = 11
            cell.TextColor3 = (section.window.theme or defaultPalette).Text
            cell.TextTruncate = Enum.TextTruncate.AtEnd
            offset += width
        end
    end

    local function clearRows()
        for _, item in ipairs(handle.rows) do item:Destroy() end
        table.clear(handle.rows)
    end

    local function paintRow(values, sourceIndex, displayIndex)
        local selected = handle.selected[sourceIndex] == true
        local line = frame(dataRows, "DataRow", UDim2.new(1, 0, 0, 32), selected and (section.window.theme or defaultPalette).Accent or (section.window.theme or defaultPalette).Field)
        line.LayoutOrder = displayIndex
        new("UICorner", line, {CornerRadius = UDim.new(0, 5)})
        local offset = 0
        for columnIndex, column in ipairs(columns) do
            local width = column.Width / totalWeight
            local cell = button(line, "Cell" .. columnIndex, displayValue(values, columnIndex, sourceIndex), columnIndex, function()
                if not handle.selectable or handle.disabled or section.window.dead then return end
                if not handle.multiSelect then table.clear(handle.selected) end
                handle.selected[sourceIndex] = not selected
                if not handle.selected[sourceIndex] then handle.selected[sourceIndex] = nil end
                handle:Refresh()
                invoke(config.Callback, handle:GetSelectedRows(), sourceIndex, values)
            end)
            cell.Position = UDim2.new(offset, 2, 0, 0)
            cell.Size = UDim2.new(width, -4, 1, 0)
            cell.AutomaticSize = Enum.AutomaticSize.None
            cell.BackgroundTransparency = 1
            cell.TextSize = 11
            cell.TextColor3 = selected and (section.window.theme or defaultPalette).Background or (section.window.theme or defaultPalette).Muted
            cell.TextTruncate = Enum.TextTruncate.AtEnd
            cell.Active = handle.selectable and not handle.disabled
            cell.Selectable = handle.selectable and not handle.disabled
            offset += width
        end
        return line
    end

    function handle:Refresh()
        if self.destroyed or section.window.dead then return false end
        clearRows()
        local filtered = filteredRows()
        local totalPages = math.max(1, math.ceil(#filtered / self.pageSize))
        self.page = math.clamp(self.page, 1, totalPages)
        local startIndex = (self.page - 1) * self.pageSize + 1
        local endIndex = math.min(#filtered, startIndex + self.pageSize - 1)
        for index = startIndex, endIndex do
            local item = filtered[index]
            self.rows[#self.rows + 1] = paintRow(item.Values, item.Index, index - startIndex + 1)
        end
        empty.Visible = self.loading or #filtered == 0
        empty.Text = self.loading and "Loading..." or "No matching rows"
        pager.Visible = totalPages > 1
        previous.Visible, nextButton.Visible = self.page > 1, self.page < totalPages
        pageLabel.Text = tostring(self.page) .. " / " .. tostring(totalPages)
        return true
    end

    function handle:SetRows(values)
        assert(not self.destroyed and not section.window.dead, "Table is destroyed")
        assert(type(values) == "table", "Rows must be a table")
        local copy = {}
        for index, valuesRow in ipairs(values) do
            assert(type(valuesRow) == "table", "Table row " .. index .. " must be an array")
            copy[index] = table.clone(valuesRow)
        end
        self.data = copy
        table.clear(self.selected)
        self.page = 1
        self:Refresh()
    end

    function handle:UpdateRow(index, values)
        assert(not self.destroyed and not section.window.dead, "Table is destroyed")
        assert(type(index) == "number" and index % 1 == 0 and self.data[index], "Unknown row index")
        assert(type(values) == "table", "Row values must be a table")
        self.data[index] = table.clone(values)
        self:Refresh()
        return true
    end

    function handle:GetRows()
        if self.destroyed or section.window.dead then return nil end
        local copy = {}
        for index, item in ipairs(self.data) do copy[index] = table.clone(item) end
        return copy
    end

    function handle:SetSearch(query)
        assert(not self.destroyed and not section.window.dead, "Table is destroyed")
        self.searchText = tostring(query or "")
        self.page = 1
        if search.Text ~= self.searchText then search.Text = self.searchText else self:Refresh() end
    end

    function handle:SetPage(page)
        assert(not self.destroyed and not section.window.dead, "Table is destroyed")
        self.page = math.max(1, math.floor(tonumber(page) or 1))
        self:Refresh()
        return self.page
    end

    function handle:SetLoading(loading)
        assert(not self.destroyed and not section.window.dead, "Table is destroyed")
        self.loading = loading == true
        self:Refresh()
    end

    function handle:SetVisible(visible)
        assert(not self.destroyed and not section.window.dead, "Table is destroyed")
        row.Visible = visible == true
    end

    function handle:SetTitle(title)
        assert(not self.destroyed and not section.window.dead and type(title) == "string", "Invalid table title")
        heading.Text = title
    end

    function handle:SetSort(column, ascending)
        assert(not self.destroyed and not section.window.dead, "Table is destroyed")
        local index = type(column) == "number" and column or nil
        if not index then for i, item in ipairs(columns) do if item.Key == column or item.Title == column then index = i; break end end end
        assert(index and columns[index] and columns[index].Sortable, "Unknown or unsortable column")
        self.sortColumn = index
        self.sortAscending = ascending ~= false
        self.page = 1
        paintHeader()
        self:Refresh()
    end

    function handle:GetSelectedRows()
        if self.destroyed or section.window.dead then return nil end
        local result = {}
        for index, values in ipairs(self.data) do
            if self.selected[index] then result[#result + 1] = {Index = index, Values = table.clone(values)} end
        end
        return result
    end

    function handle:ClearSelection()
        table.clear(self.selected)
        self:Refresh()
    end

    function handle:SetEnabled(enabled)
        assert(not self.destroyed and not section.window.dead, "Table is destroyed")
        self.disabled = not enabled
        applyDisabledState(row, sectionIsDisabled(section), not enabled)
        self:Refresh()
    end

    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        if self.connections then for _, connection in ipairs(self.connections) do pcall(function() connection:Disconnect() end) end; table.clear(self.connections) end
        clearRows()
        row:Destroy()
        local index = table.find(section.controls, record)
        if index then table.remove(section.controls, index) end
    end

    handle.connections = {}
    handle.connections[#handle.connections + 1] = search:GetPropertyChangedSignal("Text"):Connect(function()
        if handle.destroyed then return end
        handle.searchText = search.Text
        handle.page = 1
        handle:Refresh()
    end)
    record = registerVisual(section, "Table", config.Title or "Table", row, handle)
    paintHeader()
    handle:Refresh()
    if handle.loading then handle:Refresh() end
    if handle.disabled then handle:SetEnabled(false) end
    return handle
end

Section.AddTable = addDataTable
Section.AddDataTable = addDataTable

function Window:CreateConfigPanel(section, manager, config)
    assert(not self.dead and section and section.window == self, "CreateConfigPanel requires a section from this window")
    assert(type(manager) == "table" and type(manager.Save) == "function" and type(manager.Load) == "function",
        "CreateConfigPanel requires a ConfigManager")
    config = config or {}
    local nameInput = section:AddInput({Title = config.Title or "Profile name", Default = config.Default or "default"})
    local targetInput = section:AddInput({Title = "Target profile", Default = ""})
    local profiles = section:AddDropdown({Title = "Saved profiles", Options = {}, Searchable = true,
        Callback = function(value) if value then nameInput:SetValue(value) end end})
    local overwrite = section:AddToggle({Title = "Allow overwrite", Default = config.Overwrite == true})
    local status = section:AddLabel({Title = "Ready"})
    local json = section:AddTextArea({Title = "Profile JSON", Default = "", Height = 110, Editable = true,
        Placeholder = "Export or paste a profile JSON payload"})
    local controls = {Name = nameInput, Target = targetInput, Profiles = profiles, Overwrite = overwrite, Status = status, JSON = json}
    local function report(ok, detail)
        status:SetText(ok and (detail or "Operation completed") or ("Operation failed: " .. tostring(detail)))
        return ok, detail
    end
    local function refresh()
        if type(manager.List) ~= "function" then return report(false, "Profile listing is unavailable") end
        local ok, names = manager:List()
        if not ok then return report(false, names) end
        profiles:SetOptions(names)
        local autoOk, autoName = false, nil
        if type(manager.GetAutoload) == "function" then autoOk, autoName = manager:GetAutoload() end
        if autoOk and autoName then status:SetText("Profiles: " .. #names .. " · Autoload: " .. autoName)
        else status:SetText("Profiles: " .. #names) end
        return true, names
    end
    controls.Refresh = refresh
    controls.Save = section:AddButton({Title = "Save profile", Callback = function()
        local exists, existsError = false, nil
        if type(manager.Exists) == "function" then exists, existsError = manager:Exists(nameInput:GetValue()) end
        if existsError then return report(false, "Cannot verify profile existence: " .. tostring(existsError)) end
        if exists and not overwrite:GetValue() then return report(false, "Profile exists; enable Allow overwrite first") end
        local ok, detail = manager:Save(nameInput:GetValue())
        report(ok, ok and "Profile saved" or detail); if ok then refresh() end
    end})
    controls.Load = section:AddButton({Title = "Load profile", Callback = function()
        local ok, detail = manager:Load(nameInput:GetValue())
        report(ok, ok and "Profile loaded" or (detail and detail.error or detail))
    end})
    controls.Delete = section:AddButton({Title = "Delete profile", Callback = function()
        if type(manager.Delete) ~= "function" then return report(false, "Delete is unavailable") end
        local ok, detail = manager:Delete(nameInput:GetValue())
        report(ok, ok and "Profile deleted" or detail); if ok then refresh() end
    end})
    controls.Rename = section:AddButton({Title = "Rename profile", Callback = function()
        if type(manager.Rename) ~= "function" then return report(false, "Rename is unavailable") end
        local ok, detail = manager:Rename(nameInput:GetValue(), targetInput:GetValue())
        report(ok, ok and "Profile renamed" or detail); if ok then nameInput:SetValue(targetInput:GetValue()); refresh() end
    end})
    controls.Duplicate = section:AddButton({Title = "Duplicate profile", Callback = function()
        if type(manager.Duplicate) ~= "function" then return report(false, "Duplicate is unavailable") end
        local ok, detail = manager:Duplicate(nameInput:GetValue(), targetInput:GetValue(), overwrite:GetValue())
        report(ok, ok and "Profile duplicated" or detail); if ok then refresh() end
    end})
    controls.Autoload = section:AddButton({Title = "Set autoload", Callback = function()
        if type(manager.SetAutoload) ~= "function" then return report(false, "Autoload is unavailable") end
        local ok, detail = manager:SetAutoload(nameInput:GetValue())
        report(ok, ok and "Autoload profile updated" or detail); if ok then refresh() end
    end})
    controls.LoadAutoload = section:AddButton({Title = "Load autoload profile", Callback = function()
        if type(manager.Autoload) ~= "function" then return report(false, "Autoload is unavailable") end
        local ok, detail = manager:Autoload()
        report(ok, ok and "Autoload profile loaded" or (detail and detail.error or detail))
    end})
    controls.SaveDefault = section:AddButton({Title = "Save default", Callback = function()
        local exists, existsError = false, nil
        if type(manager.Exists) == "function" then exists, existsError = manager:Exists("default") end
        if existsError then return report(false, "Cannot verify default profile: " .. tostring(existsError)) end
        if exists and not overwrite:GetValue() then return report(false, "Default profile exists; enable Allow overwrite first") end
        local ok, detail = manager:SaveDefault()
        report(ok, ok and "Default profile saved" or detail); if ok then refresh() end
    end})
    controls.LoadDefault = section:AddButton({Title = "Load default", Callback = function()
        local ok, detail = manager:LoadDefault()
        report(ok, ok and "Default profile loaded" or (detail and detail.error or detail))
    end})
    controls.Export = section:AddButton({Title = "Export profile JSON", Callback = function()
        if type(manager.Export) ~= "function" then return report(false, "Export is unavailable") end
        local ok, raw = manager:Export(nameInput:GetValue())
        if ok then json:SetValue(raw) end
        report(ok, ok and "Profile JSON exported" or raw)
    end})
    controls.Import = section:AddButton({Title = "Import profile JSON", Callback = function()
        if type(manager.Import) ~= "function" then return report(false, "Import is unavailable") end
        local ok, detail = manager:Import(nameInput:GetValue(), json:GetValue(), overwrite:GetValue())
        report(ok, ok and "Profile JSON imported" or detail); if ok then refresh() end
    end})
    controls.Destroy = function()
        for _, item in pairs(controls) do
            if type(item) == "table" and item.Destroy then pcall(item.Destroy, item) end
        end
    end
    refresh()
    return controls
end

function Window:CreateThemeManager(section, config)
    assert(not self.dead and section and section.window == self, "Theme manager requires a section from this window")
    config = config or {}
    local scope = config.Scope == "Global" and "Global" or "Window"
    local activeScope = scope
    local syncing = false
    local function getTokens()
        local current = activeScope == "Global" and {Tokens = KrynoxUI:GetThemeTokens()} or self:GetTheme()
        return table.clone(current.Tokens)
    end
    local function apply(tokens)
        if activeScope == "Global" then return KrynoxUI:SetTheme(tokens) end
        return self:SetTheme(tokens)
    end
    local function syncPickers(controls)
        syncing = true
        local tokens = getTokens()
        for key, picker in pairs(controls) do
            if picker and not picker.destroyed then picker:SetValue(tokens[key]) end
        end
        syncing = false
    end
    local presetNames = KrynoxUI:GetThemes()
    local colorControls = {}
    if scope == "Window" then table.insert(presetNames, "Global") end
    local selector = section:AddDropdown({
        Title = config.Title or "Theme preset", Options = presetNames,
        Default = scope == "Global" and (KrynoxUI.CurrentTheme or "Krynox") or (self.themeName or "Krynox"),
        Searchable = false,
        Callback = function(name)
            if not name then return end
            if name == "Global" then
                self:UseGlobalTheme()
                activeScope = "Global"
            elseif scope == "Global" then
                activeScope = "Global"
                KrynoxUI:SetTheme(name)
            else
                activeScope = "Window"
                self:SetTheme(name)
            end
            syncPickers(colorControls)
        end,
    })
    local initial = getTokens()
    local editable = {
        {Key = "Accent", Title = "Accent"},
        {Key = "Background", Title = "Background"},
        {Key = "Field", Title = "Surface / Field"},
        {Key = "Text", Title = "Text"},
        {Key = "Muted", Title = "Secondary text"},
    }
    for _, item in ipairs(editable) do
        local key = item.Key
        colorControls[key] = section:AddColorPicker({
            Title = item.Title,
            Default = initial[key],
            Callback = function(color)
                if syncing then return end
                local tokens = getTokens()
                tokens[key] = color
                apply(tokens)
                syncPickers(colorControls)
            end,
        })
    end
    local jsonEditor = section:AddTextArea({Title = "Theme JSON", Default = "", Height = 100, Editable = true,
        Placeholder = "Exported theme JSON appears here"})
    local function exportTheme()
        local tokens, encoded = getTokens(), {}
        for key, value in pairs(tokens) do encoded[key] = value:ToHex() end
        return game:GetService("HttpService"):JSONEncode({schema = 1, tokens = encoded})
    end
    local function importTheme(raw)
        if type(raw) ~= "string" or raw == "" then return false, "Theme JSON is empty" end
        local ok, decoded = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
        if not ok or type(decoded) ~= "table" or decoded.schema ~= 1 or type(decoded.tokens) ~= "table" then
            return false, "Invalid theme JSON or unsupported schema"
        end
        local tokens = getTokens()
        for key, value in pairs(decoded.tokens) do
            if tokens[key] == nil then return false, "Unknown theme token: " .. tostring(key) end
            if type(value) ~= "string" or not value:match("^%x%x%x%x%x%x$") then
                return false, "Invalid color value for token " .. tostring(key)
            end
            tokens[key] = Color3.fromHex(value)
        end
        local applied, message = pcall(apply, tokens)
        if not applied then return false, tostring(message) end
        syncPickers(colorControls)
        return true
    end
    local exportButton = section:AddButton({Title = "Export theme", Callback = function()
        local ok, value = pcall(exportTheme)
        if ok then jsonEditor:SetValue(value) else self:Notify({Type = "Error", Title = "Theme export failed", Content = tostring(value)}) end
    end})
    local importButton = section:AddButton({Title = "Import theme", Callback = function()
        local ok, message = importTheme(jsonEditor:GetValue())
        if not ok then self:Notify({Type = "Warning", Title = "Theme import failed", Content = tostring(message)}) end
    end})
    local reset = section:AddButton({Title = "Reset theme", Callback = function()
        if activeScope == "Global" then KrynoxUI:SetTheme(config.DefaultTheme or "Krynox")
        else self:SetTheme(config.DefaultTheme or "Krynox") end
        syncPickers(colorControls)
    end})
    local manager = {Selector = selector, Controls = colorControls, JSON = jsonEditor,
        ExportButton = exportButton, ImportButton = importButton, Reset = reset}
    function manager:GetTokens() return getTokens() end
    function manager:SetToken(key, color)
        assert(type(key) == "string" and typeof(color) == "Color3", "SetToken requires a token name and Color3")
        local tokens = getTokens()
        assert(tokens[key] ~= nil, "Unknown theme token: " .. key)
        tokens[key] = color
        apply(tokens)
        syncPickers(colorControls)
        return true
    end
    function manager:Export() return exportTheme() end
    function manager:Import(raw) return importTheme(raw) end
    local selfWindow = self
    function manager:Reset()
        if activeScope == "Global" then KrynoxUI:SetTheme(config.DefaultTheme or "Krynox")
        else selfWindow:SetTheme(config.DefaultTheme or "Krynox") end
        syncPickers(colorControls)
        return true
    end
    function manager:Destroy()
        for _, item in ipairs({selector, jsonEditor, exportButton, importButton, reset}) do
            if item and item.Destroy then item:Destroy() end
        end
        for _, item in pairs(colorControls) do if item and item.Destroy then item:Destroy() end end
    end
    return manager
end

-- Optional clipboard adapter. Potassium documents setclipboard(text), alias toclipboard.
KrynoxUI.ClipboardAdapter = nil

function KrynoxUI:SetClipboardAdapter(adapter)
    assert(adapter == nil or type(adapter) == "function", "Clipboard adapter must be a function or nil")
    self.ClipboardAdapter = adapter
    return true
end

function KrynoxUI:CopyToClipboard(value)
    local text = tostring(value or "")
    if type(self.ClipboardAdapter) == "function" then
        local ok, result, detail = pcall(self.ClipboardAdapter, text)
        if not ok then return false, tostring(result) end
        if result == false then return false, tostring(detail or "Clipboard write failed") end
        return true
    end
    local writer = runtimeFunction("setclipboard") or runtimeFunction("toclipboard")
    if not writer then return false, "Clipboard API is unavailable in this runtime" end
    local ok, result = pcall(writer, text)
    if not ok then return false, tostring(result) end
    return true
end

function Section:AddCopyButton(config)
    config = config or {}
    assert(type(config.Text) == "string" or type(config.Value) == "string", "CopyButton requires Text or Value")
    assert(config.Callback == nil or type(config.Callback) == "function", "CopyButton Callback must be a function")
    local copyText, userCallback = config.Text or config.Value, config.Callback
    return self:AddButton({
        Title = config.Title or "Copy",
        Content = config.Content,
        Flag = config.Flag,
        Callback = function()
            local ok, err = KrynoxUI:CopyToClipboard(copyText)
            if ok then
                KrynoxUI:Notify({Title = config.SuccessTitle or "Copied", Content = config.SuccessText or "Text copied to clipboard"})
            else
                KrynoxUI:Notify({Title = config.ErrorTitle or "Copy unavailable", Content = err or "Clipboard write failed"})
            end
            if userCallback then invoke(userCallback, ok, err, copyText) end
        end,
    })
end

Section.AddSearchableDropdown = function(section, config)
    assert(type(config) == "table", "SearchableDropdown requires a configuration table")
    local copy = table.clone(config)
    copy.Searchable = true
    copy.SearchAlwaysVisible = copy.SearchAlwaysVisible ~= false
    return Section.AddDropdown(section, copy)
end
Section.AddToggleSwitch = Section.AddToggle
Section.AddCopy = Section.AddCopyButton

-- Optional micro-interaction helper inspired by the ZyronX reference.
-- It owns its tweens and input connections and can be destroyed safely.
local bounceRegistry = setmetatable({}, {__mode = "k"})

function KrynoxUI:AddBounce(guiObject, scaleFactor)
    assert(typeof(guiObject) == "Instance" and guiObject:IsA("GuiObject"), "AddBounce expects a GuiObject")
    scaleFactor = tonumber(scaleFactor) or 0.96
    assert(finite(scaleFactor) and scaleFactor > 0 and scaleFactor <= 1, "Bounce scale must be in (0, 1]")
    local existing = bounceRegistry[guiObject]
    if existing and not existing.destroyed then return existing end
    local scale = guiObject:FindFirstChildOfClass("UIScale")
    local ownsScale = scale == nil
    if not scale then scale = new("UIScale", guiObject, {Scale = 1}) end
    local connections = {}
    local destroyed = false
    local function animate(target)
        if destroyed or not guiObject.Parent then return end
        KrynoxUI:_Tween(scale, 0.14, {Scale = target})
    end
    connections[#connections + 1] = guiObject.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            animate(scaleFactor)
        end
    end)
    connections[#connections + 1] = guiObject.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            animate(1)
        end
    end)
    connections[#connections + 1] = guiObject.MouseLeave:Connect(function() animate(1) end)
    local handle = {Scale = scale, destroyed = false}
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed, destroyed = true, true
        KrynoxUI:_StopTween(scale)
        for _, connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        table.clear(connections)
        if bounceRegistry[guiObject] == self then bounceRegistry[guiObject] = nil end
        if scale and scale.Parent then
            if ownsScale then scale:Destroy() else scale.Scale = 1 end
        end
    end
    bounceRegistry[guiObject] = handle
    return handle
end

function Window:AddBounce(guiObject, scaleFactor)
    assert(not self.dead, "Window is destroyed")
    local handle = KrynoxUI:AddBounce(guiObject, scaleFactor)
    table.insert(self.connections, {Disconnect = function() handle:Destroy() end})
    return handle
end

-- Compact information icon inspired by the info affordances in the reference libraries.
-- It uses an owned popup and cleans up every connection with the visual handle.
function Section:AddInfoIcon(config)
    config = config or {}
    assert(type(config) == "table" and type(config.Text or config.Content) == "string",
        "InfoIcon requires Text or Content")
    ensureSectionMounted(self)
    assert(self.body, "The target section is not mounted")

    local row = frame(self.body, "InfoIconRow", UDim2.new(1, 0, 0, 28))
    row.LayoutOrder = #self.controls + 1
    row.BackgroundTransparency = 1
    local trigger = button(row, "InfoIcon", tostring(config.Icon or "ⓘ"), 1)
    trigger.Size = UDim2.fromOffset(28, 26)
    trigger.TextXAlignment = Enum.TextXAlignment.Center
    trigger.TextSize = 15
    trigger.BackgroundColor3 = config.BackgroundColor or field

    local popup = frame(self.window.surface, "InfoIconPopup", UDim2.fromOffset(
        math.clamp(tonumber(config.Width) or 240, 140, 420), 0), rail)
    popup.Visible = false
    popup.ZIndex = 90
    popup.AutomaticSize = Enum.AutomaticSize.Y
    popup.ClipsDescendants = true
    pad(popup, 10, 8)
    local content = label(popup, "InfoIconContent", tostring(config.Text or config.Content), 1,
        math.clamp(tonumber(config.TextSize) or 13, 10, 20), config.TextColor or ink)
    content.ZIndex = 91

    local handle = {window = self.window, row = row, popup = popup, trigger = trigger,
        heading = trigger, destroyed = false, connections = {}}
    local record = registerVisual(self, "InfoIcon", config.Title or "Information", row, handle)
    local function place()
        if handle.destroyed or self.window.dead then return end
        local surface = self.window.surface
        local surfaceSize = surface.AbsoluteSize
        local width = popup.AbsoluteSize.X
        local height = popup.AbsoluteSize.Y
        local x = math.clamp(trigger.AbsolutePosition.X, 0, math.max(0, surfaceSize.X - width))
        local y = trigger.AbsolutePosition.Y + trigger.AbsoluteSize.Y + 5
        if y + height > surfaceSize.Y then
            y = math.max(0, trigger.AbsolutePosition.Y - height - 5)
        end
        popup.Position = UDim2.fromOffset(x, y)
    end
    function handle:Open()
        if self.destroyed or self.window.dead then return false end
        popup.Visible = true
        task.defer(place)
        return true
    end
    function handle:Close()
        if self.destroyed then return end
        popup.Visible = false
    end
    function handle:Toggle()
        if popup.Visible then self:Close() else self:Open() end
    end
    function handle:SetText(value)
        assert(not self.destroyed and type(value) == "string", "InfoIcon is destroyed or text is invalid")
        content.Text = value
        if popup.Visible then task.defer(place) end
    end
    buttonActions[trigger] = function() handle:Toggle() end
    handle.connections[#handle.connections + 1] = trigger.Activated:Connect(function() handle:Toggle() end)
    handle.connections[#handle.connections + 1] = trigger.MouseEnter:Connect(function()
        if not self.window.input.TouchEnabled and config.Hover ~= false then handle:Open() end
    end)
    handle.connections[#handle.connections + 1] = trigger.MouseLeave:Connect(function()
        if not self.window.input.TouchEnabled and config.Hover ~= false then handle:Close() end
    end)
    return handle
end

Section.AddInfo = Section.AddInfoIcon

function Window:SetTransparency(value)
    assert(not self.dead, "Window is destroyed")
    local alpha = tonumber(value)
    assert(alpha and alpha == alpha and alpha >= 0 and alpha <= 1,
        "Transparency must be a number between 0 and 1")
    self.transparency = alpha
    if self.panel then self.panel.BackgroundTransparency = alpha end
    return alpha
end

function Window:GetTransparency()
    return self.transparency or (self.panel and self.panel.BackgroundTransparency) or 0
end


function KrynoxUI:GetRuntimeCapabilities()
    local names = {"readfile", "writefile", "appendfile", "listfiles", "makefolder", "isfile", "isfolder",
        "delfile", "delfolder", "getcustomasset", "setclipboard", "toclipboard"}
    local result = {ExecutorFilesystem = {}, Roblox = true}
    for _, name in ipairs(names) do result.ExecutorFilesystem[name] = runtimeFunction(name) ~= nil end
    result.ExecutorFilesystem.FolderSupport = result.ExecutorFilesystem.makefolder or result.ExecutorFilesystem.isfolder
    result.ExecutorFilesystem.Available = result.ExecutorFilesystem.readfile
        and result.ExecutorFilesystem.writefile and result.ExecutorFilesystem.FolderSupport
    result.ExecutorFilesystem.ListAvailable = result.ExecutorFilesystem.listfiles == true
    result.ExecutorFilesystem.DeleteAvailable = result.ExecutorFilesystem.delfile == true
    result.AssetResolver = result.ExecutorFilesystem.getcustomasset == true
    result.Clipboard = result.ExecutorFilesystem.setclipboard or result.ExecutorFilesystem.toclipboard
    local candidates, failures, available = guiParentCandidates("Auto")
    local active = windows[#windows]
    result.DetectedEnvironment = (runtimeFunction("gethui") or runtimeFunction("get_hidden_gui") or result.ExecutorFilesystem.readfile
        or result.ExecutorFilesystem.writefile) and "Executor" or "RobloxClient"
    result.GUIParenting = {
        Available = available,
        CandidateOrder = {},
        FailedChecks = failures,
        PreferredParentName = active and active.runtimeReport and active.runtimeReport.PreferredParentName or "gethui",
        SelectedParentName = active and active.runtimeReport and active.runtimeReport.SelectedParentName or nil,
        SelectedParent = active and active.runtimeReport and active.runtimeReport.SelectedParent or nil,
        FallbackUsed = active and active.runtimeReport and active.runtimeReport.FallbackUsed or false,
    }
    for _, candidate in ipairs(candidates) do
        result.GUIParenting.CandidateOrder[#result.GUIParenting.CandidateOrder + 1] = candidate.Name
    end
    return result
end

function Window:SetTitle(value)
    assert(not self.dead and type(value) == "string", "SetTitle requires a live window and string")
    if self.titleLabel then self.titleLabel.Text = value end
end
function Window:Toggle()
    if self.dead then return end
    self:SetVisible(not self:IsVisible())
end
Window.Show = function(self) self:SetVisible(true) end
Window.Hide = function(self) self:SetVisible(false) end
Window.ToggleUI = Window.Toggle

function Section:AddPlayerList(config)
    local section = self
    config = config or {}
    assert(type(config) == "table", "PlayerList config must be a table")
    assert(config.Callback == nil or type(config.Callback) == "function", "PlayerList Callback must be a function")
    ensureSectionMounted(self)
    assert(self.body, "The target section is not mounted")
    local players = game:GetService("Players")
    local row = stack(self.body, "PlayerList", #self.controls + 1, 4)
    local title = label(row, "PlayerListTitle", tostring(config.Title or "Players"), 1, 14, ink)
    local search = textbox(row, "PlayerSearch", config.SearchPlaceholder or "Search players", 2)
    local listFrame = scroll(row, "PlayerEntries")
    listFrame.Size = UDim2.new(1, 0, 0, math.clamp(tonumber(config.Height) or 160, 64, 520))
    pad(listFrame, 4, 4); list(listFrame, 3)
    local handle = {window = self.window, section = self, entries = {}, selected = nil, destroyed = false,
        connections = {}, heading = title, disabled = config.Disabled == true}
    local record
    local function refresh(leaving)
        if handle.destroyed or section.window.dead then return end
        for _, item in pairs(handle.entries) do item:Destroy() end
        table.clear(handle.entries)
        local query = search.Text:lower()
        local current = players:GetPlayers()
        table.sort(current, function(a, b) return a.Name:lower() < b.Name:lower() end)
        local count = 0
        for _, player in ipairs(current) do
            if player ~= leaving and (config.IncludeLocalPlayer == true or player ~= players.LocalPlayer)
                and (query == "" or player.Name:lower():find(query, 1, true)
                    or player.DisplayName:lower():find(query, 1, true)) then
                count += 1
                local selectedPlayer = player
                local entry = button(listFrame, "PlayerEntry", selectedPlayer.DisplayName .. "  (@" .. selectedPlayer.Name .. ")", count, function()
                    handle.selected = selectedPlayer
                    invoke(config.Callback, selectedPlayer)
                end)
                entry.TextSize = 12
                applyDisabledState(entry, sectionIsDisabled(section), handle.disabled == true)
                handle.entries[player] = entry
            end
        end
    end
    handle.connections[#handle.connections + 1] = search:GetPropertyChangedSignal("Text"):Connect(refresh)
    handle.connections[#handle.connections + 1] = players.PlayerAdded:Connect(refresh)
    handle.connections[#handle.connections + 1] = players.PlayerRemoving:Connect(function(player)
        if handle.selected == player then handle.selected = nil end
        refresh(player)
    end)
    function handle:GetSelected()
        if self.destroyed or section.window.dead then return nil end
        return self.selected
    end
    function handle:Refresh()
        if self.destroyed or section.window.dead then return false end
        refresh()
        return true
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        for _, connection in ipairs(self.connections) do pcall(function() connection:Disconnect() end) end
        for _, item in pairs(self.entries) do item:Destroy() end
        self.selected = nil
        table.clear(self.entries); row:Destroy()
        local i = table.find(self.section.controls, record); if i then table.remove(self.section.controls, i) end
    end
    handle.section = self
    record = registerVisual(self, "PlayerList", config.Title or "Players", row, handle)
    refresh()
    return handle
end

function Window:CreateBackground(config)
    assert(not self.dead, "Window is destroyed")
    config = config or {}
    assert(type(config) == "table", "Background config must be a table")
    assert(config.Image == nil or type(config.Image) == "string", "Background Image must be an asset URI string")
    if self.backgroundHandle then
        self.backgroundHandle:Destroy()
    elseif self.backgroundImage then
        self.backgroundImage:Destroy()
        self.backgroundImage = nil
    end
    local image = new("ImageLabel", self.panel, {
        Name = "KrynoxBackground", Size = full, Position = UDim2.fromScale(0, 0),
        BackgroundTransparency = 1, Image = tostring(config.Image or ""),
        ImageTransparency = math.clamp(tonumber(config.Transparency) or 0.85, 0, 1),
        ScaleType = config.ScaleType or Enum.ScaleType.Crop, ZIndex = 1,
    })
    self.backgroundImage = image
    if self.workspace then self.workspace.ZIndex = 2 end
    local imageRef = image
    local backgroundHandle = {destroyed = false, window = self, image = imageRef}
    function backgroundHandle:SetImage(value)
        assert(not self.destroyed and image and image.Parent, "Background is destroyed")
        assert(type(value) == "string", "Background image must be an asset URI")
        image.Image = value
    end
    function backgroundHandle:SetTransparency(value)
        assert(not self.destroyed and image and image.Parent, "Background is destroyed")
        local alpha = tonumber(value)
        assert(finite(alpha) and alpha >= 0 and alpha <= 1, "Transparency must be between 0 and 1")
        image.ImageTransparency = alpha
    end
    function backgroundHandle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        if image then image:Destroy(); image = nil end
        if self.window and self.window.backgroundImage == imageRef then self.window.backgroundImage = nil end
        if self.window and self.window.backgroundHandle == self then self.window.backgroundHandle = nil end
        self.image = nil
    end
    self.backgroundHandle = backgroundHandle
    return backgroundHandle
end

KrynoxUI.CreateWindow = function(self, config) return self:Window(config) end
KrynoxUI.AddNotification = function(self, config) return self:Notify(config) end
Window.SetBackground = Window.CreateBackground
Window.ToggleSearch = function(self)
    if self.searchView then self:CloseSearch() else self:OpenSearch() end
end

function Window:GetControls(includeNested)
    local result, seen, visitedSections = {}, {}, {}
    local function collect(section)
        if visitedSections[section] then return end
        visitedSections[section] = true
        for _, control in ipairs(section.controls) do
            if not seen[control] then seen[control] = true; result[#result + 1] = control.handle or control end
            if includeNested then
                local nested = control.handle and control.handle.groupSection
                if nested then collect(nested) end
                for _, group in ipairs(control.handle and control.handle.groupSections or {}) do collect(group) end
            end
        end
    end
    for _, tab in ipairs(self.tabs) do for _, section in ipairs(tab.sections) do collect(section) end end
    return result
end

function Window:FindControls(query)
    query = tostring(query or ""):lower()
    local results = {}
    for _, handle in ipairs(self:GetControls(true)) do
        local title = handle.title or (handle.caption and handle.caption.Text) or ""
        if query == "" or tostring(title):lower():find(query, 1, true) then
            results[#results + 1] = handle
        end
    end
    return results
end

function Window:SetMinimizeKey(value)
    assert(not self.dead, "Window is destroyed")
    local key = keyCode(value)
    if self.conflictPolicy == "Reject" and key ~= self.minKey then
        local owner = bindingConflict(self, nil, key)
        if owner then return false, "Key already assigned to " .. owner end
    end
    self.minKey = key
    if self.footerShortcut then self.footerShortcut.Text=(key and key.Name or "Unbound").." / Toggle" end
    return self.minKey
end

function Section:SetTitle(value)
    assert(not self.dead and not self.window.dead and type(value) == "string", "Section title must be a string")
    self.name = value
    if self.heading then
        self.heading.Text = value
    end
    if self.window.refreshSearch then self.window.refreshSearch() end
end

function KrynoxUI:RegisterIcon(name, glyph)
    assert(type(name) == "string" and name ~= "", "Icon name is required")
    assert(type(glyph) == "string" and glyph ~= "", "Icon glyph must be a nonempty string")
    KrynoxUI.Icons[name] = glyph
    return true
end
function KrynoxUI:GetIcon(name)
    return KrynoxUI.Icons[name]
end
function KrynoxUI:GetIcons()
    local result = {}
    for name, glyph in pairs(KrynoxUI.Icons) do result[name] = glyph end
    return result
end

function Window:SetSubtitle(value)
    assert(not self.dead, "Window is destroyed")
    value = tostring(value or "")
    if value == "" then
        if self.subtitleLabel then self.subtitleLabel:Destroy(); self.subtitleLabel = nil end
        if self.titleLabel then
            self.titleLabel.Position = UDim2.fromOffset(self.titleLeft, 0)
            self.titleLabel.Size = UDim2.new(1, -self.titleRight - self.titleLeft, 1, 0)
            self.titleLabel.TextSize = 19
            self.titleLabel.TextYAlignment = Enum.TextYAlignment.Center
        end
        layout(self)
        return
    end
    if not self.subtitleLabel then
        self.subtitleLabel = label(self.titleLabel.Parent, "Subtitle", value, 0, 11, muted)
    end
    self.subtitleLabel.Text = value
    self.subtitleLabel.Position = UDim2.fromOffset(self.titleLeft, 27)
    self.subtitleLabel.Size = UDim2.new(1, -self.titleRight - self.titleLeft, 0, 17)
    self.subtitleLabel.AutomaticSize = Enum.AutomaticSize.None
    self.subtitleLabel.TextWrapped=false; self.subtitleLabel.TextTruncate=Enum.TextTruncate.AtEnd
    self.subtitleLabel.TextYAlignment = Enum.TextYAlignment.Top
    self.titleLabel.Position = UDim2.fromOffset(self.titleLeft, 1)
    self.titleLabel.Size = UDim2.new(1, -self.titleRight - self.titleLeft, 0, 27)
    self.titleLabel.TextSize = 17
    self.titleLabel.TextYAlignment = Enum.TextYAlignment.Bottom
    layout(self)
end

function Window:SetPosition(position)
    assert(not self.dead, "Window is destroyed")
    local viewport = self.surface.AbsoluteSize
    local x, y
    if typeof(position) == "Vector2" then
        assert(finite(position.X) and finite(position.Y), "Position coordinates must be finite")
        x, y = position.X, position.Y
    else
        assert(typeof(position) == "UDim2", "Position must be Vector2 or UDim2")
        assert(finite(position.X.Scale) and finite(position.X.Offset)
            and finite(position.Y.Scale) and finite(position.Y.Offset), "Position components must be finite")
        x = viewport.X * position.X.Scale + position.X.Offset
        y = viewport.Y * position.Y.Scale + position.Y.Offset
    end
    self.x, self.y = x, y
    layout(self)
    return self.panel.Position
end
function Window:GetPosition()
    if self.dead then return nil end
    return self.panel.AbsolutePosition
end

-- ===== SOURCE UNIT: 07_version.lua =====
function KrynoxUI:GetVersion()
    return "0.19.0-rc.5"
end

KrynoxUI.Themes = themePresets
KrynoxUI:SetTheme("Krynox")

-- ===== SOURCE UNIT: 08_keybind_list.lua =====
-- KrynoxUI Keybind List overlay.
-- A window owns its overlays; no global input hooks or external assets are used.

local keybindPositions = {
    TopLeft = {Anchor = Vector2.new(0, 0), X = 0, Y = 0},
    TopRight = {Anchor = Vector2.new(1, 0), X = 1, Y = 0},
    BottomLeft = {Anchor = Vector2.new(0, 1), X = 0, Y = 1},
    BottomRight = {Anchor = Vector2.new(1, 1), X = 1, Y = 1},
}

local function keybindKeyName(key)
    if not key then return "OFF" end
    local aliases = {
        MouseButton1 = "MB1", MouseButton2 = "MB2", MouseButton3 = "MB3",
        LeftShift = "L-SHIFT", RightShift = "R-SHIFT",
        LeftControl = "L-CTRL", RightControl = "R-CTRL",
        LeftAlt = "L-ALT", RightAlt = "R-ALT",
        Return = "ENTER", Backspace = "BACK", CapsLock = "CAPS",
        PageUp = "PGUP", PageDown = "PGDN", Delete = "DEL",
        Insert = "INS", Escape = "ESC", Space = "SPACE",
    }
    return aliases[key.Name] or string.upper(key.Name)
end

local function keybindListZIndex(root, base)
    root.ZIndex = base
    for _, object in ipairs(root:GetDescendants()) do
        if object:IsA("GuiObject") then object.ZIndex = base + 1 end
    end
end

local function keybindListPalette(w)
    return w.theme or defaultPalette
end

local function keybindListCorner(handle, corner)
    local spec = keybindPositions[corner]
    if not spec then return false end
    local box = handle.frame
    box.AnchorPoint = spec.Anchor
    box.Position = UDim2.new(spec.X, spec.X == 0 and handle.margin or -handle.margin,
        spec.Y, spec.Y == 0 and handle.margin or -handle.margin)
    handle.position = corner
    return true
end

function Window:CreateKeybindList(config)
    assert(not self.dead, "Window is destroyed")
    config = config or {}
    assert(type(config) == "table", "KeybindList config must be a table")
    assert(config.Title == nil or type(config.Title) == "string", "KeybindList Title must be a string")
    assert(config.OnlyActive == nil or type(config.OnlyActive) == "boolean", "OnlyActive must be a boolean")
    assert(config.Visible == nil or type(config.Visible) == "boolean", "Visible must be a boolean")
    assert(config.Draggable == nil or type(config.Draggable) == "boolean", "Draggable must be a boolean")
    assert(config.MaxVisible == nil or (finite(config.MaxVisible) and config.MaxVisible >= 1), "MaxVisible must be a positive number")
    assert(config.Width == nil or (finite(config.Width) and config.Width >= 180), "Width must be at least 180")
    assert(config.Margin == nil or (finite(config.Margin) and config.Margin >= 0), "Margin must be a non-negative number")

    local w = self
    local palette = keybindListPalette(w)
    local requestedKey = config.Key
    if requestedKey == nil then requestedKey = "K" end
    if requestedKey == false then requestedKey = nil end
    local toggleKey = keyCode(requestedKey)
    if w.conflictPolicy == "Reject" then
        local owner = bindingConflict(w, nil, toggleKey)
        assert(not owner, "Key already assigned to " .. tostring(owner))
    end
    if toggleKey and toggleKey.Name == "Unknown" then toggleKey = nil end
    local width = math.clamp(config.Width or 252, 180, 420)
    local margin = config.Margin or 14
    local maxVisible = math.clamp(math.floor(config.MaxVisible or 8), 1, 20)
    local startPosition = config.Position or "TopLeft"
    assert(keybindPositions[startPosition] or typeof(startPosition) == "UDim2",
        "Position must be TopLeft, TopRight, BottomLeft, BottomRight, or UDim2")

    local box = frame(w.surface, "KrynoxKeybindList", UDim2.fromOffset(width, 0), palette.Rail)
    box.AutomaticSize = Enum.AutomaticSize.Y
    box.ClipsDescendants = true
    box.Visible = config.Visible ~= false
    pad(box, 10, 9)
    list(box, 7)
    new("UICorner", box, {CornerRadius = UDim.new(0, 10)})
    new("UIStroke", box, {Color = palette.Accent, Transparency = 0.58, Thickness = 1})

    local accentLine = frame(box, "AccentLine", UDim2.new(1, 0, 0, 2), palette.Accent)
    accentLine.LayoutOrder = 0
    local header = frame(box, "Header", UDim2.new(1, 0, 0, 28))
    header.LayoutOrder = 1
    header.Active = true
    local title = label(header, "Title", config.Title or "KRYNOX // KEYBINDS", 1, 11, palette.Text)
    title.AutomaticSize = Enum.AutomaticSize.None
    title.Position = UDim2.fromOffset(2, 0)
    title.Size = UDim2.new(1, -84, 1, 0)
    title.Font = Enum.Font.GothamBold
    title.TextTruncate = Enum.TextTruncate.AtEnd
    local count = label(header, "Count", "00", 2, 10, palette.Accent)
    count.AutomaticSize = Enum.AutomaticSize.None
    count.AnchorPoint = Vector2.new(1, 0.5)
    count.Position = UDim2.new(1, -36, 0.5, 0)
    count.Size = UDim2.fromOffset(26, 22)
    count.Font = Enum.Font.Code
    count.TextXAlignment = Enum.TextXAlignment.Center
    count.TextYAlignment = Enum.TextYAlignment.Center
    local keyCap = new("TextLabel", header, {
        Name = "ToggleKey", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(30, 21), BackgroundColor3 = palette.Field, BorderSizePixel = 0,
        Font = Enum.Font.Code, Text = keybindKeyName(toggleKey), TextSize = 9,
        TextColor3 = palette.Text, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    new("UICorner", keyCap, {CornerRadius = UDim.new(0, 5)})

    local entries = new("ScrollingFrame", box, {
        Name = "Entries", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 28),
        CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3,
        ScrollBarImageColor3 = palette.Accent, BorderSizePixel = 0,
        BackgroundTransparency = 1, ClipsDescendants = true,
    })
    list(entries, 4)

    local handle = {
        window = w, frame = box, header = header, titleLabel = title,
        countLabel = count, keyLabel = keyCap, entries = entries,
        key = toggleKey, margin = margin, position = startPosition,
        onlyActive = config.OnlyActive == true, visible = config.Visible ~= false,
        draggable = config.Draggable ~= false, maxVisible = maxVisible,
        width = width, destroyed = false, connections = {},
    }

    local slots = {}
    local emptyLabel
    local function currentBinds()
        local result = {}
        for _, bind in ipairs(w.binds) do
            if usableBinding(bind) and bind.value ~= nil and bind.value.Name ~= "Unknown" then
                if not handle.onlyActive or bind.active == true then
                    result[#result + 1] = bind
                end
            end
        end
        table.sort(result, function(a, b)
            local an, bn = string.lower(a.title or ""), string.lower(b.title or "")
            if an == bn then return keybindKeyName(a.value) < keybindKeyName(b.value) end
            return an < bn
        end)
        return result
    end

    function handle:Refresh()
        if self.destroyed or w.dead or not self.entries then return false end
        local palette = keybindListPalette(w)
        self.frame.BackgroundColor3 = palette.Rail
        self.entries.ScrollBarImageColor3 = palette.Accent
        local previousCanvas = self.entries.CanvasPosition
        local retained = {}
        local binds = currentBinds()
        local total = #binds
        local visibleCount = math.min(total, self.maxVisible)
        self.countLabel.Text = string.format("%02d", total)
        self.entries.Size = UDim2.new(1, 0, 0, total > 0 and (visibleCount * 30 + math.max(0, visibleCount - 1) * 4) or 28)
        if total == 0 then
            local emptyText = self.onlyActive and "No active keybinds" or "No keybinds configured"
            local empty = emptyLabel or label(self.entries, "EmptyState", emptyText, 1, 11, palette.Muted)
            emptyLabel = empty
            empty.Text, empty.TextColor3, empty.Visible = emptyText, palette.Muted, true
            empty.Size = UDim2.new(1, 0, 0, 28)
            empty.AutomaticSize = Enum.AutomaticSize.None
            empty.TextXAlignment = Enum.TextXAlignment.Center
            empty.TextYAlignment = Enum.TextYAlignment.Center
        else
            if emptyLabel then emptyLabel.Visible = false end
            for index, bind in ipairs(binds) do
                retained[bind] = true
                local slot = slots[bind]
                local active = bind.active == true
                if not slot then
                    local row = frame(self.entries, "BindRow", UDim2.new(1, -2, 0, 30), palette.Field)
                    row.LayoutOrder = index
                    row.BackgroundTransparency = active and 0 or 0.12
                    new("UICorner", row, {CornerRadius = UDim.new(0, 6)})

                    local dot = frame(row, "State", UDim2.fromOffset(6, 6), active and palette.Accent or palette.Muted)
                    dot.AnchorPoint = Vector2.new(0, 0.5)
                    dot.Position = UDim2.fromOffset(8, 15)
                    dot.BackgroundTransparency = active and 0 or 0.35
                    new("UICorner", dot, {CornerRadius = UDim.new(1, 0)})

                    local name = label(row, "BindName", tostring(bind.title or "Untitled"), index, 11, palette.Text)
                    name.AutomaticSize = Enum.AutomaticSize.None
                    name.Position = UDim2.fromOffset(22, 0)
                    name.Size = UDim2.new(0.44, -22, 1, 0)
                    name.TextTruncate = Enum.TextTruncate.AtEnd
                    name.TextYAlignment = Enum.TextYAlignment.Center

                    local mode = label(row, "Mode", string.upper(bind.mode or "Press"), index, 8, active and palette.Accent or palette.Muted)
                    mode.AutomaticSize = Enum.AutomaticSize.None
                    mode.Position = UDim2.new(0.48, 0, 0, 0)
                    mode.Size = UDim2.new(0.22, 0, 1, 0)
                    mode.TextXAlignment = Enum.TextXAlignment.Center
                    mode.TextYAlignment = Enum.TextYAlignment.Center
                    mode.Font = Enum.Font.GothamMedium

                    local keyText = new("TextLabel", row, {
                        Name = "Key", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
                        Size = UDim2.fromOffset(54, 20), BackgroundColor3 = palette.Background,
                        BorderSizePixel = 0, Font = Enum.Font.Code, Text = keybindKeyName(bind.value),
                        TextSize = 9, TextColor3 = palette.Text, TextTruncate = Enum.TextTruncate.AtEnd,
                    })
                    new("UICorner", keyText, {CornerRadius = UDim.new(0, 4)})
                    slot = {row = row, dot = dot, name = name, mode = mode, key = keyText}
                    slots[bind] = slot
                    keybindListZIndex(row, 41)
                end
                slot.row.LayoutOrder, slot.row.BackgroundColor3 = index, palette.Field
                slot.row.BackgroundTransparency = active and 0 or 0.12
                slot.dot.BackgroundColor3 = active and palette.Accent or palette.Muted
                slot.dot.BackgroundTransparency = active and 0 or 0.35
                slot.name.Text, slot.name.TextColor3 = bind.title, palette.Text
                slot.mode.Text, slot.mode.TextColor3 = string.upper(bind.mode), slot.dot.BackgroundColor3
                slot.key.Text, slot.key.TextColor3 = keybindKeyName(bind.value), palette.Text
                slot.key.BackgroundColor3 = palette.Background
            end
        end
        for bind, slot in pairs(slots) do
            if not retained[bind] then slot.row:Destroy(); slots[bind] = nil end
        end
        self.entries.CanvasPosition = Vector2.new(0, math.min(previousCanvas.Y, math.max(0, self.entries.AbsoluteCanvasSize.Y - self.entries.AbsoluteSize.Y)))
        return true
    end

    function handle:SetKey(value)
        if self.destroyed then return false, "Keybind list is destroyed" end
        if value == false then value = nil end
        local nextKey = keyCode(value)
        if nextKey and nextKey.Name == "Unknown" then nextKey = nil end
        if w.conflictPolicy == "Reject" and nextKey ~= self.key then
            local owner = bindingConflict(w, nil, nextKey)
            if owner then return false, "Key already assigned to " .. owner end
        end
        self.key = nextKey
        self.keyLabel.Text = keybindKeyName(nextKey)
        return true
    end
    function handle:GetKey()
        if self.destroyed then return nil end
        return self.key
    end
    function handle:SetVisible(value)
        if self.destroyed then return false, "Keybind list is destroyed" end
        self.visible = value == true
        self.frame.Visible = self.visible
        if self.visible then self:Refresh(); animateScale(self.frame, 0.97) end
        return self.visible
    end
    function handle:IsVisible()
        return not self.destroyed and self.visible == true
    end
    function handle:Toggle()
        if self.destroyed then return false end
        return self:SetVisible(not self.visible)
    end
    function handle:SetOnlyActive(value)
        if self.destroyed then return false, "Keybind list is destroyed" end
        assert(type(value) == "boolean", "OnlyActive must be a boolean")
        self.onlyActive = value
        self:Refresh()
        return self.onlyActive
    end
    function handle:GetOnlyActive()
        if self.destroyed then return nil end
        return self.onlyActive
    end
    function handle:SetPosition(value)
        if self.destroyed then return false, "Keybind list is destroyed" end
        if type(value) == "string" then
            assert(keybindPositions[value], "Unknown KeybindList position: " .. value)
            return keybindListCorner(self, value)
        end
        assert(typeof(value) == "UDim2", "Position must be a corner name or UDim2")
        self.frame.AnchorPoint = Vector2.new(0, 0)
        self.frame.Position = value
        self.position = "Custom"
        return true
    end
    function handle:GetPosition()
        if self.destroyed then return nil end
        return self.frame.Position
    end
    function handle:SetMargin(value)
        if self.destroyed then return false, "Keybind list is destroyed" end
        assert(finite(value) and value >= 0, "Margin must be a non-negative number")
        self.margin = value
        if keybindPositions[self.position] then keybindListCorner(self, self.position) end
        return true
    end
    function handle:SetDraggable(value)
        if self.destroyed then return false, "Keybind list is destroyed" end
        assert(type(value) == "boolean", "Draggable must be a boolean")
        self.draggable = value
        if not value and w.drag and w.drag.owner == self then w.drag = nil end
        return true
    end
    function handle:SetTitle(value)
        if self.destroyed then return false, "Keybind list is destroyed" end
        assert(type(value) == "string", "Title must be a string")
        self.titleLabel.Text = value
        return true
    end
    function handle:SetWidth(value)
        if self.destroyed then return false, "Keybind list is destroyed" end
        assert(finite(value) and value >= 180, "Width must be at least 180")
        self.width = math.clamp(value, 180, 420)
        self.frame.Size = UDim2.fromOffset(self.width, 0)
        self:Refresh()
        return true
    end
    function handle:SetMaxVisible(value)
        if self.destroyed then return false, "Keybind list is destroyed" end
        assert(finite(value) and value >= 1, "MaxVisible must be a positive number")
        self.maxVisible = math.clamp(math.floor(value), 1, 20)
        self:Refresh()
        return true
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        if w.drag and w.drag.owner == self then w.drag = nil end
        for _, connection in ipairs(self.connections) do pcall(function() connection:Disconnect() end) end
        table.clear(self.connections)
        local index = table.find(w.keybindLists, self)
        if index then table.remove(w.keybindLists, index) end
        table.clear(slots)
        emptyLabel = nil
        if self.frame then self.frame:Destroy() end
        self.frame, self.header, self.titleLabel, self.countLabel, self.keyLabel, self.entries = nil, nil, nil, nil, nil, nil
        self.window = nil
    end

    handle.connections[#handle.connections + 1] = header.InputBegan:Connect(function(input)
        if handle.destroyed or not handle.draggable or not isPointer(input) then return end
        local startX, startY = input.Position.X, input.Position.Y
        local startPosition = box.AbsolutePosition - w.surface.AbsolutePosition
        local previousDrag = w.drag
        trackPointer(w, input, function(x, y)
            if handle.destroyed or w.dead or not box.Parent then return end
            local viewport = w.surface.AbsoluteSize
            local maxX = math.max(4, viewport.X - box.AbsoluteSize.X - 4)
            local maxY = math.max(4, viewport.Y - box.AbsoluteSize.Y - 4)
            local nextX = math.clamp(startPosition.X + x - startX, 4, maxX)
            local nextY = math.clamp(startPosition.Y + y - startY, 4, maxY)
            box.AnchorPoint = Vector2.new(0, 0)
            box.Position = UDim2.fromOffset(nextX, nextY)
            handle.position = "Custom"
        end)
        if w.drag and w.drag ~= previousDrag and w.drag.input == input then w.drag.owner = handle end
    end)

    if keybindPositions[startPosition] then
        keybindListCorner(handle, startPosition)
    else
        handle:SetPosition(startPosition)
    end
    keybindListZIndex(box, 40)
    table.insert(w.keybindLists, handle)
    handle:Refresh()
    return handle
end

refreshKeybindLists = function(w)
    if not w or w.dead then return end
    for index = #(w.keybindLists or {}), 1, -1 do
        local handle = w.keybindLists[index]
        if handle and not handle.destroyed then
            if handle.visible then
                local ok, message = pcall(handle.Refresh, handle)
                if not ok then warn("[Krynox UI] KeybindList refresh failed: " .. tostring(message)) end
            end
        else
            table.remove(w.keybindLists, index)
        end
    end
end

-- ===== SOURCE UNIT: 09_navigation.lua =====
function Tab:UpdateLabel()
    local text = self.prefix .. self.name
    if self.badge ~= "" then text ..= "   · " .. self.badge end
    -- Descriptions stay in the page header; one-line navigation avoids clipped text.
    if self.navTitle then self.navTitle.Text=text; self.button.TextTransparency=1 end
    self.button.Text=text
end

function Tab:SetTitle(text)
    assert(not self.dead and type(text) == "string", "Expected a live tab and title")
    self.name = text
    if self.pageTitle then self.pageTitle.Text = text end
    self:UpdateLabel()
    self.window:FilterTabs(self.window.tabFilter)
    if self.window.refreshSearch then self.window.refreshSearch() end
end

function Tab:SetBadge(value)
    assert(not self.dead, "Tab is destroyed")
    self.badge = tostring(value or "")
    self:UpdateLabel()
end

function Window:FilterTabs(query)
    assert(not self.dead, "Window is destroyed")
    self.tabFilter = tostring(query or ""):lower()
    local order, count = 0, 0
    local function show(tab, groupMatch)
        local text = (tab.name .. " " .. tab.description .. " " .. tab.badge):lower()
        local matches = tab.visible and (groupMatch or text:find(self.tabFilter, 1, true) ~= nil)
        order += 1
        tab.button.LayoutOrder, tab.button.Visible = order, matches
        if matches then count += 1 end
        return matches
    end
    for _, item in ipairs(self.navItems) do
        if item.children then
            order += 1
            item.heading.LayoutOrder = order
            local before = count
            local groupMatch = item.name:lower():find(self.tabFilter, 1, true) ~= nil
            for _, child in ipairs(item.children) do show(child, groupMatch) end
            item.heading.Visible = count > before or (self.tabFilter == "" and #item.children == 0)
        else
            show(item, false)
        end
    end
    return count
end

function Window:AddTabSection(config)
    assert(not self.dead, "Window is destroyed")
    local name = type(config) == "table" and (config.Name or config.Title) or config
    assert(type(name) == "string" and name ~= "", "Tab section requires a name")
    local group = {name = name, window = self, children = {}}
    group.heading = label(self.nav, "NavigationGroup", name, 1, 12, (self.theme or defaultPalette).Muted)
    group.heading.Font = Enum.Font.GothamBold
    group.heading.Size, group.heading.AutomaticSize = UDim2.fromOffset(115, 30), Enum.AutomaticSize.None
    pad(group.heading, 10, 0)
    table.insert(self.navItems, group)
    function group:AddTab(options)
        assert(not self.dead and not self.window.dead, "Group is destroyed")
        local cfg = table.clone(options)
        cfg.Group = self
        return self.window:AddTab(cfg)
    end
    group.CreateTab = group.AddTab
    function group:Destroy()
        if self.dead or self.window.dead then return end
        self.dead = true
        for _, tab in ipairs(table.clone(self.children)) do tab:Destroy() end
        self.heading:Destroy()
        removeItem(self.window.navItems, self)
        self.window:FilterTabs(self.window.tabFilter)
    end
    self:FilterTabs(self.tabFilter)
    return group
end

function Tab:SetVisible(visible)
    assert(not self.dead and not self.window.dead, "Tab is destroyed")
    local w = self.window
    self.visible = visible == true
    if not self.visible and w.active == self then
        selectTab(w, nil)
        for _, tab in ipairs(w.tabs) do if tab.visible then tab:Select(); break end end
    elseif self.visible and not w.active then
        self:Select()
    end
    w:FilterTabs(w.tabFilter)
    for _, bind in ipairs(w.binds) do if not usableBinding(bind) then releaseBinding(bind) end end
    refreshKeybindLists(w)
    if w.refreshSearch then w.refreshSearch() end
end

function Section:Destroy()
    if self.dead then return end
    self.dead = true
    for _, record in ipairs(table.clone(self.controls)) do record.handle:Destroy() end
    if self.container then self.container:Destroy() end
    removeItem(self.tab.sections, self)
    self.container, self.body, self.heading = nil, nil, nil
end

function Tab:Destroy()
    if self.dead or self.window.dead then return end
    local w = self.window
    self:SetVisible(false)
    self.dead = true
    for _, section in ipairs(table.clone(self.sections)) do section:Destroy() end
    removeItem(w.tabs, self)
    removeItem(self.group and self.group.children or w.navItems, self)
    self.button:Destroy()
    if self.page then self.page:Destroy() end
    w:FilterTabs(w.tabFilter)
end

function Window:Maximize()
    if self.dead or self.maximized then return end
    self.savedBounds = {size = self.requestedSize, x = self.x, y = self.y}
    self.maximized = true
    if self.maxIcon then self.maxIcon.Image="rbxassetid://"..obsidianIcons.minimize elseif self.maxButton then self.maxButton.Text="▣" end
    self.x, self.y = nil, nil
    self:SetSize(UDim2.fromScale(1, 1))
end

function Window:Unmaximize()
    if self.dead or not self.maximized then return end
    local old = self.savedBounds
    self.maximized, self.savedBounds, self.x, self.y = false, nil, old.x, old.y
    if self.maxIcon then self.maxIcon.Image="rbxassetid://"..obsidianIcons.maximize elseif self.maxButton then self.maxButton.Text="□" end
    self:SetSize(old.size)
end

function Window:AddHeaderAction(config)
    assert(not self.dead and type(config) == "table" and type(config.Title) == "string"
        and type(config.Callback) == "function", "Header action requires Title and Callback")
    local item = {Title = config.Title, Callback = config.Callback}
    table.insert(self.headerActions, item)
    return {Destroy = function() removeItem(self.headerActions, item) end}
end

function Window:Focus()
    if self.dead or windows[#windows] == self then return end
    removeItem(windows, self)
    table.insert(windows, self)
    for index, window in ipairs(windows) do window.screen.DisplayOrder = index end
end

function Window:SetBlur(size)
    assert(not self.dead, "Window is destroyed")
    if size == true then size = 8 elseif size == false then size = 0 end
    assert(finite(size) and size >= 0 and size <= 56, "Blur size must be between 0 and 56")
    if size == 0 then
        if self.blur then self.blur:Destroy(); self.blur = nil end
        return
    end
    self.blur = self.blur or new("BlurEffect", game:GetService("Lighting"), {Name = "KrynoxWindowBlur"})
    self.blur.Size, self.blur.Enabled = size, self:IsVisible()
end

function Window:CancelClose()
    if self.closingScale then
        KrynoxUI:_StopTween(self.closingScale)
        self.closingScale.Scale = 1
        self.closingScale = nil
    end
end

function Window:Close()
    if self.dead or not self:IsVisible() or self.closingScale then return end
    local scale = self.panel:FindFirstChild("KrynoxTransition") or new("UIScale", self.panel, {Name = "KrynoxTransition"})
    self.closingScale = scale
    KrynoxUI:_Tween(scale, 0.12, {Scale = 0.97}, function()
        self.closingScale = nil
        if not self.dead then self:Minimize(); scale.Scale = 1 end
    end)
end

function Window:OpenWindowMenu()
    local buttons = table.clone(self.headerActions)
    table.insert(buttons, {Title = self.maximized and "Ukuran semula" or "Maksimalkan",
        Callback = function() if self.maximized then self:Unmaximize() else self:Maximize() end end})
    table.insert(buttons, {Title = "Tutup jendela", Callback = function() self:Close() end})
    table.insert(buttons, {Title = "Kembali"})
    self:Dialog({Title = self.titleLabel.Text, Buttons = buttons})
end

Window.CreateTab = Window.AddTab
Tab.CreateSection = Tab.AddSection

-- ===== SOURCE UNIT: 10_motion_notices.lua =====
local motion = {enabled = true, speed = 1, running = {}, listeners = {}}

function KrynoxUI:_StopTween(object, finish)
    local track = motion.running[object]
    if not track then return end
    motion.running[object] = nil
    track.completed:Disconnect()
    track.destroying:Disconnect()
    track.tween:Cancel()
    track.tween:Destroy()
    if finish then
        for property, value in pairs(track.target) do object[property] = value end
        if track.onComplete then track.onComplete() end
    end
end

function KrynoxUI:SetAnimations(enabled, speed)
    assert(type(enabled) == "boolean" and (speed == nil or finite(speed) and speed > 0), "Invalid animation settings")
    motion.enabled, motion.speed = enabled, speed or motion.speed
    for _, sync in pairs(motion.listeners) do sync() end
    if not enabled then
        for object in pairs(table.clone(motion.running)) do self:_StopTween(object, true) end
    end
end

function KrynoxUI:_Tween(object, duration, target, onComplete)
    self:_StopTween(object)
    if not motion.enabled then
        for property, value in pairs(target) do object[property] = value end
        if onComplete then onComplete() end
        return
    end
    local tween = game:GetService("TweenService"):Create(object,
        TweenInfo.new(duration / motion.speed, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), target)
    local track = {tween = tween, target = target, onComplete = onComplete}
    motion.running[object] = track
    track.destroying = object.Destroying:Connect(function() self:_StopTween(object) end)
    track.completed = tween.Completed:Connect(function()
        if motion.running[object] ~= track then return end
        motion.running[object] = nil
        track.completed:Disconnect()
        track.destroying:Disconnect()
        tween:Destroy()
        if onComplete then onComplete() end
    end)
    tween:Play()
end

animateScale = function(root, start)
    if not motion.enabled then return end
    local scale = root:FindFirstChild("KrynoxTransition") or new("UIScale", root, {Name = "KrynoxTransition"})
    scale.Scale = start
    KrynoxUI:_Tween(scale, 0.15, {Scale = 1})
end

local marks = {Info = "ⓘ", Success = "✓", Warning = "!", Error = "×", Custom = "•"}

function Window:SetNotificationPosition(position)
    assert(not self.dead and keybindPositions[position], "Unknown notification corner")
    self.notificationPosition = position
    local host = self.noticeHost
    if host then
        local corner = keybindPositions[position]
        host.AnchorPoint = corner.Anchor
        host.Position = UDim2.new(corner.X, corner.X == 0 and 10 or -10, corner.Y, corner.Y == 0 and 10 or -10)
    end
end

local function showNotice(w, item)
    if not w.noticeHost then
        local host = scroll(w.surface, "Notifications")
        host.AutomaticSize = Enum.AutomaticSize.Y
        host.Size = UDim2.new(0.84, 0, 0, 0)
        host.ZIndex, host.ScrollBarThickness = 120, 3
        host.ScrollingEnabled = true
        local limit = new("UISizeConstraint", host, {MaxSize = Vector2.new(390, math.max(1, w.surface.AbsoluteSize.Y - 20))})
        own(w, w.surface:GetPropertyChangedSignal("AbsoluteSize"), function()
            limit.MaxSize = Vector2.new(390, math.max(1, w.surface.AbsoluteSize.Y - 20))
        end)
        list(host, 6)
        w.noticeHost = host
        w:SetNotificationPosition(w.notificationPosition or "BottomRight")
    end
    local palette = w.theme or defaultPalette
    local card = stack(w.noticeHost, "Notice", item.order, 4)
    card.BackgroundColor3, card.BackgroundTransparency = palette.Rail, 0
    pad(card, 12, 8)
    new("UICorner", card, {CornerRadius = UDim.new(0, 8)})
    item.frame = card
    local bar = frame(card, "Heading", UDim2.new(1, 0, 0, 30))
    local title = label(bar, "Title", item.icon .. "   " .. item.title, 1, 14, palette.Text)
    title.Size, title.AutomaticSize, title.TextTruncate = UDim2.new(1, -38, 1, 0), Enum.AutomaticSize.None, Enum.TextTruncate.AtEnd
    local close = button(bar, "Dismiss", "×", 2, function() item:Dismiss() end)
    close.Position, close.Size, close.AutomaticSize = UDim2.new(1, -32, 0, 0), UDim2.fromOffset(32, 30), Enum.AutomaticSize.None
    if item.content ~= "" then label(card, "Message", item.content, 2, 13, palette.Muted) end
    for index, action in ipairs(item.actions) do
        button(card, "Action", action.Title, index + 2, function()
            if item:Dismiss() then invoke(action.Callback) end
        end)
    end
    if item.duration > 0 then
        local track = frame(card, "Lifetime", UDim2.new(1, 0, 0, 2), palette.Field)
        track.LayoutOrder = #item.actions + 3
        local fill = frame(track, "Remaining", full, palette.Accent)
        if motion.enabled then
            -- Expiration uses wall time, independently of decorative animation speed.
            KrynoxUI:_Tween(fill, item.duration * motion.speed, {Size = UDim2.fromScale(0, 1)})
        end
        item.timer = task.delay(item.duration, function() item.timer = nil; item:Dismiss() end)
    end
    animateScale(card, 0.97)
end

function Window:Notify(config)
    assert(not self.dead and type(config) == "table", "Expected a live window and notification")
    local kind = config.Type or "Info"
    assert(marks[kind], "Unknown notification type")
    local actions = config.Actions or config.Buttons or {}
    for _, action in ipairs(actions) do
        assert(type(action.Title) == "string" and type(action.Callback) == "function", "Invalid notification action")
    end
    if config.Mode == "Status" and self.statusLabel and #actions == 0 then
        local duration=config.Duration or 3
        assert(finite(duration) and duration>=0,"Duration must be zero or positive")
        self:SetStatus(tostring(config.Content or config.Description or config.Title or kind))
        local window,generation=self,self.statusGeneration
        local item={dismissed=false}
        function item:Dismiss()
            if self.dismissed then return false end
            self.dismissed=true
            if not window.dead and window.statusGeneration==generation then window:SetStatus("Ready") end
            return true
        end
        item.Destroy=item.Dismiss
        if duration>0 then
            self.statusTimer=task.delay(duration,function()
                if window.statusGeneration==generation then window.statusTimer=nil end
                item:Dismiss()
            end)
        end
        return item
    end
    if config.Position then self:SetNotificationPosition(config.Position) end
    self.noticeOrder = (self.noticeOrder or 0) + 1
    self.notices = self.notices or {}
    local queue = self.notices
    local item = {order = self.noticeOrder, title = tostring(config.Title or kind),
        content = tostring(config.Content or config.Description or ""), actions = table.clone(actions),
        icon = tostring(config.Icon or marks[kind]), duration = config.Duration or 3}
    assert(finite(item.duration) and item.duration >= 0, "Duration must be zero or positive")
    local window = self
    function item:Dismiss()
        if self.dismissed then return false end
        self.dismissed = true
        if self.timer then task.cancel(self.timer); self.timer = nil end
        if self.frame then self.frame:Destroy(); self.frame = nil end
        removeItem(queue, self)
        self.actions = {}
        if not window.dead then
            for index = 1, math.min(3, #queue) do
                if not queue[index].frame then showNotice(window, queue[index]) end
            end
        end
        return true
    end
    item.Destroy = item.Dismiss
    table.insert(queue, item)
    if #queue <= 3 then showNotice(self, item) end
    return item
end

function KrynoxUI:Notify(config)
    local window = windows[#windows]
    if window then return window:Notify(config) end
end

destroyNotices = function(w)
    for _, item in ipairs(table.clone(w.notices or {})) do item:Dismiss() end
    if w.noticeHost then w.noticeHost:Destroy(); w.noticeHost = nil end
end

-- ===== SOURCE UNIT: 11_controls_storage.lua =====
function KrynoxUI.CreateMemoryAdapter()
    local profiles = {}
    return {
        Write = function(name, data) profiles[name] = data; return true end,
        Read = function(name) return profiles[name] end,
        Exists = function(name) return profiles[name] ~= nil end,
        List = function()
            local result = {}
            for name in pairs(profiles) do table.insert(result, name) end
            table.sort(result)
            return result
        end,
        Delete = function(name)
            if profiles[name] == nil then return false, "Profile does not exist" end
            profiles[name] = nil
            return true
        end,
        Rename = function(old, new)
            if profiles[old] == nil then return false, "Profile does not exist" end
            if old == new then return true end
            if profiles[new] ~= nil then return false, "Destination already exists" end
            profiles[new], profiles[old] = profiles[old], nil
            return true
        end,
    }
end

function KrynoxUI:RegisterTheme(name, tokens)
    assert(type(name) == "string" and name:match("%S"), "Expected theme name")
    themePresets[name] = validPalette(tokens)
    return true
end

function Window:SetAccent(color)
    assert(typeof(color) == "Color3", "Accent must be Color3")
    local tokens = self:GetTheme().Tokens
    tokens.Accent = color
    return self:SetTheme(tokens)
end

function Section:AddRichText(config)
    assert(type(config) == "table" and type(config.Text or config.Content) == "string", "Expected rich text")
    ensureSectionMounted(self)
    local row = stack(self.body, "RichText", #self.controls + 1, 4)
    local h = {heading = label(row, "Title", config.Title or "", 1, 14), disabled = config.Disabled}
    local body = label(row, "Content", config.Text or config.Content, 2, 14)
    body.RichText = true
    registerVisual(self, "RichText", config.Title or "", row, h)
    function h:SetValue(value)
        assert(not self.destroyed and type(value) == "string", "Expected text")
        if value ~= body.Text then body.Text = value; invoke(config.Callback, value) end
    end
    function h:GetValue() if not self.destroyed then return body.Text end end
    h:SetVisible(config.Visible ~= false)
    return h
end

function Section:AddSearchBar(config)
    config = table.clone(config or {})
    config.Title = config.Title or config.Name or "Cari"
    config.Default = config.Default or ""
    config.Height = 44
    local handle = addTextArea(self, config)
    handle.box.MultiLine = false
    handle.box.TextWrapped = false
    return handle
end

function Section:AddLoadingIndicator(config)
    config = config or {}
    ensureSectionMounted(self)
    local row = stack(self.body, "LoadingIndicator", #self.controls + 1, 4)
    local h = {heading = label(row, "Title", config.Title or "Memuat", 1, 14), disabled = config.Disabled}
    local track = frame(row, "Track", UDim2.new(1, 0, 0, 4), field)
    track.LayoutOrder = 2
    local fill = frame(track, "Activity", UDim2.fromScale(0.25, 1), accent)
    registerVisual(self, "LoadingIndicator", config.Title or "Memuat", row, h)
    local baseVisible, baseEnabled, baseDestroy = h.SetVisible, h.SetEnabled, h.Destroy
    local active = config.Default ~= false
    local function sync()
        if h.clock then h.clock:Disconnect(); h.clock = nil end
        fill.Visible = active
        fill.Position = UDim2.fromScale(0.375, 0)
        if active and not h.disabled and not self.window.dead and motion.enabled and visibleUnder(row, self.window.surface)
            and not sectionIsDisabled(self) then
            local elapsed = 0
            h.clock = game:GetService("RunService").Heartbeat:Connect(function(dt)
                if motion.enabled and self.window:IsVisible() and self.tab == self.window.active and not sectionIsDisabled(self) then
                    elapsed += dt * motion.speed
                    fill.Position = UDim2.fromScale(0.375 * (1 - math.cos(elapsed * 4)), 0)
                end
            end)
        end
    end
    function h:SetValue(value)
        assert(not self.destroyed and type(value) == "boolean", "Expected loading state")
        if active ~= value then active = value; sync(); invoke(config.Callback, value) end
    end
    function h:GetValue() if not self.destroyed then return active end end
    function h:SetEnabled(value) baseEnabled(self, value); if not self.destroyed then sync() end end
    function h:SetVisible(value) baseVisible(self, value); if not self.destroyed then sync() end end
    motion.listeners[h] = sync
    local ancestor = row
    while ancestor and ancestor ~= self.window.surface do
        if ancestor:IsA("GuiObject") then
            table.insert(h.connections, ancestor:GetPropertyChangedSignal("Visible"):Connect(sync))
            table.insert(h.connections, ancestor:GetAttributeChangedSignal("KrynoxParentDisabled"):Connect(sync))
        end
        ancestor = ancestor.Parent
    end
    function h:Destroy()
        motion.listeners[self] = nil
        if self.clock then self.clock:Disconnect(); self.clock = nil end
        baseDestroy(self)
    end
    h:SetVisible(config.Visible ~= false)
    return h
end

local function completeControl(section, handle, config)
    if not handle or handle.IsControlVisible then return handle end
    local record
    for index = #section.controls, 1, -1 do
        if section.controls[index].handle == handle then record = section.controls[index]; break end
    end
    if not record then return handle end
    local window = section.window
    local flag = config.Flag
    if flag then window.flags[flag] = handle end
    function handle:IsControlVisible()
        if self.destroyed or window.dead then return false end
        if record.row then return record.row.Visible end
        return record.visible ~= false
    end
    handle.IsVisible = handle.IsControlVisible
    function handle:IsEnabled()
        return not self.destroyed and not window.dead and not sectionIsDisabled(section)
            and not record.disabled and not self.disabled
    end
    local styled = {}
    function handle:SetStyle(style)
        if self.destroyed or window.dead then return false, "Control is destroyed" end
        assert(type(style) == "table", "Expected style table")
        for key, value in pairs(style) do
            assert((key == "Background" or key == "Text") and typeof(value) == "Color3", "Invalid control style")
        end
        -- Mount lazily created value controls if their styles are requested before tab selection.
        ensureSectionMounted(section)
        local colors = window.theme or defaultPalette
        for _, entry in ipairs(styled) do
            styleOverrides[entry.object][entry.property] = nil
            entry.object[entry.property] = entry.role and colors[entry.role] or entry.original
            if entry.alpha then entry.object.BackgroundTransparency = entry.alpha end
        end
        table.clear(styled)
        local function override(object, property, value)
            if not object or not value then return end
            local original = object[property]
            table.insert(styled, {object = object, property = property, original = original,
                role = colorRole(original, colors), alpha = property == "BackgroundColor3" and object.BackgroundTransparency or nil})
            styleOverrides[object] = styleOverrides[object] or {}
            styleOverrides[object][property] = true
            object[property] = value
            if property == "BackgroundColor3" then object.BackgroundTransparency = 0 end
        end
        local heading = record.caption or handle.heading or record.row:FindFirstChild("Title")
        if not heading then heading = record.row:FindFirstChildOfClass("TextLabel") end
        override(record.row, "BackgroundColor3", style.Background)
        override(heading, "TextColor3", style.Text)
        return true
    end
    local setTitle = handle.SetTitle
    if setTitle then
        function handle:SetTitle(value)
            if self.destroyed or window.dead then return false, "Control is destroyed" end
            assert(type(value) == "string", "Expected title")
            record.title, self.title = value, value
            return setTitle(self, value)
        end
    end
    if handle.SetContent then
        handle.SetDescription = handle.SetContent
    else
        function handle:SetDescription(value)
            if self.destroyed or window.dead then return false, "Control is destroyed" end
            local text = tostring(value or "")
            if not record.description then record.description = label(record.row, "Description", text, 2, 13, (window.theme or defaultPalette).Muted) end
            record.description.Text, record.description.Visible = text, text ~= ""
        end
        if config.Description then handle:SetDescription(config.Description) end
    end
    local destroy = handle.Destroy
    function handle:Destroy()
        if self.destroyed then return end
        if flag and window.flags[flag] == self then window.flags[flag] = nil end
        destroy(self)
    end
    if config.Visible == false then handle:SetVisible(false) end
    if config.Disabled == true then handle:SetEnabled(false) end
    return handle
end

-- Both spellings call the same verified factory and share validation and lifecycle.

for name, constructor in pairs(table.clone(Section)) do
    if name:sub(1, 3) == "Add" and type(constructor) == "function" then
        local function create(section, config)
            assert(not section.dead and not section.tab.dead and not section.window.dead, "Container is destroyed")
            if type(config) == "table" then
                if config.Flag ~= nil then
                    assert(type(config.Flag) == "string" and config.Flag ~= "" and not section.window.flags[config.Flag],
                        "Expected a unique nonempty Flag")
                end
                config = table.clone(config)
                config.Title = config.Title or config.Name
                config.Content = config.Content or config.Description
            end
            return completeControl(section, constructor(section, config), type(config) == "table" and config or {})
        end
        Section[name] = create
        Section["Create" .. name:sub(4)] = create
    end
end

-- ===== SOURCE UNIT: 12_command_palette.lua =====
-- Window-owned command registry and dedicated command palette.
local function commandSearchScore(query, text)
    query = string.lower(tostring(query or ""))
    text = string.lower(tostring(text or ""))
    if query == "" then return 0 end
    local direct = string.find(text, query, 1, true)
    if direct then return 1000 - direct + (#query * 4) end
    local cursor, score, previous = 1, 0, 0
    for index = 1, #query do
        local character = string.sub(query, index, index)
        local found = string.find(text, character, cursor, true)
        if not found then return nil end
        score += 12 - math.min(found - cursor, 10)
        if found == 1 or string.sub(text, found - 1, found - 1):match("[%s%p_]") then score += 5 end
        if previous > 0 and found == previous + 1 then score += 4 end
        previous, cursor = found, found + 1
    end
    return score
end

local function commandId(config)
    if config.Id ~= nil then
        assert(type(config.Id) == "string" and config.Id ~= "", "Command Id must be a nonempty string")
        return config.Id
    end
    local generated = string.lower(config.Name):gsub("[^%w]+", "-"):gsub("^-", ""):gsub("-$", "")
    assert(generated ~= "", "Command Name must contain at least one alphanumeric character when Id is omitted")
    return generated
end

function Window:RegisterCommand(config)
    assert(not self.dead and type(config) == "table", "RegisterCommand requires a live window and configuration")
    assert(type(config.Name) == "string" and config.Name ~= "", "Command Name is required")
    assert(type(config.Callback) == "function", "Command Callback is required")
    assert(config.Disabled == nil or type(config.Disabled) == "boolean", "Command Disabled must be boolean")
    local id = commandId(config)
    self.commands = self.commands or {}
    self.commandOrder = self.commandOrder or {}
    assert(self.commands[id] == nil, "Command already registered: " .. id)
    local command = {
        Id = id,
        Name = config.Name,
        Description = tostring(config.Description or ""),
        Category = tostring(config.Category or "General"),
        Icon = config.Icon,
        Shortcut = config.Shortcut,
        Disabled = config.Disabled == true,
        Callback = config.Callback,
        Order = #self.commandOrder + 1,
    }
    self.commands[id] = command
    table.insert(self.commandOrder, id)
    local handle = {window = self, id = id, destroyed = false}
    function handle:SetEnabled(enabled)
        if self.destroyed or self.window.dead then return false, "Command is unavailable" end
        command.Disabled = enabled ~= true
        if self.window.commandPaletteView then self.window:RefreshCommandPalette() end
        return true
    end
    function handle:IsEnabled() return not self.destroyed and not self.window.dead and not command.Disabled end
    function handle:SetDescription(value)
        if self.destroyed or self.window.dead then return false, "Command is unavailable" end
        command.Description = tostring(value or "")
        if self.window.commandPaletteView then self.window:RefreshCommandPalette() end
        return true
    end
    function handle:Destroy()
        if self.destroyed then return false end
        self.destroyed = true
        return self.window:UnregisterCommand(self.id)
    end
    command.Handle = handle
    if self.commandPaletteView then self:RefreshCommandPalette() end
    return handle
end

function Window:UnregisterCommand(commandOrId)
    if self.dead then return false, "Window is destroyed" end
    local id = type(commandOrId) == "table" and commandOrId.id or commandOrId
    if type(id) ~= "string" or not self.commands or not self.commands[id] then return false, "Command not found" end
    local command = self.commands[id]
    self.commands[id] = nil
    local index = table.find(self.commandOrder, id)
    if index then table.remove(self.commandOrder, index) end
    for i = #(self.commandRecent or {}), 1, -1 do
        if self.commandRecent[i] == id then table.remove(self.commandRecent, i) end
    end
    if command.Handle then command.Handle.destroyed = true end
    if self.commandPaletteView then self:RefreshCommandPalette() end
    return true
end

function Window:GetCommands()
    local result = {}
    for _, id in ipairs(self.commandOrder or {}) do
        local command = self.commands[id]
        if command then
            result[#result + 1] = {
                Id = command.Id, Name = command.Name, Description = command.Description,
                Category = command.Category, Icon = command.Icon, Shortcut = command.Shortcut,
                Disabled = command.Disabled, Callback = command.Callback,
            }
        end
    end
    return result
end

function Window:GetRecentCommands()
    local result = {}
    for _, id in ipairs(self.commandRecent or {}) do
        local command = self.commands and self.commands[id]
        if command then result[#result + 1] = command.Id end
    end
    return result
end

function Window:ExecuteCommand(commandOrId)
    if self.dead then return false, "Window is destroyed" end
    local id = type(commandOrId) == "table" and commandOrId.Id or commandOrId
    local command = self.commands and self.commands[id]
    if not command then return false, "Command not found" end
    if command.Disabled then return false, "Command is disabled" end
    if self.commandPaletteView then self:CloseCommandPalette() end
    self.commandRecent = self.commandRecent or {}
    for index = #self.commandRecent, 1, -1 do
        if self.commandRecent[index] == id then table.remove(self.commandRecent, index) end
    end
    table.insert(self.commandRecent, 1, id)
    while #self.commandRecent > 12 do table.remove(self.commandRecent) end
    local ok, result = pcall(command.Callback, command)
    if not ok then
        if not self.dead then self:Notify({Type = "Error", Title = "Command failed", Content = tostring(result)}) end
        return false, tostring(result)
    end
    return true, result
end

function Window:RefreshCommandPalette()
    if self.dead or not self.commandPaletteView then return false end
    local query = self.commandPaletteInput and self.commandPaletteInput.Text or ""
    local matches = {}
    local recentOrder = {}
    for index, id in ipairs(self.commandRecent or {}) do recentOrder[id] = index end
    for _, id in ipairs(self.commandOrder or {}) do
        local command = self.commands[id]
        if command then
            local score = math.max(
                commandSearchScore(query, command.Name) or -math.huge,
                commandSearchScore(query, command.Category) or -math.huge,
                commandSearchScore(query, command.Description) or -math.huge,
                commandSearchScore(query, command.Id) or -math.huge
            )
            if query == "" or score > -math.huge then
                matches[#matches + 1] = {Command = command, Score = score, Recent = recentOrder[id] or math.huge}
            end
        end
    end
    table.sort(matches, function(a, b)
        if query == "" and a.Recent ~= b.Recent then return a.Recent < b.Recent end
        if a.Score ~= b.Score then return a.Score > b.Score end
        if a.Command.Category ~= b.Command.Category then return a.Command.Category < b.Command.Category end
        return a.Command.Name:lower() < b.Command.Name:lower()
    end)
    self.commandPaletteMatches = {}
    for _, item in ipairs(matches) do self.commandPaletteMatches[#self.commandPaletteMatches + 1] = item.Command.Id end
    self.commandPaletteSelection = math.clamp(self.commandPaletteSelection or 1, 1, math.max(1, #matches))
    if #matches > 0 and matches[self.commandPaletteSelection].Command.Disabled then
        for index, item in ipairs(matches) do
            if not item.Command.Disabled then self.commandPaletteSelection = index; break end
        end
    end
    for _, item in ipairs(self.commandPaletteRows or {}) do
        if item.Frame then item.Frame:Destroy() end
    end
    self.commandPaletteRows = {}
    local listRoot = self.commandPaletteList
    if not listRoot then return false end
    local count = math.min(#matches, self.commandPaletteMaxRows or 6)
    for index = 1, count do
        local command = matches[index].Command
        local selected = index == self.commandPaletteSelection
        local item = frame(listRoot, "CommandRow", UDim2.new(1, -8, 0, 48), selected and (self.theme or defaultPalette).Accent or (self.theme or defaultPalette).Field)
        item.LayoutOrder = index
        new("UICorner", item, {CornerRadius = UDim.new(0, 7)})
        local iconValue = command.Icon and (KrynoxUI:GetIcon(command.Icon) or tostring(command.Icon)) or nil
        local iconText = iconValue and (tostring(iconValue) .. "   ") or ""
        local caption = button(item, "CommandAction", iconText .. command.Name, 1,
            function() self:ExecuteCommand(command.Id) end)
        caption.Size = UDim2.new(1, 0, 0, 26)
        caption.Position = UDim2.fromOffset(0, 2)
        caption.BackgroundTransparency = 1
        caption.BackgroundColor3 = item.BackgroundColor3
        caption.TextColor3 = selected and (self.theme or defaultPalette).Background or (self.theme or defaultPalette).Text
        caption.TextXAlignment = Enum.TextXAlignment.Left
        caption.TextYAlignment = Enum.TextYAlignment.Top
        caption.TextTruncate = Enum.TextTruncate.AtEnd
        caption.ZIndex = 33
        caption.Active = not command.Disabled
        caption.Selectable = not command.Disabled
        local metaText = command.Category
        if command.Description ~= "" then metaText ..= "  ·  " .. command.Description end
        if command.Shortcut and tostring(command.Shortcut) ~= "" then metaText ..= "  ·  " .. tostring(command.Shortcut) end
        local meta = label(item, "CommandMeta", metaText, 2, 10, selected and (self.theme or defaultPalette).Background or (self.theme or defaultPalette).Muted)
        meta.Position = UDim2.new(0, 12, 0, 29)
        meta.Size = UDim2.new(1, -24, 0, 13)
        meta.ZIndex = 33
        meta.AutomaticSize = Enum.AutomaticSize.None
        meta.TextTruncate = Enum.TextTruncate.AtEnd
        caption.Text = iconText .. command.Name
        if command.Disabled then
            caption.TextColor3 = (self.theme or defaultPalette).Muted
            item.BackgroundTransparency = 0.45
        end
        self.commandPaletteRows[index] = {Frame = item, Button = caption, Id = command.Id}
    end
    if self.commandPaletteEmpty then
        self.commandPaletteEmpty.Visible = #matches == 0
        self.commandPaletteEmpty.Text = query == "" and "No commands registered" or "No matching commands"
    end
    if self.commandPaletteCount then
        self.commandPaletteCount.Text = tostring(#matches) .. " command" .. (#matches == 1 and "" or "s")
    end
    if self.commandPaletteList then
        self.commandPaletteList.CanvasPosition = Vector2.zero
        self.commandPaletteList.Size = UDim2.new(1, 0, 0, math.max(48, count * 52))
    end
    if self.gui.SelectedObject and self.gui.SelectedObject:IsDescendantOf(self.commandPaletteView) then
        local row = self.commandPaletteRows[self.commandPaletteSelection]
        self.gui.SelectedObject = row and row.Button or self.commandPaletteInput
    end
    return true
end

function Window:MoveCommandSelection(delta)
    if self.dead or not self.commandPaletteView then return false end
    local count = #(self.commandPaletteMatches or {})
    if count == 0 then return false end
    local current = self.commandPaletteSelection or 1
    for _ = 1, count do
        current = ((current - 1 + delta) % count) + 1
        local command = self.commands[self.commandPaletteMatches[current]]
        if command and not command.Disabled then break end
    end
    self.commandPaletteSelection = current
    self:RefreshCommandPalette()
    return true
end

function Window:ExecuteSelectedCommand()
    if self.dead or not self.commandPaletteView then return false end
    local id = self.commandPaletteMatches and self.commandPaletteMatches[self.commandPaletteSelection or 1]
    if not id then return false, "No command selected" end
    return self:ExecuteCommand(id)
end

function Window:OpenCommandPalette(initial)
    assert(not self.dead, "Window is destroyed")
    if self.commandPaletteView then
        if type(initial) == "string" and self.commandPaletteInput then self.commandPaletteInput.Text = initial end
        if self.commandPaletteInput then self.commandPaletteInput:CaptureFocus() end
        return true
    end
    self:Restore()
    self:CloseSearch()
    if self.dialog then closeDialog(self) end
    closeDropdown(self)
    closeWindowOverlays(self)
    setFloatingPopoutsVisible(self, false)
    stopCapture(self)
    local focused = self.gui.SelectedObject
    if focused and focused:IsDescendantOf(self.panel) then self.commandPalettePriorFocus = focused end
    local overlay = frame(self.panel, "CommandPalette", full, (self.theme or defaultPalette).Background)
    overlay.BackgroundTransparency = 0.12
    overlay.ZIndex = 30
    self.commandPaletteView = overlay
    local card = frame(overlay, "PaletteCard", UDim2.fromOffset(500, 470), (self.theme or defaultPalette).Rail)
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.46)
    local paletteHeight = math.clamp(self.panel.AbsoluteSize.Y - 24, 360, 520)
    self.commandPaletteMaxRows = math.clamp(math.floor((paletteHeight - 158) / 52), 3, 8)
    card.Size = UDim2.new(0.86, 0, 0, paletteHeight)
    card.ZIndex = 31
    new("UICorner", card, {CornerRadius = UDim.new(0, 12)})
    new("UIStroke", card, {Color = (self.theme or defaultPalette).Muted, Transparency = 0.68, Thickness = 1})
    pad(card, 16, 16)
    list(card, 8)
    local heading = label(card, "PaletteTitle", "COMMAND PALETTE", 1, 11, (self.theme or defaultPalette).Muted)
    heading.Font = Enum.Font.GothamBold
    heading.ZIndex = 32
    local query = textbox(card, "CommandSearch", "Search commands...", 2)
    query.Size = UDim2.new(1, 0, 0, 44)
    query.ZIndex = 32
    self.commandPaletteInput = query
    local resultList = scroll(card, "CommandResults")
    resultList.LayoutOrder = 3
    resultList.Size = UDim2.new(1, 0, 0, self.commandPaletteMaxRows * 52)
    resultList.AutomaticSize = Enum.AutomaticSize.None
    resultList.ZIndex = 32
    list(resultList, 4)
    self.commandPaletteList = resultList
    self.commandPaletteEmpty = label(resultList, "Empty", "No commands registered", 1, 13, (self.theme or defaultPalette).Muted)
    self.commandPaletteEmpty.TextXAlignment = Enum.TextXAlignment.Center
    self.commandPaletteEmpty.ZIndex = 33
    local footer = label(card, "PaletteFooter", "↑ ↓ Navigate    Enter Run    Esc Close", 4, 10, (self.theme or defaultPalette).Muted)
    footer.ZIndex = 32
    self.commandPaletteCount = label(card, "CommandCount", "0 commands", 5, 10, (self.theme or defaultPalette).Muted)
    self.commandPaletteCount.ZIndex = 32
    self.commandPaletteSelection = 1
    if type(initial) == "string" then query.Text = initial end
    self.commandPaletteConnection = query:GetPropertyChangedSignal("Text"):Connect(function()
        self.commandPaletteSelection = 1
        self:RefreshCommandPalette()
    end)
    self:RefreshCommandPalette()
    self.gui.SelectedObject = query
    query:CaptureFocus()
    return true
end

function Window:CloseCommandPalette()
    if not self.commandPaletteView then return false end
    local view = self.commandPaletteView
    local focused = self.input:GetFocusedTextBox()
    if focused and focused:IsDescendantOf(view) then focused:ReleaseFocus(false) end
    if self.commandPaletteConnection then self.commandPaletteConnection:Disconnect(); self.commandPaletteConnection = nil end
    view:Destroy()
    self.commandPaletteView, self.commandPaletteInput, self.commandPaletteList = nil, nil, nil
    self.commandPaletteRows, self.commandPaletteMatches = nil, nil
    self.commandPaletteEmpty, self.commandPaletteCount = nil, nil
    self.commandPaletteMaxRows = nil
    local prior = self.commandPalettePriorFocus
    self.commandPalettePriorFocus = nil
    if prior and prior.Parent and self.panel.Visible then self.gui.SelectedObject = prior
    elseif self.panel and self.panel.Visible then self.gui.SelectedObject = self.minus end
    setFloatingPopoutsVisible(self, not self.dialog and not self.searchView)
    return true
end

-- ===== SOURCE UNIT: 99_export.lua =====
-- The library remains content-neutral. These aliases are only API conveniences.
for _, name in ipairs({"Button", "Toggle", "Checkbox", "Input", "NumberInput", "Slider", "RangeSlider",
    "Dropdown", "Keybind", "ColorPicker", "Paragraph", "Label", "Groupbox", "Card", "Stat", "Grid"}) do
    if Section["Add" .. name] and not Section["Create" .. name] then
        Section["Create" .. name] = Section["Add" .. name]
    end
end
return KrynoxUI

end)()
local create = (function()
-- KrynoxUI / Obsidian gallery, reusable example factory.
return function(KrynoxUI)
    local Window = KrynoxUI:Window({Id="Krynox.Obsidian.Gallery", Title="KRYNOX UI", Subtitle="Interface library",
        Theme="Obsidian", ParentMode="PlayerGui", Size=UDim2.fromOffset(800,490), Footer="Krynox UI", QuickTools=true})
    local function feedback(message) Window:SetStatus(message) end
    local function tab(name, icon, description)
        return Window:AddTab({Name=name, Icon=icon, Description=description, Columns=2})
    end
    local function section(t,title,icon,column)
        return t:AddSection({Title=title, Icon=icon, Column=column, Collapsible=true})
    end
    local overview=tab("Overview","home","A compact workspace for interface components.")
    local components=tab("Components","grid","Inputs, selection and action states.")
    local appearance=tab("Appearance","palette","Adjust the local interface.")
    local settings=tab("Settings","settings","Window behavior and keyboard shortcuts.")
    local general=section(overview,"General controls","sliders",1)
    general:AddToggle({Title="Enable sample",Default=true,Callback=function(v) feedback(v and "Sample enabled" or "Sample disabled") end})
    general:AddCheckbox({Title="Checkbox sample",Default=true})
    general:AddSlider({Title="Preview intensity",Min=0,Max=100,Default=65,Callback=function(v) feedback("Intensity: "..v.."%") end})
    general:AddSegmentedControl({Title="Display preset",Options={"Compact","Balanced","Comfort"},Default="Compact",Callback=function(v) feedback(v.." selected") end})
    local actions=section(overview,"Actions","box",1)
    actions:AddButton({Title="Preview feedback",Primary=true,Callback=function() feedback("Interface feedback ready") end})
    actions:AddButton({Title="Open component gallery",Callback=function() components:Select() end})
    local workspace=section(overview,"Workspace","layers",2)
    workspace:AddParagraph({Title="Local workspace",Content="Preview the controls and visual states of the interface."})
    local name=workspace:AddInput({Title="Label preview",Placeholder="Enter local label",Default="",CommitOnBlur=true})
    workspace:AddButton({Title="Apply label",Callback=function() feedback(name:GetValue()~="" and name:GetValue() or "No text entered") end})
    local access=section(overview,"Quick access","command",2)
    access:AddButton({Title="Appearance settings",Callback=function() appearance:Select() end})
    access:AddButton({Title="Center window",Callback=function() Window:Center() end})
    local select=section(components,"Selection","sliders",1)
    select:AddToggle({Title="Default toggle",Default=false})
    select:AddCheckbox({Title="Checkbox",Default=true})
    select:AddSlider({Title="Range sample",Min=0,Max=100,Default=40})
    select:AddDropdown({Title="Choose a mode",Options={"Alpha","Beta","Gamma"},Default="Beta"})
    local display=section(components,"Display options","grid",1)
    display:AddSegmentedControl({Title="Selection",Options={"Compact","Default","Wide"},Default="Default"})
    local fields=section(components,"Inputs & actions","box",2)
    local input=fields:AddInput({Title="Text input",Placeholder="Enter sample text",Default="",CommitOnBlur=true})
    fields:AddButton({Title="Submit preview",Primary=true,Callback=function() feedback(input:GetValue()~="" and input:GetValue() or "Sample submitted") end})
    fields:AddButton({Title="Clear field",Callback=function() input:SetValue("") end})
    local notice=section(components,"Feedback","bell",2)
    notice:AddButton({Title="Preview status",Callback=function() feedback("Feedback appears here") end})
    notice:AddButton({Title="Preview notification",Callback=function() Window:Notify({Mode="Status",Type="Info",Title="Krynox",Content="Notification preview",Duration=3}) end})
    local visual=section(appearance,"Visual preferences","palette",1)
    visual:AddToggle({Title="Smooth animation",Default=true,Callback=function(v) KrynoxUI:SetAnimations(v) end})
    visual:AddDropdown({Title="Theme",Options={"Obsidian","Classic","Light","Midnight","Aqua"},Default="Obsidian",Callback=function(v) Window:SetTheme(v) end})
    local gallery=section(appearance,"Advanced controls","layers",2)
    gallery:AddColorPicker({Title="Sample color",Default=Color3.fromRGB(224,34,34)})
    gallery:AddRangeSlider({Title="Sample range",Min=0,Max=100,Default={20,80}})
    gallery:AddStepper({Title="Number",Min=0,Max=100,Step=5,Default=10})
    local window=section(settings,"Window controls","monitor",1)
    window:AddButton({Title="Center window",Callback=function() Window:Center() end})
    window:AddButton({Title="Toggle maximize",Callback=function() if Window.maximized then Window:Unmaximize() else Window:Maximize() end end})
    window:AddButton({Title="Minimize",Callback=function() Window:Minimize() end})
    window:AddButton({Title="Unload UI",Primary=true,Callback=function() Window:Destroy() end})
    local keys=section(settings,"Keyboard shortcuts","keyboard",2)
    keys:AddParagraph({Title="Right Shift",Content="Toggle visibility"})
    keys:AddParagraph({Title="Ctrl + K",Content="Search controls"})
    keys:AddParagraph({Title="Ctrl + Shift + P",Content="Command palette"})
    Window:RegisterCommand({Id="center",Name="Center window",Callback=function() Window:Center() end})
    Window:SetStatus("Ready")
    return Window
end

end)()
return create(UI)
