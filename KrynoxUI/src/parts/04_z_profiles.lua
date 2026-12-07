local function encodeConfigValue(value)
    local valueType = typeof(value)
    if valueType == "Color3" then
        return {__krynoxType = "Color3", hex = value:ToHex()}
    elseif valueType == "EnumItem" then
        return {__krynoxType = "EnumItem", enum = tostring(value.EnumType), name = value.Name}
    elseif type(value) == "table" then
        local output = {}
        for key, item in pairs(value) do output[key] = encodeConfigValue(item) end
        return output
    end
    local luaType = type(value)
    if luaType == "string" or luaType == "number" or luaType == "boolean" then return value end
    return nil
end

local function decodeConfigValue(value)
    if type(value) ~= "table" then return value end
    if value.__krynoxType == "Color3" and type(value.hex) == "string" then
        local ok, color = pcall(Color3.fromHex, value.hex)
        return ok and color or nil
    elseif value.__krynoxType == "EnumItem" and (value.enum == "Enum.UserInputType" or value.enum == "UserInputType") then
        return mouseKeys[value.name]
    elseif value.__krynoxType == "EnumItem" and (value.enum == "Enum.KeyCode" or value.enum == "KeyCode") and type(value.name) == "string" then
        local ok, key = pcall(function() return Enum.KeyCode[value.name] end)
        return ok and key or nil
    end
    local output = {}
    for key, item in pairs(value) do output[key] = decodeConfigValue(item) end
    return output
end

