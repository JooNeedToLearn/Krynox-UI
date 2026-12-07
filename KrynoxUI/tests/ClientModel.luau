-- Deterministic client model for Luau logic. Native Roblox datatypes are supplied by Lune.
-- Geometry is only a viewport fixture. This runner does not draw pixels or dispatch OS input.
local rb = require("@lune/roblox")
local serde = require("@lune/serde")
local compiler = require("@lune/luau")
local fs = require("@lune/fs")
local function create()
    local liveConnections, actions, warnings, timers = 0, {}, {}, {}
    local now, guid, focused = 0, 0, nil
    local function signal()
        local links = {}
        local s = {}
        function s:Connect(fn)
            local link = {Connected = true, fn = fn}
            function link:Disconnect()
                if not self.Connected then return end
                self.Connected = false
                self.fn = nil
                liveConnections -= 1
                table.remove(links, table.find(links, self))
            end
            table.insert(links, link)
            liveConnections += 1
            return link
        end
        function s:Fire(...)
            for _, link in ipairs(table.clone(links)) do if link.Connected then link.fn(...) end end
        end
        function s:clear()
            for _, link in ipairs(table.clone(links)) do link:Disconnect() end
        end
        return s
    end
    local taskModel = {}
    function taskModel.delay(time, fn)
        local timer = {due = now + time, fn = fn}
        timers[timer] = true
        return timer
    end
    function taskModel.defer(fn) return taskModel.delay(0, fn) end
    function taskModel.cancel(timer) timers[timer] = nil end

    local methods, mt = {}, {}
    local events = {}
    for _, k in ipairs({"ChildRemoved","Activated","Destroying","DescendantAdded","MouseEnter","MouseLeave","InputBegan",
        "InputEnded","InputChanged","Focused","FocusLost","ReturnPressedFromOnScreenKeyboard",
        "MouseButton1Click","MouseButton1Down","MouseButton1Up","MouseMoved","AncestryChanged","Changed"}) do events[k] = true end
    function mt:__index(k)
        if methods[k] then return methods[k] end
        if events[k] then
            self.signals[k] = self.signals[k] or signal()
            return self.signals[k]
        end
        if self.props[k] ~= nil then return self.props[k] end
        if k == "Parent" then return nil end
        if k == "AbsolutePosition" or k == "AbsoluteSize" or k == "AbsoluteCanvasSize" then
            return k == "AbsolutePosition" and rb.Vector2.zero or rb.Vector2.new(900, 620)
        end
        if k == "TextBounds" or k == "AbsoluteContentSize" then return rb.Vector2.zero end
        local child = self:FindFirstChild(k)
        if child then return child end
        local ok, value = pcall(function() return self.native[k] end)
        if ok then return value end
        error(self.ClassName .. "." .. k .. " is unavailable in the client model")
    end
    function mt:__newindex(k, v)
        local old = self.props[k]
        if old == v then return end
        if k == "Parent" then
            if old then table.remove(old.children, table.find(old.children, self)) end
            self.props.Parent = v
            if old and old.signals.ChildRemoved then old.signals.ChildRemoved:Fire(self) end
            if v then
                table.insert(v.children, self)
                local owner = v
                while owner do
                    if owner.signals.DescendantAdded then owner.signals.DescendantAdded:Fire(self) end
                    owner = owner.Parent
                end
            end
        else
            -- Reflection checks the class, property name and value datatype.
            self.native[k] = type(v) == "table" and rawget(v, "native") or v
            self.props[k] = v
        end
        if self.signals["p:" .. k] then self.signals["p:" .. k]:Fire() end
    end
    local function instance(class)
        return setmetatable({native = rb.Instance.new(class), props = {ClassName = class, Name = class},
            signals = {}, attrs = {}, children = {}, dead = false}, mt)
    end
    function methods:IsA(class) return self.native:IsA(class) end
    function methods:GetChildren() return table.clone(self.children) end
    function methods:GetDescendants()
        local list = {}
        local function visit(node)
            for _, c in ipairs(node.children) do table.insert(list, c); visit(c) end
        end
        visit(self)
        return list
    end
    function methods:FindFirstChild(name)
        for _, child in ipairs(self.children) do if child.Name == name then return child end end
    end
    methods.WaitForChild = methods.FindFirstChild
    function methods:FindFirstChildOfClass(class)
        for _, child in ipairs(self.children) do if child:IsA(class) then return child end end
    end
    function methods:IsDescendantOf(root)
        local node = self.Parent
        while node do if node == root then return true end; node = node.Parent end
        return false
    end
    function methods:GetAttributeChangedSignal(name) return self:GetPropertyChangedSignal("attr:" .. name) end
    function methods:SetAttribute(name, value)
        if self.attrs[name] == value then return end
        self.attrs[name] = value
        local changed = self.signals["p:attr:" .. name]
        if changed then changed:Fire() end
    end
    function methods:GetAttribute(name) return self.attrs[name] end
    function methods:GetPropertyChangedSignal(name)
        local k = "p:" .. name
        self.signals[k] = self.signals[k] or signal()
        return self.signals[k]
    end
    function methods:ReleaseFocus(submit) focused = nil; self.FocusLost:Fire(submit) end
    function methods:CaptureFocus() focused = self; self.Focused:Fire() end
    function methods:Destroy()
        if self.dead then return end
        self.dead = true
        if self.signals.Destroying then self.signals.Destroying:Fire() end
        for _, child in ipairs(table.clone(self.children)) do child:Destroy() end
        for _, event in pairs(self.signals) do event:clear() end
        self.Parent = nil
        self.native:Destroy()
    end
    local parent = instance("PlayerGui")
    local players = {PlayerAdded = signal(), PlayerRemoving = signal()}
    players.LocalPlayer = {Name = "Local", DisplayName = "Local", WaitForChild = function() return parent end}
    function players:GetPlayers() return {self.LocalPlayer} end
    local input = {InputBegan = signal(), InputEnded = signal(), InputChanged = signal(), WindowFocusReleased = signal(),
        IsKeyDown = function() return false end, GetFocusedTextBox = function() return focused end}
    local services = {
        Lighting = instance("Lighting"), ReplicatedStorage = {WaitForChild = function(_, name) return name end},
        Players = players, GuiService = {}, RunService = {Heartbeat = signal(), RenderStepped = signal()}, UserInputService = input,
        HttpService = {
            GenerateGUID = function() guid += 1; return tostring(guid) end,
            JSONEncode = function(_, t) return serde.encode("json", t) end,
            JSONDecode = function(_, t) return serde.decode("json", t) end,
        },
        ContextActionService = {
            BindActionAtPriority = function(_, name, fn) actions[name] = fn end,
            UnbindAction = function(_, name) actions[name] = nil end,
        },
        TweenService = {Create = function(_, object, info, target)
            local event, timer = signal(), nil
            local function stop() if timer then taskModel.cancel(timer); timer = nil end end
            return {Completed = event, Play = function()
                timer = taskModel.delay(info.Time, function()
                    timer = nil
                    for key, value in pairs(target) do object[key] = value end
                    event:Fire()
                end)
            end, Cancel = stop, Destroy = function() stop(); event:clear() end}
        end},
    }
    local env = table.clone(rb)
    env.TweenInfo = {new = function(t) return {Time = t} end}
    env.Instance = {new = instance}
    env.typeof = function(v) return type(v) == "table" and rawget(v, "native") and "Instance" or typeof(v) end
    env.game = {GetService = function(_, name) return assert(services[name], name) end}
    env.task = taskModel
    env.warn = function(message) table.insert(warnings, tostring(message)) end
    local model = {env = env, services = services, parent = parent, warnings = warnings, actions = actions}
    function model:load(path)
        return compiler.load(fs.readFile(path), {environment = env, debugName = path})()
    end
    function model:advance(dt)
        now += dt
        for timer in pairs(table.clone(timers)) do
            if timers[timer] and timer.due <= now then timers[timer] = nil; timer.fn() end
        end
    end
    function model:resourceCounts()
        local count = 0
        for _ in pairs(timers) do count += 1 end
        return liveConnections, count
    end
    function model:key(value, release, used)
        local isKeyboard = value.EnumType == rb.Enum.KeyCode
        local e = {KeyCode = isKeyboard and value or nil,
            UserInputType = isKeyboard and rb.Enum.UserInputType.Keyboard or value}
        if release then input.InputEnded:Fire(e) else input.InputBegan:Fire(e, used or false) end
    end
    return model
end
return create
