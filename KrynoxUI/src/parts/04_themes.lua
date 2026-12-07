defaultPalette = {
    Background = bg,
    Surface = bg,
    SurfaceSecondary = rail,
    SurfaceElevated = field,
    Rail = rail,
    Field = field,
    Border = Color3.fromRGB(64, 62, 75),
    Divider = Color3.fromRGB(48, 47, 57),
    Text = ink,
    TextSecondary = muted,
    Muted = muted,
    Accent = accent,
    AccentHover = Color3.fromRGB(194, 173, 255),
    AccentPressed = Color3.fromRGB(155, 128, 230),
    Selected = Color3.fromRGB(63, 55, 88),
    Focus = accent,
    Disabled = Color3.fromRGB(93, 91, 104),
    Success = Color3.fromRGB(91, 190, 135),
    Warning = Color3.fromRGB(224, 176, 92),
    Error = Color3.fromRGB(224, 105, 115),
    Info = Color3.fromRGB(105, 164, 224),
}
local themePresets = {
    Krynox = {
        Background = Color3.fromRGB(10, 10, 13), Rail = Color3.fromRGB(18, 17, 21),
        Surface = Color3.fromRGB(15, 14, 18), SurfaceSecondary = Color3.fromRGB(20, 19, 23),
        SurfaceElevated = Color3.fromRGB(32, 29, 34), Field = Color3.fromRGB(31, 28, 33),
        Text = Color3.fromRGB(248, 246, 247), Muted = Color3.fromRGB(164, 157, 166),
        Accent = Color3.fromRGB(245, 36, 61), AccentHover = Color3.fromRGB(255, 78, 96),
        AccentPressed = Color3.fromRGB(188, 23, 44), Focus = Color3.fromRGB(255, 95, 111),
        Border = Color3.fromRGB(60, 49, 55), Divider = Color3.fromRGB(43, 36, 41),
        Selected = Color3.fromRGB(70, 19, 28),
    },
    Classic = {
        Background = Color3.fromRGB(20, 20, 24), Rail = Color3.fromRGB(29, 29, 35),
        Field = Color3.fromRGB(42, 41, 49), Text = Color3.fromRGB(241, 243, 249),
        Muted = Color3.fromRGB(157, 164, 183), Accent = Color3.fromRGB(174, 148, 255),
        Border = Color3.fromRGB(61, 59, 72), Divider = Color3.fromRGB(43, 43, 51),
        Selected = Color3.fromRGB(58, 49, 82),
    },
    Dark = defaultPalette,
    Light = {
        Background = Color3.fromRGB(246, 247, 250), Rail = Color3.fromRGB(232, 235, 241),
        Field = Color3.fromRGB(220, 224, 232), Text = Color3.fromRGB(30, 34, 43),
        Muted = Color3.fromRGB(92, 99, 112), Accent = Color3.fromRGB(105, 76, 190),
        Border = Color3.fromRGB(199, 204, 214), Divider = Color3.fromRGB(218, 222, 230),
        Selected = Color3.fromRGB(220, 212, 242),
    },
    Midnight = {
        Background = Color3.fromRGB(15, 20, 32), Rail = Color3.fromRGB(22, 30, 47),
        Field = Color3.fromRGB(33, 44, 65), Text = Color3.fromRGB(235, 241, 250),
        Muted = Color3.fromRGB(157, 171, 193), Accent = Color3.fromRGB(91, 174, 255),
        Border = Color3.fromRGB(51, 65, 88), Divider = Color3.fromRGB(38, 51, 72),
        Selected = Color3.fromRGB(34, 65, 99),
    },
    Aqua = {
        Background = Color3.fromRGB(17, 29, 34), Rail = Color3.fromRGB(23, 43, 49),
        Field = Color3.fromRGB(35, 61, 67), Text = Color3.fromRGB(233, 248, 246),
        Muted = Color3.fromRGB(160, 192, 189), Accent = Color3.fromRGB(77, 215, 190),
        Border = Color3.fromRGB(54, 83, 87), Divider = Color3.fromRGB(37, 62, 67),
        Selected = Color3.fromRGB(35, 82, 79),
    },
}

