local function manipulateWindow(w, input, resize)
    w:Focus()
    local bounds = w.bounds
    if w.maximized or not bounds or not isPointer(input) then return end
    local fromX, fromY = input.Position.X, input.Position.Y
    trackPointer(w, input, function(x, y)
        local dx, dy = x - fromX, y - fromY
        if resize then
            w.x, w.y = bounds.x, bounds.y
            local viewport = w.surface.AbsoluteSize
            w.requestedSize = UDim2.fromOffset(
                math.min(bounds.width + dx, viewport.X - bounds.x),
                math.min(bounds.height + dy, viewport.Y - bounds.y))
        else
            w.x, w.y = bounds.x + dx, bounds.y + dy
        end
        layout(w)
    end)
end

local function closeDialog(w)
    if not w.dialog then return end
    w.dialog:Destroy()
    w.dialog = nil
    w.workspace.Visible = true
    setFloatingPopoutsVisible(w, w.panel.Visible and not w.searchView)
    local focus = w.priorFocus
    w.priorFocus = nil
    if focus and focus.Parent and w.panel.Visible then w.gui.SelectedObject = focus end
end

function Window:Dialog(config)
    assert(not self.dead and type(config) == "table", "Expected a dialog configuration")
    local actions = config.Buttons or {}
    assert(type(actions) == "table", "Expected dialog Buttons")
    for _, item in ipairs(actions) do
        assert(type(item) == "table" and type(item.Title) == "string"
            and (item.Callback == nil or type(item.Callback) == "function"), "Invalid dialog button")
    end
    self:Restore()
    self:CloseSearch()
    if self.commandPaletteView then self:CloseCommandPalette() end
    closeDialog(self)
    closeDropdown(self)
    closeWindowOverlays(self)
    setFloatingPopoutsVisible(self, false)
    stopCapture(self)
    self.drag = nil
    local focused = self.gui.SelectedObject
    if focused and focused:IsDescendantOf(self.panel) then self.priorFocus = focused end
    local box = self.input:GetFocusedTextBox()
    if box and box:IsDescendantOf(self.panel) then box:ReleaseFocus(false) end
    self.workspace.Visible = false
    local dialog = scroll(self.panel, "Dialog")
    dialog.Position=UDim2.fromOffset(8,8); dialog.Size=UDim2.new(1,-16,1,-16)
    self.dialog = dialog
    pad(dialog, 18, 16)
    list(dialog, 10)
    local heading = label(dialog, "Title", tostring(config.Title or "Konfirmasi"), 1, 19)
    heading.Font = Enum.Font.GothamBold
    label(dialog, "Content", tostring(config.Content or ""), 2, 15, muted)
    if #actions == 0 then actions = {{Title = "Tutup"}} end
    for i, item in ipairs(actions) do
        local b = button(dialog, "Choice", item.Title, i + 2, function()
            if self.dialog ~= dialog then return end
            closeDialog(self)
            invoke(item.Callback)
        end)
        if i == 1 then self.gui.SelectedObject = b end
    end
end

function Window:Minimize()
    if self.dead or not self.panel.Visible then return end
    self:CancelClose()
    self:CloseSearch()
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
    local focused = self.input:GetFocusedTextBox()
    if focused and focused:IsDescendantOf(self.panel) then focused:ReleaseFocus(false) end
    local selected = self.gui.SelectedObject
    if self.blur then self.blur.Enabled = false end
    self.panel.Visible, self.reopen.Visible = false, true
    if selected and selected:IsDescendantOf(self.panel) then self.gui.SelectedObject = self.reopen end
end

function Window:Restore()
    if self.dead then return end
    if self.restoreInput then self.restoreInput.cancel() end
    self:CancelClose()
    if self.blur then self.blur.Enabled = true end
    self.panel.Visible, self.reopen.Visible = true, false
    setFloatingPopoutsVisible(self, not self.dialog and not self.searchView)
    refreshRainbowScheduler()
    animateScale(self.panel, 0.985)
    if self.gui.SelectedObject == self.reopen then
        self.gui.SelectedObject = self.dialog and self.dialog:FindFirstChild("Choice") or self.minus
    end
end

local function visibleUnder(object, root)
    while object and object ~= root do
        if not object.Visible then return false end
        object = object.Parent
    end
    return object == root
end