function Window:GetFlags()
    local result = {}
    for flag in pairs(self.flags) do result[#result + 1] = flag end
    table.sort(result)
    return result
end

function Window:ExportConfig()
    assert(not self.dead, "Window is destroyed")
    local values, transparencies = {}, {}
    for flag, control in pairs(self.flags) do
        if control.GetValue then
            local ok, value = pcall(control.GetValue, control)
            if ok then values[flag] = value == nil and {__krynoxType = "Unset"} or encodeConfigValue(value) end
        end
        if control.GetTransparency then
            local ok, alpha = pcall(control.GetTransparency, control)
            if ok then transparencies[flag] = alpha end
        end
    end
    local payload = {schema = 1, library = "KrynoxUI", values = values, transparencies = transparencies}
    local tokens = self:GetTheme().Tokens
    payload.appearance = {scope = self.themeScope or "Global", name = self.themeName,
        tokens = encodeConfigValue(tokens), transparency = self:GetTransparency()}
    return game:GetService("HttpService"):JSONEncode(payload)
end

function Window:ImportConfig(data)
    assert(not self.dead, "Window is destroyed")
    local payload = data
    if type(data) == "string" then
        local ok, decoded = pcall(function() return game:GetService("HttpService"):JSONDecode(data) end)
        if not ok then return false, {error = "Invalid JSON: " .. tostring(decoded)} end
        payload = decoded
    end
    if type(payload) ~= "table" or type(payload.values) ~= "table" then
        return false, {error = "Invalid Krynox configuration structure"}
    end
    local seen = {}
    local function validTree(node, depth)
        if type(node) ~= "table" then return true end
        if depth > 16 or seen[node] then return false end
        seen[node] = true
        for _, child in pairs(node) do if not validTree(child, depth + 1) then return false end end
        seen[node] = nil
        return true
    end
    if not validTree(payload, 0) then return false, {error = "Cyclic or deeply nested configuration"} end
    if payload.schema ~= 1 then return false, {error = "Unsupported configuration schema"} end
    local report = {applied = {}, skipped = {}, errors = {}}
    local writes, keyChanges = {}, {}
    local bindByControl = {}
    for _, bind in ipairs(self.binds) do bindByControl[bind.handle] = bind end
    local function stage(flag, method, value, label)
        local control = self.flags[flag]
        if not control or not control[method] then table.insert(report.skipped, flag); return end
        local validate = method == "SetValue" and control.ValidateValue or nil
        if validate then
            local ok, message = pcall(validate, control, value)
            if not ok then table.insert(report.errors, {flag = flag, message = tostring(message)}); return end
        end
        local bind = method == "SetValue" and bindByControl[control]
        local change = {flag = flag, control = control, method = method, value = value, label = label or flag, bind = bind}
        if bind then
            change.value = bindingKey(value)
            change.previous, change.wasHeld = bind.value, bind.active and bind.mode == "Hold"
            keyChanges[bind] = change
        end
        table.insert(writes, change)
    end
    if payload.transparencies ~= nil and type(payload.transparencies) ~= "table" then
        return false, {error = "Invalid transparency map"}
    end
    local appearance = payload.appearance
    local palette
    if appearance ~= nil then
        if type(appearance) ~= "table" or (appearance.scope ~= "Window" and appearance.scope ~= "Global")
            or not finite(appearance.transparency) or appearance.transparency < 0 or appearance.transparency > 1 then
            return false, {error = "Invalid appearance"}
        end
        local ok, result = pcall(function() return validPalette(decodeConfigValue(appearance.tokens)) end)
        if not ok then return false, {error = "Invalid theme tokens"} end
        palette = result
    end
    for flag, rawValue in pairs(payload.values) do
        if type(flag) ~= "string" then return false, {error = "Invalid flag name"} end
        local value = decodeConfigValue(rawValue)
        if type(rawValue) == "table" and rawValue.__krynoxType then
            if rawValue.__krynoxType == "Unset" then value = nil
            elseif value == nil or (rawValue.__krynoxType ~= "EnumItem" and rawValue.__krynoxType ~= "Color3") then
                return false, {error = "Invalid tagged value for " .. tostring(flag)}
            end
        end
        stage(flag, "SetValue", value)
    end
    for flag, alpha in pairs(payload.transparencies or {}) do
        if type(flag) ~= "string" then return false, {error = "Invalid transparency flag"} end
        if not finite(alpha) or alpha < 0 or alpha > 1 then return false, {error = "Invalid alpha for " .. tostring(flag)} end
        stage(flag, "SetTransparency", alpha, flag .. ":Transparency")
    end
    if #report.errors > 0 then return false, report end
    if self.conflictPolicy == "Reject" then
        local used = {[Enum.KeyCode.Escape] = true}
        if self.minKey then used[self.minKey] = true end
        for _, overlay in ipairs(self.keybindLists) do if overlay.key then used[overlay.key] = true end end
        for _, bind in ipairs(self.binds) do
            local change, key = keyChanges[bind], bind.value
            if change then key = change.value end
            if key and used[key] then return false, {error = "Key conflict: " .. key.Name} end
            if key then used[key] = true end
        end
    end
    -- Commit the complete binding map before any callbacks can inspect a swapped pair.
    for bind, change in pairs(keyChanges) do
        if bind.value ~= change.value then
            bind.value = change.value
            bind.pressToken = (bind.pressToken or 0) + 1
            bind.toggled = bind.mode == "Toggle" and bind.owner ~= nil and bind.owner.value == true
            bind.active = bind.toggled or bind.mode == "Always"
            if bind.paint then bind.paint() end
        end
    end
    table.sort(writes, function(a, b) return a.label < b.label end)
    for _, write in ipairs(writes) do
        local ok, result, detail = true, true, nil
        if write.bind then
            local bind = write.bind
            if self.dead or bind.destroyed then
                ok, result = false, "Control destroyed during import"
            elseif write.previous ~= write.value then
                if write.wasHeld then
                    invoke(bind.onReleased, write.previous, false)
                    invoke(bind.activationCallback, false, write.previous)
                end
                notifyChanged(bind)
            end
        else
            ok, result, detail = pcall(write.control[write.method], write.control, write.value)
        end
        if not ok or (result == false and detail) then
            table.insert(report.errors, {flag = write.flag, message = tostring(detail or result)})
            break
        end
        table.insert(report.applied, write.label)
    end
    if next(keyChanges) then refreshKeybindLists(self) end
    if appearance and not self.dead and #report.errors == 0 then
        if appearance.scope == "Global" then self:UseGlobalTheme()
        else self:SetTheme(palette); self.themeName = appearance.name end
        self:SetTransparency(appearance.transparency)
    end
    return #report.errors == 0, report
end

function KrynoxUI:CreateConfigManager(window, adapter)
    assert(getmetatable(window) == Window and not window.dead, "Expected a live Krynox window")
    adapter = adapter or KrynoxUI.CreateMemoryAdapter()
    assert(type(adapter) == "table", "Invalid config adapter")
    assert(type(adapter.Write) == "function" and type(adapter.Read) == "function", "Adapter requires Write and Read")
    local manager = {window = window, adapter = adapter}
    local function safeName(name)
        assert(type(name) == "string", "Config name must be a string")
        name = name:match("^%s*(.-)%s*$")
        assert(name ~= "" and #name <= 48 and name:match("^[%w _%-]+$"), "Config name contains unsupported characters")
        assert(name ~= "__krynox_auto", "Reserved profile name")
        return name
    end
    function manager:Save(name)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        local exportOk, payload = pcall(self.window.ExportConfig, self.window)
        if not exportOk then return false, tostring(payload) end
        local writeOk, writeResult, writeError = pcall(self.adapter.Write, normalized, payload)
        if not writeOk then return false, tostring(writeResult) end
        if writeResult == false then return false, tostring(writeError or "Adapter Write returned false") end
        return true
    end
    function manager:Load(name)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        local readOk, data = pcall(self.adapter.Read, normalized)
        if not readOk then return false, tostring(data) end
        if type(data) ~= "string" then return false, "Adapter Read must return a string" end
        return self.window:ImportConfig(data)
    end
    function manager:List()
        if self.window.dead then return false, "Window destroyed" end
        if type(self.adapter.List) ~= "function" then return false, "Adapter List is not implemented" end
        local ok, result = pcall(self.adapter.List)
        if not ok then return false, tostring(result) end
        if type(result) ~= "table" then return false, "Adapter List must return an array" end
        local names = {}
        for _, name in ipairs(result) do if name ~= "__krynox_auto" then table.insert(names, name) end end
        table.sort(names)
        return true, names
    end
    function manager:Exists(name)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        if type(self.adapter.Exists) ~= "function" then
            local listed, values = self:List()
            if not listed then return false, values end
            return table.find(values, normalized) ~= nil
        end
        local ok, result = pcall(self.adapter.Exists, normalized)
        if not ok then return false, tostring(result) end
        if result == nil then
            local listed, values = self:List()
            if not listed then return false, values end
            return table.find(values, normalized) ~= nil
        end
        return result == true
    end
    function manager:Delete(name)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        if type(self.adapter.Delete) ~= "function" then return false, "Adapter Delete is not implemented" end
        local ok, result, detail = pcall(self.adapter.Delete, normalized)
        if not ok then return false, tostring(result) end
        if result == false then return false, tostring(detail or "Adapter Delete returned false") end
        local readOk, selected = pcall(adapter.Read, "__krynox_auto")
        if readOk and selected == normalized then
            local cleared, message = self:SetAutoload(nil)
            if not cleared then return false, "Profile deleted; autoload update failed: " .. tostring(message) end
        end
        return true
    end
    function manager:Rename(oldName, newName)
        if self.window.dead then return false, "Window destroyed" end
        local valid, old, new = pcall(function() return safeName(oldName), safeName(newName) end)
        if not valid then return false, tostring(old) end
        if type(adapter.Rename) ~= "function" then return false, "Adapter does not support atomic rename" end
        local ok, result, detail = pcall(adapter.Rename, old, new)
        if not ok or result == false then return false, tostring(detail or result) end
        local loaded, current = pcall(adapter.Read, "__krynox_auto")
        if loaded and current == old then
            local updated, message = self:SetAutoload(new)
            if not updated then return false, "Profile renamed; autoload update failed: " .. tostring(message) end
        end
        return true
    end
    function manager:SetAutoload(name)
        if self.window.dead then return false, "Window destroyed" end
        if name ~= nil then
            local valid, normalized = pcall(safeName, name)
            if not valid then return false, tostring(normalized) end
            local exists, reason = self:Exists(normalized)
            if not exists then return false, reason or "Profile does not exist" end
            name = normalized
        end
        local ok, result, detail = pcall(adapter.Write, "__krynox_auto", name or "")
        return ok and result ~= false, detail or (not ok and tostring(result) or nil)
    end
    function manager:Autoload()
        if self.window.dead then return false, "Window destroyed" end
        local ok, name = pcall(adapter.Read, "__krynox_auto")
        if not ok or type(name) ~= "string" or name == "" then return false, "Autoload is unset or unavailable" end
        return self:Load(name)
    end
    function manager:Export(name)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        local ok, raw = pcall(self.adapter.Read, normalized)
        if not ok then return false, tostring(raw) end
        if type(raw) ~= "string" then return false, "Adapter Read must return a string" end
        return true, raw
    end
    function manager:Import(name, raw, overwrite)
        if self.window.dead then return false, "Window destroyed" end
        local valid, normalized = pcall(safeName, name)
        if not valid then return false, tostring(normalized) end
        if type(raw) ~= "string" or raw == "" then return false, "Import payload must be a nonempty JSON string" end
        local decodeOk, payload = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
        if not decodeOk or type(payload) ~= "table" or payload.schema ~= 1 or type(payload.values) ~= "table" then
            return false, "Invalid Krynox configuration payload"
        end
        if payload.library ~= nil and payload.library ~= "KrynoxUI" then return false, "Configuration belongs to another library" end
        if payload.transparencies ~= nil and type(payload.transparencies) ~= "table" then return false, "Invalid transparency map" end
        if payload.appearance ~= nil then
            local appearance = payload.appearance
            if type(appearance) ~= "table" or (appearance.scope ~= "Window" and appearance.scope ~= "Global")
                or not finite(appearance.transparency) or appearance.transparency < 0 or appearance.transparency > 1 then
                return false, "Invalid appearance settings"
            end
            local ok = pcall(validPalette, decodeConfigValue(appearance.tokens))
            if not ok then return false, "Invalid appearance theme tokens" end
        end
        for flag, rawValue in pairs(payload.values) do
            if type(flag) ~= "string" then return false, "Invalid config flag name" end
            local value = decodeConfigValue(rawValue)
            if type(rawValue) == "table" and rawValue.__krynoxType then
                if rawValue.__krynoxType == "Unset" then value = nil
                elseif value == nil or (rawValue.__krynoxType ~= "EnumItem" and rawValue.__krynoxType ~= "Color3") then
                    return false, "Invalid tagged value for " .. flag
                end
            elseif type(rawValue) == "number" and not finite(rawValue) then
                return false, "Non-finite value for " .. flag
            end
            local control = self.window.flags[flag]
            if control and control.ValidateValue and value ~= nil then
                local validValue = pcall(control.ValidateValue, control, value)
                if not validValue then return false, "Invalid value for " .. flag end
            end
        end
        for flag, alpha in pairs(payload.transparencies or {}) do
            if type(flag) ~= "string" or not finite(alpha) or alpha < 0 or alpha > 1 then
                return false, "Invalid transparency value"
            end
        end
        local exists, existsError = self:Exists(normalized)
        if existsError then return false, existsError end
        if exists and overwrite ~= true then return false, "Profile already exists; enable overwrite to replace it" end
        local writeOk, result, detail = pcall(self.adapter.Write, normalized, raw)
        if not writeOk then return false, tostring(result) end
        if result == false then return false, tostring(detail or "Adapter Write returned false") end
        return true
    end
    function manager:Duplicate(sourceName, targetName, overwrite)
        local ok, raw = self:Export(sourceName)
        if not ok then return false, raw end
        return self:Import(targetName, raw, overwrite)
    end
    function manager:GetAutoload()
        if self.window.dead then return false, "Window destroyed" end
        local ok, name = pcall(self.adapter.Read, "__krynox_auto")
        if not ok then return false, tostring(name) end
        if type(name) ~= "string" or name == "" then return true, nil end
        return true, name
    end
    function manager:SaveDefault() return self:Save("default") end
    function manager:LoadDefault() return self:Load("default") end
    return manager
end

function Window:CreateWatermark(config)
    assert(not self.dead, "Window is destroyed")
    config = config or {}
    assert(type(config) == "table", "Watermark config must be a table")
    if self.watermark then self.watermark:Destroy() end
    local box = frame(self.surface, "KrynoxWatermark", UDim2.fromOffset(220, 30), rail)
    box.AnchorPoint = Vector2.new(1, 0)
    box.Position = UDim2.new(1, -12, 0, 12)
    local text = label(box, "WatermarkText", tostring(config.Text or "KrynoxUI"), 1, 12, ink)
    text.AutomaticSize = Enum.AutomaticSize.None
    text.Position = UDim2.fromOffset(10, 0)
    text.Size = UDim2.new(1, -20, 1, 0)
    local watermark = {frame = box, label = text, destroyed = false}
    box.Visible = config.Visible ~= false
    function watermark:SetVisible(visible) if not self.destroyed then box.Visible = visible == true end end
    function watermark:IsVisible() return not self.destroyed and box.Visible end
    function watermark:SetText(value)
        if self.destroyed then return end
        self.label.Text = tostring(value)
    end
    function watermark:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        if self.connection then self.connection:Disconnect(); self.connection = nil end
        if self.frame then self.frame:Destroy() end
        self.frame, self.label = nil, nil
        if self.window then self.window.watermark = nil end
    end
    watermark.window = self
    if config.ShowFPS == true then
        local runService = game:GetService("RunService")
        local elapsed, frames, fps = 0, 0, 0
        local connection = runService.RenderStepped:Connect(function(dt)
            if self.dead or watermark.destroyed then return end
            elapsed, frames = elapsed + dt, frames + 1
            if elapsed >= 0.5 then
                fps = math.floor(frames / elapsed + 0.5)
                text.Text = tostring(config.Text or "KrynoxUI") .. "  |  " .. fps .. " FPS"
                elapsed, frames = 0, 0
            end
        end)
        watermark.connection = connection
    end
    self.watermark = watermark
    return watermark
end
