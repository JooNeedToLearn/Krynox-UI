local motion = {enabled = true, speed = 1, running = {}, listeners = {}}

function KrynoxUI:_StopTween(object, finish)
    local track = motion.running[object]
    if not track then return end
    motion.running[object] = nil
    track.completed:Disconnect()
    track.destroying:Disconnect()
    track.tween:Cancel()
    track.tween:Destroy()
    if finish then
        for property, value in pairs(track.target) do object[property] = value end
        if track.onComplete then track.onComplete() end
    end
end

function KrynoxUI:SetAnimations(enabled, speed)
    assert(type(enabled) == "boolean" and (speed == nil or finite(speed) and speed > 0), "Invalid animation settings")
    motion.enabled, motion.speed = enabled, speed or motion.speed
    for _, sync in pairs(motion.listeners) do sync() end
    if not enabled then
        for object in pairs(table.clone(motion.running)) do self:_StopTween(object, true) end
    end
end

function KrynoxUI:_Tween(object, duration, target, onComplete)
    self:_StopTween(object)
    if not motion.enabled then
        for property, value in pairs(target) do object[property] = value end
        if onComplete then onComplete() end
        return
    end
    local tween = game:GetService("TweenService"):Create(object,
        TweenInfo.new(duration / motion.speed, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), target)
    local track = {tween = tween, target = target, onComplete = onComplete}
    motion.running[object] = track
    track.destroying = object.Destroying:Connect(function() self:_StopTween(object) end)
    track.completed = tween.Completed:Connect(function()
        if motion.running[object] ~= track then return end
        motion.running[object] = nil
        track.completed:Disconnect()
        track.destroying:Disconnect()
        tween:Destroy()
        if onComplete then onComplete() end
    end)
    tween:Play()
end

animateScale = function(root, start)
    if not motion.enabled then return end
    local scale = root:FindFirstChild("KrynoxTransition") or new("UIScale", root, {Name = "KrynoxTransition"})
    scale.Scale = start
    KrynoxUI:_Tween(scale, 0.15, {Scale = 1})
end

local marks = {Info = "ⓘ", Success = "✓", Warning = "!", Error = "×", Custom = "•"}

function Window:SetNotificationPosition(position)
    assert(not self.dead and keybindPositions[position], "Unknown notification corner")
    self.notificationPosition = position
    local host = self.noticeHost
    if host then
        local corner = keybindPositions[position]
        host.AnchorPoint = corner.Anchor
        host.Position = UDim2.new(corner.X, corner.X == 0 and 10 or -10, corner.Y, corner.Y == 0 and 10 or -10)
    end
end

local function showNotice(w, item)
    if not w.noticeHost then
        local host = scroll(w.surface, "Notifications")
        host.AutomaticSize = Enum.AutomaticSize.Y
        host.Size = UDim2.new(0.84, 0, 0, 0)
        host.ZIndex, host.ScrollBarThickness = 120, 3
        host.ScrollingEnabled = true
        local limit = new("UISizeConstraint", host, {MaxSize = Vector2.new(390, math.max(1, w.surface.AbsoluteSize.Y - 20))})
        own(w, w.surface:GetPropertyChangedSignal("AbsoluteSize"), function()
            limit.MaxSize = Vector2.new(390, math.max(1, w.surface.AbsoluteSize.Y - 20))
        end)
        list(host, 6)
        w.noticeHost = host
        w:SetNotificationPosition(w.notificationPosition or "BottomRight")
    end
    local palette = w.theme or defaultPalette
    local card = stack(w.noticeHost, "Notice", item.order, 4)
    card.BackgroundColor3, card.BackgroundTransparency = palette.Rail, 0
    pad(card, 12, 8)
    new("UICorner", card, {CornerRadius = UDim.new(0, 8)})
    item.frame = card
    local bar = frame(card, "Heading", UDim2.new(1, 0, 0, 30))
    local title = label(bar, "Title", item.icon .. "   " .. item.title, 1, 14, palette.Text)
    title.Size, title.AutomaticSize, title.TextTruncate = UDim2.new(1, -38, 1, 0), Enum.AutomaticSize.None, Enum.TextTruncate.AtEnd
    local close = button(bar, "Dismiss", "×", 2, function() item:Dismiss() end)
    close.Position, close.Size, close.AutomaticSize = UDim2.new(1, -32, 0, 0), UDim2.fromOffset(32, 30), Enum.AutomaticSize.None
    if item.content ~= "" then label(card, "Message", item.content, 2, 13, palette.Muted) end
    for index, action in ipairs(item.actions) do
        button(card, "Action", action.Title, index + 2, function()
            if item:Dismiss() then invoke(action.Callback) end
        end)
    end
    if item.duration > 0 then
        local track = frame(card, "Lifetime", UDim2.new(1, 0, 0, 2), palette.Field)
        track.LayoutOrder = #item.actions + 3
        local fill = frame(track, "Remaining", full, palette.Accent)
        if motion.enabled then
            -- Expiration uses wall time, independently of decorative animation speed.
            KrynoxUI:_Tween(fill, item.duration * motion.speed, {Size = UDim2.fromScale(0, 1)})
        end
        item.timer = task.delay(item.duration, function() item.timer = nil; item:Dismiss() end)
    end
    animateScale(card, 0.97)
