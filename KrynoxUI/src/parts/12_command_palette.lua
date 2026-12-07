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
