local AuthorName = (getgenv and getgenv().AuthorName) or "hyperos_2.0"

local LoadStart = tick()
-- ============================================================
-- Thư viện nhúng sẵn (trước đây tải từ GitHub, repo đã bị xoá nên script không chạy)
-- ============================================================
local Embedded = {}

-- >>> menu_raw
Embedded.UILibrary = function()
local Library = {}
Library.Version = "3.0"

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local HttpService      = game:GetService("HttpService")
local TextService      = game:GetService("TextService")
local SoundService     = game:GetService("SoundService")
local ContentProvider  = game:GetService("ContentProvider")
local Debris           = game:GetService("Debris")

local windowSlot      = 0
local usedSlots       = {}
local notifySlot      = 0
local NotifyGui       = nil
local lastNotifySound = 0
local activeNotifs    = {}
local MAX_NOTIFS      = 5

local ACCENT      = Color3.fromRGB(0, 212, 255)
local ACCENT_DARK = Color3.fromRGB(0, 168, 204)
local BG_MAIN     = Color3.fromRGB(20, 22, 27)
local BG_PANEL    = Color3.fromRGB(25, 27, 34)
local BG_CONTROL  = Color3.fromRGB(33, 36, 43)
local BG_TAB      = Color3.fromRGB(28, 31, 38)
local BG_TAB_ON   = Color3.fromRGB(35, 40, 50)
local BG_OFF      = Color3.fromRGB(45, 48, 56)
local STROKE_COL  = Color3.fromRGB(54, 59, 72)
local TEXT_MAIN   = Color3.fromRGB(230, 230, 230)
local TEXT_DIM    = Color3.fromRGB(150, 155, 165)
local WHITE       = Color3.fromRGB(255, 255, 255)

local TEXT_SUB         = Color3.fromRGB(200, 200, 200)
local STROKE_SOFT      = Color3.fromRGB(40, 44, 54)
local HOVER_COL        = Color3.fromRGB(42, 48, 61)
local PRESS_COL        = Color3.fromRGB(24, 27, 34)
local SCROLL_COL       = Color3.fromRGB(80, 85, 100)
local PLACEHOLDER_COL  = Color3.fromRGB(100, 105, 115)
local NOTIF_TEXT       = Color3.fromRGB(165, 170, 182)

local NOTIFY_TYPES = {
    info    = { Icon = "ℹ", TitleKey = "n_info" },
    success = { Color = Color3.fromRGB(80, 220, 120), Icon = "✔", TitleKey = "n_success" },
    warning = { Color = Color3.fromRGB(255, 190, 60), Icon = "⚠", TitleKey = "n_warning" },
    error   = { Color = Color3.fromRGB(255, 85, 85),  Icon = "✖", TitleKey = "n_error" },
}

local DEFAULT_SOUNDS = {
    "rbxassetid://876939830",
    "rbxassetid://6026984224",
    "rbxassetid://4590657391",
    "rbxassetid://9120386436"
}

local Pal = {
    Accent = ACCENT, AccentDark = ACCENT_DARK, BgMain = BG_MAIN, BgPanel = BG_PANEL,
    BgControl = BG_CONTROL, BgTab = BG_TAB, BgTabOn = BG_TAB_ON, BgOff = BG_OFF,
    Stroke = STROKE_COL, TextMain = TEXT_MAIN, TextDim = TEXT_DIM, TextSub = TEXT_SUB,
    StrokeSoft = STROKE_SOFT, Hover = HOVER_COL, Press = PRESS_COL, Scroll = SCROLL_COL,
    Placeholder = PLACEHOLDER_COL, NotifText = NOTIF_TEXT,
}

local function SetPaletteLocals(c)
    ACCENT = c.Accent; ACCENT_DARK = c.AccentDark; BG_MAIN = c.BgMain; BG_PANEL = c.BgPanel
    BG_CONTROL = c.BgControl; BG_TAB = c.BgTab; BG_TAB_ON = c.BgTabOn; BG_OFF = c.BgOff
    STROKE_COL = c.Stroke; TEXT_MAIN = c.TextMain; TEXT_DIM = c.TextDim; TEXT_SUB = c.TextSub
    STROKE_SOFT = c.StrokeSoft; HOVER_COL = c.Hover; PRESS_COL = c.Press; SCROLL_COL = c.Scroll
    PLACEHOLDER_COL = c.Placeholder; NOTIF_TEXT = c.NotifText
    for k, v in pairs(c) do Pal[k] = v end
end

local Janitor = {}
Janitor.__index = Janitor

local function Dispose(item)
    local kind = typeof(item)
    if kind == "RBXScriptConnection" then
        item:Disconnect()
    elseif kind == "Instance" then
        item:Destroy()
    elseif kind == "function" then
        item()
    elseif kind == "thread" then
        if item ~= coroutine.running() then pcall(task.cancel, item) end
    elseif kind == "table" then
        if type(item.Destroy) == "function" then
            item:Destroy()
        elseif type(item.Disconnect) == "function" then
            item:Disconnect()
        elseif type(item.Cancel) == "function" then
            item:Cancel()
        end
    end
end

function Janitor.new()
    return setmetatable({ list = {}, pos = {}, n = 0, live = 0, dead = false }, Janitor)
end

function Janitor:Add(item)
    if item == nil then return item end
    if self.dead then
        pcall(Dispose, item)
        return item
    end
    if self.pos[item] then return item end
    if self.n >= 512 and self.live < self.n / 2 then
        local list, pos, n = {}, {}, 0
        for i = 1, self.n do
            local it = self.list[i]
            if it then
                n = n + 1
                list[n] = it
                pos[it] = n
            end
        end
        self.list, self.pos, self.n = list, pos, n
    end
    self.n = self.n + 1
    self.list[self.n] = item
    self.pos[item] = self.n
    self.live = self.live + 1
    return item
end

function Janitor:Remove(item)
    if item == nil then return end
    local i = self.pos[item]
    if i then
        self.list[i] = false
        self.pos[item] = nil
        self.live = self.live - 1
    end
end

function Janitor:Connect(signal, fn)
    return self:Add(signal:Connect(fn))
end

function Janitor:Delay(seconds, fn, ...)
    local args = table.pack(...)
    local thread
    thread = task.delay(seconds, function()
        self:Remove(thread)
        fn(table.unpack(args, 1, args.n))
    end)
    return self:Add(thread)
end

function Janitor:Spawn(fn, ...)
    local thread
    thread = task.spawn(function(...)
        fn(...)
        self:Remove(thread)
    end, ...)
    if thread and coroutine.status(thread) ~= "dead" then self:Add(thread) end
    return thread
end

function Janitor:Cleanup(keepAlive)
    if self.dead and not keepAlive then return end
    local list, n = self.list, self.n
    self.list, self.pos, self.n, self.live = {}, {}, 0, 0
    self.dead = not keepAlive
    for i = n, 1, -1 do
        local it = list[i]
        if it then pcall(Dispose, it) end
    end
end

local libJan = Janitor.new()

local Guard = { entries = {} }

local function GuardRead(inst, prop)
    local ok, v = pcall(function() return inst[prop] end)
    return ok, v
end

function Guard.Capture(inst, prop)
    local byInst = Guard.entries[inst]
    if not byInst then
        byInst = {}
        Guard.entries[inst] = byInst
    end
    local e = byInst[prop]
    if e then
        if not e.dirty then
            local ok, v = GuardRead(inst, prop)
            if ok then e.orig = v end
        end
        return e
    end
    local ok, v = GuardRead(inst, prop)
    if not ok then
        if next(byInst) == nil then Guard.entries[inst] = nil end
        return nil
    end
    e = { orig = v, dirty = false, vals = {} }
    byInst[prop] = e
    return e
end

function Guard.Note(inst, prop, target)
    local e = Guard.Capture(inst, prop)
    if e then
        e.dirty = true
        if #e.vals < 16 then table.insert(e.vals, target) end
    end
    return e
end

function Guard.Write(inst, prop, value)
    Guard.Note(inst, prop, value)
    return pcall(function() inst[prop] = value end)
end

local function GuardOwned(cur, e)
    local origin = e.orig
    local kind = typeof(origin)
    if kind == "number" and type(cur) == "number" then
        local lo, hi = origin, origin
        for _, v in ipairs(e.vals) do
            if type(v) == "number" then lo = math.min(lo, v); hi = math.max(hi, v) end
        end
        local tol = 1e-3 + (hi - lo) * 0.02
        return cur >= lo - tol and cur <= hi + tol
    elseif kind == "Color3" and typeof(cur) == "Color3" then
        local function inRange(ch)
            local lo, hi = origin[ch], origin[ch]
            for _, v in ipairs(e.vals) do
                if typeof(v) == "Color3" then lo = math.min(lo, v[ch]); hi = math.max(hi, v[ch]) end
            end
            local tol = 0.004 + (hi - lo) * 0.02
            return cur[ch] >= lo - tol and cur[ch] <= hi + tol
        end
        return inRange("R") and inRange("G") and inRange("B")
    end
    if cur == origin then return true end
    for _, v in ipairs(e.vals) do
        if cur == v then return true end
    end
    return false
end

function Guard.Restore(inst, prop, force)
    local byInst = Guard.entries[inst]
    local e = byInst and byInst[prop]
    if not e then return false end
    byInst[prop] = nil
    if next(byInst) == nil then Guard.entries[inst] = nil end
    if not e.dirty then return false end
    local ok, cur = GuardRead(inst, prop)
    if not ok then return false end
    if force or GuardOwned(cur, e) then
        return (pcall(function() inst[prop] = e.orig end))
    end
    return false
end

function Guard.RestoreInstance(inst, force)
    local byInst = Guard.entries[inst]
    if not byInst then return end
    local props = {}
    for prop in pairs(byInst) do table.insert(props, prop) end
    for _, prop in ipairs(props) do Guard.Restore(inst, prop, force) end
end

function Guard.RestoreAll(force)
    local insts = {}
    for inst in pairs(Guard.entries) do table.insert(insts, inst) end
    for _, inst in ipairs(insts) do Guard.RestoreInstance(inst, force) end
end

local Themes = {
    list = {}, byName = {}, current = nil, base = nil,
    epoch = 0, maps = {}, roots = {}, listeners = {},
    fonts = { Regular = Enum.Font.Gotham, Medium = Enum.Font.GothamMedium, Bold = Enum.Font.GothamBold },
    scale = 1,
}
local GOTHAM_ROLE = {
    [Enum.Font.Gotham] = "Regular",
    [Enum.Font.GothamMedium] = "Medium",
    [Enum.Font.GothamBold] = "Bold",
}
local baseFont   = setmetatable({}, { __mode = "k" })
local baseRadius = setmetatable({}, { __mode = "k" })
local noTheme    = setmetatable({}, { __mode = "k" })
local liveTweens = setmetatable({}, { __mode = "k" })

local function ColorKey(c)
    return math.floor(c.R * 255 + 0.5) * 65536 + math.floor(c.G * 255 + 0.5) * 256 + math.floor(c.B * 255 + 0.5)
end

local allWindows = {}

local function New(class, props, parent)
    local inst = Instance.new(class)
    props = props or {}
    for k, v in pairs(props) do
        inst[k] = v
    end
    if props.BorderSizePixel == nil and inst:IsA("GuiObject") then
        inst.BorderSizePixel = 0
    end
    local role = props.Font and GOTHAM_ROLE[props.Font]
    if role then
        baseFont[inst] = role
        local themed = Themes.fonts[role]
        if themed ~= props.Font then inst.Font = themed end
    end
    if parent then inst.Parent = parent end
    return inst
end

local function Corner(parent, radius)
    local c = New("UICorner", { CornerRadius = radius }, parent)
    baseRadius[c] = radius
    if Themes.scale == 0 then
        c.CornerRadius = UDim.new(0, 0)
    elseif Themes.scale ~= 1 and radius.Scale == 0 then
        c.CornerRadius = UDim.new(0, math.floor(radius.Offset * Themes.scale + 0.5))
    end
    return c
end

local function Stroke(parent, color, thickness, transparency)
    return New("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    }, parent)
end

local function Tween(inst, info, props)
    local t = TweenService:Create(inst, info, props)
    liveTweens[t] = true
    local epoch0 = Themes.epoch
    local conn
    conn = t.Completed:Connect(function()
        conn:Disconnect()
        liveTweens[t] = nil
        if Themes.epoch ~= epoch0 then
            for prop, val in pairs(props) do
                if typeof(val) == "Color3" then
                    local out = val
                    for e = epoch0 + 1, Themes.epoch do
                        local n = Themes.maps[e] and Themes.maps[e][ColorKey(out)]
                        if n then out = n end
                    end
                    if out ~= val then pcall(function() inst[prop] = out end) end
                end
            end
        end
    end)
    t:Play()
    return t
end

local function CancelTweensIn(root)
    for t in pairs(liveTweens) do
        local ok, target = pcall(function() return t.Instance end)
        if ok and target and (target == root or target:IsDescendantOf(root)) then
            pcall(function() t:Cancel() end)
        end
    end
end

local function SafeCall(cb, ...)
    if type(cb) ~= "function" then return end
    local ok, err = pcall(cb, ...)
    if not ok then warn("[CyberVibe] " .. tostring(err)) end
end

local SETTINGS_FILE = "CyberVibe_Settings.json"
local Settings      = { Language = "en", Intro = true, UIScale = 1 }
local introPlayed   = false

local function SaveSettings()
    if type(writefile) ~= "function" then return end
    pcall(function()
        writefile(SETTINGS_FILE, HttpService:JSONEncode(Settings))
    end)
end

local function LoadSettings()
    if type(readfile) ~= "function" then return end
    pcall(function()
        if type(isfile) == "function" and not isfile(SETTINGS_FILE) then return end
        local data = HttpService:JSONDecode(readfile(SETTINGS_FILE))
        if type(data) ~= "table" then return end
        if data.Language == "en" or data.Language == "vi" then Settings.Language = data.Language end
        if type(data.Intro) == "boolean" then Settings.Intro = data.Intro end
        if type(data.UIScale) == "number" then Settings.UIScale = math.clamp(data.UIScale, 0.4, 1.25) end
    end)
end
LoadSettings()

local TOKEN_ORDER = {
    "Accent", "AccentDark", "BgMain", "BgPanel", "BgControl", "BgTab", "BgTabOn", "BgOff",
    "Stroke", "TextMain", "TextDim", "TextSub", "StrokeSoft", "Hover", "Press", "Scroll",
    "Placeholder", "NotifText",
}

Themes.base = {}
for _, tok in ipairs(TOKEN_ORDER) do Themes.base[tok] = Pal[tok] end

local classProps = {}
local function ClassColorProps(inst)
    local cls = inst.ClassName
    local cached = classProps[cls]
    if cached ~= nil then return cached end
    local props = false
    if inst:IsA("UIStroke") or inst:IsA("UIGradient") then
        props = { "Color" }
    elseif inst:IsA("GuiObject") then
        props = { "BackgroundColor3" }
        if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
            table.insert(props, "TextColor3")
        end
        if inst:IsA("TextBox") then table.insert(props, "PlaceholderColor3") end
        if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then table.insert(props, "ImageColor3") end
        if inst:IsA("ScrollingFrame") then table.insert(props, "ScrollBarImageColor3") end
    end
    classProps[cls] = props
    return props
end

local function ThemeInstance(inst, map)
    local props = ClassColorProps(inst)
    if props then
        if inst:IsA("UIGradient") then
            local changed, points = false, {}
            for i, kp in ipairs(inst.Color.Keypoints) do
                local n = map[ColorKey(kp.Value)]
                if n then changed = true end
                points[i] = ColorSequenceKeypoint.new(kp.Time, n or kp.Value)
            end
            if changed then inst.Color = ColorSequence.new(points) end
        else
            for _, prop in ipairs(props) do
                local cur = inst[prop]
                local n = map[ColorKey(cur)]
                if n and n ~= cur then inst[prop] = n end
            end
        end
    end
    if inst:IsA("UICorner") then
        local base = baseRadius[inst]
        if base then
            if Themes.scale == 0 then
                inst.CornerRadius = UDim.new(0, 0)
            elseif base.Scale == 0 then
                inst.CornerRadius = UDim.new(0, math.floor(base.Offset * Themes.scale + 0.5))
            else
                inst.CornerRadius = base
            end
        end
    elseif not noTheme[inst] and (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")) then
        local role = baseFont[inst] or GOTHAM_ROLE[inst.Font]
        if role then
            baseFont[inst] = role
            local f = Themes.fonts[role]
            if inst.Font ~= f then inst.Font = f end
        end
    end
end

local function SweepRoot(root, map)
    pcall(ThemeInstance, root, map)
    for _, d in ipairs(root:GetDescendants()) do
        pcall(ThemeInstance, d, map)
    end
end

local function ResolveTheme(def)
    local colors = {}
    for _, tok in ipairs(TOKEN_ORDER) do
        local c = type(def.Colors) == "table" and def.Colors[tok] or nil
        if typeof(c) ~= "Color3" then c = Themes.base[tok] end
        colors[tok] = c
    end

    local seen = { [ColorKey(WHITE)] = true }
    for _, tok in ipairs(TOKEN_ORDER) do
        local c = colors[tok]
        local tries = 0
        while seen[ColorKey(c)] and tries < 12 do
            local r, g, b = math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)
            if b >= 255 then b = b - 1 else b = b + 1 end
            c = Color3.fromRGB(r, g, b)
            tries = tries + 1
        end
        seen[ColorKey(c)] = true
        colors[tok] = c
    end
    local fonts = {}
    local defaults = { Regular = Enum.Font.Gotham, Medium = Enum.Font.GothamMedium, Bold = Enum.Font.GothamBold }
    for role, default in pairs(defaults) do
        local f = type(def.Fonts) == "table" and def.Fonts[role] or nil
        fonts[role] = typeof(f) == "EnumItem" and f or default
    end
    local scale = tonumber(def.CornerScale) or 1
    return colors, fonts, math.clamp(scale, 0, 3)
end

local SkinEntries = {}
local SkinEnv = {}

local function SkinNewCtx()
    local ctx = { undo = {}, conns = {}, overlays = {}, reverts = {} }

    function ctx:Set(inst, prop, value)
        local ok, old = pcall(function() return inst[prop] end)
        if ok then table.insert(self.undo, { inst, prop, old }) end
        pcall(function() inst[prop] = value end)
    end

    function ctx:New(class, props, parent)
        local inst = New(class, props, parent)
        table.insert(self.overlays, inst)
        return inst
    end
    function ctx:Connect(signal, fn)
        local c = signal:Connect(fn)
        table.insert(self.conns, c)
        return c
    end

    function ctx:Listen(parts, fn)
        local l = parts.Listen(fn)
        table.insert(self.conns, l)
        return l
    end
    function ctx:OnRevert(fn) table.insert(self.reverts, fn) end
    function ctx:Revert()
        for _, c in ipairs(self.conns) do pcall(function() c:Disconnect() end) end
        for _, fn in ipairs(self.reverts) do pcall(fn) end
        for _, o in ipairs(self.overlays) do pcall(function() o:Destroy() end) end
        for i = #self.undo, 1, -1 do
            local u = self.undo[i]
            pcall(function() u[1][u[2]] = u[3] end)
        end
        self.undo, self.conns, self.overlays, self.reverts = {}, {}, {}, {}
    end
    return ctx
end

local function SkinSetupParts(parts)
    local listeners = {}
    parts.Listen = function(fn)
        local l = { fn = fn }
        table.insert(listeners, l)
        return {
            Disconnect = function()
                local i = table.find(listeners, l)
                if i then table.remove(listeners, i) end
            end,
        }
    end
    parts.Fire = function(...)
        for _, l in ipairs(table.clone(listeners)) do pcall(l.fn, ...) end
    end
    return parts
end

local function SkinApply(entry)
    if entry.ctx then return end
    local skin = Themes.current and Themes.current.Skin
    local fn = skin and skin[entry.role]
    if type(fn) ~= "function" then return end
    local ctx = SkinNewCtx()
    local ok, err = pcall(fn, entry.parts, ctx, SkinEnv)
    if ok then
        entry.ctx = ctx
    else
        warn("[CyberVibe] skin '" .. tostring(entry.role) .. "' failed: " .. tostring(err))
        ctx:Revert()
    end
end

local function SkinRevert(entry)
    if entry.ctx then
        entry.ctx:Revert()
        entry.ctx = nil
    end
end

local function Skin(role, parts)
    SkinSetupParts(parts)
    local root = parts.Root
    if root then
        local entry = { role = role, parts = parts }
        SkinEntries[root] = entry
        root.Destroying:Connect(function() SkinEntries[root] = nil end)
        SkinApply(entry)
    end
    return parts
end

local function SkinRevertAll()
    for _, e in pairs(SkinEntries) do SkinRevert(e) end
end

local function SkinApplyAll()
    for root, e in pairs(SkinEntries) do
        if root.Parent then SkinApply(e) else SkinEntries[root] = nil end
    end
end

SkinEnv.New = New
SkinEnv.Pal = Pal
SkinEnv.Themes = Themes
SkinEnv.Tween = Tween
SkinEnv.ColorKey = ColorKey
SkinEnv.TextService = TextService
SkinEnv.RunService = RunService

local ApplyTheme

local function RegisterTheme(def)
    if type(def) ~= "table" or type(def.Name) ~= "string" or def.Name == "" then
        return false, "Theme must be a table with a Name"
    end
    local colors, fonts, scale = ResolveTheme(def)
    local entry = {
        Name = def.Name, Description = def.Description or "",
        Colors = colors, Fonts = fonts, CornerScale = scale,
        Skin = type(def.Skin) == "table" and def.Skin or nil,
        NoRainbow = def.NoRainbow and true or false,
    }
    local old = Themes.byName[def.Name]
    if old then
        local i = table.find(Themes.list, old)
        if i then Themes.list[i] = entry end
        Themes.byName[def.Name] = entry
        if Themes.current == old then
            Themes.current = nil
            ApplyTheme(def.Name, true, true)
        end
    else
        table.insert(Themes.list, entry)
        Themes.byName[def.Name] = entry
    end
    return true
end

ApplyTheme = function(name, force, silent)
    local entry = Themes.byName[name]
    if not entry then return false, "Unknown theme: " .. tostring(name) end
    if Themes.current == entry and not force then return true end

    SkinRevertAll()

    local map = {}
    for _, tok in ipairs(TOKEN_ORDER) do
        local oldC, newC = Pal[tok], entry.Colors[tok]
        local k = ColorKey(oldC)
        if map[k] == nil and ColorKey(newC) ~= k then map[k] = newC end
    end

    Themes.epoch = Themes.epoch + 1
    Themes.maps[Themes.epoch] = map
    SetPaletteLocals(entry.Colors)
    Themes.fonts = entry.Fonts
    Themes.scale = entry.CornerScale
    Themes.current = entry

    for root in pairs(Themes.roots) do
        if root.Parent then
            SweepRoot(root, map)
        else
            Themes.roots[root] = nil
        end
    end

    SkinApplyAll()

    for _, l in ipairs(table.clone(Themes.listeners)) do
        SafeCall(l.fn, entry.Name)
    end
    return true
end

local MarqueeCfg = { Enabled = true, Speed = 30, Pause = 1.2, Gap = 28 }
local marqueeActive = {}
local marqueeConn = nil
local marqueeClock, marqueeLastCheck = 0, 0

local function ShownState(inst)
    local p = inst
    while p do
        if p:IsA("ScreenGui") then
            if p.Parent == nil then return false, true end
            return p.Enabled, false
        end
        if p:IsA("GuiObject") and not p.Visible then return false, false end
        p = p.Parent
    end
    return false, true
end

local function MarqueeStep(dt)
    marqueeClock = marqueeClock + dt
    local recheck = false
    if marqueeClock - marqueeLastCheck >= 0.3 then
        marqueeLastCheck = marqueeClock
        recheck = true
    end
    for m in pairs(marqueeActive) do
        if recheck then
            local shown, detached = ShownState(m.clip)
            if detached then
                m.Dispose()
            else
                if m.shown and not shown then
                    m.off, m.phase, m.t = 0, "pause", 0
                    m.lane.Position = UDim2.new(0, 0, 0, 0)
                end
                m.shown = shown
            end
        end
        if m.shown and marqueeActive[m] then
            if m.phase == "pause" then
                m.t = m.t + dt
                if m.t >= MarqueeCfg.Pause then m.phase, m.t = "run", 0 end
            else
                m.off = m.off + MarqueeCfg.Speed * dt
                if m.off >= m.period then m.off, m.phase, m.t = 0, "pause", 0 end
                m.lane.Position = UDim2.new(0, -math.floor(m.off + 0.5), 0, 0)
            end
        end
    end
end

local function MarqueeSetActive(m, on)
    if on then
        if not marqueeActive[m] then
            marqueeActive[m] = true
            m.off, m.phase, m.t = 0, "pause", 0
            m.shown = (ShownState(m.clip))
        end
        if not marqueeConn then
            marqueeConn = libJan:Add(RunService.Heartbeat:Connect(MarqueeStep))
        end
    else
        marqueeActive[m] = nil
        if next(marqueeActive) == nil and marqueeConn then
            libJan:Remove(marqueeConn)
            marqueeConn:Disconnect()
            marqueeConn = nil
        end
    end
end

local function AncestorScale(inst)
    local sc, node = 1, inst
    while node do
        if node:IsA("GuiObject") then
            local us = node:FindFirstChildOfClass("UIScale")
            if us then sc = sc * us.Scale end
        end
        node = node.Parent
    end
    return sc
end

local function AttachMarquee(btn, opts)
    opts = opts or {}
    local pad = btn:FindFirstChildOfClass("UIPadding")
    local padL, padR, clipSize, clipPos
    if pad then

        padL, padR = pad.PaddingLeft.Offset, pad.PaddingRight.Offset
        clipSize, clipPos = UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0)
    else
        padL, padR = opts.PadLeft or 0, opts.PadRight or 0
        clipSize, clipPos = UDim2.new(1, -(padL + padR), 1, 0), UDim2.new(0, padL, 0, 0)
    end

    local clip = New("Frame", {
        Name = "MarqueeClip", Size = clipSize, Position = clipPos,
        BackgroundTransparency = 1, ClipsDescendants = true, Visible = false,
        Active = false, ZIndex = btn.ZIndex + 1,
    }, btn)
    local lane = New("Frame", {
        Name = "Lane", Size = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1,
        Active = false, ZIndex = btn.ZIndex + 1,
    }, clip)

    local function Copy()
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.BorderSizePixel = 0
        l.Active = false
        l.Text = ""
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextYAlignment = btn.TextYAlignment
        l.Font = btn.Font
        l.TextSize = btn.TextSize
        l.TextColor3 = btn.TextColor3
        l.TextStrokeColor3 = btn.TextStrokeColor3
        l.TextStrokeTransparency = btn.TextStrokeTransparency
        l.ZIndex = btn.ZIndex + 1
        l.Size = UDim2.new(0, 0, 1, 0)
        noTheme[l] = true
        l.Parent = lane
        return l
    end
    local a, b = Copy(), Copy()

    local m = { clip = clip, lane = lane, shown = false, off = 0, phase = "pause", t = 0, period = 1 }
    local dead, overflow, pending = false, false, false
    local baseTransparency = btn.TextTransparency
    local lastKey, lastW = nil, 0

    m.Dispose = function()
        dead = true
        MarqueeSetActive(m, false)
    end

    local function Update()
        if dead then return end
        if not MarqueeCfg.Enabled then
            if overflow then
                overflow = false
                clip.Visible = false
                btn.TextTransparency = baseTransparency
                MarqueeSetActive(m, false)
            end
            btn.TextTruncate = Enum.TextTruncate.AtEnd
            return
        end
        btn.TextTruncate = Enum.TextTruncate.None
        local avail = btn.AbsoluteSize.X / AncestorScale(btn) - padL - padR
        if avail <= 2 then return end
        local text = btn.Text
        local key = text .. "\0" .. tostring(btn.Font) .. "\0" .. tostring(btn.TextSize)
        if key ~= lastKey then
            lastKey = key
            local ok, bounds = pcall(function()
                return TextService:GetTextSize(text, btn.TextSize, btn.Font, Vector2.new(100000, 1000))
            end)
            lastW = ok and bounds.X or 0
        end
        if lastW > avail + 1 then
            local w = math.ceil(lastW) + 2
            local gap = MarqueeCfg.Gap
            for _, l in ipairs({ a, b }) do
                l.Text = text
                l.Font = btn.Font
                l.TextSize = btn.TextSize
                l.TextColor3 = btn.TextColor3
                l.TextStrokeColor3 = btn.TextStrokeColor3
                l.TextStrokeTransparency = btn.TextStrokeTransparency
                l.Size = UDim2.new(0, w, 1, 0)
            end
            b.Position = UDim2.new(0, w + gap, 0, 0)
            lane.Size = UDim2.new(0, w * 2 + gap, 1, 0)
            m.period = w + gap
            if m.off >= m.period then m.off = 0 end
            if not overflow then
                overflow = true
                btn.TextTransparency = 1
                clip.Visible = true
                MarqueeSetActive(m, true)
            end
        elseif overflow then
            overflow = false
            clip.Visible = false
            lane.Position = UDim2.new(0, 0, 0, 0)
            btn.TextTransparency = baseTransparency
            MarqueeSetActive(m, false)
        end
    end

    local function Schedule()
        if pending or dead then return end
        pending = true
        task.defer(function()
            pending = false
            Update()
        end)
    end

    btn:GetPropertyChangedSignal("Text"):Connect(Schedule)
    btn:GetPropertyChangedSignal("Font"):Connect(Schedule)
    btn:GetPropertyChangedSignal("TextSize"):Connect(Schedule)
    btn:GetPropertyChangedSignal("AbsoluteSize"):Connect(Schedule)
    btn:GetPropertyChangedSignal("TextColor3"):Connect(function()
        if overflow then
            a.TextColor3 = btn.TextColor3
            b.TextColor3 = btn.TextColor3
        end
    end)
    btn.Destroying:Connect(function() m.Dispose() end)
    Schedule()
    return m
end

function Library:SetMarquee(cfg)
    if type(cfg) ~= "table" then return end
    if type(cfg.Enabled) == "boolean" then MarqueeCfg.Enabled = cfg.Enabled end
    if tonumber(cfg.Speed) then MarqueeCfg.Speed = math.clamp(tonumber(cfg.Speed), 5, 200) end
    if tonumber(cfg.Pause) then MarqueeCfg.Pause = math.clamp(tonumber(cfg.Pause), 0, 10) end
    if tonumber(cfg.Gap) then MarqueeCfg.Gap = math.clamp(tonumber(cfg.Gap), 8, 200) end
end

function Library:GetMarquee()
    return { Enabled = MarqueeCfg.Enabled, Speed = MarqueeCfg.Speed, Pause = MarqueeCfg.Pause, Gap = MarqueeCfg.Gap }
end

local function PlayShatter(gui, targets)
    local fx = New("Frame", {
        Name = "CyberVibe_Shatter", Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1, Active = false, ZIndex = 200,
    }, gui)
    local rng = Random.new()
    local total = 0
    for _, frame in ipairs(targets) do
        local pos = frame.Position
        local w, h = frame.AbsoluteSize.X, frame.AbsoluteSize.Y
        if w > 4 and h > 4 then
            local cols = math.clamp(math.floor(w / 36), 3, 14)
            local rows = math.clamp(math.floor(h / 36), 3, 10)
            local cw, ch = w / cols, h / rows
            local halfDiag = math.sqrt(w * w + h * h) / 2
            for r = 0, rows - 1 do
                for c = 0, cols - 1 do
                    local px, py = c * cw + cw / 2, r * ch + ch / 2
                    local mx, my = px - w / 2, py - h / 2
                    local len = math.max(1, math.sqrt(mx * mx + my * my))
                    local dist = rng:NextNumber(90, 260)
                    local tx = px + mx / len * dist + rng:NextNumber(-40, 40)
                    local ty = py + my / len * dist + rng:NextNumber(40, 170)
                    local roll = rng:NextNumber()
                    local color = roll < 0.12 and ACCENT or (roll < 0.45 and BG_CONTROL or (roll < 0.75 and BG_PANEL or BG_MAIN))
                    local piece = New("Frame", {
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Size = UDim2.new(0, math.ceil(cw) + 1, 0, math.ceil(ch) + 1),
                        Position = UDim2.new(pos.X.Scale, pos.X.Offset + px, pos.Y.Scale, pos.Y.Offset + py),
                        BackgroundColor3 = color, Active = false, ZIndex = 200,
                    }, fx)
                    local delay = (len / halfDiag) * 0.18 + rng:NextNumber(0, 0.12)
                    local dur = rng:NextNumber(0.9, 1.4)
                    local shrink = rng:NextNumber(0.3, 0.7)
                    TweenService:Create(piece, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay), {
                        Position = UDim2.new(pos.X.Scale, pos.X.Offset + tx, pos.Y.Scale, pos.Y.Offset + ty),
                        Rotation = rng:NextNumber(-220, 220),
                        Size = UDim2.new(0, math.max(2, cw * shrink), 0, math.max(2, ch * shrink)),
                    }):Play()
                    TweenService:Create(piece, TweenInfo.new(dur * 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, delay + dur * 0.3), {
                        BackgroundTransparency = 1,
                    }):Play()
                    total = math.max(total, delay + dur)
                end
            end
        end
    end
    return total
end

RegisterTheme((function()

return {
    Name = "Cyber",
    Description = "The original CyberVibe look: dark graphite with a cyan accent.",

    Colors = {
        Accent =      Color3.fromRGB(0, 212, 255),
        AccentDark =  Color3.fromRGB(0, 168, 204),
        BgMain =      Color3.fromRGB(20, 22, 27),
        BgPanel =     Color3.fromRGB(25, 27, 34),
        BgControl =   Color3.fromRGB(33, 36, 43),
        BgTab =       Color3.fromRGB(28, 31, 38),
        BgTabOn =     Color3.fromRGB(35, 40, 50),
        BgOff =       Color3.fromRGB(45, 48, 56),
        Stroke =      Color3.fromRGB(54, 59, 72),
        TextMain =    Color3.fromRGB(230, 230, 230),
        TextDim =     Color3.fromRGB(150, 155, 165),
        TextSub =     Color3.fromRGB(200, 200, 200),
        StrokeSoft =  Color3.fromRGB(40, 44, 54),
        Hover =       Color3.fromRGB(42, 48, 61),
        Press =       Color3.fromRGB(24, 27, 34),
        Scroll =      Color3.fromRGB(80, 85, 100),
        Placeholder = Color3.fromRGB(100, 105, 115),
        NotifText =   Color3.fromRGB(165, 170, 182),
    },

    Fonts = {
        Regular = Enum.Font.Gotham,
        Medium  = Enum.Font.GothamMedium,
        Bold    = Enum.Font.GothamBold,
    },

    CornerScale = 1,
}

end)())

RegisterTheme((function()

local PIXEL = Enum.Font.Arcade

local function Rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local BLACK  = Color3.new(0, 0, 0)
local WHITE  = Color3.new(1, 1, 1)
local SHADOW = Rgb(28, 28, 28)
local EDGE   = Rgb(70, 70, 70)

local function Stroke(inst) return inst:FindFirstChildOfClass("UIStroke") end

local function Outline(ctx, inst, color, thickness)
    local s = Stroke(inst)
    if s then
        ctx:Set(s, "Color", color or BLACK)
        ctx:Set(s, "Thickness", thickness or 1)
        ctx:Set(s, "Transparency", 0)
    else
        ctx:New("UIStroke", {
            Color = color or BLACK, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, inst)
    end
end

local function Lit(c, amount) return c:Lerp(WHITE, amount) end

-- Native bevel: no extra frames. A hard-stop vertical UIGradient on the control itself
-- gives a light top edge and a dark bottom edge (swapped when `inset` is true).
local HI, MID, LO = 1, 0.9, 0.5
local function BevelSeq(t, inset)
    local top, bot = HI, LO
    if inset then top, bot = LO, HI end
    local g = function(v) return Color3.new(v, v, v) end
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, g(top)),
        ColorSequenceKeypoint.new(t, g(top)),
        ColorSequenceKeypoint.new(math.min(t + 0.001, 0.998), g(MID)),
        ColorSequenceKeypoint.new(math.max(1 - t - 0.001, 0.002), g(MID)),
        ColorSequenceKeypoint.new(1 - t, g(bot)),
        ColorSequenceKeypoint.new(1, g(bot)),
    })
end

local function Shade(ctx, inst, inset, px)
    px = px or 2
    local grad = inst:FindFirstChildOfClass("UIGradient")
    local function paint()
        local h = inst.AbsoluteSize.Y
        if h <= 0 then
            h = inst.Size.Y.Scale == 0 and inst.Size.Y.Offset or 0
            if h <= 0 then h = 28 end
        end
        local t = math.clamp(px / h, 0.004, 0.2)
        local seq = BevelSeq(t, inset)
        if grad then
            grad.Color = seq
        end
        return seq
    end
    if grad then
        ctx:Set(grad, "Rotation", 90)
        ctx:Set(grad, "Color", paint())
    else
        grad = ctx:New("UIGradient", { Rotation = 90, Color = paint() }, inst)
    end
    ctx:Connect(inst:GetPropertyChangedSignal("AbsoluteSize"), paint)
end

local function Shadowed(ctx, label)
    ctx:Set(label, "TextStrokeColor3", SHADOW)
    ctx:Set(label, "TextStrokeTransparency", 0.35)
end

local function Label(ctx, parent, props)
    local base = {
        BackgroundTransparency = 1, Font = PIXEL, TextSize = 12, Text = "", Active = false,
        TextColor3 = WHITE, TextStrokeColor3 = SHADOW, TextStrokeTransparency = 0.35,
        ZIndex = (parent.ZIndex or 1) + 2,
    }
    for k, v in pairs(props) do base[k] = v end
    return ctx:New("TextLabel", base, parent)
end

local function StoneButton(ctx, btn, base)
    if base then ctx:Set(btn, "BackgroundColor3", base) end
    ctx:Set(btn, "AutoButtonColor", false)
    Outline(ctx, btn, BLACK, 1)
    Shade(ctx, btn, false, 2)
    Shadowed(ctx, btn)
end

local Skin = {}

Skin.Window = function(p, ctx, env)
    local P = env.Pal
    local root = p.Root

    if p.Stroke then ctx:Set(p.Stroke, "Thickness", 2) end
    Shade(ctx, root, false, 3)

    ctx:Set(p.Title, "TextSize", 14)
    Shadowed(ctx, p.Title)

    StoneButton(ctx, p.Close, Rgb(176, 58, 46))
    StoneButton(ctx, p.Minimize, P.BgControl)
    StoneButton(ctx, p.Destroy, Rgb(120, 32, 28))
    for _, b in ipairs({ p.Close, p.Minimize, p.Destroy }) do
        ctx:Set(b, "TextColor3", WHITE)
        ctx:Set(b, "TextSize", 13)
    end

    -- The tab list and the content area ARE the panels: they get a dark sunken
    -- background directly instead of extra frames laid underneath them.
    for _, box in ipairs({ p.Tabs, p.Content }) do
        ctx:Set(box, "BackgroundColor3", P.BgPanel)
        ctx:Set(box, "BackgroundTransparency", 0)
        Outline(ctx, box, BLACK, 1)
        Shade(ctx, box, true, 2)
        ctx:New("UIPadding", {
            PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4),
            PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
        }, box)
    end

    -- Mini menu button: the whole thing stays a circle (frame + image) so it matches the round icon.
    local toggle, icon = p.Toggle, p.ToggleIcon
    ctx:Set(toggle, "BackgroundColor3", Rgb(150, 150, 150))
    local tc = toggle:FindFirstChildOfClass("UICorner")
    if tc then ctx:Set(tc, "CornerRadius", UDim.new(1, 0)) end
    Outline(ctx, toggle, BLACK, 2)
    if icon then
        ctx:Set(icon, "AnchorPoint", Vector2.new(0.5, 0.5))
        ctx:Set(icon, "Position", UDim2.new(0.5, 0, 0.5, 0))
        ctx:Set(icon, "Size", UDim2.new(1, -8, 1, -8))
        local ic = icon:FindFirstChildOfClass("UICorner")
        if ic then ctx:Set(ic, "CornerRadius", UDim.new(1, 0)) end
    end
end

Skin.Tab = function(p, ctx, env)
    local btn = p.Root
    Outline(ctx, btn, BLACK, 1)
    Shade(ctx, btn, false, 2)
    Shadowed(ctx, btn)
    if not p.secondary then ctx:Set(btn, "Size", UDim2.new(1, -4, 0, 30)) end
end

-- The Track itself becomes the ON/OFF block (the library already tints it ON/OFF).
Skin.Switch = function(p, ctx, env)
    local P = env.Pal
    local track = p.Track
    ctx:Set(p.Ball, "Visible", false)

    local pos, size = track.Position, track.Size
    local right = pos.X.Offset + size.X.Offset
    ctx:Set(track, "Size", UDim2.new(0, 54, 0, 24))
    ctx:Set(track, "Position", UDim2.new(pos.X.Scale, right - 54, 0.5, -12))
    Outline(ctx, track, BLACK, 1)
    Shade(ctx, track, false, 2)

    local txt = Label(ctx, track, {
        Size = UDim2.new(1, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = track.ZIndex + 2,
    })
    local function paint(on) txt.Text = on and "ON" or "OFF" end
    paint(p.state)
    ctx:Listen(p, paint)
end

Skin.Button = function(p, ctx, env)
    local P = env.Pal
    local b = p.Button
    Outline(ctx, b, BLACK, 1)
    Shade(ctx, b, false, 2)
    Shadowed(ctx, b)
    ctx:Connect(b.MouseEnter, function() b.BackgroundColor3 = P.Hover end)
    ctx:Connect(b.MouseLeave, function() b.BackgroundColor3 = P.BgControl end)
end

Skin.TextBox = function(p, ctx, env)
    local P = env.Pal
    local input = p.Input
    ctx:Set(input, "BackgroundColor3", BLACK)
    ctx:Set(input, "TextColor3", P.TextMain)
    ctx:Set(input, "TextXAlignment", Enum.TextXAlignment.Left)
    Outline(ctx, input, Rgb(160, 160, 160), 1)
    local pad = input:FindFirstChildOfClass("UIPadding")
    if not pad then ctx:New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 4) }, input) end
    local stroke = Stroke(input)
    if stroke then
        ctx:Connect(input.Focused, function() stroke.Color = WHITE end)
        ctx:Connect(input.FocusLost, function() stroke.Color = Rgb(160, 160, 160) end)
    end
end

Skin.Dropdown = function(p, ctx, env)
    local P = env.Pal
    local b = p.Button
    Outline(ctx, b, BLACK, 1)
    Shade(ctx, b, false, 2)
    Shadowed(ctx, b)
    ctx:Connect(b.MouseEnter, function() b.BackgroundColor3 = P.Hover end)
    ctx:Connect(b.MouseLeave, function() b.BackgroundColor3 = P.BgControl end)

    if not p.secondary then
        local pad = b:FindFirstChildOfClass("UIPadding")
        local pr = pad and pad.PaddingRight.Offset or 0
        Label(ctx, b, {
            Text = "v", Size = UDim2.new(0, 8, 1, 0), AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, pr, 0, 0), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 11,
            ZIndex = b.ZIndex + 3,
        })
    end
    Outline(ctx, p.List, BLACK, 2)
end

Skin.Option = function(p, ctx, env)
    local btn = p.Root
    Shadowed(ctx, btn)
    if p.multi then
        ctx:Set(p.Box, "BackgroundColor3", BLACK)
        Outline(ctx, p.Box, Rgb(170, 170, 170), 1)
        ctx:Set(p.Tick, "Text", "x")
        ctx:Set(p.Tick, "Font", PIXEL)
    end
end

-- Slider: same layout as the default Cyber slider (bar + coloured fill + knob),
-- just squared off and recoloured. The dragged side now shows the fill colour.
Skin.Slider = function(p, ctx, env)
    local P = env.Pal
    local bar = p.Bar
    local pos = bar.Position

    ctx:Set(bar, "BackgroundColor3", BLACK)
    ctx:Set(bar, "Size", UDim2.new(bar.Size.X.Scale, bar.Size.X.Offset, 0, 12))
    ctx:Set(bar, "Position", UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset - 3))
    Outline(ctx, bar, EDGE, 1)

    local fillColor = Lit(P.AccentDark, 0.12)
    ctx:Set(p.Fill, "Visible", true)
    ctx:Set(p.Fill, "BackgroundColor3", fillColor)
    local fg = p.Fill:FindFirstChildOfClass("UIGradient")
    if fg then
        ctx:Set(fg, "Rotation", 90)
        ctx:Set(fg, "Color", BevelSeq(0.18, false))
    else
        ctx:New("UIGradient", { Rotation = 90, Color = BevelSeq(0.18, false) }, p.Fill)
    end

    ctx:Set(p.Knob, "BackgroundColor3", Rgb(176, 176, 176))
    local ks = Stroke(p.Knob)
    if ks then ctx:Set(ks, "Color", BLACK) end
    Shade(ctx, p.Knob, false, 2)

    ctx:Set(p.Pill, "BackgroundTransparency", 1)
    local ps = Stroke(p.Pill)
    if ps then ctx:Set(ps, "Transparency", 1) end
    Shadowed(ctx, p.Value)
    Shadowed(ctx, p.Label)
end

Skin.Section = function(p, ctx, env)
    local P = env.Pal
    ctx:Set(p.Bar, "Visible", false)
    ctx:Set(p.Chip, "BackgroundTransparency", 1)
    ctx:Set(p.Arrow, "Visible", false)
    Outline(ctx, p.Header, BLACK, 1)
    Shade(ctx, p.Header, false, 2)
    Shadowed(ctx, p.Title)

    local glyph = Label(ctx, p.Header, {
        Size = UDim2.new(0, 18, 1, 0), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0),
        TextXAlignment = Enum.TextXAlignment.Center, TextSize = 14, ZIndex = p.Header.ZIndex + 3,
    })
    local function paint(open)
        glyph.Text = open and "-" or "+"
        glyph.TextColor3 = open and P.Accent or WHITE
    end
    paint(p.open)
    ctx:Listen(p, paint)
end

Skin.Panel = function(p, ctx, env)
    local P = env.Pal
    Shade(ctx, p.Root, false, 3)
    local ps = Stroke(p.Root)
    if ps then ctx:Set(ps, "Thickness", 1) end
    ctx:Set(p.Handle, "BackgroundColor3", P.BgControl)
    ctx:Set(p.Handle, "TextColor3", WHITE)
    local hs = Stroke(p.Handle)
    if hs then ctx:Set(hs, "Thickness", 1) end
    Shade(ctx, p.Handle, false, 2)
    Shadowed(ctx, p.Handle)
end

Skin.Notify = function(p, ctx, env)
    if p.Stroke then ctx:Set(p.Stroke, "Thickness", 2) end
    Shadowed(ctx, p.Title)
    Shadowed(ctx, p.Content)
end

return {
    Name = "Minecraft",
    Description = "Blocky Minecraft-style GUI: stone bevelled buttons, ON/OFF blocks, pixel font, square corners.",

    Colors = {
        Accent      = Rgb(255, 255, 85),
        AccentDark  = Rgb(70, 150, 45),
        BgMain      = Rgb(58, 58, 58),
        BgPanel     = Rgb(36, 36, 36),
        BgControl   = Rgb(122, 122, 122),
        BgTab       = Rgb(108, 108, 108),
        BgTabOn     = Rgb(148, 148, 148),
        BgOff       = Rgb(84, 84, 84),
        Stroke      = Rgb(16, 16, 16),
        TextMain    = Rgb(240, 240, 240),
        TextDim     = Rgb(170, 170, 170),
        TextSub     = Rgb(214, 214, 214),
        StrokeSoft  = Rgb(26, 26, 26),
        Hover       = Rgb(135, 135, 175),
        Press       = Rgb(40, 40, 40),
        Scroll      = Rgb(139, 139, 139),
        Placeholder = Rgb(128, 128, 128),
        NotifText   = Rgb(198, 198, 198),
    },

    Fonts = { Regular = PIXEL, Medium = PIXEL, Bold = PIXEL },
    CornerScale = 0,

    Skin = Skin,
}

end)())

-- ============================================================
-- DOORS themes: "Doors - The Hotel" và "Doors - The Mines"
-- ============================================================
local function BuildDoorsTheme(S)
    local Rgb   = Color3.fromRGB
    local BLACK = Color3.new(0, 0, 0)
    local WHITE = Color3.new(1, 1, 1)

    local function StrokeOf(inst) return inst:FindFirstChildOfClass("UIStroke") end

    local function Outline(ctx, inst, color, thickness, transparency)
        local s = StrokeOf(inst)
        if s then
            ctx:Set(s, "Color", color)
            ctx:Set(s, "Thickness", thickness or 1)
            ctx:Set(s, "Transparency", transparency or 0)
        else
            ctx:New("UIStroke", {
                Color = color, Thickness = thickness or 1, Transparency = transparency or 0,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }, inst)
        end
    end

    -- Ánh đèn: gradient dọc nhân với màu nền (sáng ở trên, tối dần xuống dưới).
    local function Lamp(ctx, inst, top, bottom)
        local seq = ColorSequence.new(top, bottom)
        local g = inst:FindFirstChildOfClass("UIGradient")
        if g then
            ctx:Set(g, "Rotation", 90)
            ctx:Set(g, "Color", seq)
        else
            ctx:New("UIGradient", { Rotation = 90, Color = seq }, inst)
        end
    end

    local function Shadow(ctx, label)
        if not label then return end
        ctx:Set(label, "TextStrokeColor3", BLACK)
        ctx:Set(label, "TextStrokeTransparency", S.textShadow)
    end

    local function Hover(ctx, btn, normal, over)
        ctx:Connect(btn.MouseEnter, function() btn.BackgroundColor3 = over end)
        ctx:Connect(btn.MouseLeave, function() btn.BackgroundColor3 = normal end)
    end

    local function AccentBar(ctx, parent, color)
        ctx:New("Frame", {
            Name = "DoorsBar", Size = UDim2.new(0, 3, 1, -8), Position = UDim2.new(0, 0, 0, 4),
            BackgroundColor3 = color, Active = false, ZIndex = (parent.ZIndex or 1) + 1,
        }, parent)
    end

    local Skin = {}

    Skin.Window = function(p, ctx, env)
        local P = env.Pal
        local root = p.Root

        if p.Stroke then ctx:Set(p.Stroke, "Thickness", 2) end
        Lamp(ctx, root, S.rootTop, S.rootBot)

        -- Khung trong (như khung cửa / khung tranh).
        local inner = ctx:New("Frame", {
            Name = "DoorsFrame", BackgroundTransparency = 1, Active = false,
            Size = UDim2.new(1, -10, 1, -10), Position = UDim2.new(0, 5, 0, 5),
            ZIndex = root.ZIndex + 1,
        }, root)
        ctx:New("UICorner", { CornerRadius = UDim.new(0, S.innerRadius) }, inner)
        ctx:New("UIStroke", {
            Color = P.Stroke, Thickness = 1, Transparency = 0.15,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, inner)

        -- Đường kẻ dưới thanh tiêu đề.
        if S.hazard then
            -- Vạch vàng-đen cảnh báo (The Mines).
            local strip = ctx:New("Frame", {
                Name = "DoorsHazard", BackgroundColor3 = WHITE, Active = false,
                Size = UDim2.new(1, -24, 0, 3), Position = UDim2.new(0, 12, 0, 40),
                ZIndex = root.ZIndex + 1,
            }, root)
            local n, pts = 9, {}
            for i = 0, n - 1 do
                local c = (i % 2 == 0) and P.Accent or Rgb(20, 22, 26)
                table.insert(pts, ColorSequenceKeypoint.new(i == 0 and 0 or (i / n + 0.0005), c))
                table.insert(pts, ColorSequenceKeypoint.new(i == n - 1 and 1 or ((i + 1) / n - 0.0005), c))
            end
            ctx:New("UIGradient", { Rotation = 45, Color = ColorSequence.new(pts) }, strip)
        else
            -- Đường chỉ vàng đồng mờ dần hai đầu (The Hotel).
            local rule = ctx:New("Frame", {
                Name = "DoorsRule", BackgroundColor3 = P.Accent, BackgroundTransparency = 0.2, Active = false,
                Size = UDim2.new(1, -24, 0, 1), Position = UDim2.new(0, 12, 0, 41),
                ZIndex = root.ZIndex + 1,
            }, root)
            ctx:New("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0),
                    NumberSequenceKeypoint.new(0.88, 0), NumberSequenceKeypoint.new(1, 1),
                }),
            }, rule)
        end

        -- Tiêu đề.
        ctx:Set(p.Title, "TextSize", S.titleSize)
        Shadow(ctx, p.Title)
        local t = p.Title.Text
        if type(t) == "string" and string.find(t, "🔮", 1, true) then
            ctx:Set(p.Title, "Text", (string.gsub(t, "🔮", S.emoji)))
        end

        -- Nút đầu cửa sổ.
        local function HeaderBtn(b, base, edge)
            ctx:Set(b, "BackgroundColor3", base)
            ctx:Set(b, "AutoButtonColor", false)
            ctx:Set(b, "TextColor3", S.headerText)
            ctx:Set(b, "TextSize", 14)
            Outline(ctx, b, edge, 1)
            Lamp(ctx, b, S.btnTop, S.btnBot)
            Hover(ctx, b, base, base:Lerp(WHITE, 0.2))
        end
        HeaderBtn(p.Close, S.closeCol, S.closeEdge)
        HeaderBtn(p.Minimize, P.BgControl, P.Stroke)
        HeaderBtn(p.Destroy, S.destroyCol, S.closeEdge)

        -- Danh sách tab và vùng nội dung: hai khung chìm.
        for _, box in ipairs({ p.Tabs, p.Content }) do
            ctx:Set(box, "BackgroundColor3", P.BgPanel)
            ctx:Set(box, "BackgroundTransparency", 0.08)
            Outline(ctx, box, P.StrokeSoft, 1)
            ctx:New("UICorner", { CornerRadius = UDim.new(0, S.panelRadius) }, box)
            ctx:New("UIPadding", {
                PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4),
                PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
            }, box)
        end

        -- Nút menu nhỏ (mobile).
        if p.Toggle then
            ctx:Set(p.Toggle, "BackgroundColor3", P.BgPanel)
            Outline(ctx, p.Toggle, P.Accent, 2)
        end
    end

    Skin.Tab = function(p, ctx, env)
        local P = env.Pal
        local btn = p.Root
        Outline(ctx, btn, P.StrokeSoft, 1)
        Lamp(ctx, btn, S.btnTop, S.btnBot)
        Shadow(ctx, btn)
    end

    Skin.Switch = function(p, ctx, env)
        local P = env.Pal
        local track = p.Track
        Outline(ctx, track, P.Stroke, 1)

        if S.blockSwitch then
            -- Công tắc vuông có chữ ON/OFF (The Mines).
            ctx:Set(p.Ball, "Visible", false)
            local pos, size = track.Position, track.Size
            local right = pos.X.Offset + size.X.Offset
            ctx:Set(track, "Size", UDim2.new(0, 44, 0, 20))
            ctx:Set(track, "Position", UDim2.new(pos.X.Scale, right - 44, 0.5, -10))
            Lamp(ctx, track, S.btnTop, S.btnBot)

            local txt = ctx:New("TextLabel", {
                BackgroundTransparency = 1, Active = false, Text = "", Size = UDim2.new(1, 0, 1, 0),
                Font = S.fonts.Bold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center,
                TextColor3 = WHITE, ZIndex = track.ZIndex + 2,
            }, track)
            local function paint(on)
                txt.Text = on and "ON" or "OFF"
                txt.TextColor3 = on and Rgb(22, 24, 28) or P.TextDim
            end
            paint(p.state)
            ctx:Listen(p, paint)
        else
            -- Công tắc đèn đồng (The Hotel).
            ctx:Set(p.Ball, "BackgroundColor3", S.knob)
            local bs = StrokeOf(p.Ball)
            if bs then ctx:Set(bs, "Color", P.Stroke) end
        end
    end

    Skin.Button = function(p, ctx, env)
        local P = env.Pal
        local b = p.Button
        Outline(ctx, b, P.Stroke, 1)
        Lamp(ctx, b, S.btnTop, S.btnBot)
        Shadow(ctx, b)
        Hover(ctx, b, P.BgControl, P.Hover)
        if S.accentBar then AccentBar(ctx, b, P.Accent) end
    end

    Skin.TextBox = function(p, ctx, env)
        local P = env.Pal
        local input = p.Input
        ctx:Set(input, "BackgroundColor3", P.Press)
        ctx:Set(input, "TextColor3", P.TextMain)
        Outline(ctx, input, P.Stroke, 1)
        local stroke = StrokeOf(input)
        if stroke then
            ctx:Connect(input.Focused, function() stroke.Color = P.Accent end)
            ctx:Connect(input.FocusLost, function() stroke.Color = P.Stroke end)
        end
    end

    Skin.Dropdown = function(p, ctx, env)
        local P = env.Pal
        local b = p.Button
        Outline(ctx, b, P.Stroke, 1)
        Lamp(ctx, b, S.btnTop, S.btnBot)
        Shadow(ctx, b)
        Hover(ctx, b, P.BgControl, P.Hover)
        if p.List then Outline(ctx, p.List, P.Accent, 1) end
    end

    Skin.Option = function(p, ctx, env)
        local P = env.Pal
        Shadow(ctx, p.Root)
        if p.multi and p.Box then Outline(ctx, p.Box, P.Accent, 1) end
    end

    Skin.Slider = function(p, ctx, env)
        local P = env.Pal
        Outline(ctx, p.Bar, P.Stroke, 1)
        if p.Fill then
            ctx:Set(p.Fill, "Visible", true)
            ctx:Set(p.Fill, "BackgroundColor3", P.AccentDark)
        end
        if p.Knob then
            ctx:Set(p.Knob, "BackgroundColor3", S.knob)
            Outline(ctx, p.Knob, P.Accent, 2)
        end
        Shadow(ctx, p.Value)
        Shadow(ctx, p.Label)
    end

    Skin.Section = function(p, ctx, env)
        local P = env.Pal
        Outline(ctx, p.Header, P.Stroke, 1)
        Lamp(ctx, p.Header, S.btnTop, S.btnBot)
        ctx:Set(p.Title, "TextColor3", P.Accent)
        Shadow(ctx, p.Title)
    end

    Skin.Panel = function(p, ctx, env)
        local P = env.Pal
        Lamp(ctx, p.Root, S.rootTop, S.rootBot)
        local ps = StrokeOf(p.Root)
        if ps then ctx:Set(ps, "Thickness", 2) end
        ctx:Set(p.Handle, "BackgroundColor3", P.BgControl)
        ctx:Set(p.Handle, "TextColor3", P.Accent)
        Outline(ctx, p.Handle, P.Stroke, 1)
        Lamp(ctx, p.Handle, S.btnTop, S.btnBot)
    end

    Skin.Notify = function(p, ctx, env)
        if p.Stroke then ctx:Set(p.Stroke, "Thickness", 2) end
        Shadow(ctx, p.Title)
        Shadow(ctx, p.Content)
    end

    return {
        Name = S.name,
        Description = S.desc,
        Colors = S.colors,
        Fonts = S.fonts,
        CornerScale = S.cornerScale,
        NoRainbow = true,
        Skin = Skin,
    }
end

do
    local Rgb = Color3.fromRGB

    -- THE HOTEL: gỗ gụ tối, đồng thau vàng, chữ màu kem. Ấm và cổ điển.
    RegisterTheme(BuildDoorsTheme({
        name = "Doors - The Hotel",
        desc = "DOORS Floor 1: gỗ gụ tối, đồng thau vàng, ánh đèn ấm của khách sạn.",
        emoji = "🚪",
        fonts = { Regular = Enum.Font.Oswald, Medium = Enum.Font.Oswald, Bold = Enum.Font.Oswald },
        cornerScale = 0.7, innerRadius = 6, panelRadius = 5, titleSize = 15, textShadow = 0.55,
        rootTop = Rgb(255, 247, 232), rootBot = Rgb(190, 174, 154),
        btnTop = Rgb(255, 250, 240), btnBot = Rgb(198, 184, 166),
        knob = Rgb(246, 232, 200),
        closeCol = Rgb(132, 42, 34), closeEdge = Rgb(214, 170, 92), destroyCol = Rgb(86, 26, 24),
        headerText = Rgb(246, 232, 200),
        hazard = false, blockSwitch = false, accentBar = false,
        colors = {
            Accent      = Rgb(227, 184, 98),
            AccentDark  = Rgb(168, 126, 52),
            BgMain      = Rgb(27, 20, 16),
            BgPanel     = Rgb(38, 28, 21),
            BgControl   = Rgb(62, 46, 34),
            BgTab       = Rgb(50, 37, 28),
            BgTabOn     = Rgb(86, 62, 40),
            BgOff       = Rgb(46, 35, 29),
            Stroke      = Rgb(112, 82, 48),
            TextMain    = Rgb(240, 228, 204),
            TextDim     = Rgb(168, 150, 122),
            TextSub     = Rgb(214, 198, 168),
            StrokeSoft  = Rgb(72, 53, 37),
            Hover       = Rgb(94, 69, 44),
            Press       = Rgb(34, 25, 19),
            Scroll      = Rgb(150, 112, 64),
            Placeholder = Rgb(122, 106, 86),
            NotifText   = Rgb(200, 184, 156),
        },
    }))

    -- THE MINES: đá xanh xám lạnh, đèn hầm lò vàng cam, vạch cảnh báo. Vuông vức, công nghiệp.
    RegisterTheme(BuildDoorsTheme({
        name = "Doors - The Mines",
        desc = "DOORS Floor 2: đá hầm mỏ xanh xám, đèn vàng cam, vạch cảnh báo công nghiệp.",
        emoji = "🔦",
        fonts = { Regular = Enum.Font.RobotoCondensed, Medium = Enum.Font.RobotoCondensed, Bold = Enum.Font.Oswald },
        cornerScale = 0.25, innerRadius = 2, panelRadius = 2, titleSize = 15, textShadow = 0.4,
        rootTop = Rgb(236, 244, 255), rootBot = Rgb(168, 180, 196),
        btnTop = Rgb(240, 247, 255), btnBot = Rgb(178, 190, 204),
        knob = Rgb(214, 222, 232),
        closeCol = Rgb(158, 52, 38), closeEdge = Rgb(255, 181, 36), destroyCol = Rgb(98, 30, 26),
        headerText = Rgb(236, 242, 248),
        hazard = true, blockSwitch = true, accentBar = true,
        colors = {
            Accent      = Rgb(255, 181, 36),
            AccentDark  = Rgb(204, 128, 20),
            BgMain      = Rgb(20, 24, 29),
            BgPanel     = Rgb(28, 33, 40),
            BgControl   = Rgb(45, 53, 63),
            BgTab       = Rgb(36, 43, 52),
            BgTabOn     = Rgb(60, 70, 83),
            BgOff       = Rgb(34, 40, 48),
            Stroke      = Rgb(88, 102, 118),
            TextMain    = Rgb(226, 232, 238),
            TextDim     = Rgb(134, 147, 160),
            TextSub     = Rgb(190, 200, 210),
            StrokeSoft  = Rgb(52, 62, 74),
            Hover       = Rgb(68, 81, 96),
            Press       = Rgb(24, 28, 34),
            Scroll      = Rgb(110, 124, 140),
            Placeholder = Rgb(96, 108, 120),
            NotifText   = Rgb(168, 180, 192),
        },
    }))
end

do
    ApplyTheme("Cyber", true, true)
end

local STRINGS = {
    en = {
        n_info = "Notice", n_success = "Success", n_warning = "Warning", n_error = "Error",
        sec_shader = "GRAPHICS", shader_off = "Off", sec_lang = "LANGUAGE", sec_startup = "STARTUP", intro_anim = "Intro animation",
        sec_border = "MENU BORDER", rainbow = "Rainbow",
        sec_bg = "MENU BACKGROUND", tile_icon = "Mini menu", tile_plain = "Plain",
        id_ph = "Image ID + Enter", bg_title = "Background", bg_invalid = "Invalid image ID",
        sec_info = "INFO", sec_theme = "THEME", sec_size = "UI SIZE", sec_title = "SECONDARY", shader_label = "Shader", shader_intensity = "Intensity", shader_tab = "Graphics", md_none = "None", md_count = "%d selected", intro_s1 = "Setting up...", intro_s2 = "Connecting to server...", intro_s3 = "Downloading data...", intro_s4 = "Verifying...", intro_s5 = "Building interface...", intro_s6 = "Ready!",
        f_userid = "User ID", f_age = "Account age", f_plan = "Plan", f_team = "Team",
        f_hp = "Health", f_speed = "Walk speed", f_jump = "Jump power", f_pos = "Position",
        f_ping = "Ping", f_fps = "FPS",
        days = "%d days", premium = "Premium", standard = "Standard", no_team = "None",
        copy_title = "Copy", copy_done = "Copied: %s", copy_unsupported = "Executor doesn't support clipboard",
        confirm_title = "⚠️ Confirm Delete",
        confirm_body = "Are you sure you want to\nCOMPLETELY DELETE this menu?",
        confirm_yes = "Confirm Delete", confirm_no = "Cancel",
        err_nowrite = "Executor doesn't support writefile", err_encode = "Couldn't encode config",
        err_noread = "Executor doesn't support readfile", err_nofile = "Config file not found",
        err_badfile = "Config file is corrupted",
    },
    vi = {
        n_info = "Thông Báo", n_success = "Thành Công", n_warning = "Cảnh Báo", n_error = "Lỗi",
        sec_shader = "ĐỒ HỌA", shader_off = "Tắt", sec_lang = "NGÔN NGỮ", sec_startup = "KHỞI ĐỘNG", intro_anim = "Hoạt ảnh mở đầu",
        sec_border = "VIỀN MENU", rainbow = "Cầu vồng",
        sec_bg = "NỀN MENU", tile_icon = "Menu nhỏ", tile_plain = "Trơn",
        id_ph = "ID ảnh + Enter", bg_title = "Hình nền", bg_invalid = "ID ảnh không hợp lệ",
        sec_info = "THÔNG TIN", sec_theme = "GIAO DIỆN", sec_size = "KÍCH THƯỚC UI", sec_title = "PHỤ", shader_label = "Shader", shader_intensity = "Cường độ", shader_tab = "Đồ họa", md_none = "Chưa chọn", md_count = "Đã chọn %d", intro_s1 = "Đang thiết lập...", intro_s2 = "Đang kết nối máy chủ...", intro_s3 = "Đang tải dữ liệu...", intro_s4 = "Đang xác thực...", intro_s5 = "Đang khởi tạo giao diện...", intro_s6 = "Hoàn tất!",
        f_userid = "User ID", f_age = "Tuổi tài khoản", f_plan = "Gói", f_team = "Đội",
        f_hp = "Máu", f_speed = "Tốc độ chạy", f_jump = "Sức nhảy", f_pos = "Vị trí",
        f_ping = "Ping", f_fps = "FPS",
        days = "%d ngày", premium = "Premium", standard = "Thường", no_team = "Không có",
        copy_title = "Sao chép", copy_done = "Đã sao chép: %s", copy_unsupported = "Executor không hỗ trợ clipboard",
        confirm_title = "⚠️ Xác Nhận Xóa",
        confirm_body = "Bạn có chắc chắn muốn\nXÓA HOÀN TOÀN menu này không?",
        confirm_yes = "Xác Nhận Xóa", confirm_no = "Hủy Bỏ",
        err_nowrite = "Executor không hỗ trợ writefile", err_encode = "Không thể mã hóa cấu hình",
        err_noread = "Executor không hỗ trợ readfile", err_nofile = "Không tìm thấy file cấu hình",
        err_badfile = "File cấu hình bị lỗi",
    },
}

local function L(key, ...)
    local pack = STRINGS[Settings.Language] or STRINGS.en
    local str = pack[key] or STRINGS.en[key] or key
    if select("#", ...) > 0 then
        local ok, out = pcall(string.format, str, ...)
        if ok then return out end
    end
    return str
end

local langHooks = {}
local function OnLang(owner, fn, jan)
    SafeCall(fn)
    local entry = { owner = owner, fn = fn }
    table.insert(langHooks, entry)
    if jan then

        jan:Add(function()
            local i = table.find(langHooks, entry)
            if i then table.remove(langHooks, i) end
        end)
    end
end

local langListeners = {}

local function SetLanguage(code)
    if code ~= "en" and code ~= "vi" then return end
    Settings.Language = code
    SaveSettings()
    for i = #langHooks, 1, -1 do
        local h = langHooks[i]
        if not h.owner or not h.owner.Parent then
            table.remove(langHooks, i)
        else
            SafeCall(h.fn)
        end
    end
    for _, entry in ipairs(table.clone(langListeners)) do
        SafeCall(entry.fn, code)
    end
end

local function GetGuiRoot()
    local okHui, hui = pcall(function()
        if type(gethui) == "function" then return gethui() end
        return nil
    end)
    if okHui and hui then return hui end
    local okCg, cg = pcall(function() return game:GetService("CoreGui") end)
    if okCg and cg then return cg end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function ParentGui(gui)
    local ok = pcall(function() gui.Parent = GetGuiRoot() end)
    if not ok or not gui.Parent then
        gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    end
end

local function GetViewport()
    local cam = workspace.CurrentCamera
    if cam then
        local s = cam.ViewportSize
        if s.X > 0 and s.Y > 0 then return s end
    end
    return Vector2.new(800, 600)
end

local function ClampToScreen(target, gui)
    local guiSize = gui.AbsoluteSize
    if guiSize.X <= 0 or guiSize.Y <= 0 then return end
    local pos  = target.Position
    local size = target.AbsoluteSize
    local px = pos.X.Scale * guiSize.X + pos.X.Offset
    local py = pos.Y.Scale * guiSize.Y + pos.Y.Offset
    local keep = 40
    local cx = math.clamp(px, keep - size.X, guiSize.X - keep)
    local cy = math.clamp(py, 0, guiSize.Y - keep)
    target.Position = UDim2.new(
        pos.X.Scale, math.floor(pos.X.Offset + (cx - px)),
        pos.Y.Scale, math.floor(pos.Y.Offset + (cy - py))
    )
end

local function NormalizeSoundId(id)
    if type(id) == "number" then
        return "rbxassetid://" .. tostring(id)
    end
    if type(id) == "string" and id ~= "" then
        if id:match("^%d+$") then
            return "rbxassetid://" .. id
        end
        return id
    end
    return nil
end

local function PlayNotifySound(customId)
    libJan:Spawn(function()
        local ids = {}
        local custom = NormalizeSoundId(customId)
        if custom then table.insert(ids, custom) end
        for _, id in ipairs(DEFAULT_SOUNDS) do
            if id ~= custom then table.insert(ids, id) end
        end

        for _, id in ipairs(ids) do
            local snd = Instance.new("Sound")
            snd.Name = "CyberVibe_NotifySound"
            snd.SoundId = id
            snd.Volume = 0.6
            snd.Looped = false
            snd.Parent = SoundService
            libJan:Add(snd)

            pcall(function() ContentProvider:PreloadAsync({ snd }) end)

            local waited = 0
            while not snd.IsLoaded and waited < 2 do
                task.wait(0.05)
                waited = waited + 0.05
            end

            if snd.IsLoaded and snd.TimeLength > 0 then
                snd:Play()
                libJan:Delay(snd.TimeLength + 1, function()
                    libJan:Remove(snd)
                    if snd and snd.Parent then snd:Destroy() end
                end)
                return
            end

            libJan:Remove(snd)
            snd:Destroy()
        end
    end)
end

local NOTIF_W = 220

local NotifyScaleValue = 1
local function SetNotifyScale(v)
    NotifyScaleValue = v
    if NotifyGui then
        local c = NotifyGui:FindFirstChild("Container")
        local us = c and c:FindFirstChildOfClass("UIScale")
        if us then us.Scale = v end
    end
end

local function EnsureNotifyGui()
    if NotifyGui and NotifyGui.Parent then return NotifyGui end

    NotifyGui = New("ScreenGui", {
        Name = "CyberVibe_Notifications_" .. math.random(10000, 99999),
        ResetOnSpawn = false,
        DisplayOrder = 999999,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Global
    })

    local Container = New("Frame", {
        Name = "Container",
        Size = UDim2.new(0, NOTIF_W, 0, 0),
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 40),
        BackgroundTransparency = 1
    }, NotifyGui)
    New("UIScale", { Scale = NotifyScaleValue }, Container)

    New("UIListLayout", {
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Right
    }, Container)

    ParentGui(NotifyGui)
    Themes.roots[NotifyGui] = true
    return NotifyGui
end

local IntroPlayer = nil
local INTRO_URL = "https://raw.githubusercontent.com/congkun432-ops/CongSkibidiHub/refs/heads/main/intro"

function Library:SetIntro(fn)
    IntroPlayer = type(fn) == "function" and fn or nil
end

function Library:LoadIntro(source)
    local ok, fn = pcall(function()
        local code
        if type(isfile) == "function" and type(readfile) == "function" and isfile(source) then
            code = readfile(source)
        else
            code = game:HttpGet(source)
        end
        return loadstring(code)()
    end)
    if ok and type(fn) == "function" then
        IntroPlayer = fn
        return true
    end
    warn("[CyberVibe] Could not load intro: " .. tostring(fn))
    return false
end

local function PlayIntro(title, subtitle)
    if not IntroPlayer then return end
    local ok, err = pcall(IntroPlayer, {
        New = New, Corner = Corner, Stroke = Stroke, Tween = Tween,
        ParentGui = ParentGui, GetViewport = GetViewport,
        Colors = {
            ACCENT = ACCENT, BG_CONTROL = BG_CONTROL, BG_OFF = BG_OFF,
            TEXT_MAIN = TEXT_MAIN, TEXT_DIM = TEXT_DIM, WHITE = WHITE,
        },
        Title = title, Subtitle = subtitle,
        Steps = { L("intro_s1"), L("intro_s2"), L("intro_s3"), L("intro_s4"), L("intro_s5"), L("intro_s6") },
    })
    if not ok then warn("[CyberVibe] Intro: " .. tostring(err)) end
end

function Library:Notify(config)
    if type(config) ~= "table" then
        config = { Content = tostring(config or "") }
    end

    local typeKey  = config.Type or config.type
    local typeInfo = typeKey and NOTIFY_TYPES[string.lower(tostring(typeKey))] or nil

    local Title    = config.Title or config.title or (typeInfo and L(typeInfo.TitleKey)) or L("n_info")
    local Content  = config.Content or config.content or config.Message or config.message or ""
    local Duration = config.Duration or config.duration or 4
    local Accent   = config.Color or config.color or (typeInfo and typeInfo.Color) or ACCENT
    local Silent   = config.Silent or config.silent or false
    local SoundId  = config.SoundId or config.soundId

    if type(Duration) ~= "number" or Duration <= 0 then Duration = 4 end
    Content = tostring(Content)

    local gui       = EnsureNotifyGui()
    local Container = gui:FindFirstChild("Container")
    if not Container then return nil end

    if not Silent then
        local now = tick()
        if now - lastNotifySound > 0.25 then
            lastNotifySound = now
            PlayNotifySound(SoundId)
        end
    end

    notifySlot = notifySlot + 1

    local TEXT_X = 36
    local TEXT_W = NOTIF_W - TEXT_X - 10
    local contentHeight = 0
    if #Content > 0 then
        local ok, bounds = pcall(function()
            return TextService:GetTextSize(Content, 10, Enum.Font.GothamMedium, Vector2.new(TEXT_W, 1000))
        end)
        contentHeight = (ok and bounds) and math.max(12, bounds.Y) or 12
    end
    local totalHeight = math.max(34, 19 + contentHeight + 11)

    local Holder = New("Frame", {
        Name = "Holder",
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        LayoutOrder = notifySlot,
        ClipsDescendants = false
    }, Container)

    local Notif = New("Frame", {
        Name = "Notif",
        Size = UDim2.new(1, 0, 0, totalHeight),
        Position = UDim2.new(1, 260, 0, 0),
        BackgroundColor3 = BG_PANEL,
        BackgroundTransparency = 1,
        ZIndex = 2
    }, Holder)
    Corner(Notif, UDim.new(0, 9))

    local NotifStroke = Stroke(Notif, Accent, 1, 1)
    NotifStroke.ZIndex = 3

    local IconBadge = New("Frame", {
        Size = UDim2.new(0, 20, 0, 20),
        Position = UDim2.new(0, 9, 0, 7),
        BackgroundColor3 = Accent,
        BackgroundTransparency = 1,
        ZIndex = 3
    }, Notif)
    Corner(IconBadge, UDim.new(1, 0))

    local IconLbl = New("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = typeInfo and typeInfo.Icon or "•",
        TextColor3 = Accent,
        TextTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        ZIndex = 4
    }, IconBadge)

    local TitleLbl = New("TextLabel", {
        Size = UDim2.new(1, -(TEXT_X + 8), 0, 14),
        Position = UDim2.new(0, TEXT_X, 0, 4),
        BackgroundTransparency = 1,
        Text = Title,
        TextColor3 = TEXT_MAIN,
        TextTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 3
    }, Notif)

    local ContentLbl = New("TextLabel", {
        Size = UDim2.new(1, -(TEXT_X + 8), 0, contentHeight),
        Position = UDim2.new(0, TEXT_X, 0, 18),
        BackgroundTransparency = 1,
        Text = Content,
        TextColor3 = NOTIF_TEXT,
        TextTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        ZIndex = 3
    }, Notif)

    local BarTrack = New("Frame", {
        Size = UDim2.new(1, -20, 0, 2),
        Position = UDim2.new(0, 10, 1, -6),
        BackgroundColor3 = BG_OFF,
        BackgroundTransparency = 1,
        ZIndex = 3
    }, Notif)
    Corner(BarTrack, UDim.new(1, 0))

    local BarFill = New("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Accent,
        BackgroundTransparency = 1,
        ZIndex = 4
    }, BarTrack)
    Corner(BarFill, UDim.new(1, 0))
    Skin("Notify", {
        Root = Notif, Stroke = NotifStroke, Icon = IconBadge, IconLabel = IconLbl,
        Title = TitleLbl, Content = ContentLbl, BarTrack = BarTrack, BarFill = BarFill,
    })

    local slideIn  = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local fadeIn   = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local growInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

    local dismissed = false

    local function Dismiss()
        if dismissed then return end
        dismissed = true

        for i, fn in ipairs(activeNotifs) do
            if fn == Dismiss then
                table.remove(activeNotifs, i)
                break
            end
        end

        libJan:Spawn(function()
            if not Notif or not Notif.Parent then return end

            local outInfo = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            local outFade = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

            Tween(Notif, outInfo, { Position = UDim2.new(1, 260, 0, 0) })
            Tween(Notif, outFade, { BackgroundTransparency = 1 })
            Tween(NotifStroke, outFade, { Transparency = 1 })
            Tween(IconBadge, outFade, { BackgroundTransparency = 1 })
            Tween(IconLbl, outFade, { TextTransparency = 1 })
            Tween(TitleLbl, outFade, { TextTransparency = 1 })
            Tween(ContentLbl, outFade, { TextTransparency = 1 })
            Tween(BarTrack, outFade, { BackgroundTransparency = 1 })
            Tween(BarFill, outFade, { BackgroundTransparency = 1 })

            task.wait(0.3)
            if not Holder or not Holder.Parent then return end

            local collapse = Tween(Holder, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                Size = UDim2.new(1, 0, 0, 0)
            })
            collapse.Completed:Wait()
            if Holder and Holder.Parent then Holder:Destroy() end
        end)
    end

    table.insert(activeNotifs, Dismiss)
    while #activeNotifs > MAX_NOTIFS do
        local oldest = table.remove(activeNotifs, 1)
        if oldest then oldest() end
    end

    Tween(Holder, growInfo, { Size = UDim2.new(1, 0, 0, totalHeight) })

    libJan:Delay(0.08, function()
        if dismissed or not Notif or not Notif.Parent then return end
        Tween(Notif, slideIn, { Position = UDim2.new(0, 0, 0, 0) })
        Tween(Notif, fadeIn, { BackgroundTransparency = 0.02 })
        Tween(NotifStroke, fadeIn, { Transparency = 0.55 })
        Tween(IconBadge, fadeIn, { BackgroundTransparency = 0.8 })
        Tween(IconLbl, fadeIn, { TextTransparency = 0 })
        Tween(TitleLbl, fadeIn, { TextTransparency = 0 })
        Tween(ContentLbl, fadeIn, { TextTransparency = 0 })
        Tween(BarTrack, fadeIn, { BackgroundTransparency = 0.4 })
        Tween(BarFill, fadeIn, { BackgroundTransparency = 0 })
    end)

    libJan:Delay(0.55, function()
        if dismissed or not BarFill or not BarFill.Parent then return end
        Tween(BarFill, TweenInfo.new(Duration, Enum.EasingStyle.Linear), {
            Size = UDim2.new(0, 0, 1, 0)
        })
    end)

    libJan:Delay(0.55 + Duration, Dismiss)

    return Notif
end

local function MakeShortcut(typeName)
    return function(self, title, content, duration)
        return Library:Notify({
            Type = typeName,
            Title = title,
            Content = content,
            Duration = duration
        })
    end
end

function Library:OnLanguageChanged(fn)
    local entry = { fn = fn }
    table.insert(langListeners, entry)
    return {
        Disconnect = function()
            local i = table.find(langListeners, entry)
            if i then table.remove(langListeners, i) end
        end,
    }
end

function Library:SetLanguage(code) SetLanguage(code) end
function Library:GetLanguage() return Settings.Language end

Library.Info    = MakeShortcut("info")
Library.Success = MakeShortcut("success")
Library.Warning = MakeShortcut("warning")
Library.Error   = MakeShortcut("error")

local Lighting = game:GetService("Lighting")

local Shader = {}

local SHADER_ORDER = { "Off", "Cinematic", "Realistic", "Vibrant", "Cyberpunk", "Sunset", "Night Neon", "Dreamy" }

local SHADER_LIGHT_PROPS = {
    "Brightness", "ExposureCompensation", "EnvironmentDiffuseScale", "EnvironmentSpecularScale",
    "GlobalShadows", "ShadowSoftness", "Ambient", "OutdoorAmbient", "ColorShift_Top", "ColorShift_Bottom"
}

local SHADER_NEUTRAL = {
    Bloom = { Intensity = 0, Size = 24, Threshold = 2 },
    ColorCorrection = { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) },
    SunRays = { Intensity = 0, Spread = 1 },
    DepthOfField = { FarIntensity = 0, NearIntensity = 0, FocusDistance = 0, InFocusRadius = 30 },
    Atmosphere = {
        Density = 0, Offset = 0, Glare = 0, Haze = 0,
        Color = Color3.fromRGB(199, 170, 107), Decay = Color3.fromRGB(92, 60, 13)
    },
}

local SHADER_PRESETS = {
    Cinematic = {
        Future = true,
        Lighting = {
            Brightness = 2.2, ExposureCompensation = -0.1, EnvironmentDiffuseScale = 1,
            EnvironmentSpecularScale = 1, ShadowSoftness = 0.35, GlobalShadows = true
        },
        Bloom = { Intensity = 0.45, Size = 30, Threshold = 0.95 },
        ColorCorrection = { Brightness = -0.02, Contrast = 0.22, Saturation = -0.08, TintColor = Color3.fromRGB(255, 244, 230) },
        SunRays = { Intensity = 0.08, Spread = 0.7 },
        DepthOfField = { FarIntensity = 0.25, NearIntensity = 0, FocusDistance = 45, InFocusRadius = 45 },
        Atmosphere = {
            Density = 0.28, Offset = 0.2, Glare = 0.2, Haze = 1.1,
            Color = Color3.fromRGB(205, 200, 195), Decay = Color3.fromRGB(120, 100, 90)
        },
    },
    Realistic = {
        Future = true,
        Lighting = {
            Brightness = 2.5, ExposureCompensation = 0.2, EnvironmentDiffuseScale = 1,
            EnvironmentSpecularScale = 1, ShadowSoftness = 0.2, GlobalShadows = true
        },
        Bloom = { Intensity = 0.3, Size = 24, Threshold = 1 },
        ColorCorrection = { Brightness = 0, Contrast = 0.1, Saturation = 0.1, TintColor = Color3.fromRGB(255, 252, 248) },
        SunRays = { Intensity = 0.1, Spread = 0.9 },
        Atmosphere = {
            Density = 0.32, Offset = 0.1, Glare = 0.15, Haze = 1.5,
            Color = Color3.fromRGB(190, 210, 235), Decay = Color3.fromRGB(106, 112, 125)
        },
    },
    Vibrant = {
        Lighting = { Brightness = 2.6, ExposureCompensation = 0.15 },
        Bloom = { Intensity = 0.5, Size = 26, Threshold = 0.9 },
        ColorCorrection = { Brightness = 0, Contrast = 0.12, Saturation = 0.5, TintColor = Color3.fromRGB(255, 250, 245) },
        SunRays = { Intensity = 0.12, Spread = 1 },
    },
    Cyberpunk = {
        Lighting = {
            Brightness = 1.4, ExposureCompensation = 0, EnvironmentSpecularScale = 1.2,
            Ambient = Color3.fromRGB(40, 10, 70), OutdoorAmbient = Color3.fromRGB(70, 30, 110),
            ColorShift_Top = Color3.fromRGB(255, 0, 170)
        },
        Bloom = { Intensity = 1.1, Size = 40, Threshold = 0.7 },
        ColorCorrection = { Brightness = -0.03, Contrast = 0.3, Saturation = 0.35, TintColor = Color3.fromRGB(215, 190, 255) },
        DepthOfField = { FarIntensity = 0.2, NearIntensity = 0, FocusDistance = 50, InFocusRadius = 40 },
        Atmosphere = {
            Density = 0.4, Offset = 0.15, Glare = 0.5, Haze = 2,
            Color = Color3.fromRGB(120, 60, 200), Decay = Color3.fromRGB(40, 10, 90)
        },
    },
    Sunset = {
        Lighting = {
            Brightness = 2, ExposureCompensation = 0.1,
            Ambient = Color3.fromRGB(120, 80, 60), OutdoorAmbient = Color3.fromRGB(190, 120, 80),
            ColorShift_Top = Color3.fromRGB(255, 170, 90)
        },
        Bloom = { Intensity = 0.55, Size = 32, Threshold = 0.85 },
        ColorCorrection = { Brightness = 0, Contrast = 0.15, Saturation = 0.25, TintColor = Color3.fromRGB(255, 215, 185) },
        SunRays = { Intensity = 0.25, Spread = 1 },
        Atmosphere = {
            Density = 0.35, Offset = 0.3, Glare = 0.6, Haze = 1.8,
            Color = Color3.fromRGB(255, 170, 110), Decay = Color3.fromRGB(200, 100, 60)
        },
    },
    ["Night Neon"] = {
        Lighting = {
            Brightness = 0.8, ExposureCompensation = -0.25,
            Ambient = Color3.fromRGB(10, 20, 45), OutdoorAmbient = Color3.fromRGB(20, 40, 90),
            ColorShift_Top = Color3.fromRGB(0, 200, 255)
        },
        Bloom = { Intensity = 1.3, Size = 44, Threshold = 0.65 },
        ColorCorrection = { Brightness = -0.05, Contrast = 0.28, Saturation = 0.3, TintColor = Color3.fromRGB(190, 225, 255) },
        Atmosphere = {
            Density = 0.38, Offset = 0, Glare = 0.1, Haze = 1.6,
            Color = Color3.fromRGB(40, 80, 160), Decay = Color3.fromRGB(10, 20, 60)
        },
    },
    Dreamy = {
        Lighting = { Brightness = 2.3, ExposureCompensation = 0.1 },
        Bloom = { Intensity = 0.9, Size = 48, Threshold = 0.8 },
        ColorCorrection = { Brightness = 0.04, Contrast = -0.05, Saturation = 0.2, TintColor = Color3.fromRGB(255, 235, 250) },
        SunRays = { Intensity = 0.2, Spread = 1 },
        DepthOfField = { FarIntensity = 0.35, NearIntensity = 0.1, FocusDistance = 30, InFocusRadius = 25 },
        Atmosphere = {
            Density = 0.3, Offset = 0.4, Glare = 0.4, Haze = 1.4,
            Color = Color3.fromRGB(255, 225, 245), Decay = Color3.fromRGB(230, 190, 220)
        },
    },
}

local shaderOriginal = nil
local shaderAtmo = nil
local shaderTech = nil
local shaderFutureOn = false
local shaderFx = {}
local shaderToken = 0

local function ShaderBlend(a, b, t)
    local ta = typeof(a)
    if ta == "number" then return a + (b - a) * t end
    if ta == "Color3" then return a:Lerp(b, t) end
    if t >= 0.5 then return b end
    return a
end

local shaderTweens = setmetatable({}, { __mode = "k" })

local function ShaderIsGuarded(inst)
    return inst == Lighting or (shaderAtmo ~= nil and inst == shaderAtmo.Inst)
end

local function ShaderTween(inst, props, duration)
    local guarded = ShaderIsGuarded(inst)
    for prop, val in pairs(props) do
        local tp = typeof(val)
        if guarded and val ~= nil then Guard.Note(inst, prop, val) end
        if tp == "number" or tp == "Color3" then
            pcall(function()
                local tw = TweenService:Create(
                    inst,
                    TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { [prop] = val }
                )
                shaderTweens[tw] = true
                tw:Play()
            end)
        elseif val ~= nil then
            pcall(function() inst[prop] = val end)
        end
    end
end

local function ShaderCapture()
    if shaderOriginal then return end
    shaderOriginal = {}
    for _, prop in ipairs(SHADER_LIGHT_PROPS) do
        local e = Guard.Capture(Lighting, prop)
        if e and e.orig ~= nil then shaderOriginal[prop] = e.orig end
    end
    if type(gethiddenproperty) == "function" then
        local ok, v = pcall(gethiddenproperty, Lighting, "Technology")
        if ok then shaderTech = v end
    end
    local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
    if atmo then
        shaderAtmo = {
            Inst = atmo,
            Orig = {
                Density = atmo.Density, Offset = atmo.Offset, Glare = atmo.Glare,
                Haze = atmo.Haze, Color = atmo.Color, Decay = atmo.Decay
            }
        }
        for prop in pairs(shaderAtmo.Orig) do Guard.Capture(atmo, prop) end
    end
end

local function ShaderGetFx(class)
    local fx = shaderFx[class]
    if fx and fx.Parent then return fx end
    local ok, inst = pcall(Instance.new, class)
    if not ok then return nil end
    inst.Name = "CyberVibe_" .. class
    for prop, val in pairs(SHADER_NEUTRAL[class]) do
        pcall(function() inst[prop] = val end)
    end
    inst.Parent = Lighting
    shaderFx[class] = inst
    return inst
end

Shader.Names = SHADER_ORDER
Shader.Name = "Off"
Shader.Intensity = 1
Shader.Listeners = {}

local function ShaderFire(name, level)
    for _, fn in ipairs(Shader.Listeners) do pcall(fn, name, level) end
end

function Shader.Reset(duration)
    Shader.Name = "Off"
    ShaderFire("Off", Shader.Intensity)
    if not shaderOriginal then return end
    shaderToken = shaderToken + 1
    local token = shaderToken
    duration = duration or 0.8

    ShaderTween(Lighting, shaderOriginal, duration)
    if shaderAtmo and shaderAtmo.Inst and shaderAtmo.Inst.Parent then
        ShaderTween(shaderAtmo.Inst, shaderAtmo.Orig, duration)
    end
    for class, fx in pairs(shaderFx) do
        if fx and fx.Parent then ShaderTween(fx, SHADER_NEUTRAL[class], duration) end
    end
    if shaderFutureOn and shaderTech ~= nil and type(sethiddenproperty) == "function" then
        pcall(sethiddenproperty, Lighting, "Technology", shaderTech)
    end
    shaderFutureOn = false

    libJan:Delay(duration + 0.1, function()
        if token ~= shaderToken then return end
        for _, fx in pairs(shaderFx) do pcall(function() fx:Destroy() end) end
        shaderFx = {}
        Guard.RestoreInstance(Lighting)
        if shaderAtmo and shaderAtmo.Inst then Guard.RestoreInstance(shaderAtmo.Inst) end
        shaderOriginal = nil
        shaderAtmo = nil
    end)
end

function Shader.Apply(name, intensity, duration)
    local preset = SHADER_PRESETS[name]
    if not preset then
        Shader.Reset(duration)
        return
    end

    shaderToken = shaderToken + 1
    ShaderCapture()
    local t = math.clamp(tonumber(intensity) or 1, 0, 1)
    duration = duration or 0.9
    Shader.Name = name
    Shader.Intensity = t
    ShaderFire(name, t)

    local lightTargets = {}
    for prop, val in pairs(preset.Lighting or {}) do
        local base = shaderOriginal[prop]
        if base ~= nil then lightTargets[prop] = ShaderBlend(base, val, t) end
    end
    for prop, base in pairs(shaderOriginal) do
        if lightTargets[prop] == nil then lightTargets[prop] = base end
    end
    ShaderTween(Lighting, lightTargets, duration)

    local wantFuture = preset.Future == true and t > 0
    if wantFuture ~= shaderFutureOn and type(sethiddenproperty) == "function" then
        pcall(sethiddenproperty, Lighting, "Technology", wantFuture and Enum.Technology.Future or shaderTech)
        shaderFutureOn = wantFuture
    end

    for _, class in ipairs({ "Bloom", "ColorCorrection", "SunRays", "DepthOfField" }) do
        local target = preset[class]
        local neutral = SHADER_NEUTRAL[class]
        if target then
            local fx = ShaderGetFx(class)
            if fx then
                local props = {}
                for prop, val in pairs(target) do
                    props[prop] = ShaderBlend(neutral[prop], val, t)
                end
                ShaderTween(fx, props, duration)
            end
        elseif shaderFx[class] and shaderFx[class].Parent then
            ShaderTween(shaderFx[class], neutral, duration)
        end
    end

    local atmoInst = shaderAtmo and shaderAtmo.Inst or nil
    local atmoBase = shaderAtmo and shaderAtmo.Orig or SHADER_NEUTRAL.Atmosphere
    if preset.Atmosphere then
        if not atmoInst then atmoInst = ShaderGetFx("Atmosphere") end
        if atmoInst then
            local props = {}
            for prop, val in pairs(preset.Atmosphere) do
                props[prop] = ShaderBlend(atmoBase[prop], val, t)
            end
            ShaderTween(atmoInst, props, duration)
        end
    else
        if not atmoInst then atmoInst = shaderFx.Atmosphere end
        if atmoInst and atmoInst.Parent then ShaderTween(atmoInst, atmoBase, duration) end
    end
end

function Shader.Cleanup()
    shaderToken = shaderToken + 1
    for tw in pairs(shaderTweens) do pcall(function() tw:Cancel() end) end
    table.clear(shaderTweens)
    Guard.RestoreInstance(Lighting)
    if shaderAtmo and shaderAtmo.Inst then Guard.RestoreInstance(shaderAtmo.Inst) end
    if shaderFutureOn and shaderTech ~= nil and type(sethiddenproperty) == "function" then
        pcall(sethiddenproperty, Lighting, "Technology", shaderTech)
    end
    shaderFutureOn = false
    for _, fx in pairs(shaderFx) do pcall(function() fx:Destroy() end) end
    shaderFx = {}
    shaderOriginal = nil
    shaderAtmo = nil
    Shader.Name = "Off"
    ShaderFire("Off", Shader.Intensity)
end

Library.Shader = Shader

function Library:ApplyShader(name, intensity)
    Shader.Apply(name, intensity)
end

function Library:ResetShader()
    Shader.Reset()
end

local CMD_HIDE = { closemenu = true, clsmenu = true, clsm = true }
local CMD_SHOW = { oppenmenu = true, openmenu = true, opmenu = true, opm = true }

local cmdWindows  = {}
local cmdReady    = false
local lastCmdTime = 0

local function RunMenuCommand(action)
    local now = tick()
    if now - lastCmdTime < 0.25 then return end
    lastCmdTime = now
    for _, w in ipairs(table.clone(cmdWindows)) do
        SafeCall(action == "hide" and w.hide or w.show)
    end
end

local function ParseMenuCommand(msg)
    if type(msg) ~= "string" then return nil end
    local word = msg:lower():match("^%s*/(%a+)%s*$")
    if not word then return nil end
    if CMD_HIDE[word] then return "hide" end
    if CMD_SHOW[word] then return "show" end
    return nil
end

local function InitMenuCommands()
    if cmdReady then return end
    cmdReady = true

    libJan:Add(Players.LocalPlayer.Chatted:Connect(function(msg)
        local action = ParseMenuCommand(msg)
        if action then RunMenuCommand(action) end
    end))

    pcall(function()
        local TextChatService = game:GetService("TextChatService")
        local parent = TextChatService:FindFirstChild("TextChatCommands") or TextChatService
        for _, child in ipairs(parent:GetChildren()) do
            if child:IsA("TextChatCommand") and child.Name:find("CyberVibe_Cmd_", 1, true) == 1 then
                child:Destroy()
            end
        end
        local defs = {
            { "/closemenu", "/clsmenu", "hide" },
            { "/clsm", "", "hide" },
            { "/oppenmenu", "/openmenu", "show" },
            { "/opmenu", "/opm", "show" },
        }
        for i, d in ipairs(defs) do
            local cmd = Instance.new("TextChatCommand")
            cmd.Name = "CyberVibe_Cmd_" .. i
            cmd.PrimaryAlias = d[1]
            cmd.SecondaryAlias = d[2]
            cmd.Parent = parent
            libJan:Add(cmd)
            cmd.Triggered:Connect(function() RunMenuCommand(d[3]) end)
        end
    end)
end

local CreateSecondaryUI = (function()

return function(Env)
    local New, Corner, Stroke, Tween = Env.New, Env.Corner, Env.Stroke, Env.Tween
    local SafeCall, Attach, P, L = Env.SafeCall, Env.Attach, Env.Pal, Env.L
    local Skin = Env.Skin or function(_, parts) return parts end
    local Gui, MainFrame = Env.Gui, Env.MainFrame
    local FULL_W, FULL_H = Env.Width, Env.Height

    local ARROW_W, GAP, PAD = 22, 4, 3
    local SEC_W          = math.max(140, math.floor(FULL_W / 3) + 12)
    local OPEN_X         = GAP
    local CLOSED_X       = -SEC_W - 6
    local ARROW_OPEN_X   = GAP + SEC_W + GAP
    local DOCK_W         = ARROW_OPEN_X + ARROW_W + 3
    local slideInfo      = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local fastInfo       = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    local Secondary   = {}
    local tabs        = {}
    local selected    = nil
    local isOpen      = false
    local nextId      = 0
    local usedKeys    = {}
    local customTitle = nil

    local Dock = New("Frame", {
        Name = "SecondaryDock", Size = UDim2.new(0, DOCK_W, 0, FULL_H + PAD * 2),
        BackgroundTransparency = 1, ClipsDescendants = true, Active = false,
        Visible = false, ZIndex = 2,
    }, Gui)

    if Env.AddScaled then Env.AddScaled(Dock) end
    local GetScale = Env.GetScale or function() return 1 end

    local Panel = New("Frame", {
        Name = "SecondaryPanel", Size = UDim2.new(0, SEC_W, 1, -PAD * 2),
        Position = UDim2.new(0, CLOSED_X, 0, PAD), BackgroundColor3 = P.BgMain,
        Active = true, ZIndex = 2,
    }, Dock)
    Corner(Panel, UDim.new(0, 10))
    table.insert(Env.BorderTargets, Stroke(Panel, P.Accent, 1.5))

    local TitleLbl = New("TextLabel", {
        Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 8, 0, 4),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = P.Accent,
        Text = "", ZIndex = 3,
    }, Panel)
    Attach(TitleLbl)
    Env.OnLang(TitleLbl, function()
        TitleLbl.Text = customTitle or L("sec_title")
    end)

    local Strip = New("ScrollingFrame", {
        Name = "TabStrip", Size = UDim2.new(1, -12, 0, 24), Position = UDim2.new(0, 6, 0, 26),
        BackgroundTransparency = 1, ScrollBarThickness = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollingDirection = Enum.ScrollingDirection.X, ZIndex = 3,
    }, Panel)
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, Strip)

    New("Frame", {
        Size = UDim2.new(1, -16, 0, 1), Position = UDim2.new(0, 8, 0, 54),
        BackgroundColor3 = P.Stroke, ZIndex = 3,
    }, Panel)

    local PageHolder = New("Frame", {
        Name = "Pages", Size = UDim2.new(1, -8, 1, -62), Position = UDim2.new(0, 4, 0, 58),
        BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3,
    }, Panel)

    local Arrow = New("TextButton", {
        Name = "SecondaryArrow", Size = UDim2.new(0, ARROW_W, 0, 64),
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = P.BgMain, Text = ">", TextColor3 = P.Accent,
        Font = Enum.Font.GothamBold, TextSize = 16, AutoButtonColor = false,
        Visible = false, ZIndex = 6,
    }, Dock)
    Corner(Arrow, UDim.new(0, 8))
    table.insert(Env.BorderTargets, Stroke(Arrow, P.Accent, 1.5))

    Skin("Panel", { Root = Panel, Handle = Arrow, Dock = Dock, kind = "secondary" })

    local function CloseTabDropdowns()
        for _, t in ipairs(tabs) do t._closeDropdown() end
    end

    local function SetOpen(open)
        open = open and true or false
        if open and #tabs == 0 then return end
        isOpen = open
        Arrow.Text = open and "<" or ">"
        Tween(Panel, slideInfo, { Position = UDim2.new(0, open and OPEN_X or CLOSED_X, 0, PAD) })
        Tween(Arrow, slideInfo, { Position = UDim2.new(0, open and ARROW_OPEN_X or 0, 0.5, 0) })
        if not open then CloseTabDropdowns() end
    end

    Arrow.MouseButton1Click:Connect(function() SetOpen(not isOpen) end)

    local function Sync()
        local sz, pos = MainFrame.Size, MainFrame.Position
        local ready = MainFrame.Visible and sz.X.Offset >= FULL_W - 2 and sz.Y.Offset >= FULL_H - 2
        local show = ready and #tabs > 0
        if Dock.Visible ~= show then Dock.Visible = show end
        if ready then
            local sc = GetScale()
            Dock.Position = UDim2.new(pos.X.Scale, math.floor(pos.X.Offset + sz.X.Offset * sc), pos.Y.Scale, math.floor(pos.Y.Offset - PAD * sc))
        end
    end
    MainFrame:GetPropertyChangedSignal("Position"):Connect(Sync)
    MainFrame:GetPropertyChangedSignal("Size"):Connect(Sync)
    MainFrame:GetPropertyChangedSignal("Visible"):Connect(Sync)

    local function Refresh()
        Arrow.Visible = #tabs > 0
        if #tabs == 0 and isOpen then SetOpen(false) end
        Sync()
    end

    local function Paint(tab, animate)
        local on = (tab == selected)
        if tab._skin then
            tab._skin.selected = on
            tab._skin.Fire(on)
        end
        local bg  = on and P.BgTabOn or P.BgTab
        local txt = on and P.Accent or P.TextDim
        if animate then
            Tween(tab._button, fastInfo, { BackgroundColor3 = bg, TextColor3 = txt })
        else
            tab._button.BackgroundColor3 = bg
            tab._button.TextColor3 = txt
        end
    end

    local function ResolveTab(ref)
        if type(ref) == "table" then
            return table.find(tabs, ref) and ref or nil
        end
        for _, t in ipairs(tabs) do
            if t.Name == tostring(ref) then return t end
        end
        return nil
    end

    local function SelectTab(tab)
        if not tab then return end
        for _, t in ipairs(tabs) do t._closeDropdown() end
        selected = tab
        for _, t in ipairs(tabs) do
            t._page.Visible = (t == tab)
            Paint(t, true)
        end
    end

    local function MakeCard(tab, height)
        tab._order = tab._order + 1
        local card = New("Frame", {
            Size = UDim2.new(1, 0, 0, height or 0), BackgroundColor3 = P.BgControl,
            AutomaticSize = height and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
            LayoutOrder = tab._order, ZIndex = 4,
        }, tab._page)
        Corner(card, UDim.new(0, 7))
        return card
    end

    local function MakeLabel(parent, text, size)
        local lbl = New("TextLabel", {
            Size = size or UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1,
            Text = tostring(text), TextColor3 = P.TextMain, Font = Enum.Font.GothamMedium,
            TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, ZIndex = 5,
        }, parent)
        Attach(lbl)
        return lbl
    end

    local function Register(tab, flag, obj)
        if flag ~= nil then
            local key = "secondary." .. tab.Key .. "." .. tostring(flag)
            Env.Register(key, obj)
            tab._flags[key] = true
        end
        return obj
    end

    local function Stack(card)
        New("UIPadding", {
            PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
            PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7),
        }, card)
        New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, card)
    end

    local function AddToggle(tab, labelText, default, callback, flag)
        local card = MakeCard(tab, 32)
        local state = default and true or false

        local lbl = New("TextLabel", {
            Size = UDim2.new(1, -50, 1, 0), Position = UDim2.new(0, 8, 0, 0),
            BackgroundTransparency = 1, Text = tostring(labelText), TextColor3 = P.TextMain,
            Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 5,
        }, card)
        Attach(lbl)

        local POS_ON, POS_OFF = UDim2.new(1, -15, 0.5, -6), UDim2.new(0, 3, 0.5, -6)
        local Track = New("Frame", {
            Size = UDim2.new(0, 34, 0, 18), Position = UDim2.new(1, -40, 0.5, -9),
            BackgroundColor3 = state and P.AccentDark or P.BgOff, ZIndex = 5,
        }, card)
        Corner(Track, UDim.new(1, 0))
        local Ball = New("Frame", {
            Size = UDim2.new(0, 12, 0, 12), Position = state and POS_ON or POS_OFF,
            BackgroundColor3 = Color3.fromRGB(255, 255, 255), ZIndex = 6,
        }, Track)
        Corner(Ball, UDim.new(1, 0))
        local Click = New("TextButton", {
            Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 7,
        }, card)

        local swParts = Skin("Switch", {
            Root = card, Label = lbl, Track = Track, Ball = Ball, Click = Click, state = state, secondary = true,
        })

        local function Apply(v)
            state = v and true or false
            Tween(Ball, TweenInfo.new(0.2), { Position = state and POS_ON or POS_OFF })
            Tween(Track, TweenInfo.new(0.2), { BackgroundColor3 = state and P.AccentDark or P.BgOff })
            swParts.state = state
            swParts.Fire(state)
        end
        Click.MouseButton1Click:Connect(function()
            Apply(not state)
            SafeCall(callback, state)
        end)

        if Env.TrackReset then
            Env.TrackReset(function()
                if state then
                    state = false
                    SafeCall(callback, false)
                end
            end)
        end

        local obj = {}
        function obj:Set(v) Apply(v); SafeCall(callback, state) end
        function obj:Get() return state end
        return Register(tab, flag, obj)
    end

    local function AddTextbox(tab, labelText, default, callback, placeholder, flag)
        local card = MakeCard(tab)
        Stack(card)
        MakeLabel(card, labelText)

        local last = default ~= nil and tostring(default) or ""
        local Input = New("TextBox", {
            Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = P.BgPanel, TextColor3 = P.Accent,
            PlaceholderText = placeholder or "...", PlaceholderColor3 = P.Placeholder,
            Text = last, TextSize = 11, Font = Enum.Font.GothamBold, ClearTextOnFocus = false,
            ClipsDescendants = true, TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 2, ZIndex = 5,
        }, card)
        Corner(Input, UDim.new(0, 6))
        Stroke(Input, P.Stroke, 1)
        New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, Input)
        Skin("TextBox", { Root = card, Label = card:FindFirstChildOfClass("TextLabel"), Input = Input, secondary = true })

        Input.FocusLost:Connect(function(enterPressed)
            last = Input.Text
            SafeCall(callback, last, enterPressed)
        end)

        local obj = {}
        function obj:Set(v)
            last = v ~= nil and tostring(v) or ""
            Input.Text = last
            SafeCall(callback, last, false)
        end
        function obj:Get() return Input.Text end
        return Register(tab, flag, obj)
    end

    local function AddDropdown(tab, labelText, options, callback, flag)
        options = options or {}
        local card = MakeCard(tab)
        Stack(card)
        MakeLabel(card, labelText)

        local current = options[1]
        local open = false
        local buttons = {}

        local MainBtn = New("TextButton", {
            Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = P.BgPanel, TextColor3 = P.Accent,
            Text = current ~= nil and tostring(current) or L("md_none"),
            Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false,
            LayoutOrder = 2, ZIndex = 5,
        }, card)
        Corner(MainBtn, UDim.new(0, 6))
        Stroke(MainBtn, P.Stroke, 1)
        New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 20) }, MainBtn)
        Attach(MainBtn)

        New("TextLabel", {
            Size = UDim2.new(0, 16, 1, 0), Position = UDim2.new(1, 2, 0, 0),
            BackgroundTransparency = 1, Text = "v", TextColor3 = P.TextDim,
            Font = Enum.Font.GothamBold, TextSize = 10, ZIndex = 7,
        }, MainBtn)

        local List = New("ScrollingFrame", {
            Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = P.BgPanel, Visible = false,
            ScrollBarThickness = 2, ScrollBarImageColor3 = P.Scroll,
            CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y, LayoutOrder = 3, ZIndex = 5,
        }, card)
        Corner(List, UDim.new(0, 6))
        Stroke(List, P.Accent, 1)
        New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, List)
        New("UIPadding", {
            PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3),
        }, List)

        Skin("Dropdown", {
            Root = card, Label = card:FindFirstChildOfClass("TextLabel"), Button = MainBtn,
            List = List, multi = false, secondary = true,
        })

        local function Colors()
            for _, entry in ipairs(buttons) do
                local on = tostring(entry.value) == tostring(current)
                entry.btn.TextColor3 = on and P.Accent or P.TextSub
                entry.btn.BackgroundTransparency = on and 0.85 or 1
                if entry.parts then
                    entry.parts.selected = on
                    entry.parts.Fire(on)
                end
            end
        end

        local function Close()
            if not open then return end
            open = false
            List.Visible = false
            if tab._openDropdown == Close then tab._openDropdown = nil end
        end

        local function Select(value)
            current = value
            MainBtn.Text = tostring(value)
            Colors()
            Close()
            SafeCall(callback, value)
        end

        local function Build()
            for _, entry in ipairs(buttons) do entry.btn:Destroy() end
            table.clear(buttons)
            for i, opt in ipairs(options) do
                local b = New("TextButton", {
                    Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = P.Accent,
                    BackgroundTransparency = 1, Text = tostring(opt), TextColor3 = P.TextSub,
                    Font = Enum.Font.GothamMedium, TextSize = 11, AutoButtonColor = false,
                    LayoutOrder = i, ZIndex = 6,
                }, List)
                Corner(b, UDim.new(0, 4))
                New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, b)
                Attach(b)
                b.MouseButton1Click:Connect(function() Select(opt) end)
                local optParts = Skin("Option", {
                    Root = b, index = i, value = opt, multi = false, secondary = true,
                    selected = (tostring(opt) == tostring(current)),
                })
                table.insert(buttons, { btn = b, value = opt, parts = optParts })
            end
            Colors()
        end
        Build()

        MainBtn.MouseButton1Click:Connect(function()
            if open then
                Close()
                return
            end
            tab._closeDropdown()
            local h = math.clamp(#options * 26 + 6, 32, 110)
            List.Size = UDim2.new(1, 0, 0, h)
            List.Visible = true
            open = true
            tab._openDropdown = Close
        end)

        local obj = {}
        function obj:Set(value)
            for _, opt in ipairs(options) do
                if tostring(opt) == tostring(value) then
                    Select(opt)
                    return
                end
            end
        end
        function obj:Get() return current end
        function obj:Refresh(newOptions, keepCurrent)
            Close()
            options = newOptions or {}
            local valid = false
            if keepCurrent then
                for _, opt in ipairs(options) do
                    if tostring(opt) == tostring(current) then valid = true break end
                end
            end
            if not valid then
                current = options[1]
                MainBtn.Text = current ~= nil and tostring(current) or L("md_none")
            end
            Build()
        end
        return Register(tab, flag, obj)
    end

    function Secondary:CreateTab(name)
        name = tostring(name or "Tab")
        nextId = nextId + 1

        local base = name:gsub("[^%w_%-]", "_")
        local key, n = base, 1
        while usedKeys[key] do
            n = n + 1
            key = base .. "#" .. n
        end
        usedKeys[key] = true

        local tab = { Name = name, Key = key, _order = 0, _flags = {}, _openDropdown = nil }
        function tab._closeDropdown()
            local fn = tab._openDropdown
            tab._openDropdown = nil
            if fn then fn() end
        end

        tab._page = New("ScrollingFrame", {
            Name = name .. "Page", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
            Visible = false, ScrollBarThickness = 2, ScrollBarImageColor3 = P.Scroll,
            CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 4,
        }, PageHolder)
        New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tab._page)
        New("UIPadding", { PaddingRight = UDim.new(0, 5), PaddingBottom = UDim.new(0, 8) }, tab._page)
        tab._page:GetPropertyChangedSignal("CanvasPosition"):Connect(tab._closeDropdown)

        tab._button = New("TextButton", {
            Name = "TabButton", Size = UDim2.new(0, 0, 1, -2), AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = P.BgTab, Text = name, TextColor3 = P.TextDim,
            Font = Enum.Font.GothamBold, TextSize = 10, AutoButtonColor = false,
            LayoutOrder = nextId, ZIndex = 4,
        }, Strip)
        Corner(tab._button, UDim.new(0, 6))
        New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, tab._button)
        New("UISizeConstraint", { MinSize = Vector2.new(34, 0), MaxSize = Vector2.new(100, 1000) }, tab._button)
        Attach(tab._button)
        tab._skin = Skin("Tab", { Root = tab._button, selected = false, secondary = true })
        tab._button.MouseButton1Click:Connect(function() SelectTab(tab) end)

        function tab:AddToggle(labelText, default, callback, flag)
            return AddToggle(tab, labelText, default, callback, flag)
        end
        function tab:AddDropdown(labelText, options, callback, flag)
            return AddDropdown(tab, labelText, options, callback, flag)
        end
        function tab:AddTextbox(labelText, default, callback, placeholder, flag)
            return AddTextbox(tab, labelText, default, callback, placeholder, flag)
        end
        tab.AddSwitch  = tab.AddToggle
        tab.AddTextBox = tab.AddTextbox

        function tab:Select() SelectTab(tab) end
        function tab:GetName() return tab.Name end
        function tab:SetName(newName)
            tab.Name = tostring(newName)
            tab._button.Text = tab.Name
        end
        function tab:Remove() Secondary:RemoveTab(tab) end

        table.insert(tabs, tab)
        if #tabs == 1 then
            selected = tab
        end
        Paint(tab, false)
        tab._page.Visible = (tab == selected)
        Refresh()
        return tab
    end

    function Secondary:GetTab(name) return ResolveTab(name) end

    function Secondary:GetTabs()
        local names = {}
        for _, t in ipairs(tabs) do table.insert(names, t.Name) end
        return names
    end

    function Secondary:GetSelected() return selected end

    function Secondary:SelectTab(ref) SelectTab(ResolveTab(ref)) end

    function Secondary:RemoveTab(ref)
        local tab = ResolveTab(ref)
        if not tab then return false end
        tab._closeDropdown()
        for key in pairs(tab._flags) do Env.Unregister(key) end
        usedKeys[tab.Key] = nil
        table.remove(tabs, table.find(tabs, tab))
        tab._page:Destroy()
        tab._button:Destroy()
        if selected == tab then
            selected = nil
            SelectTab(tabs[1])
        end
        Refresh()
        return true
    end

    function Secondary:Open()   SetOpen(true) end
    function Secondary:Close()  SetOpen(false) end
    function Secondary:Toggle() SetOpen(not isOpen) end
    function Secondary:IsOpen() return isOpen end

    function Secondary:SetTitle(text)
        customTitle = text ~= nil and tostring(text) or nil
        TitleLbl.Text = customTitle or L("sec_title")
    end

    Sync()
    return Secondary
end

end)()

local function GlobalTeardown()
    Shader.Cleanup()
    for i = #activeNotifs, 1, -1 do activeNotifs[i] = nil end
    if NotifyGui then
        Themes.roots[NotifyGui] = nil
        pcall(function() NotifyGui:Destroy() end)
        NotifyGui = nil
    end
    table.clear(marqueeActive)
    marqueeConn = nil
    libJan:Cleanup(true)
    table.clear(cmdWindows)
    cmdReady = false
    windowSlot, notifySlot = 0, 0
end

function Library:Destroy()
    for _, w in ipairs(table.clone(allWindows)) do
        pcall(function() w:Destroy({ Instant = true }) end)
    end
    GlobalTeardown()
end
Library.DestroyAll = Library.Destroy

function Library:GetWindows()
    return table.clone(allWindows)
end

function Library:RegisterTheme(def)
    return RegisterTheme(def)
end

function Library:LoadTheme(source)
    local ok, def = pcall(function()
        local code
        if type(isfile) == "function" and type(readfile) == "function" and isfile(source) then
            code = readfile(source)
        else
            code = game:HttpGet(source)
        end
        return loadstring(code)()
    end)
    if not ok then
        warn("[CyberVibe] Could not load theme: " .. tostring(def))
        return false, tostring(def)
    end
    local registered, err = RegisterTheme(def)
    if not registered then return false, err end
    return true, def.Name
end

function Library:SetTheme(name)
    return ApplyTheme(name)
end

function Library:GetTheme()
    return Themes.current and Themes.current.Name or nil
end

function Library:GetThemes()
    local names = {}
    for _, t in ipairs(Themes.list) do table.insert(names, t.Name) end
    return names
end

function Library:OnThemeChanged(fn)
    local entry = { fn = fn }
    table.insert(Themes.listeners, entry)
    return {
        Disconnect = function()
            local i = table.find(Themes.listeners, entry)
            if i then table.remove(Themes.listeners, i) end
        end,
    }
end

function Library:CreateWindow(config)
    config = config or {}
    if type(config.Theme) == "string" and config.Theme ~= Library:GetTheme() then
        ApplyTheme(config.Theme, false, true)
    end
    local HubName    = config.HubName or "Setchauphi"
    local AuthorName = config.AuthorName or "hyperos_2.0"
    local ToggleKey  = config.ToggleKey
    if ToggleKey == nil then ToggleKey = Enum.KeyCode.RightShift end

    if Settings.Intro and not introPlayed then
        introPlayed = true
        -- Không tự tải intro từ repo ngoài nữa (tránh chạy code lạ); intro là tuỳ chọn qua Library:SetIntro/LoadIntro.
        PlayIntro(string.upper(AuthorName), HubName)
    end

    local slot = 1
    while usedSlots[slot] do slot = slot + 1 end
    usedSlots[slot] = true
    windowSlot = math.max(windowSlot, slot)

    local winJan = Janitor.new()
    local function Track(item) return winJan:Add(item) end
    local function Delay(seconds, fn, ...) return winJan:Delay(seconds, fn, ...) end
    local function Spawn(fn, ...) return winJan:Spawn(fn, ...) end
    local BaseOnLang = OnLang
    local function OnLang(owner, fn) return BaseOnLang(owner, fn, winJan) end

    local destroyed        = false
    local activeConfirmGui = nil
    local resetters        = {}
    local function RunResets()
        local list = resetters
        resetters = {}
        for i = #list, 1, -1 do pcall(list[i]) end
    end
    local Window
    local WindowDestroy

    local tabSkin = {}

    local leftDocks = {}
    local function SwitchLeftDock(owner, open)
        for _, d in ipairs(leftDocks) do
            if d ~= owner then
                if open then d.Close() end
                d.Handle(not open)
            end
        end
    end

    local vp     = GetViewport()
    local FULL_W = math.floor(math.clamp(vp.X - 24, 300, 460))
    local FULL_H = math.floor(math.clamp(vp.Y - 70, 220, 320))
    local TAB_W  = FULL_W < 400 and 88 or 110

    local OFF_X = (slot - 1) * 40
    local OFF_Y = (slot - 1) * 40

    local FULL_SIZE = UDim2.new(0, FULL_W, 0, FULL_H)
    local MINI_SIZE = UDim2.new(0, FULL_W, 0, 38)

    -- Kích thước UI (50% - 100%): UIScale trên cửa sổ chính, các dock và nút menu.
    local SCALE_MIN, SCALE_MAX = 0.4, 1.25
    local scaleNow       = math.clamp(tonumber(Settings.UIScale) or 1, SCALE_MIN, SCALE_MAX)
    local scaleObjs      = {}
    local scaleListeners = {}
    local function GetScale() return scaleNow end
    local function AddScaled(gui, floor)
        local us = New("UIScale", { Scale = math.max(scaleNow, floor or 0) }, gui)
        table.insert(scaleObjs, { us = us, floor = floor or 0 })
        return us
    end
    SetNotifyScale(math.max(scaleNow, 0.7))

    local menuPos = UDim2.new(
        0.5, -math.floor(FULL_W * scaleNow / 2) + OFF_X,
        0.5, -math.floor(FULL_H * scaleNow / 2) + OFF_Y
    )

    local function CenterOf(pos)
        return UDim2.new(
            pos.X.Scale, pos.X.Offset + math.floor(FULL_W * scaleNow / 2),
            pos.Y.Scale, pos.Y.Offset + math.floor(FULL_H * scaleNow / 2)
        )
    end

    local ScreenGui = New("ScreenGui", {
        Name = "CyberVibe_Hub_" .. slot .. "_" .. math.random(1000, 9999),
        ResetOnSpawn = false,
        DisplayOrder = 100 + slot,
        ZIndexBehavior = Enum.ZIndexBehavior.Global
    })

    local MobileToggle = New("TextButton", {
        Name = "MobileToggle",
        Size = UDim2.new(0, 65, 0, 65),
        Position = UDim2.new(0, 15, 0, 15 + (slot - 1) * 75),
        BackgroundColor3 = BG_PANEL,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 5
    }, ScreenGui)
    Corner(MobileToggle, UDim.new(1, 0))
    AddScaled(MobileToggle, 0.75)

    local ToggleIcon = New("ImageLabel", {
        Name = "ToggleIcon",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Image = "rbxassetid://134586557209278",
        ImageColor3 = WHITE,
        ScaleType = Enum.ScaleType.Crop,
        Active = false,
        ZIndex = 6
    }, MobileToggle)
    Corner(ToggleIcon, UDim.new(1, 0))

    local MainFrame = New("Frame", {
        Name = "MainFrame",
        Size = FULL_SIZE,
        Position = menuPos,
        BackgroundColor3 = BG_MAIN,
        BackgroundTransparency = 1,
        Active = true,
        Visible = false,
        ClipsDescendants = true,
        ZIndex = 2
    }, ScreenGui)
    Corner(MainFrame, UDim.new(0, 10))
    local MainStroke = Stroke(MainFrame, ACCENT, 1.5)
    AddScaled(MainFrame, 0)

    local BgImage = New("ImageLabel", {
        Name = "BgImage",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Image = "",
        ImageTransparency = 0.75,
        ScaleType = Enum.ScaleType.Crop,
        Visible = false,
        Active = false,
        ZIndex = 2
    }, MainFrame)
    Corner(BgImage, UDim.new(0, 10))

    local TitleBar = New("Frame", {
        Name = "TitleBar",
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundTransparency = 1,
        Active = true,
        ZIndex = 3
    }, MainFrame)

    local TitleLabel = New("TextLabel", {
        Size = UDim2.new(1, -125, 0, 40),
        Position = UDim2.new(0, 15, 0, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = "🔮  " .. HubName .. "  |  By: " .. AuthorName,
        TextColor3 = ACCENT,
        ZIndex = 4
    }, MainFrame)
    AttachMarquee(TitleLabel)

    local function HeaderButton(xOffset, color, text, textSize)
        local btn = New("TextButton", {
            Size = UDim2.new(0, 28, 0, 28),
            Position = UDim2.new(1, xOffset, 0, 10),
            BackgroundColor3 = color,
            Text = text,
            TextColor3 = WHITE,
            Font = Enum.Font.GothamBold,
            TextSize = textSize,
            AutoButtonColor = true,
            ZIndex = 5
        }, MainFrame)
        Corner(btn, UDim.new(0, 6))
        return btn
    end

    local CloseBtn    = HeaderButton(-38, Color3.fromRGB(250, 60, 60), "X", 14)
    local MinimizeBtn = HeaderButton(-72, STROKE_COL, "–", 14)
    local DestroyBtn  = HeaderButton(-106, Color3.fromRGB(180, 40, 40), "D", 13)

    local rainbowOn     = true
    local borderColor   = ACCENT
    local rainbowConn   = nil
    local borderTargets = { MainStroke }

    local function ApplyBorderColor(c)
        for i = 1, #borderTargets do
            borderTargets[i].Color = c
        end
        TitleLabel.TextColor3 = c
    end

    local function SetRainbow(on)
        rainbowOn = on
        if rainbowConn then
            rainbowConn:Disconnect()
            rainbowConn = nil
        end
        if on then
            local acc = 0
            rainbowConn = Track(RunService.Heartbeat:Connect(function(dt)
                acc = acc + dt
                if acc < 0.03 then return end
                acc = 0
                if MainFrame.Visible then
                    ApplyBorderColor(Color3.fromHSV((tick() % 6) / 6, 0.7, 1))
                end
            end))
        else
            ApplyBorderColor(borderColor)
        end
    end
    SetRainbow(not (Themes.current and Themes.current.NoRainbow))

    Track(Library:OnThemeChanged(function()
        local map = Themes.maps[Themes.epoch]
        local n = map and map[ColorKey(borderColor)]
        if n then borderColor = n end
        if Themes.current and Themes.current.NoRainbow and rainbowOn then SetRainbow(false) end
        if not rainbowOn then ApplyBorderColor(borderColor) end
    end))

    local TabContainer = New("ScrollingFrame", {
        Name = "TabContainer",
        Size = UDim2.new(0, TAB_W, 1, -55),
        Position = UDim2.new(0, 12, 0, 45),
        BackgroundTransparency = 1,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = SCROLL_COL,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 3
    }, MainFrame)
    New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, TabContainer)

    local ContentContainer = New("Frame", {
        Name = "ContentContainer",
        Size = UDim2.new(1, -(TAB_W + 35), 1, -55),
        Position = UDim2.new(0, TAB_W + 23, 0, 45),
        BackgroundTransparency = 1,
        ZIndex = 3
    }, MainFrame)

    local DropLayer = New("Frame", {
        Name = "DropLayer",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 50
    }, MainFrame)

    local DropBlocker = New("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 50
    }, DropLayer)

    local openDropdownClose = nil
    local function CloseOpenDropdown()
        if openDropdownClose then
            local fn = openDropdownClose
            openDropdownClose = nil
            fn()
        end
    end

    DropBlocker.MouseButton1Click:Connect(CloseOpenDropdown)

    Skin("Window", {
        Root = MainFrame, Stroke = MainStroke, Title = TitleLabel, Close = CloseBtn,
        Minimize = MinimizeBtn, Destroy = DestroyBtn, Tabs = TabContainer,
        Content = ContentContainer, Toggle = MobileToggle, ToggleIcon = ToggleIcon,
        BgImage = BgImage,
    })

    local isVisible   = false
    local isMinimized = false
    local menuToken   = 0
    local cmdHidden   = false

    local function SetPanelsVisible(v)
        TabContainer.Visible = v
        ContentContainer.Visible = v
    end

    local function OpenMenu()
        if isVisible or destroyed then return end
        isVisible = true
        isMinimized = false
        menuToken = menuToken + 1

        CloseOpenDropdown()
        MinimizeBtn.Text = "–"
        SetPanelsVisible(true)

        MainFrame.Visible = true
        MainFrame.Size = UDim2.new(0, 0, 0, 0)
        MainFrame.Position = CenterOf(menuPos)
        MainFrame.BackgroundTransparency = 1

        Tween(MainFrame, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Size = FULL_SIZE,
            Position = menuPos
        })
        Tween(MainFrame, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = 0
        })
    end

    local function CloseMenu()
        if not isVisible then return end
        isVisible = false
        isMinimized = false
        menuToken = menuToken + 1
        local token = menuToken

        CloseOpenDropdown()
        MinimizeBtn.Text = "–"

        Tween(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
            Size = UDim2.new(0, 0, 0, 0),
            BackgroundTransparency = 1,
            Position = CenterOf(menuPos)
        })

        Delay(0.3, function()
            if menuToken == token and MainFrame and MainFrame.Parent then
                MainFrame.Visible = false
            end
        end)
    end

    local function ToggleMenu()
        if cmdHidden then return end
        if isVisible then CloseMenu() else OpenMenu() end
    end

    local function SetUIScale(v)
        v = tonumber(v)
        if not v then return false end
        v = math.clamp(math.floor(v * 100 + 0.5) / 100, SCALE_MIN, SCALE_MAX)
        if v == scaleNow then return true end
        local old = scaleNow
        scaleNow = v
        Settings.UIScale = v
        SaveSettings()

        -- giữ nguyên tâm cửa sổ khi đổi kích thước
        local dx = math.floor(FULL_W * (old - v) / 2 + 0.5)
        local dy = math.floor(FULL_H * (old - v) / 2 + 0.5)
        local function Shift(pos)
            return UDim2.new(pos.X.Scale, pos.X.Offset + dx, pos.Y.Scale, pos.Y.Offset + dy)
        end
        for _, e in ipairs(scaleObjs) do e.us.Scale = math.max(v, e.floor) end
        SetNotifyScale(math.max(v, 0.7))
        menuPos = Shift(menuPos)
        if isVisible then
            MainFrame.Position = menuPos
            ClampToScreen(MainFrame, ScreenGui)
            menuPos = MainFrame.Position
        end
        for _, fn in ipairs(table.clone(scaleListeners)) do pcall(fn, v) end
        return true
    end

    local function MinimizeMenu()
        if not isVisible then return end
        isMinimized = not isMinimized
        menuToken = menuToken + 1
        local token = menuToken

        CloseOpenDropdown()

        if isMinimized then
            SetPanelsVisible(false)
            MinimizeBtn.Text = "+"
            Tween(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = MINI_SIZE })
        else
            MinimizeBtn.Text = "–"
            Tween(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = FULL_SIZE })
            Delay(0.15, function()
                if menuToken == token and isVisible and not isMinimized then
                    SetPanelsVisible(true)
                end
            end)
        end
    end

    local function AttachDrag(handle, target, onClick, onDragEnd)
        local dragging    = false
        local moved       = false
        local dragInput   = nil
        local startPoint  = nil
        local startOffset = nil

        handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging    = true
                moved       = false
                dragInput   = input
                startPoint  = input.Position
                startOffset = target.Position
            end
        end)

        Track(UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            if input.UserInputType == Enum.UserInputType.MouseMovement or input == dragInput then
                local delta = input.Position - startPoint
                if not moved and delta.Magnitude > 6 then moved = true end
                if moved then
                    target.Position = UDim2.new(
                        startOffset.X.Scale, startOffset.X.Offset + delta.X,
                        startOffset.Y.Scale, startOffset.Y.Offset + delta.Y
                    )
                end
            end
        end))

        Track(UserInputService.InputEnded:Connect(function(input)
            if not dragging then return end
            local sameInput = input == dragInput
                or (input.UserInputType == Enum.UserInputType.MouseButton1
                    and dragInput and dragInput.UserInputType == Enum.UserInputType.MouseButton1)
            if sameInput then
                dragging = false
                if moved then
                    if onDragEnd then onDragEnd() end
                elseif onClick then
                    onClick()
                end
            end
        end))
    end

    AttachDrag(MobileToggle, MobileToggle, ToggleMenu, function()
        ClampToScreen(MobileToggle, ScreenGui)
    end)

    AttachDrag(TitleBar, MainFrame, nil, function()
        ClampToScreen(MainFrame, ScreenGui)
        menuPos = MainFrame.Position
    end)

    CloseBtn.MouseButton1Click:Connect(CloseMenu)
    MinimizeBtn.MouseButton1Click:Connect(MinimizeMenu)

    do
        local lp           = Players.LocalPlayer
        local ARROW_W      = 22
        local GAP          = 4
        local PAD          = 3
        local INFO_W       = math.max(90, math.floor(FULL_W / 3) - 6)
        local IN_W         = INFO_W - 12
        local DOCK_W         = 3 + ARROW_W + GAP + INFO_W + GAP
        local OPEN_X         = 3 + ARROW_W + GAP
        local CLOSED_X       = DOCK_W + 6
        local ARROW_OPEN_X   = 3
        local ARROW_CLOSED_X = DOCK_W - ARROW_W
        local ARROW_Y        = -34
        local infoOpen       = false
        local infoEntry      = {}
        local fpsConn      = nil
        local fastInfo     = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        local slideInfo    = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

        local Dock = New("Frame", {
            Name = "InfoDock",
            Size = UDim2.new(0, DOCK_W, 0, FULL_H + PAD * 2),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Active = false,
            Visible = false,
            ZIndex = 2
        }, ScreenGui)

        AddScaled(Dock)

        local Panel = New("Frame", {
            Name = "InfoPanel",
            Size = UDim2.new(0, INFO_W, 1, -PAD * 2),
            Position = UDim2.new(0, CLOSED_X, 0, PAD),
            BackgroundColor3 = BG_MAIN,
            ZIndex = 2
        }, Dock)
        Corner(Panel, UDim.new(0, 10))
        table.insert(borderTargets, Stroke(Panel, ACCENT, 1.5))

        local Avatar = New("ImageLabel", {
            Size = UDim2.new(0, 34, 0, 34),
            Position = UDim2.new(0, 8, 0, 7),
            BackgroundColor3 = BG_CONTROL,
            Image = "",
            ZIndex = 3
        }, Panel)
        Corner(Avatar, UDim.new(1, 0))
        Stroke(Avatar, STROKE_COL, 1)

        local vDisplay = New("TextLabel", {
            Size = UDim2.new(1, -52, 0, 16),
            Position = UDim2.new(0, 46, 0, 8),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextColor3 = TEXT_MAIN,
            Text = lp.DisplayName,
            ZIndex = 3
        }, Panel)
        AttachMarquee(vDisplay)

        New("TextLabel", {
            Size = UDim2.new(1, -52, 0, 12),
            Position = UDim2.new(0, 46, 0, 24),
            BackgroundTransparency = 1,
            Font = Enum.Font.Gotham,
            TextSize = 9,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextColor3 = TEXT_DIM,
            Text = "@" .. lp.Name,
            ZIndex = 3
        }, Panel)

        New("Frame", {
            Size = UDim2.new(1, -16, 0, 1),
            Position = UDim2.new(0, 8, 0, 46),
            BackgroundColor3 = STROKE_COL,
            ZIndex = 3
        }, Panel)

        local Scroll = New("ScrollingFrame", {
            Size = UDim2.new(1, -8, 1, -54),
            Position = UDim2.new(0, 4, 0, 50),
            BackgroundTransparency = 1,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = SCROLL_COL,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ZIndex = 3
        }, Panel)
        New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, Scroll)

        local order = 0
        local function NextOrder()
            order = order + 1
            return order
        end

        local function Section(key)
            local lbl = New("TextLabel", {
                Size = UDim2.new(1, -4, 0, 16),
                BackgroundTransparency = 1,
                Font = Enum.Font.GothamBold,
                TextSize = 9,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = TEXT_DIM,
                Text = L(key),
                LayoutOrder = NextOrder(),
                ZIndex = 4
            }, Scroll)
            OnLang(lbl, function() lbl.Text = L(key) end)
        end

        Section("sec_lang")
        do
            local LangRow = New("Frame", {
                Size = UDim2.new(1, -4, 0, 26),
                BackgroundTransparency = 1,
                LayoutOrder = NextOrder(),
                ZIndex = 4
            }, Scroll)

            local langBtns = {}
            local function MarkLang()
                for code, b in pairs(langBtns) do
                    local on = (Settings.Language == code)
                    b.stroke.Color = on and ACCENT or STROKE_COL
                    b.stroke.Thickness = on and 1.5 or 1
                    b.btn.TextColor3 = on and ACCENT or TEXT_MAIN
                end
            end

            local defs = {
                { code = "en", text = "English",    x = 0,   pad = 0 },
                { code = "vi", text = "Tiếng Việt", x = 0.5, pad = 2 },
            }
            for _, d in ipairs(defs) do
                local btn = New("TextButton", {
                    Size = UDim2.new(0.5, -2, 1, 0),
                    Position = UDim2.new(d.x, d.pad, 0, 0),
                    BackgroundColor3 = BG_CONTROL,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 10,
                    TextScaled = true,
                    TextColor3 = TEXT_MAIN,
                    Text = d.text,
                    AutoButtonColor = false,
                    ZIndex = 5
                }, LangRow)
                Corner(btn, UDim.new(0, 6))
                New("UITextSizeConstraint", { MaxTextSize = 10, MinTextSize = 7 }, btn)
                New("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }, btn)
                langBtns[d.code] = { btn = btn, stroke = Stroke(btn, STROKE_COL, 1) }
                btn.MouseButton1Click:Connect(function() SetLanguage(d.code) end)
            end
            OnLang(LangRow, MarkLang)
        end

        Section("sec_startup")
        do
            local IntroRow = New("TextButton", {
                Size = UDim2.new(1, -4, 0, 28),
                BackgroundColor3 = BG_CONTROL,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = NextOrder(),
                ZIndex = 4
            }, Scroll)
            Corner(IntroRow, UDim.new(0, 6))

            local IntroLbl = New("TextLabel", {
                Size = UDim2.new(1, -40, 1, 0),
                Position = UDim2.new(0, 6, 0, 0),
                BackgroundTransparency = 1,
                Font = Enum.Font.GothamMedium,
                TextSize = 10,
                TextScaled = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = TEXT_MAIN,
                ZIndex = 5
            }, IntroRow)
            New("UITextSizeConstraint", { MaxTextSize = 10, MinTextSize = 7 }, IntroLbl)
            OnLang(IntroLbl, function() IntroLbl.Text = L("intro_anim") end)

            local IntroTrack = New("Frame", {
                Size = UDim2.new(0, 26, 0, 14),
                Position = UDim2.new(1, -32, 0.5, -7),
                BackgroundColor3 = BG_OFF,
                ZIndex = 5
            }, IntroRow)
            Corner(IntroTrack, UDim.new(1, 0))
            local IntroKnob = New("Frame", {
                Size = UDim2.new(0, 10, 0, 10),
                Position = UDim2.new(0, 2, 0.5, -5),
                BackgroundColor3 = WHITE,
                ZIndex = 6
            }, IntroTrack)
            Corner(IntroKnob, UDim.new(1, 0))

            local function PaintIntro(animate)
                local on = Settings.Intro
                local col = on and ACCENT or BG_OFF
                local pos = on and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)
                if animate then
                    Tween(IntroTrack, fastInfo, { BackgroundColor3 = col })
                    Tween(IntroKnob, fastInfo, { Position = pos })
                else
                    IntroTrack.BackgroundColor3 = col
                    IntroKnob.Position = pos
                end
            end
            PaintIntro(false)

            IntroRow.MouseButton1Click:Connect(function()
                Settings.Intro = not Settings.Intro
                SaveSettings()
                PaintIntro(true)
            end)
        end

        Section("sec_shader")
        do
            local names = Shader.Names
            local idx = 1
            local level = 100

            local ShRow = New("Frame", {
                Size = UDim2.new(1, -4, 0, 28),
                BackgroundColor3 = BG_CONTROL,
                LayoutOrder = NextOrder(),
                ZIndex = 4
            }, Scroll)
            Corner(ShRow, UDim.new(0, 6))

            local ShName = New("TextButton", {
                Size = UDim2.new(1, -48, 1, 0),
                Position = UDim2.new(0, 24, 0, 0),
                BackgroundTransparency = 1,
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                TextScaled = true,
                TextColor3 = TEXT_DIM,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 5
            }, ShRow)
            New("UITextSizeConstraint", { MaxTextSize = 10, MinTextSize = 7 }, ShName)

            local LvRow = New("Frame", {
                Size = UDim2.new(1, -4, 0, 24),
                BackgroundColor3 = BG_CONTROL,
                LayoutOrder = NextOrder(),
                ZIndex = 4
            }, Scroll)
            Corner(LvRow, UDim.new(0, 6))

            local LvLabel = New("TextLabel", {
                Size = UDim2.new(1, -48, 1, 0),
                Position = UDim2.new(0, 24, 0, 0),
                BackgroundTransparency = 1,
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                TextColor3 = TEXT_DIM,
                ZIndex = 5
            }, LvRow)

            local function Paint()
                local on = names[idx] ~= "Off"
                ShName.Text = on and names[idx] or L("shader_off")
                ShName.TextColor3 = on and ACCENT or TEXT_DIM
                LvLabel.Text = level .. "%"
                LvLabel.TextColor3 = on and TEXT_MAIN or TEXT_DIM
            end

            local function StepPreset(d)
                idx = (idx - 1 + d) % #names + 1
                Paint()
                Shader.Apply(names[idx], level / 100)
            end

            local function StepLevel(d)
                level = math.clamp(level + d, 10, 100)
                Paint()
                if names[idx] ~= "Off" then Shader.Apply(names[idx], level / 100, 0.2) end
            end

            local function Arrow(parent, text, xPos, fn)
                local b = New("TextButton", {
                    Size = UDim2.new(0, 22, 1, 0),
                    Position = xPos,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamBold,
                    TextSize = 14,
                    TextColor3 = ACCENT,
                    Text = text,
                    ZIndex = 5
                }, parent)
                b.MouseButton1Click:Connect(fn)
            end
            Arrow(ShRow, "<", UDim2.new(0, 0, 0, 0), function() StepPreset(-1) end)
            Arrow(ShRow, ">", UDim2.new(1, -22, 0, 0), function() StepPreset(1) end)
            Arrow(LvRow, "-", UDim2.new(0, 0, 0, 0), function() StepLevel(-10) end)
            Arrow(LvRow, "+", UDim2.new(1, -22, 0, 0), function() StepLevel(10) end)
            ShName.MouseButton1Click:Connect(function() StepPreset(1) end)

            local shaderListener = function(name, lv)
                for i, n in ipairs(names) do
                    if n == name then idx = i end
                end
                level = math.clamp(math.floor((tonumber(lv) or 1) * 10 + 0.5) * 10, 10, 100)
                Paint()
            end
            table.insert(Shader.Listeners, shaderListener)
            Track(function()
                local i = table.find(Shader.Listeners, shaderListener)
                if i then table.remove(Shader.Listeners, i) end
            end)

            OnLang(ShName, Paint)
            Paint()
        end

        Section("sec_theme")
        do
            local ThRow = New("Frame", {
                Size = UDim2.new(1, -4, 0, 28),
                BackgroundColor3 = BG_CONTROL,
                LayoutOrder = NextOrder(),
                ZIndex = 4
            }, Scroll)
            Corner(ThRow, UDim.new(0, 6))

            local ThName = New("TextButton", {
                Size = UDim2.new(1, -48, 1, 0),
                Position = UDim2.new(0, 24, 0, 0),
                BackgroundTransparency = 1,
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                TextColor3 = ACCENT,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 5
            }, ThRow)
            AttachMarquee(ThName)

            local function PaintTheme()
                ThName.Text = Library:GetTheme() or "-"
            end

            local function StepTheme(d)
                local list = Themes.list
                if #list == 0 then return end
                local idx = table.find(list, Themes.current) or 1
                idx = (idx - 1 + d) % #list + 1
                ApplyTheme(list[idx].Name)
            end

            local function ThemeArrow(text, xPos, d)
                local b = New("TextButton", {
                    Size = UDim2.new(0, 22, 1, 0),
                    Position = xPos,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamBold,
                    TextSize = 14,
                    TextColor3 = ACCENT,
                    Text = text,
                    ZIndex = 5
                }, ThRow)
                b.MouseButton1Click:Connect(function() StepTheme(d) end)
            end
            ThemeArrow("<", UDim2.new(0, 0, 0, 0), -1)
            ThemeArrow(">", UDim2.new(1, -22, 0, 0), 1)
            ThName.MouseButton1Click:Connect(function() StepTheme(1) end)

            Track(Library:OnThemeChanged(PaintTheme))
            PaintTheme()
        end

        Section("sec_size")
        do
            local STEPS   = { 0.5, 0.6, 0.75, 0.9, 1 }
            local PRESETS = { 0.5, 0.75, 1 }

            local SzRow = New("Frame", {
                Size = UDim2.new(1, -4, 0, 28),
                BackgroundColor3 = BG_CONTROL,
                LayoutOrder = NextOrder(),
                ZIndex = 4
            }, Scroll)
            Corner(SzRow, UDim.new(0, 6))

            local SzName = New("TextLabel", {
                Size = UDim2.new(1, -48, 1, 0),
                Position = UDim2.new(0, 24, 0, 0),
                BackgroundTransparency = 1,
                Font = Enum.Font.GothamBold,
                TextSize = 12,
                TextColor3 = ACCENT,
                Text = "",
                ZIndex = 5
            }, SzRow)

            local ChipRow = New("Frame", {
                Size = UDim2.new(1, -4, 0, 24),
                BackgroundTransparency = 1,
                LayoutOrder = NextOrder(),
                ZIndex = 4
            }, Scroll)
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 4),
                SortOrder = Enum.SortOrder.LayoutOrder
            }, ChipRow)

            local chips = {}
            local function PaintSize()
                SzName.Text = string.format("%d%%", math.floor(scaleNow * 100 + 0.5))
                for _, c in ipairs(chips) do
                    local on = math.abs(scaleNow - c.value) < 0.01
                    c.stroke.Color = on and ACCENT or STROKE_COL
                    c.stroke.Thickness = on and 1.5 or 1
                    c.btn.TextColor3 = on and ACCENT or TEXT_MAIN
                end
            end

            for i, v in ipairs(PRESETS) do
                local btn = New("TextButton", {
                    Size = UDim2.new(1 / #PRESETS, -3, 1, 0),
                    BackgroundColor3 = BG_CONTROL,
                    Font = Enum.Font.GothamBold,
                    TextSize = 10,
                    TextColor3 = TEXT_MAIN,
                    Text = string.format("%d%%", math.floor(v * 100 + 0.5)),
                    AutoButtonColor = false,
                    LayoutOrder = i,
                    ZIndex = 5
                }, ChipRow)
                Corner(btn, UDim.new(0, 6))
                local st = Stroke(btn, STROKE_COL, 1)
                table.insert(chips, { btn = btn, stroke = st, value = v })
                btn.MouseButton1Click:Connect(function() SetUIScale(v) end)
            end

            local function StepSize(d)
                local idx = 1
                for i, v in ipairs(STEPS) do
                    if scaleNow >= v - 0.01 then idx = i end
                end
                SetUIScale(STEPS[math.clamp(idx + d, 1, #STEPS)])
            end

            local function SizeArrow(text, xPos, d)
                local b = New("TextButton", {
                    Size = UDim2.new(0, 22, 1, 0),
                    Position = xPos,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamBold,
                    TextSize = 14,
                    TextColor3 = ACCENT,
                    Text = text,
                    ZIndex = 5
                }, SzRow)
                b.MouseButton1Click:Connect(function() StepSize(d) end)
            end
            SizeArrow("-", UDim2.new(0, 0, 0, 0), -1)
            SizeArrow("+", UDim2.new(1, -22, 0, 0), 1)

            table.insert(scaleListeners, PaintSize)
            Track(function()
                local i = table.find(scaleListeners, PaintSize)
                if i then table.remove(scaleListeners, i) end
            end)
            Track(Library:OnThemeChanged(PaintSize))
            PaintSize()
        end

        Section("sec_border")

        local RainbowRow = New("TextButton", {
            Size = UDim2.new(1, -4, 0, 28),
            BackgroundColor3 = BG_CONTROL,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = NextOrder(),
            ZIndex = 4
        }, Scroll)
        Corner(RainbowRow, UDim.new(0, 6))
        local RainbowLbl = New("TextLabel", {
            Size = UDim2.new(1, -40, 1, 0),
            Position = UDim2.new(0, 6, 0, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextColor3 = TEXT_MAIN,
            Text = L("rainbow"),
            ZIndex = 5
        }, RainbowRow)
        OnLang(RainbowLbl, function() RainbowLbl.Text = L("rainbow") end)
        local SwTrack = New("Frame", {
            Size = UDim2.new(0, 26, 0, 14),
            Position = UDim2.new(1, -32, 0.5, -7),
            BackgroundColor3 = ACCENT,
            ZIndex = 5
        }, RainbowRow)
        Corner(SwTrack, UDim.new(1, 0))
        local SwKnob = New("Frame", {
            Size = UDim2.new(0, 10, 0, 10),
            Position = UDim2.new(1, -12, 0.5, -5),
            BackgroundColor3 = WHITE,
            ZIndex = 6
        }, SwTrack)
        Corner(SwKnob, UDim.new(1, 0))

        local function UpdateSwitch()
            Tween(SwTrack, fastInfo, { BackgroundColor3 = rainbowOn and ACCENT or BG_OFF })
            Tween(SwKnob, fastInfo, { Position = rainbowOn and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5) })
        end

        SwTrack.BackgroundColor3 = rainbowOn and ACCENT or BG_OFF
        SwKnob.Position = rainbowOn and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)
        Track(Library:OnThemeChanged(function() UpdateSwitch() end))

        local SWATCH_COLORS = {
            ACCENT,
            Color3.fromRGB(150, 90, 255),
            Color3.fromRGB(255, 95, 170),
            Color3.fromRGB(255, 85, 85),
            Color3.fromRGB(255, 150, 60),
            Color3.fromRGB(255, 215, 70),
            Color3.fromRGB(80, 220, 120),
            WHITE,
        }
        local cell = math.max(14, math.floor((IN_W - 12) / 4))
        local Grid = New("Frame", {
            Size = UDim2.new(1, -4, 0, cell * 2 + 4),
            BackgroundTransparency = 1,
            LayoutOrder = NextOrder(),
            ZIndex = 4
        }, Scroll)
        New("UIGridLayout", {
            CellSize = UDim2.new(0, cell, 0, cell),
            CellPadding = UDim2.new(0, 4, 0, 4),
            SortOrder = Enum.SortOrder.LayoutOrder
        }, Grid)

        local swatches = {}
        local function MarkSwatch(selected)
            for _, s in ipairs(swatches) do
                s.stroke.Transparency = (s.btn == selected) and 0 or 1
            end
        end

        for i, col in ipairs(SWATCH_COLORS) do
            local btn = New("TextButton", {
                BackgroundColor3 = col,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = i,
                ZIndex = 5
            }, Grid)
            Corner(btn, UDim.new(0, 6))
            local st = Stroke(btn, WHITE, 1.5, 1)
            table.insert(swatches, { btn = btn, stroke = st })
            btn.MouseButton1Click:Connect(function()
                borderColor = (i == 1) and ACCENT or col
                SetRainbow(false)
                UpdateSwitch()
                MarkSwatch(btn)
            end)
        end

        RainbowRow.MouseButton1Click:Connect(function()
            SetRainbow(not rainbowOn)
            UpdateSwitch()
            if rainbowOn then MarkSwatch(nil) end
        end)

        Section("sec_bg")

        local bgMode      = "icon"
        local customImage = ""

        local Tiles = New("Frame", {
            Size = UDim2.new(1, -4, 0, 38),
            BackgroundTransparency = 1,
            LayoutOrder = NextOrder(),
            ZIndex = 4
        }, Scroll)

        local TileIcon = New("ImageButton", {
            Size = UDim2.new(0.5, -2, 1, 0),
            BackgroundColor3 = BG_CONTROL,
            Image = ToggleIcon.Image,
            ScaleType = Enum.ScaleType.Crop,
            AutoButtonColor = false,
            ZIndex = 5
        }, Tiles)
        Corner(TileIcon, UDim.new(0, 6))
        local TileIconStroke = Stroke(TileIcon, ACCENT, 1.5)
        local TileCap = New("TextLabel", {
            Size = UDim2.new(1, 0, 0, 13),
            Position = UDim2.new(0, 0, 1, -13),
            BackgroundColor3 = Color3.fromRGB(0, 0, 0),
            BackgroundTransparency = 0.35,
            Font = Enum.Font.GothamBold,
            TextSize = 9,
            TextColor3 = WHITE,
            Text = L("tile_icon"),
            ZIndex = 6
        }, TileIcon)
        Corner(TileCap, UDim.new(0, 6))
        OnLang(TileCap, function() TileCap.Text = L("tile_icon") end)

        local TileNone = New("TextButton", {
            Size = UDim2.new(0.5, -2, 1, 0),
            Position = UDim2.new(0.5, 2, 0, 0),
            BackgroundColor3 = BG_CONTROL,
            Font = Enum.Font.GothamMedium,
            TextSize = 10,
            TextColor3 = TEXT_MAIN,
            Text = L("tile_plain"),
            AutoButtonColor = false,
            ZIndex = 5
        }, Tiles)
        Corner(TileNone, UDim.new(0, 6))
        local TileNoneStroke = Stroke(TileNone, STROKE_COL, 1)
        OnLang(TileNone, function() TileNone.Text = L("tile_plain") end)

        local function RefreshTiles()
            TileIconStroke.Color = (bgMode == "icon") and ACCENT or STROKE_COL
            TileIconStroke.Thickness = (bgMode == "icon") and 1.5 or 1
            TileNoneStroke.Color = (bgMode == "none") and ACCENT or STROKE_COL
            TileNoneStroke.Thickness = (bgMode == "none") and 1.5 or 1
        end

        local function ApplyBg()
            if bgMode == "none" then
                BgImage.Visible = false
            else
                BgImage.Image = (bgMode == "icon") and ToggleIcon.Image or customImage
                BgImage.Visible = true
            end
            RefreshTiles()
        end

        TileIcon.MouseButton1Click:Connect(function()
            bgMode = "icon"
            ApplyBg()
        end)
        TileNone.MouseButton1Click:Connect(function()
            bgMode = "none"
            ApplyBg()
        end)
        ToggleIcon:GetPropertyChangedSignal("Image"):Connect(function()
            TileIcon.Image = ToggleIcon.Image
            if bgMode == "icon" then ApplyBg() end
        end)

        local OpRow = New("Frame", {
            Size = UDim2.new(1, -4, 0, 24),
            BackgroundColor3 = BG_CONTROL,
            LayoutOrder = NextOrder(),
            ZIndex = 4
        }, Scroll)
        Corner(OpRow, UDim.new(0, 6))
        local OpLabel = New("TextLabel", {
            Size = UDim2.new(1, -48, 1, 0),
            Position = UDim2.new(0, 24, 0, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            TextSize = 10,
            TextColor3 = TEXT_MAIN,
            ZIndex = 5
        }, OpRow)

        local function RefreshOpacity()
            OpLabel.Text = math.floor((1 - BgImage.ImageTransparency) * 100 + 0.5) .. "%"
        end
        local function StepOpacity(d)
            BgImage.ImageTransparency = math.clamp(math.floor((BgImage.ImageTransparency + d) * 100 + 0.5) / 100, 0.3, 0.95)
            RefreshOpacity()
        end
        local function StepButton(text, xPos, delta)
            local b = New("TextButton", {
                Size = UDim2.new(0, 22, 1, 0),
                Position = xPos,
                BackgroundTransparency = 1,
                Font = Enum.Font.GothamBold,
                TextSize = 14,
                TextColor3 = ACCENT,
                Text = text,
                ZIndex = 5
            }, OpRow)
            b.MouseButton1Click:Connect(function() StepOpacity(delta) end)
        end
        StepButton("-", UDim2.new(0, 0, 0, 0), 0.1)
        StepButton("+", UDim2.new(1, -22, 0, 0), -0.1)
        RefreshOpacity()

        local IdBox = New("TextBox", {
            Size = UDim2.new(1, -4, 0, 24),
            BackgroundColor3 = BG_CONTROL,
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextColor3 = TEXT_MAIN,
            PlaceholderText = L("id_ph"),
            PlaceholderColor3 = TEXT_DIM,
            Text = "",
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = NextOrder(),
            ZIndex = 5
        }, Scroll)
        Corner(IdBox, UDim.new(0, 6))
        New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, IdBox)
        OnLang(IdBox, function() IdBox.PlaceholderText = L("id_ph") end)

        IdBox.FocusLost:Connect(function()
            local t = (IdBox.Text:gsub("%s+", ""))
            if t == "" then return end
            if t:match("^%d+$") then t = "rbxassetid://" .. t end
            if not t:match("^rbxassetid://%d+$") then
                Library:Notify({ Type = "warning", Title = L("bg_title"), Content = L("bg_invalid"), Duration = 3, Silent = true })
                return
            end
            customImage = t
            bgMode = "custom"
            ApplyBg()
        end)

        ApplyBg()

        Section("sec_info")

        local function Row(label)
            local f = New("Frame", {
                Size = UDim2.new(1, -4, 0, 32),
                BackgroundColor3 = BG_CONTROL,
                LayoutOrder = NextOrder(),
                ZIndex = 4
            }, Scroll)
            Corner(f, UDim.new(0, 6))
            local cap = New("TextLabel", {
                Size = UDim2.new(1, -10, 0, 12),
                Position = UDim2.new(0, 6, 0, 3),
                BackgroundTransparency = 1,
                Font = Enum.Font.Gotham,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = TEXT_DIM,
                Text = L(label),
                ZIndex = 5
            }, f)
            OnLang(cap, function() cap.Text = L(label) end)
            local valueLbl = New("TextLabel", {
                Size = UDim2.new(1, -10, 0, 14),
                Position = UDim2.new(0, 6, 0, 15),
                BackgroundTransparency = 1,
                Font = Enum.Font.GothamBold,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextColor3 = TEXT_MAIN,
                Text = "-",
                ZIndex = 5
            }, f)
            AttachMarquee(valueLbl)
            return valueLbl
        end

        local vId    = Row("f_userid")
        local vAge   = Row("f_age")
        local vMem   = Row("f_plan")
        local vTeam  = Row("f_team")
        local vHp    = Row("f_hp")
        local vSpeed = Row("f_speed")
        local vJump  = Row("f_jump")
        local vPos   = Row("f_pos")
        local vPing  = Row("f_ping")
        local vFps   = Row("f_fps")

        do
            local posRow = vPos.Parent

            New("TextLabel", {
                Size = UDim2.new(0, 30, 0, 12),
                Position = UDim2.new(1, -36, 0, 3),
                BackgroundTransparency = 1,
                Font = Enum.Font.GothamBold,
                TextSize = 9,
                TextXAlignment = Enum.TextXAlignment.Right,
                TextColor3 = ACCENT,
                Text = "COPY",
                ZIndex = 5
            }, posRow)

            local CopyBtn = New("TextButton", {
                Size = UDim2.new(1, 0, 1, 0),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 7
            }, posRow)

            CopyBtn.MouseButton1Click:Connect(function()
                local char = lp.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if not root then return end
                local p = root.Position
                local text = string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z)

                local ok = false
                if type(setclipboard) == "function" then
                    ok = pcall(setclipboard, text)
                elseif type(toclipboard) == "function" then
                    ok = pcall(toclipboard, text)
                end

                if ok then
                    Tween(posRow, fastInfo, { BackgroundColor3 = ACCENT_DARK })
                    Delay(0.15, function()
                        if posRow and posRow.Parent then
                            Tween(posRow, TweenInfo.new(0.3), { BackgroundColor3 = BG_CONTROL })
                        end
                    end)
                    Library:Notify({ Type = "success", Title = L("copy_title"), Content = L("copy_done", text), Duration = 2, Silent = true })
                else
                    Library:Notify({ Type = "error", Title = L("copy_title"), Content = L("copy_unsupported"), Duration = 3, Silent = true })
                end
            end)
        end

        vId.Text  = tostring(lp.UserId)
        OnLang(vAge, function()
            vAge.Text = L("days", lp.AccountAge)
            vMem.Text = (lp.MembershipType == Enum.MembershipType.Premium) and L("premium") or L("standard")
        end)

        Spawn(function()
            local ok, img = pcall(function()
                return Players:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
            end)
            if ok and img and Avatar.Parent then Avatar.Image = img end
        end)

        local function Refresh()
            local char = lp.Character
            local hum  = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")

            vTeam.Text = lp.Team and lp.Team.Name or L("no_team")

            if hum then
                vHp.Text    = string.format("%d / %d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth + 0.5))
                vSpeed.Text = tostring(math.floor(hum.WalkSpeed * 10 + 0.5) / 10)
                if hum.UseJumpPower then
                    vJump.Text = tostring(math.floor(hum.JumpPower * 10 + 0.5) / 10)
                else
                    vJump.Text = tostring(math.floor(hum.JumpHeight * 10 + 0.5) / 10)
                end
            else
                vHp.Text, vSpeed.Text, vJump.Text = "-", "-", "-"
            end

            if root then
                local p = root.Position
                vPos.Text = string.format("%d  %d  %d", math.floor(p.X + 0.5), math.floor(p.Y + 0.5), math.floor(p.Z + 0.5))
            else
                vPos.Text = "-"
            end

            local okPing, ping = pcall(function() return lp:GetNetworkPing() end)
            vPing.Text = okPing and (math.floor(ping * 1000) .. " ms") or "-"
        end

        OnLang(vTeam, Refresh)

        local Arrow = New("TextButton", {
            Name = "InfoArrow",
            Size = UDim2.new(0, ARROW_W, 0, 64),
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, ARROW_CLOSED_X, 0.5, ARROW_Y),
            BackgroundColor3 = BG_MAIN,
            Text = "i",
            TextColor3 = ACCENT,
            Font = Enum.Font.GothamBold,
            TextSize = 14,
            AutoButtonColor = false,
            ZIndex = 6
        }, Dock)
        Corner(Arrow, UDim.new(0, 8))
        table.insert(borderTargets, Stroke(Arrow, ACCENT, 1.5))

        local function StartLive()
            if fpsConn then return end
            local frames, acc = 0, 0
            Refresh()
            fpsConn = Track(RunService.Heartbeat:Connect(function(dt)
                frames = frames + 1
                acc = acc + dt
                if acc < 1 then return end
                vFps.Text = math.floor(frames / acc + 0.5) .. " FPS"
                frames, acc = 0, 0
                Refresh()
            end))
        end

        local function StopLive()
            if fpsConn then
                fpsConn:Disconnect()
                fpsConn = nil
            end
        end

        local function SetInfo(open)
            infoOpen = open
            SwitchLeftDock(infoEntry, open)
            Arrow.Text = open and ">" or "i"
            Tween(Panel, slideInfo, { Position = UDim2.new(0, open and OPEN_X or CLOSED_X, 0, PAD) })
            Tween(Arrow, slideInfo, { Position = UDim2.new(0, open and ARROW_OPEN_X or ARROW_CLOSED_X, 0.5, ARROW_Y) })
            if open then StartLive() else StopLive() end
        end

        Arrow.MouseButton1Click:Connect(function()
            SetInfo(not infoOpen)
        end)

        infoEntry.Close  = function() if infoOpen then SetInfo(false) end end
        infoEntry.Handle = function(v) Arrow.Visible = v end
        table.insert(leftDocks, infoEntry)
        Skin("Panel", { Root = Panel, Handle = Arrow, Dock = Dock, kind = "info" })

        local function Sync()
            local sz, pos = MainFrame.Size, MainFrame.Position
            local ready = MainFrame.Visible and sz.X.Offset >= FULL_W - 2 and sz.Y.Offset >= FULL_H - 2
            if Dock.Visible ~= ready then Dock.Visible = ready end
            if ready then
                Dock.Position = UDim2.new(pos.X.Scale, math.floor(pos.X.Offset - DOCK_W * scaleNow), pos.Y.Scale, math.floor(pos.Y.Offset - PAD * scaleNow))
                if infoOpen then StartLive() end
            else
                StopLive()
            end
        end

        MainFrame:GetPropertyChangedSignal("Position"):Connect(Sync)
        MainFrame:GetPropertyChangedSignal("Size"):Connect(Sync)
        MainFrame:GetPropertyChangedSignal("Visible"):Connect(Sync)
        Sync()
    end

    do
        local ARROW_W        = 22
        local GAP            = 4
        local PAD            = 3
        local INFO_W         = math.max(90, math.floor(FULL_W / 3) - 6)
        local DOCK_W         = 3 + ARROW_W + GAP + INFO_W + GAP
        local OPEN_X         = 3 + ARROW_W + GAP
        local CLOSED_X       = DOCK_W + 6
        local ARROW_OPEN_X   = 3
        local ARROW_CLOSED_X = DOCK_W - ARROW_W
        local ARROW_Y        = 34
        local termEntry      = {}
        local panelOpen      = false
        local slideInfo      = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

        local ROW_H   = 13
        local OK_COL  = Color3.fromRGB(80, 220, 120)
        local BAD_COL = Color3.fromRGB(255, 80, 80)
        local FUNCS = {
            "getgenv", "getrenv", "getfenv", "setfenv", "getgc", "getinstances", "getnilinstances",
            "getloadedmodules", "getscripts", "getrunningscripts", "getsenv", "getscriptbytecode",
            "getscripthash", "getscriptclosure", "decompile", "loadstring", "hookfunction",
            "hookmetamethod", "newcclosure", "iscclosure", "islclosure", "clonefunction", "checkcaller",
            "getrawmetatable", "setrawmetatable", "setreadonly", "isreadonly", "getnamecallmethod",
            "setnamecallmethod", "getcallingscript", "fireclickdetector", "fireproximityprompt",
            "firetouchinterest", "firesignal", "getconnections", "sethiddenproperty",
            "gethiddenproperty", "isnetworkowner", "cloneref", "compareinstances", "gethui",
            "request", "http_request", "syn.request", "http.request", "readfile", "writefile",
            "appendfile", "isfile", "isfolder", "makefolder", "listfiles", "delfile", "delfolder",
            "loadfile", "dofile", "getcustomasset", "setclipboard", "toclipboard", "queue_on_teleport",
            "identifyexecutor", "getexecutorname", "setfpscap", "getfpscap", "mouse1click",
            "mousemoverel", "keypress", "keyrelease", "debug.getinfo", "debug.getupvalue",
            "debug.getupvalues", "debug.setupvalue", "debug.getconstants", "debug.getconstant",
            "debug.getproto", "debug.getprotos", "debug.getstack", "debug.setstack", "crypt.base64encode",
            "crypt.base64decode", "crypt.hash", "Drawing", "WebSocket", "base64_encode", "base64_decode",
            "lz4compress", "lz4decompress", "messagebox", "rconsoleprint", "printidentity"
        }

        local Dock = New("Frame", {
            Name = "TerminalDock",
            Size = UDim2.new(0, DOCK_W, 0, FULL_H + PAD * 2),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Active = false,
            Visible = false,
            ZIndex = 2
        }, ScreenGui)

        AddScaled(Dock)

        local Panel = New("Frame", {
            Name = "TerminalPanel",
            Size = UDim2.new(0, INFO_W, 1, -PAD * 2),
            Position = UDim2.new(0, CLOSED_X, 0, PAD),
            BackgroundColor3 = BG_MAIN,
            ZIndex = 2
        }, Dock)
        Corner(Panel, UDim.new(0, 10))
        table.insert(borderTargets, Stroke(Panel, ACCENT, 1.5))

        local TitleLbl = New("TextLabel", {
            Size = UDim2.new(1, -40, 0, 18),
            Position = UDim2.new(0, 8, 0, 4),
            BackgroundTransparency = 1,
            Font = Enum.Font.Code,
            TextSize = 10,
            TextColor3 = ACCENT,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = "> functions",
            ZIndex = 3
        }, Panel)

        local CopyBtn = New("TextButton", {
            Size = UDim2.new(0, 28, 0, 16),
            Position = UDim2.new(1, -33, 0, 5),
            BackgroundColor3 = BG_MAIN,
            Font = Enum.Font.Code,
            TextSize = 9,
            TextColor3 = ACCENT,
            Text = "copy",
            AutoButtonColor = false,
            ZIndex = 4
        }, Panel)
        Corner(CopyBtn, UDim.new(0, 5))
        table.insert(borderTargets, Stroke(CopyBtn, ACCENT, 1))

        New("Frame", {
            Size = UDim2.new(1, -16, 0, 1),
            Position = UDim2.new(0, 8, 0, 25),
            BackgroundColor3 = STROKE_COL,
            ZIndex = 3
        }, Panel)

        local Screen = New("ScrollingFrame", {
            Size = UDim2.new(1, -12, 1, -34),
            Position = UDim2.new(0, 6, 0, 29),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = ACCENT,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            CanvasSize = UDim2.new(0, 0, 0, #FUNCS * ROW_H),
            ZIndex = 3
        }, Panel)

        local marks = {}
        for i, name in ipairs(FUNCS) do
            New("TextLabel", {
                Size = UDim2.new(1, -18, 0, ROW_H),
                Position = UDim2.new(0, 0, 0, (i - 1) * ROW_H),
                BackgroundTransparency = 1,
                Font = Enum.Font.Code,
                TextSize = 9,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextColor3 = TEXT_MAIN,
                Text = name .. ":",
                ZIndex = 4
            }, Screen)
            marks[i] = New("TextLabel", {
                Size = UDim2.new(0, 16, 0, ROW_H),
                Position = UDim2.new(1, -16, 0, (i - 1) * ROW_H),
                BackgroundTransparency = 1,
                Font = Enum.Font.Code,
                TextSize = 9,
                TextXAlignment = Enum.TextXAlignment.Right,
                TextColor3 = TEXT_DIM,
                Text = "",
                ZIndex = 4
            }, Screen)
        end

        local function Resolve(path)
            local ok, base = pcall(getfenv)
            if not ok or type(base) ~= "table" then return nil end
            local v = base
            for part in string.gmatch(path, "[^%.]+") do
                if type(v) ~= "table" and type(v) ~= "userdata" then return nil end
                local okIdx, r = pcall(function() return v[part] end)
                if not okIdx then return nil end
                v = r
            end
            return v
        end

        local report = ""

        local function RunCheck()
            local supported = 0
            local lines = {}
            for i, name in ipairs(FUNCS) do
                local ok = Resolve(name) ~= nil
                if ok then supported = supported + 1 end
                marks[i].Text = ok and "✅" or "❌"
                marks[i].TextColor3 = ok and OK_COL or BAD_COL
                lines[i] = name .. ": " .. (ok and "✅" or "❌")
            end
            TitleLbl.Text = "> " .. supported .. "/" .. #FUNCS
            local okEx, exName = pcall(function()
                if identifyexecutor then return (identifyexecutor()) end
                if getexecutorname then return getexecutorname() end
                return "unknown"
            end)
            report = "Executor: " .. tostring(okEx and exName or "unknown")
                .. "\nSupported: " .. supported .. "/" .. #FUNCS
                .. "\n" .. table.concat(lines, "\n")
        end

        local copyBusy = false
        CopyBtn.MouseButton1Click:Connect(function()
            if copyBusy then return end
            copyBusy = true
            if report == "" then RunCheck() end
            local fn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
            local ok = false
            if fn then ok = pcall(fn, report) end
            CopyBtn.Text = ok and "ok" or "no"
            Delay(1.2, function()
                CopyBtn.Text = "copy"
                copyBusy = false
            end)
        end)

        local Arrow = New("TextButton", {
            Name = "TerminalArrow",
            Size = UDim2.new(0, ARROW_W, 0, 64),
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, ARROW_CLOSED_X, 0.5, ARROW_Y),
            BackgroundColor3 = BG_MAIN,
            Text = "fn",
            TextColor3 = ACCENT,
            Font = Enum.Font.GothamBold,
            TextSize = 14,
            AutoButtonColor = false,
            ZIndex = 6
        }, Dock)
        Corner(Arrow, UDim.new(0, 8))
        table.insert(borderTargets, Stroke(Arrow, ACCENT, 1.5))

        local function SetOpen(open)
            panelOpen = open
            SwitchLeftDock(termEntry, open)
            Arrow.Text = open and ">" or "fn"
            Tween(Panel, slideInfo, { Position = UDim2.new(0, open and OPEN_X or CLOSED_X, 0, PAD) })
            Tween(Arrow, slideInfo, { Position = UDim2.new(0, open and ARROW_OPEN_X or ARROW_CLOSED_X, 0.5, ARROW_Y) })
            if open then RunCheck() end
        end

        Arrow.MouseButton1Click:Connect(function()
            SetOpen(not panelOpen)
        end)

        termEntry.Close  = function() if panelOpen then SetOpen(false) end end
        termEntry.Handle = function(v) Arrow.Visible = v end
        table.insert(leftDocks, termEntry)
        Skin("Panel", { Root = Panel, Handle = Arrow, Dock = Dock, kind = "functions" })

        local function Sync()
            local sz, pos = MainFrame.Size, MainFrame.Position
            local ready = MainFrame.Visible and sz.X.Offset >= FULL_W - 2 and sz.Y.Offset >= FULL_H - 2
            if Dock.Visible ~= ready then Dock.Visible = ready end
            if ready then
                Dock.Position = UDim2.new(pos.X.Scale, math.floor(pos.X.Offset - DOCK_W * scaleNow), pos.Y.Scale, math.floor(pos.Y.Offset - PAD * scaleNow))
            end
        end

        MainFrame:GetPropertyChangedSignal("Position"):Connect(Sync)
        MainFrame:GetPropertyChangedSignal("Size"):Connect(Sync)
        MainFrame:GetPropertyChangedSignal("Visible"):Connect(Sync)
        Sync()
    end

    local function CmdHide()
        if destroyed then return end
        cmdHidden = true
        CloseMenu()
        MobileToggle.Visible = false
    end

    local function CmdShow()
        if destroyed then return end
        cmdHidden = false
        MobileToggle.Visible = true
        OpenMenu()
    end

    local cmdEntry = { hide = CmdHide, show = CmdShow }
    table.insert(cmdWindows, cmdEntry)
    InitMenuCommands()

    if ToggleKey then
        Track(UserInputService.InputBegan:Connect(function(input, processed)
            if processed or UserInputService:GetFocusedTextBox() then return end
            if input.KeyCode == ToggleKey then
                ToggleMenu()
            end
        end))
    end

    local function Cleanup(keepGui)
        if destroyed then return end
        RunResets()
        destroyed = true
        usedSlots[slot] = nil
        Themes.roots[ScreenGui] = nil

        local ci = table.find(cmdWindows, cmdEntry)
        if ci then table.remove(cmdWindows, ci) end
        local wi = Window and table.find(allWindows, Window)
        if wi then table.remove(allWindows, wi) end

        for root in pairs(SkinEntries) do
            if root == ScreenGui or root:IsDescendantOf(ScreenGui) then SkinEntries[root] = nil end
        end
        if not keepGui then CancelTweensIn(ScreenGui) end
        winJan:Cleanup()

        if activeConfirmGui and activeConfirmGui.Parent then
            pcall(function() activeConfirmGui:Destroy() end)
        end
        activeConfirmGui = nil

        if keepGui then
            for _, child in ipairs(ScreenGui:GetChildren()) do
                if child.Name ~= "CyberVibe_Shatter" then pcall(function() child:Destroy() end) end
            end
        else
            pcall(function() ScreenGui:Destroy() end)
        end

        if Window then
            local function Noop() end
            local function Release(tbl)
                for k, v in pairs(tbl) do
                    if type(v) == "function" then tbl[k] = Noop end
                end
            end
            if type(Window.Secondary) == "table" then Release(Window.Secondary) end
            Release(Window)
            for _, field in ipairs({ "Pages", "TabButtons", "Flags" }) do
                if type(Window[field]) == "table" then table.clear(Window[field]) end
            end
            Window.Secondary = nil
            Window.Destroyed = true
        end

        if #allWindows == 0 then GlobalTeardown() end
    end

    ScreenGui.AncestryChanged:Connect(function(_, parent)
        if not parent then Cleanup() end
    end)

    DestroyBtn.MouseButton1Click:Connect(function()
        if destroyed or (activeConfirmGui and activeConfirmGui.Parent) then return end

        local ConfirmGui = New("ScreenGui", {
            Name = "CyberVibe_Confirm_" .. math.random(10000, 99999),
            ResetOnSpawn = false,
            DisplayOrder = 99998,
            IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Global
        })
        ParentGui(ConfirmGui)
        activeConfirmGui = ConfirmGui

        local Overlay = New("Frame", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundColor3 = Color3.fromRGB(0, 0, 0),
            BackgroundTransparency = 1,
            Active = true,
            ZIndex = 1
        }, ConfirmGui)
        Tween(Overlay, TweenInfo.new(0.25), { BackgroundTransparency = 0.4 })

        local ConfirmFrame = New("Frame", {
            Size = UDim2.new(0, 300, 0, 165),
            Position = UDim2.new(0.5, -150, 0.5, -82),
            BackgroundColor3 = BG_CONTROL,
            ZIndex = 100
        }, ConfirmGui)
        Corner(ConfirmFrame, UDim.new(0, 10))
        local ConfirmStroke = Stroke(ConfirmFrame, ACCENT, 1.5)
        ConfirmStroke.ZIndex = 101

        New("TextLabel", {
            Size = UDim2.new(1, 0, 0, 35),
            BackgroundTransparency = 1,
            Text = L("confirm_title"),
            TextColor3 = Color3.fromRGB(255, 80, 80),
            Font = Enum.Font.GothamBold,
            TextSize = 16,
            ZIndex = 102
        }, ConfirmFrame)

        New("TextLabel", {
            Size = UDim2.new(1, -20, 0, 50),
            Position = UDim2.new(0, 10, 0, 40),
            BackgroundTransparency = 1,
            Text = L("confirm_body"),
            TextColor3 = TEXT_MAIN,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextWrapped = true,
            ZIndex = 102
        }, ConfirmFrame)

        local YesBtn = New("TextButton", {
            Size = UDim2.new(0, 120, 0, 34),
            Position = UDim2.new(0.5, -125, 1, -50),
            BackgroundColor3 = Color3.fromRGB(250, 60, 60),
            Text = L("confirm_yes"),
            TextColor3 = WHITE,
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            ZIndex = 102
        }, ConfirmFrame)
        Corner(YesBtn, UDim.new(0, 6))

        local NoBtn = New("TextButton", {
            Size = UDim2.new(0, 120, 0, 34),
            Position = UDim2.new(0.5, 5, 1, -50),
            BackgroundColor3 = STROKE_COL:Lerp(BG_OFF, 0.5),
            Text = L("confirm_no"),
            TextColor3 = TEXT_SUB,
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            ZIndex = 102
        }, ConfirmFrame)
        Corner(NoBtn, UDim.new(0, 6))

        local function CleanupConfirm()
            if ConfirmGui and ConfirmGui.Parent then ConfirmGui:Destroy() end
            if activeConfirmGui == ConfirmGui then activeConfirmGui = nil end
        end

        NoBtn.MouseButton1Click:Connect(CleanupConfirm)

        YesBtn.MouseButton1Click:Connect(function()
            CleanupConfirm()
            WindowDestroy()
        end)
    end)

    ParentGui(ScreenGui)
    Themes.roots[ScreenGui] = true
    task.wait(0.1)
    OpenMenu()

    Window = { Pages = {}, TabButtons = {}, Flags = {}, Destroyed = false }
    table.insert(allWindows, Window)

    local function HasFileSystem()
        return type(writefile) == "function" and type(readfile) == "function"
    end

    local function ConfigPath(name)
        local clean = tostring(name or "default"):gsub("[^%w_%-]", "_")
        return "CyberVibe/" .. clean .. ".json"
    end

    function Window:Notify(cfg) return Library:Notify(cfg) end

    function Window:Destroy(opts)
        if destroyed then return end
        opts = type(opts) == "table" and opts or {}
        local playing = false
        if not opts.Instant then
            local ok, total = pcall(function()
                local targets = {}
                if MainFrame.Visible then table.insert(targets, MainFrame) end
                if MobileToggle.Visible then table.insert(targets, MobileToggle) end
                if #targets == 0 then return nil end
                CancelTweensIn(ScreenGui)
                return PlayShatter(ScreenGui, targets)
            end)
            if ok and total then
                playing = true
                Debris:AddItem(ScreenGui, total + 0.6)
            end
        end
        Cleanup(playing)
    end
    WindowDestroy = function(opts) Window:Destroy(opts) end

    function Window:IsAlive() return not destroyed end
    function Window:Track(item) return winJan:Add(item) end
    function Window:Connect(signal, fn) return winJan:Connect(signal, fn) end
    function Window:Delay(seconds, fn, ...) return winJan:Delay(seconds, fn, ...) end
    function Window:Spawn(fn, ...) return winJan:Spawn(fn, ...) end
    function Window:OnDestroy(fn)
        if type(fn) == "function" then winJan:Add(fn) end
    end

    local guardedProps = {}
    function Window:SetProperty(inst, prop, value)
        local byInst = guardedProps[inst]
        if not byInst then
            byInst = {}
            guardedProps[inst] = byInst
        end
        if not byInst[prop] then
            byInst[prop] = true
            winJan:Add(function() Guard.Restore(inst, prop) end)
        end
        return Guard.Write(inst, prop, value)
    end
    function Window:RestoreProperty(inst, prop)
        return Guard.Restore(inst, prop)
    end

    function Window:SetTheme(name) return ApplyTheme(name) end
    function Window:SetUIScale(v) return SetUIScale(v) end
    function Window:GetUIScale() return scaleNow end
    function Window:GetTheme() return Library:GetTheme() end

    local Secondary = CreateSecondaryUI({
        New = New, Corner = Corner, Stroke = Stroke, Tween = Tween, SafeCall = SafeCall,
        Attach = AttachMarquee, Pal = Pal, L = L, OnLang = OnLang, Skin = Skin,
        Gui = ScreenGui, MainFrame = MainFrame, Width = FULL_W, Height = FULL_H,
        BorderTargets = borderTargets, GetScale = GetScale, AddScaled = AddScaled,
        Register = function(key, obj)
            Window.Flags[key] = obj
            return obj
        end,
        Unregister = function(key) Window.Flags[key] = nil end,
        TrackReset = function(fn) table.insert(resetters, fn) end,
    })
    Window.Secondary = Secondary
    function Window:GetSecondary() return Secondary end
    function Window:CreateSecondaryTab(name) return Secondary:CreateTab(name) end

    function Window:Show() OpenMenu() end

    function Window:CreateShaderTab(name)
        local tab = Window:CreateTab(name or L("shader_tab"))
        tab:AddShader(L("shader_label"), "shader")
        return tab
    end
    function Window:Hide() CloseMenu() end
    function Window:Toggle() ToggleMenu() end

    function Window:SaveConfig(name)
        if not HasFileSystem() then
            return false, L("err_nowrite")
        end
        local data = {}
        for flag, obj in pairs(Window.Flags) do
            local ok, value = pcall(function() return obj:Get() end)
            if ok and value ~= nil then data[flag] = value end
        end
        local okEnc, encoded = pcall(function() return HttpService:JSONEncode(data) end)
        if not okEnc then return false, L("err_encode") end

        if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder("CyberVibe") then
            pcall(makefolder, "CyberVibe")
        end
        local okWrite, err = pcall(writefile, ConfigPath(name), encoded)
        if not okWrite then return false, tostring(err) end
        return true
    end

    function Window:LoadConfig(name)
        if not HasFileSystem() then
            return false, L("err_noread")
        end
        local path = ConfigPath(name)
        if type(isfile) == "function" and not isfile(path) then
            return false, L("err_nofile")
        end
        local okRead, raw = pcall(readfile, path)
        if not okRead then return false, tostring(raw) end
        local okDec, data = pcall(function() return HttpService:JSONDecode(raw) end)
        if not okDec or type(data) ~= "table" then
            return false, L("err_badfile")
        end
        for flag, value in pairs(data) do
            local obj = Window.Flags[flag]
            if obj and obj.Set then pcall(obj.Set, obj, value) end
        end
        return true
    end

    function Window:CreateTab(name)
        name = tostring(name)

        local Page = New("ScrollingFrame", {
            Name = name .. "Page",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Visible = false,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = SCROLL_COL,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ZIndex = 4
        }, ContentContainer)
        New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, Page)
        New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, Page)

        Page:GetPropertyChangedSignal("CanvasPosition"):Connect(CloseOpenDropdown)

        local TabBtn = New("TextButton", {
            Size = UDim2.new(1, -4, 0, 34),
            Text = "  " .. name,
            BackgroundColor3 = BG_TAB,
            TextColor3 = TEXT_DIM,
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = #Window.TabButtons + 1,
            ZIndex = 4
        }, TabContainer)
        Corner(TabBtn, UDim.new(0, 6))
        Stroke(TabBtn, STROKE_SOFT, 1)
        AttachMarquee(TabBtn, { PadRight = 4 })
        local tabParts = Skin("Tab", { Root = TabBtn, selected = (#Window.TabButtons == 0) })
        table.insert(tabSkin, tabParts)

        TabBtn.MouseButton1Click:Connect(function()
            CloseOpenDropdown()
            for _, p in ipairs(Window.Pages) do p.Visible = false end
            for _, btn in ipairs(Window.TabButtons) do
                Tween(btn, TweenInfo.new(0.2), { BackgroundColor3 = BG_TAB, TextColor3 = TEXT_DIM })
            end
            Page.Visible = true
            Tween(TabBtn, TweenInfo.new(0.2), { BackgroundColor3 = BG_TAB_ON, TextColor3 = ACCENT })
            for _, tp in ipairs(tabSkin) do
                tp.selected = (tp == tabParts)
                tp.Fire(tp.selected)
            end
        end)

        if #Window.TabButtons == 0 then
            Page.Visible = true
            TabBtn.BackgroundColor3 = BG_TAB_ON
            TabBtn.TextColor3 = ACCENT
        end

        table.insert(Window.Pages, Page)
        table.insert(Window.TabButtons, TabBtn)

        local function BuildControls(Container)
            local order = 0
            local function MakeRow(height, zindex)
                order = order + 1
                return New("Frame", {
                    Size = UDim2.new(1, 0, 0, height),
                    BackgroundTransparency = 1,
                    LayoutOrder = order,
                    ZIndex = zindex or 4
                }, Container)
            end

            local function MakeLabel(parent, text, widthScale, zindex)
                local lbl = New("TextLabel", {
                    Size = UDim2.new(widthScale, 0, 1, 0),
                    Text = text,
                    TextColor3 = TEXT_MAIN,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 13,
                    BackgroundTransparency = 1,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = zindex or 4
                }, parent)
                AttachMarquee(lbl)
                return lbl
            end

            local function Register(flag, obj)
                if flag ~= nil then Window.Flags[tostring(flag)] = obj end
                return obj
            end

            local Api = {}

            function Api:AddSwitch(labelText, default, callback, flag)
                local Row = MakeRow(38)
                local rowLabel = MakeLabel(Row, labelText, 0.6)

                local state = default and true or false
                local POS_ON  = UDim2.new(1, -18, 0.5, -7)
                local POS_OFF = UDim2.new(0, 3, 0.5, -7)

                local BG = New("Frame", {
                    Size = UDim2.new(0, 38, 0, 20),
                    Position = UDim2.new(1, -45, 0.5, -10),
                    BackgroundColor3 = state and ACCENT_DARK or BG_OFF,
                    ZIndex = 4
                }, Row)
                Corner(BG, UDim.new(1, 0))

                local Ball = New("Frame", {
                    Size = UDim2.new(0, 14, 0, 14),
                    Position = state and POS_ON or POS_OFF,
                    BackgroundColor3 = WHITE,
                    ZIndex = 5
                }, BG)
                Corner(Ball, UDim.new(1, 0))

                local ClickBtn = New("TextButton", {
                    Size = UDim2.new(1, 0, 1, 0),
                    BackgroundTransparency = 1,
                    Text = "",
                    ZIndex = 5
                }, Row)

                local swParts = Skin("Switch", {
                    Root = Row, Label = rowLabel, Track = BG, Ball = Ball, Click = ClickBtn, state = state,
                })

                local function Apply(v)
                    state = v and true or false
                    Tween(Ball, TweenInfo.new(0.2), { Position = state and POS_ON or POS_OFF })
                    Tween(BG, TweenInfo.new(0.2), { BackgroundColor3 = state and ACCENT_DARK or BG_OFF })
                    swParts.state = state
                    swParts.Fire(state)
                end

                ClickBtn.MouseButton1Click:Connect(function()
                    Apply(not state)
                    SafeCall(callback, state)
                end)

                table.insert(resetters, function()
                    if state then
                        state = false
                        SafeCall(callback, false)
                    end
                end)

                local obj = {}
                function obj:Set(v)
                    Apply(v)
                    SafeCall(callback, state)
                end
                function obj:Get() return state end
                return Register(flag, obj)
            end

            function Api:AddTextBox(labelText, default, callback, placeholder, flag)
                local Row = MakeRow(38)
                local rowLabel = MakeLabel(Row, labelText, 0.5)

                local lastValue = default ~= nil and tostring(default) or ""

                local Input = New("TextBox", {
                    Size = UDim2.new(0, 75, 0, 26),
                    Position = UDim2.new(1, -80, 0.5, -13),
                    BackgroundColor3 = BG_CONTROL,
                    TextColor3 = ACCENT,
                    PlaceholderText = placeholder or "...",
                    PlaceholderColor3 = PLACEHOLDER_COL,
                    Text = lastValue,
                    TextSize = 12,
                    Font = Enum.Font.GothamBold,
                    ClearTextOnFocus = true,
                    ClipsDescendants = true,
                    ZIndex = 5
                }, Row)
                Corner(Input, UDim.new(0, 6))
                Stroke(Input, STROKE_COL, 1)
                Skin("TextBox", { Root = Row, Label = rowLabel, Input = Input })

                Input.FocusLost:Connect(function()
                    if Input.Text == "" then
                        Input.Text = lastValue
                    else
                        lastValue = Input.Text
                    end
                    SafeCall(callback, Input.Text)
                end)

                local obj = {}
                function obj:Set(v)
                    lastValue = v ~= nil and tostring(v) or ""
                    Input.Text = lastValue
                    SafeCall(callback, Input.Text)
                end
                function obj:Get() return Input.Text end
                return Register(flag, obj)
            end

            function Api:AddButton(labelText, buttonText, callback)
                local Row = MakeRow(38)
                local rowLabel = MakeLabel(Row, labelText, 0.5)

                local ActionBtn = New("TextButton", {
                    Size = UDim2.new(0, 100, 0, 28),
                    Position = UDim2.new(1, -105, 0.5, -14),
                    BackgroundColor3 = BG_CONTROL,
                    TextColor3 = ACCENT,
                    Text = buttonText or "Click",
                    TextSize = 12,
                    Font = Enum.Font.GothamBold,
                    AutoButtonColor = false,
                    ZIndex = 5
                }, Row)
                Corner(ActionBtn, UDim.new(0, 6))
                Stroke(ActionBtn, STROKE_COL, 1)
                AttachMarquee(ActionBtn, { PadLeft = 6, PadRight = 6 })
                Skin("Button", { Root = Row, Label = rowLabel, Button = ActionBtn })

                ActionBtn.MouseButton1Click:Connect(function()
                    Tween(ActionBtn, TweenInfo.new(0.08), { BackgroundColor3 = ACCENT_DARK, TextColor3 = WHITE })
                    Delay(0.08, function()
                        if ActionBtn and ActionBtn.Parent then
                            Tween(ActionBtn, TweenInfo.new(0.1), { BackgroundColor3 = BG_CONTROL, TextColor3 = ACCENT })
                        end
                    end)
                    SafeCall(callback)
                end)

                local obj = {}
                function obj:SetText(t) ActionBtn.Text = tostring(t) end
                return obj
            end

            function Api:AddDropdown(labelText, options, callback, flag)
                options = options or {}

                local Row = MakeRow(38, 10)
                local rowLabel = MakeLabel(Row, labelText, 0.4, 10)

                local current = options[1]

                local MainBtn = New("TextButton", {
                    Size = UDim2.new(0, 130, 0, 28),
                    Position = UDim2.new(1, -135, 0.5, -14),
                    BackgroundColor3 = BG_CONTROL,
                    TextColor3 = ACCENT,
                    Text = current ~= nil and tostring(current) or "None",
                    Font = Enum.Font.GothamBold,
                    TextSize = 12,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    AutoButtonColor = false,
                    ZIndex = 10
                }, Row)
                Corner(MainBtn, UDim.new(0, 6))
                Stroke(MainBtn, STROKE_COL, 1)
                AttachMarquee(MainBtn, { PadLeft = 8, PadRight = 8 })

                local ListFrame = New("ScrollingFrame", {
                    Visible = false,
                    BackgroundColor3 = BG_PANEL,
                    ScrollBarThickness = 3,
                    CanvasSize = UDim2.new(0, 0, 0, 0),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    Active = true,
                    ZIndex = 51
                }, DropLayer)
                Corner(ListFrame, UDim.new(0, 6))
                Stroke(ListFrame, ACCENT, 1)
                New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, ListFrame)
                New("UIPadding", {
                    PaddingTop = UDim.new(0, 3),
                    PaddingBottom = UDim.new(0, 3),
                    PaddingLeft = UDim.new(0, 3),
                    PaddingRight = UDim.new(0, 3)
                }, ListFrame)

                local isOpen = false
                local optionButtons = {}
                Skin("Dropdown", { Root = Row, Label = rowLabel, Button = MainBtn, List = ListFrame, multi = false })

                local function RefreshColors()
                    for _, entry in ipairs(optionButtons) do
                        local selected = tostring(entry.value) == tostring(current)
                        entry.btn.TextColor3 = selected and ACCENT or TEXT_SUB
                        entry.btn.BackgroundTransparency = selected and 0.85 or 1
                        if entry.parts then
                            entry.parts.selected = selected
                            entry.parts.Fire(selected)
                        end
                    end
                end

                local function Close()
                    isOpen = false
                    ListFrame.Visible = false
                    DropLayer.Visible = false
                end

                local function Select(value)
                    current = value
                    MainBtn.Text = tostring(value)
                    RefreshColors()
                    if isOpen then
                        if openDropdownClose == Close then openDropdownClose = nil end
                        Close()
                    end
                    SafeCall(callback, value)
                end

                local function Build()
                    for _, entry in ipairs(optionButtons) do entry.btn:Destroy() end
                    table.clear(optionButtons)

                    for i, opt in ipairs(options) do
                        local OptBtn = New("TextButton", {
                            Size = UDim2.new(1, 0, 0, 25),
                            BackgroundColor3 = ACCENT,
                            BackgroundTransparency = 1,
                            Text = tostring(opt),
                            TextColor3 = TEXT_SUB,
                            Font = Enum.Font.GothamMedium,
                            TextSize = 11,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            AutoButtonColor = false,
                            LayoutOrder = i,
                            ZIndex = 52
                        }, ListFrame)
                        Corner(OptBtn, UDim.new(0, 4))
                        AttachMarquee(OptBtn, { PadLeft = 4, PadRight = 4 })
                        OptBtn.MouseButton1Click:Connect(function() Select(opt) end)
                        local optParts = Skin("Option", {
                            Root = OptBtn, index = i, value = opt, multi = false,
                            selected = (tostring(opt) == tostring(current)),
                        })
                        table.insert(optionButtons, { btn = OptBtn, value = opt, parts = optParts })
                    end
                    RefreshColors()
                end

                local function Open()
                    CloseOpenDropdown()

                    local btnPos  = (MainBtn.AbsolutePosition - MainFrame.AbsolutePosition) / scaleNow
                    local btnSize = MainBtn.AbsoluteSize / scaleNow
                    local listH   = math.min(#options * 27 + 6, 130)
                    if listH < 32 then listH = 32 end

                    local y = btnPos.Y + btnSize.Y + 4
                    if y + listH > MainFrame.AbsoluteSize.Y / scaleNow - 4 then
                        y = btnPos.Y - listH - 4
                    end
                    y = math.max(y, 4)

                    ListFrame.Position = UDim2.new(0, btnPos.X, 0, y)
                    ListFrame.Size = UDim2.new(0, btnSize.X, 0, listH)
                    ListFrame.Visible = true
                    DropLayer.Visible = true
                    isOpen = true
                    openDropdownClose = Close
                end

                MainBtn.MouseButton1Click:Connect(function()
                    if isOpen then
                        CloseOpenDropdown()
                    else
                        Open()
                    end
                end)

                Build()

                local obj = {}
                function obj:Set(value)
                    for _, opt in ipairs(options) do
                        if tostring(opt) == tostring(value) then
                            Select(opt)
                            return
                        end
                    end
                end
                function obj:Get() return current end
                function obj:Refresh(newOptions, keepCurrent)
                    CloseOpenDropdown()
                    options = newOptions or {}
                    local stillValid = false
                    if keepCurrent then
                        for _, opt in ipairs(options) do
                            if tostring(opt) == tostring(current) then
                                stillValid = true
                                break
                            end
                        end
                    end
                    if not stillValid then
                        current = options[1]
                        MainBtn.Text = current ~= nil and tostring(current) or "None"
                    end
                    Build()
                end
                return Register(flag, obj)
            end

            function Api:AddMultiDropdown(labelText, options, callback, flag, defaults)
                options = options or {}

                local Row = MakeRow(38, 10)
                local rowLabel = MakeLabel(Row, labelText, 0.4, 10)

                local selected = {}

                local function Key(v) return tostring(v) end

                local function GetList()
                    local list = {}
                    for _, opt in ipairs(options) do
                        if selected[Key(opt)] then table.insert(list, opt) end
                    end
                    return list
                end

                local MainBtn = New("TextButton", {
                    Size = UDim2.new(0, 130, 0, 28),
                    Position = UDim2.new(1, -135, 0.5, -14),
                    BackgroundColor3 = BG_CONTROL,
                    TextColor3 = ACCENT,
                    Text = L("md_none"),
                    Font = Enum.Font.GothamBold,
                    TextSize = 12,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    AutoButtonColor = false,
                    ZIndex = 10
                }, Row)
                Corner(MainBtn, UDim.new(0, 6))
                Stroke(MainBtn, STROKE_COL, 1)
                AttachMarquee(MainBtn, { PadLeft = 8, PadRight = 8 })

                local ListFrame = New("ScrollingFrame", {
                    Visible = false,
                    BackgroundColor3 = BG_PANEL,
                    ScrollBarThickness = 3,
                    CanvasSize = UDim2.new(0, 0, 0, 0),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    Active = true,
                    ZIndex = 51
                }, DropLayer)
                Corner(ListFrame, UDim.new(0, 6))
                Stroke(ListFrame, ACCENT, 1)
                New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, ListFrame)
                New("UIPadding", {
                    PaddingTop = UDim.new(0, 3),
                    PaddingBottom = UDim.new(0, 3),
                    PaddingLeft = UDim.new(0, 3),
                    PaddingRight = UDim.new(0, 3)
                }, ListFrame)

                local isOpen = false
                local optionButtons = {}
                Skin("Dropdown", { Root = Row, Label = rowLabel, Button = MainBtn, List = ListFrame, multi = true })

                local function UpdateText()
                    local list = GetList()
                    if #list == 0 then
                        MainBtn.Text = L("md_none")
                    elseif #list == 1 then
                        MainBtn.Text = tostring(list[1])
                    else
                        MainBtn.Text = L("md_count", #list)
                    end
                end

                local function RefreshVisuals()
                    for _, entry in ipairs(optionButtons) do
                        local on = selected[Key(entry.value)] == true
                        entry.label.TextColor3 = on and ACCENT or TEXT_SUB
                        entry.btn.BackgroundTransparency = on and 0.85 or 1
                        entry.box.BackgroundColor3 = on and ACCENT or BG_CONTROL
                        entry.tick.Visible = on
                        if entry.parts then
                            entry.parts.selected = on
                            entry.parts.Fire(on)
                        end
                    end
                end

                local function Close()
                    isOpen = false
                    ListFrame.Visible = false
                    DropLayer.Visible = false
                end

                local function Apply(value, state)
                    local k = Key(value)
                    if state == nil then state = not selected[k] end
                    selected[k] = state and true or nil
                    UpdateText()
                    RefreshVisuals()
                    SafeCall(callback, GetList(), value, state and true or false)
                end

                local function Build()
                    for _, entry in ipairs(optionButtons) do entry.btn:Destroy() end
                    table.clear(optionButtons)

                    for i, opt in ipairs(options) do
                        local OptBtn = New("TextButton", {
                            Size = UDim2.new(1, 0, 0, 25),
                            BackgroundColor3 = ACCENT,
                            BackgroundTransparency = 1,
                            Text = "",
                            AutoButtonColor = false,
                            LayoutOrder = i,
                            ZIndex = 52
                        }, ListFrame)
                        Corner(OptBtn, UDim.new(0, 4))

                        local Box = New("Frame", {
                            Position = UDim2.new(0, 6, 0.5, -7),
                            Size = UDim2.new(0, 14, 0, 14),
                            BackgroundColor3 = BG_CONTROL,
                            ZIndex = 53
                        }, OptBtn)
                        Corner(Box, UDim.new(0, 4))
                        Stroke(Box, ACCENT, 1)

                        local Tick = New("TextLabel", {
                            Size = UDim2.new(1, 0, 1, 0),
                            BackgroundTransparency = 1,
                            Text = "✓",
                            TextColor3 = BG_PANEL,
                            Font = Enum.Font.GothamBold,
                            TextSize = 11,
                            Visible = false,
                            ZIndex = 54
                        }, Box)

                        local Lbl = New("TextLabel", {
                            Position = UDim2.new(0, 28, 0, 0),
                            Size = UDim2.new(1, -32, 1, 0),
                            BackgroundTransparency = 1,
                            Text = tostring(opt),
                            TextColor3 = TEXT_SUB,
                            Font = Enum.Font.GothamMedium,
                            TextSize = 11,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            ZIndex = 53
                        }, OptBtn)

                        AttachMarquee(Lbl, { PadLeft = 0, PadRight = 4 })
                        OptBtn.MouseButton1Click:Connect(function() Apply(opt) end)
                        local optParts = Skin("Option", {
                            Root = OptBtn, index = i, value = opt, multi = true,
                            Label = Lbl, Box = Box, Tick = Tick, selected = selected[Key(opt)] == true,
                        })
                        table.insert(optionButtons, { btn = OptBtn, label = Lbl, box = Box, tick = Tick, value = opt, parts = optParts })
                    end
                    RefreshVisuals()
                end

                local function Open()
                    CloseOpenDropdown()

                    local btnPos  = (MainBtn.AbsolutePosition - MainFrame.AbsolutePosition) / scaleNow
                    local btnSize = MainBtn.AbsoluteSize / scaleNow
                    local listH   = math.min(#options * 27 + 6, 130)
                    if listH < 32 then listH = 32 end

                    local y = btnPos.Y + btnSize.Y + 4
                    if y + listH > MainFrame.AbsoluteSize.Y / scaleNow - 4 then
                        y = btnPos.Y - listH - 4
                    end
                    y = math.max(y, 4)

                    ListFrame.Position = UDim2.new(0, btnPos.X, 0, y)
                    ListFrame.Size = UDim2.new(0, btnSize.X, 0, listH)
                    ListFrame.Visible = true
                    DropLayer.Visible = true
                    isOpen = true
                    openDropdownClose = Close
                end

                MainBtn.MouseButton1Click:Connect(function()
                    if isOpen then
                        CloseOpenDropdown()
                    else
                        Open()
                    end
                end)

                if defaults ~= nil then
                    local want = {}
                    if type(defaults) == "table" then
                        for _, v in ipairs(defaults) do want[Key(v)] = true end
                    else
                        want[Key(defaults)] = true
                    end
                    for _, opt in ipairs(options) do
                        if want[Key(opt)] then selected[Key(opt)] = true end
                    end
                end
                UpdateText()
                Build()

                local obj = {}
                function obj:Get() return GetList() end
                function obj:IsSelected(value) return selected[Key(value)] == true end
                function obj:Set(value)
                    local want = {}
                    if type(value) == "table" then
                        for _, v in ipairs(value) do want[Key(v)] = true end
                    elseif value ~= nil then
                        want[Key(value)] = true
                    end
                    table.clear(selected)
                    for _, opt in ipairs(options) do
                        if want[Key(opt)] then selected[Key(opt)] = true end
                    end
                    UpdateText()
                    RefreshVisuals()
                    SafeCall(callback, GetList())
                end
                function obj:Toggle(value)
                    for _, opt in ipairs(options) do
                        if Key(opt) == Key(value) then
                            Apply(opt)
                            return
                        end
                    end
                end
                function obj:SelectAll()
                    for _, opt in ipairs(options) do selected[Key(opt)] = true end
                    UpdateText()
                    RefreshVisuals()
                    SafeCall(callback, GetList())
                end
                function obj:Clear()
                    table.clear(selected)
                    UpdateText()
                    RefreshVisuals()
                    SafeCall(callback, GetList())
                end
                function obj:Refresh(newOptions, keepCurrent)
                    CloseOpenDropdown()
                    options = newOptions or {}
                    local valid = {}
                    for _, opt in ipairs(options) do valid[Key(opt)] = true end
                    for k in pairs(selected) do
                        if not keepCurrent or not valid[k] then selected[k] = nil end
                    end
                    UpdateText()
                    Build()
                end
                return Register(flag, obj)
            end

            function Api:AddShader(labelText, flag)
                local intensity = 1
                local current = "Off"

                local dd = Api:AddDropdown(labelText or L("shader_label"), Shader.Names, function(name)
                    current = name
                    Shader.Apply(name, intensity)
                end, flag)

                local sl = Api:AddSlider(L("shader_intensity"), 0, 100, 100, function(v)
                    intensity = v / 100
                    if current ~= "Off" then Shader.Apply(current, intensity, 0.15) end
                end, 0, flag ~= nil and (tostring(flag) .. "_intensity") or nil)

                local obj = {}
                function obj:Set(name) dd:Set(name) end
                function obj:Get() return current end
                function obj:SetIntensity(v) sl:Set(v) end
                function obj:GetIntensity() return intensity end
                function obj:Reset() dd:Set("Off") end
                return obj
            end

            function Api:AddSlider(labelText, minValue, maxValue, defaultValue, callback, decimals, flag)
                minValue = tonumber(minValue) or 0
                maxValue = tonumber(maxValue) or 100
                if maxValue <= minValue then maxValue = minValue + 1 end
                decimals = math.max(0, math.floor(tonumber(decimals) or 0))
                local mult = 10 ^ decimals
                local fmt  = "%." .. decimals .. "f"

                local function Round(v)
                    return math.floor(v * mult + 0.5) / mult
                end

                local currentValue = math.clamp(Round(tonumber(defaultValue) or minValue), minValue, maxValue)

                local Row = MakeRow(50)

                local sliderLabel = New("TextLabel", {
                    Size = UDim2.new(1, -70, 0, 20),
                    BackgroundTransparency = 1,
                    Text = labelText,
                    TextColor3 = TEXT_MAIN,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 4
                }, Row)
                AttachMarquee(sliderLabel)

                local ValuePill = New("Frame", {
                    AnchorPoint = Vector2.new(1, 0),
                    Size = UDim2.new(0, 0, 0, 20),
                    Position = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundColor3 = BG_CONTROL,
                    ZIndex = 4
                }, Row)
                Corner(ValuePill, UDim.new(0, 6))
                Stroke(ValuePill, STROKE_COL, 1)
                New("UISizeConstraint", { MinSize = Vector2.new(44, 20) }, ValuePill)
                New("UIPadding", {
                    PaddingLeft = UDim.new(0, 8),
                    PaddingRight = UDim.new(0, 8)
                }, ValuePill)

                local ValueLabel = New("TextLabel", {
                    Size = UDim2.new(0, 0, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundTransparency = 1,
                    Text = string.format(fmt, currentValue),
                    TextColor3 = ACCENT,
                    Font = Enum.Font.GothamBold,
                    TextSize = 11,
                    ZIndex = 5
                }, ValuePill)

                local BarBG = New("Frame", {
                    Size = UDim2.new(1, -16, 0, 6),
                    Position = UDim2.new(0, 8, 0, 34),
                    BackgroundColor3 = BG_OFF,
                    ZIndex = 4
                }, Row)
                Corner(BarBG, UDim.new(1, 0))

                local initPct = (currentValue - minValue) / (maxValue - minValue)

                local Fill = New("Frame", {
                    Size = UDim2.new(initPct, 0, 1, 0),
                    BackgroundColor3 = WHITE,
                    ZIndex = 5
                }, BarBG)
                Corner(Fill, UDim.new(1, 0))
                New("UIGradient", {
                    Color = ColorSequence.new(ACCENT_DARK, ACCENT)
                }, Fill)

                local Knob = New("Frame", {
                    Size = UDim2.new(0, 16, 0, 16),
                    Position = UDim2.new(initPct, -8, 0.5, -8),
                    BackgroundColor3 = WHITE,
                    ZIndex = 6
                }, BarBG)
                Corner(Knob, UDim.new(1, 0))
                local KnobStroke = Stroke(Knob, ACCENT, 2)

                local InputBtn = New("TextButton", {
                    Size = UDim2.new(1, 0, 0, 28),
                    Position = UDim2.new(0, 0, 0, 22),
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 7
                }, Row)

                local slParts = Skin("Slider", {
                    Root = Row, Label = sliderLabel, Pill = ValuePill, Value = ValueLabel,
                    Bar = BarBG, Fill = Fill, Knob = Knob, Input = InputBtn,
                    min = minValue, max = maxValue, value = currentValue,
                })

                local dragging    = false
                local activeInput = nil

                local function ApplyValue(v, animate)
                    v = math.clamp(Round(v), minValue, maxValue)
                    currentValue = v
                    ValueLabel.Text = string.format(fmt, v)
                    slParts.value = v
                    slParts.Fire(v)
                    local pct = (v - minValue) / (maxValue - minValue)
                    if animate then
                        Tween(Fill, TweenInfo.new(0.05), { Size = UDim2.new(pct, 0, 1, 0) })
                        Tween(Knob, TweenInfo.new(0.05), { Position = UDim2.new(pct, -8, 0.5, -8) })
                    else
                        Fill.Size = UDim2.new(pct, 0, 1, 0)
                        Knob.Position = UDim2.new(pct, -8, 0.5, -8)
                    end
                    SafeCall(callback, v)
                end

                local function UpdateFromX(x)
                    local barAbs = BarBG.AbsolutePosition.X
                    local barW   = BarBG.AbsoluteSize.X
                    if barW <= 0 then return end
                    local pct = math.clamp((x - barAbs) / barW, 0, 1)
                    ApplyValue(minValue + (maxValue - minValue) * pct, true)
                end

                local function StopDrag()
                    if not dragging then return end
                    dragging = false
                    activeInput = nil
                    Page.ScrollingEnabled = true
                    Tween(Knob, TweenInfo.new(0.12), { Size = UDim2.new(0, 16, 0, 16) })
                    KnobStroke.Thickness = 2
                end

                InputBtn.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1
                        or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        activeInput = input
                        Page.ScrollingEnabled = false
                        KnobStroke.Thickness = 3
                        UpdateFromX(input.Position.X)
                    end
                end)

                Track(UserInputService.InputChanged:Connect(function(input)
                    if not dragging then return end
                    if input.UserInputType == Enum.UserInputType.MouseMovement or input == activeInput then
                        UpdateFromX(input.Position.X)
                    end
                end))

                Track(UserInputService.InputEnded:Connect(function(input)
                    if not dragging then return end
                    if input == activeInput or input.UserInputType == Enum.UserInputType.MouseButton1 then
                        StopDrag()
                    end
                end))

                local obj = {}
                function obj:Set(v)
                    ApplyValue(tonumber(v) or minValue, false)
                end
                function obj:Get()
                    return currentValue
                end
                return Register(flag, obj)
            end

            function Api:AddSection(title, defaultOpen, callback, flag)
                title = tostring(title or "Section")
                local isOpen      = defaultOpen and true or false
                local PAD_V       = 6
                local HEADER_H    = 34
                local RIGHT_RESERVE = 68
                local heightTween = nil
                local visToken    = 0
                local hovering    = false

                local Holder = MakeRow(0)
                Holder.Name = "Section"
                Holder.AutomaticSize = Enum.AutomaticSize.Y
                New("UIListLayout", {
                    Padding = UDim.new(0, 4),
                    SortOrder = Enum.SortOrder.LayoutOrder
                }, Holder)

                local Header = New("TextButton", {
                    Name = "Header",
                    Size = UDim2.new(1, 0, 0, HEADER_H),
                    BackgroundColor3 = isOpen and BG_TAB_ON or BG_TAB,
                    Text = "",
                    AutoButtonColor = false,
                    LayoutOrder = 1,
                    ZIndex = 4
                }, Holder)
                Corner(Header, UDim.new(0, 8))
                local HeaderStroke = Stroke(Header, isOpen and ACCENT or STROKE_COL, 1, isOpen and 0.45 or 0)
                New("UIGradient", {
                    Color = ColorSequence.new(WHITE, Color3.fromRGB(205, 210, 222)),
                    Rotation = 90
                }, Header)

                local Bar = New("Frame", {
                    Name = "AccentBar",
                    AnchorPoint = Vector2.new(0, 0.5),
                    Size = UDim2.new(0, 3, 0, isOpen and 16 or 8),
                    Position = UDim2.new(0, 8, 0.5, 0),
                    BackgroundColor3 = isOpen and ACCENT or STROKE_COL,
                    ZIndex = 5
                }, Header)
                Corner(Bar, UDim.new(1, 0))

                local TitleLbl = New("TextLabel", {
                    Position = UDim2.new(0, 20, 0, 0),
                    Size = UDim2.new(0, 80, 1, 0),
                    BackgroundTransparency = 1,
                    Text = title,
                    TextColor3 = isOpen and ACCENT or TEXT_MAIN,
                    Font = Enum.Font.GothamBold,
                    TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 5
                }, Header)
                AttachMarquee(TitleLbl)

                local Line = New("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Size = UDim2.new(1, -120, 0, 1),
                    Position = UDim2.new(0, 100, 0.5, 0),
                    BackgroundColor3 = STROKE_COL,
                    BackgroundTransparency = 0.35,
                    ZIndex = 5
                }, Header)

                local Badge = New("Frame", {
                    Name = "Badge",
                    AnchorPoint = Vector2.new(1, 0.5),
                    Size = UDim2.new(0, 24, 0, 18),
                    Position = UDim2.new(1, -36, 0.5, 0),
                    BackgroundColor3 = BG_CONTROL,
                    ZIndex = 5
                }, Header)
                Corner(Badge, UDim.new(1, 0))
                local BadgeLbl = New("TextLabel", {
                    Size = UDim2.new(1, 0, 1, 0),
                    BackgroundTransparency = 1,
                    Text = "0",
                    TextColor3 = isOpen and ACCENT or TEXT_DIM,
                    Font = Enum.Font.GothamBold,
                    TextSize = 10,
                    ZIndex = 6
                }, Badge)

                local Chip = New("Frame", {
                    Name = "Chip",
                    AnchorPoint = Vector2.new(1, 0.5),
                    Size = UDim2.new(0, 22, 0, 22),
                    Position = UDim2.new(1, -8, 0.5, 0),
                    BackgroundColor3 = isOpen and ACCENT or BG_CONTROL,
                    ZIndex = 5
                }, Header)
                Corner(Chip, UDim.new(0, 7))
                local Arrow = New("TextLabel", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Size = UDim2.new(1, 0, 1, 0),
                    Position = UDim2.new(0.5, 0, 0.5, 0),
                    BackgroundTransparency = 1,
                    Text = "▼",
                    TextColor3 = isOpen and BG_MAIN or ACCENT,
                    Font = Enum.Font.GothamBold,
                    TextSize = 9,
                    Rotation = isOpen and 0 or -90,
                    ZIndex = 6
                }, Chip)

                local function LayoutHeader()
                    local ok, b = pcall(function()
                        return TextService:GetTextSize(title, 13, Themes.fonts.Bold, Vector2.new(1000, 40))
                    end)
                    local w = math.min((ok and b and b.X) or 80, 150)
                    TitleLbl.Text = title
                    TitleLbl.Size = UDim2.new(0, w + 2, 1, 0)
                    Line.Position = UDim2.new(0, 20 + w + 10, 0.5, 0)
                    Line.Size = UDim2.new(1, -(20 + w + 10 + RIGHT_RESERVE), 0, 1)
                end
                LayoutHeader()

                local Wrap = New("Frame", {
                    Name = "Body",
                    Size = UDim2.new(1, 0, 0, 0),
                    BackgroundColor3 = BG_PANEL,
                    BackgroundTransparency = 0.35,
                    ClipsDescendants = true,
                    Visible = isOpen,
                    LayoutOrder = 2,
                    ZIndex = 4
                }, Holder)
                Corner(Wrap, UDim.new(0, 8))

                local Guide = New("Frame", {
                    Name = "Guide",
                    Position = UDim2.new(0, 9, 0, PAD_V),
                    Size = UDim2.new(0, 2, 1, -PAD_V * 2),
                    BackgroundColor3 = ACCENT,
                    BackgroundTransparency = 0.6,
                    ZIndex = 4
                }, Wrap)
                Corner(Guide, UDim.new(1, 0))

                local Body = New("Frame", {
                    Name = "Content",
                    Position = UDim2.new(0, 17, 0, 0),
                    Size = UDim2.new(1, -23, 1, 0),
                    BackgroundTransparency = 1,
                    ZIndex = 4
                }, Wrap)
                New("UIPadding", {
                    PaddingTop = UDim.new(0, PAD_V),
                    PaddingBottom = UDim.new(0, PAD_V)
                }, Body)
                local ContentLayout = New("UIListLayout", {
                    Padding = UDim.new(0, 6),
                    SortOrder = Enum.SortOrder.LayoutOrder
                }, Body)

                local secParts = Skin("Section", {
                    Root = Holder, Header = Header, Bar = Bar, Title = TitleLbl, Line = Line,
                    Badge = Badge, Chip = Chip, Arrow = Arrow, Wrap = Wrap, Guide = Guide, open = isOpen,
                })

                local function RefreshBadge()
                    local n = 0
                    for _, c in ipairs(Body:GetChildren()) do
                        if c:IsA("GuiObject") then n = n + 1 end
                    end
                    BadgeLbl.Text = tostring(n)
                    Badge.Visible = n > 0
                end
                Body.ChildAdded:Connect(function() task.defer(RefreshBadge) end)
                Body.ChildRemoved:Connect(function() task.defer(RefreshBadge) end)
                RefreshBadge()

                local function TargetHeight()
                    local h = ContentLayout.AbsoluteContentSize.Y
                    if h <= 0 then return 0 end
                    return h + PAD_V * 2
                end

                local animInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                local fastInfo = TweenInfo.new(0.2)

                local function BaseColor()
                    return isOpen and BG_TAB_ON or BG_TAB
                end

                local function Apply(v, animate)
                    isOpen = v and true or false
                    secParts.open = isOpen
                    secParts.Fire(isOpen)
                    CloseOpenDropdown()

                    visToken = visToken + 1
                    local token = visToken
                    if heightTween then
                        heightTween:Cancel()
                        heightTween = nil
                    end

                    if isOpen then
                        Wrap.Visible = true
                        if animate then
                            heightTween = Tween(Wrap, animInfo, { Size = UDim2.new(1, 0, 0, TargetHeight()) })
                        else
                            Wrap.Size = UDim2.new(1, 0, 0, TargetHeight())
                        end
                    else
                        if animate then
                            heightTween = Tween(Wrap, animInfo, { Size = UDim2.new(1, 0, 0, 0) })
                            Delay(0.27, function()
                                if visToken == token and not isOpen and Wrap and Wrap.Parent then
                                    Wrap.Visible = false
                                end
                            end)
                        else
                            Wrap.Size = UDim2.new(1, 0, 0, 0)
                            Wrap.Visible = false
                        end
                    end

                    local arrowRot = isOpen and 0 or -90
                    local hdrColor = hovering and HOVER_COL or BaseColor()
                    if animate then
                        Tween(Arrow, animInfo, { Rotation = arrowRot, TextColor3 = isOpen and BG_MAIN or ACCENT })
                        Tween(Chip, fastInfo, { BackgroundColor3 = isOpen and ACCENT or BG_CONTROL })
                        Tween(TitleLbl, fastInfo, { TextColor3 = isOpen and ACCENT or TEXT_MAIN })
                        Tween(BadgeLbl, fastInfo, { TextColor3 = isOpen and ACCENT or TEXT_DIM })
                        Tween(Bar, animInfo, {
                            Size = UDim2.new(0, 3, 0, isOpen and 16 or 8),
                            BackgroundColor3 = isOpen and ACCENT or STROKE_COL
                        })
                        Tween(HeaderStroke, fastInfo, {
                            Color = isOpen and ACCENT or STROKE_COL,
                            Transparency = isOpen and 0.45 or 0
                        })
                        Tween(Header, fastInfo, { BackgroundColor3 = hdrColor })
                    else
                        Arrow.Rotation = arrowRot
                        Arrow.TextColor3 = isOpen and BG_MAIN or ACCENT
                        Chip.BackgroundColor3 = isOpen and ACCENT or BG_CONTROL
                        TitleLbl.TextColor3 = isOpen and ACCENT or TEXT_MAIN
                        BadgeLbl.TextColor3 = isOpen and ACCENT or TEXT_DIM
                        Bar.Size = UDim2.new(0, 3, 0, isOpen and 16 or 8)
                        Bar.BackgroundColor3 = isOpen and ACCENT or STROKE_COL
                        HeaderStroke.Color = isOpen and ACCENT or STROKE_COL
                        HeaderStroke.Transparency = isOpen and 0.45 or 0
                        Header.BackgroundColor3 = hdrColor
                    end
                end

                ContentLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                    if isOpen then
                        if heightTween then
                            heightTween:Cancel()
                            heightTween = nil
                        end
                        Wrap.Size = UDim2.new(1, 0, 0, TargetHeight())
                    end
                end)

                Header.MouseEnter:Connect(function()
                    hovering = true
                    Tween(Header, TweenInfo.new(0.15), { BackgroundColor3 = HOVER_COL })
                end)
                Header.MouseLeave:Connect(function()
                    hovering = false
                    Tween(Header, TweenInfo.new(0.15), { BackgroundColor3 = BaseColor() })
                end)
                Header.MouseButton1Down:Connect(function()
                    Tween(Header, TweenInfo.new(0.08), { BackgroundColor3 = PRESS_COL })
                end)
                Header.MouseButton1Up:Connect(function()
                    Tween(Header, TweenInfo.new(0.12), { BackgroundColor3 = hovering and HOVER_COL or BaseColor() })
                end)

                Header.MouseButton1Click:Connect(function()
                    Apply(not isOpen, true)
                    SafeCall(callback, isOpen)
                end)

                local Section = BuildControls(Body)

                local function SetState(v)
                    v = v and true or false
                    if v == isOpen then return end
                    Apply(v, true)
                    SafeCall(callback, isOpen)
                end

                function Section:Open()   SetState(true)  end
                function Section:Close()  SetState(false) end
                function Section:Toggle() SetState(not isOpen) end
                function Section:IsOpen() return isOpen end
                function Section:Get()    return isOpen end
                function Section:Set(v)   SetState(v) end
                function Section:SetTitle(t)
                    title = tostring(t)
                    LayoutHeader()
                end
                function Section:GetContainer() return Body end

                return Register(flag, Section)
            end

            Api.AddSubTab = Api.AddSection

            return Api
        end

        local Tab = BuildControls(Page)

        function Tab:GetPageContainer()
            return Page
        end

        return Tab
    end

    return Window
end

return Library
end
-- <<< menu_raw

-- >>> esp_lib.luau
Embedded.ESP = function()


local ESP = {}

local CloneRef = cloneref or function(O) return O end
local Players        = CloneRef(game:GetService("Players"))
local Workspace      = CloneRef(workspace)
local RunService     = CloneRef(game:GetService("RunService"))
local TweenService   = CloneRef(game:GetService("TweenService"))
local UserInputService = CloneRef(game:GetService("UserInputService"))
local LocalPlayer    = Players.LocalPlayer

-- ============================================================
-- STATE
-- ============================================================
ESP.Font                 = Enum.Font.RobotoCondensed
ESP.Rainbow              = false
ESP.Tracers              = true
ESP.Unloaded             = false
ESP.ShowDistance         = true
ESP.MatchColors          = true
ESP.Arrows               = false
ESP.TextTransparency     = 0
ESP.TracerOrigin         = "Top"
ESP.FillTransparency     = 0.75
ESP.OutlineTransparency  = 0
ESP.TextOutlineTransparency = 0
ESP.FadeTime             = 0
ESP.RenderLimit          = 240
ESP.TracerSize           = 0.5
ESP.ArrowRadius          = 200
ESP.TextSize             = 10
ESP.DistanceSizeRatio    = 1
ESP.OutlineColor         = Color3.fromRGB(255, 255, 255)
ESP.RainbowColor         = Color3.fromRGB(255, 255, 255)
ESP.ElementsEnabled      = {}
ESP.TransparencyEnabled  = {}
ESP.Highlights           = {}
ESP.Labels               = {}
ESP.Frames               = {}
ESP.Lines                = {}
ESP.ArrowsTable          = {}
ESP.ColorTable           = {}
ESP.TextTable            = {}
ESP.ConnectionsTable     = {}
ESP.Objects              = {}
ESP.TotalObjects         = {}
ESP.Meta                 = {}

local RainbowConnection, EntityAlertConnection   -- khai báo trước để ESP:Unload() thấy được
local RainbowState = { HueSetup = 0, Hue = 0, Step = 0, Color = Color3.new() }

-- ============================================================
-- UI
-- ============================================================
local function GetHiddenUI()
    if gethui then return gethui() end
    local Folder = Instance.new("Folder", CloneRef(game:GetService("CoreGui")))
    Folder.Name = ("%032x"):format(math.random(0, 2^31))
    return Folder
end
local HiddenUI = GetHiddenUI()

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.Name = "ESP_" .. tostring(math.random(1, 999999))
ScreenGui.Parent = HiddenUI

local HighlightsFolder = Instance.new("Folder", ScreenGui)
local BillboardsFolder = Instance.new("Folder", ScreenGui)

local TracersFrame = Instance.new("Frame", ScreenGui)
TracersFrame.Size = UDim2.fromScale(1, 1)
TracersFrame.BackgroundTransparency = 1
TracersFrame.Visible = false

local ArrowsFrame = Instance.new("Frame", ScreenGui)
ArrowsFrame.Size = UDim2.fromScale(1, 1)
ArrowsFrame.BackgroundTransparency = 1
ArrowsFrame.Visible = false

local EntityAlertLabel = Instance.new("TextLabel")
EntityAlertLabel.Name = "EntityAlertLabel"
EntityAlertLabel.Size = UDim2.fromScale(1, 0.08)
EntityAlertLabel.Position = UDim2.fromScale(0, 0.12)
EntityAlertLabel.BackgroundTransparency = 1
EntityAlertLabel.Text = ""
EntityAlertLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
EntityAlertLabel.TextStrokeTransparency = 0
EntityAlertLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
EntityAlertLabel.TextTransparency = 1
EntityAlertLabel.Font = Enum.Font.RobotoCondensed
EntityAlertLabel.TextSize = 32
EntityAlertLabel.RichText = true
EntityAlertLabel.ZIndex = 999
EntityAlertLabel.Parent = ScreenGui

local ArrowTemplate = Instance.new("ImageLabel")
ArrowTemplate.Image = "rbxassetid://16368985219"
ArrowTemplate.Size = UDim2.fromOffset(50, 50)
ArrowTemplate.AnchorPoint = Vector2.new(0.5, 0.5)
ArrowTemplate.BackgroundTransparency = 1
ArrowTemplate.ImageTransparency = 1

local function MakeTween(I, P) return TweenService:Create(I, TweenInfo.new(ESP.FadeTime, Enum.EasingStyle.Quad), P) end
local function PlayTween(I, P) MakeTween(I, P):Play() end

-- ============================================================
-- INTERNAL HELPERS
-- ============================================================
local function DestroyObjectData(Object)
    if ESP.Highlights[Object] then ESP.Highlights[Object]:Destroy(); ESP.Highlights[Object] = nil end
    if ESP.Frames[Object] then ESP.Frames[Object]:Destroy(); ESP.Frames[Object] = nil end
    if ESP.Lines[Object] then if ESP.Lines[Object][1] then ESP.Lines[Object][1]:Destroy() end ESP.Lines[Object] = nil end
    if ESP.ArrowsTable[Object] then ESP.ArrowsTable[Object]:Destroy(); ESP.ArrowsTable[Object] = nil end
    if ESP.ConnectionsTable[Object] then for _, C in ipairs(ESP.ConnectionsTable[Object]) do C:Disconnect() end ESP.ConnectionsTable[Object] = nil end
    ESP.Labels[Object] = nil
    ESP.ColorTable[Object] = nil
    ESP.TextTable[Object] = nil
    ESP.ElementsEnabled[Object] = nil
    ESP.TransparencyEnabled[Object] = nil
    ESP.Objects[Object] = nil
    ESP.Meta[Object] = nil
    for I = #ESP.TotalObjects, 1, -1 do
        if ESP.TotalObjects[I] == Object then table.remove(ESP.TotalObjects, I); break end
    end
end

-- ============================================================
-- PUBLIC API
-- ============================================================

function ESP:AddESP(Params)
    local Object = Params.Object
    if ESP.Unloaded or not Object then return end
    if ESP.ElementsEnabled[Object] then return end
    if ESP.ElementsEnabled[Object] == false then DestroyObjectData(Object) end
    if not Object:IsA("BasePart") and not Object:IsA("Model") then return end

    ESP.ElementsEnabled[Object] = true
    ESP.TransparencyEnabled[Object] = false
    ESP.ConnectionsTable[Object] = ESP.ConnectionsTable[Object] or {}

    local Highlight = Instance.new("Highlight")
    Highlight.FillTransparency = 1
    Highlight.OutlineTransparency = 1
    Highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    Highlight.Enabled = false
    Highlight.Adornee = Object
    Highlight.Parent = HighlightsFolder
    ESP.Highlights[Object] = Highlight

    local TextFrame = Instance.new("Frame")
    TextFrame.Visible = false
    TextFrame.Size = UDim2.fromScale(1, 1)
    TextFrame.BackgroundTransparency = 1
    TextFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    TextFrame.Parent = BillboardsFolder

    local TextLabel = Instance.new("TextLabel")
    TextLabel.BackgroundTransparency = 1
    TextLabel.Text = Params.Text
    TextLabel.TextTransparency = 1
    TextLabel.TextStrokeTransparency = ESP.TextOutlineTransparency
    TextLabel.Size = UDim2.fromScale(1, 1)
    TextLabel.Font = ESP.Font
    TextLabel.TextSize = ESP.TextSize
    TextLabel.RichText = true
    TextLabel.TextColor3 = Params.Color
    TextLabel.Parent = TextFrame

    ESP.Frames[Object] = TextFrame
    ESP.Labels[Object] = TextLabel
    ESP.ColorTable[Object] = Params.Color
    ESP.TextTable[Object] = Params.Text
    ESP.Objects[Object] = Object
    ESP.Meta[Object] = {
        NoTracer = Params.NoTracer and true or false,
        AlwaysTracer = Params.AlwaysTracer and true or false,
        Priority = Params.Priority or 0,
    }
    table.insert(ESP.TotalObjects, Object)

    PlayTween(Highlight, { FillTransparency = ESP.FillTransparency })
    PlayTween(Highlight, { OutlineTransparency = ESP.OutlineTransparency })
    local Fade = MakeTween(TextLabel, { TextTransparency = ESP.TextTransparency })
    Fade.Completed:Once(function() ESP.TransparencyEnabled[Object] = true end)
    Fade:Play()

    local LineFrame = Instance.new("Frame")
    LineFrame.Size = UDim2.fromOffset(0, 0)
    LineFrame.BackgroundTransparency = 1
    LineFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    LineFrame.Visible = false
    LineFrame.Parent = TracersFrame

    local Stroke = Instance.new("UIStroke", LineFrame)
    Stroke.Thickness = ESP.TracerSize
    Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    Stroke.Transparency = 1

    PlayTween(LineFrame, { BackgroundTransparency = 0 })
    PlayTween(Stroke, { Transparency = 0 })
    ESP.Lines[Object] = { LineFrame, Stroke }
end

local HighlightBudget = 30
local Candidates = {}

local function ByPriority(a, b)
    if a.Priority ~= b.Priority then return a.Priority > b.Priority end
    return a.Dist < b.Dist
end

local function UpdateObject(Object, Camera, Allowed)
    local Meta = ESP.Meta[Object]
    local Frame = ESP.Frames[Object]
    local Label = ESP.Labels[Object]
    local HL = ESP.Highlights[Object]
    local Line = ESP.Lines[Object]
    if not Meta then return end
    local NoTracer, AlwaysTracer = Meta.NoTracer, Meta.AlwaysTracer
    local SP, OnScreen, ObjPos, Distance = Meta.SP, Meta.OnScreen, Meta.Pos, Meta.Dist
    local ActiveColor = ESP.Rainbow and RainbowState.Color or ESP.ColorTable[Object] or Color3.new(1, 1, 1)

    if Frame then
        Frame.Visible = OnScreen
        if OnScreen then Frame.Position = UDim2.fromOffset(SP.X, SP.Y) end
    end
    if Label then Label.TextColor3 = ActiveColor end

    local ShowHL = OnScreen and Allowed[Object] == true
    if HL then
        if HL.Adornee ~= Object then HL.Adornee = Object end
        HL.Enabled = ShowHL
        if ShowHL then
            HL.FillColor = ActiveColor
            HL.OutlineColor = ESP.MatchColors and ActiveColor or ESP.OutlineColor
            if ESP.TransparencyEnabled[Object] then
                HL.FillTransparency = ESP.FillTransparency
                HL.OutlineTransparency = ESP.OutlineTransparency
            end
        end
    end

    if OnScreen and Label then
        local DText = ESP.ShowDistance and ("\n<font size='" .. math.round(ESP.TextSize * ESP.DistanceSizeRatio) .. "'>[" .. Distance .. "]</font>") or ""
        Label.Text = (ESP.TextTable[Object] or "") .. DText
        if ESP.TransparencyEnabled[Object] then
            Label.TextTransparency = ESP.TextTransparency
            Label.TextStrokeTransparency = ESP.TextOutlineTransparency
        end
    end

    if Line then
        local Draw = ESP.Tracers and not NoTracer and (OnScreen or AlwaysTracer)
        Line[1].Visible = Draw and true or false
        if Draw then
            local SS = Camera.ViewportSize
            local Origin
            if ESP.TracerOrigin == "Center" then
                Origin = Vector2.new(SS.X / 2, SS.Y / 2)
            elseif ESP.TracerOrigin == "Top" then
                Origin = Vector2.new(SS.X / 2, 0)
            elseif ESP.TracerOrigin == "Mouse" then
                local M = UserInputService:GetMouseLocation()
                Origin = Vector2.new(M.X, M.Y)
            else
                Origin = Vector2.new(SS.X / 2, SS.Y)
            end
            local Dest = Vector2.new(SP.X, SP.Y)
            if AlwaysTracer then
                local Center = Vector2.new(SS.X / 2, SS.Y / 2)
                local Dir = Dest - Center
                if SP.Z < 0 then Dir = -Dir end
                if Dir.Magnitude < 1 then Dir = Vector2.new(0, 1) end
                local SX = Dir.X ~= 0 and (Center.X - 24) / math.abs(Dir.X) or math.huge
                local SY = Dir.Y ~= 0 and (Center.Y - 24) / math.abs(Dir.Y) or math.huge
                local Scale = math.min(SX, SY)
                if SP.Z >= 0 then Scale = math.min(Scale, 1) end
                Dest = Center + Dir * Scale
            end
            local Mid = (Origin + Dest) / 2
            Line[1].Position = UDim2.fromOffset(Mid.X, Mid.Y)
            Line[1].Size = UDim2.fromOffset((Origin - Dest).Magnitude, 1)
            Line[1].Rotation = math.deg(math.atan2(Dest.Y - Origin.Y, Dest.X - Origin.X))
            Line[1].BackgroundColor3 = ActiveColor
            Line[1].BorderSizePixel = 0
            Line[2].Color = ActiveColor
            Line[2].Thickness = ESP.TracerSize
        end
    end

    if ESP.Arrows then
        local Arrow = ESP.ArrowsTable[Object]
        if not Arrow then
            Arrow = ArrowTemplate:Clone()
            Arrow.Parent = ArrowsFrame
            ESP.ArrowsTable[Object] = Arrow
            PlayTween(Arrow, { ImageTransparency = 0 })
        end
        if OnScreen and SP.Z > 0 then
            Arrow.Visible = false
        else
            local SS = Camera.ViewportSize
            local C = Vector2.new(SS.X / 2, SS.Y / 2)
            local ToObj = (ObjPos - Camera.CFrame.Position).Unit
            local Dir = Vector2.new(SP.X, SP.Y) - C
            if Camera.CFrame.LookVector:Dot(ToObj) < 0 then Dir = -Dir end
            if Dir.Magnitude < 1 then Dir = Vector2.new(0, 1) end
            local Ang = math.atan2(Dir.Y, Dir.X)
            local Rad = math.min(SS.X, SS.Y) / 2 - (400 - ESP.ArrowRadius)
            local AP = C + Dir.Unit * Rad
            Arrow.Position = UDim2.fromOffset(AP.X, AP.Y)
            Arrow.Rotation = math.deg(Ang) - 90
            Arrow.Visible = true
            Arrow.ImageColor3 = ESP.Rainbow and ESP.RainbowColor or ESP.ColorTable[Object] or Color3.new(1, 1, 1)
        end
    end
end

local LastStep = 0
ESP.MainConnection = RunService.Heartbeat:Connect(function(Dt)
    if ESP.Unloaded then return end
    LastStep = LastStep + Dt
    if LastStep < 1 / ESP.RenderLimit then return end
    LastStep = 0
    local Camera = Workspace.CurrentCamera
    if not Camera then return end
    local CamPos = Camera.CFrame.Position
    table.clear(Candidates)
    local Snapshot = table.clone(ESP.TotalObjects)
    for _, Object in ipairs(Snapshot) do
        if ESP.ElementsEnabled[Object] then
            local Meta = ESP.Meta[Object]
            if not Object.Parent or not Object:IsDescendantOf(Workspace) then
                ESP:RemoveESP(Object)
            elseif Meta then
                local Ok, Pivot = pcall(Object.GetPivot, Object)
                if Ok then
                    local ObjPos = Pivot.Position
                    local SP, OnScreen = Camera:WorldToViewportPoint(ObjPos)
                    Meta.Pos = ObjPos
                    Meta.SP = SP
                    Meta.OnScreen = OnScreen
                    Meta.Dist = math.floor((CamPos - ObjPos).Magnitude)
                    if OnScreen then
                        table.insert(Candidates, { Object = Object, Priority = Meta.Priority, Dist = Meta.Dist })
                    end
                else
                    Meta.OnScreen = false
                    Meta.Pos = Meta.Pos or CamPos
                    Meta.SP = Meta.SP or Vector3.zero
                    Meta.Dist = Meta.Dist or 0
                end
            end
        end
    end
    table.sort(Candidates, ByPriority)
    local Allowed = {}
    for I = 1, math.min(#Candidates, HighlightBudget) do
        Allowed[Candidates[I].Object] = true
    end
    for _, Object in ipairs(Snapshot) do
        if ESP.ElementsEnabled[Object] and ESP.Meta[Object] and ESP.Meta[Object].SP then
            UpdateObject(Object, Camera, Allowed)
        end
    end
end)

function ESP:RemoveESP(Object)
    if ESP.Unloaded or not ESP.ElementsEnabled[Object] then return end
    ESP.ElementsEnabled[Object] = false
    ESP.TransparencyEnabled[Object] = false
    if ESP.Labels[Object] then PlayTween(ESP.Labels[Object], { TextTransparency = 1 }) end
    if ESP.Lines[Object] then
        PlayTween(ESP.Lines[Object][1], { BackgroundTransparency = 1 })
        PlayTween(ESP.Lines[Object][2], { Transparency = 1 })
    end
    if ESP.Highlights[Object] then
        PlayTween(ESP.Highlights[Object], { FillTransparency = 1 })
        PlayTween(ESP.Highlights[Object], { OutlineTransparency = 1 })
    end
    if ESP.ArrowsTable[Object] then PlayTween(ESP.ArrowsTable[Object], { ImageTransparency = 1 }) end
    task.delay(ESP.FadeTime + 0.05, function()
        if ESP.ElementsEnabled[Object] == false then DestroyObjectData(Object) end
    end)
end

function ESP:UpdateObjectColor(Object, Color)
    ESP.ColorTable[Object] = Color
    if ESP.Labels[Object] and not ESP.Rainbow then ESP.Labels[Object].TextColor3 = Color end
end

function ESP:SetTextSize(V)
    ESP.TextSize = V
    for _, L in pairs(ESP.Labels) do L.TextSize = V end
end

function ESP:SetTracers(Enabled)
    ESP.Tracers = Enabled
    TracersFrame.Visible = Enabled
end

function ESP:Unload()
    if ESP.Unloaded then return end
    ESP.Unloaded = true
    for _, C in pairs(ESP.ConnectionsTable) do
        for _, Conn in ipairs(C) do Conn:Disconnect() end
    end
    local objs = {}
    for O in pairs(ESP.Objects) do table.insert(objs, O) end
    for _, O in ipairs(objs) do DestroyObjectData(O) end
    if ESP.MainConnection then ESP.MainConnection:Disconnect() end
    if RainbowConnection then RainbowConnection:Disconnect() end
    if EntityAlertConnection then EntityAlertConnection:Disconnect() end
    ScreenGui.Enabled = false
end

-- ============================================================
-- RAINBOW
-- ============================================================
RainbowConnection = RunService.RenderStepped:Connect(function(Dt)
    RainbowState.Step = RainbowState.Step + Dt
    if RainbowState.Step >= 1 / 60 then
        RainbowState.Step = 0
        RainbowState.HueSetup = RainbowState.HueSetup + 1 / 400
        if RainbowState.HueSetup > 1 then RainbowState.HueSetup = 0 end
        RainbowState.Hue = RainbowState.HueSetup
        RainbowState.Color = Color3.fromHSV(RainbowState.Hue, 0.8, 1)
        ESP.RainbowColor = RainbowState.Color
    end
end)

-- ============================================================
-- ENTITY ALERT
-- ============================================================
local ActiveEntityAlerts = {}
local LastAlertUpdate    = 0
local LastAlertText      = ""
local AlertVisible       = false
local CurrentAlertTween  = nil

local AlertWhitelist = {
    ["RushMoving"]   = true,
    ["AmbushMoving"] = true,
    ["A60"]          = true,
    ["A120"]         = true,
}

local function CancelAlertTween()
    if CurrentAlertTween then
        pcall(function() CurrentAlertTween:Cancel() end)
        CurrentAlertTween = nil
    end
end

function ESP:AddEntityAlert(Entity, Alias)
    if not AlertWhitelist[Entity.Name] then return end
    ActiveEntityAlerts[Entity] = { Alias = Alias }
    Entity.Destroying:Once(function()
        ActiveEntityAlerts[Entity] = nil
    end)
end

function ESP:ClearEntityAlerts()
    ActiveEntityAlerts = {}
end

function ESP:RefreshEntityAlertLabel()
    for Entity in pairs(ActiveEntityAlerts) do
        if not Entity or not Entity.Parent or not Entity:IsDescendantOf(Workspace) then
            ActiveEntityAlerts[Entity] = nil
        end
    end
    local Entries = {}
    local Char = LocalPlayer.Character
    local RootPart = Char and Char:FindFirstChild("HumanoidRootPart")
    local Cam = Workspace.CurrentCamera
    local RefPos = (RootPart and RootPart.Position) or (Cam and Cam.CFrame.Position) or Vector3.zero
    for Entity, Data in pairs(ActiveEntityAlerts) do
        local Pos
        if Entity.PrimaryPart then
            Pos = Entity.PrimaryPart.Position
        else
            local Ok, P = pcall(function() return Entity:GetPivot().Position end)
            if Ok then Pos = P end
        end
        if Pos then
            local Dist = math.floor((RefPos - Pos).Magnitude)
            table.insert(Entries, { Alias = Data.Alias, Dist = Dist })
        end
    end
    table.sort(Entries, function(a, b) return a.Dist < b.Dist end)
    if #Entries == 0 then
        if AlertVisible then
            AlertVisible = false
            LastAlertText = ""
            CancelAlertTween()
            CurrentAlertTween = TweenService:Create(EntityAlertLabel,
                TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                { TextTransparency = 1, TextStrokeTransparency = 1 })
            CurrentAlertTween.Completed:Once(function()
                if not AlertVisible then EntityAlertLabel.Text = "" end
            end)
            CurrentAlertTween:Play()
        end
        return
    end
    local AliasParts, DistParts = {}, {}
    for _, E in ipairs(Entries) do
        table.insert(AliasParts, string.lower(E.Alias))
        table.insert(DistParts, E.Dist .. "m")
    end
    local NewText = "⚠ " .. table.concat(AliasParts, "--") .. " ⚠\n" .. table.concat(DistParts, "--")
    if NewText ~= LastAlertText then
        LastAlertText = NewText
        EntityAlertLabel.Text = NewText
    end
    if not AlertVisible then
        AlertVisible = true
        CancelAlertTween()
        EntityAlertLabel.TextTransparency = 1
        EntityAlertLabel.TextStrokeTransparency = 1
        CurrentAlertTween = TweenService:Create(EntityAlertLabel,
            TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { TextTransparency = 0, TextStrokeTransparency = 0 })
        CurrentAlertTween:Play()
    end
end

EntityAlertConnection = RunService.Heartbeat:Connect(function()
    local Now = tick()
    if Now - LastAlertUpdate < 0.1 then return end
    LastAlertUpdate = Now
    ESP:RefreshEntityAlertLabel()
end)

-- ============================================================
getgenv().ESPLibrary = ESP
return ESP
end
-- <<< esp_lib.luau

-- >>> i18n.luau
Embedded.I18N = function()
local I18N = { Lang = "vi", File = "CourierCatHub/Lang.dat" }
I18N.Dict = {
        ["Tiện ích"] = "Utility",
        ["Người chơi"] = "Character",
        ["Linh tinh"] = "Misc",
        ["Tương tác"] = "Interact",
        ["Nút nhảy"] = "Jump button",
        ["Góc nhìn 3"] = "Third person",
        ["Xuyên tường"] = "Wall pass",
        ["Tắt ESP tạm thời"] = "Temporary ESP off",
        ["Doors giải trí"] = "Doors fun",
        ["Bật tốc độ"] = "Enable speed",
        ["Tốc độ"] = "Speed",
        ["Hiện nút nhảy"] = "Show jump button",
        ["Khoá nút nhảy"] = "Lock jump button",
        ["Nút góc nhìn 3"] = "Third person button",
        ["Khoá nút góc nhìn"] = "Lock view button",
        ["Tốc độ xuyên"] = "Pass speed",
        ["Nút xuyên tường"] = "Wall pass button",
        ["Khoá nút xuyên tường"] = "Lock wall pass button",
        ["Nhảy vô hạn"] = "Infinite jump",
        ["Sức nhảy"] = "Jump power",
        ["Mở cửa từ xa"] = "Remote door open",
        ["Lưu cài đặt"] = "Save settings",
        ["Tự tương tác"] = "Auto interact",
        ["Tương tác nhanh"] = "Instant interact",
        ["Tốc độ tương tác"] = "Interact speed",
        ["Tốc độ mở cửa"] = "Door open speed",
        ["Tầm mở cửa"] = "Door reach",
        ["Tầm tương tác"] = "Interact reach",
        ["Chơi lại"] = "Play again",
        ["Về sảnh"] = "Back to lobby",
        ["Hồi sinh"] = "Revive",
        ["Bấm"] = "Press",
        ["Tắt Jumpscare"] = "Disable jumpscare",
        ["Đường Seek"] = "Seek path",
        ["Màu Seek"] = "Seek color",
        ["Đường Eyestalk"] = "Eyestalk path",
        ["Màu Eyestalk"] = "Eyestalk color",
        ["Xanh lá"] = "Green",
        ["Hồng"] = "Pink",
        ["Xanh biển"] = "Blue",
        ["Đen"] = "Black",
        ["Tự lái Minecart"] = "Auto steer Minecart",
        ["Tự chạy Seek (beta)"] = "Auto run Seek (beta)",
        ["Tốc độ bay Seek"] = "Seek fly speed",
        ["Cự ly rẽ"] = "Turn distance",
        ["Cự ly cúi"] = "Duck distance",
        ["Bỏ chướng ngại"] = "Bypass obstacles",
        ["Xoá trigger Seek"] = "Remove Seek trigger",
        ["Xoá Figure"] = "Remove Figure",
        ["Tự mở khoá thư viện"] = "Auto unlock library",
        ["Cự ly mở khoá"] = "Unlock distance",
        ["Tự giải cầu giao"] = "Auto solve breaker",
        ["ESP Cửa"] = "Door ESP",
        ["ESP Thực thể"] = "Entity ESP",
        ["ESP Vật phẩm"] = "Item ESP",
        ["ESP Người"] = "Player ESP",
        ["ESP Rương"] = "Chest ESP",
        ["ESP Chỗ trốn"] = "Hiding spot ESP",
        ["ESP Thang"] = "Ladder ESP",
        ["Hiện tên quái vật"] = "Show monster names",
        ["Nút tắt ESP"] = "ESP off button",
        ["Khoá nút tắt ESP"] = "Lock ESP off button",
        ["ESP Cầu vồng"] = "Rainbow ESP",
        ["khoảng cách"] = "Distance",
        ["Đường Kẻ"] = "Tracers",
        ["Cỡ chữ ESP"] = "ESP text size",
        ["Bỏ Cutscene"] = "Skip cutscene",
        ["Cảnh báo thực thể"] = "Entity alert",
        ["Bật FOV"] = "Enable FOV",
        ["Không rung camera"] = "No camera shake",
        ["Khoá cứng camera"] = "Lock camera",
        ["Góc nhìn thứ ba"] = "Third person view",
        ["Chống camera xuyên tường"] = "Anti camera clip",
        ["Xoá sương mù"] = "Remove fog",
        ["Tắt ESP"] = "ESP off",
        ["BẬT"] = "ON",
        ["TẮT"] = "OFF",
        ["Thông báo"] = "Notice",
        ["Prompt tức thì"] = "Instant prompt",
        ["Thư viện"] = "Library",
        ["Con Mù"] = "Figure",
        ["Bật lửa"] = "Lighter",
        ["Đèn pin"] = "Flashlight",
        ["Cậy cửa"] = "Lockpick",
        ["Thuốc"] = "Vitamins",
        ["Băng gạc"] = "Bandage",
        ["Pin"] = "Battery",
        ["Nến"] = "Candle",
        ["Thánh giá"] = "Crucifix",
        ["Que phát sáng"] = "Glowsticks",
        ["Chìa khoá xương"] = "Skeleton key",
        ["Bánh mì"] = "Bread",
        ["Phô mai"] = "Cheese",
        ["Máy tính bảng"] = "Tablet",
        ["Kéo"] = "Shears",
        ["Sinh tố"] = "Smoothie",
        ["Đa dụng"] = "Multitool",
        ["Cầu chì"] = "Fuse",
        ["Chìa khoá"] = "Key",
        ["Sách"] = "Book",
        ["Cần gạt"] = "Lever",
        ["Rương"] = "Chest",
        ["Tủ"] = "Locker",
        ["Tủ lớn"] = "Large locker",
        ["Giường"] = "Bed",
        ["Thang"] = "Ladder",
        ["Máy"] = "Machine",
        ["Chìa khoá Backdoor"] = "Backdoor key",
        ["Chìa khoá điện"] = "Electrical key",
        ["Chìa khoá sắt"] = "Iron key",
        ["Cầu chì máy phát"] = "Generator fuse",
        ["Sách thư viện"] = "Library book",
        ["Vật phẩm vô hạn"] = "Infinite items",
        ["Chọn vật phẩm vô hạn"] = "Select infinite items",
        ["Chọn tất cả vật phẩm vô hạn"] = "Select all infinite items",
        ["Tương tác nhanh theo vật phẩm"] = "Instant interact per item",
        ["Chọn tất cả vật phẩm"] = "Select all items",
        ["Bỏ chọn tất cả vật phẩm"] = "Deselect all items",
        ["Chọn"] = "Select",
        ["Bỏ"] = "Clear",
        ["Độ sáng Night Vision"] = "Night Vision brightness",
        ["Tối ưu đồ hoạ"] = "Graphics optimization",
        ["Mức đồ hoạ"] = "Graphics preset",
        ["Nhẹ"] = "Light",
        ["Mượt"] = "Smooth",
        ["Siêu mượt"] = "Ultra Smooth",
        ["Tự hoàn thành Dam Seek"] = "Auto complete Dam Seek",
}
I18N.Frags = {
        { "ESP Cửa", "Door ESP" },
        { "ESP Thực thể", "Entity ESP" },
        { "ESP Vật phẩm", "Item ESP" },
        { "ESP Người", "Player ESP" },
        { "ESP Rương", "Chest ESP" },
        { "ESP Chỗ trốn", "Hiding spot ESP" },
        { "ESP Thang", "Ladder ESP" },
        { "Đang kéo bạn chậm về phía trước — nhìn hướng muốn đi", "Slowly pulling you forward — look where you want to go" },
        { "Đã bật — tự đẩy va chạm xuống khi Figure tới gần", "Enabled — pushes collision down when Figure is near" },
        { "Hãy tương tác với hộp cầu giao — sẽ tự động giải", "Interact with the breaker box — it will solve automatically" },
        { "Đã bật — sẽ không bao giờ thua khi Figure bắt", "Enabled — never lose when Figure catches you" },
        { "Đã bật — lần sau tự khôi phục các cài đặt", "Enabled — settings restore next time" },
        { "Đã bật — tự nhập code khi tới gần ổ khoá", "Enabled — auto enters code near the padlock" },
        { "Bật — sẽ tự giải khi gặp hộp cầu giao", "On — will solve when a breaker box appears" },
        { "Đã giải thành công! Hãy tới thang máy", "Solved! Go to the elevator" },
        { "Đã mở khoá thư viện thành công!", "Library unlocked!" },
        { "Đã tắt — xoá cài đặt đã lưu", "Disabled — saved settings deleted" },
        { "Vật phẩm hiếm vừa xuất hiện", "Rare item spawned" },
        { "Executor không hỗ trợ fireproximityprompt", "Executor does not support fireproximityprompt" },
        { "Đang giải... vui lòng đợi", "Solving... please wait" },
        { "Đã bật tự động tương tác", "Auto interact enabled" },
        { "Đã bật — bán kính ", "Enabled — radius " },
        { "Prompt tức thì", "Instant prompt" },
        { " — cách bạn ", " — away from you: " },
        { "Thời gian: ", "Time: " },
        { "Lưu cài đặt", "Save settings" },
        { "Xuyên tường", "Wall pass" },
        { "Chọn tắt: ", "Mute: " },
        { "Xoá Figure", "Remove Figure" },
        { "Thông báo", "Notice" },
        { "Thư viện", "Library" },
        { "đã load", "loaded" },
        { "Đã bật", "Enabled" },
        { "Đã tắt", "Disabled" },
        { "Cửa ", "Door " },
}
table.sort(I18N.Frags, function(A, B) return #A[1] > #B[1] end)
I18N.RDict, I18N.RFrags = {}, {}
for K, V in pairs(I18N.Dict) do
    if I18N.RDict[V] == nil then I18N.RDict[V] = K end
end
I18N.RDict["Figure"] = nil

for Vi, En in pairs(I18N.Dict) do
    for _, Code in ipairs({ "Lighter", "Flashlight", "Lockpick", "Vitamins", "Bandage", "Battery", "Candle", "Crucifix", "Glowsticks",
        "SkeletonKey", "Bread", "Cheese", "Shears", "Smoothie", "Multitool", "Key", "GeneratorFuse" }) do
        if string.lower((string.gsub(En, "%s", ""))) == string.lower(Code) then
            I18N.RDict[En] = Vi .. " [" .. Code .. "]"
        end
    end
end
for _, Pair in ipairs(I18N.Frags) do
    table.insert(I18N.RFrags, { Pair[2], Pair[1] })
end
table.sort(I18N.RFrags, function(A, B) return #A[1] > #B[1] end)
function I18N.Convert(Text, ToEn)
    if type(Text) ~= "string" or Text == "" then return Text end
    local Dict, Frags = I18N.RDict, I18N.RFrags
    if ToEn then Dict, Frags = I18N.Dict, I18N.Frags end
    local Exact = Dict[Text]
    if Exact then return Exact end

    if ToEn and string.find(Text, "[", 1, true) then
        Text = string.gsub(Text, "([^,%[%]]+) %[([%w_]+)%]", function(Raw, Code)
            local Lead, Left = string.match(Raw, "^(%s*)(.-)$")
            local Tr = Dict[Left]
            if not Tr then return nil end
            if string.lower((string.gsub(Tr, "%s", ""))) == string.lower(Code) then return Lead .. Tr end
            return Lead .. Tr .. " [" .. Code .. "]"
        end)
    end
    for _, Pair in ipairs(Frags) do
        local Start, Stop = string.find(Text, Pair[1], 1, true)
        while Start do
            Text = string.sub(Text, 1, Start - 1) .. Pair[2] .. string.sub(Text, Stop + 1)
            Start, Stop = string.find(Text, Pair[1], Start + #Pair[2], true)
        end
    end
    return Text
end
function I18N.Tr(Text)
    if I18N.Lang ~= "en" then return Text end
    return I18N.Convert(Text, true)
end
function I18N.Save()
    pcall(function() if typeof(writefile) == "function" then writefile(I18N.File, I18N.Lang) end end)
end
function I18N.Load()
    pcall(function()
        if typeof(isfile) == "function" and isfile(I18N.File) then
            local V = string.gsub(readfile(I18N.File), "%s", "")
            if V == "en" or V == "vi" then I18N.Lang = V end
        end
    end)
end

return I18N
end
-- <<< i18n.luau

-- >>> modules/ojb.luau
Embedded.ObjectHandler = function()
local Module = { Name = "ObjectHandler", ApiVersion = 1 }
local Initialized = false

function Module.Init(ctx)
    assert(type(ctx) == "table", "ObjectHandler.Init: thiếu ctx")
    if Initialized then return Module end
    for _, Key in ipairs({ "State", "Functions", "Objects", "Connections", "ObjConns", "Globals", "ESP", "FakePrompts", "Reg",
        "RandStr", "Entities", "ItemNames", "LockPromptNames", "CurrentRooms", "RemotesFolder", "LocalPlayer", "Workspace",
        "RunService", "GetFloor", "GetRootPart" }) do
        assert(ctx[Key] ~= nil or Key == "RemotesFolder" or Key == "CurrentRooms", "ObjectHandler.Init: ctx thiếu " .. Key)
    end
    Initialized = true

    local State, Functions, Objects, Connections, ObjConns, Globals = ctx.State, ctx.Functions, ctx.Objects, ctx.Connections, ctx.ObjConns, ctx.Globals
    local ESP, FakePrompts, Reg, _RandStr = ctx.ESP, ctx.FakePrompts, ctx.Reg, ctx.RandStr
    local Entities, ItemNames, LockPromptNames = ctx.Entities, ctx.ItemNames, ctx.LockPromptNames
    local CurrentRooms, RemotesFolder, LocalPlayer, Workspace, RunService = ctx.CurrentRooms, ctx.RemotesFolder, ctx.LocalPlayer, ctx.Workspace, ctx.RunService
    local GetFloor, GetRootPart = ctx.GetFloor, ctx.GetRootPart

    function Functions.StartSeekTrigger(Object)
        if not Object or Object:GetAttribute("_SeekTriggerRunning") then return end
        if typeof(firetouchinterest) ~= "function" then return end
        if not (GetFloor() == "Fools" or GetFloor() == "OldHotel") then return end
        Object:SetAttribute("_SeekTriggerRunning", true)
        task.spawn(function()
            while State.RemoveSeekTrigger and Object:IsDescendantOf(game) do
                for _, Part in Object:GetChildren() do
                    if Part:IsA("BasePart") and GetRootPart() then
                        firetouchinterest(GetRootPart(), Part, 0)
                        task.wait()
                        firetouchinterest(GetRootPart(), Part, 1)
                    end
                end
                task.wait()
            end
            pcall(function() Object:SetAttribute("_SeekTriggerRunning", nil) end)
        end)
    end

    function Functions.LockParts(Root, Resolve, SelfOnly, OnPart)
        local Conns = {}
        local function Lock(Part)
            if not Part:IsA("BasePart") then return end
            local _, Props = Resolve(Part)
            if OnPart then OnPart(Part) end
            local function Enforce()
                local On = Resolve(Part)
                if not On then return end
                for Prop, Value in Props do
                    if Part[Prop] ~= Value then Part[Prop] = Value end
                end
            end
            Enforce()
            for Prop in Props do
                table.insert(Conns, Part:GetPropertyChangedSignal(Prop):Connect(Enforce))
            end
        end
        if SelfOnly then
            Lock(Root)
        else
            for _, D in Root:GetDescendants() do Lock(D) end
            table.insert(Conns, Root.DescendantAdded:Connect(Lock))
        end

        local Handle = {}
        function Handle.Disconnect()
            for _, C in Conns do C:Disconnect() end
            table.clear(Conns)
            ObjConns[Handle] = nil
        end
        ObjConns[Handle] = true
        Root.Destroying:Once(Handle.Disconnect)
    end

    function Functions.HandleObject(Object)

        local RoomRoot, Cur = nil, Object
        while Cur do
            local P = Cur.Parent
            if P == CurrentRooms then RoomRoot = Cur; break end
            Cur = P
        end
        if RoomRoot and RoomRoot ~= Object then Object:SetAttribute("ParentRoom", tonumber(RoomRoot.Name)) end
        local Name = Object.Name

        if Name == "Door" and Object.Parent and tonumber(Object.Parent.Name) then
            local DoorParts = {}
            for _, C in Object:GetChildren() do
                if C.Name == "Door" and C:IsA("BasePart") then table.insert(DoorParts, C) end
            end
            if #DoorParts == 0 then
                local T0 = os.clock()
                repeat
                    task.wait(0.05)
                    for _, C in Object:GetChildren() do
                        if C.Name == "Door" and C:IsA("BasePart") then table.insert(DoorParts, C) end
                    end
                until #DoorParts >= 1 or os.clock() - T0 > 5 or not Object:IsDescendantOf(Workspace)
            end
            if #DoorParts >= 1 and Object:IsDescendantOf(Workspace) then

                local Model = Instance.new("Model", Object)
                Model.Name = "ESPModel"; Instance.new("Humanoid", Model).Name = "ESPHumanoid"
                Model:SetAttribute("ParentRoom", tonumber(Object.Parent.Name))
                for _, D in DoorParts do
                    local HP = Instance.new("Part", Model)
                    HP.Transparency = 0.999; HP.Size = D.Size; HP.CanCollide = false; HP.CFrame = D.CFrame
                    HP:SetAttribute("ParentRoom", tonumber(Object.Parent.Name))
                    local W = Instance.new("WeldConstraint", HP); W.Part0 = HP; W.Part1 = D
                end
                Reg("Doors", Model)
                if State.DoorESP then
                    Functions.AddESP({ Object = Model, Text = "Cửa " .. Functions.GetDoorNumber(Object), Color = State.DoorColor, Priority = 100 }, true)
                end
            end
            Functions.SetupDoorReach(Object)

        elseif Name == "Wardrobe" or Name == "Locker_Large" or Name == "Bed"
            or Name == "RetroWardrobe" or Name == "Backdoor_Wardrobe" or Name == "Rooms_Locker" then
            local Label = "Tủ"
            if Name == "Locker_Large" or Name == "Rooms_Locker" then Label = "Tủ lớn"
            elseif Name == "Bed" then Label = "Giường" end
            table.insert(Objects.HidingSpots, Object)
            if State.HidingESP then Functions.AddESP({ Object = Object, Text = Label, Color = State.HidingColor }, true) end

        elseif Name == "ChestBox" or Name == "ChestBoxLocked" or Name == "Toolbox"
            or Name == "Toolbox_Locked" or Name == "Locker_Small_Locked" then
            Reg("Chests", Object)
            if State.ChestESP then Functions.AddESP({ Object = Object, Text = "Rương", Color = State.ChestColor }, true) end

        elseif Functions.IsChestVine(Name) then
            Reg("Chests", Object)
            if State.ChestESP then
                Functions.AddESP({ Object = Object, Text = "Rương rêu", Color = State.ChestColor }, Object:GetAttribute("ParentRoom") ~= nil)
            end

        elseif Name == "FuseObtain" then

            if not Object:FindFirstChild("ModulePrompt") then Object:WaitForChild("ModulePrompt", 5) end
            if not Object.Parent then return end
            Reg("Items", Object)
            Object:SetAttribute("ESP_Label", "Cầu chì")
            if State.ItemESP then
                Functions.AddESP({ Object = Object, Text = "Cầu chì", Color = State.ItemColor }, Object:GetAttribute("ParentRoom") ~= nil)
            end

        elseif ItemNames[Name] and (Object:FindFirstChild("ModulePrompt") or Name == "FuseHolder") then
            Reg("Items", Object)
            if State.ItemESP then
                local Label = ItemNames[Name]
                local Col = State.ItemColor
                Functions.AddESP({ Object = Object, Text = Label, Color = Col }, Object:GetAttribute("ParentRoom") ~= nil)
            end

        elseif Name == "Key" then
            Reg("Items", Object)
            Object:SetAttribute("ESP_Label", "Chìa khoá")
            if State.ItemESP then
                Functions.AddESP({ Object = Object, Text = "Chìa khoá", Color = Color3.fromRGB(255, 215, 0) }, true)
            end
        elseif Name == "LiveHintBook" then
            Reg("Items", Object)
            Object:SetAttribute("ESP_Label", "Sách")
            if State.ItemESP or State.HintBookESP then
                Functions.AddESP({ Object = Object, Text = "Sách", Color = State.ItemColor }, true)
            end
        elseif Name == "LotusPetalPickup" then
            Reg("Items", Object)
            Object:SetAttribute("ESP_Label", "Hoa sen")
            if State.ItemESP then
                Functions.AddESP({ Object = Object, Text = "Hoa sen", Color = State.LotusColor }, Object:GetAttribute("ParentRoom") ~= nil)
            end
        elseif Name == "LeverForGate" then
            Reg("Items", Object)
            Object:SetAttribute("ESP_Label", "Cần gạt")
            if State.ItemESP or State.LeverESP then
                Functions.AddESP({ Object = Object, Text = "Cần gạt", Color = State.ItemColor }, true)
            end

        elseif Name == "LiveBreakerPolePickup" or Name == "MinesAnchor" then

            if not Object.PrimaryPart then
                for _, P in ipairs(Object:GetDescendants()) do
                    if P:IsA("BasePart") then
                        Object.PrimaryPart = P
                        break
                    end
                end
            end
            Reg("Items", Object)
            local MLabel = ItemNames[Name] or "Máy"
            Object:SetAttribute("ESP_Label", MLabel)
            if State.ItemESP then
                Functions.AddESP({
                    Object = Object,
                    Text   = MLabel,
                    Color  = State.ItemColor
                }, false)
            end

        elseif Name == "GoldPile" and Object:IsA("Model") then
            Reg("Gold", Object)
            if State.GoldESP then Functions.AddESP({ Object = Object, Text = "Vàng", Color = State.GoldColor }, true) end

        elseif Name == "WaterPump" and Object:IsA("Model") then
            table.insert(Objects.Objectives, Object)
            local Wheel = Object:WaitForChild("Wheel", 10)
            local Snd = Wheel and Wheel:FindFirstChild("Sound")
            if Snd then
                Snd.Played:Once(function() Object:SetAttribute("Abysall_Completed", true) end)
            end

        elseif Name == "Ladder" then
            table.insert(Objects.Ladders, Object)
            if State.DoorESP then Functions.AddESP({ Object = Object, Text = "Thang", Color = State.LadderColor }, true) end

        elseif Name == "Lava" then
            table.insert(Objects.Obstructions, Object)
            if State.BypassKillbricks then Object.CanTouch = false end

        elseif Name == "ScaryWall" then
            Functions.LockParts(Object, function(Part)
                return State.BypassSeekingWall, { CanTouch = false, CanCollide = false }
            end)
            table.insert(Objects.Obstructions, Object)

        elseif Name == "SideroomSpace" then
            if State.BypassVacuum then
                local Col = Object:WaitForChild("Collision", 10)
                if Col then Col.CanCollide = true; Col.CanTouch = false end
            end
            table.insert(Objects.Traps, Object)

        elseif Name == "BananaPeel" then
            if State.BypassBanana then Object.CanTouch = false end
            table.insert(Objects.Traps, Object)

        elseif Name == "JeffTheKiller" then
            if State.BypassJeff then
                for _, Part in Object:GetDescendants() do
                    if Part:IsA("BasePart") then Part.CanCollide = false; Part.CanTouch = false end
                end
                local Hum = Object:WaitForChild("Humanoid", 10)
                if Hum then Hum.Health = 0 end
            end
            table.insert(Objects.Traps, Object)

        elseif Name == "Seek_Arm" or Name == "ChandelierObstruction" then
            Functions.LockParts(Object, function()
                return State.BypassSeekObstructions, { CanTouch = false }
            end, false, function(Part) table.insert(Objects.SeekObstructions, Part) end)
        elseif Name == "SeekFloodline" then
            Functions.LockParts(Object, function()
                return State.BypassSeekObstructions, { CanCollide = true }
            end, true)
            table.insert(Objects.SeekObstructions, Object)

        elseif Name == "TriggerEventCollision" then
            table.insert(Objects.EventTriggers, Object)
            if State.RemoveSeekTrigger then Functions.StartSeekTrigger(Object) end

    elseif Entities[Name] then
        table.insert(Objects.Entities, Object)
        if State.EntityESP then
            Functions.AddESP({ Object = Object, Text = Functions.GetEntityText(Object), Color = State.EntityColor, AlwaysTracer = (Object.Name ~= "Snare"), NoTracer = (Object.Name == "Snare") })
        end

        if Name == "GiggleCeiling" then
            local function KillHitbox(Part)
                if Part.Name == "Hitbox" and Part:IsA("BasePart") then
                    Part.CanTouch = false
                end
            end
            if State.BypassGiggle then
                for _, D in Object:GetDescendants() do KillHitbox(D) end
                local HC = Object.DescendantAdded:Connect(function(D)
                    if State.BypassGiggle then KillHitbox(D) end
                end)
                ObjConns[HC] = true
                Object.Destroying:Once(function() HC:Disconnect() end)
            end
        end

        if Name == "Snare" then
            if State.BypassSnare then
                for _, P in Object:GetDescendants() do
                    if P:IsA("BasePart") then P.CanTouch = false end
                end
            end
            local SC = Object.DescendantAdded:Connect(function(P)
                if P:IsA("BasePart") and State.BypassSnare then P.CanTouch = false end
            end)
            ObjConns[SC] = true
            Object.Destroying:Once(function() SC:Disconnect() end)

            task.spawn(function()
                local SnareFolder = Object:FindFirstChild("Snare") or Object:WaitForChild("Snare", 5)
                if SnareFolder then
                    local Roots = SnareFolder:FindFirstChild("Roots")
                    if Roots and Roots:IsA("BasePart") then Roots.Transparency = 1 end
                    local Base = SnareFolder:FindFirstChild("SnareBase")
                    if Base and Base:IsA("BasePart") then Base.Transparency = 1 end
                end
                local Void = Object:FindFirstChild("Void")
                if Void and Void:IsA("BasePart") then
                    Void.Transparency = 0
                    Void.Color = Color3.fromRGB(76, 67, 55)
                end
            end)
        end

    elseif Name == "GloomPile" then
        table.insert(Objects.Traps, Object)
        local function Apply(P)
            if State.BypassGloombatEggs and P:IsA("BasePart") then P.CanTouch = false end
        end
        for _, P in Object:GetDescendants() do Apply(P) end
        local GC = Object.DescendantAdded:Connect(Apply)
        ObjConns[GC] = true
        Object.Destroying:Once(function() GC:Disconnect() end)

    elseif Name == "DoorFake" or Name == "FakeDoor" then

        if Object.Parent and Object:FindFirstChild("Hidden") then
            table.insert(Objects.Traps, Object)
            if State.EntityESP then
                Functions.AddESP({ Object = Object, Text = "Dupe", Color = State.EntityColor, AlwaysTracer = true }, Object:GetAttribute("ParentRoom") ~= nil)
            end
            if State.BypassDupe then
                Object.Hidden.CanTouch = false
                local Lock = Object:FindFirstChild("Lock")
                local UP = Lock and Lock:FindFirstChild("UnlockPrompt")
                if UP then UP.Enabled = false end
            end
        end

    elseif Name == "ElevatorBreaker" then
        if State.AutoBreakerBox and not Globals.BreakerBoxNotified then
            Globals.BreakerBoxNotified = true
        end
        task.spawn(function()
            local SurfaceGui = Object:WaitForChild("SurfaceGui", 10)
            if not SurfaceGui then return end
            local Frame = SurfaceGui:WaitForChild("Frame", 5)
            if not Frame then return end
            local Code = Frame:WaitForChild("Code", 5)
            if not Code then return end

            if Connections.BreakerConnection then
                Connections.BreakerConnection:Disconnect()
            end

            Connections.BreakerConnection = Code:GetPropertyChangedSignal("Text"):Connect(function()
                Globals.BreakerBoxInteracted = true
                if State.AutoBreakerBox then
                    if not Globals.BreakerBoxStartNotified
                       and (GetFloor() == "Fools" or GetFloor() == "OldHotel") then
                        Globals.BreakerBoxStartNotified = true
                    end
                    pcall(function() RemotesFolder.EBF:FireServer() end)
                end
            end)
        end)
        Object.Destroying:Once(function()
            if Connections.BreakerConnection then
                Connections.BreakerConnection:Disconnect()
                Connections.BreakerConnection = nil
            end
        end)

    elseif Name == "ElevatorCar" then
        local ElevConn = Object.DescendantAdded:Connect(function(Desc)
            if State.AutoBreakerBox
               and Desc.Name == "TouchInterest"
               and not Globals.BreakerBoxFinishedNotified then
                Globals.BreakerBoxFinishedNotified = true
            end
        end)
        Object.Destroying:Once(function() ElevConn:Disconnect() end)

    elseif Name == "Padlock" then
            Globals.Padlock = Object
            if Connections.PadlockConnection then
                Connections.PadlockConnection:Disconnect()
                Connections.PadlockConnection = nil
            end
            local LastPadlockFire = 0
            local PadlockFired = false
            local PadlockDist = math.huge
            Connections.PadlockConnection = RunService.Heartbeat:Connect(function()
                if not Object or not Object.Parent or not Object.PrimaryPart then return end
                if not RemotesFolder or not RemotesFolder:FindFirstChild("PL") then return end
                if tick() - LastPadlockFire < 0.25 then return end
                LastPadlockFire = tick()
                local Dist = LocalPlayer:DistanceFromCharacter(Object.PrimaryPart.Position)
                PadlockDist = Dist
                if State.AutoUnlockPadlock then
                    local Code = Functions.GetLibraryCode()
                    if Code and tonumber(Code) and Dist < State.AutoUnlockDistance then
                        PadlockFired = true
                        pcall(function() RemotesFolder.PL:FireServer(Code) end)
                    end
                end
            end)

            Object.Destroying:Once(function()
                if Globals.Padlock == Object then Globals.Padlock = nil end
                if Connections.PadlockConnection then
                    Connections.PadlockConnection:Disconnect()
                    Connections.PadlockConnection = nil
                end
            end)

        elseif Name == "PathLights" then
            local ObjectsToHighlight = {}; local PreviousNode = nil
            local function CreateSeekNode(Light)
                if Light.Name ~= "SeekGuidingLight" or Light:GetAttribute("Highlighted") then return end
                Light:SetAttribute("Highlighted", true)
                local NewNode = Instance.new("Part")
                NewNode.Size = Vector3.one; NewNode.Transparency = 1; NewNode.Parent = Globals.SeekNodesFolder
                NewNode.Anchored = true; NewNode.CFrame = Light.CFrame; NewNode.CanCollide = false; NewNode.Name = "SeekLightNode"
                local PrevNode2 = PreviousNode or NewNode; PreviousNode = NewNode
                local Beam = Instance.new("Beam")
                Beam.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, State.ShowSeekPathColor), ColorSequenceKeypoint.new(1, State.ShowSeekPathColor) })
                Beam.FaceCamera = true; Beam.Width0 = 0.2; Beam.Width1 = 0.2; Beam.Brightness = 10
                Beam.LightInfluence = 0; Beam.LightEmission = 0; Beam.Enabled = true
                local Vis = State.ShowSeekPath and 0 or 1
                Beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, Vis), NumberSequenceKeypoint.new(1, Vis) })
                Beam.Parent = Globals.SeekNodesFolder
                local A0 = Instance.new("Attachment", NewNode); local A1 = Instance.new("Attachment", PrevNode2)
                Beam.Attachment0 = A0; Beam.Attachment1 = A1
                table.insert(Objects.SeekHighlights, Beam)
            end
            for _, Child in Object:GetChildren() do table.insert(ObjectsToHighlight, Child) end
            local PLConn = Object.ChildAdded:Connect(function(Child) table.insert(ObjectsToHighlight, Child) end)
            task.spawn(function()
                while Object and Object.Parent do
                    local Light = table.remove(ObjectsToHighlight, 1)
                    if Light then pcall(CreateSeekNode, Light); task.wait() else task.wait(0.2) end
                end
            end)
            ObjConns[PLConn] = true; table.insert(Objects.PathLights, Object)
            Object.Destroying:Once(function() PLConn:Disconnect() end)
        elseif Name == "SeekMovingNewClone" then
            local Conn = Object.Destroying:Connect(function()
                for _, Folder in pairs(Objects.PathLights) do if Folder and Folder.Parent then Folder:ClearAllChildren() end end
                if Globals.SeekNodesFolder then Globals.SeekNodesFolder:ClearAllChildren() end
                table.clear(Objects.SeekHighlights)
            end)
            ObjConns[Conn] = true

        elseif Name == "RunnerNodes" then
            local function IsBehind(P1, P2)
                local A = (P1.CFrame + P1.CFrame.LookVector).Position
                local B = (P1.CFrame + P1.CFrame.LookVector * -1).Position
                return (A - P2.Position).Magnitude > (B - P2.Position).Magnitude
            end
            local function GetDirection(P1, P2)
                local RD = P1.CFrame.RightVector:Dot(P1.Position - P2.Position)
                if RD > 0.5 then return IsBehind(P1, P2) and "Right" or "Left" end
                if RD < -0.5 then return IsBehind(P1, P2) and "Left" or "Right" end
                return "Straight"
            end
            local function GetClosestNode(Node)
                local Best, BestDist = nil, math.huge
                local ID2 = tonumber(Node.Name:match("MinecartNode(%d+)"))
                for _, Other in Object:GetChildren() do
                    local OID = tonumber(Other.Name:match("MinecartNode(%d+)"))
                    if Other ~= Node and OID and ID2 and OID > ID2 then
                        local D = (Node.Position - Other.Position).Magnitude
                        if D < BestDist and Other:GetAttribute("DistanceBlacklist") ~= true then BestDist = D; Best = Other end
                    end
                end
                return Best
            end
            local Registered = {}
            local function Register()
                for _, Node in Object:GetChildren() do
                    if not Registered[Node] and Node:GetAttribute("ForceConnect") then
                        local NextNode = GetClosestNode(Node)
                        if NextNode then
                            Registered[Node] = true
                            Node:SetAttribute("Turn", GetDirection(Node, NextNode))
                            table.insert(Objects.SeekNodes, Node)
                        end
                    end
                end
            end
            task.spawn(function()

                for _, Node in Object:GetChildren() do
                    local NID = tonumber(Node.Name:match("MinecartNode(%d+)"))
                    if Node:GetAttribute("DeathType") then Node:SetAttribute("DistanceBlacklist", true) end
                    for I = 1, 20 do
                        local NextNode = NID and Object:FindFirstChild("MinecartNode" .. (NID + I))
                        if NextNode and NextNode:GetAttribute("DeathType") ~= nil then Node:SetAttribute("DistanceBlacklist", true) end
                    end
                    local PrevNode3 = NID and Object:FindFirstChild("MinecartNode" .. (NID - 1))
                    if PrevNode3 and PrevNode3:GetAttribute("ForceConnect") then Node:SetAttribute("DistanceBlacklist", nil) end
                    task.wait()
                end

                Register()
                while Object and Object.Parent do
                    task.wait(1)
                    Register()
                end
            end)

        elseif Name == "DuckBoard" then
            table.insert(Objects.SeekDuckBoards, Object)

        elseif Name == "Bridge" then
            task.spawn(function()
                for _, Child in Object:GetChildren() do
                    if Child.Name == "PlayerBarrier" and Child.Size.Y == 2.75
                        and (Child.Rotation.X == 0 or Child.Rotation.X == 180) then
                        local NB = Child:Clone()
                        NB.CFrame = NB.CFrame * CFrame.new(0, 0, -5)
                        NB.Name = _RandStr()
                        NB.Size = Vector3.new(NB.Size.X, NB.Size.Y, 11)
                        NB.Parent = Object
                        NB.CanCollide = State.BypassSeekObstructions
                        NB.Color = Color3.fromRGB(0, 255, 255)
                        NB.Transparency = State.BypassSeekObstructions and 0 or 1
                        NB.Material = Enum.Material.ForceField
                        table.insert(Objects.SeekBridges, NB)
                    end
                    task.wait()
                end
            end)

        elseif Object:IsA("ProximityPrompt") and not Object:GetAttribute("FakePrompt") then
            if Object:HasTag("DisableWhenEnabledOnClient") then
                pcall(function() Object:RemoveTag("DisableWhenEnabledOnClient") end)
            end

            if Object:GetAttribute("HoldDuration_Old") == nil then
                Object:SetAttribute("HoldDuration_Old", Object.HoldDuration)
            end
            local ItemName = Functions.GetPromptItemName(Object)
            if ItemName then Functions.RegisterInstantItem(ItemName) end
            if State.InstantPrompts or (ItemName and State.InstantItems[ItemName]) then
                Object.HoldDuration = 0
            end
            if Object:GetAttribute("MaxActivationDistance_Old") == nil then
                Object:SetAttribute("MaxActivationDistance_Old", Object.MaxActivationDistance)
            end
            Object.MaxActivationDistance = Object:GetAttribute("MaxActivationDistance_Old") * State.PromptReach

            if typeof(fireproximityprompt) == "function" and GetFloor() ~= "OldHotel" and GetFloor() ~= "Fools" then
                local IsLockPrompt = LockPromptNames[Object.Name]
                    or (Object.Parent and Object.Parent:GetAttribute("Locked") == true)
                    or (Object.Parent and Object.Parent.Parent and Object.Parent.Parent.Name == "Locker_Small_Locked" and Object.Name == "ActivateEventPrompt")

                if IsLockPrompt then
                    local FakePrompt = Object:Clone()
                    FakePrompt:SetAttribute("FakePrompt", true)
                    task.wait()
                    FakePrompt.Parent = Object.Parent

                    FakePrompt:SetAttribute("HoldDuration_Old", Object:GetAttribute("HoldDuration_Old"))

                    FakePrompt.HoldDuration = Object.HoldDuration
                    FakePrompt.RequiresLineOfSight = Object.RequiresLineOfSight
                    FakePrompt.MaxActivationDistance = Object.MaxActivationDistance
                    FakePrompt:SetAttribute("MaxActivationDistance_Old", Object:GetAttribute("MaxActivationDistance_Old"))

                    if State.InstantPrompts then FakePrompt.HoldDuration = 0 end

                    FakePrompts[FakePrompt] = Object
                    pcall(function() Object.Parent = Globals.PromptContainer end)

                    local FPEnabledConn = Object:GetPropertyChangedSignal("Enabled"):Connect(function()
                        FakePrompt.Enabled = Object.Enabled
                    end)
                    Object:GetPropertyChangedSignal("ActionText"):Once(function()
                        Object.Parent = FakePrompt.Parent
                        FakePrompt:Destroy()
                        FPEnabledConn:Disconnect()
                    end)
                    Object.Destroying:Once(function()
                        FakePrompt:Destroy()
                        FPEnabledConn:Disconnect()
                    end)
                    ObjConns[FPEnabledConn] = true
                    table.insert(Objects.Prompts, FakePrompt)

                    FakePrompt.Enabled = false
                    task.wait()
                    FakePrompt.Enabled = Object.Enabled
                end
            end
            table.insert(Objects.Prompts, Object)
    	end
    end

    return Module
end

function Module.Cleanup()
    Initialized = false
end

return Module
end
-- <<< modules/ojb.luau

-- >>> modules/MinecartAutoDrive.luau
Embedded.MinecartAutoDrive = function()
local Module = { Name = "MinecartAutoDrive", ApiVersion = 1 }
local Initialized = false

function Module.Init(ctx)
    assert(type(ctx) == "table", "MinecartAutoDrive.Init: thiếu ctx")
    if Initialized then return Module end
    for _, Key in ipairs({ "State", "Functions", "Objects", "Connections", "Globals", "LocalPlayer", "RunService", "GetFloor", "GetMainGame" }) do
        assert(ctx[Key] ~= nil, "MinecartAutoDrive.Init: ctx thiếu " .. Key)
    end
    Initialized = true

    local State, Functions, Objects, Connections, Globals = ctx.State, ctx.Functions, ctx.Objects, ctx.Connections, ctx.Globals
    local LocalPlayer, RunService = ctx.LocalPlayer, ctx.RunService
    local GetFloor, GetMainGame = ctx.GetFloor, ctx.GetMainGame

    local Cfg = { PassMargin = 3, PassMemory = 1.5, DuckInterval = 0.1 }
    local Track = setmetatable({}, { __mode = "k" })
    local Passed = setmetatable({}, { __mode = "k" })

    Globals.NearestTurnNode = nil
    Globals.AutoMinecartDucked = false
    Globals.LastDuck = 0

    local function Active()
        return State.AutoSteerMinecart == true and GetFloor() == "Mines" and Functions.GetMinecart()
    end
    Functions.IsMinecartAutoActive = Active

    function Functions.GetNearestTurnNode()
        local Now = tick()
        local Best, BestDist = nil, math.huge
        for _, Node in Objects.SeekNodes do
            if Node and Node.Parent then
                local D = LocalPlayer:DistanceFromCharacter(Node.Position)
                local T = Track[Node]
                if not T then
                    T = { Min = D }
                    Track[Node] = T
                end
                if D < T.Min then T.Min = D end
                if D > T.Min + Cfg.PassMargin and T.Min < State.MinecartTurnDistance then
                    Passed[Node] = Now + Cfg.PassMemory
                end
                if D > State.MinecartTurnDistance + 10 then
                    T.Min = D
                end
                local PassUntil = Passed[Node]
                if PassUntil and Now >= PassUntil and D > State.MinecartTurnDistance then
                    Passed[Node] = nil
                    T.Min = D
                end
                if not (PassUntil and Now < PassUntil) and D < State.MinecartTurnDistance and D < BestDist then
                    BestDist = D
                    Best = Node
                end
            end
        end
        return Best
    end

    function Functions.GetNearestDuckBoard()
        local Nearest = { Distance = math.huge, Object = nil }
        for _, Board in Objects.SeekDuckBoards do
            if Board and Board.PrimaryPart and Board.Parent then
                local D = LocalPlayer:DistanceFromCharacter(Board.PrimaryPart.Position)
                if D < State.MinecartDuckDistance and D < Nearest.Distance then Nearest.Distance = D; Nearest.Object = Board end
            end
        end
        return Nearest.Object
    end

    local function TurnDir(Node)
        local Turn = Node:GetAttribute("Turn")
        if Turn == "Left" then return -1 end
        if Turn == "Right" then return 1 end
        return 0
    end

    local function SteerVector(Dir)
        if Dir == 0 then return Vector3.zero end
        local MG = GetMainGame()
        local Ax = 0
        if type(MG) == "table" then Ax = tonumber(MG.ax) or 0 end
        return CFrame.Angles(0, -math.rad(Ax), 0):VectorToWorldSpace(Vector3.new(Dir, 0, 0))
    end

    Functions.RegisterMoveFilter("MinecartAutoDrive", function(Mode)
        if not Active() then return nil end
        if Mode == "get" then
            local Node = Globals.NearestTurnNode
            if Node and Node.Parent then return SteerVector(TurnDir(Node)) end
            return Vector3.zero
        end
        return Vector3.zero
    end, 10)

    Connections.MinecartNodeTracker = RunService.Heartbeat:Connect(function()
        if not Active() then
            Globals.NearestTurnNode = nil
            return
        end
        Globals.NearestTurnNode = Functions.GetNearestTurnNode()
    end)

    Connections.AutoSteerMinecartDuckHandler = RunService.Heartbeat:Connect(function()
        local InCart = State.AutoSteerMinecart == true and Functions.GetMinecart()
        if not InCart then return end
        if tick() - Globals.LastDuck < Cfg.DuckInterval then return end
        local MG = Functions.GetMainGame()
        if not MG or type(MG) ~= "table" or type(MG.crouch) ~= "function" then
            Globals.LastDuck = tick()
            return
        end
        local Board = Functions.GetNearestDuckBoard()
        if not Globals.AutoMinecartDucked and Board then
            pcall(function() MG.crouch(true) end)
            Globals.AutoMinecartDucked = true
        elseif not Board and Globals.AutoMinecartDucked then
            pcall(function() MG.crouch(false) end)
            Globals.AutoMinecartDucked = false
        end
        Globals.LastDuck = tick()
    end)

    function Module.SetEnabled(On)
        State.AutoSteerMinecart = On and true or false
        if not On then
            Globals.NearestTurnNode = nil
            if Globals.AutoMinecartDucked then
                local MG = Functions.GetMainGame()
                if type(MG) == "table" and type(MG.crouch) == "function" then pcall(function() MG.crouch(false) end) end
                Globals.AutoMinecartDucked = false
            end
        end
    end

    function Module.Cleanup()
        State.AutoSteerMinecart = false
        Globals.NearestTurnNode = nil
        Globals.AutoMinecartDucked = false
        pcall(Functions.UnregisterMoveFilter, "MinecartAutoDrive")
        for _, Name in ipairs({ "MinecartNodeTracker", "AutoSteerMinecartDuckHandler" }) do
            local C = Connections[Name]
            if C then pcall(function() C:Disconnect() end); Connections[Name] = nil end
        end
    end

    return Module
end

return Module
end
-- <<< modules/MinecartAutoDrive.luau

-- >>> modules/AutoDamseek.lua
Embedded.AutoDamseek = function()
local Module = { Name = "AutoDamseek", ApiVersion = 1 }
local Initialized = false

function Module.Init(ctx)
    assert(type(ctx) == "table", "AutoDamseek.Init: thiếu ctx")
    if Initialized then return Module end
    for _, Key in ipairs({ "State", "Functions", "Objects", "Globals", "GetFloor", "GetRefs" }) do
        assert(ctx[Key] ~= nil, "AutoDamseek.Init: ctx thiếu " .. Key)
    end
    Initialized = true

    local Functions, Objects, Globals = ctx.Functions, ctx.Objects, ctx.Globals
    local GetFloor, GetRefs, RemotesFolder = ctx.GetFloor, ctx.GetRefs, ctx.RemotesFolder

    Globals.AutoDamRunning = false
    Globals.AutoDamCancel = false

    function Module.Run()
        if Globals.AutoDamRunning or GetFloor() ~= "Mines" then return end
        Globals.AutoDamRunning = true
        Globals.AutoDamCancel = false
        task.spawn(function()
            local StartChar = GetRefs()
            local CutUntil = 0
            local Cut = RemotesFolder and RemotesFolder:FindFirstChild("Cutscene")
            local CutConn = Cut and Cut.OnClientEvent:Connect(function() CutUntil = tick() + 7 end)
            local Visited = {}
            local Deadline = tick() + 180

            local function Aborted()
                local Char, Hum = GetRefs()
                return Globals.AutoDamCancel or Char ~= StartChar or not Hum
                    or Hum.Health <= 0 or tick() > Deadline
            end

            local function GetNextPump()
                local Highest, Obj = -69420, nil
                for _, O in Objects.Objectives do
                    if O and O.Parent and O.Name == "WaterPump" and not Visited[O] and O:GetAttribute("Abysall_Completed") ~= true then
                        local Ok, Pos = pcall(function() return (O.PrimaryPart and O.PrimaryPart.Position) or O:GetPivot().Position end)
                        if Ok and Pos.X == Pos.X and Pos.Y == Pos.Y and Pos.Z == Pos.Z and Pos.Magnitude < 1e5 and Pos.Y > Highest then
                            Highest, Obj = Pos.Y, O
                        end
                    end
                end
                return Obj
            end

            pcall(function()
                while not Aborted() do
                    local Pump = GetNextPump()
                    if not Pump then break end
                    Visited[Pump] = true
                    local PumpStart = tick()
                    while not Aborted() and Pump.Parent and Pump:GetAttribute("Abysall_Completed") ~= true do
                        task.wait(0.1)
                        if tick() - PumpStart > 40 then break end
                        local Char = GetRefs()
                        if tick() < CutUntil or not Char then continue end
                        pcall(function() Char:PivotTo(Pump:GetPivot()) end)
                        local Prompt = Pump:FindFirstChild("ValvePrompt", true)
                        if Prompt then Functions.ForceFirePrompt(Prompt) end
                    end
                    task.wait(0.1)
                end
            end)

            if CutConn then CutConn:Disconnect() end
            Globals.AutoDamRunning = false
        end)
    end

    function Module.Cancel()
        Globals.AutoDamCancel = true
    end

    Functions.RunAutoDam = Module.Run
    Functions.CancelAutoDam = Module.Cancel

    function Module.Cleanup()
        Globals.AutoDamCancel = true
    end

    return Module
end

return Module
end
-- <<< modules/AutoDamseek.lua

local function SafeLoad(Name)
    local Ok, Res = pcall(Embedded[Name])
    if not Ok or Res == nil then
        warn(("[hyperos_2.0] Không tải được %s: %s"):format(Name, tostring(Res)))
        return nil
    end
    return Res
end
local UILibrary = SafeLoad("UILibrary")
local ESP = SafeLoad("ESP")
if not UILibrary or not ESP then return end

local ModuleManifest = {
    ObjectHandler = { Api = 1 },
    MinecartAutoDrive = { Api = 1 },
    AutoDamseek = { Api = 1 },
}
local Modules = {}
for Name, Info in pairs(ModuleManifest) do
    local Mod = SafeLoad(Name)
    if type(Mod) ~= "table" or type(Mod.Init) ~= "function" then
        warn("[hyperos_2.0] Module sai định dạng: " .. Name)
        return
    end
    if Mod.ApiVersion ~= Info.Api then
        warn("[hyperos_2.0] Module sai ApiVersion: " .. Name)
        return
    end
    Modules[Name] = Mod
end
local CloneRef = cloneref or function(O) return O end
local Players = CloneRef(game:GetService("Players"))
local Workspace = CloneRef(workspace)
local RunService = CloneRef(game:GetService("RunService"))
local TweenService = CloneRef(game:GetService("TweenService"))
local UserInputService = CloneRef(game:GetService("UserInputService"))
local ContextActionService = CloneRef(game:GetService("ContextActionService"))
local ProximityPromptService = CloneRef(game:GetService("ProximityPromptService"))
local Lighting = CloneRef(game:GetService("Lighting"))
local LocalPlayer = Players.LocalPlayer

local Character, Humanoid, RootPart
local Collision, CollisionClone, CollisionPart, CollisionPartClone
local CurrentCamera = Workspace.CurrentCamera
local Camera = Workspace.CurrentCamera
local OldJump = nil
local CanJumpConn = nil
local Main_Game = nil
local State

local RemotesFolder = game:GetService("ReplicatedStorage"):WaitForChild("RemotesFolder", 30)
local CurrentRooms  = Workspace:WaitForChild("CurrentRooms", 30)
local GameData      = game:GetService("ReplicatedStorage"):WaitForChild("GameData")
local Floor         = GameData:WaitForChild("Floor").Value
local LiveModifiers = game:GetService("ReplicatedStorage"):FindFirstChild("LiveModifiers") or Instance.new("Folder")
local LatestRoom     = GameData:WaitForChild("LatestRoom")
if not RemotesFolder or not CurrentRooms then
    return
end

local FakeEvents = {
    Screech = Instance.new("RemoteEvent"), Shade = Instance.new("RemoteEvent"),
    A90 = Instance.new("RemoteEvent"), Surge = Instance.new("RemoteEvent"),
}
FakeEvents.Screech.Name = "Screech"
FakeEvents.Shade.Name   = "ShadeResult"
FakeEvents.A90.Name     = "A90"
FakeEvents.Surge.Name   = "SurgeRemote"
FakeEvents.Screech_Real = RemotesFolder and RemotesFolder:FindFirstChild("Screech")     or nil
FakeEvents.Shade_Real   = RemotesFolder and RemotesFolder:FindFirstChild("ShadeResult") or nil
FakeEvents.A90_Real     = RemotesFolder and RemotesFolder:FindFirstChild("A90")         or nil
FakeEvents.Surge_Real   = RemotesFolder and RemotesFolder:FindFirstChild("SurgeRemote") or nil

local ModuleRefs = { Screech = nil, GlitchScreech = nil, Shade = nil, A90 = nil, Dread = nil, SpiderJumpscare = nil }
local JumpscareModules = {}

local Services = setmetatable({}, { __index = function(T, n) local S = CloneRef(game:GetService(n)); rawset(T, n, S); return S end })

local Connections, Functions = {}, {}
local ObjConns = setmetatable({}, { __mode = "k" })
Connections.FloorTracker = GameData.Floor:GetPropertyChangedSignal("Value"):Connect(function() Floor = GameData.Floor.Value end)
local FakePrompts = {}

local Objects = {
    Prompts = {}, Objectives = {}, Doors = {}, HidingSpots = {},
    Entities = {}, Items = {}, Chests = {}, Currency = {}, Ladders = {}, Gold = {},
    Obstructions = {}, EventTriggers = {}, SeekObstructions = {}, SeekHighlights = {},
    EyestalkHighlights = {}, SeekNodes = {}, SeekDuckBoards = {}, SeekBridges = {}, PathLights = {}, Traps = {},
}

local ObjSet = {}
for _, K in { "Items", "Chests", "Gold", "Doors" } do ObjSet[K] = setmetatable({}, { __mode = "k" }) end
local function Reg(Name, Obj) table.insert(Objects[Name], Obj); ObjSet[Name][Obj] = true end

local GetRemote
do
    local Cache = {}
    GetRemote = function(Name)
        local R = Cache[Name]
        if R and R.Parent then return R end
        R = RemotesFolder and RemotesFolder:FindFirstChild(Name) or nil
        Cache[Name] = R
        return R
    end
end

local function _RandStr()
    local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    local t = {}
    for i = 1, 24 do local idx = math.random(1, #chars); t[i] = chars:sub(idx, idx) end
    return table.concat(t)
end

local Globals = { NearestTurnNode = nil, AutoMinecartDucked = false, LastDuck = 0, OriginalGetMoveVector = nil,
BreakerBoxInteracted      = false,
BreakerBoxNotified        = false,
BreakerBoxStartNotified   = false,
BreakerBoxFinishedNotified = false,
}

local SeekNodesFolder = Instance.new("Folder", Workspace); SeekNodesFolder.Name = _RandStr()
local RoomsNodesFolder = Instance.new("Folder", Workspace); RoomsNodesFolder.Name = _RandStr()
Globals.SeekNodesFolder = SeekNodesFolder
Globals.RoomsNodesFolder = RoomsNodesFolder

Globals.MoveFilters = {}
function Functions.UnregisterMoveFilter(Name)
    for I = #Globals.MoveFilters, 1, -1 do
        if Globals.MoveFilters[I].Name == Name then table.remove(Globals.MoveFilters, I) end
    end
end
function Functions.RegisterMoveFilter(Name, Fn, Priority)
    Functions.UnregisterMoveFilter(Name)
    table.insert(Globals.MoveFilters, { Name = Name, Fn = Fn, Priority = Priority or 100 })
    table.sort(Globals.MoveFilters, function(A, B) return A.Priority < B.Priority end)
end
Functions.RegisterMoveFilter("Freecam", function(Mode)
    local Fly = Globals.Fly
    if not (Fly and Fly.Active) then return nil end
    if Mode == "move" and Functions.GetMinecart() then return nil end
    return Vector3.zero
end, 20)

local function GetHiddenUI()
    if gethui then return gethui() end
    local Folder = Instance.new("Folder")
    Folder.Name = ("%032x"):format(math.random(0, 2^31 - 1))
    local Ok = pcall(function() Folder.Parent = CloneRef(game:GetService("CoreGui")) end)
    if not Ok or not Folder.Parent then Folder.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    return Folder
end
local HiddenUI = GetHiddenUI()

Globals.PromptContainer = Instance.new("Folder")
Globals.PromptContainer.Name = "PromptContainer"
Globals.PromptContainer.Parent = HiddenUI

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.ResetOnSpawn = false; ScreenGui.IgnoreGuiInset = true
ScreenGui.Name = "ESP_" .. tostring(math.random(1, 999999))
ScreenGui.Parent = HiddenUI

local HighlightsFolder = Instance.new("Folder", ScreenGui)
local BillboardsFolder = Instance.new("Folder", ScreenGui)

local TracersFrame = Instance.new("Frame", ScreenGui)
TracersFrame.Size = UDim2.fromScale(1, 1); TracersFrame.BackgroundTransparency = 1; TracersFrame.Visible = false

local ArrowsFrame = Instance.new("Frame", ScreenGui)
ArrowsFrame.Size = UDim2.fromScale(1, 1); ArrowsFrame.BackgroundTransparency = 1; ArrowsFrame.Visible = false

local EntityAlertLabel = Instance.new("TextLabel")
EntityAlertLabel.Name = "EntityAlertLabel"
EntityAlertLabel.Size = UDim2.fromScale(1, 0.08); EntityAlertLabel.Position = UDim2.fromScale(0, 0.12)
EntityAlertLabel.BackgroundTransparency = 1; EntityAlertLabel.Text = ""
EntityAlertLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
EntityAlertLabel.TextStrokeTransparency = 0; EntityAlertLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
EntityAlertLabel.TextTransparency = 1; EntityAlertLabel.Font = Enum.Font.RobotoCondensed
EntityAlertLabel.TextSize = 32; EntityAlertLabel.RichText = true; EntityAlertLabel.ZIndex = 999
EntityAlertLabel.Parent = ScreenGui

local ArrowTemplate = Instance.new("ImageLabel")
ArrowTemplate.Image = "rbxassetid://16368985219"; ArrowTemplate.Size = UDim2.fromOffset(50, 50)
ArrowTemplate.AnchorPoint = Vector2.new(0.5, 0.5); ArrowTemplate.BackgroundTransparency = 1; ArrowTemplate.ImageTransparency = 1

local function MakeTween(I, P) return TweenService:Create(I, TweenInfo.new(ESP.FadeTime, Enum.EasingStyle.Quad), P) end
local function PlayTween(I, P) MakeTween(I, P):Play() end

local ESPBlacklist = {}
local AlertTween, AlertIDCounter = nil, 0
local NotifyEnabled = true
local LastCrouchFire = 0
local OldFog = Lighting.FogEnd
local FogInstances = {}
local LastClean = tick()
local ObjectQueue = {}

local AllowedNames = {
    Lava=true, KeyObtain=true, Key=true, FuseObtain=true, MinesGenerator=true, JeffTheKiller=true,
    Snare=true, ChestBox=true, ChestBoxLocked=true, Ladder=true, Door=true,
    Wardrobe=true, Locker_Large=true, Bed=true, RetroWardrobe=true, Backdoor_Wardrobe=true,
    Rooms_Locker=true, Toolbox=true, Toolbox_Locked=true, Locker_Small_Locked=true,
    GiggleCeiling=true, GloomPile=true, DoorFake=true, FakeDoor=true, SideroomSpace=true,
    ScaryWall=true, BananaPeel=true, Seek_Arm=true, ChandelierObstruction=true, SeekFloodline=true, TriggerEventCollision=true,
    LeverForGate=true, LiveHintBook=true, LotusPetalPickup=true,
    PathLights=true, SeekMovingNewClone=true, RunnerNodes=true, DuckBoard=true, Bridge=true,
    Padlock=true, GoldPile=true,
    ElevatorBreaker = true,
    WaterPump = true,
        ElevatorCar     = true,
    MinesAnchor     = true,
}

function ESP:GenerateRandomString() return _RandStr() end

function Functions.GetCurrentSpeed()
    local Speed = 15
    if Character then
        Speed += Character:GetAttribute("SpeedBoost") or 0
        Speed += Character:GetAttribute("SpeedBoostBehind") or 0
        Speed += Character:GetAttribute("SpeedBoostExtra") or 0
    end
    Speed += (LiveModifiers:FindFirstChild("PlayerFast") and 3 or 0)
    Speed += (LiveModifiers:FindFirstChild("PlayerFaster") and 6 or 0)
    Speed += (LiveModifiers:FindFirstChild("PlayerFastest") and 20 or 0)
    return Speed
end
function Functions.IsCrouching()
    if not CollisionPart then return false end
    if Floor == "Fools" or Floor == "OldHotel" then return Character and Character:GetAttribute("Crouching") end
    return CollisionPart.CollisionGroup == "PlayerCrouching"
end

function Functions.IsCrouchForced() return false end

function Functions.HasItem(Name, OnlyChar)
    if not OnlyChar and LocalPlayer.Backpack:FindFirstChild(Name) then return LocalPlayer.Backpack:FindFirstChild(Name) end
    if Character then return Character:FindFirstChild(Name) end
end
function Functions.GetDoorNumber(Object)
    local P = Object.Parent
    local N = tonumber(P and P.Name) or tonumber(P and P.Parent and P.Parent.Name)
    if not N then return "?" end
    N = N + 1
    if Floor == "Mines" then N = N + 100 end
    if Floor == "Backdoor" then N = N - 50 end
    return tostring(N)
end

local I18N
do
    local Ok, Mod = pcall(function()
        return Embedded.I18N()
    end)
    if Ok and type(Mod) == "table" then
        I18N = Mod
    else
        I18N = { Lang = "vi", File = "CourierCatHub/Lang.dat", Dict = {}, RDict = {}, Frags = {}, RFrags = {} }
        function I18N.Convert(Text) return Text end
        function I18N.Tr(Text) return Text end
        function I18N.Save() end
        function I18N.Load() end
    end
end

function Functions.Notify(Title, Body, Kind)
    if Globals.MuteNotify then return end
    pcall(function()
        UILibrary:Notify({
            Type = Kind or "info",
            Title = tostring(Title),
            Content = tostring(Body),
            Duration = 5,
        })
    end)
end

function Functions.GetMainGame()
    if Main_Game then return Main_Game end
    local Gui = LocalPlayer.PlayerGui:FindFirstChild("MainUI"); if not Gui then return nil end
    local Initiator = Gui:FindFirstChild("Initiator"); if not Initiator then return nil end
    local MGObj = Initiator:FindFirstChild("Main_Game"); if not MGObj then return nil end
    if MGObj:IsA("ModuleScript") and type(require) == "function" then
        local ok, Mod = pcall(require, MGObj)
        if ok and type(Mod) == "table" then
            Main_Game = Mod
            return Main_Game
        end
    end
    Main_Game = MGObj
    return Main_Game
end

function Functions.GetModules()
    local Gui = LocalPlayer.PlayerGui:FindFirstChild("MainUI"); if not Gui then return nil end
    local Initiator = Gui:FindFirstChild("Initiator"); if not Initiator then return nil end
    local MG = Initiator:FindFirstChild("Main_Game"); if not MG then return nil end
    local Listener = MG:FindFirstChild("RemoteListener"); if not Listener then return nil end
    return Listener:FindFirstChild("Modules")
end

function Functions.GetCutscenes()
    local Gui = LocalPlayer.PlayerGui:FindFirstChild("MainUI"); if not Gui then return nil end
    local Initiator = Gui:FindFirstChild("Initiator"); if not Initiator then return nil end
    local MG = Initiator:FindFirstChild("Main_Game"); if not MG then return nil end
    local Listener = MG:FindFirstChild("RemoteListener"); if not Listener then return nil end
    return Listener:FindFirstChild("Cutscenes") or Listener:FindFirstChild("Cutscenes_Disabled")
end

function Functions.ResolveModules()
    local UIModules = Functions.GetModules()
    local RStorage = game:GetService("ReplicatedStorage")
    local ClientModules = RStorage:FindFirstChild("ModulesClient") or RStorage:FindFirstChild("ClientModules")
    local EntityModules = ClientModules and ClientModules:FindFirstChild("EntityModules")
    local function tryFind(...)
        for i = 1, select("#", ...) do
            local name = select(i, ...)
            if UIModules then local f = UIModules:FindFirstChild(name); if f then return f end end
            if EntityModules then local f = EntityModules:FindFirstChild(name); if f then return f end end
        end
    end
    ModuleRefs.Screech         = tryFind("Screech", "Screech_Disabled")
    ModuleRefs.Shade           = tryFind("Shade", "Shade_Disabled")
    ModuleRefs.A90             = tryFind("A90", "A90_Disabled")
    ModuleRefs.Dread           = tryFind("Dread", "Dread_Disabled")
    ModuleRefs.GlitchScreech   = tryFind("GlitchScreech", "GlitchScreech_Disabled")
    ModuleRefs.SpiderJumpscare = tryFind("SpiderJumpscare", "SpiderJumpscare_Disabled")
end

function Functions.GetMinecart()
    local Cam = Workspace.CurrentCamera
    return Cam ~= nil and Cam:FindFirstChild("MinecartRig") ~= nil
end

function Functions.CheckCompatability(Features)
    for _, F in ipairs(Features) do
        if F == "require" and type(require) ~= "function" then return false end
        if F == "getconnections" and type(getconnections) ~= "function" then return false end
        if F == "hookmetamethod" and type(hookmetamethod) ~= "function" then return false end
    end
    return true
end

local DoorReachTargets     = {}
local DoorReachState       = {
    Last    = setmetatable({}, { __mode = "k" }),
    Done    = setmetatable({}, { __mode = "k" }),
    Watched = setmetatable({}, { __mode = "k" }),
}
local DoorReachEnabled     = false
local DoorReachDistance    = 75
local DoorReachCooldown    = 1.5

local function IsDoorObject(obj)
    if not obj or obj.Name ~= "Door" then return false end
    if not obj.Parent then return false end
    return tonumber(obj.Parent.Name) ~= nil
end

function Functions.SetupDoorReach(DoorObject)
    if not DoorObject or DoorReachState.Watched[DoorObject] then return end
    if not IsDoorObject(DoorObject) then return end
    DoorReachState.Watched[DoorObject] = true
    DoorReachState.Last[DoorObject] = tick()
    table.insert(DoorReachTargets, DoorObject)
    task.spawn(function()
        local DoorPart = DoorObject:WaitForChild("Door", 30)
        local OpenSound = DoorPart and DoorPart:WaitForChild("Open", 30)
        if OpenSound then
            OpenSound.Played:Once(function() DoorReachState.Done[DoorObject] = true end)
        end
    end)
end

function Functions.ScanAllDoors()
    for _, obj in ipairs(CurrentRooms:GetDescendants()) do
        if IsDoorObject(obj) then Functions.SetupDoorReach(obj) end
    end
end

Connections.DoorReachLoop = RunService.Heartbeat:Connect(function()
    if #DoorReachTargets == 0 then return end
    if not (DoorReachEnabled or Functions.GetMinecart()) then return end
    local Now = tick()
    local Last, Done = DoorReachState.Last, DoorReachState.Done
    for _, Door in DoorReachTargets do
        if Done[Door] or not Door.Parent or Now - Last[Door] <= DoorReachCooldown then continue end
        local DoorPart = Door:FindFirstChild("Door")
        local ClientOpen = Door:FindFirstChild("ClientOpen")
        if DoorPart and ClientOpen and LocalPlayer:DistanceFromCharacter(DoorPart.Position) < DoorReachDistance then
            ClientOpen:FireServer()
            Last[Door] = Now
            Globals.LastDoorFire = Now
        end
    end
end)

local Entities = {
["RushMoving"] = { Alias = "Rush" }, ["AmbushMoving"] = { Alias = "Ambush" },
["BackdoorRush"] = { Alias = "Blitz" },
["A60"] = { Alias = "A-60" },
["A120"] = { Alias = "A-120" },
["Groundskeeper"] = { Alias = "Groundskeeper" },
["Snare"] = { Alias = "Snare" },["Grumbo"] = {Alias = "Grumbo"},
["FigureRig"] = {Alias = "Con Mù"},
["GiggleCeiling"] = {Alias = "Giggle"},
}

local ItemNames = {
    ["Lighter"] = "Bật lửa", ["Flashlight"] = "Đèn pin", ["Lockpick"] = "Cậy cửa",
    ["Vitamins"] = "Thuốc", ["Bandage"] = "Băng gạc", ["StarVial"] = "Starlight Vial",
    ["Shakelight"] = "Gummy Flashlight", ["Battery"] = "Pin", ["Candle"] = "Nến",
    ["Crucifix"] = "Thánh giá", ["Glowsticks"] = "Que phát sáng", ["SkeletonKey"] = "Chìa khoá xương",
    ["Bread"] = "Bánh mì", ["Cheese"] = "Phô mai", ["Scanner"] = "Máy tính bảng",
    ["Shears"] = "Kéo", ["Smoothie"] = "Sinh tố", ["Multitool"] = "Đa dụng", ["LiveBreakerPolePickup"] = "Pin",

["FuseObtain"] = "Cầu chì",
}

local ESPTaken, ESPWatch = {}, {}

local ESPLookAhead = 3
local LookAheadNames = { FuseObtain = true, GeneratorFuse = true, Key = true, KeyObtain = true, ElectricalKeyObtain = true }

function Functions.IsChestVine(Name)
    return (string.lower(Name):gsub("[%s_]", "")) == "chestvine"
end

function Functions.WatchTaken(Orig, Obj, Opt, RoomBased)
    local Rec = ESPWatch[Obj]
    if Rec then Rec.Opt = Opt; Rec.RoomBased = RoomBased; return end
    local Prompts = {}
    for _, D in Orig:GetDescendants() do
        if D:IsA("ProximityPrompt") then table.insert(Prompts, D) end
    end
    if #Prompts == 0 then return end
    Rec = { Opt = Opt, RoomBased = RoomBased, Hidden = false, Pending = false }
    ESPWatch[Obj] = Rec
    local Conns = {}
    local function Cleanup()
        for _, C in Conns do C:Disconnect() end
        table.clear(Conns)
    end
    local function Check()
        Rec.Pending = false
        if ESPTaken[Obj] or not Obj.Parent then return end
        local Existing, Alive = false, false
        for _, P in Prompts do
            if P.Parent and P:IsDescendantOf(Orig) then
                Existing = true
                if P.Enabled then Alive = true; break end
            end
        end
        if not Existing then
            ESPTaken[Obj] = true; Rec.Hidden = true
            Functions.RemoveESP(Obj)
            Cleanup()
        elseif not Alive then
            if not Rec.Hidden then Rec.Hidden = true; Functions.RemoveESP(Obj) end
        elseif Rec.Hidden then
            Rec.Hidden = false
            Functions.AddESP(Rec.Opt, Rec.RoomBased)
        end
    end
    local function Schedule()
        if Rec.Pending then return end
        Rec.Pending = true
        task.delay(0.3, Check)
    end
    for _, P in Prompts do
        table.insert(Conns, P.Destroying:Connect(Schedule))
        table.insert(Conns, P.AncestryChanged:Connect(Schedule))
        table.insert(Conns, P:GetPropertyChangedSignal("Enabled"):Connect(Schedule))
    end
    Obj.Destroying:Once(function()
        Cleanup()
        ESPWatch[Obj] = nil; ESPTaken[Obj] = nil
    end)
end

local RoomESP = {}
local RoomESPHooked = setmetatable({}, { __mode = "k" })

local function RoomVisible(Obj, Ahead, CR)
    local OR = tonumber(Obj:GetAttribute("ParentRoom"))
    if OR == nil then return false end
    return OR == CR or (OR == CR + 1 and ObjSet.Doors[Obj] == true) or (Ahead > 0 and OR >= CR and OR <= CR + Ahead)
end

Connections.RoomESPHandler = LocalPlayer:GetAttributeChangedSignal("CurrentRoom"):Connect(function()
    local CR = tonumber(LocalPlayer:GetAttribute("CurrentRoom")) or 0
    for Obj, Rec in RoomESP do
        if not Obj.Parent then
            RoomESP[Obj] = nil
            ESP:RemoveESP(Obj)
        else
            local Opt = Rec.Opt
            if ESP.ColorTable[Obj] then Opt.Color = ESP.ColorTable[Obj] end
            if RoomVisible(Obj, Rec.Ahead, CR) then ESP:AddESP(Opt) else ESP:RemoveESP(Obj) end
        end
    end
end)

function Functions.AddESP(Opt, RoomBased)
    local Obj = Opt.Object; if not Obj then return end
    local Orig = Obj
    if type(Opt.Text) == "string" then Opt.Text = I18N.Tr(Opt.Text) end
    if ESPBlacklist[Obj] then return end
    if not Obj:IsA("BasePart") and not Obj:IsA("Model") then
        local Found = nil
        for _, Desc in Obj:GetDescendants() do
            if Desc:IsA("BasePart") or Desc:IsA("Model") then Found = Desc; break end
        end
        if Found then Opt.Object = Found; Obj = Found else return end
    end
    if ESPTaken[Obj] then return end
    local Rec = ESPWatch[Obj]
    if Rec and Rec.Hidden then Rec.Opt = Opt; Rec.RoomBased = RoomBased; return end
    if not Rec and (ObjSet.Items[Orig] or ObjSet.Chests[Orig] or ObjSet.Gold[Orig]) then
        Functions.WatchTaken(Orig, Obj, Opt, RoomBased)
    end
    if RoomBased then
        local CR = tonumber(LocalPlayer:GetAttribute("CurrentRoom")) or 0
        local Ahead = LookAheadNames[Orig.Name] and ESPLookAhead or 0
        local Existing = RoomESP[Obj]
        if Existing then
            Existing.Opt = Opt; Existing.Ahead = Ahead
        else
            RoomESP[Obj] = { Opt = Opt, Ahead = Ahead }
        end
        if not RoomESPHooked[Obj] then
            RoomESPHooked[Obj] = true
            Obj.Destroying:Once(function() RoomESP[Obj] = nil; ESP:RemoveESP(Obj) end)
        end
        if RoomVisible(Obj, Ahead, CR) then ESP:AddESP(Opt) end
    else
        ESP:AddESP(Opt)
    end
end

function Functions.RemoveESP(Obj)
    if not Obj then return end
    if not Obj:IsA("BasePart") and not Obj:IsA("Model") then
        local Found = nil
        for _, Desc in Obj:GetDescendants() do
            if Desc:IsA("BasePart") or Desc:IsA("Model") then Found = Desc; break end
        end
        if Found then Obj = Found end
    end
    RoomESP[Obj] = nil
    ESP:RemoveESP(Obj)
end

function Functions.BlacklistESP(Obj) ESPBlacklist[Obj] = true end

function Functions.GetEntityText(Obj)
    if not (State and State.EntityNameESP) then return "" end
    local Data = Entities[Obj.Name]
    return Data and I18N.Tr(Data.Alias) or Obj.Name
end

function Functions.GetLibraryCode()
    if not Character then return Floor == "Fools" and "__________" or "_____" end
    local Paper = Character:FindFirstChild("LibraryHintPaper")
        or Character:FindFirstChild("LibraryHintPaperHard")
        or LocalPlayer.Backpack:FindFirstChild("LibraryHintPaper")
        or LocalPlayer.Backpack:FindFirstChild("LibraryHintPaperHard")

    if Paper and Paper:FindFirstChild("UI") then
        local Code = {}
        local CodeLength = Floor == "Fools" and 10 or 5
        for I = 1, CodeLength do Code[I] = "_" end

        local PermUI = LocalPlayer.PlayerGui:FindFirstChild("PermUI")
        local Hints  = PermUI and PermUI:FindFirstChild("Hints")
        if not Hints then return table.concat(Code) end

        for _, Hint in ipairs(Hints:GetChildren()) do
            for _, UIChild in ipairs(Paper.UI:GetChildren()) do
                if Hint:IsA("ImageLabel") and UIChild:IsA("ImageLabel")
                    and Hint.ImageRectOffset == UIChild.ImageRectOffset
                    and Code[tonumber(UIChild.Name)] then
                    Code[tonumber(UIChild.Name)] = Hint.TextLabel.Text
                end
            end
        end
        return table.concat(Code)
    end
    return Floor == "Fools" and "__________" or "_____"
end

local HubFolder    = "CourierCatHub"
local SettingsFile = HubFolder .. "/Settings.json"
local LegacyFile   = "CongSkibidiHub_DoorsTest_Settings.json"
local SettingsHttp = game:GetService("HttpService")
local SettingsData = { Enabled = false, Values = {} }
local PendingApply = {}

local function SettingsFSReady()
    return typeof(isfile) == "function" and typeof(readfile) == "function" and typeof(writefile) == "function"
end

if SettingsFSReady() then
    local FolderOk = false
    pcall(function()
        if typeof(makefolder) == "function" and typeof(isfolder) == "function" then
            if not isfolder(HubFolder) then makefolder(HubFolder) end
            FolderOk = isfolder(HubFolder)
        end
    end)
    if not FolderOk then
        SettingsFile = "CourierCatHub_Settings.json"
        I18N.File    = "CourierCatHub_Lang.dat"
    end
end
I18N.Load()

local function SaveSettingsNow()
    if not SettingsFSReady() then return end
    pcall(function()
        writefile(SettingsFile, SettingsHttp:JSONEncode({
            Enabled = SettingsData.Enabled,
            Values  = SettingsData.Enabled and SettingsData.Values or {},
        }))
    end)
end

local SavePending = false
local function SaveSettings()
    if SavePending then return end
    SavePending = true
    task.delay(0.5, function() SavePending = false; SaveSettingsNow() end)
end

if SettingsFSReady() then
    pcall(function()
        local Raw, Migrate
        if isfile(SettingsFile) then
            Raw = readfile(SettingsFile)
        elseif isfile(LegacyFile) then
            Raw, Migrate = readfile(LegacyFile), true
        end
        if Raw then
            local D = SettingsHttp:JSONDecode(Raw)
            if type(D) == "table" then
                SettingsData.Enabled = D.Enabled == true
                SettingsData.Values = type(D.Values) == "table" and D.Values or {}
            end
        end
        if Migrate then
            SaveSettingsNow()
            if typeof(delfile) == "function" then pcall(delfile, LegacyFile) end
        end
    end)
end

SettingsData.Values["Utility/Xuyên tường"] = nil
SettingsData.Values["Utility/WidgetState_WallPass"] = nil
SettingsData.Values["Utility/WidgetState_Fly"] = nil
local SectionKeys = { ["Figure"] = "Figure" }
local WrapTab
WrapTab = function(Tab, TabName)
    local function Wrap(Method, DefaultIndex, CbIndex)
        local Orig = Tab[Method]
        if type(Orig) ~= "function" then return end
        Tab[Method] = function(self, ...)
            local Args = table.pack(...)
            local Key = TabName .. "/" .. tostring(Args[1])
            Args[1] = I18N.Tr(Args[1])
            local Default, Cb = Args[DefaultIndex], Args[CbIndex]
            local Saved = nil
            if SettingsData.Enabled then Saved = SettingsData.Values[Key] end
            if Saved ~= nil and type(Saved) == type(Default) then
                Args[DefaultIndex] = Saved
            else
                Saved = nil
            end
            SettingsData.Values[Key] = Args[DefaultIndex]
            if type(Cb) == "function" then
                Args[CbIndex] = function(V, ...)
                    SettingsData.Values[Key] = V
                    if SettingsData.Enabled then SaveSettings() end
                    return Cb(V, ...)
                end
                if Saved ~= nil and Saved ~= Default then
                    table.insert(PendingApply, function() Cb(Saved) end)
                end
            end
            return Orig(self, table.unpack(Args, 1, Args.n))
        end
    end
    local function WrapText(Method, Fn)
        local Orig = Tab[Method]
        if type(Orig) ~= "function" then return end
        Tab[Method] = function(self, ...)
            local Args = table.pack(...)
            Fn(Args)
            return Orig(self, table.unpack(Args, 1, Args.n))
        end
    end
    WrapText("AddButton", function(A) A[1] = I18N.Tr(A[1]); A[2] = I18N.Tr(A[2]) end)
    WrapText("AddDropdown", function(A)
        A[1] = I18N.Tr(A[1])
        if type(A[2]) == "table" then
            local Map, Opts = {}, {}
            for I, O in ipairs(A[2]) do
                local Shown = I18N.Tr(O)
                Opts[I] = Shown
                Map[Shown] = O
                Map[O] = O
                Map[I18N.Dict[O] or O] = O
            end
            A[2] = Opts
            local Cb = A[3]
            if type(Cb) == "function" then
                A[3] = function(V, ...) return Cb(Map[V] or V, ...) end
            end
        end
    end)
    Wrap("AddSwitch", 2, 3)
    Wrap("AddSlider", 4, 5)
    Wrap("AddTextBox", 2, 3)

    local OrigMulti = Tab.AddMultiDropdown
    if type(OrigMulti) == "function" then
        Tab.AddMultiDropdown = function(self, ...)
            local Args = table.pack(...)
            local Key = TabName .. "/" .. tostring(Args[1])
            Args[1] = I18N.Tr(Args[1])

            local Map, Rev, Opts = {}, {}, {}
            local function AddOpt(O)
                if Map[O] then return end
                local Shown = I18N.Tr(O)
                Opts[#Opts + 1] = Shown
                Map[Shown] = O
                Map[O] = O
                Rev[O] = Shown
            end
            if type(Args[2]) == "table" then
                for _, O in ipairs(Args[2]) do AddOpt(O) end
            end

            local function ToRaw(List)
                local Out = {}
                for _, V in ipairs(List or {}) do Out[#Out + 1] = Map[V] or V end
                return Out
            end
            local function ToShown(List)
                local Out = {}
                for _, V in ipairs(List or {}) do Out[#Out + 1] = Rev[V] or V end
                return Out
            end

            local Cb = Args[3]
            local Saved = nil
            if SettingsData.Enabled then Saved = SettingsData.Values[Key] end
            if type(Saved) ~= "table" then Saved = nil end
            local Initial = Saved or (type(Args[5]) == "table" and Args[5]) or {}

            for _, N in ipairs(Initial) do
                if type(N) == "string" then AddOpt(N) end
            end
            SettingsData.Values[Key] = ToRaw(ToShown(Initial))

            Args[2] = Opts
            Args[5] = ToShown(Initial)
            Args.n = math.max(Args.n, 5)
            Args[3] = function(List, Changed, State)
                local Raw = ToRaw(List)
                SettingsData.Values[Key] = Raw
                if SettingsData.Enabled then SaveSettings() end
                if type(Cb) == "function" then
                    return Cb(Raw, Changed ~= nil and (Map[Changed] or Changed) or nil, State)
                end
            end
            if Saved and type(Cb) == "function" then
                local SavedRaw = ToRaw(ToShown(Saved))
                table.insert(PendingApply, function() Cb(SavedRaw) end)
            end

            local Obj = OrigMulti(self, table.unpack(Args, 1, Args.n))
            if type(Obj) == "table" then

                function Obj.AddOption(_, Raw)
                    if type(Raw) ~= "string" or Map[Raw] then return end
                    AddOpt(Raw)
                    pcall(function() Obj:Refresh(table.clone(Opts), true) end)
                end
            end
            return Obj
        end
    end

    local OrigSection = Tab.AddSection
    if type(OrigSection) == "function" then
        Tab.AddSection = function(self, ...)
            local SecArgs = table.pack(...)
            SecArgs[1] = I18N.Tr(SecArgs[1])
            local Sec = OrigSection(self, table.unpack(SecArgs, 1, SecArgs.n))
            if type(Sec) == "table" then pcall(WrapTab, Sec, SectionKeys[tostring((...))] or TabName) end
            return Sec
        end
        Tab.AddSubTab = Tab.AddSection
    end
end

local HubGuis = {}
local function ListGuis()
    local Set = {}
    local Roots = {}
    pcall(function() if typeof(gethui) == "function" then table.insert(Roots, gethui()) end end)
    pcall(function() table.insert(Roots, game:GetService("CoreGui")) end)
    pcall(function() table.insert(Roots, LocalPlayer:FindFirstChildOfClass("PlayerGui")) end)
    for _, Root in ipairs(Roots) do
        pcall(function()
            for _, G in ipairs(Root:GetDescendants()) do
                if G:IsA("ScreenGui") then Set[G] = true end
            end
        end)
    end
    return Set
end
local GuisBefore = ListGuis()

local Window = UILibrary:CreateWindow({ HubName = "hyperos_2.0 Hub", AuthorName = tostring(AuthorName), Theme = "Doors - The Hotel" })
local Tabs = {
General = Window:CreateTab("Player"),
Exploits = Window:CreateTab("Anti entities"),
Visuals = Window:CreateTab("Visual"),
Camera = Window:CreateTab("Camera"),
Floors = Window:CreateTab("Seek & Figure"),
Utility = Window:CreateTab(I18N.Tr("Tiện ích")),
Misc = Window:CreateTab(I18N.Tr("Linh tinh")),
}
for TabName, Tab in pairs(Tabs) do pcall(WrapTab, Tab, TabName) end

for G in pairs(ListGuis()) do
    if not GuisBefore[G] and G ~= ScreenGui then table.insert(HubGuis, G) end
end
pcall(function()
    if type(Window) == "table" then
        for _, V in pairs(Window) do
            if typeof(V) == "Instance" then
                local G = V:IsA("ScreenGui") and V or V:FindFirstAncestorOfClass("ScreenGui")
                if G and G ~= ScreenGui and not table.find(HubGuis, G) then table.insert(HubGuis, G) end
            end
        end
    elseif typeof(Window) == "Instance" then
        local G = Window:IsA("ScreenGui") and Window or Window:FindFirstAncestorOfClass("ScreenGui")
        if G and G ~= ScreenGui and not table.find(HubGuis, G) then table.insert(HubGuis, G) end
    end
end)

State = {

SpeedBoost = false,
SpeedValue = 16,
InfiniteJumps = false, EnableCharacterJump = false,
JumpPower = 50, JumpPowerCustom = false,
InfiniteItems = false,
InfiniteItemsList = { Lockpick = false, SkeletonKey = false, Shears = false, Multitool = false },
InstantItems = {},
InstantPrompts = false,
AutoInteract = false,
DoorReach = false,
DoorReachDistance = 75, DoorReachCooldown = 1.5,
InteractCooldown = 0.10,
PromptReach = 1,

    AutoInteractIgnore = { ["Locks"]=false, ["Glitch Fragments"]=false, ["Dropped Items"]=true, ["Jeff Items"]=false, ["Minecarts"]=false, ["Currency"]=false },

BypassGiggle=false,
BypassDupe=false,
BypassEyes=false,
BypassLookman=false,
EntityNameESP=false, BypassGloombatEggs=false, BypassKillbricks=false, BypassSnare=false,
BypassJeff=false,
BypassVacuum=false, BypassBanana=false, BypassSeekingWall=false,
RemoveScreech=false,
RemoveHalt=false,
RemoveA90=false,
RemoveDread=false,
RemoveSurge=false, RemoveFootstepSounds=false, DisableEntityJumpscares=false,
NoScreechDamage=false, NoHaltDamage=false,
NoA90Damage=false, NoSurgeDamage=false,

    WallPass=false, WallPassSpeed=2.25,
    Fly=false, FlySpeed=30,

AutoUnlockPadlock = false, AutoUnlockDistance = 10,
AutoHeartbeatMinigame = false,
AutoBreakerBox = false,

Ambient=false,
AmbientColor = Color3.fromRGB(53, 55, 62), NightVisionLevel = 35,
FieldOfView=70,
ThirdPerson=false, ThirdPersonX=1.5, ThirdPersonY=1, ThirdPersonZ=5, ThirdPersonWallCheck=false,
FOVEnabled=false, RemoveCutscenes=false, RemoveFog=false, RemoveCameraShake=false, RemoveCameraBobbing=false,
Freecam=false, FreecamSpeed=50, FreecamSens=1,

ObjectiveESP=false,
ObjectiveColor = Color3.fromRGB(0, 255, 0),
DoorESP=false,
DoorColor = Color3.fromRGB(0, 255, 0),
HidingESP=false,
HidingColor = Color3.fromRGB(255, 170, 0),
PlayerESP=false,
PlayerColor = Color3.fromRGB(255, 255, 255),
ChestESP=false,
ChestColor = Color3.fromRGB(255, 255, 0),
ItemESP=false,
ItemColor = Color3.fromRGB(170, 0, 255),
LotusColor = Color3.fromRGB(190, 70, 255),
LadderESP=false,
LadderColor = Color3.fromRGB(255, 255, 255),
GoldESP=false,
GoldColor = Color3.fromRGB(255, 215, 0),
EntityESP=false,
EntityColor = Color3.fromRGB(255, 0, 0),
LeverESP=false,
HintBookESP=false,

ESPRainbow=false, ESPShowDistance=false, ESPTracers=false,
ESPArrows=false,
ESPFillTrans=0.75,
ESPOutlineTrans=0,
ESPTextSize=20,

AutoSteerMinecart=false, ShowSeekPath=false, RemoveSeekTrigger=false,
AutoRevive=false,
ShowSeekPathColor = Color3.fromRGB(0, 255, 0),
ShowEyestalkPath=false, ShowEyestalkPathColor = Color3.fromRGB(0, 120, 255),
BypassSeekObstructions=false, MinecartTurnDistance=30, MinecartDuckDistance=15,
}

local function MakeSection(Tab, Title, Open)
    if type(Tab.AddSection) == "function" then return Tab:AddSection(Title, Open) end
    return Tab
end
local SecPlayer   = MakeSection(Tabs.General, "Người chơi", true)
local SecInteract = MakeSection(Tabs.General, "Tương tác", true)

SecPlayer:AddSwitch("Bật tốc độ", false, function(S)
    State.SpeedBoost = S
    if Humanoid then Humanoid.WalkSpeed = S and State.SpeedValue or Functions.GetCurrentSpeed() end
end)

SecPlayer:AddSlider("Tốc độ", 1, 60, 16, function(v)
    State.SpeedValue = v
    if State.SpeedBoost and Humanoid then Humanoid.WalkSpeed = State.SpeedValue end
end)

SecPlayer:AddSwitch("Hiện nút nhảy", false, function(S)
    State.EnableCharacterJump = S
    if Character then Character:SetAttribute("CanJump", S and true or OldJump) end
    if Functions.RefreshJumpWidget then Functions.RefreshJumpWidget() end
end)

local Widgets = {}
local WidgetLock = { Jump = false, ThirdPerson = false, WallPass = false, ESPMute = false, Freecam = false, Fly = false }
local WidgetRestored = {}

local function RefreshWidget(Id)
    local W = Widgets[Id]
    if not W or not W.Button then return end
    local On = W.Getter()
    W.Button.Text = I18N.Tr(W.Raw or W.Title) .. ": " .. (On and I18N.Tr("BẬT") or I18N.Tr("TẮT"))
    W.Button.BackgroundColor3 = On and Color3.fromRGB(0, 160, 85) or Color3.fromRGB(170, 50, 50)
end

local function SetWidget(Id, Enabled, Title, YOffset, Getter, Toggle)
    local Old = Widgets[Id]
    if Old then
        if Connections["WidgetDrag_" .. Id] then Connections["WidgetDrag_" .. Id]:Disconnect(); Connections["WidgetDrag_" .. Id] = nil end
        if Old.Button then Old.Button:Destroy() end
        Widgets[Id] = nil
    end
    if not Enabled then return end

    local Raw = Title
    Title = I18N.Tr(Title)
    local Btn = Instance.new("TextButton")
    Btn.Name = "Widget_" .. Id
    Btn.Size = UDim2.fromOffset(150, 34)
    Btn.Position = UDim2.new(1, -170, 0.4, YOffset)
    local PosKey = "Utility/WidgetPos_" .. Id
    local SavedPos = SettingsData.Enabled and SettingsData.Values[PosKey] or nil
    if type(SavedPos) == "table" and #SavedPos == 4 then
        Btn.Position = UDim2.new(SavedPos[1], SavedPos[2], SavedPos[3], SavedPos[4])
    end
    Btn.TextColor3 = Color3.new(1, 1, 1)
    Btn.Font = Enum.Font.GothamBold; Btn.TextSize = 14
    Btn.BorderSizePixel = 0; Btn.AutoButtonColor = true; Btn.Active = true; Btn.ZIndex = 50
    Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 6)
    Btn.Parent = ScreenGui
    Widgets[Id] = { Button = Btn, Title = Title, Raw = Raw, Getter = Getter }
    RefreshWidget(Id)

    local StateKey = "Utility/WidgetState_" .. Id
    if not WidgetRestored[Id] then
        WidgetRestored[Id] = true
        local SavedState = nil
        if SettingsData.Enabled then SavedState = SettingsData.Values[StateKey] end
        if type(SavedState) == "boolean" and SavedState ~= (Getter() and true or false) then
            pcall(Toggle)
            RefreshWidget(Id)
        end
    end

    local Dragging, Moved, StartInput, StartPos = false, false, nil, nil
    Btn.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.Touch then
            Dragging, Moved = true, false
            StartInput, StartPos = Input.Position, Btn.Position
            local EndConn
            EndConn = Input.Changed:Connect(function()
                if Input.UserInputState == Enum.UserInputState.End then
                    EndConn:Disconnect()
                    Dragging = false
                    if not Moved then
                        Toggle()
                        RefreshWidget(Id)
                        SettingsData.Values[StateKey] = Getter() and true or false
                        if SettingsData.Enabled then SaveSettings() end
                    else
                        local P = Btn.Position
                        SettingsData.Values[PosKey] = { P.X.Scale, P.X.Offset, P.Y.Scale, P.Y.Offset }
                        if SettingsData.Enabled then SaveSettings() end
                    end
                end
            end)
        end
    end)
    Connections["WidgetDrag_" .. Id] = UserInputService.InputChanged:Connect(function(Input)
        if Dragging and not WidgetLock[Id] and Input.UserInputType == Enum.UserInputType.Touch then
            local D = Input.Position - StartInput
            if D.Magnitude > 6 then Moved = true end
            if Moved then
                Btn.Position = UDim2.new(StartPos.X.Scale, StartPos.X.Offset + D.X, StartPos.Y.Scale, StartPos.Y.Offset + D.Y)
            end
        end
    end)
end

function Functions.RefreshJumpWidget() RefreshWidget("Jump") end
function Functions.RefreshThirdPersonWidget() RefreshWidget("ThirdPerson") end
function Functions.RefreshWallPassWidget() RefreshWidget("WallPass") end
function Functions.RefreshFlyWidget() RefreshWidget("Fly") end

local function ConvertTrim(Text, ToEn)
    if type(Text) ~= "string" or Text == "" then return Text end
    local Lead, Core, Trail = string.match(Text, "^(%s*)(.-)(%s*)$")
    if Core == "" then return Text end
    local New = I18N.Convert(Core, ToEn)
    if New == Core then return Text end
    return Lead .. New .. Trail
end

local function TranslateInstance(D, ToEn)
    pcall(function()
        if D:IsA("TextLabel") or D:IsA("TextButton") then
            local N = ConvertTrim(D.Text, ToEn)
            if N ~= D.Text then D.Text = N end
        elseif D:IsA("TextBox") then
            local N = ConvertTrim(D.PlaceholderText, ToEn)
            if N ~= D.PlaceholderText then D.PlaceholderText = N end
        end
    end)
end

local HubHooked = {}
local function HookGui(G)
    if HubHooked[G] then return end
    HubHooked[G] = true
    G.DescendantAdded:Connect(function(D)
        if I18N.Lang == "en" then
            task.defer(function() TranslateInstance(D, true) end)
        end
    end)
end

local function FindHubGui()
    local Roots = {}
    pcall(function() if typeof(gethui) == "function" then table.insert(Roots, gethui()) end end)
    pcall(function() table.insert(Roots, game:GetService("CoreGui")) end)
    pcall(function() table.insert(Roots, LocalPlayer:FindFirstChildOfClass("PlayerGui")) end)
    for _, Root in ipairs(Roots) do
        local Found
        pcall(function()
            for _, G in ipairs(Root:GetDescendants()) do
                if G:IsA("ScreenGui") and G ~= ScreenGui then
                    for _, D in ipairs(G:GetDescendants()) do
                        if (D:IsA("TextLabel") or D:IsA("TextButton")) and string.find(string.lower(D.Text), "hyperos_2.0", 1, true) then
                            Found = G
                            return
                        end
                    end
                end
            end
        end)
        if Found then return Found end
    end
end

local function ApplyLanguage()
    local ToEn = I18N.Lang == "en"
    for Id in pairs(Widgets) do RefreshWidget(Id) end
    local Alive = {}
    for _, G in ipairs(HubGuis) do
        if G.Parent then table.insert(Alive, G) end
    end
    if #Alive == 0 then
        local G = FindHubGui()
        if G then table.insert(Alive, G); table.insert(HubGuis, G) end
    end
    if #Alive == 0 then return false end
    for _, G in ipairs(Alive) do
        HookGui(G)
        for _, D in ipairs(G:GetDescendants()) do
            TranslateInstance(D, ToEn)
        end
    end
    return true
end

for _, G in ipairs(HubGuis) do HookGui(G) end
if I18N.Lang == "en" then task.defer(ApplyLanguage) end

do
    local Cur = math.floor(Window:GetUIScale() * 100 + 0.5)
    local Opts = {}
    for _, V in ipairs({ 50, 60, 75, 90, 100 }) do
        if V == Cur then table.insert(Opts, 1, V .. "%") else table.insert(Opts, V .. "%") end
    end
    if not table.find(Opts, Cur .. "%") then table.insert(Opts, 1, Cur .. "%") end
    Tabs.Misc:AddDropdown("Kích thước UI / UI Size", Opts, function(V)
        local N = tonumber(string.match(tostring(V), "%d+"))
        if N and N ~= math.floor(Window:GetUIScale() * 100 + 0.5) then Window:SetUIScale(N / 100) end
    end)
end

Tabs.Misc:AddDropdown("Ngôn ngữ / Language", I18N.Lang == "en" and { "English", "Tiếng Việt" } or { "Tiếng Việt", "English" }, function(V)
    local New = V == "English" and "en" or "vi"
    if New == I18N.Lang then return end
    I18N.Lang = New
    I18N.Save()
    local Ok = ApplyLanguage()
    local Msg = New == "en" and "Switched to English." or "Đã chuyển sang Tiếng Việt."
    if not Ok then
        Msg = Msg .. (New == "en" and " Re-execute the script to update the menu." or " Chạy lại script để cập nhật menu.")
    end
end)

local SecUtilJump  = MakeSection(Tabs.Utility, "Nút nhảy", true)
local SecUtilThird = MakeSection(Tabs.Utility, "Góc nhìn 3", false)
local SecUtilWall  = MakeSection(Tabs.Utility, "Xuyên tường", false)

SecUtilJump:AddSwitch("Nút nhảy", false, function(S)
    SetWidget("Jump", S, "Nút nhảy", 0,
        function() return State.EnableCharacterJump end,
        function()
            State.EnableCharacterJump = not State.EnableCharacterJump
            if Character then Character:SetAttribute("CanJump", State.EnableCharacterJump and true or OldJump) end
        end)
end)

SecUtilJump:AddSwitch("Khoá nút nhảy", false, function(S)
    WidgetLock.Jump = S
end)

SecUtilThird:AddSwitch("Nút góc nhìn 3", false, function(S)
    SetWidget("ThirdPerson", S, "Góc nhìn 3", 44,
        function() return State.ThirdPerson end,
        function()
            State.ThirdPerson = not State.ThirdPerson
            if Functions.RefreshThirdPersonParts then Functions.RefreshThirdPersonParts() end
        end)
end)

SecUtilThird:AddSwitch("Khoá nút góc nhìn", false, function(S)
    WidgetLock.ThirdPerson = S
end)

SecUtilWall:AddSwitch("Xuyên tường", false, function(S)
    State.WallPass = S
    Functions.RefreshWallPassWidget()
end)

SecUtilWall:AddSlider("Tốc độ xuyên", 1, 2.5, 2.25, function(v)
    State.WallPassSpeed = v
end, 2)

SecUtilWall:AddSwitch("Nút xuyên tường", false, function(S)
    SetWidget("WallPass", S, "Xuyên tường", 88,
        function() return State.WallPass end,
        function() State.WallPass = not State.WallPass end)
end)

SecUtilWall:AddSwitch("Khoá nút xuyên tường", false, function(S)
    WidgetLock.WallPass = S
end)


do
    local SecUtilFlyChar = MakeSection(Tabs.Utility, "Bay", false)
    local FlyBody

    local function StopFly()
        if Connections.CharFly then Connections.CharFly:Disconnect(); Connections.CharFly = nil end
        if FlyBody then FlyBody:Destroy(); FlyBody = nil end
        if Humanoid then pcall(function() Humanoid.PlatformStand = false end) end
    end

    function Functions.SetCharFly(On)
        State.Fly = On and true or false
        Functions.RefreshFlyWidget()
        StopFly()
        if not On then return end
        FlyBody = Instance.new("BodyVelocity")
        FlyBody.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        FlyBody.Velocity = Vector3.zero
        Connections.CharFly = RunService.Heartbeat:Connect(function()
            if not State.Fly or State.Freecam or not Humanoid or not RootPart or not RootPart.Parent then
                if FlyBody then FlyBody.Velocity = Vector3.zero end
                return
            end
            local Cam = Workspace.CurrentCamera
            if not Cam then return end
            local Rel = Cam.CFrame:VectorToObjectSpace(Humanoid.MoveDirection)
            local Dir = Cam.CFrame.LookVector * -Rel.Z + Cam.CFrame.RightVector * Rel.X
            if Dir.Magnitude > 1 then Dir = Dir.Unit end
            FlyBody.Velocity = Dir * State.FlySpeed
            if FlyBody.Parent ~= RootPart then FlyBody.Parent = RootPart end
        end)
    end

    SecUtilFlyChar:AddSwitch("Bay", false, function(S)
        Functions.SetCharFly(S)
    end)

    SecUtilFlyChar:AddSlider("Tốc độ bay", 10, 150, 30, function(v)
        State.FlySpeed = v
    end)

    SecUtilFlyChar:AddSwitch("Nút bay", false, function(S)
        SetWidget("Fly", S, "Bay", 132,
            function() return State.Fly end,
            function() Functions.SetCharFly(not State.Fly) end)
    end)

    SecUtilFlyChar:AddSwitch("Khoá nút bay", false, function(S)
        WidgetLock.Fly = S
    end)
end

do
    SettingsData.Values["Utility/WidgetState_Freecam"] = nil
    local SecUtilFly = MakeSection(Tabs.Utility, "Freecam", false)
    SecUtilFly:AddSwitch("Nút Freecam", false, function(S)
        SetWidget("Freecam", S, "Freecam", 176,
            function() return State.Freecam end,
            function() Functions.SetFreecam(not State.Freecam) end)
        if not S and State.Freecam then Functions.SetFreecam(false) end
    end)
    SecUtilFly:AddSwitch("Khoá nút Freecam", false, function(S)
        WidgetLock.Freecam = S
    end)
end
SecPlayer:AddSwitch("Nhảy vô hạn", false, function(S) State.InfiniteJumps = S end)

do
    local Built = tick()
    SecPlayer:AddSlider("Sức nhảy", 10, 300, 50, function(v)
        if v == 50 and not State.JumpPowerCustom and tick() - Built < 2 then return end
        State.JumpPower = v
        State.JumpPowerCustom = true
        if Functions.ApplyJumpPower then Functions.ApplyJumpPower() end
    end)
end

do
    local Jump = { Last = 0, Btn = nil, BaseVelocity = 50 }
    Globals.Jump = Jump

    function Functions.CaptureJumpBase(Hum)
        if not Hum or State.JumpPowerCustom then return end
        local V = Hum.UseJumpPower and Hum.JumpPower or math.sqrt(2 * Workspace.Gravity * Hum.JumpHeight)
        if V and V > 1 then Jump.BaseVelocity = V end
    end

    function Functions.GetJumpVelocity()
        if State.JumpPowerCustom then return State.JumpPower end
        return Jump.BaseVelocity
    end

    function Functions.ApplyJumpPower()
        local Hum, Char = Humanoid, Character
        if not State.JumpPowerCustom or not Hum or not Char or not Hum.Parent then return end
        if not (Char:GetAttribute("CanJump") ~= false or State.EnableCharacterJump or State.InfiniteJumps) then return end
        local P = State.JumpPower
        if Hum.UseJumpPower then
            if Hum.JumpPower ~= P then Hum.JumpPower = P end
        else
            local H = P * P / (2 * Workspace.Gravity)
            if math.abs(Hum.JumpHeight - H) > 0.001 then Hum.JumpHeight = H end
        end
    end

    local function Perform()
        if not State.InfiniteJumps or State.Freecam then return end
        local Hum, Root, Char = Humanoid, RootPart, Character
        if not Hum or not Root or not Char or not Hum.Parent or Hum.Health <= 0 then return end
        if Hum.Sit or Root.Anchored or Functions.GetMinecart() or Char:GetAttribute("Hiding") == true then return end
        if Functions.IsCrouchForced() then return end
        local Now = tick()
        if Now - Jump.Last < 0.12 then return end
        Jump.Last = Now
        Functions.ApplyJumpPower()
        local Power = Functions.GetJumpVelocity()
        Hum:ChangeState(Enum.HumanoidStateType.Jumping)
        local V = Root.AssemblyLinearVelocity
        Root.AssemblyLinearVelocity = Vector3.new(V.X, Power, V.Z)
    end

    if Connections.InfiniteJumpRequest then Connections.InfiniteJumpRequest:Disconnect() end
    Connections.InfiniteJumpRequest = UserInputService.JumpRequest:Connect(Perform)

    local function FindJumpButton()
        local PG = LocalPlayer:FindFirstChild("PlayerGui")
        local MainUI = PG and PG:FindFirstChild("MainUI")
        local MF = MainUI and MainUI:FindFirstChild("MainFrame")
        local MB = MF and MF:FindFirstChild("MobileButtons")
        return MB and MB:FindFirstChild("JumpButton")
    end

    Connections.InfiniteJumpButton = task.spawn(function()
        while true do
            local Btn = FindJumpButton()
            if Btn ~= Jump.Btn then
                if Connections.InfiniteJumpButtonConn then
                    Connections.InfiniteJumpButtonConn:Disconnect()
                    Connections.InfiniteJumpButtonConn = nil
                end
                Jump.Btn = Btn
                if Btn and Btn:IsA("GuiButton") then
                    Connections.InfiniteJumpButtonConn = Btn.MouseButton1Down:Connect(Perform)
                end
            end
            task.wait(0.5)
        end
    end)
end

SecInteract:AddSwitch("Mở cửa từ xa", false, function(S)
    State.DoorReach  = S
    DoorReachEnabled = S
    if S then
        Functions.ScanAllDoors()
    else
    end
end)

SecInteract:AddSlider("Tầm mở cửa", 1, 75, 75, function(V)
    DoorReachDistance = V
    State.DoorReachDistance = V
end)

local InstantItemExtras = {
    { "Key", "Chìa khoá" }, { "KeyBackdoor", "Chìa khoá Backdoor" }, { "KeyElectrical", "Chìa khoá điện" },
    { "KeyIron", "Chìa khoá sắt" }, { "GeneratorFuse", "Cầu chì máy phát" }, { "LiveHintBook", "Sách thư viện" }, { "LeverForGate", "Cần gạt" },
}
local InstantItemKnown = {}
local function ItemLabel(Name, Alias) return Alias .. " [" .. Name .. "]" end
local function LabelToItem(Label) return string.match(Label, "%[(.-)%]$") or Label end
Functions.LabelToItem = LabelToItem

local InstantItemOptions = {}
local InstantItemLabels = {}

local InstantItemDefaultCodes = {
    "FuseObtain", "GeneratorFuse", "LiveHintBook", "Crucifix", "Bandage", "Battery", "LiveBreakerPolePickup", "LeverForGate",
}
do
    local Names = {}
    for Name in pairs(ItemNames) do table.insert(Names, Name) end
    table.sort(Names)
    for _, Name in ipairs(Names) do
        InstantItemKnown[Name] = true
        InstantItemLabels[Name] = ItemLabel(Name, ItemNames[Name])
        table.insert(InstantItemOptions, InstantItemLabels[Name])
    end
    for _, E in ipairs(InstantItemExtras) do
        if not InstantItemKnown[E[1]] then
            InstantItemKnown[E[1]] = true
            InstantItemLabels[E[1]] = ItemLabel(E[1], E[2])
            table.insert(InstantItemOptions, InstantItemLabels[E[1]])
        end
    end
end
local InstantItemDefaults = {}
for _, Code in ipairs(InstantItemDefaultCodes) do
    if InstantItemLabels[Code] then
        table.insert(InstantItemDefaults, InstantItemLabels[Code])
    end
end

function Functions.GetPromptItemName(Prompt)
    local P = Prompt and Prompt.Parent
    if not P then return nil end
    if Prompt.Name == "ModulePrompt" then return P.Name end
    if InstantItemKnown[P.Name] then return P.Name end
    return nil
end

function Functions.ApplyInstantItems()
    for _, Prompt in Objects.Prompts do
        if Prompt and Prompt.Parent then
            local N = Functions.GetPromptItemName(Prompt)
            if N then
                local Old = Prompt:GetAttribute("HoldDuration_Old")
                if Old == nil then
                    Old = Prompt.HoldDuration
                    Prompt:SetAttribute("HoldDuration_Old", Old)
                end
                Prompt.HoldDuration = (State.InstantPrompts or State.InstantItems[N]) and 0 or Old
            end
        end
    end
end

function Functions.RegisterInstantItem(Name)
    if InstantItemKnown[Name] then return end
    InstantItemKnown[Name] = true
    local DD = Functions.InstantItemDropdown
    if DD and DD.AddOption then DD:AddOption(Name) end
end

Tabs.General:AddSwitch("Lưu cài đặt", false, function(S)
    SettingsData.Enabled = S
    SaveSettings()
end)

SecInteract:AddSwitch("Tự tương tác", false, function(S)
    State.AutoInteract = S
    if S then  end
end)

SecInteract:AddSwitch("Tương tác nhanh", false, function(S)
    State.InstantPrompts = S
    for _, Prompt in Objects.Prompts do
        if Prompt and Prompt.Parent then
            local Old = Prompt:GetAttribute("HoldDuration_Old")
            if Old == nil then
                Old = Prompt.HoldDuration
                Prompt:SetAttribute("HoldDuration_Old", Old)
            end
            Prompt.HoldDuration = S and 0 or Old
        end
    end
    Functions.ApplyInstantItems()
end)

SecInteract:AddSlider("Tầm tương tác", 1, 2, 1, function(V)
    State.PromptReach = V
    for _, Prompt in Objects.Prompts do
        if Prompt and Prompt.Parent then
            local Old = Prompt:GetAttribute("MaxActivationDistance_Old")
            if Old then Prompt.MaxActivationDistance = Old * V end
        end
    end
end, 1)

do
    local SecInf = MakeSection(Tabs.General, "Vật phẩm vô hạn", false)
    SecInf:AddSwitch("Vật phẩm vô hạn", false, function(S)
        if S and typeof(fireproximityprompt) ~= "function" then
            State.InfiniteItems = false
            return
        end
        State.InfiniteItems = S
    end)
    local InfOptions = {
        "Cậy cửa [Lockpick]", "Chìa khoá xương [SkeletonKey]", "Kéo [Shears]", "Đa dụng [Multitool]",
    }
    local InfDD = SecInf:AddMultiDropdown("Chọn vật phẩm vô hạn", InfOptions, function(List)
        for K in pairs(State.InfiniteItemsList) do State.InfiniteItemsList[K] = false end
        for _, Label in ipairs(List) do
            State.InfiniteItemsList[Functions.LabelToItem(Label)] = true
        end
    end)
    SecInf:AddButton("Chọn tất cả vật phẩm vô hạn", "Chọn", function()
        if InfDD then InfDD:SelectAll() end
    end)
end

Tabs.General:AddButton("Chơi lại", "Bấm", function()
    if RemotesFolder and RemotesFolder:FindFirstChild("PlayAgain") then RemotesFolder.PlayAgain:FireServer() end
end)

Tabs.General:AddButton("Về sảnh", "Bấm", function()
    if RemotesFolder and RemotesFolder:FindFirstChild("Lobby") then RemotesFolder.Lobby:FireServer() end
end)

Tabs.General:AddButton("Hồi sinh", "Bấm", function()
    if RemotesFolder and RemotesFolder:FindFirstChild("Revive") then RemotesFolder.Revive:FireServer() end
end)

local SecCh1 = MakeSection(Tabs.Exploits, "Doors Chapter 1", true)
local SecCh2 = MakeSection(Tabs.Exploits, "Doors Chapter 2", false)
local SecFun = MakeSection(Tabs.Exploits, "Doors giải trí", false)

SecCh2:AddSwitch("Anti Giggle", false, function(S)
    State.BypassGiggle = S
    for _, O in Objects.Entities do
        if O.Name == "GiggleCeiling" then
            for _, D in O:GetDescendants() do
                if D.Name == "Hitbox" and D:IsA("BasePart") then
                    D.CanTouch = not S
                end
            end
            if S and not O:GetAttribute("_GiggleWatcher") then
                O:SetAttribute("_GiggleWatcher", true)
                local HC = O.DescendantAdded:Connect(function(D)
                    if State.BypassGiggle and D.Name == "Hitbox" and D:IsA("BasePart") then
                        D.CanTouch = false
                    end
                end)
                ObjConns[HC] = true
            end
        end
    end
end)

SecCh1:AddSwitch("Anti Dupe", false, function(S)
    State.BypassDupe = S
    for _, O in Objects.Traps do
        if O.Name == "DoorFake" or O.Name == "FakeDoor" then
            if O:FindFirstChild("Hidden") then O.Hidden.CanTouch = not S end
            if O:FindFirstChild("Lock") and O.Lock:FindFirstChild("UnlockPrompt") then O.Lock.UnlockPrompt.Enabled = not S end
        end
    end
end)

local function FireEyesBypass()
    if RemotesFolder and RemotesFolder:FindFirstChild("MotorReplication") then
        if Floor == "Fools" or Floor == "OldHotel" then RemotesFolder.MotorReplication:FireServer(0, 65, 0, false)
        else RemotesFolder.MotorReplication:FireServer(-650) end
    end
end

SecCh1:AddSwitch("Anti Eyes", false, function(S)
    State.BypassEyes = S
    if S then FireEyesBypass() end
end)

SecFun:AddSwitch("Anti Lookman", false, function(S)
    State.BypassLookman = S
    if S then FireEyesBypass() end
end)

SecCh2:AddSwitch("Anti Gloombat", false, function(S)
    State.BypassGloombatEggs = S
    for _, O in Objects.Traps do
        if O.Name == "GloomPile" then
            for _, P in O:GetDescendants() do
                if P:IsA("BasePart") then P.CanTouch = not S end
            end
        end
    end
end)

SecFun:AddSwitch("Anti Killbricks", false, function(S)
    State.BypassKillbricks = S
    for _, O in Objects.Obstructions do if O.Name == "Lava" then O.CanTouch = not S end end
end)

SecCh1:AddSwitch("Anti Snare", false, function(S)
    State.BypassSnare = S
    for _, O in Objects.Entities do
        if O.Name == "Snare" then for _, P in O:GetDescendants() do if P:IsA("BasePart") then P.CanTouch = not S end end end
    end
end)

SecFun:AddSwitch("Anti Vacuum", false, function(S)
    State.BypassVacuum = S
    for _, O in Objects.Traps do
        if O.Name == "SideroomSpace" then
            local Col = O:FindFirstChild("Collision")
            if Col then Col.CanCollide = S; Col.CanTouch = not S end
        end
    end
end)

SecFun:AddSwitch("Anti Banana", false, function(S)
    State.BypassBanana = S
    for _, O in Objects.Traps do
        if O.Name == "BananaPeel" then O.CanTouch = not S end
    end
end)

SecCh1:AddSwitch("Anti Jeff", false, function(S)
    State.BypassJeff = S
    for _, O in Objects.Traps do
        if O.Name == "JeffTheKiller" then
            for _, P in O:GetDescendants() do
                if P:IsA("BasePart") then P.CanCollide = not S; P.CanTouch = not S end
            end
            local Hum = O:FindFirstChild("Humanoid")
            if S and Hum then Hum.Health = 0 end
        end
    end
end)

local function SwapDamageRemotes(Keys, S)
    if not RemotesFolder then return end
    for _, Key in Keys do
        local Fake, Real = FakeEvents[Key], FakeEvents[Key .. "_Real"]
        if Real then
            if S then Fake.Parent = RemotesFolder; Real.Parent = nil
            else Real.Parent = RemotesFolder; Fake.Parent = nil end
        end
    end
end

SecCh1:AddSwitch("Anti Screech,Halt", false, function(S)
    State.NoScreechDamage = S
    State.NoHaltDamage = S
    SwapDamageRemotes({ "Screech", "Shade" }, S)
end)

SecFun:AddSwitch("Anti A-90,Surge", false, function(S)
    State.NoA90Damage = S
    State.NoSurgeDamage = S
    SwapDamageRemotes({ "A90", "Surge" }, S)
end)

SecCh1:AddSwitch("Tắt Jumpscare", false, function(S)
    State.DisableEntityJumpscares = S
    if ModuleRefs.SpiderJumpscare then ModuleRefs.SpiderJumpscare.Name = S and "SpiderJumpscare_Disabled" or "SpiderJumpscare" end
    for _, J in ipairs(JumpscareModules) do
        if J and J.Parent then
            local Orig = J:GetAttribute("OriginalName") or J.Name:gsub("_Disabled$", "")
            J.Name = S and (Orig .. "_Disabled") or Orig
        end
    end
end)

local function SetEntityModules(Pairs, On)
    pcall(Functions.ResolveModules)
    for _, Pair in ipairs(Pairs) do
        local Ref, Base = ModuleRefs[Pair[1]], Pair[2]
        if Ref and Ref.Parent then Ref.Name = On and (Base .. "_Disabled") or Base end
    end
end

SecCh1:AddSwitch("Xoá Screech", false, function(S)
    State.RemoveScreech = S
    SetEntityModules({ { "Screech", "Screech" }, { "GlitchScreech", "GlitchScreech" } }, S)
end)

SecCh1:AddSwitch("Xoá Halt", false, function(S)
    State.RemoveHalt = S
    SetEntityModules({ { "Shade", "Shade" } }, S)
end)

SecCh2:AddSwitch("Xoá Dread", false, function(S)
    State.RemoveDread = S
    SetEntityModules({ { "Dread", "Dread" } }, S)
end)

SecCh2:AddSwitch("Xoá Surge", false, function(S)
    State.RemoveSurge = S
    if Globals.SurgeFrame and Globals.SurgeFrame.Parent then
        Globals.SurgeFrame.Name = S and "SurgeVignette_Disabled" or "SurgeVignette"
    end
end)

SecFun:AddSwitch("Xoá A-90", false, function(S)
    State.RemoveA90 = S
    SetEntityModules({ { "A90", "A90" } }, S)
end)

local function UpdateBeamVisibility(BeamTable, Visible)
    local Vis = Visible and 0 or 1
    local Seq = NumberSequence.new({ NumberSequenceKeypoint.new(0, Vis), NumberSequenceKeypoint.new(1, Vis) })
    for _, Beam in BeamTable do if Beam and Beam.Parent then Beam.Transparency = Seq end end
end
local function UpdateBeamColor(BeamTable, Value)
    local Seq = ColorSequence.new({ ColorSequenceKeypoint.new(0, Value), ColorSequenceKeypoint.new(1, Value) })
    for _, Beam in BeamTable do if Beam and Beam.Parent then Beam.Color = Seq end end
end

local SecSeek   = MakeSection(Tabs.Floors, "Seek", true)
local SecEye    = MakeSection(Tabs.Floors, "Eyestalk", false)
local SecFigure = MakeSection(Tabs.Floors, "Figure", false)
local SecFloorBypass = MakeSection(Tabs.Floors, "Bypass", false)
SecFloorBypass:AddSwitch("Hồi sinh vô hạn (Fools/OldHotel)", false, function(S)
    State.AutoRevive = S
end)

SecSeek:AddSwitch("Đường Seek", false, function(S) State.ShowSeekPath = S; UpdateBeamVisibility(Objects.SeekHighlights, S) end)

Globals.ColorChoices = { ["Hồng"] = Color3.fromRGB(255, 105, 180), ["Xanh lá"] = Color3.fromRGB(0, 255, 0), ["Xanh biển"] = Color3.fromRGB(0, 120, 255), ["Đen"] = Color3.fromRGB(0, 0, 0) }

SecSeek:AddDropdown("Màu Seek", { "Xanh lá", "Hồng", "Xanh biển", "Đen" }, function(V)
    local C = Globals.ColorChoices[V]
    if C then State.ShowSeekPathColor = C; UpdateBeamColor(Objects.SeekHighlights, C) end
end)

SecEye:AddSwitch("Đường Eyestalk", false, function(S) State.ShowEyestalkPath = S; UpdateBeamVisibility(Objects.EyestalkHighlights, S) end)

SecEye:AddDropdown("Màu Eyestalk", { "Xanh biển", "Hồng", "Xanh lá", "Đen" }, function(V)
    local C = Globals.ColorChoices[V]
    if C then State.ShowEyestalkPathColor = C; UpdateBeamColor(Objects.EyestalkHighlights, C) end
end)

SecSeek:AddSwitch("Tự lái Minecart", false, function(S) Modules.MinecartAutoDrive.SetEnabled(S) end)

SecSeek:AddButton("Tự hoàn thành Dam Seek", "Bấm", function()
    Functions.RunAutoDam()
end)

SecSeek:AddSwitch("Bỏ chướng ngại", false, function(S)
    State.BypassSeekObstructions = S
    for _, Obj in Objects.SeekObstructions do
        if Obj and Obj.Parent then
            Obj.CanTouch = not S
            if Obj.Name == "SeekFloodline" then Obj.CanCollide = S end
        end
    end
    for _, Bridge in Objects.SeekBridges do
        if Bridge and Bridge.Parent then Bridge.CanCollide = S; Bridge.Transparency = S and 0 or 1 end
    end
end)

SecSeek:AddSwitch("Anti Seeking Wall", false, function(S)
    State.BypassSeekingWall = S
    for _, O in Objects.Obstructions do
        if O.Name == "ScaryWall" then
            for _, P in O:GetDescendants() do
                if P:IsA("BasePart") then P.CanTouch = not S; P.CanCollide = not S end
            end
        end
    end
end)

SecSeek:AddSwitch("Xoá trigger Seek", false, function(S)
    State.RemoveSeekTrigger = S
    if S then
        for _, O in Objects.EventTriggers do Functions.StartSeekTrigger(O) end
    end
end)

SecFigure:AddSwitch("Auto Minigame(beta)", false, function(S)
    State.AutoHeartbeatMinigame = S
end)

SecFigure:AddSwitch("Tự mở khoá thư viện", false, function(S)
    State.AutoUnlockPadlock = S
end)

SecFigure:AddSlider("Cự ly mở khoá", 1, 50, 10, function(V)
    State.AutoUnlockDistance = V
end)

SecFigure:AddSwitch("Tự giải cầu giao", false, function(S)
    State.AutoBreakerBox = S
    Globals.BreakerBoxNotified         = false
    Globals.BreakerBoxStartNotified    = false
    Globals.BreakerBoxFinishedNotified = false
    if S then
        local BreakerBox = CurrentRooms:FindFirstChild("ElevatorBreaker", true)
        if BreakerBox then
            if not Globals.BreakerBoxInteracted then
                Globals.BreakerBoxNotified = true
            else
                pcall(function() RemotesFolder.EBF:FireServer() end)
            end
        else
        end
    else
    end
end)

local ESPApply, ESPWanted = {}, {}
Globals.ESPMuteOn = false
Globals.ESPMuteSel = {}
local ESPApplied = {}

ESPApply.Door = function(S)
    State.DoorESP = S
    State.LadderESP = S
    for _, O in Objects.Doors do
        if S then Functions.AddESP({ Object = O, Text = "Cửa " .. Functions.GetDoorNumber(O), Color = State.DoorColor, Priority = 100 }, true)
        else Functions.RemoveESP(O) end
    end
    for _, O in Objects.Ladders do
        if O.Name == "Ladder" then
            if S then Functions.AddESP({ Object = O, Text = "Thang", Color = State.LadderColor }, true)
            else Functions.RemoveESP(O) end
        end
    end
end

ESPApply.Entity = function(S)
    State.EntityESP = S
    for _, O in Objects.Entities do
        if S then
            Functions.AddESP({ Object = O, Text = Functions.GetEntityText(O), Color = State.EntityColor, AlwaysTracer = (O.Name ~= "Snare"), NoTracer = (O.Name == "Snare") }, false)
        else Functions.RemoveESP(O) end
    end

    for _, O in Objects.Traps do
        if O.Name == "DoorFake" or O.Name == "FakeDoor" then
            if S then
                Functions.AddESP({ Object = O, Text = "Dupe", Color = State.EntityColor, AlwaysTracer = true }, O:GetAttribute("ParentRoom") ~= nil)
            else
                Functions.RemoveESP(O)
            end
        end
    end
end

ESPApply.Item = function(S)
    State.ItemESP = S
    State.LeverESP = S
    State.HintBookESP = S
    for _, O in Objects.Items do
        if S then
            local Label = O:GetAttribute("ESP_Label") or ItemNames[O.Name] or O.Name
            local Col = State.ItemColor
            if O.Name == "Key" then Col = Color3.fromRGB(255, 215, 0) end
            if O.Name == "LotusPetalPickup" then Col = State.LotusColor end
            Functions.AddESP({ Object = O, Text = Label, Color = Col }, O:GetAttribute("ParentRoom") ~= nil)
        else
            Functions.RemoveESP(O)
        end
    end
end

ESPApply.Player = function(S)
    State.PlayerESP = S
    for _, P in Services.Players:GetPlayers() do
        if P ~= LocalPlayer and P.Character then
            if S then Functions.AddESP({ Object = P.Character, Text = P.Name, Color = State.PlayerColor })
            else Functions.RemoveESP(P.Character) end
        end
    end
end

ESPApply.Chest = function(S)
    State.ChestESP = S
    for _, O in Objects.Chests do
        if S then Functions.AddESP({ Object = O, Text = Functions.IsChestVine(O.Name) and "Rương rêu" or "Rương", Color = State.ChestColor }, (not Functions.IsChestVine(O.Name)) or O:GetAttribute("ParentRoom") ~= nil)
        else Functions.RemoveESP(O) end
    end
end

ESPApply.Hiding = function(S)
    State.HidingESP = S
    for _, O in Objects.HidingSpots do
        if S then Functions.AddESP({ Object = O, Text = "Tủ", Color = State.HidingColor }, true)
        else Functions.RemoveESP(O) end
    end
end

ESPApply.Gold = function(S)
    State.GoldESP = S
    for _, O in Objects.Gold do
        if S then Functions.AddESP({ Object = O, Text = "Vàng", Color = State.GoldColor }, true)
        else Functions.RemoveESP(O) end
    end
end

local ESPOrder = { "Door", "Entity", "Item", "Player", "Chest", "Hiding", "Gold" }

local function IsESPMuted(Key)
    if Globals.FreecamESPOff == true then return true end
    return Globals.ESPMuteOn == true and Globals.ESPMuteSel[Key] == true
end

local function SyncESP(Key)
    local Want = ESPWanted[Key] == true and not IsESPMuted(Key)
    if Want ~= (ESPApplied[Key] == true) then
        ESPApplied[Key] = Want
        pcall(ESPApply[Key], Want)
    end
end

local function BindESPSwitch(Title, Key)
    Tabs.Visuals:AddSwitch(Title, false, function(S)
        ESPWanted[Key] = S and true or false
        SyncESP(Key)
    end)
end

BindESPSwitch("ESP Cửa & Thang", "Door")
BindESPSwitch("ESP Thực thể", "Entity")

Tabs.Visuals:AddSwitch("Hiện tên quái vật", false, function(S)
    State.EntityNameESP = S
    for _, O in Objects.Entities do
        if ESP.ElementsEnabled[O] then ESP.TextTable[O] = Functions.GetEntityText(O) end
    end
end)

BindESPSwitch("ESP Vật phẩm", "Item")
BindESPSwitch("ESP Người", "Player")
BindESPSwitch("ESP Rương", "Chest")
BindESPSwitch("ESP Chỗ trốn", "Hiding")
BindESPSwitch("ESP Vàng", "Gold")

local SecUtilESP = MakeSection(Tabs.Utility, "Tắt ESP tạm thời", false)
local ESPTitles = {
    Door = "ESP Cửa & Thang", Entity = "ESP Thực thể", Item = "ESP Vật phẩm", Player = "ESP Người",
    Chest = "ESP Rương", Hiding = "ESP Chỗ trốn", Gold = "ESP Vàng",
}

local function SetESPMute(On)
    Globals.ESPMuteOn = On and true or false
    for _, Key in ipairs(ESPOrder) do SyncESP(Key) end
end

function Functions.SetFreecamESPOff(On)
    Globals.FreecamESPOff = On and true or false
    for _, Key in ipairs(ESPOrder) do SyncESP(Key) end
end

SecUtilESP:AddSwitch("Nút tắt ESP", false, function(S)
    SetWidget("ESPMute", S, "Tắt ESP", 132,
        function() return Globals.ESPMuteOn end,
        function() SetESPMute(not Globals.ESPMuteOn) end)

    if not S and Globals.ESPMuteOn then
        SetESPMute(false)
        SettingsData.Values["Utility/WidgetState_ESPMute"] = false
        if SettingsData.Enabled then SaveSettings() end
    end
end)

SecUtilESP:AddSwitch("Khoá nút tắt ESP", false, function(S)
    WidgetLock.ESPMute = S
end)

for _, Key in ipairs(ESPOrder) do
    SecUtilESP:AddSwitch("Chọn tắt: " .. ESPTitles[Key], false, function(S)
        Globals.ESPMuteSel[Key] = S and true or false
        SyncESP(Key)
    end)
end

Tabs.Visuals:AddSwitch("ESP Cầu vồng", false, function(S) State.ESPRainbow = S; ESP.Rainbow = S end)

Tabs.Visuals:AddSwitch("khoảng cách", false, function(S) State.ESPShowDistance = S; ESP.ShowDistance = S end)

ESP.TracerOrigin = "Bottom"
ESP.TracerSize = 0.75
Tabs.Visuals:AddSwitch("Đường Kẻ", false, function(S)
    State.ESPTracers = S
    ESP.TracerOrigin = "Bottom"
    ESP.TracerSize = 0.75
    ESP:SetTracers(S)
end)

Tabs.Visuals:AddTextBox("Cỡ chữ ESP", "20", function(T)
    local V = tonumber(T) or 20
    State.ESPTextSize = V
    ESP:SetTextSize(V)
end)

Tabs.Visuals:AddSwitch("Bỏ Cutscene", false, function(S)
    State.RemoveCutscenes = S
    local CutsceneNames = {"Figure","FigureEnd","FigureHotelEnd","FigureHotelFire","SeekIntroFools","SeekIntroHotel","SeekIntroMines","SewerSeekLower","GrumbleNestEnd","EyestalkIntro","_SeekCutscene"}
    local Cutscenes = Functions.GetCutscenes(); if not Cutscenes then return end
    for _, O in Cutscenes:GetChildren() do
        if O:IsA("ModuleScript") then
            local Orig = O:GetAttribute("OriginalName") or O.Name
            if table.find(CutsceneNames, Orig) or Orig:find("SeekCutscene", 1, true) then
                O:SetAttribute("OriginalName", Orig)
                O.Name = S and (Orig .. "_Disabled") or Orig
            end
        end
    end
end)

Tabs.Visuals:AddSwitch("Cảnh báo thực thể", true, function(S)
    NotifyEnabled = S
    if not S then
        ESP:ClearEntityAlerts()
        ESP:RefreshEntityAlertLabel()
    end
end)

do
    local Fly = {
        Active = false, Conns = {}, Touches = {},
        Yaw = 0, Pitch = 0, Pos = Vector3.zero, Pad = Vector3.zero,
        Char = nil, Hum = nil, Root = nil, Frozen = nil, Saved = nil,
        Pinned = false,
        RMB = false, MouseSet = false, PrevMouse = nil,
    }
    Globals.Fly = Fly
    local StepName = "DoorsFreecam"
    local MaxPitch = math.rad(89)

    local function Rotate(Dx, Dy, Sens)
        Sens = Sens * (State.FreecamSens or 1)
        Fly.Yaw = Fly.Yaw - Dx * Sens
        Fly.Pitch = math.clamp(Fly.Pitch - Dy * Sens, -MaxPitch, MaxPitch)
    end

    local function ReadMove(Cam)
        local V
        local Ctl = Globals.Controls
        if Ctl and Globals.OriginalGetMoveVector then
            local Ok, R = pcall(Globals.OriginalGetMoveVector, Ctl)
            if Ok and typeof(R) == "Vector3" then V = R end
        end
        local Typing = UserInputService:GetFocusedTextBox() ~= nil
        if not V then
            V = Vector3.zero
            if not Typing then
                local X = (UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
                local Z = (UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
                V = Vector3.new(X, 0, Z)
            end
        end
        local Up = 0
        if not Typing then
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then Up += 1 end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then Up -= 1 end
        end
        return V, math.clamp(Up, -1, 1)
    end

    local function Step(Dt)
        if not Fly.Active then return end
        local Cam = Workspace.CurrentCamera
        local Char, Hum, Root = Fly.Char, Fly.Hum, Fly.Root
        if not Cam or not Char or Character ~= Char or not Char.Parent or not Hum.Parent or not Root.Parent or Hum.Health <= 0 then
            task.defer(Functions.SetFreecam, false, true)
            return
        end

        if Cam.CameraType ~= Enum.CameraType.Scriptable then Cam.CameraType = Enum.CameraType.Scriptable end

        if Hum.Jump and not Functions.GetMinecart() then Hum.Jump = false end
        local Local, Up = ReadMove(Cam)

        if Fly.Pad.Magnitude > 0.15 then
            Fly.Yaw = Fly.Yaw - Fly.Pad.X * Dt * 2.5 * (State.FreecamSens or 1)
            Fly.Pitch = math.clamp(Fly.Pitch + Fly.Pad.Y * Dt * 2.5 * (State.FreecamSens or 1), -MaxPitch, MaxPitch)
        end

        local Rot = CFrame.fromOrientation(Fly.Pitch, Fly.Yaw, 0)
        local World = Rot:VectorToWorldSpace(Vector3.new(Local.X, 0, Local.Z)) + Vector3.new(0, Up, 0)
        if World.Magnitude > 1 then World = World.Unit end
        Fly.Pos = Fly.Pos + World * (State.FreecamSpeed or 50) * Dt
        local CF = CFrame.new(Fly.Pos) * Rot
        Cam.CFrame = CF
        Cam.Focus = CF
    end

    local function Disable(Silent)
        if not Fly.Active then return end
        Fly.Active = false
        State.Freecam = false
        pcall(Functions.SetFreecamESPOff, false)
        pcall(function() RunService:UnbindFromRenderStep(StepName) end)
        for _, C in pairs(Fly.Conns) do pcall(function() C:Disconnect() end) end
        table.clear(Fly.Conns)
        table.clear(Fly.Touches)
        Fly.RMB = false
        Fly.Pad = Vector3.zero
        if Fly.MouseSet then
            Fly.MouseSet = false
            pcall(function() UserInputService.MouseBehavior = Fly.PrevMouse or Enum.MouseBehavior.Default end)
        end
        pcall(function() ContextActionService:UnbindAction("DoorsFreecamSink") end)
        if Globals.SetMoveGate then Globals.SetMoveGate(false) end

        local Saved = Fly.Saved or {}
        pcall(function() ProximityPromptService.Enabled = Saved.Prompts ~= false end)

        Fly.Pinned = false
        local Hum, Root = Fly.Hum, Fly.Root

        local Cam = Workspace.CurrentCamera
        if Cam then
            if Root and Root.Parent then Cam.CFrame = Root.CFrame * CFrame.new(0, 1.5, 0) end
            Cam.CameraType = Enum.CameraType.Custom
            if Hum and Hum.Parent then Cam.CameraSubject = Hum end
        end

        Fly.Char, Fly.Hum, Fly.Root, Fly.Frozen, Fly.Saved = nil, nil, nil, nil, nil
        pcall(RefreshWidget, "Freecam")
        if not Silent then  end
    end

    local function Enable()
        if Fly.Active then return true end
        local Cam = Workspace.CurrentCamera
        if not (Cam and Character and Humanoid and RootPart and Character.Parent and Humanoid.Health > 0) then return false end

        Fly.Active = true
        State.Freecam = true
        pcall(Functions.SetFreecamESPOff, true)
        Fly.Char, Fly.Hum, Fly.Root = Character, Humanoid, RootPart
        Fly.Saved = {
            Anchored = RootPart.Anchored,
            AutoRotate = Humanoid.AutoRotate,
            JumpPower = Humanoid.JumpPower,
            JumpHeight = Humanoid.JumpHeight,
            Prompts = ProximityPromptService.Enabled,
        }
        Fly.Frozen = RootPart.CFrame
        Fly.Pinned = false
        local Rx, Ry = Cam.CFrame:ToOrientation()
        Fly.Pitch = math.clamp(Rx, -MaxPitch, MaxPitch)
        Fly.Yaw = Ry
        Fly.Pos = Cam.CFrame.Position
        Fly.Pad = Vector3.zero
        Fly.RMB = false
        table.clear(Fly.Touches)

        Cam.CameraType = Enum.CameraType.Scriptable
        pcall(function() ProximityPromptService.Enabled = false end)

        if Globals.SetMoveGate then Globals.SetMoveGate(true) end
        if not Globals.MoveHooked then
            pcall(function()
                ContextActionService:BindActionAtPriority("DoorsFreecamSink", function()
                    return Enum.ContextActionResult.Sink
                end, false, Enum.ContextActionPriority.High.Value + 100,
                    Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
                    Enum.KeyCode.Space, Enum.KeyCode.Up, Enum.KeyCode.Down,
                    Enum.KeyCode.Left, Enum.KeyCode.Right)
            end)
        end

        Fly.Conns.Began = UserInputService.InputBegan:Connect(function(I, Gp)
            if Gp then return end
            if I.UserInputType == Enum.UserInputType.Touch then
                local CamNow = Workspace.CurrentCamera
                local View = CamNow and CamNow.ViewportSize or Vector2.new(800, 600)
                if I.Position.X >= View.X * 0.5 then
                    Fly.Touches[I] = true
                end
            elseif I.UserInputType == Enum.UserInputType.MouseButton2 then
                Fly.RMB = true
                if not Fly.MouseSet then
                    Fly.MouseSet = true
                    Fly.PrevMouse = UserInputService.MouseBehavior
                end
                UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
            end
        end)
        Fly.Conns.Ended = UserInputService.InputEnded:Connect(function(I)
            Fly.Touches[I] = nil
            if I.UserInputType == Enum.UserInputType.MouseButton2 and Fly.RMB then
                Fly.RMB = false
                if Fly.MouseSet then
                    Fly.MouseSet = false
                    UserInputService.MouseBehavior = Fly.PrevMouse or Enum.MouseBehavior.Default
                end
            end
        end)
        Fly.Conns.Changed = UserInputService.InputChanged:Connect(function(I)
            local T = I.UserInputType
            if T == Enum.UserInputType.Touch then
                if Fly.Touches[I] then Rotate(I.Delta.X, I.Delta.Y, 0.009) end
            elseif T == Enum.UserInputType.MouseMovement then
                if Fly.RMB or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
                    Rotate(I.Delta.X, I.Delta.Y, 0.006)
                end
            elseif T == Enum.UserInputType.Gamepad1 and I.KeyCode == Enum.KeyCode.Thumbstick2 then
                Fly.Pad = I.Position
            end
        end)
        Fly.Conns.Died = Humanoid.Died:Connect(function() Disable(true) end)
        Fly.Conns.Removing = LocalPlayer.CharacterRemoving:Connect(function() Disable(true) end)

        pcall(function() RunService:UnbindFromRenderStep(StepName) end)
        RunService:BindToRenderStep(StepName, Enum.RenderPriority.Last.Value, Step)
        return true
    end

    function Functions.SetFreecam(On, Silent)
        if On then
            if Fly.Active then return true end
            if Enable() then
                pcall(RefreshWidget, "Freecam")
                if not Silent then  end
                return true
            end
            return false
        end
        Disable(Silent)
        return false
    end
end

Tabs.Camera:AddSwitch("Bật FOV", false, function(S)
    State.FOVEnabled = S
    local cam = Workspace.CurrentCamera
    if cam then
        cam.FieldOfView = S and State.FieldOfView or 70
    end
end)

Tabs.Camera:AddSlider("POV", 70, 120, 70, function(v)
    State.FieldOfView = v
    if State.FOVEnabled then
        local cam = Workspace.CurrentCamera
        if cam then cam.FieldOfView = v end
    end
end)

Tabs.Camera:AddSwitch("Không rung camera", false, function(S)
    State.RemoveCameraShake = S
    if S then
        local MG = Functions.GetMainGame()
        if MG and type(MG) == "table" then
            pcall(function() MG.csgo = CFrame.new() end)
        end
    end
end)

Tabs.Camera:AddSwitch("Khoá cứng camera", false, function(S)
    State.RemoveCameraBobbing = S
    local MG = Functions.GetMainGame()
    if MG and type(MG) == "table" then
        pcall(function()
            if MG.spring then MG.spring.Speed = S and 9e9 or 8 end
        end)
    end
end)

local SecThird = MakeSection(Tabs.Camera, "Góc nhìn thứ ba", false)
SecThird:AddSwitch("Góc nhìn thứ ba", false, function(S)
    State.ThirdPerson = S
    if Functions.RefreshThirdPersonParts then Functions.RefreshThirdPersonParts() end
    if Functions.RefreshThirdPersonWidget then Functions.RefreshThirdPersonWidget() end
end)

SecThird:AddSlider("X", -10, 10, 1.5, function(v) State.ThirdPersonX = v end, 1)
SecThird:AddSlider("Y", -10, 10, 1, function(v) State.ThirdPersonY = v end, 1)
SecThird:AddSlider("Z", -10, 10, 5, function(v) State.ThirdPersonZ = v end, 1)

SecThird:AddSwitch("Chống camera xuyên tường", false, function(S)
    State.ThirdPersonWallCheck = S
end)

Tabs.Camera:AddSwitch("Night Vision", false, function(S)
    State.Ambient = S
    local CR = CurrentRooms:FindFirstChild(tostring(LocalPlayer:GetAttribute("CurrentRoom")))
    if CR then
        local OldAmbient = CR:GetAttribute("Ambient") or Color3.fromRGB(0,0,0)
        TweenService:Create(Lighting, TweenInfo.new(0.2, Enum.EasingStyle.Exponential), {
            Ambient = S and State.AmbientColor or OldAmbient
        }):Play()
    end
end)

Tabs.Camera:AddSlider("Độ sáng Night Vision", 0, 100, 35, function(V)
    State.NightVisionLevel = V

    local T = V / 100
    State.AmbientColor = Color3.fromRGB(0, 0, 0):Lerp(Color3.fromRGB(150, 155, 175), T)
end)

Tabs.Camera:AddSwitch("Xoá sương mù", false, function(S)
    State.RemoveFog = S
    Lighting.FogEnd = S and 10000000 or OldFog
    for _, Object in FogInstances do Object.Density = S and 0 or (Object:GetAttribute("Density_Old") or 0) end
end)

do
    local Section = MakeSection(Tabs.Camera, "Tối ưu đồ hoạ", false)
    local PresetNames = { "Nhẹ", "Mượt", "Siêu mượt", "Ultra Lag Reduction" }
    local PostFx = { BloomEffect = "Bloom", SunRaysEffect = "SunRays", DepthOfFieldEffect = "DoF", BlurEffect = "Blur" }
    local SkipMaterials = { [Enum.Material.Neon] = true, [Enum.Material.Glass] = true, [Enum.Material.ForceField] = true }
    local Presets = {
        ["Nhẹ"] = {
            Quality = 5, ParticleScale = 0.4, SimpleFx = true,
            PostFx = { Bloom = true, SunRays = true },
        },
        ["Mượt"] = {
            Quality = 3, ParticlesOff = true, SimpleFx = true, Trails = true, NoShadows = true, EnvScale = true,
            PostFx = { Bloom = true, SunRays = true, DoF = true, Blur = true },
        },
        ["Siêu mượt"] = {
            Quality = 1, ParticlesOff = true, SimpleFx = true, Trails = true, NoShadows = true, EnvScale = true,
            Materials = true, Water = true,
            PostFx = { Bloom = true, SunRays = true, DoF = true, Blur = true },
        },
        ["Ultra Lag Reduction"] = {
            Quality = 1, ParticlesOff = true, SimpleFx = true, Trails = true, NoShadows = true, EnvScale = true,
            Materials = true, Water = true, Decals = true, Beams = true, Atmosphere = true, DetailLevel = true,
            PostFx = { Bloom = true, SunRays = true, DoF = true, Blur = true },
        },
    }

    local Gfx = { On = false, Preset = "Nhẹ", Gen = 0, OrigQuality = nil, OrigDetail = nil }
    local Orig = setmetatable({}, { __mode = "k" })
    local Done = setmetatable({}, { __mode = "k" })

    local function Set(Inst, Prop, Value)
        local Ok, Cur = pcall(function() return Inst[Prop] end)
        if not Ok or Cur == Value then return end
        local Rec = Orig[Inst]
        if not Rec then Rec = {}; Orig[Inst] = Rec end
        if not Rec[Prop] then Rec[Prop] = { Old = Cur } end
        Rec[Prop].New = Value
        pcall(function() Inst[Prop] = Value end)
    end

    local function ApplyInstance(I, C)
        if Done[I] == C then return end
        Done[I] = C
        if I:IsA("ParticleEmitter") then
            if C.ParticlesOff then Set(I, "Enabled", false)
            elseif C.ParticleScale then Set(I, "Rate", I.Rate * C.ParticleScale) end
        elseif C.SimpleFx and (I:IsA("Fire") or I:IsA("Smoke") or I:IsA("Sparkles")) then
            Set(I, "Enabled", false)
        elseif I:IsA("Trail") then
            if C.Trails then Set(I, "Enabled", false) end
        elseif I:IsA("Beam") then
            if C.Beams then Set(I, "Enabled", false) end
        elseif I:IsA("Decal") or I:IsA("Texture") then
            if C.Decals and not (Character and I:IsDescendantOf(Character)) then Set(I, "Transparency", 1) end
        elseif I:IsA("Atmosphere") then
            if C.Atmosphere then
                Set(I, "Density", 0)
                Set(I, "Haze", 0)
                Set(I, "Glare", 0)
            end
        elseif I:IsA("PostEffect") then
            local Key = PostFx[I.ClassName]
            if Key and C.PostFx[Key] then Set(I, "Enabled", false) end
        elseif I:IsA("Light") then
            if C.NoShadows then Set(I, "Shadows", false) end
        elseif I:IsA("BasePart") and not I:IsA("Terrain") then
            if C.NoShadows then Set(I, "CastShadow", false) end
            if C.Materials and not (Character and I:IsDescendantOf(Character)) then
                if not SkipMaterials[I.Material] then Set(I, "Material", Enum.Material.SmoothPlastic) end
                if I.Reflectance ~= 0 then Set(I, "Reflectance", 0) end
                if I:IsA("MeshPart") then Set(I, "RenderFidelity", Enum.RenderFidelity.Performance) end
            end
        end
    end

    local function ApplyEnvironment(C)
        if C.NoShadows then Set(Lighting, "GlobalShadows", false) end
        if C.EnvScale then
            Set(Lighting, "EnvironmentDiffuseScale", 0)
            Set(Lighting, "EnvironmentSpecularScale", 0)
        end
        if C.Water then
            local Terrain = Workspace:FindFirstChildOfClass("Terrain")
            if Terrain then
                Set(Terrain, "WaterWaveSize", 0)
                Set(Terrain, "WaterWaveSpeed", 0)
                Set(Terrain, "WaterReflectance", 0)
            end
        end
        pcall(function()
            local Rendering = settings().Rendering
            if not Gfx.OrigQuality then Gfx.OrigQuality = Rendering.QualityLevel end
            local Target = C.Quality
            if Gfx.OrigQuality.Value > 0 then Target = math.min(Gfx.OrigQuality.Value, Target) end
            Rendering.QualityLevel = Enum.QualityLevel:FromValue(Target)
        end)
        if C.DetailLevel then
            pcall(function()
                local Rendering = settings().Rendering
                if not Gfx.OrigDetail then Gfx.OrigDetail = Rendering.MeshPartDetailLevel end
                Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level04
            end)
        end
    end

    local function Revert()
        Gfx.Gen += 1
        for Inst, Rec in pairs(Orig) do
            for Prop, V in pairs(Rec) do
                pcall(function() if Inst[Prop] == V.New then Inst[Prop] = V.Old end end)
            end
        end
        table.clear(Orig)
        table.clear(Done)
        if Gfx.OrigQuality then
            pcall(function() settings().Rendering.QualityLevel = Gfx.OrigQuality end)
            Gfx.OrigQuality = nil
        end
        if Gfx.OrigDetail then
            pcall(function() settings().Rendering.MeshPartDetailLevel = Gfx.OrigDetail end)
            Gfx.OrigDetail = nil
        end
    end

    local function ApplyAll()
        Gfx.Gen += 1
        local My, C = Gfx.Gen, Presets[Gfx.Preset]
        ApplyEnvironment(C)
        task.spawn(function()
            local N = 0
            for _, Root in { Lighting, Workspace } do
                for _, I in Root:GetDescendants() do
                    if My ~= Gfx.Gen then return end
                    ApplyInstance(I, C)
                    N += 1
                    if N % 400 == 0 then task.wait() end
                end
            end
        end)
    end

    local function Connect()
        if Connections.GfxWorkspace then return end
        local function OnAdded(I) ApplyInstance(I, Presets[Gfx.Preset]) end
        Connections.GfxWorkspace = Workspace.DescendantAdded:Connect(OnAdded)
        Connections.GfxLighting = Lighting.DescendantAdded:Connect(OnAdded)
    end

    local function Disconnect()
        for _, Key in { "GfxWorkspace", "GfxLighting" } do
            if Connections[Key] then Connections[Key]:Disconnect(); Connections[Key] = nil end
        end
    end

    local function Refresh()
        if Gfx.On then Connect(); Revert(); ApplyAll() else Disconnect(); Revert() end
    end

    local function SnapshotHub()
        local Set_ = {}
        for _, G in ipairs(HubGuis) do
            if G.Parent then for _, D in ipairs(G:GetDescendants()) do Set_[D] = true end end
        end
        return Set_
    end
    Section:AddSwitch("Tối ưu đồ hoạ", false, function(S)
        Gfx.On = S
        Refresh()
        Functions.SetGfxDropdownVisible(S)
    end)
    local Mark = SnapshotHub()
    local Dropdown = Section:AddDropdown("Mức đồ hoạ", PresetNames, function(V)
        if not Presets[V] or V == Gfx.Preset then return end
        Gfx.Preset = V
        if Gfx.On then Refresh() end
    end)
    local Roots = {}
    for _, G in ipairs(HubGuis) do
        for _, D in ipairs(G:GetDescendants()) do
            if not Mark[D] and D:IsA("GuiObject") and not (D.Parent and not Mark[D.Parent] and D.Parent:IsA("GuiObject")) then
                table.insert(Roots, D)
            end
        end
    end
    function Functions.SetGfxDropdownVisible(Show)
        for _, R in ipairs(Roots) do pcall(function() R.Visible = Show end) end
    end
    for _, R in ipairs(Roots) do
        pcall(function()
            R:GetPropertyChangedSignal("Visible"):Connect(function()
                if not Gfx.On and R.Visible then R.Visible = false end
            end)
        end)
    end
    Functions.SetGfxDropdownVisible(false)

    function Functions.UnloadGraphics()
        Gfx.On = false
        Disconnect()
        Revert()
    end
end

do
    local SecFly = MakeSection(Tabs.Camera, "Freecam", false)
    SecFly:AddButton("Bật/tắt Freecam", "Bấm", function()
        Functions.SetFreecam(not State.Freecam)
    end)
    SecFly:AddSlider("Tốc độ bay", 5, 300, 50, function(v)
        State.FreecamSpeed = v
    end)
    SecFly:AddSlider("Độ nhạy xoay", 0.2, 5, 1, function(v)
        State.FreecamSens = v
    end, 1)
end

local PromptLastFire = setmetatable({}, { __mode = "k" })
local PromptsToFire = {}; local PromptCooldown = {}; local TriggerDebounce = false; local LastAutoInteractFire = 0

if typeof(fireproximityprompt) == "function" then
    Functions.FirePrompt = function(P)
        if not P or not P:IsA("ProximityPrompt") then return end
        pcall(fireproximityprompt, P)
    end
    Functions.ForceFirePrompt = Functions.FirePrompt
else
    Functions.FirePrompt = function(P)
        if not P or not P:IsA("ProximityPrompt") then return end
        if PromptCooldown[P] or table.find(PromptsToFire, P) or not Camera then return end
        table.insert(PromptsToFire, P)
    end
    Functions.ForceFirePrompt = Functions.FirePrompt
    task.spawn(function()
        while task.wait() do
            local Prompt = table.remove(PromptsToFire, 1); if not Prompt then continue end
            PromptCooldown[Prompt] = true
            local OldDist, OldEnable, OldParent = Prompt.MaxActivationDistance, Prompt.Enabled, Prompt.Parent
            local OldHold, OldLOS = Prompt.HoldDuration, Prompt.RequiresLineOfSight
            Prompt.MaxActivationDistance = 99999; Prompt.Enabled = true
            Prompt.HoldDuration = 0; Prompt.RequiresLineOfSight = false
            local TempPart = Instance.new("Part", Workspace)
            TempPart.CanCollide = false; TempPart.CanQuery = false; TempPart.CanTouch = false
            TempPart.Anchored = true; TempPart.Transparency = 1
            TempPart.Size = Vector3.new(0.001, 0.001, 0.001)
            TempPart.Position = Camera.CFrame:ToWorldSpace(CFrame.new(0, 0, -0.1)).Position
            if not Prompt or not OldParent then TempPart:Destroy(); PromptCooldown[Prompt] = nil; continue end
            pcall(function() Prompt.Parent = TempPart end)
            local Shown, Fired = false, false
            local SC = ProximityPromptService.PromptShown:Connect(function(P) if P == Prompt then Shown = true end end)
            local FC = Prompt.Triggered:Connect(function() Fired = true end)
            local T1 = 0; while not Shown and T1 < 5 do T1 += 1 task.wait() end
            local T2 = 0; while not Fired and T2 < 5 do Prompt:InputHoldBegin(); Prompt:InputHoldEnd(); T2 += 1 task.wait() end
            Prompt.MaxActivationDistance = OldDist; Prompt.Enabled = OldEnable
            Prompt.HoldDuration = OldHold; Prompt.RequiresLineOfSight = OldLOS
            pcall(function() Prompt.Parent = OldParent end)
            task.wait(); PromptCooldown[Prompt] = nil; TempPart:Destroy(); SC:Disconnect(); FC:Disconnect()
        end
    end)
end

local AutoInteractBlacklist = {
    HidePrompt=true, RiftPrompt=true, StarRiftPrompt=true, InteractPrompt=true, ClimbPrompt=true,
    DonatePrompt=true, DialoguePrompt=true, RevivePrompt=true, EnterPrompt=true, AnimatePrompt=true,
    ToolEventPrompt=true, Prompt=true, PropPrompt=true, SeatPrompt=true
}

local LockPromptNames = { UnlockPrompt=true, SkullPrompt=true, LockPrompt=true, ThingToEnable=true, FusesPrompt=true }
local KeyItems = { "Key","GeneratorFuse","KeyBackdoor","KeyElectrical","KeyIron","Lockpick","SkeletonKey","Shears","Multitool" }
local OffhandKeyItems = { "Key","GeneratorFuse","KeyElectrical","KeyIron" }
local ToolNames = { "Lockpick","Shears","SkeletonKey","Key","GeneratorFuse","KeyElectrical","KeyBackdoor","KeyIron", "Multitool" }
local AnimateToolNames = { "Lockpick","Shears","SkeletonKey","Key","KeyElectrical","KeyBackdoor","KeyIron", "Multitool" }

local function PackFull(Pack)
    local D, M = Pack:GetAttribute("Durability"), Pack:GetAttribute("DurabilityMax")
    return D ~= nil and M ~= nil and D >= M
end

local function InJeffShopHotel(Prompt)
    return Prompt:FindFirstAncestor("JeffShop_Hotel") ~= nil
end

function Functions.TriggerPrompt(Prompt)
    if not Prompt or not Prompt.Parent then return end
    if InJeffShopHotel(Prompt) then return end
    if AutoInteractBlacklist[Prompt.Name] then return end

    local Last = PromptLastFire[Prompt]
    if Last and tick() - Last < State.InteractCooldown then return end
    if TriggerDebounce then return end
    if not Character or not Humanoid then return end
    local Parent = Prompt.Parent; local ParentName = Parent.Name; local GrandParent = Parent.Parent
    local ParentItem = Functions.HasItem(ParentName)
    if ParentItem and ParentItem:GetAttribute("Durability") and ParentItem:GetAttribute("DurabilityMax")
        and ParentItem:GetAttribute("Durability") >= ParentItem:GetAttribute("DurabilityMax") then return end
    local IsLockPrompt = LockPromptNames[Prompt.Name] or Parent:GetAttribute("Locked") == true
        or (GrandParent and GrandParent.Name == "Locker_Small_Locked" and Prompt.Name == "ActivateEventPrompt")
    if IsLockPrompt then
        if State.AutoInteractIgnore["Locks"] then return end
        local HasKey = false
        for _, K in KeyItems do if Functions.HasItem(K, true) then HasKey = true; break end end
        for _, K in OffhandKeyItems do if Functions.HasItem(K) then HasKey = true; break end end
        if not HasKey then return end
    end
    if (ParentName == "CuttableVines" or ParentName == "Chest_Vine" or ParentName == "Cellar")
        and not Functions.HasItem("Shears", true) and not Functions.HasItem("Multitool", true) then return end
    if ParentName == "SkullLock" and not Functions.HasItem("SkeletonKey", true) then return end
    if (ParentName == "Lock1" or ParentName == "Lock2")
        and not Functions.HasItem("Lockpick", true) and not Functions.HasItem("Multitool", true) then return end
    if Functions.HasItem("Shears", true) and IsLockPrompt
        and ParentName ~= "CuttableVines" and ParentName ~= "Chest_Vine" and ParentName ~= "Cellar" then return end
    if ParentName == "GlitchCube" and State.AutoInteractIgnore["Glitch Fragments"] then return end
    if (ParentName == "KeyObtain" and (Functions.HasItem("Key") or Functions.HasItem("KeyBackdoor")))
        or (ParentName == "ElectricalKeyObtain" and Functions.HasItem("KeyElectrical")) then return end
    local Drops = Workspace:FindFirstChild("Drops")
    if Drops and Prompt:IsDescendantOf(Drops) then return end
    if ParentName == "TrackLever" then return end
    if Prompt.Name == "ActivateEventPrompt" and (Prompt.ActionText == "Close"
        or ParentName == "ElevatorBreaker" or (GrandParent and GrandParent.Name == "IndustrialGate")) then return end
    if Prompt.Name == "ActivateEventPrompt" and (ParentName == "Padlock" or ParentName == "MinesAnchor") then return end
    if ParentName == "LeverForGate" and Prompt:GetAttribute("Interactions") then return end
    if GrandParent and (GrandParent.Name == "DoorFake" or GrandParent.Name == "FakeDoor") then return end
    if Parent:GetAttribute("JeffShop") and State.AutoInteractIgnore["Jeff Items"] then return end
    if Prompt:GetAttribute("AutoInteractIgnore") then return end
    if Prompt.Name == "PushPrompt" and State.AutoInteractIgnore["Minecarts"] then return end
    if (ParentName == "GoldPile" or ParentName == "StardustPickup") and State.AutoInteractIgnore["Currency"] then return end
    if ParentName == "Bandage" then
        local BPack = Functions.HasItem("BandagePack")
        if Humanoid.Health >= Humanoid.MaxHealth and not BPack then return end
        if BPack and PackFull(BPack) then return end
    end
    if ParentName == "Battery" then
        local Tool = Character:FindFirstChildOfClass("Tool"); local BPack = Functions.HasItem("BatteryPack")
        if not Tool and not BPack then return end
        if Tool and Tool:GetAttribute("LightSource") then
            if Tool:GetAttribute("Durability") and Tool:GetAttribute("DurabilityMax")
                and Tool:GetAttribute("Durability") > Tool:GetAttribute("DurabilityMax") then return end
        elseif not BPack then return end
        if BPack and PackFull(BPack) then return end
    end
    if Prompt.Name == "HerbPrompt" then
        local MainUI = LocalPlayer.PlayerGui:FindFirstChild("MainUI")
        if MainUI then
            local Healthbar = MainUI.MainFrame and MainUI.MainFrame:FindFirstChild("Healthbar")
            local Effects = Healthbar and Healthbar:FindFirstChild("Effects")
            if Effects and Effects:FindFirstChild("HerbGreenEffect") and Effects.HerbGreenEffect.Visible then return end
        end
    end
    if (ParentName == "LibraryHintPaper" or ParentName == "PickupItem")
        and (Functions.HasItem("LibraryHintPaper") or Functions.HasItem("LibraryHintPaperHard")) then return end
    if ParentName == "AlarmClock" and Functions.HasItem("AlarmClock") then return end
    if ParentName == "KeyObtainFake" or ParentName == "TithingPlate" then return end
    PromptLastFire[Prompt] = tick()
    Functions.FirePrompt(Prompt)
    TriggerDebounce = true; if Floor == "OldHotel" then task.wait() end; TriggerDebounce = false
end

Connections.AutoInteract = RunService.Heartbeat:Connect(function()
    if not State.AutoInteract then return end
    local Now = tick()
    local CurrentRoom = tonumber(LocalPlayer:GetAttribute("CurrentRoom"))
    local Cooldown = State.InteractCooldown
    for _, Prompt in Objects.Prompts do
        local Parent = Prompt.Parent
        if not Parent or AutoInteractBlacklist[Prompt.Name] then continue end
        local Last = PromptLastFire[Prompt]
        if Last and Now - Last < Cooldown then continue end
        local PRoom = Prompt:GetAttribute("ParentRoom")
        if PRoom and tonumber(PRoom) ~= CurrentRoom then continue end
        local Pos
        if Parent:IsA("BasePart") then Pos = Parent.Position
        elseif Parent:IsA("Model") and Parent.PrimaryPart then Pos = Parent.PrimaryPart.Position
        else continue end
        if (Prompt.Enabled or Prompt.Name == "LongPushPrompt" or Prompt.Name == "BigPropPrompt")
            and LocalPlayer:DistanceFromCharacter(Pos) <= Prompt.MaxActivationDistance
            and not InJeffShopHotel(Prompt) then
            task.spawn(Functions.TriggerPrompt, Prompt)
        end
    end
end)

function Functions.HandleCharacter(NewChar)
    if Connections.MainHandler then Connections.MainHandler:Disconnect() end

    if State.Freecam then Functions.SetFreecam(false, true) end

    Character = NewChar
    Humanoid = NewChar:WaitForChild("Humanoid", 9e9)
    if Functions.CaptureJumpBase then Functions.CaptureJumpBase(Humanoid) end

    if Connections.SpeedLock then Connections.SpeedLock:Disconnect() end
    Globals.WallPassLinger = false
    Globals.WallPassPrev = false
    Globals.WallPassY = nil
    Globals.RealCrouch = false
    Globals.LastForcedCrouch = 0
    Connections.SpeedLock = Humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if State.SpeedBoost and not State.Freecam and Humanoid and Humanoid.WalkSpeed ~= State.SpeedValue then
            Humanoid.WalkSpeed = State.SpeedValue
        end
    end)
    RootPart = NewChar:FindFirstChild("HumanoidRootPart")
    CurrentCamera = Workspace.CurrentCamera
    Camera = Workspace.CurrentCamera

    Main_Game = nil
    LocalPlayer.PlayerGui:WaitForChild("MainUI", 30)

    task.spawn(function()
        task.wait(0.8)
        Functions.ResolveModules()
        if RemotesFolder then
            if not FakeEvents.Screech_Real then FakeEvents.Screech_Real = RemotesFolder:FindFirstChild("Screech") end
            if not FakeEvents.Shade_Real then FakeEvents.Shade_Real = RemotesFolder:FindFirstChild("ShadeResult") end
            if not FakeEvents.A90_Real then FakeEvents.A90_Real = RemotesFolder:FindFirstChild("A90") end
            if not FakeEvents.Surge_Real then FakeEvents.Surge_Real = RemotesFolder:FindFirstChild("SurgeRemote") end
        end
        if State.NoScreechDamage and FakeEvents.Screech_Real then FakeEvents.Screech.Parent = RemotesFolder; FakeEvents.Screech_Real.Parent = nil end
        if State.NoHaltDamage and FakeEvents.Shade_Real then FakeEvents.Shade.Parent = RemotesFolder; FakeEvents.Shade_Real.Parent = nil end
        if State.NoA90Damage and FakeEvents.A90_Real then FakeEvents.A90.Parent = RemotesFolder; FakeEvents.A90_Real.Parent = nil end
        if State.NoSurgeDamage and FakeEvents.Surge_Real then FakeEvents.Surge.Parent = RemotesFolder; FakeEvents.Surge_Real.Parent = nil end
        if State.RemoveScreech then
            if ModuleRefs.Screech then ModuleRefs.Screech.Name = "Screech_Disabled" end
            if ModuleRefs.GlitchScreech then ModuleRefs.GlitchScreech.Name = "GlitchScreech_Disabled" end
        end
        if State.RemoveHalt and ModuleRefs.Shade then ModuleRefs.Shade.Name = "Shade_Disabled" end
        if State.RemoveA90 and ModuleRefs.A90 then ModuleRefs.A90.Name = "A90_Disabled" end
        if State.RemoveDread and ModuleRefs.Dread then ModuleRefs.Dread.Name = "Dread_Disabled" end
        if State.DisableEntityJumpscares and ModuleRefs.SpiderJumpscare then ModuleRefs.SpiderJumpscare.Name = "SpiderJumpscare_Disabled" end
        local UI = LocalPlayer.PlayerGui:FindFirstChild("MainUI")
        local MF = UI and UI:FindFirstChild("MainFrame")
        Globals.SurgeFrame = MF and (MF:FindFirstChild("SurgeVignette") or MF:FindFirstChild("SurgeVignette_Disabled")) or nil
        if State.RemoveSurge and Globals.SurgeFrame then Globals.SurgeFrame.Name = "SurgeVignette_Disabled" end
    end)

    Collision = NewChar:WaitForChild("Collision", 9e9)
    CollisionPart = NewChar:FindFirstChild("CollisionPart") or NewChar:FindFirstChild("Collision")
    if CollisionClone then CollisionClone:Destroy() end
    if CollisionPartClone then CollisionPartClone:Destroy() end
    CollisionClone = Collision:Clone(); CollisionClone.Parent = NewChar; CollisionClone.Name = "CollisionClone"; CollisionClone.Massless = true
    CollisionPartClone = CollisionPart:Clone(); CollisionPartClone.Parent = NewChar; CollisionPartClone.Name = "CollisionPartClone"; CollisionPartClone.CanCollide = false; CollisionPartClone.Massless = true

    Connections.MainHandler = RunService.RenderStepped:Connect(function(dt)
        if not Character or not Humanoid or not RootPart or not Collision then return end

        if State.SpeedBoost and not State.Freecam and Humanoid.WalkSpeed ~= State.SpeedValue then Humanoid.WalkSpeed = State.SpeedValue end

        local IsFools = Floor == "Fools" or Floor == "OldHotel"
        local Drop = 0

        if State.WallPass then
            Globals.WallPassLinger = false
        elseif Globals.WallPassPrev then
            Globals.WallPassLinger = true
        elseif Globals.WallPassLinger and Humanoid.MoveDirection.Magnitude > 0 then
            Globals.WallPassLinger = false
        end
        Globals.WallPassPrev = State.WallPass and true or false
        local NoCol = State.WallPass or Globals.WallPassLinger == true

        if IsFools then
            local SpoofOffset = 0
            Globals.SpoofOffset = SpoofOffset
            Collision.Position = RootPart.Position + Vector3.new(0, SpoofOffset, 0)
            Collision.CanCollide = false
            if Floor == "Fools" and Collision:FindFirstChild("CollisionCrouch") then
                Collision.CollisionCrouch.CanCollide = false
                if CollisionClone and CollisionClone:FindFirstChild("CollisionCrouch") then CollisionClone.CollisionCrouch.CanCollide = false end
            end
            RootPart.CanCollide = not NoCol
        else
            Collision.CanCollide = false
            local CC = Collision:FindFirstChild("CollisionCrouch")
            if CC then CC.CanCollide = false end
            if CollisionClone and CollisionClone:FindFirstChild("CollisionCrouch") then
                local IsCrouch = Functions.IsCrouching()
                CollisionClone.CanCollide = not (NoCol or IsCrouch)
                CollisionClone.CollisionCrouch.CanCollide = not (NoCol or not IsCrouch)
            else
                RootPart.CanCollide = not NoCol
            end
        end

        if CollisionClone then
            CollisionClone.CollisionGroup = Collision.CollisionGroup
            local SrcCrouch = Collision:FindFirstChild("CollisionCrouch")
            local CloneCrouch = CollisionClone:FindFirstChild("CollisionCrouch")
            if SrcCrouch and CloneCrouch then CloneCrouch.CollisionGroup = SrcCrouch.CollisionGroup end
        end

        if State.WallPass then
            for _, Part in Character:GetChildren() do
                if Part:IsA("BasePart") and Part.CanCollide then Part.CanCollide = false end
            end
        end

        if not Globals.WallPassBody then
            Globals.WallPassBody = Instance.new("BodyVelocity")
            Globals.WallPassBody.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        end
        local WPCam = Workspace.CurrentCamera
        local WPActive = State.WallPass or Globals.WallPassLinger == true
        if WPActive and WPCam then
            if not Globals.WallPassY then
                Globals.WallPassY = RootPart.Position.Y
                Globals.WallPassPrevDrop = Drop
            end

            Globals.WallPassY = Globals.WallPassY - (Drop - Globals.WallPassPrevDrop)
            Globals.WallPassPrevDrop = Drop
            local Dir = Vector3.zero
            if State.WallPass then
                local Look = WPCam.CFrame.LookVector
                local FlyCam = Globals.Fly
                if FlyCam and FlyCam.Active then Look = CFrame.fromOrientation(FlyCam.Pitch, FlyCam.Yaw, 0).LookVector end
                local Flat = Vector3.new(Look.X, 0, Look.Z)
                if Flat.Magnitude > 0.01 then Dir = Flat.Unit * State.WallPassSpeed end
            end
            Globals.WallPassBody.MaxForce = State.WallPass and Vector3.new(9e9, 9e9, 9e9) or Vector3.new(0, 9e9, 0)
            Globals.WallPassBody.Velocity = Vector3.new(Dir.X, 0, Dir.Z)
            Globals.WallPassBody.Parent = RootPart
            local DY = Globals.WallPassY - RootPart.Position.Y
            if math.abs(DY) > 0.05 then RootPart.CFrame = RootPart.CFrame + Vector3.new(0, DY, 0) end
        else
            Globals.WallPassBody.Parent = nil
            Globals.WallPassY = nil
        end

        if State.RemoveFog then Lighting.FogEnd = 1e7 end
        if State.JumpPowerCustom then Functions.ApplyJumpPower() end

        local MG = Main_Game or Functions.GetMainGame()
if MG and type(MG) == "table" then
    if State.RemoveCameraShake then
        pcall(function() MG.csgo = CFrame.new() end)
    end
    if State.RemoveCameraBobbing then
        pcall(function() if MG.spring then MG.spring.Speed = 9e9 end end)
    end
end
end)

    if Connections.AutoReviveHandler then Connections.AutoReviveHandler:Disconnect() end
    Connections.AutoReviveHandler = LocalPlayer:GetAttributeChangedSignal("Alive"):Connect(function()
        if LocalPlayer:GetAttribute("Alive") == false and State.AutoRevive and (Floor == "Fools" or Floor == "OldHotel") then
            while LocalPlayer:GetAttribute("Alive") ~= true and State.AutoRevive do
                local R = RemotesFolder:FindFirstChild("Revive")
                if R then R:FireServer() end
                task.wait(0.5)
            end
        end
    end)

    if CanJumpConn then CanJumpConn:Disconnect() end
    if OldJump == nil then OldJump = NewChar:GetAttribute("CanJump") end
    Character:SetAttribute("CanJump", State.EnableCharacterJump and true or OldJump)


    CanJumpConn = NewChar:GetAttributeChangedSignal("CanJump"):Connect(function()
        if State.EnableCharacterJump and NewChar:GetAttribute("CanJump") ~= true then NewChar:SetAttribute("CanJump", true) end
    end)

    if Connections.NoDamageHook then Connections.NoDamageHook:Disconnect() end
    local Thresholds = { Screech = 5, Halt = 10, A90 = 5, Surge = 5 }
    local LastHealth = Humanoid.Health
    Connections.NoDamageHook = Humanoid.HealthChanged:Connect(function(NewHealth)
        if NewHealth >= LastHealth then LastHealth = NewHealth; return end
        local Delta = LastHealth - NewHealth; LastHealth = NewHealth
        local function Heal(Flag, Key)
            if Flag and Delta <= Thresholds[Key] and Humanoid.Health + Delta <= Humanoid.MaxHealth then
                Humanoid.Health = Humanoid.Health + Delta
            end
        end
        Heal(State.NoScreechDamage, "Screech")
        Heal(State.NoHaltDamage, "Halt")
        Heal(State.NoA90Damage, "A90")
        Heal(State.NoSurgeDamage, "Surge")
    end)
end

do
    local Ok, Err = pcall(Modules.ObjectHandler.Init, {
        State = State, Functions = Functions, Objects = Objects, Connections = Connections, ObjConns = ObjConns,
        Globals = Globals, ESP = ESP, FakePrompts = FakePrompts, Reg = Reg, RandStr = _RandStr,
        Entities = Entities, ItemNames = ItemNames, LockPromptNames = LockPromptNames,
        CurrentRooms = CurrentRooms, RemotesFolder = RemotesFolder, LocalPlayer = LocalPlayer,
        Workspace = Workspace, RunService = RunService,
        GetFloor = function() return Floor end,
        GetRootPart = function() return RootPart end,
    })
    if not Ok then
        for _, C in pairs(Connections) do
            pcall(function()
                if typeof(C) == "RBXScriptConnection" then C:Disconnect() elseif type(C) == "thread" then task.cancel(C) end
            end)
        end
        for _, G in ipairs(HubGuis) do pcall(function() G:Destroy() end) end
        pcall(function() ScreenGui:Destroy() end)
        return
    end
end

do
    local function GetRefs()
        return Character, Humanoid, RootPart, Collision, CollisionPart, CollisionClone, CollisionPartClone
    end
    local ModuleCtx = {
        State = State, Functions = Functions, Objects = Objects, Connections = Connections, Globals = Globals,
        Workspace = Workspace, RunService = RunService, LocalPlayer = LocalPlayer, RemotesFolder = RemotesFolder,
        GetFloor = function() return Floor end,
        GetRefs = GetRefs,
        GetMainGame = function() return Functions.GetMainGame() end,
    }
    for _, Name in ipairs({ "MinecartAutoDrive", "AutoDamseek" }) do
        local Ok, Err = pcall(Modules[Name].Init, ModuleCtx)
        if not Ok then
            for _, C in pairs(Connections) do
                pcall(function()
                    if typeof(C) == "RBXScriptConnection" then C:Disconnect() elseif type(C) == "thread" then task.cancel(C) end
                end)
            end
            for _, G in ipairs(HubGuis) do pcall(function() G:Destroy() end) end
            pcall(function() ScreenGui:Destroy() end)
            return
        end
    end
end

local QueueHead = 1

local function QueueObject(Object)
    if not AllowedNames[Object.Name] and Object.ClassName ~= "ProximityPrompt"
        and not ItemNames[Object.Name] and not Entities[Object.Name]
        and not Functions.IsChestVine(Object.Name) then return end
    if Object.Name == "Door" then table.insert(ObjectQueue, QueueHead, Object) else table.insert(ObjectQueue, Object) end
end

Connections.QueueHandler = RunService.RenderStepped:Connect(function()
    local T0 = os.clock()
    while QueueHead <= #ObjectQueue and os.clock() - T0 < 0.004 do
        local Obj = ObjectQueue[QueueHead]
        ObjectQueue[QueueHead] = false
        QueueHead += 1
        if Obj then task.spawn(pcall, Functions.HandleObject, Obj) end
    end
    if QueueHead > #ObjectQueue then table.clear(ObjectQueue); QueueHead = 1 end
end)

for _, Obj in Workspace:GetDescendants() do QueueObject(Obj) end
Connections.InstanceAdded = Workspace.DescendantAdded:Connect(QueueObject)

Connections.FakePromptHandler = ProximityPromptService.PromptTriggered:Connect(function(Object)
    if not Object:GetAttribute("FakePrompt") then return end

    local Prompt = Object
    if not Prompt.Parent then return end
    local IsLockPrompt = LockPromptNames[Object.Name]
        or (Object.Parent and Object.Parent:GetAttribute("Locked") == true)
        or (Object.Parent and Object.Parent.Parent and Object.Parent.Parent.Name == "Locker_Small_Locked" and Object.Name == "ActivateEventPrompt")
    if IsLockPrompt then
        if State.AutoInteractIgnore["Locks"] then return end
        local HasKey = false
        for _, K in KeyItems do if Functions.HasItem(K, true) then HasKey = true break end end
        for _, K in OffhandKeyItems do if Functions.HasItem(K) then HasKey = true break end end
        if not HasKey then return end
    end

    local PName = Prompt.Parent.Name
    if (PName == "CuttableVines" or PName == "Chest_Vine" or PName == "Cellar")
        and not Functions.HasItem("Shears", true) and not Functions.HasItem("Multitool", true) then return end
    if PName == "SkullLock" and not Functions.HasItem("SkeletonKey", true) then return end
    if (PName == "Lock1" or PName == "Lock2")
        and not Functions.HasItem("Lockpick", true) and not Functions.HasItem("Multitool", true) then return end
    if Functions.HasItem("Shears", true) and IsLockPrompt and PName ~= "CuttableVines" and PName ~= "Chest_Vine" and PName ~= "Cellar" then return end

    local Tool
    for _, N in ToolNames do Tool = Character:FindFirstChild(N) if Tool then break end end

    if Tool and table.find(AnimateToolNames, Tool.Name) and Globals.UseAnimation and Globals.UseAnimationBreak then
        Globals.UseAnimation:Stop()
        Globals.UseAnimationBreak:Stop()
        Globals.UseAnimationBreak:Play()
        if Tool.Name == "Shears" then Tool:WaitForChild("Handle"):WaitForChild("sound_prompt"):Play() end
    end

    local Drops = Workspace:FindFirstChild("Drops")
    local AnyTool = Character:FindFirstChildOfClass("Tool")
    local ToolData = AnyTool and ItemNames[AnyTool.Name]
    if Drops and AnyTool and ToolData and State.InfiniteItems and State.InfiniteItemsList[AnyTool.Name] then
        Drops.ChildAdded:Once(function(NewTool)
            local Prompt = NewTool:FindFirstChild("ModulePrompt")
            local RealPrompt = FakePrompts[Object]
            Functions.FirePrompt(Prompt)
            Functions.FirePrompt(RealPrompt)
        end)
        Character.ChildAdded:Once(function(NewTool)
            if NewTool.Name == "Shears" then NewTool:WaitForChild("Handle"):WaitForChild("sound_promptend"):Play() end
        end)
        RemotesFolder.DropItem:FireServer(AnyTool)
    else
        local RealPrompt = FakePrompts[Object]
        Functions.FirePrompt(RealPrompt)
    end
end)

Connections.EntityHandler = Workspace.ChildAdded:Connect(function(Entity)
    local Data = Entities[Entity.Name]; if not Data then return end
    local Tries = 0
    while not Entity.PrimaryPart and Tries < 50 do
        for _, C in Entity:GetChildren() do if C:IsA("BasePart") then Entity.PrimaryPart = C end end
        task.wait(0.1); Tries += 1
    end
    if not Entity.PrimaryPart then return end
    if NotifyEnabled then
        ESP:AddEntityAlert(Entity, I18N.Tr(Data.Alias))
    end

end)

task.spawn(function()
    local RStorage = game:GetService("ReplicatedStorage")
    local FloorReplicated = RStorage:FindFirstChild("FloorReplicated") or RStorage:WaitForChild("FloorReplicated", 120)
    if not FloorReplicated then return end
    local function HandleLate(Object)
        if Object.Name == "GlitchScreech" then
            ModuleRefs.GlitchScreech = Object
            if State.RemoveScreech then Object.Name = "GlitchScreech_Disabled" end
        end
        if Object.Name:find("Jumpscare") and Object:IsA("ModuleScript")
            and not Object.Name:find("Eyestalk") and not Object.Name:find("Groundskeeper")
            and not Object.Name:find("Monument") then
            Object:SetAttribute("OriginalName", Object.Name)
            if State.DisableEntityJumpscares then Object.Name = Object.Name .. "_Disabled" end
            table.insert(JumpscareModules, Object)
        end
    end
    for _, Obj in FloorReplicated:GetDescendants() do HandleLate(Obj) end
    Connections.FloorReplicatedHandler = FloorReplicated.DescendantAdded:Connect(HandleLate)
end)

Connections.RoomsHandler = task.spawn(function()
    local CR = CurrentRooms or Workspace:WaitForChild("CurrentRooms", 120); if not CR then return end
    local Conn = CR.ChildAdded:Connect(function(Room)
        local Raw = Room:GetAttribute("RawName")
        if not Raw or not string.find(Raw, "Eyestalk") then return end
        local PreviousNode = nil
        local function CreateEyestalkNode(WaypointPos)
            local NN = Instance.new("Part")
            NN.Size = Vector3.one; NN.Transparency = 1; NN.Parent = Globals.SeekNodesFolder
            NN.Anchored = true; NN.Position = WaypointPos; NN.CanCollide = false; NN.Name = "EyestalkNode"
            local PrevNode = PreviousNode or NN; PreviousNode = NN
            local Beam = Instance.new("Beam")
            Beam.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, State.ShowEyestalkPathColor), ColorSequenceKeypoint.new(1, State.ShowEyestalkPathColor) })
            Beam.FaceCamera = true; Beam.Width0 = 0.2; Beam.Width1 = 0.2; Beam.Brightness = 10
            Beam.LightInfluence = 0; Beam.LightEmission = 0; Beam.Enabled = true
            local Vis = State.ShowEyestalkPath and 0 or 1
            Beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, Vis), NumberSequenceKeypoint.new(1, Vis) })
            Beam.Parent = Globals.SeekNodesFolder
            local A0 = Instance.new("Attachment", NN); local A1 = Instance.new("Attachment", PrevNode)
            Beam.Attachment0 = A0; Beam.Attachment1 = A1
            table.insert(Objects.EyestalkHighlights, Beam)
        end
        task.spawn(function()
            local Entrance = Room:WaitForChild("RoomEntrance", 30); local Exit = Room:WaitForChild("RoomExit", 30)
            if not Entrance or not Exit or not RootPart then return end
            while not Room:GetAttribute("PathFound") do
                if not Room.Parent then return end
                if State.ShowEyestalkPath then
                    local Ok, EyePath = pcall(function()
                        local P = game:GetService("PathfindingService"):CreatePath({ AgentCanJump=false, AgentCanClimb=false, WaypointSpacing=2, AgentRadius=1, AgentHeight=1 })
                        P:ComputeAsync(RootPart.Position, Exit.Position); return P
                    end)
                    if Ok and EyePath and EyePath.Status == Enum.PathStatus.Success then
                        Room:SetAttribute("PathFound", true)
                        for _, WP in EyePath:GetWaypoints() do CreateEyestalkNode(WP.Position); task.wait() end
                        break
                    end
                end
                task.wait(0.25)
            end
        end)
    end)
    ObjConns[Conn] = true
end)

Connections.BypassHandler = RunService.Heartbeat:Connect(function()
    if not Character or not RootPart or not Collision then return end
    local IsEyes = Workspace:FindFirstChild("Eyes") ~= nil
    local IsLookman = Workspace:FindFirstChild("Lookman") ~= nil
    local IsBackdoorLookman = Workspace:FindFirstChild("BackdoorLookman") ~= nil
    local Motor = GetRemote("MotorReplication")
    if ((State.BypassEyes and IsEyes) or (State.BypassLookman and (IsLookman or IsBackdoorLookman))) and Motor then
        if Floor == "Fools" or Floor == "OldHotel" then Motor:FireServer(0, 65, 0, false)
        else Motor:FireServer(-650) end
    end
    local CrouchRemote = GetRemote("Crouch")
    if CrouchRemote and tick() - LastCrouchFire > 0.1 then
        local Forced = Functions.IsCrouchForced()
        if Forced then
            Globals.LastForcedCrouch = tick()
        elseif tick() - (Globals.LastForcedCrouch or 0) > 0.5 then
            Globals.RealCrouch = Functions.IsCrouching() == true
        end
        local IsCrouch = Forced or Globals.RealCrouch == true
        pcall(function() CrouchRemote:FireServer(IsCrouch, true) end)
        LastCrouchFire = tick()
    end
end)

task.spawn(function()
    local PS = LocalPlayer:WaitForChild("PlayerScripts", 30); if not PS then return end
    local PM = PS:WaitForChild("PlayerModule", 30); if not PM then return end
    if not Functions.CheckCompatability({"require"}) then return end
    local Ok, Controls = pcall(function() return require(PM):GetControls() end)
    if not Ok or not Controls then return end
    local Original = Controls.GetMoveVector
    local OriginalMove = Controls.moveFunction
    Globals.OriginalGetMoveVector = Original
    Globals.OriginalMoveFunction = OriginalMove
    Globals.Controls = Controls

    local function Filter(Mode, Vec)
        for _, F in ipairs(Globals.MoveFilters) do
            local Done, R = pcall(F.Fn, Mode, Vec)
            if Done and typeof(R) == "Vector3" then return R end
        end
        return Vec
    end

    local function Hooked(...)
        return Filter("get", Original(...))
    end
    Controls.GetMoveVector = Hooked

    local function Gate(Player, Vec, CamRel, ...)
        return OriginalMove(Player, Filter("move", Vec), CamRel, ...)
    end

    Globals.MoveHooked = type(OriginalMove) == "function"
    if Globals.MoveHooked then Controls.moveFunction = Gate end
    Globals.SetMoveGate = function(On)
        if On and type(OriginalMove) == "function" and Controls.moveFunction ~= Gate then Controls.moveFunction = Gate end
    end
    Globals.UnhookMove = function()
        if Controls.GetMoveVector == Hooked then Controls.GetMoveVector = Original end
        if type(OriginalMove) == "function" and Controls.moveFunction == Gate then Controls.moveFunction = OriginalMove end
        Globals.MoveHooked = false
    end
end)

if Functions.CheckCompatability({"hookmetamethod"}) then
    task.spawn(function()
        local ok = pcall(function()
            local oldHook
            oldHook = hookmetamethod(game, "__namecall", newcclosure(function(Self, ...)
                if getnamecallmethod() == "FireServer" then
                    local Ok, N = pcall(function() return Self.Name end)
                    if Ok then
                        if State.AutoHeartbeatMinigame and (N == "ClutchHeartbeat" or N == "HideMonster") then return end
                        if N == "Crouch" and not (type(checkcaller) == "function" and checkcaller()) then
                            local Wanted = ...
                            Globals.RealCrouch = Wanted == true
                            if Wanted ~= true and Functions.IsCrouchForced() then
                                return oldHook(Self, true, select(2, ...))
                            end
                        end
                    end
                end
                return oldHook(Self, ...)
            end))
        end)
    end)
end

for _, Object in Lighting:GetChildren() do
    if Object:IsA("Atmosphere") then
        if not Object:GetAttribute("Density_Old") then Object:SetAttribute("Density_Old", Object.Density) end
        table.insert(FogInstances, Object)
    end
end
Connections.FogHandler2 = Lighting.DescendantAdded:Connect(function(Object)
    if not Object:IsA("Atmosphere") then return end
    Object:SetAttribute("Density_Old", Object.Density)
    if State.RemoveFog then Object.Density = 0 end
    table.insert(FogInstances, Object)
end)

Connections.FogHandler = Lighting:GetPropertyChangedSignal("FogEnd"):Connect(function()
    if Lighting.FogEnd ~= 10000000 then OldFog = Lighting.FogEnd end
    if State.RemoveFog then Lighting.FogEnd = 10000000 end
end)
local LastAmbient = Lighting.Ambient
Connections.AmbientSetup = LocalPlayer:GetAttributeChangedSignal("CurrentRoom"):Connect(function()
    local CR = CurrentRooms:FindFirstChild(tostring(LocalPlayer:GetAttribute("CurrentRoom")))
    if CR then local RA = CR:GetAttribute("Ambient"); if RA and type(RA) == "Color3" then LastAmbient = RA end end
end)
local AmbientApplied, SavedOutdoor, NVCurrent = false, nil, nil
Connections.AmbientHandler = RunService.RenderStepped:Connect(function()
    if State.Ambient then
        if not AmbientApplied then
            AmbientApplied = true
            SavedOutdoor = Lighting.OutdoorAmbient
            NVCurrent = Lighting.Ambient
        end
        NVCurrent = NVCurrent:Lerp(State.AmbientColor, 0.15)
        Lighting.Ambient = NVCurrent; Lighting.OutdoorAmbient = NVCurrent
    elseif AmbientApplied then

        AmbientApplied = false
        Lighting.Ambient = LastAmbient
        if SavedOutdoor then Lighting.OutdoorAmbient = SavedOutdoor end
    end
end)

Connections.Cleaner = RunService.Heartbeat:Connect(function()
    if tick() - LastClean < 0.5 then return end
    LastClean = tick()
    for _, Array in Objects do
        local I = #Array
        while I >= 1 do
            local O = Array[I]
            if not O or not O:IsDescendantOf(Workspace) then
                table.remove(Array, I)
                RoomESP[O] = nil
            end
            I -= 1
        end
    end
    local I2 = #DoorReachTargets
    while I2 >= 1 do
        local O = DoorReachTargets[I2]
        if not O or not O:IsDescendantOf(Workspace) then
            table.remove(DoorReachTargets, I2)
            DoorReachState.Watched[O] = nil
        end
        I2 -= 1
    end
end)

local LastPromptFix = tick()
Connections.PromptFixer = RunService.Heartbeat:Connect(function()
    if tick() - LastPromptFix <= 0.5 then return end
    LastPromptFix = tick()
    for _, Prompt in Objects.Prompts do
        if Prompt and Prompt.Parent and Prompt:HasTag("DisableWhenEnabledOnClient") then
            pcall(function() Prompt:RemoveTag("DisableWhenEnabledOnClient") end)
        end
    end
end)

local function SetupPlayerESP(Player)
    if Player == LocalPlayer then return end
    if Player.Character and State.PlayerESP then
        Functions.AddESP({ Object = Player.Character, Text = Player.Name, Color = State.PlayerColor })
    end
    local CharConn = Player.CharacterAdded:Connect(function(NewChar)
        if State.PlayerESP then Functions.AddESP({ Object = NewChar, Text = Player.Name, Color = State.PlayerColor }) end
    end)
    ObjConns[CharConn] = true
end
for _, P in Services.Players:GetPlayers() do SetupPlayerESP(P) end
Connections.PlayerAdded = Services.Players.PlayerAdded:Connect(SetupPlayerESP)

if LocalPlayer.Character then task.spawn(function() Functions.HandleCharacter(LocalPlayer.Character) end) end
Connections.CharacterAdded = LocalPlayer.CharacterAdded:Connect(function(NewChar) task.wait(0.5); Functions.HandleCharacter(NewChar) end)

function Functions.Unload()
    pcall(Functions.UnloadGraphics)
    for _, Mod in pairs(Modules) do if type(Mod.Cleanup) == "function" then pcall(Mod.Cleanup) end end
    pcall(Functions.SetFreecam, false, true)
    pcall(SwapDamageRemotes, { "Screech", "Shade", "A90", "Surge" }, false)
    table.clear(DoorReachTargets)
    for C in pairs(ObjConns) do pcall(function() C:Disconnect() end) end
    DoorReachEnabled = false
    for _, C in pairs(Connections) do
        pcall(function()
            if typeof(C) == "RBXScriptConnection" then C:Disconnect()
            elseif type(C) == "thread" then task.cancel(C) end
        end)
    end
    for _, Prompt in Objects.Prompts do
        pcall(function()
            if FakePrompts[Prompt] then
                FakePrompts[Prompt].Parent = Prompt.Parent
                Prompt:Destroy()
            end
            if Prompt.Parent then
                Prompt.HoldDuration = Prompt:GetAttribute("HoldDuration_Old") or Prompt.HoldDuration
                Prompt.MaxActivationDistance = Prompt:GetAttribute("MaxActivationDistance_Old") or Prompt.MaxActivationDistance
            end
        end)
    end
    pcall(function() RunService:UnbindFromRenderStep("DoorsForceFOV") end)
    pcall(function() RunService:UnbindFromRenderStep("DoorsThirdPerson") end)
    State.ThirdPerson = false
    State.WallPass = false
    pcall(function() Functions.SetCharFly(false) end)
    pcall(function() if Globals.WallPassBody then Globals.WallPassBody:Destroy() end end)
    Globals.AutoDamCancel = true
    pcall(function() ScreenGui:Destroy() end)
    pcall(function()
    if Globals.SeekNodesFolder then Globals.SeekNodesFolder:Destroy() end
    if Globals.RoomsNodesFolder then Globals.RoomsNodesFolder:Destroy() end
    if Globals.OriginalGetMoveVector and Functions.CheckCompatability({"require"}) then
        local PS = LocalPlayer:FindFirstChild("PlayerScripts")
        local PM = PS and PS:FindFirstChild("PlayerModule")
        if PM then
            local Ok, Controls = pcall(function() return require(PM):GetControls() end)
            if Ok and Controls then
                Controls.GetMoveVector = Globals.OriginalGetMoveVector
                if Globals.UnhookMove then Globals.UnhookMove() end
                Globals.MoveHooked = false
            end
        end
    end
end)
end

pcall(function() RunService:UnbindFromRenderStep("DoorsForceFOV") end)
RunService:BindToRenderStep("DoorsForceFOV", Enum.RenderPriority.Camera.Value + 1, function()
    local cam = Workspace.CurrentCamera
    if not cam or not State.FOVEnabled then return end
    local target = State.FieldOfView
    if math.abs(cam.FieldOfView - target) > 0.01 then
        cam.FieldOfView = target
    end
end)

do
    local TPParts, TPChar, TPWasOn = {}, nil, false
    local RayParams = RaycastParams.new()
    RayParams.FilterType = Enum.RaycastFilterType.Exclude

    function Functions.RefreshThirdPersonParts()
        table.clear(TPParts)
        TPChar = Character
        if not Character then return end
        for _, O in Character:GetDescendants() do
            if O:IsA("Accessory") and O:FindFirstChild("Handle") then table.insert(TPParts, O.Handle) end
        end
        local Head = Character:FindFirstChild("Head")
        if Head then table.insert(TPParts, Head) end
    end

    pcall(function() RunService:UnbindFromRenderStep("DoorsThirdPerson") end)
    RunService:BindToRenderStep("DoorsThirdPerson", Enum.RenderPriority.Camera.Value + 2, function()
        local Cam = Workspace.CurrentCamera
        if not Cam or not Character then return end
        if TPChar ~= Character then Functions.RefreshThirdPersonParts() end

        if State.ThirdPerson then
            local Offset = CFrame.new(State.ThirdPersonX, State.ThirdPersonY, State.ThirdPersonZ)
            local Moved = false
            if State.ThirdPersonWallCheck then
                RayParams.FilterDescendantsInstances = { Character }
                local Dir = (Cam.CFrame * Offset).Position - Cam.CFrame.Position
                if Dir.Magnitude > 0.01 then
                    local Hit = Workspace:Spherecast(Cam.CFrame.Position, 0.2, Dir, RayParams)
                    if Hit and Hit.Instance.CanCollide then
                        local NewPos = Cam.CFrame.Position + Dir.Unit * Hit.Distance
                        Cam.CFrame = CFrame.new(NewPos, NewPos + Cam.CFrame.LookVector)
                        Moved = true
                    end
                end
            end
            if not Moved then Cam.CFrame = Cam.CFrame * Offset end
            TPWasOn = true
            for _, P in TPParts do
                if P.Parent then P.Transparency = 0; P.LocalTransparencyModifier = 0 end
            end
        elseif TPWasOn then
            TPWasOn = false
            for _, P in TPParts do
                if P.Parent then P.Transparency = 1; P.LocalTransparencyModifier = 1 end
            end
        end
    end)
end

task.spawn(function()
    task.wait(1)
    Globals.MuteNotify = true
    for _, Apply in PendingApply do
        pcall(Apply)
        task.wait()
    end
    table.clear(PendingApply)
    Globals.MuteNotify = false
end)

local LoadTime = math.floor((tick() - LoadStart) * 1000) / 1000
Functions.Notify("✅ hyperos_2.0 Hub đã load", ("Thời gian: %ss"):format(LoadTime), "success")
task.spawn(function()
    local Team = {
        { "@hyperos_2.0", "Người làm script" },
        { "@cgcommandx", "Hỗ trợ" },
        { "@T4T", "Hỗ trợ" },
    }
    task.wait(1.5)
    for _, M in ipairs(Team) do
        while Globals.MuteNotify do task.wait(0.2) end
        Functions.Notify(M[1], M[2], "info")
        task.wait(1)
    end
end)
return ESP