end

function Window:Notify(config)
    assert(not self.dead and type(config) == "table", "Expected a live window and notification")
    local kind = config.Type or "Info"
    assert(marks[kind], "Unknown notification type")
    local actions = config.Actions or config.Buttons or {}
    for _, action in ipairs(actions) do
        assert(type(action.Title) == "string" and type(action.Callback) == "function", "Invalid notification action")
    end
    if config.Mode == "Status" and self.statusLabel and #actions == 0 then
        local duration=config.Duration or 3
        assert(finite(duration) and duration>=0,"Duration must be zero or positive")
        self:SetStatus(tostring(config.Content or config.Description or config.Title or kind))
        local window,generation=self,self.statusGeneration
        local item={dismissed=false}
        function item:Dismiss()
            if self.dismissed then return false end
            self.dismissed=true
            if not window.dead and window.statusGeneration==generation then window:SetStatus("Ready") end
            return true
        end
        item.Destroy=item.Dismiss
        if duration>0 then
            self.statusTimer=task.delay(duration,function()
                if window.statusGeneration==generation then window.statusTimer=nil end
                item:Dismiss()
            end)
        end
        return item
    end
    if config.Position then self:SetNotificationPosition(config.Position) end
    self.noticeOrder = (self.noticeOrder or 0) + 1
    self.notices = self.notices or {}
    local queue = self.notices
    local item = {order = self.noticeOrder, title = tostring(config.Title or kind),
        content = tostring(config.Content or config.Description or ""), actions = table.clone(actions),
        icon = tostring(config.Icon or marks[kind]), duration = config.Duration or 3}
    assert(finite(item.duration) and item.duration >= 0, "Duration must be zero or positive")
    local window = self
    function item:Dismiss()
        if self.dismissed then return false end
        self.dismissed = true
        if self.timer then task.cancel(self.timer); self.timer = nil end
        if self.frame then self.frame:Destroy(); self.frame = nil end
        removeItem(queue, self)
        self.actions = {}
        if not window.dead then
            for index = 1, math.min(3, #queue) do
                if not queue[index].frame then showNotice(window, queue[index]) end
            end
        end
        return true
    end
    item.Destroy = item.Dismiss
    table.insert(queue, item)
    if #queue <= 3 then showNotice(self, item) end
    return item
end

function KrynoxUI:Notify(config)
    local window = windows[#windows]
    if window then return window:Notify(config) end
end

destroyNotices = function(w)
    for _, item in ipairs(table.clone(w.notices or {})) do item:Dismiss() end
    if w.noticeHost then w.noticeHost:Destroy(); w.noticeHost = nil end
end
