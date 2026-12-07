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
