local function mountSection(s)
    if s.body then return end
    s.body = stack(s.container, "Controls", 1, 8)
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
    self.heading.Text = (state and "▸  " or "▾  ") .. self.name
end

local function renderSection(s)
    local parent = s.tab.page
    if s.tab.columnWide and s.tab.columnHosts then parent = s.tab.columnHosts[s.column or 1] end
    s.container = stack(parent, "Section", s.order, 8)
    local colors = s.window.theme or defaultPalette
    visualRole(s.container, "BackgroundColor3", "Surface", colors)
    s.container.BackgroundTransparency = 0
    pad(s.container, 12, 10)
    new("UICorner", s.container, {CornerRadius = UDim.new(0, 8)})
    chromeStroke(s.container, colors, "Border", 0.1)
    local sectionAccent = frame(s.container, "SectionAccent", UDim2.new(1, 0, 0, 2), accent)
    sectionAccent.LayoutOrder = -1
    visualRole(sectionAccent, "BackgroundColor3", "Accent", colors)
    new("UIGradient", sectionAccent, {Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.32, 0.15), NumberSequenceKeypoint.new(1, 1)})})
    if s.collapsible then
        s.heading = button(s.container, "Heading", (s.collapsed and "▸  " or "▾  ") .. s.name, 0,
            function() s:SetCollapsed(not s.collapsed) end)
        s.heading.BackgroundTransparency = 1
        s.heading.TextSize = 14
    else
        s.heading = label(s.container, "Heading", s.name, 0, 15)
    end
    s.heading.Font = Enum.Font.GothamBold
    if sectionIsDisabled(s) then
        applyDisabledState(s.container, true, nil)
        applyDisabledState(s.heading, true, nil)
    end
    if not s.collapsed then mountSection(s) end
end

