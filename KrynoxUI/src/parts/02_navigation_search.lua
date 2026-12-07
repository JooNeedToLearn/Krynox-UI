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
