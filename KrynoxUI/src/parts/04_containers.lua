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