local function validPalette(palette)
    assert(type(palette) == "table", "Theme must be a preset name or token table")
    local base = {
        Background = palette.Background or defaultPalette.Background,
        Rail = palette.Rail or defaultPalette.Rail,
        Field = palette.Field or defaultPalette.Field,
        Text = palette.Text or defaultPalette.Text,
        Muted = palette.Muted or palette.TextSecondary or defaultPalette.Muted,
        Accent = palette.Accent or defaultPalette.Accent,
    }
    local fallback = {
        Surface = base.Background,
        SurfaceSecondary = base.Rail,
        SurfaceElevated = base.Field,
        Border = defaultPalette.Border,
        Divider = defaultPalette.Divider,
        TextSecondary = base.Muted,
        AccentHover = base.Accent:Lerp(Color3.fromRGB(255, 255, 255), 0.12),
        AccentPressed = base.Accent:Lerp(Color3.fromRGB(0, 0, 0), 0.12),
        Selected = base.Accent:Lerp(base.Background, 0.76),
        Focus = base.Accent,
        Disabled = defaultPalette.Disabled,
        Success = defaultPalette.Success,
        Warning = defaultPalette.Warning,
        Error = defaultPalette.Error,
        Info = defaultPalette.Info,
    }
    local nextPalette = {}
    for key, defaultValue in pairs(defaultPalette) do
        local value = palette[key]
        if value == nil then value = base[key] or fallback[key] or defaultValue end
        assert(typeof(value) == "Color3", "Theme token " .. key .. " must be Color3")
        nextPalette[key] = value
    end
    return nextPalette
end

local function applyObjectTheme(object, previous, palette)
    if object.Name == "Swatch" then return end
    local roles = colorRoles[object] or {}
    local function apply(property)
        if styleOverrides[object] and styleOverrides[object][property] then return end
        local value = object[property]
        local role = roles[property]
        if not role or (value ~= previous[role] and value ~= palette[role]) then
            role = colorRole(value, previous) or colorRole(value, defaultPalette)
        end
        if role then
            roles[property] = role
            object[property] = palette[role]
        end
    end
    if object:IsA("GuiObject") then apply("BackgroundColor3") end
    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then apply("TextColor3") end
    if object:IsA("TextBox") then apply("PlaceholderColor3") end
    if object:IsA("ScrollingFrame") then apply("ScrollBarImageColor3") end
    if object:IsA("ImageLabel") or object:IsA("ImageButton") then apply("ImageColor3") end
    if object:IsA("UIStroke") then apply("Color") end
    if next(roles) then colorRoles[object] = roles end
end

local function recolorWindow(w, previous, nextPalette)
    if w.dead then return end
    w.theme = nextPalette
    for _, object in ipairs(w.screen:GetDescendants()) do applyObjectTheme(object, previous, nextPalette) end
    w.panel.BackgroundColor3 = nextPalette.Background
    for _, tab in ipairs(w.tabs) do paintTab(tab, w.active == tab) end
    if refreshKeybindLists then refreshKeybindLists(w) end
end

function KrynoxUI:SetTheme(theme)
    local palette = type(theme) == "string" and themePresets[theme] or theme
    assert(palette ~= nil, "Unknown theme preset: " .. tostring(theme))
    local nextPalette = validPalette(palette)
    local previous = defaultPalette
    self.CurrentTheme = type(theme) == "string" and theme or nil
    bg, rail, field = nextPalette.Background, nextPalette.Rail, nextPalette.Field
    ink, muted, accent = nextPalette.Text, nextPalette.Muted, nextPalette.Accent
    defaultPalette = nextPalette
    for _, w in ipairs(windows) do
        if w.themeScope ~= "Window" then
            w.themeName = type(theme) == "string" and theme or nil
            recolorWindow(w, w.theme or previous, nextPalette)
            w.themeScope = "Global"
        end
    end
    return true
end

function KrynoxUI:GetThemeTokens()
    return validPalette(defaultPalette)
end

function KrynoxUI:GetThemes()
    local result = {}
    for name in pairs(themePresets) do result[#result + 1] = name end
    table.sort(result)
    return result
end

function KrynoxUI.ApplyThemeToObject(root, palette)
    if not root or not palette then return end
    applyObjectTheme(root, defaultPalette, palette)
    for _, object in ipairs(root:GetDescendants()) do applyObjectTheme(object, defaultPalette, palette) end
end

function Window:SetTheme(theme)
    assert(not self.dead, "Window is destroyed")
    local palette = type(theme) == "string" and themePresets[theme] or theme
    assert(palette ~= nil, "Unknown theme preset: " .. tostring(theme))
    palette = validPalette(palette)
    recolorWindow(self, self.theme or defaultPalette, palette)
    self.theme = palette
    self.themeName = type(theme) == "string" and theme or nil
    self.themeScope = "Window"
    return true
end

function Window:UseGlobalTheme()
    assert(not self.dead, "Window is destroyed")
    recolorWindow(self, self.theme or defaultPalette, defaultPalette)
    self.theme = defaultPalette
    self.themeName = nil
    self.themeScope = "Global"
    return true
end

function Window:GetTheme()
    if self.dead then return nil end
    return {Name = self.themeName, Scope = self.themeScope or "Global", Tokens = validPalette(self.theme or defaultPalette)}
end
