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
    local row = stack(section.body, "SegmentedControl", #section.controls + 1, 6)
    local heading = label(row, "Title", config.Title, 1, 14, ink)
    local choices = scroll(row, "Segments")
    choices.LayoutOrder = 2
    choices.Size = UDim2.new(1, 0, 0, 42)
    choices.AutomaticSize = Enum.AutomaticSize.None
    choices.AutomaticCanvasSize = Enum.AutomaticSize.X
    choices.ScrollingDirection = Enum.ScrollingDirection.X
    choices.ScrollBarThickness = 0
    local layoutObject = list(choices, 4)
    layoutObject.FillDirection = Enum.FillDirection.Horizontal
    layoutObject.VerticalAlignment = Enum.VerticalAlignment.Center
    local palette = w.theme or defaultPalette
    local indicator = frame(choices, "ActiveIndicator", UDim2.fromOffset(80, 34), palette.Accent)
    indicator.ZIndex = 1
    new("UICorner", indicator, {CornerRadius = UDim.new(0, 7)})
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
                buttonHandle.TextColor3 = (option.Disabled or handle.disabled) and colors.Muted
                    or (option.Value == value and colors.Background or colors.Text)
                buttonHandle.Active = not handle.disabled and not option.Disabled
                buttonHandle.Selectable = not handle.disabled and not option.Disabled
                buttonHandle.BackgroundTransparency = 1
            end
            offset += width + 4
        end
        local selectedIndex = 1
        for index, option in ipairs(options) do if option.Value == value then selectedIndex = index; break end end
        local selectedButton = buttons[selectedIndex]
        if selectedButton then
            indicator.Visible = true
            local target = {
                Position = UDim2.fromOffset(offsets[selectedIndex] or 0, 4),
                Size = UDim2.fromOffset(widths[selectedIndex] or 80, 34),
            }
            if KrynoxUI._Tween then KrynoxUI:_Tween(indicator, 0.16, target)
            else indicator.Position, indicator.Size = target.Position, target.Size end
        else
            indicator.Visible = false
        end
        indicator.BackgroundColor3 = colors.Accent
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
            item.Size = UDim2.fromOffset(width, 34)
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
    return self.minKey
end

function Section:SetTitle(value)
    assert(not self.dead and not self.window.dead and type(value) == "string", "Section title must be a string")
    self.name = value
    if self.heading then
        self.heading.Text = (self.collapsed and "▸  " or (self.collapsible and "▾  " or "")) .. value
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
