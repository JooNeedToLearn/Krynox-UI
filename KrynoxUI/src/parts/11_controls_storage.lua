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
