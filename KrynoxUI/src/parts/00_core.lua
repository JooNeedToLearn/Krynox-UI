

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
