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