function Tab:AddSection(config)
    assert(not self.dead and not self.window.dead, "Tab is destroyed")
    if type(config) == "string" then config = {Title = config} end
    assert(type(config) == "table" and type(config.Title) == "string", "Expected a section Title")
    local section = setmetatable({
        name = config.Title, tab = self, window = self.window, order = #self.sections + 1,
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
    tab.button.BackgroundTransparency = active and 0 or 1
    visualRole(tab.button, "BackgroundColor3", active and "Selected" or "Field", palette)
    visualRole(tab.button, "TextColor3", active and "Text" or "Muted", palette)
    visualRole(tab.marker, "BackgroundColor3", "Accent", palette)
    if tab.activeStroke then
        visualRole(tab.activeStroke, "Color", "Accent", palette)
        tab.activeStroke.Transparency = active and 0.28 or 1
    end
end

local function updateTabColumns(tab)
    if not tab.columnHosts or not tab.page then return end
    local w = tab.window
    local width = w.bounds and w.bounds.width or 760
    local contentWidth = width - (w.mobile and 0 or 178) - 28
    local wide = contentWidth >= 640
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
    pad(tab.page, 14, 12)
    list(tab.page, 12)
    local intro = stack(tab.page, "PageIntro", 0, 4)
    intro.BackgroundTransparency = 0
    visualRole(intro, "BackgroundColor3", "Rail", w.theme or defaultPalette)
    new("UICorner", intro, {CornerRadius = UDim.new(0, 8)})
    chromeStroke(intro, w.theme or defaultPalette, "Border", 0.15)
    pad(intro, 14, 12)
    local kicker = label(intro, "Eyebrow", "KRYNOX  /  WORKSPACE", 1, 10, accent)
    kicker.Font = Enum.Font.GothamBold
    tab.pageTitle = label(intro, "PageTitle", tab.name, 2, 21, ink)
    tab.pageTitle.Font = Enum.Font.GothamBold
    if tab.description ~= "" then label(intro, "PageDescription", tab.description, 3, 12, muted) end
    if tab.columns == 2 then
        local host = stack(tab.page, "SectionColumns", 1, 12)
        local horizontal = host:FindFirstChildOfClass("UIListLayout")
        horizontal.FillDirection = Enum.FillDirection.Horizontal
        horizontal.VerticalAlignment = Enum.VerticalAlignment.Top
        tab.columnsHost = host
        tab.columnHosts = {}
        for column = 1, 2 do
            local box = stack(host, "Column" .. column, column, 12)
            box.Size = UDim2.new(column == 1 and tab.columnRatio or 1 - tab.columnRatio, -6, 0, 0)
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
    if w.emptyState then w.emptyState.Visible = tab == nil end
    if not tab then return end
    paintTab(tab, true)
    mountTabPage(tab)
    tab.page.Visible = true
    if w.theme then KrynoxUI.ApplyThemeToObject(tab.page, w.theme) end
    animateScale(tab.page, 0.992)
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
    local s, w = controlSection.groupParent or controlSection, c.window
    w:CloseSearch()
    s.tab:Select()
    if s.SetCollapsed then s:SetCollapsed(false) end
    if controlSection.tabbox and controlSection.tabboxTab then
        controlSection.tabbox:Select(controlSection.tabboxTab.name)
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
    local view = frame(self.panel, "FeatureSearch", full, bg)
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
                if not seenControls[control] then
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
        b.Size = UDim2.fromOffset(110, 38)
        b.AutomaticSize = Enum.AutomaticSize.X
        b.TextWrapped = false
        tab.marker.Size, tab.marker.Position = UDim2.new(1, -14, 0, 2), UDim2.new(0, 7, 1, -3)
    else
        b.Size = UDim2.new(1, -4, 0, tab.description ~= "" and 48 or 39)
        b.AutomaticSize = Enum.AutomaticSize.None
        b.TextWrapped = false
        tab.marker.Size, tab.marker.Position = UDim2.fromOffset(3, 23), UDim2.new(0, 0, 0.5, -11)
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
        columns = config.Columns == 2 and 2 or 1,
        columnRatio = math.clamp(tonumber(config.ColumnRatio) or 0.58, 0.4, 0.6),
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
    local right = 8
    local actionWidth = width < 380 and 26 or 32
    for _, control in ipairs({w.closeButton, w.maxButton, w.minus, w.menuButton}) do
        control.Size = UDim2.fromOffset(actionWidth, 34)
        right += actionWidth
        control.Position = UDim2.new(1, -right, 0, 11)
        right += 4
    end
    if w.findButton then
        local searchWidth = width >= 850 and 218 or (width >= 610 and 120 or 32)
        right += searchWidth
        w.findButton.Size = UDim2.fromOffset(searchWidth, 34)
        w.findButton.Position = UDim2.new(1, -right, 0, 11)
        w.findButton.Text = searchWidth == 32 and "⌕" or (KrynoxUI:Translate("Search") .. "  ·  Ctrl+K")
        right += 8
    end
    w.titleRight = right
    w.titleLabel.Size = UDim2.fromOffset(math.max(0, width - right - w.titleLeft), w.subtitleLabel and 29 or 56)
    if w.subtitleLabel then w.subtitleLabel.Size = UDim2.fromOffset(math.max(0, width - right - w.titleLeft), 17) end
    if w.mobile == mobile then
        for _, tab in ipairs(w.tabs) do updateTabColumns(tab) end
        return
    end
    w.mobile = mobile
    if w.navCaption then w.navCaption.Visible = not mobile end
    w.nav.CanvasPosition = Vector2.new(0, 0)
    if mobile then
        w.nav.Size = UDim2.new(1, 0, 0, 52)
        w.nav.AutomaticCanvasSize = Enum.AutomaticSize.X
        w.nav.ScrollingDirection = Enum.ScrollingDirection.X
        w.navList.FillDirection = Enum.FillDirection.Horizontal
        w.pages.Position, w.pages.Size = UDim2.fromOffset(0, 52), UDim2.new(1, 0, 1, -52)
    else
        w.nav.Size = UDim2.new(0, 178, 1, 0)
        w.nav.AutomaticCanvasSize = Enum.AutomaticSize.Y
        w.nav.ScrollingDirection = Enum.ScrollingDirection.Y
        w.navList.FillDirection = Enum.FillDirection.Vertical
        w.pages.Position, w.pages.Size = UDim2.fromOffset(178, 0), UDim2.new(1, -178, 1, 0)
    end
    for _, tab in ipairs(w.tabs) do
        sizeTab(tab, mobile)
        updateTabColumns(tab)
    end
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
