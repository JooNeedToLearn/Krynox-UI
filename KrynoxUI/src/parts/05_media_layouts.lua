-- Media, nested layouts, localization, and capability inventory.

local function registerVisual(section, kind, title, row, handle)
    local record = {kind = kind, title = tostring(title or kind), section = section,
        window = section.window, row = row, handle = handle}
    handle.title = record.title
    handle.section = section
    if kind == "Tooltip" or kind == "ContextMenu" or kind == "InfoIcon" then
        section.window.overlays = section.window.overlays or setmetatable({}, {__mode = "k"})
        section.window.overlays[handle] = true
    end
    table.insert(section.controls, record)
    function handle:SetTitle(value)
        if self.destroyed then return end
        record.title = tostring(value)
        handle.title = record.title
        if handle.heading then handle.heading.Text = record.title end
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    function handle:SetVisible(value)
        if self.destroyed then return end
        local visible = value == true
        if not visible then
            if type(self.Close) == "function" then pcall(self.Close, self)
            elseif self.popup then self.popup.Visible = false end
            local roots = {}
            if self.groupSection then roots[#roots + 1] = self.groupSection end
            for _, nested in ipairs(self.groupSections or {}) do roots[#roots + 1] = nested end
            for _, nested in ipairs(roots) do
                if section.window.dropdown and sectionIsWithin(section.window.dropdown.section, nested) then closeDropdown(section.window) end
                if section.window.capture and sectionIsWithin(section.window.capture.section, nested) then stopCapture(section.window) end
                closeWindowOverlays(section.window, nested)
            end
        end
        row.Visible = visible
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    function handle:SetEnabled(value)
        if self.destroyed then return end
        local enabled = value == true
        self.disabled = not enabled
        local isContainer = kind == "HStack" or kind == "VStack" or kind == "Grid" or kind == "Tabbox"
        if isContainer then
            for _, nested in ipairs(self.groupSections or {}) do nested.disabled = not enabled end
            if self.groupSection then self.groupSection.disabled = not enabled end
        end
        applyDisabledState(row, sectionIsDisabled(section), nil)
        if isContainer and kind == "Tabbox" then
            for _, tab in ipairs(self.tabs or {}) do
                if tab.button then applyDisabledState(tab.button, sectionIsDisabled(section), not enabled) end
            end
        end
        if isContainer then
            for _, nested in ipairs(self.groupSections or {}) do refreshSectionDisabled(nested) end
            if self.groupSection then refreshSectionDisabled(self.groupSection) end
        else
            applyDisabledState(row, sectionIsDisabled(section), not enabled)
            if self.popup then applyDisabledState(self.popup, sectionIsDisabled(section), not enabled) end
        end
    end
    function handle:SetDependencies(dependencies, mode)
        return bindDependencies(handle, dependencies, mode, function() return not handle.destroyed and not section.window.dead end,
            function(visible) handle:SetVisible(visible) end)
    end
    function handle:SetDependency(parentHandle, expectedValue)
        local links = handle:SetDependencies({{Control = parentHandle, Value = expectedValue}}, "All")
        return links[1]
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        if section.window.overlays then section.window.overlays[self] = nil end
        if self.connections then
            for _, connection in ipairs(self.connections) do pcall(function() connection:Disconnect() end) end
            table.clear(self.connections)
        end
        if self.connection then self.connection:Disconnect(); self.connection = nil end
        if self.popup then self.popup:Destroy(); self.popup = nil end
        if self.entries then
            for _, entry in pairs(self.entries) do pcall(function() entry:Destroy() end) end
            table.clear(self.entries)
        end
        if self.rows then table.clear(self.rows) end
        local index = table.find(section.controls, record)
        if index then table.remove(section.controls, index) end
        row:Destroy()
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    handle.connections = handle.connections or {}
    if handle.disabled == true then handle:SetEnabled(false) end
    if sectionIsDisabled(section) then applyDisabledState(row, true, nil) end
    if section.window.theme and KrynoxUI.ApplyThemeToObject then
        KrynoxUI.ApplyThemeToObject(row, section.window.theme)
    end
    return record
end

local function makeNestedSection(window, tab, name, body)
    return {window = window, tab = tab, name = name, controls = {}, body = body,
        collapsed = false, collapsible = false}
end

local function addMedia(section, kind, config)
    assert(type(config) == "table", kind .. " expects a configuration table")
    local w = section.window
    assert(not w.dead, "Window is destroyed")
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, kind, #section.controls + 1, 6)
    local title = tostring(config.Title or kind)
    local heading = label(row, "Title", title, 1, 14, ink)
    heading.Font = Enum.Font.GothamMedium
    local handle = {window = w, destroyed = false, heading = heading, disabled = config.Disabled == true}
    local record = registerVisual(section, kind, title, row, handle)
    if kind == "Image" then
        local image = new("ImageLabel", row, {
            Name = "ContentImage", LayoutOrder = 2,
            Size = UDim2.new(1, 0, 0, math.clamp(tonumber(config.Height) or 160, 48, 720)),
            BackgroundColor3 = field, BorderSizePixel = 0,
            Image = tostring(config.Image or ""), ScaleType = config.ScaleType or Enum.ScaleType.Fit,
            ImageTransparency = math.clamp(tonumber(config.ImageTransparency) or 0, 0, 1),
        })
        handle.image = image
        function handle:SetImage(value)
            assert(not self.destroyed and type(value) == "string", "Image must be an asset URI")
            image.Image = value
        end
        function handle:SetHeight(value)
            assert(not self.destroyed, "Image is destroyed")
            image.Size = UDim2.new(1, 0, 0, math.clamp(tonumber(value) or 160, 48, 720))
        end
    elseif kind == "Video" then
        local video = new("VideoFrame", row, {
            Name = "VideoContent", LayoutOrder = 2,
            Size = UDim2.new(1, 0, 0, math.clamp(tonumber(config.Height) or 180, 64, 720)),
            BackgroundColor3 = field, BorderSizePixel = 0,
            Video = tostring(config.Video or config.Asset or ""),
            Looped = config.Looped == true,
            Volume = math.clamp(tonumber(config.Volume) or 0.5, 0, 10),
        })
        handle.video = video
        function handle:Play() if not self.destroyed then video:Play() end end
        function handle:Pause() if not self.destroyed then video:Pause() end end
        function handle:Stop() if not self.destroyed then video:Pause(); video.TimePosition = 0 end end
        function handle:SetVideo(asset)
            assert(type(asset) == "string", "Video must be an asset URI")
            video:Pause(); video.Video = asset
        end
        if config.AutoPlay == true then task.defer(function() if not handle.destroyed then pcall(function() video:Play() end) end end) end
    elseif kind == "Viewport" then
        local viewport = new("ViewportFrame", row, {
            Name = "ModelViewport", LayoutOrder = 2,
            Size = UDim2.new(1, 0, 0, math.clamp(tonumber(config.Height) or 220, 80, 720)),
            BackgroundColor3 = config.BackgroundColor or field, BorderSizePixel = 0,
            Ambient = config.Ambient or Color3.fromRGB(190, 190, 190),
            LightColor = config.LightColor or Color3.fromRGB(255, 255, 255),
            LightDirection = config.LightDirection or Vector3.new(-1, -1, -1),
        })
        local world = new("WorldModel", viewport, {})
        local camera = new("Camera", viewport, {FieldOfView = math.clamp(tonumber(config.FieldOfView) or 35, 1, 120)})
        viewport.CurrentCamera = camera
        handle.viewport, handle.world, handle.camera = viewport, world, camera
        local function setModel(model)
            for _, child in ipairs(world:GetChildren()) do child:Destroy() end
            if not model then return end
            assert(typeof(model) == "Instance" and (model:IsA("Model") or model:IsA("BasePart")),
                "Viewport Model must be a Model or BasePart")
            local ok, clone = pcall(function() return model:Clone() end)
            if not ok then return nil, tostring(clone) end
            clone.Parent = world
            if clone:IsA("Model") then
                local bounds, size = clone:GetBoundingBox()
                local center = bounds.Position
                local radius = math.max(size.X, size.Y, size.Z, 1)
                local distance = radius / math.tan(math.rad(camera.FieldOfView / 2)) * 0.65
                camera.CFrame = CFrame.lookAt(center + Vector3.new(0, radius * 0.12, distance), center)
            else
                local center = clone.Position
                local radius = math.max(clone.Size.X, clone.Size.Y, clone.Size.Z, 1)
                local distance = radius / math.tan(math.rad(camera.FieldOfView / 2)) * 1.8
                camera.CFrame = CFrame.lookAt(center + Vector3.new(0, 0, distance), center)
            end
            return clone
        end
        handle.SetModel = function(_, model) return setModel(model) end
        function handle:SetCamera(cframe)
            assert(typeof(cframe) == "CFrame", "Camera transform must be a CFrame")
            camera.CFrame = cframe
        end
        function handle:SetFieldOfView(value)
            camera.FieldOfView = math.clamp(tonumber(value) or 35, 1, 120)
        end
        if config.Model then setModel(config.Model) end
    elseif kind == "Code" then
        local height = math.clamp(tonumber(config.Height) or 180, 72, 720)
        local gutterWidth = config.ShowLineNumbers == true and 34 or 0
        local editor = frame(row, "CodeEditor", UDim2.new(1, 0, 0, height), config.BackgroundColor or field)
        editor.LayoutOrder = 2
        editor.ClipsDescendants = true
        local code = new("TextBox", editor, {
            Name = "CodeContent", LayoutOrder = 2,
            Position = UDim2.fromOffset(gutterWidth, 0),
            Size = UDim2.new(1, -gutterWidth, 1, 0),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Font = Enum.Font.Code, TextSize = math.clamp(tonumber(config.TextSize) or 13, 9, 24),
            TextColor3 = config.TextColor or ink, PlaceholderColor3 = muted,
            Text = tostring(config.Code or config.Content or ""),
            PlaceholderText = tostring(config.Placeholder or ""),
            ClearTextOnFocus = false, MultiLine = true, TextWrapped = config.Wrap == true,
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
            TextEditable = config.Editable == true, Selectable = true,
        })
        code:SetAttribute("KrynoxEditable", config.Editable == true)
        pad(code, 8, 8)
        handle.code, handle.editor = code, editor
        function handle:GetCode() if not self.destroyed then return code.Text end end
        function handle:SetCode(value) assert(not self.destroyed and type(value) == "string", "Code must be a string"); code.Text = value end
        function handle:SetEditable(value) assert(not self.destroyed, "Code viewer is destroyed"); code.TextEditable = value == true; code:SetAttribute("KrynoxEditable", code.TextEditable) end
        handle.connections[#handle.connections + 1] = code.FocusLost:Connect(function(enterPressed)
            invoke(config.Callback, code.Text, enterPressed)
        end)
        if config.ShowLineNumbers then
            local gutter = label(editor, "LineNumbers", "", 1, 11, muted)
            gutter.Font = Enum.Font.Code
            gutter.Position = UDim2.fromOffset(4, 8)
            gutter.Size = UDim2.new(0, 26, 1, -16)
            gutter.AutomaticSize = Enum.AutomaticSize.None
            gutter.TextXAlignment = Enum.TextXAlignment.Right
            gutter.TextYAlignment = Enum.TextYAlignment.Top
            local function updateLines()
                local count = select(2, code.Text:gsub("\n", "")) + 1
                local lines = {}
                for i = 1, count do lines[i] = tostring(i) end
                gutter.Text = table.concat(lines, "\n")
            end
            updateLines()
            handle.connections[#handle.connections + 1] = code:GetPropertyChangedSignal("Text"):Connect(updateLines)
        end
    end
    if w.theme and KrynoxUI.ApplyThemeToObject then KrynoxUI.ApplyThemeToObject(row, w.theme) end
    if handle.disabled == true then handle:SetEnabled(false) end
    if sectionIsDisabled(section) then applyDisabledState(row, true, nil) end
    return handle
end

Section.AddImage = function(section, config) return addMedia(section, "Image", config) end
Section.AddVideo = function(section, config) return addMedia(section, "Video", config) end
Section.AddViewport = function(section, config) return addMedia(section, "Viewport", config) end
Section.AddCode = function(section, config) return addMedia(section, "Code", config) end
Section.AddCodeBlock = Section.AddCode

local function addTooltip(section, config)
    config = config or {}
    assert(type(config) == "table" and type(config.Text or config.Content) == "string", "Tooltip requires Text")
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, "Tooltip", #section.controls + 1, 2)
    local trigger = button(row, "TooltipTrigger", tostring(config.Title or "ⓘ  Info"), 1)
    trigger.Size = UDim2.new(1, 0, 0, 34)
    local popup = frame(section.window.surface, "TooltipPopup", UDim2.fromOffset(240, 0), rail)
    popup.Visible = false
    popup.ZIndex = 80
    popup.AutomaticSize = Enum.AutomaticSize.Y
    pad(popup, 10, 8)
    local text = label(popup, "TooltipText", tostring(config.Text or config.Content), 1, 13, ink)
    text.ZIndex = 81
    text.Size = UDim2.new(1, 0, 0, 0)
    local function show()
        if section.window.dead or not trigger.Active or sectionIsDisabled(section) then return end
        local surfaceSize = section.window.surface.AbsoluteSize
        local width = 240
        local x = math.clamp(trigger.AbsolutePosition.X, 0, math.max(0, surfaceSize.X - width))
        local y = trigger.AbsolutePosition.Y + trigger.AbsoluteSize.Y + 4
        if y + popup.AbsoluteSize.Y > surfaceSize.Y then y = math.max(0, trigger.AbsolutePosition.Y - popup.AbsoluteSize.Y - 4) end
        popup.Position = UDim2.fromOffset(x, y)
        popup.Visible = true
        animateScale(popup, 0.98)
    end
    local function hide() popup.Visible = false end
    local handle = {window = section.window, popup = popup, trigger = trigger, heading = trigger,
        disabled = config.Disabled == true}
    local record = registerVisual(section, "Tooltip", config.Title or "Tooltip", row, handle)
    handle.connections[#handle.connections + 1] = trigger.MouseEnter:Connect(show)
    handle.connections[#handle.connections + 1] = trigger.MouseLeave:Connect(function()
        if not section.window.input.TouchEnabled then hide() end
    end)
    local function toggleTooltip()
        if popup.Visible then hide() else show() end
    end
    buttonActions[trigger] = toggleTooltip
    handle.connections[#handle.connections + 1] = trigger.Activated:Connect(toggleTooltip)
    function handle:SetText(value)
        assert(not self.destroyed, "Tooltip is destroyed")
        text.Text = tostring(value)
    end
    return handle
end
Section.AddTooltip = addTooltip

local function addContextMenu(section, config)
    config = config or {}
    assert(type(config.Options) == "table", "ContextMenu requires Options")
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, "ContextMenu", #section.controls + 1, 4)
    local trigger = button(row, "ContextMenuTrigger", tostring(config.Title or "Actions  ⋯"), 1)
    trigger.Size = UDim2.new(1, 0, 0, 36)
    local popup = frame(section.window.surface, "ContextMenuPopup", UDim2.fromOffset(210, 0), rail)
    popup.Visible = false
    popup.ZIndex = 90
    popup.AutomaticSize = Enum.AutomaticSize.Y
    pad(popup, 6, 6)
    list(popup, 3)
    local handle = {window = section.window, popup = popup, trigger = trigger, heading = trigger,
        options = {}, disabled = config.Disabled == true}
    local priorFocus
    local function close()
        popup.Visible = false
        if section.window.contextMenu == handle then section.window.contextMenu = nil end
        if priorFocus and priorFocus.Parent and section.window.gui then section.window.gui.SelectedObject = priorFocus end
        priorFocus = nil
    end
    local function open()
        if section.window.dropdown then closeDropdown(section.window) end
        local surfaceSize = section.window.surface.AbsoluteSize
        local width = 210
        local x = math.clamp(trigger.AbsolutePosition.X, 0, math.max(0, surfaceSize.X - width))
        local y = trigger.AbsolutePosition.Y + trigger.AbsoluteSize.Y + 3
        if y + popup.AbsoluteSize.Y > surfaceSize.Y then y = math.max(0, trigger.AbsolutePosition.Y - popup.AbsoluteSize.Y - 3) end
        popup.Position = UDim2.fromOffset(x, y)
        popup.Visible = true
        priorFocus = section.window.gui.SelectedObject
        section.window.contextMenu = handle
        if handle.options[1] then section.window.gui.SelectedObject = handle.options[1] end
    end
    local function toggleMenu() if popup.Visible then close() else open() end end
    buttonActions[trigger] = toggleMenu
    handle.connections = handle.connections or {}
    handle.connections[#handle.connections + 1] = trigger.Activated:Connect(toggleMenu)
    handle.connections[#handle.connections + 1] = section.window.input.InputBegan:Connect(function(input)
        if not popup.Visible or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then return end
        local point = Vector2.new(input.Position.X, input.Position.Y)
        local function inside(gui)
            local pos, size = gui.AbsolutePosition, gui.AbsoluteSize
            return point.X >= pos.X and point.X <= pos.X + size.X and point.Y >= pos.Y and point.Y <= pos.Y + size.Y
        end
        if not inside(popup) and not inside(trigger) then close() end
    end)
    for index, option in ipairs(config.Options) do
        assert(type(option) == "table" and type(option.Title or option.Name) == "string"
            and (option.Callback == nil or type(option.Callback) == "function"), "Context menu option needs Title and a valid Callback")
        local selectedOption = option
        local item = button(popup, "ContextAction", tostring(selectedOption.Title or selectedOption.Name), index, function()
            close(); invoke(selectedOption.Callback, handle)
        end)
        item.ZIndex = 91
        if handle.disabled then applyDisabledState(item, nil, true) end
        if sectionIsDisabled(section) then applyDisabledState(item, true, nil) end
        if option.Disabled == true then item:SetAttribute("KrynoxEnabled", false); item.Active = false; item.Selectable = false; item.AutoButtonColor = false; item.TextTransparency = 0.5; buttonActions[item] = nil end
        handle.options[#handle.options + 1] = item
    end
    registerVisual(section, "ContextMenu", config.Title or "Context Menu", row, handle)
    function handle:SetOptions(options)
        assert(not self.destroyed and type(options) == "table", "A live context menu and options table are required")
        for _, item in ipairs(handle.options) do item:Destroy() end
        table.clear(handle.options)
        for index, option in ipairs(options) do
            assert(type(option) == "table" and type(option.Title or option.Name) == "string"
            and (option.Callback == nil or type(option.Callback) == "function"), "Context menu option needs Title and a valid Callback")
            local selectedOption = option
            local item = button(popup, "ContextAction", tostring(selectedOption.Title or selectedOption.Name), index, function()
                close(); invoke(selectedOption.Callback, handle)
            end)
            item.ZIndex = 91
            if handle.disabled then applyDisabledState(item, nil, true) end
            if sectionIsDisabled(section) then applyDisabledState(item, true, nil) end
            if selectedOption.Disabled == true then item:SetAttribute("KrynoxEnabled", false); item.Active = false; item.Selectable = false; item.AutoButtonColor = false; item.TextTransparency = 0.5; buttonActions[item] = nil end
            handle.options[#handle.options + 1] = item
        end
    end
    function handle:Open() open() end
    function handle:Close() close() end
    return handle
end
Section.AddContextMenu = addContextMenu

local function addLayout(section, kind, config)
    config = config or {}
    assert(type(config) == "table", "Layout config must be a table")
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, kind, #section.controls + 1, tonumber(config.Gap) or 8)
    row.Name = kind .. "Container"
    local layout = row:FindFirstChildOfClass("UIListLayout")
    if layout then layout:Destroy() end
    local columns = math.clamp(math.floor(tonumber(config.Columns) or 2), 1, 6)
    local layoutConnections = {}
    if kind == "Grid" then
        row.AutomaticSize = Enum.AutomaticSize.None
        local grid = new("UIGridLayout", row, {
            SortOrder = Enum.SortOrder.LayoutOrder,
            CellPadding = UDim2.fromOffset(tonumber(config.Gap) or 8, tonumber(config.Gap) or 8),
            CellSize = config.CellSize or UDim2.new(1 / columns, -8, 0, tonumber(config.CellHeight) or 78),
        })
        row.AutomaticSize = Enum.AutomaticSize.Y
        local layoutConnection = grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            if not row.Parent then return end
            row.Size = UDim2.new(1, 0, 0, grid.AbsoluteContentSize.Y)
        end)
        table.insert(layoutConnections, layoutConnection)
    else
        new("UIListLayout", row, {
            SortOrder = Enum.SortOrder.LayoutOrder,
            FillDirection = kind == "HStack" and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
            Padding = UDim.new(0, tonumber(config.Gap) or 8),
            HorizontalAlignment = config.HorizontalAlignment or Enum.HorizontalAlignment.Left,
            VerticalAlignment = config.VerticalAlignment or Enum.VerticalAlignment.Top,
        })
    end
    local nested = makeNestedSection(section.window, section.tab, section.name .. " / " .. kind, row)
    nested.tabbox, nested.tabboxTab = section.tabbox, section.tabboxTab
    nested.groupParent = section
    local handle = {window = section.window, body = row, nested = nested, kind = kind, connections = layoutConnections,
        destroyed = false, disabled = config.Disabled == true}
    handle.groupSections = {nested}
    local record = registerVisual(section, kind, config.Title or kind, row, handle)
    local addMethods = {"Button", "Toggle", "Checkbox", "Input", "NumberInput", "Slider", "RangeSlider",
        "Dropdown", "MultiDropdown", "MultiSelect", "Keybind", "ColorPicker", "Paragraph",
        "Label", "Divider", "Spacer", "ProgressBar", "Tag", "Badge", "Groupbox", "Image", "Video",
        "Viewport", "Code", "CodeBlock", "Tooltip", "ContextMenu", "RadioGroup", "Radio", "TextArea",
        "MultilineInput", "Table", "DataTable", "Stat", "Card", "PlayerList", "SegmentedControl",
        "ThemeSelector", "LocaleSelector", "CopyButton", "Copy", "SearchableDropdown", "ToggleSwitch"}
    local function addChild(method, cfg)
        assert(not handle.destroyed and not section.window.dead, "Layout is destroyed")
        local fn = Section["Add" .. method]
        assert(type(fn) == "function", "Unsupported layout control: " .. method)
        local child = fn(nested, cfg or {})
        local childRecord = nested.controls[#nested.controls]
        if childRecord and childRecord.row then
            if kind == "HStack" then
                childRecord.row.Size = config.ItemSize or UDim2.new(0.5, -4, 0, 0)
            elseif kind == "Grid" then
                childRecord.row.Size = config.CellSize or UDim2.new(1 / columns, -8, 0, tonumber(config.CellHeight) or 78)
            else
                childRecord.row.Size = UDim2.new(1, 0, 0, 0)
            end
        end
        return child
    end
    for _, method in ipairs(addMethods) do
        local methodName = method
        handle["Add" .. methodName] = function(_, cfg) return addChild(methodName, cfg) end
    end
    function handle:AddSection(title)
        local body = stack(row, "Subsection", #nested.controls + 1, 6)
        local heading = label(body, "SubsectionTitle", tostring(title or "Section"), 1, 14, accent)
        heading.Font = Enum.Font.GothamBold
        local sub = makeNestedSection(section.window, section.tab, nested.name .. " / " .. tostring(title), body)
        sub.tabbox, sub.tabboxTab = nested.tabbox, nested.tabboxTab
        sub.groupParent = nested
        sub.disabled = handle.disabled == true
        table.insert(handle.groupSections, sub)
        local proxy = setmetatable(sub, {__index = Section})
        return proxy
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        if section.window.overlays then section.window.overlays[self] = nil end
        for _, connection in ipairs(self.connections or {}) do pcall(function() connection:Disconnect() end) end
        if self.connections then table.clear(self.connections) end
        for _, group in ipairs(self.groupSections) do
            for _, child in ipairs(table.clone(group.controls)) do
                if child.handle and child.handle.Destroy then child.handle:Destroy()
                elseif child.row then child.row:Destroy() end
            end
            group.dead = true
            table.clear(group.controls)
        end
        row:Destroy()
        local index = table.find(section.controls, record)
        if index then table.remove(section.controls, index) end
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    return handle
end
Section.AddHStack = function(section, config) return addLayout(section, "HStack", config) end
Section.AddVStack = function(section, config) return addLayout(section, "VStack", config) end
Section.AddGrid = function(section, config) return addLayout(section, "Grid", config) end
Section.AddPanel = Section.AddGroupbox

local function addTabbox(section, config)
    config = config or {}
    assert(type(config) == "table", "Tabbox config must be a table")
    ensureSectionMounted(section)
    assert(section.body, "The target section is not mounted")
    local row = stack(section.body, "Tabbox", #section.controls + 1, 6)
    local title = tostring(config.Title or "")
    local heading = title ~= "" and label(row, "TabboxTitle", title, 1, 14, ink) or nil
    local nav = scroll(row, "TabboxNavigation")
    nav.Size = UDim2.new(1, 0, 0, 36)
    nav.AutomaticCanvasSize = Enum.AutomaticSize.X
    nav.ScrollingDirection = Enum.ScrollingDirection.X
    nav.ScrollBarThickness = 0
    nav.BackgroundColor3, nav.BackgroundTransparency = rail, 0
    local navLayout = new("UIListLayout", nav, {FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3)})
    local pages = frame(row, "TabboxPages", UDim2.new(1, 0, 0, 0))
    pages.AutomaticSize = Enum.AutomaticSize.Y
    local handle = {window = section.window, tabs = {}, groupSections = {}, destroyed = false,
        disabled = config.Disabled == true}
    local record = registerVisual(section, "Tabbox", title ~= "" and title or "Tabbox", row, handle)
    local function select(tab)
        if handle.destroyed then return end
        for _, item in ipairs(handle.tabs) do
            item.page.Visible = item == tab
            item.button.BackgroundTransparency = item == tab and 0 or 1
            item.button.TextColor3 = item == tab and ink or muted
        end
        handle.active = tab
    end
    function handle:AddTab(name, icon)
        assert(not self.destroyed and type(name) == "string" and name ~= "", "Tabbox tab requires a name")
        local tab = {name = name}
        tab.button = button(nav, "TabboxTab", (icon and tostring(icon) .. "  " or "") .. name, #self.tabs + 1, function() select(tab) end)
        tab.button.Size = UDim2.new(0, math.max(76, #name * 9 + 24), 1, 0)
        tab.button.TextXAlignment = Enum.TextXAlignment.Center
        tab.button.BackgroundTransparency = 1
        if handle.disabled then applyDisabledState(tab.button, sectionIsDisabled(section), true) end
        tab.page = stack(pages, "TabboxPage", #self.tabs + 1, 8)
        tab.page.Visible = false
        local nested = makeNestedSection(section.window, section.tab, section.name .. " / " .. name, tab.page)
        nested.tabbox, nested.tabboxTab = handle, tab
        nested.groupParent = section
        nested.disabled = handle.disabled == true
        tab.section = nested
        table.insert(self.tabs, tab)
        table.insert(self.groupSections, nested)
        if #self.tabs == 1 then select(tab) end
        local proxy = setmetatable(nested, {__index = Section})
        proxy.Tabbox = self
        return proxy
    end
    function handle:Select(name)
        for _, tab in ipairs(self.tabs) do
            if tab.name == name then
                if sectionIsDisabled(tab.section) or self.disabled then return false end
                select(tab)
                return true
            end
        end
        return false
    end
    function handle:GetTabs()
        local names = {}; for i, tab in ipairs(self.tabs) do names[i] = tab.name end; return names
    end
    function handle:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        clearDependencyLinks(self)
        if section.window.overlays then section.window.overlays[self] = nil end
        for _, connection in ipairs(self.connections or {}) do pcall(function() connection:Disconnect() end) end
        if self.connections then table.clear(self.connections) end
        for _, group in ipairs(self.groupSections) do
            for _, child in ipairs(table.clone(group.controls)) do
                if child.handle and child.handle.Destroy then child.handle:Destroy() end
            end
            group.dead = true
            table.clear(group.controls)
        end
        row:Destroy()
        local index = table.find(section.controls, record)
        if index then table.remove(section.controls, index) end
        table.clear(self.tabs); table.clear(self.groupSections)
        if section.window.refreshSearch then section.window.refreshSearch() end
    end
    if type(config.Tabs) == "table" then
        for _, item in ipairs(config.Tabs) do
            local page = handle:AddTab(item.Name or item.Title, item.Icon)
            if type(item.Build) == "function" then invoke(item.Build, page) end
        end
    end
    return handle
end
Section.AddTabbox = addTabbox
Section.AddTabBox = addTabbox
Section.AddSubtabs = addTabbox

-- Common aliases found across the reference APIs.
Section.AddSwitch = Section.AddToggle
Section.AddTextBox = Section.AddInput
Section.AddTextbox = Section.AddInput
Section.AddKeyPicker = Section.AddKeybind
Section.AddColorPicker = Section.AddColorPicker
Section.AddSelect = Section.AddDropdown
Section.AddSeparator = Section.AddDivider
Section.AddProgress = Section.AddProgressBar
Section.AddImagePreview = Section.AddImage
Section.AddVideoPlayer = Section.AddVideo
Section.AddViewportFrame = Section.AddViewport
Section.AddCodeViewer = Section.AddCode

local locales = {
    en = {Search = "Search", SearchHint = "Control, section, or tab name", EmptyControls = "No controls yet", Active = "On", Inactive = "Off", Back = "Back", NoResults = "No controls found", Settings = "Settings"},
    id = {Search = "Cari", SearchHint = "Nama kontrol, bagian, atau tab", EmptyControls = "Belum ada kontrol", Active = "Aktif", Inactive = "Nonaktif", Back = "Kembali", NoResults = "Kontrol tidak ditemukan", Settings = "Pengaturan"},
}
KrynoxUI.Locales = locales
KrynoxUI.CurrentLocale = "en"
function KrynoxUI:RegisterLocale(name, dictionary)
    assert(type(name) == "string" and name ~= "" and type(dictionary) == "table", "Locale requires a name and dictionary")
    locales[name] = table.clone(dictionary)
    return true
end
function KrynoxUI:Translate(key, fallback)
    local active = locales[self.CurrentLocale] or {}
    local english = locales.en or {}
    return active[key] or english[key] or fallback or key
end
function KrynoxUI:SetLocale(name)
    assert(locales[name], "Unknown locale: " .. tostring(name))
    self.CurrentLocale = name
    for _, window in ipairs(windows) do
        if window.findButton and window.bounds then layout(window) end
        for _, tab in ipairs(window.tabs) do
            for _, section in ipairs(tab.sections) do
                for _, record in ipairs(section.controls) do
                    if record.kind == "Toggle" and record.paint then record.paint() end
                end
            end
        end
        if window.searchView then
            window.searchInput.PlaceholderText = self:Translate("SearchHint")
            if window.refreshSearch then window.refreshSearch() end
            local header = window.searchView:FindFirstChild("Header")
            local title = header and header:FindFirstChild("Title")
            if title then title.Text = self:Translate("Search", "Search controls") end
            local back = header and header:FindFirstChild("Back")
            if back then back.Text = self:Translate("Back", "Back") end
        end
    end
    return true
end

function Section:AddThemeSelector(config)
    config = config or {}
    local names = KrynoxUI:GetThemes()
    local scoped = config.Scope == "Window" or config.PerWindow == true
    if scoped then table.insert(names, "Global") end
    local current = config.Default or (scoped and (self.window.themeName or "Global")) or KrynoxUI.CurrentTheme or "Krynox"
    return self:AddDropdown({Title = config.Title or "Theme", Options = names, Default = current,
        Flag = config.Flag, Callback = function(value)
            if value then
                if scoped then
                    if value == "Global" then self.window:UseGlobalTheme() else self.window:SetTheme(value) end
                else
                    KrynoxUI:SetTheme(value)
                end
            end
            invoke(config.Callback, value)
        end})
end

function Section:AddLocaleSelector(config)
    config = config or {}
    local names = {}; for name in pairs(locales) do names[#names + 1] = name end; table.sort(names)
    return self:AddDropdown({Title = config.Title or "Language", Options = names,
        Default = config.Default or KrynoxUI.CurrentLocale, Flag = config.Flag,
        Callback = function(value) if value then KrynoxUI:SetLocale(value) end; invoke(config.Callback, value) end})
end

function Window:CreateInterfaceManager(adapter)
    assert(not self.dead and type(adapter) == "table", "InterfaceManager requires a live window and adapter")
    assert(type(adapter.Write) == "function" and type(adapter.Read) == "function", "Interface adapter requires Write and Read")
    local manager = {window = self, adapter = adapter}
    function manager:Save(name)
        if self.window.dead then return false, "Window destroyed" end
        local data = game:GetService("HttpService"):JSONEncode({schema = 1,
            size = {x = self.window.panel.AbsoluteSize.X, y = self.window.panel.AbsoluteSize.Y},
            visible = self.window:IsVisible(), locale = KrynoxUI.CurrentLocale})
        local ok, result, detail = pcall(self.adapter.Write, tostring(name or "interface"), data)
        if not ok then return false, tostring(result) end
        if result == false then return false, tostring(detail or "Adapter Write returned false") end
        return true
    end
    function manager:Load(name)
        if self.window.dead then return false, "Window destroyed" end
        local ok, raw = pcall(self.adapter.Read, tostring(name or "interface"))
        if not ok or type(raw) ~= "string" then return false, tostring(raw or "Read did not return text") end
        local decodedOk, data = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
        if not decodedOk or type(data) ~= "table" or data.schema ~= 1 then return false, "Invalid interface configuration" end
        if type(data.size) == "table" and finite(data.size.x) and finite(data.size.y) then
            if data.size.x <= 0 or data.size.y <= 0 then return false, "Invalid stored window size" end
            self.window:SetSize(Vector2.new(data.size.x, data.size.y))
        end
        if type(data.locale) == "string" and locales[data.locale] then KrynoxUI:SetLocale(data.locale) end
        if type(data.visible) == "boolean" then self.window:SetVisible(data.visible) end
        return true
    end
    return manager
end

function Window:BuildSettingsTab(config)
    config = config or {}
    local tab = self:AddTab({Name = config.Name or KrynoxUI:Translate("Settings", "Settings"), Icon = config.Icon or "settings"})
    local general = tab:AddSection(config.SectionTitle or "Interface")
    general:AddThemeSelector({Title = config.ThemeTitle or "Theme"})
    general:AddLocaleSelector({Title = config.LocaleTitle or "Language"})
    general:AddButton({Title = "Center window", Callback = function() self:Center() end})
    general:AddButton({Title = "Restore window", Callback = function() self:Restore() end})
    return tab
end

function KrynoxUI:GetCapabilities()
    return {
        Core = {"Window", "MultipleWindows", "Tabs", "Sections", "Search", "CommandPalette", "Dialog", "Notification",
            "TabGroups", "TabFilter", "HeaderActions", "Maximize", "NotificationQueue", "ResponsiveLayout",
            "KeyboardNavigation", "WindowPosition", "WindowSubtitle", "WindowBackground", "WindowTransparency", "ToggleUI", "OnDestroy", "ResponsiveSectionColumns"},
        Controls = {"Button", "Toggle", "Switch", "Checkbox", "Input", "TextBox", "NumberInput", "Slider",
            "RangeSlider", "Dropdown", "SearchableDropdown", "MultiSelect", "Keybind", "ColorPicker", "ColorPickerAlpha",
            "RainbowColorPicker", "Paragraph", "Label", "Divider", "Spacer", "ProgressBar", "Tag", "Badge", "Image",
            "Video", "Viewport", "Code", "Tooltip", "InfoIcon", "ContextMenu", "RichText", "LoadingIndicator",
            "SearchBar", "CopyButton", "BounceMicroInteraction", "RadioGroup", "SegmentedControl", "TextArea",
            "DataTable", "Stat", "Card", "PlayerList"},
        Layouts = {"Groupbox", "DependencyBox", "HStack", "VStack", "Grid", "Tabbox", "Subtabs"},
        Managers = {"ThemeManager", "ThemeEditor", "ConfigManager", "ConfigPanel", "InterfaceManager", "Localization",
            "Watermark", "KeybindList", "PerWindowThemes"},
        Appearance = {"SemanticColorTokens", "ThemePresets", "CustomThemeTokens", "BackgroundImage", "IconRegistry", "PanelTransparency", "BrandLogo"},
        Adapters = {"RobloxNative", "OptionalExecutorFilesystem", "PotassiumFilesystem", "ClipboardAdapter"},
        Status = {
            Complete = {"ConfigProfilesCRUD", "KeybindList", "NotificationQueue"},
            Partial = {"CommandPalette", "CommandRegistry", "SearchableDropdown", "SegmentedControl", "GUIParentResolver",
                "DataTable", "ThemeEditor", "ConfigPanel", "SemanticColorTokens", "Watermark", "PlayerList", "CodeViewer"},
            Experimental = {"CoreGuiParenting", "GetHuiParenting"},
            Unavailable = {"VirtualizedDataTable", "LuauSyntaxHighlighter", "GamepadNavigation", "NestedContextMenu"},
        },
    }
end
