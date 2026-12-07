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