local function focusNext(w, backward)
    local root = w.dialog or w.commandPaletteView or w.searchView or w.workspace
    local choices = {}
    for _, child in ipairs(root:GetDescendants()) do
        if child:IsA("GuiObject") and child.Selectable and visibleUnder(child, root) then
            table.insert(choices, child)
        end
    end
    if #choices == 0 then return end
    table.sort(choices, function(a, b)
        local ap, bp = a.AbsolutePosition, b.AbsolutePosition
        if ap.Y ~= bp.Y then return ap.Y < bp.Y end
        if ap.X ~= bp.X then return ap.X < bp.X end
        return a.LayoutOrder < b.LayoutOrder
    end)
    local i = table.find(choices, w.gui.SelectedObject)
    local nextIndex = i and ((i - 1 + (backward and -1 or 1)) % #choices + 1)
        or (backward and #choices or 1)
    w.gui.SelectedObject = choices[nextIndex]
end

local function keyInput(w, input, used)
    if w.dead or windows[#windows] ~= w or w.gui.MenuIsOpen then return end
    local key = inputKey(input)
    if not key then return end
    if w.commandPaletteView then
        if key == Enum.KeyCode.Escape then w:CloseCommandPalette(); return end
        if key == Enum.KeyCode.Down then w:MoveCommandSelection(1); return end
        if key == Enum.KeyCode.Up then w:MoveCommandSelection(-1); return end
        if key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
            w:ExecuteSelectedCommand()
            return
        end
    end
    if w.searchView and key == Enum.KeyCode.Escape then w:CloseSearch() return end
    if w.input:GetFocusedTextBox() then return end
    if w.capture then
        local capture = w.capture
        stopCapture(w)
        if key ~= Enum.KeyCode.Escape and key ~= w.minKey then
            local ok, message = capture.handle:SetValue(key)
            if ok == false then w:Notify({Type = "Warning", Title = "Keybind", Content = message}) end
        end
        return
    end
    if used then return end
    local modifierDown = w.input:IsKeyDown(Enum.KeyCode.LeftControl) or w.input:IsKeyDown(Enum.KeyCode.RightControl)
    local listToggled = false
    if not modifierDown then
        for _, listHandle in ipairs(w.keybindLists or {}) do
            if not listHandle.destroyed and listHandle.key == key then
                listHandle:Toggle()
                listToggled = true
            end
        end
    end
    if key == w.minKey then
        if w.panel.Visible then w:Minimize() else w:Restore() end
        return
    end
    if listToggled then return end
    if not w.panel.Visible then return end
    if w.dialog then
        if key == Enum.KeyCode.Escape then closeDialog(w) end
        return
    end
    if w.searchView then return end
    local controlDown = w.input:IsKeyDown(Enum.KeyCode.LeftControl) or w.input:IsKeyDown(Enum.KeyCode.RightControl)
    local shiftDown = w.input:IsKeyDown(Enum.KeyCode.LeftShift) or w.input:IsKeyDown(Enum.KeyCode.RightShift)
    if key == Enum.KeyCode.P and controlDown and shiftDown then
        w:OpenCommandPalette()
        return
    end
    if key == Enum.KeyCode.K and controlDown and w.findButton then
        w:OpenSearch()
        return
    end
    if w.commandPaletteView then return end
    if key == Enum.KeyCode.Escape and w.contextMenu then w.contextMenu:Close() return end
    if key == Enum.KeyCode.Escape and w.dropdown then closeDropdown(w) return end
    if w.grip and w.gui.SelectedObject == w.grip and w.bounds then
        local dx, dy = 0, 0
        if key == Enum.KeyCode.Left then dx = -16 elseif key == Enum.KeyCode.Right then dx = 16 end
        if key == Enum.KeyCode.Up then dy = -16 elseif key == Enum.KeyCode.Down then dy = 16 end
        if dx ~= 0 or dy ~= 0 then
            local bounds = w.bounds
            w.x, w.y = bounds.x, bounds.y
            w:SetSize(Vector2.new(math.max(1, bounds.width + dx), math.max(1, bounds.height + dy)))
            return
        end
    end
    if key == Enum.KeyCode.Left or key == Enum.KeyCode.Right then
        local selected = w.gui.SelectedObject
        for _, c in ipairs(w.sliders) do
            if selected and c.sliderButton == selected and not c.disabled and c.visible ~= false and not sectionIsDisabled(c.section) then
                local index = math.floor((c.value - c.min) / c.step + 0.5)
                local delta = key == Enum.KeyCode.Right and 1 or -1
                setValue(c, c.min + (index + delta) * c.step)
                return
            elseif selected and c.rangeButton == selected and not c.disabled and c.visible ~= false and not sectionIsDisabled(c.section) then
                local delta = key == Enum.KeyCode.Right and c.step or -c.step
                local values = {c.value[1], c.value[2]}
                if c.activeRangeThumb == "high" then
                    values[2] = math.clamp(values[2] + delta, values[1], c.max)
                else
                    values[1] = math.clamp(values[1] + delta, c.min, values[2])
                end
                setValue(c, values)
                return
            end
        end
    end
    local changed = false
    for _, bind in ipairs(table.clone(w.binds)) do
        if usableBinding(bind) and bind.value == key then
            local mode = bind.mode or "Press"
            if mode == "Hold" then
                if not bind.active then
                    bind.active = true
                    invoke(bind.onPressed, key, true)
                    invoke(bind.activationCallback, true, key)
                    changed = true
                end
            elseif mode == "Toggle" then
                bind.toggled = not bind.toggled
                bind.active = bind.toggled
                invoke(bind.onPressed, key, bind.active)
                invoke(bind.activationCallback, bind.active, key)
                changed = true
            elseif mode == "Always" then
                bind.active = true
                invoke(bind.onPressed, key, true)
                invoke(bind.activationCallback, true, key)
                changed = true
            else
                bind.pressToken = (bind.pressToken or 0) + 1
                local token = bind.pressToken
                bind.active = true
                invoke(bind.onPressed, key)
                invoke(bind.activationCallback, key)
                changed = true
                if bind.pressTask then task.cancel(bind.pressTask) end
                if w.dead or bind.destroyed then break end
                bind.pressTask = task.delay(0.22, function()
                    bind.pressTask = nil
                    if not w.dead and not bind.destroyed and bind.mode == "Press" and bind.pressToken == token then
                        bind.active = false
                        if refreshKeybindLists then refreshKeybindLists(w) end
                    end
                end)
            end
        end
        if w.dead then break end
    end
    if changed and refreshKeybindLists then refreshKeybindLists(w) end
end

local function keyRelease(w, input)
    if w.dead then return end
    local key = inputKey(input)
    if not key then return end
    local changed = false
    for _, bind in ipairs(table.clone(w.binds)) do
        if not bind.destroyed and bind.value == key and bind.mode == "Hold" and bind.active then
            bind.active = false
            invoke(bind.onReleased, key, false)
            invoke(bind.activationCallback, false, key)
            changed = true
        end
        if w.dead then break end
    end
    if changed and refreshKeybindLists then refreshKeybindLists(w) end
end

local function own(w, signal, fn)
    table.insert(w.connections, signal:Connect(fn))
end

local function installInput(w)
    own(w, w.input.InputBegan, function(input, used) keyInput(w, input, used) end)
    own(w, w.input.InputChanged, function(input)
        if w.restoreInput and w.restoreInput.changed(input) then return end
        local drag = w.drag
        if not drag then return end
        if input == drag.input or (drag.input.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement) then
            drag.update(input.Position.X, input.Position.Y)
        end
    end)
    own(w, w.input.InputEnded, function(input)
        keyRelease(w, input)
        if w.dead then return end
        if w.restoreInput and w.restoreInput.ended(input) then return end
        local drag = w.drag
        if drag and (input == drag.input or (input.UserInputType == Enum.UserInputType.MouseButton1
            and drag.input.UserInputType == Enum.UserInputType.MouseButton1)) then w.drag = nil end
    end)
    own(w, w.input.WindowFocusReleased, function()
        if w.restoreInput then w.restoreInput.cancel() end
        w.drag = nil
        stopCapture(w)
        local changed = false
        for _, bind in ipairs(table.clone(w.binds)) do
            if bind.mode == "Hold" and bind.active then
                bind.active = false
                invoke(bind.onReleased, bind.value, false)
                invoke(bind.activationCallback, false, bind.value)
                changed = true
            end
        end
        if changed and refreshKeybindLists then refreshKeybindLists(w) end
    end)

    -- Sink the matching release as well, so default navigation cannot activate the same button twice.
    local claimed = {}
    w.context:BindActionAtPriority(w.actionName, function(_, state, input)
        local key = input.KeyCode
        local pass, sink = Enum.ContextActionResult.Pass, Enum.ContextActionResult.Sink
        if state ~= Enum.UserInputState.Begin then
            if not claimed[key] then return pass end
            if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
                claimed[key] = nil
            end
            return sink
        end
        if w.dead or windows[#windows] ~= w or w.gui.MenuIsOpen or w.capture
            or w.input:GetFocusedTextBox() then return pass end
        if key == Enum.KeyCode.Tab then
            if not w.panel.Visible then return pass end
            claimed[key] = true
            local back = w.input:IsKeyDown(Enum.KeyCode.LeftShift) or w.input:IsKeyDown(Enum.KeyCode.RightShift)
            focusNext(w, back)
            return sink
        end
        local selected = w.gui.SelectedObject
        local root = w.panel.Visible and (w.dialog or w.commandPaletteView or w.searchView or w.workspace) or w.reopen
        if not selected or (selected ~= root and not selected:IsDescendantOf(root))
            or not visibleUnder(selected, root) then return pass end
        if selected:IsA("TextBox") then
            if not selected.Active or not selected.Selectable or selected.TextEditable == false then return pass end
            claimed[key] = true
            selected:CaptureFocus()
            return sink
        end
        if not selected.Active or not selected.Selectable then return pass end
        local action = buttonActions[selected]
        if action then
            claimed[key] = true
            action()
            return sink
        end
        return pass
    end, false, Enum.ContextActionPriority.High.Value + 1, Enum.KeyCode.Tab, Enum.KeyCode.Return,
        Enum.KeyCode.KeypadEnter, Enum.KeyCode.Space)
end

local function dispose(w, external)
    if w.dead then return end
    w.dead = true
    for _, listener in ipairs(table.clone(w.destroyListeners or {})) do
        if listener.Connected then
            local callback = listener.fn
            listener:Disconnect()
            invoke(callback, w)
        end
    end
    if w.registry and w.registryId and w.registry[w.registryId] == w then
        w.registry[w.registryId] = nil
    end
    for _, listHandle in ipairs(arrayCopy(w.keybindLists or {})) do
        if listHandle and listHandle.Destroy then pcall(listHandle.Destroy, listHandle) end
    end
    if w.keybindLists then table.clear(w.keybindLists) end
    closeWindowOverlays(w)
    if w.commandPaletteView then pcall(function() w:CloseCommandPalette() end) end
    setFloatingPopoutsVisible(w, false)
    if w.contextMenu then pcall(function() w.contextMenu:Close() end) end
    local editing = w.input:GetFocusedTextBox()
    if editing and editing:IsDescendantOf(w.screen) then editing:ReleaseFocus(false) end
    local index = table.find(windows, w)
    if index then table.remove(windows, index) end
    w.context:UnbindAction(w.actionName)
    for _, link in ipairs(w.connections) do link:Disconnect() end
    table.clear(w.connections)
    local selected = w.gui.SelectedObject
    if selected and selected:IsDescendantOf(w.screen) then w.gui.SelectedObject = nil end
    if w.revealTask then task.cancel(w.revealTask) end
    if w.statusTimer then task.cancel(w.statusTimer); w.statusTimer=nil end
    w.revealTask, w.refreshSearch, w.searchView, w.searchInput, w.findButton = nil, nil, nil, nil, nil
    w.commandPaletteView, w.commandPaletteInput, w.commandPaletteRows = nil, nil, nil
    destroyNotices(w)
    if w.blur then w.blur:Destroy(); w.blur = nil end
    table.clear(w.navItems)
    table.clear(w.headerActions)
    w.onTabSelected = nil
    if w.watermark and w.watermark.Destroy then w.watermark:Destroy() end
    if w.backgroundHandle and w.backgroundHandle.Destroy then w.backgroundHandle:Destroy() end

    for _, tab in ipairs(table.clone(w.tabs)) do
        for _, section in ipairs(table.clone(tab.sections)) do
            for _, record in ipairs(table.clone(section.controls)) do record.handle:Destroy() end
            section.dead = true
        end
        tab.dead = true
        tab.page, tab.button, tab.marker, tab.onSelected = nil, nil, nil, nil
        table.clear(tab.sections)
    end
    table.clear(w.tabs)
    table.clear(w.flags)
    table.clear(w.overlays or {})
    table.clear(w.floatingPopouts or {})
    table.clear(w.binds)
    table.clear(w.sliders)
    table.clear(w.keybindLists or {})
    for _, command in pairs(w.commands or {}) do
        if command.Handle then command.Handle.destroyed = true end
        command.Callback = nil
    end
    table.clear(w.commands or {})
    table.clear(w.commandOrder or {})
    table.clear(w.commandRecent or {})
    if not external then w.screen:Destroy() end
    w.titleLabel, w.subtitleLabel, w.menuButton = nil, nil, nil
    w.screen, w.surface, w.panel, w.workspace, w.nav, w.pages = nil, nil, nil, nil, nil, nil
    w.active, w.dropdown, w.capture, w.drag, w.dialog, w.priorFocus = nil, nil, nil, nil, nil, nil
    if w.reopen then buttonActions[w.reopen] = nil end
    w.restoreInput = nil
    w.brandImage, w.brandMarks = nil, nil
    w.navList, w.reopen, w.minus, w.grip = nil, nil, nil, nil
    w.navCaption, w.emptyState, w.maxButton, w.closeButton = nil, nil, nil, nil
    table.clear(w.destroyListeners or {})
end

function Window:Destroy() dispose(self, false) end

function Window:OnDestroy(callback)
    assert(not self.dead and type(callback) == "function", "OnDestroy requires a live window and callback")
    self.destroyListeners = self.destroyListeners or {}
    local listeners = self.destroyListeners
    local connection = {Connected = true, fn = callback}
    function connection:Disconnect()
        if not self.Connected then return end
        self.Connected, self.fn = false, nil
        removeItem(listeners, self)
    end
    table.insert(listeners, connection)
    return connection
end
Window.OnUnloaded = Window.OnDestroy

-- Branding defaults to the official logo; UseBrandLogo=false disables the automatic request.
KrynoxUI.Brand = {
    Name = "Krynox UI",
    LogoURL = "https://raw.githubusercontent.com/JooNeedToLearn/KrynoxHub-PNG/refs/heads/main/Logo%20Krynox.png",
}
function KrynoxUI:ResolveBrandLogo()
    if self._brandAsset then return self._brandAsset end
    local loader = runtimeFunction("getcustomasset") or runtimeFunction("getsynasset")
    local writer = runtimeFunction("writefile")
    if not loader or not writer then return nil, "Custom image loading is unavailable" end
    local ok, result = pcall(function()
        local bytes = game:HttpGet(self.Brand.LogoURL)
        assert(type(bytes) == "string" and #bytes >= 24 and #bytes <= 4 * 1024 * 1024,
            "Invalid logo size")
        assert(bytes:sub(1, 8) == string.char(137,80,78,71,13,10,26,10)
            and bytes:sub(13,16) == "IHDR", "Logo is not a PNG")
        local path = "KrynoxUI_Brand_Logo.png"
        writer(path, bytes)
        local asset = loader(path)
        assert(type(asset) == "string" and asset ~= "", "No custom asset URI returned")
        return asset
    end)
    if not ok then return nil, tostring(result) end
    self._brandAsset = result
    return result
end

function Window:SetLogo(asset)
    if self.dead or not self.brandImage then return false, "Window is destroyed" end
    if asset ~= nil then
        assert(type(asset) == "string" and asset ~= "", "Logo must be a Roblox image URI or nil")
        assert(not asset:match("^https?://"), "Use a Roblox image URI, not a web URL")
    end
    self.logoGeneration = (self.logoGeneration or 0) + 1
    self.logoAsset = asset
    self.brandImage.Image = asset or ""
    self.brandImage.Visible = asset ~= nil
    local loaded = asset ~= nil and self.brandImage.IsLoaded == true
    for _, mark in ipairs(self.brandMarks) do mark.Visible = not loaded end
    return true
end
function Window:GetLogo()
    return self.logoAsset
end

function KrynoxUI:Window(config)
    config = config or {}
    assert(type(config) == "table", "Expected window configuration")
    local policy = config.ConflictPolicy or "Allow"
    assert(policy == "Allow" or policy == "Reject", "ConflictPolicy expects Allow or Reject")
    if config.Id then assert(type(config.Id) == "string" and config.Id ~= "", "Id requires a nonempty string") end
    local parent, screen, runtimeReport = resolveGuiParent(config)
    local registry = config.Id and sharedWindowRegistry() or nil
    if config.Id and registry then
        local previous = registry[config.Id]
        if previous and previous.Destroy then pcall(previous.Destroy, previous) end
    end
    if config.Id then
        for _, window in ipairs(table.clone(windows)) do
            if window.screen and window.screen.Parent == parent
                and window.screen:GetAttribute("KrynoxWindowId") == config.Id then window:Destroy() end
        end
        for _, prior in ipairs(parent:GetChildren()) do
            if prior ~= screen and prior:IsA("ScreenGui")
                and prior:GetAttribute("KrynoxWindowId") == config.Id then prior:Destroy() end
        end
    end
    local w = setmetatable({
        navItems = {}, headerActions = {}, onTabSelected = config.OnTabSelected, conflictPolicy = policy,
        parent = parent, runtimeReport = runtimeReport, registry = registry, registryId = config.Id,
        tabs = {}, binds = {}, keybindLists = {}, sliders = {}, flags = {}, connections = {},
        overlays = setmetatable({}, {__mode = "k"}),
        floatingPopouts = setmetatable({}, {__mode = "k"}),
        requestedSize = checkedSize(config.Size or UDim2.fromOffset(800, 490)),
        minKey = keyCode(config.MinimizeKey or "RightShift"),
        gui = game:GetService("GuiService"), input = game:GetService("UserInputService"),
        context = game:GetService("ContextActionService"),
        actionName = "KrynoxNavigation_" .. game:GetService("HttpService"):GenerateGUID(false),
    }, Window)

    w.screen = screen
    w.screen.Name = "KrynoxUI"
    w.screen.ResetOnSpawn = false
    w.screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenOwners[w.screen] = w
    if config.Id then w.screen:SetAttribute("KrynoxWindowId", config.Id) end
    w.surface = frame(w.screen, "Surface", full)
    w.panel = frame(w.surface, "Panel", UDim2.fromOffset(640, 420), bg)
    w.panel.ClipsDescendants = true
    new("UICorner", w.panel, {CornerRadius = UDim.new(0, 16)})
    chromeStroke(w.panel, defaultPalette, "Border", .08, 1)
    w.workspace = frame(w.panel, "Workspace", full)
    local header = frame(w.workspace,"Header",UDim2.new(1,-16,0,48),rail)
    header.Position=UDim2.fromOffset(8,8)
    new("UICorner",header,{CornerRadius=UDim.new(0,10)})
    local brand=frame(header,"BrandMark",UDim2.fromOffset(34,34),defaultPalette.Selected)
    brand.Position=UDim2.fromOffset(8,7)
    new("UICorner",brand,{CornerRadius=UDim.new(0,9)})
    chromeStroke(brand,defaultPalette,"AccentPressed",.25)
    w.brandMarks = {}
    for _,spec in ipairs({{9,8,4,18,0},{18,6,4,14,43},{18,16,4,14,-43}}) do
        local bar=frame(brand,"Mark",UDim2.fromOffset(spec[3],spec[4]),accent)
        bar.Position=UDim2.fromOffset(spec[1],spec[2]); bar.Rotation=spec[5]
        new("UICorner",bar,{CornerRadius=UDim.new(0,2)})
        table.insert(w.brandMarks,bar)
    end
    w.brandImage = new("ImageLabel", brand, {Name="OfficialLogo", Image="", Visible=false,
        BackgroundTransparency=1, Position=UDim2.fromOffset(3,3), Size=UDim2.fromOffset(28,28),
        ScaleType=Enum.ScaleType.Fit, ZIndex=2})
    own(w,w.brandImage:GetPropertyChangedSignal("IsLoaded"),function()
        if w.dead then return end
        local loaded=w.logoAsset~=nil and w.brandImage.IsLoaded==true
        for _,mark in ipairs(w.brandMarks) do mark.Visible=not loaded end
    end)
    if config.Logo then
        local asset=tostring(config.Logo)
        if asset:match("^%d+$") then asset="rbxassetid://"..asset end
        if not asset:match("^https?://") and asset~="" then w:SetLogo(asset) end
    end
    local title = label(header, "Title", tostring(config.Title or "KRYNOX UI"), 0, 18)
    title.AutomaticSize, title.TextWrapped = Enum.AutomaticSize.None, false
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.Size, title.Position = UDim2.new(1, -72, 1, 0), UDim2.fromOffset(14, 0)
    title.Font = Enum.Font.GothamBold
    w.titleLabel = title
    local titleRight = config.Searchable == false and 152 or 280
    w.titleLeft = 52
    w.titleRight = titleRight
    if type(config.Subtitle) == "string" and config.Subtitle ~= "" then
        title.Position = UDim2.fromOffset(14, 1)
        title.Size = UDim2.new(1, -titleRight, 0, 27)
        title.TextSize = 17
        title.TextYAlignment = Enum.TextYAlignment.Bottom
        w.subtitleLabel = label(header, "Subtitle", config.Subtitle, 0, 11, muted)
        w.subtitleLabel.Position = UDim2.fromOffset(14, 27)
        w.subtitleLabel.Size = UDim2.new(1, -titleRight, 0, 17)
        w.subtitleLabel.AutomaticSize = Enum.AutomaticSize.None
        w.subtitleLabel.TextWrapped=false; w.subtitleLabel.TextTruncate=Enum.TextTruncate.AtEnd
        w.subtitleLabel.TextYAlignment = Enum.TextYAlignment.Top
    end
    title.Size = UDim2.new(1, -titleRight, 0, w.subtitleLabel and 27 or 48)
    if not w.subtitleLabel then title.Position = UDim2.fromOffset(14, 0) end
    title.Position = UDim2.fromOffset(w.titleLeft, w.subtitleLabel and 1 or 0)
    title.Size = UDim2.new(1, -titleRight - w.titleLeft, 0, w.subtitleLabel and 27 or 48)
    if w.subtitleLabel then
        w.subtitleLabel.Position = UDim2.fromOffset(w.titleLeft, 27)
        w.subtitleLabel.Size = UDim2.new(1, -titleRight - w.titleLeft, 0, 17)
    end
    if config.Draggable ~= false then
        title.Active = true
        title.InputBegan:Connect(function(input) manipulateWindow(w, input, false) end)
        brand.Active=true; brand.InputBegan:Connect(function(input) manipulateWindow(w,input,false) end)
    end
    if config.Searchable ~= false then
        w.findButton=fixedButton(header,"SearchControls","",function() w:OpenSearch() end)
        w.searchIcon=assetIcon(w.findButton,"search",16,"Muted")
        w.searchCaption=label(w.findButton,"SearchCaption","Search controls...",0,12,muted)
        w.searchCaption.AutomaticSize=Enum.AutomaticSize.None; w.searchCaption.TextWrapped=false; w.searchCaption.TextTruncate=Enum.TextTruncate.AtEnd
        w.searchCaption.Position=UDim2.fromOffset(32,0)
        w.searchKey=frame(w.findButton,"Shortcut",UDim2.fromOffset(42,18),rail)
        w.searchKey.Position=UDim2.new(1,-48,.5,-9)
        new("UICorner",w.searchKey,{CornerRadius=UDim.new(0,4)})
        local hint=label(w.searchKey,"Key","Ctrl K",0,10,muted); hint.Size=full; hint.AutomaticSize=Enum.AutomaticSize.None; hint.TextXAlignment=Enum.TextXAlignment.Center
    end
    w.minus = fixedButton(header,"Minimize","",function() w:Minimize() end)
    w.menuButton = fixedButton(header,"WindowActions","⋯",function() w:OpenWindowMenu() end); w.menuButton.TextSize=17
    w.maxButton = fixedButton(header,"Maximize","",function() if w.maximized then w:Unmaximize() else w:Maximize() end end)
    w.closeButton = fixedButton(header,"Close","",function() w:Close() end)
    for _,spec in ipairs({{w.minus,"minus"},{w.maxButton,"maximize"},{w.closeButton,"close"}}) do
        local img=assetIcon(spec[1],spec[2],16,"Text"); img.AnchorPoint=Vector2.new(.5,.5); img.Position=UDim2.fromScale(.5,.5)
        if spec[1]==w.maxButton then w.maxIcon=img end
    end
    for _, action in ipairs(config.HeaderActions or {}) do w:AddHeaderAction(action) end
    local footerHeight=0
    local gripParent=header
    if config.Footer ~= false and config.Footer ~= "" then
        footerHeight=20
        gripParent=frame(w.workspace,"Footer",UDim2.new(1,-16,0,20),rail)
        gripParent.Position=UDim2.new(0,8,1,-28)
        new("UICorner",gripParent,{CornerRadius=UDim.new(0,6)})
        local dot=frame(gripParent,"StatusDot",UDim2.fromOffset(6,6),accent); dot.Position=UDim2.fromOffset(9,7); new("UICorner",dot,{CornerRadius=UDim.new(1,0)})
        local note=label(gripParent,"FooterText",tostring(config.Footer or "Krynox UI"),0,10,muted)
        note.AutomaticSize=Enum.AutomaticSize.None; note.TextWrapped=false; note.TextTruncate=Enum.TextTruncate.AtEnd
        note.Position=UDim2.fromOffset(22,0); note.Size=UDim2.fromOffset(125,20); w.footerNote=note
        w.statusLabel=label(gripParent,"Status","Ready",0,11,muted); w.statusLabel.AutomaticSize=Enum.AutomaticSize.None; w.statusLabel.TextWrapped=false; w.statusLabel.TextTruncate=Enum.TextTruncate.AtEnd
        w.footerShortcut=label(gripParent,"Shortcut",(w.minKey and w.minKey.Name or "Unbound").." / Toggle",0,10,muted); w.footerShortcut.AutomaticSize=Enum.AutomaticSize.None; w.footerShortcut.TextWrapped=false; w.footerShortcut.TextXAlignment=Enum.TextXAlignment.Right
        w.footerShortcut.Position=UDim2.new(1,-148,0,0); w.footerShortcut.Size=UDim2.fromOffset(120,20)
    end
    if config.Resizable ~= false then
        w.grip = fixedButton(gripParent, "Resize", "◢", nil)
        local gripOutline=w.grip:FindFirstChild("ControlOutline"); if gripOutline then gripOutline:Destroy() end
        w.grip.Size = UDim2.fromOffset(44, 44)
        w.grip.TextXAlignment = Enum.TextXAlignment.Center
        w.grip.BackgroundTransparency = 1
        if footerHeight == 0 then
            w.grip.Parent = w.panel
            w.grip.Size, w.grip.AnchorPoint = UDim2.fromOffset(28, 28), Vector2.new(1, 1)
            w.grip.Position, w.grip.ZIndex = UDim2.fromScale(1, 1), 3
            w.grip.AutomaticSize = Enum.AutomaticSize.None
        else
            w.grip.Position = UDim2.new(1, -24, 0, 0)
            w.grip.Size = UDim2.fromOffset(24, 20)
            w.grip.AutomaticSize = Enum.AutomaticSize.None
        end
        w.grip.InputBegan:Connect(function(input) manipulateWindow(w, input, true) end)
    end
    local body = frame(w.workspace, "Body", UDim2.new(1, -16, 1, -80 - footerHeight))
    body.Position = UDim2.fromOffset(8, 64)
    body.ClipsDescendants=true
    w.nav = scroll(body, "Tabs")
    w.nav.BackgroundColor3, w.nav.BackgroundTransparency = rail, 0
    new("UICorner",w.nav,{CornerRadius=UDim.new(0,10)})
    pad(w.nav, 8, 7)
    w.navList = list(w.nav, 4)
    w.navCaption = label(w.nav, "NavCaption", "WORKSPACE", -100, 10, muted)
    w.navCaption.Font = Enum.Font.GothamBold
    w.navCaption.Size = UDim2.new(1, 0, 0, 24)
    w.navCaption.AutomaticSize = Enum.AutomaticSize.None
    w.navTools={}
    if config.QuickTools ~= false then
        local tools=label(w.nav,"ToolsCaption","TOOLS",100001,10,muted)
        tools.Size=UDim2.new(1,0,0,24); tools.AutomaticSize=Enum.AutomaticSize.None; tools.Font=Enum.Font.GothamBold
        table.insert(w.navTools,tools)
        local function quick(title, key, callback, order)
            local item=fixedButton(w.nav,"QuickTool","",callback)
            item.Size=UDim2.new(1,-3,0,30); item.LayoutOrder=order
            local glyph=assetIcon(item,key,15,"Muted"); glyph.Position=UDim2.fromOffset(10,7)
            local caption=label(item,"Caption",title,0,11,ink)
            caption.Position=UDim2.fromOffset(32,0); caption.Size=UDim2.new(1,-38,1,0); caption.AutomaticSize=Enum.AutomaticSize.None
            caption.TextWrapped=false; caption.TextTruncate=Enum.TextTruncate.AtEnd
            table.insert(w.navTools,item)
        end
        if w.findButton then quick("Find controls","search",function() w:OpenSearch() end,100002) end
        quick("Commands","command",function() w:OpenCommandPalette() end,100003)
    end
    w.pages = frame(body, "Pages", full)
    w.pages.ClipsDescendants=true
    w.emptyState = frame(w.pages, "EmptyWorkspace", UDim2.new(1, -28, 0, 126), rail)
    w.emptyState.Position = UDim2.fromOffset(14, 14)
    new("UICorner", w.emptyState, {CornerRadius = UDim.new(0, 8)})
    chromeStroke(w.emptyState, defaultPalette, "Border", 0.15)
    pad(w.emptyState, 16, 12)
    list(w.emptyState, 8)
    local emptyTitle = label(w.emptyState, "Title", "Workspace ready", 1, 19, ink)
    emptyTitle.Font = Enum.Font.GothamBold
    label(w.emptyState, "Help", "No visible tabs. Add a tab with Window:AddTab({Name = ...}). If a script stopped here, inspect its console error.", 2, 13, muted)
    -- Krynox RC5: floating launcher routed through the existing window input lifecycle.
    do
        local b = fixedButton(w.surface, "Restore", "K", nil)
        w.reopen = b
        chromeStroke(b, defaultPalette, "Accent", 0.2)
        local requested = config.RestoreButtonSize
        local buttonSize = type(requested) == "number" and requested == requested
            and math.floor(math.clamp(requested, 40, 80) + 0.5) or 54
        b.Size = UDim2.fromOffset(buttonSize, buttonSize)
        b.Position = UDim2.new(0, 8, 0.5, -buttonSize / 2)
        b.AnchorPoint = Vector2.new(0, 0)
        b.TextSize = 24
        b.Active, b.Selectable, b.Visible = true, true, false
        local corner = b:FindFirstChildOfClass("UICorner")
        if corner then corner.CornerRadius = UDim.new(0, 14) end
        local image = new("ImageLabel", b, {
            Name = "RestoreLogo", Image = "", BackgroundTransparency = 1,
            Position = UDim2.new(0.1, 0, 0.1, 0), Size = UDim2.fromScale(0.8, 0.8),
            ScaleType = Enum.ScaleType.Fit, Active = false, Selectable = false,
            ZIndex = b.ZIndex + 1, Visible = false,
        })
        local inputService = w.input
        local mouse = Enum.UserInputType.MouseButton1
        local touch = Enum.UserInputType.Touch
        local movement = Enum.UserInputType.MouseMovement
        local gesture, desiredPosition, position = nil, nil, nil
        local threshold = 7
        local draggable = config.RestoreDraggable ~= false

        local function live()
            return not w.dead and w.surface ~= nil and w.panel ~= nil and b.Parent ~= nil
        end
        local function paintLogo()
            if not live() then return end
            local loaded = image.Image ~= "" and image.IsLoaded == true
            image.Visible = loaded
            b.Text = loaded and "" or "K"
        end
        local function syncLogo()
            if not live() then return end
            local asset = w.brandImage and w.brandImage.Image or ""
            if image.Image ~= asset then
                image.Visible = false
                b.Text = "K"
                image.Image = asset
            end
            paintLogo()
        end
        own(w, image:GetPropertyChangedSignal("IsLoaded"), paintLogo)
        if w.brandImage then
            own(w, w.brandImage:GetPropertyChangedSignal("Image"), syncLogo)
        end
        syncLogo()

        local function pointer(input)
            if input.UserInputType == mouse or input.UserInputType == movement then
                return inputService:GetMouseLocation()
            end
            return Vector2.new(input.Position.X, input.Position.Y)
        end
        local function place(target, remember)
            if not live() then return end
            local view = w.surface.AbsoluteSize
            if view.X < 1 or view.Y < 1 then return end
            local edge = math.max(1, math.min(buttonSize, view.X, view.Y))
            local mx = math.min(8, math.max(0, (view.X - edge) / 2))
            local my = math.min(8, math.max(0, (view.Y - edge) / 2))
            b.Size = UDim2.fromOffset(edge, edge)
            local p = target or desiredPosition or Vector2.new(mx, (view.Y - edge) / 2)
            position = Vector2.new(
                math.clamp(p.X, mx, view.X - edge - mx),
                math.clamp(p.Y, my, view.Y - edge - my)
            )
            if remember then desiredPosition = position end
            b.Position = UDim2.fromOffset(position.X, position.Y)
        end
        local function cancel()
            gesture = nil
        end
        local function restore()
            if live() and b.Visible and not w.panel.Visible then
                cancel()
                w:Restore()
            end
        end
        local function update(p)
            if not gesture then return end
            local delta = p - gesture.origin
            if delta.Magnitude >= threshold then gesture.moved = true end
            if gesture.moved and draggable then
                place(gesture.start + delta, true)
            end
        end
        local function contains(p)
            -- Input deltas are independent of GUI inset. Test release in the same
            -- coordinate system as the start by comparing against the original hit.
            local current = b.AbsolutePosition - w.surface.AbsolutePosition
            local localRelease = gesture.hit + (p - gesture.origin) + gesture.start - current
            local size = b.AbsoluteSize
            return localRelease.X >= 0 and localRelease.Y >= 0
                and localRelease.X <= size.X and localRelease.Y <= size.Y
        end
        own(w, b.InputBegan, function(input)
            if not live() or not b.Visible or gesture or w.panel.Visible then return end
            if input.UserInputType ~= mouse and input.UserInputType ~= touch then return end
            -- The existing GUI owner focuses buttons on InputBegan.
            local p = pointer(input)
            local start = b.AbsolutePosition - w.surface.AbsolutePosition
            -- Use InputObject.Position for GUI-local hit testing, GetMouseLocation
            -- for the mouse delta. Their constant offset does not affect movement.
            local hit = Vector2.new(input.Position.X, input.Position.Y) - b.AbsolutePosition
            -- Roblox inset conventions can differ; a GUI InputBegan already
            -- confirms a valid hit, so bound the initial coordinates.
            local size = b.AbsoluteSize
            hit = Vector2.new(math.clamp(hit.X, 0, size.X), math.clamp(hit.Y, 0, size.Y))
            gesture = {input = input, kind = input.UserInputType, origin = p,
                start = start, hit = hit, moved = false}
        end)
        local function changed(input)
            if not gesture then return false end
            if not live() or not b.Visible or w.panel.Visible then cancel(); return false end
            if (gesture.kind == mouse and input.UserInputType == movement)
                or (gesture.kind == touch and input == gesture.input) then
                if input.UserInputState == Enum.UserInputState.Cancel then cancel(); return true end
                update(pointer(input))
                return true
            end
            return false
        end
        local function ended(input)
            if not gesture then return false end
            if not ((gesture.kind == mouse and input.UserInputType == mouse)
                or (gesture.kind == touch and input == gesture.input)) then return false end
            if not live() or not b.Visible or w.panel.Visible or input.UserInputState == Enum.UserInputState.Cancel then
                cancel(); return true
            end
            local p = pointer(input)
            update(p)
            local clicked = not gesture.moved and contains(p)
            cancel()
            if clicked then restore() end
            return true
        end
        w.restoreInput = {changed = changed, ended = ended, cancel = cancel}
        own(w, b:GetPropertyChangedSignal("Visible"), function()
            cancel()
            if b.Visible then place() end
        end)
        own(w, w.surface:GetPropertyChangedSignal("AbsoluteSize"), function()
            cancel()
            place()
        end)
        own(w, w.surface:GetPropertyChangedSignal("AbsolutePosition"), cancel)
        -- Keep the original keyboard dispatch without a second pointer callback.
        buttonActions[b] = restore
        own(w, b.Activated, function(input)
            if input and input.UserInputType ~= mouse and input.UserInputType ~= touch then restore() end
        end)
        own(w, b.Destroying, function()
            cancel()
            buttonActions[b] = nil
            w.restoreInput = nil
        end)
        place()
    end
    layout(w)
    own(w, w.surface:GetPropertyChangedSignal("AbsoluteSize"), function() layout(w) end)
    own(w, parent.ChildRemoved, function(child) if child == w.screen then dispose(w, true) end end)
    own(w, w.screen.Destroying, function() dispose(w, true) end)
    installInput(w)
    table.insert(windows, w)
    if registry and config.Id then registry[config.Id] = w end
    w.screen.DisplayOrder = #windows
    if config.Blur then w:SetBlur(config.Blur) end
    w.theme = defaultPalette
    if config.Theme ~= nil then w:SetTheme(config.Theme) end
    animateScale(w.panel, 0.985)
    if config.UseBrandLogo ~= false and not w.logoAsset and type(task.spawn)=="function" then
        local generation=w.logoGeneration or 0
        task.spawn(function()
            local asset=KrynoxUI:ResolveBrandLogo()
            if asset and not w.dead and (w.logoGeneration or 0)==generation then w:SetLogo(asset) end
        end)
    end
    return w
end
