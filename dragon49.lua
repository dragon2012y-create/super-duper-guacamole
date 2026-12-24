--==================================================
-- LIQUID GLASS UI  |  UI อย่างเดียว (ยังไม่มีฟังก์ชันจริง)
--  - รันแล้ว UI จะยังไม่ขึ้น
--  - มือถือ: แตะ 3 นิ้วพร้อมกัน 2 ครั้ง เพื่อเปิด/ปิด (ใช้ได้ตอนกำลังเดินด้วย)
--  - คอม: กด RightControl เพื่อเปิด/ปิด
--  - ลากหน้าต่างได้ที่แถบด้านบน (ตรงชื่อ / พื้นที่ว่างข้างบน)
--==================================================

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")
local CoreGui          = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

-- ชื่อที่โชว์มุมซ้ายบน (แก้ได้)
local HUB_TITLE = "DRAGON HUB"

local GUI_NAME = "LiquidGlassUI"

--------------------------------------------------
-- ลบของเก่าที่อาจรันค้างอยู่
--------------------------------------------------
local parentGui = (gethui and gethui()) or CoreGui
pcall(function()
    for _, n in ipairs({ GUI_NAME, GUI_NAME .. "_Cursor", GUI_NAME .. "_Key", GUI_NAME .. "_Notify", "DragonHubUI", "DragonHubUI_Cursor" }) do
        local old = parentGui:FindFirstChild(n)
        if old then old:Destroy() end
    end
end)
if getgenv and getgenv().LiquidGlassCleanup then
    pcall(getgenv().LiquidGlassCleanup)
end
if getgenv and getgenv().DragonHubCleanup then
    pcall(getgenv().DragonHubCleanup)
end

local connections = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(connections, c)
    return c
end

--------------------------------------------------
-- สี / ขนาด
--------------------------------------------------
local C = {
    Glass  = Color3.fromRGB(16, 16, 16),
    Side   = Color3.fromRGB(6, 6, 6),
    Card   = Color3.fromRGB(44, 44, 44),
    Text   = Color3.fromRGB(245, 245, 245),
    Sub    = Color3.fromRGB(158, 158, 158),
    Accent = Color3.fromRGB(176, 176, 176),
    Green  = Color3.fromRGB(240, 240, 240),
    Off    = Color3.fromRGB(62, 62, 62),
}
local W, H = 806, 532
local SIDEBAR_W = 178
local WHITE = Color3.new(1, 1, 1)

local function new(class, props, children)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    for _, ch in ipairs(children or {}) do ch.Parent = o end
    return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end

-- เส้นขอบกระจก (สว่างมุมซ้ายบน จางไปทางอื่น)
local function glassStroke(parent, alpha)
    alpha = alpha or 0.55
    local st = new("UIStroke", {
        Color = WHITE, Thickness = 1, Transparency = 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent,
    })
    new("UIGradient", {
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, alpha),
            NumberSequenceKeypoint.new(0.5, 0.92),
            NumberSequenceKeypoint.new(1, math.min(alpha + 0.2, 0.97)),
        }),
        Parent = st,
    })
    return st
end

local function label(parent, txt, x, y, w, h, size, color, font, align)
    return new("TextLabel", {
        Text = txt, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, Font = font or Enum.Font.GothamMedium,
        TextSize = size, TextColor3 = color or C.Text,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center, Parent = parent,
    })
end

local function button(parent, x, y, w, h)
    return new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Parent = parent,
    })
end

-- เอฟเฟกต์ตอนกด: ยุบลงนิด ๆ แล้วเด้งกลับนุ่ม ๆ
local function pressFx(b, amt)
    amt = amt or 0.94
    local sc = new("UIScale", { Parent = b })
    local down
    connect(b.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.Touch then
            down = i
            TweenService:Create(sc, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                { Scale = amt }):Play()
        end
    end)
    connect(UserInputService.InputEnded, function(i)
        if down and (i == down or i.UserInputType == Enum.UserInputType.MouseButton1) then
            down = nil
            TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Scale = 1 }):Play()
        end
    end)
end

local function glassCard(parent, x, y, w, h, r)
    local f = new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = C.Card, BackgroundTransparency = 0.55,
        BorderSizePixel = 0, Parent = parent,
    }, { corner(r or 14) })
    glassStroke(f, 0.6)
    return f
end

--------------------------------------------------
-- ScreenGui + หน้าต่างหลัก
--------------------------------------------------
local ScreenGui = new("ScreenGui", {
    Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, ScreenGui) end
ScreenGui.Parent = parentGui

local Main = new("CanvasGroup", {
    Name = "Main", Size = UDim2.fromOffset(W, H),
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = C.Glass, BackgroundTransparency = 0.12, GroupTransparency = 1,
    BorderSizePixel = 0, ClipsDescendants = true,
    Active = true,                         -- กลืนการสัมผัสทั้งหน้าต่าง: แตะ/ลาก UI แล้วหน้าเกม (กล้อง/จอยเดิน) ไม่ขยับตาม
    Visible = false,                       -- รันแล้วยังไม่ขึ้น
    Parent = ScreenGui,
}, { corner(22) })
glassStroke(Main, 0.4)

-- แสงสะท้อนบนกระจก
new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0,
    Parent = Main,
}, {
    new("UIGradient", {
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.92),
            NumberSequenceKeypoint.new(0.45, 1),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }),
})

-- ปรับขนาดให้พอดีจอ (มือถือ)
local Scale = new("UIScale", { Parent = Main })
local baseScale, popScale, userScale = 1, 1, 1
local function applyScale() Scale.Scale = baseScale * popScale * userScale end
local function setUserScale(v) userScale = v applyScale() end
local KeyState = { Unlocked = false }   -- ใส่คีย์ถูกแล้วถึงจะเปิด UI หลักได้
local UIState = { Locked = false }      -- ล็อก UI = ห้ามลากหน้าต่าง
local SelfMove = { Run = false, Fly = false }   -- ตอนวิ่งเร็ว/บิน ให้กันโปรดีดไม่ไปรีเซ็ตความเร็ว
local FlyRestore = function() end
local NoclipRestore = function() end
local SpeedRestore = function() end       -- คืนความเร็วเดิมตอนปิดสคริปต์
local AFRestore = function() end         -- คืนค่าการชนของผู้เล่นอื่น (ตั้งค่าตอนสร้างระบบกันโปรดีด)
local ShakeRestore = function() end         -- ปลดระบบกันสั่น (ตั้งค่าตอนสร้างการ์ดกันสั่น)
local CamRestore = function() end        -- คืนค่ากล้องเดิม (ตั้งค่าตอนสร้างระบบปลดล็อคมุมมอง)
local function updateScale()
    local vp = workspace.CurrentCamera.ViewportSize
    baseScale = math.clamp(math.min((vp.X - 30) / W, (vp.Y - 30) / H), 0.4, 1.3)
    applyScale()
end
updateScale()
-- ตัวช่วยให้ tween สเกลตอนเปิด/ปิดได้
local popV = new("NumberValue", { Value = 1, Parent = ScreenGui })
connect(popV.Changed, function(v) popScale = v applyScale() end)
connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), updateScale)

-- พื้นที่สำหรับลาก (ด้านบน)
local DragBar = new("Frame", {
    Size = UDim2.fromOffset(W, 92), BackgroundTransparency = 1, Parent = Main,
})

--------------------------------------------------
-- รูปพื้นหลัง (โหลดจากลิงก์)
-- ปรับความชัด/ปิดได้ในการ์ด "Background" ที่หน้า Home
--------------------------------------------------
-- รูปพื้นหลังโหลดจากลิงก์นี้ (ไม่ได้ฝังรูปไว้ในสคริปต์แล้ว)
local BG_URL = "https://raw.githubusercontent.com/dragon2012y-create/effective-octo-guacamole/refs/heads/main/7555c3dcb7a6b6a79ae225faf9b39d25.jpg"
-- ถ้ามีรูปที่อัปโหลดบน Roblox อยู่แล้ว ใส่ "rbxassetid://เลขไอดี" ตรงนี้ (จะใช้แทนลิงก์)
local BG_ASSET_ID = ""
local BG_FILE = "dragonhub_bg_boy.jpg"

-- ดึงไฟล์จากลิงก์ (ลองหลายวิธี เผื่อ executor ไม่เหมือนกัน)
local function downloadImage(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and #body > 1000 then return body end

    local req = (syn and syn.request) or http_request or request
        or (http and http.request) or (fluxus and fluxus.request)
    if req then
        local ok2, res = pcall(req, { Url = url, Method = "GET" })
        if ok2 and res and res.Body and #res.Body > 1000 then return res.Body end
    end
    return nil
end

local function loadBgAsset()
    if BG_ASSET_ID ~= "" then return BG_ASSET_ID end
    local getAsset = getcustomasset or getsynasset
    if not (writefile and getAsset) then return nil end   -- executor ไม่รองรับ

    -- เคยโหลดไว้แล้วก็ใช้ไฟล์เดิม (เปิดครั้งต่อไปไวขึ้น ไม่ต้องโหลดซ้ำ)
    local cached = false
    if isfile then
        local okc, has = pcall(isfile, BG_FILE)
        cached = okc and has == true
    end
    if not cached then
        local body = downloadImage(BG_URL)
        if not body then return nil end
        local okw = pcall(writefile, BG_FILE, body)
        if not okw then return nil end
    end

    local ok, res = pcall(getAsset, BG_FILE)
    return ok and res or nil
end

local BG = { Enabled = true, Opacity = 0.6, Ready = false, Listeners = {} }
-- ให้หลายที่ (โลโก้ / วงกลมหน้าใส่คีย์) ใช้รูปเดียวกันได้ ถ้ารูปมาแล้วจะเรียกทันที
function BG.Subscribe(fn)
    if BG.Asset then fn(BG.Asset) end
    table.insert(BG.Listeners, fn)
end

local BgImg = new("ImageLabel", {
    Name = "Background", Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
    ScaleType = Enum.ScaleType.Crop, ZIndex = 0, Visible = false,
    -- รูปพื้นขาว เลยหรี่สีลงให้ตัวหนังสืออ่านง่าย
    ImageColor3 = Color3.fromRGB(95, 95, 95), Parent = Main,
})

function BG.Apply()
    BgImg.Visible = BG.Enabled and BG.Ready
    BgImg.ImageTransparency = 1 - BG.Opacity
end

task.spawn(function()
    local asset = loadBgAsset()
    if asset then
        BgImg.Image = asset
        BG.Ready = true
        BG.Asset = asset
        for _, fn in ipairs(BG.Listeners) do pcall(fn, asset) end   -- ให้โลโก้/วงกลมใช้รูปเดียวกัน
    end
    BG.Apply()
end)

--------------------------------------------------
-- แถบซ้าย
--------------------------------------------------
local Sidebar = new("Frame", {
    Size = UDim2.fromOffset(SIDEBAR_W, H), BackgroundColor3 = C.Side,
    BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = Main,
})
new("Frame", {
    Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0),
    BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, Parent = Sidebar,
})
-- รูปโลโก้ค่าย (สี่เหลี่ยมมุมโค้ง) โหลดจากลิงก์เดียวกับพื้นหลัง
local LogoImg = new("ImageLabel", {
    Name = "Logo", Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(14, 22),
    BackgroundColor3 = Color3.fromRGB(14, 14, 14), BorderSizePixel = 0,
    ScaleType = Enum.ScaleType.Crop, Image = "", Parent = Sidebar,
}, { corner(10) })
new("UIStroke", { Color = WHITE, Transparency = 0.8, Thickness = 1, Parent = LogoImg })
BG.Subscribe(function(a) LogoImg.Image = a end)

-- ชื่อ ย่อให้พอดีกับพื้นที่ข้างโลโก้
local TitleLb = label(Sidebar, HUB_TITLE, 68, 26, 102, 38, 24, C.Text, Enum.Font.GothamBold)
TitleLb.TextScaled = true
new("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 8, Parent = TitleLb })

-- จุด แดง / เหลือง / เขียว มุมล่างซ้าย (ตกแต่งอย่างเดียว)
for i, col in ipairs({
    Color3.fromRGB(255, 95, 87),    -- แดง
    Color3.fromRGB(254, 188, 46),   -- เหลือง
    Color3.fromRGB(40, 200, 64),    -- เขียว
}) do
    new("Frame", {
        Name = "Dot" .. i, Size = UDim2.fromOffset(14, 14),
        Position = UDim2.fromOffset(20 + (i - 1) * 22, H - 32),
        BackgroundColor3 = col, BorderSizePixel = 0, Parent = Sidebar,
    }, { corner(7) })
end

local NAV = {
    { key = "home",     name = "หน้าหลัก",   icon = "🏠" },
    { key = "settings", name = "การตั้งค่า", icon = "⚙️" },
}
local navItems = {}

--------------------------------------------------
-- ส่วนหัวด้านขวา: ปุ่มหน้าต่าง
--------------------------------------------------
-- เปิด/ปิดแบบนุ่ม ๆ: เฟด + ไถลขึ้นเล็กน้อย
local shown = false
local animating, restPos = false, nil
local openTweens = {}
local function cancelTweens()
    for _, t in ipairs(openTweens) do t:Cancel() end
    openTweens = {}
end
local function setShown(v)
    if v == shown then return end
    shown = v
    -- ถ้ากดสลับรัว ๆ ระหว่างแอนิเมชันยังเล่นอยู่ ให้ใช้ตำแหน่งหยุดเดิม (กันตำแหน่งเลื่อนหนี)
    local target
    if animating then
        target = restPos
    else
        target = Main.Position
        restPos = target
    end
    cancelTweens()
    animating = true
    if v then
        -- เปิดทันที ไม่มีแอนิเมชัน (ไวที่สุด)
        Main.Position = target
        Main.GroupTransparency = 0
        popV.Value = 1
        Main.Visible = true
        animating = false
    else
        local ti = TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        local t1 = TweenService:Create(Main, ti, {
            GroupTransparency = 1, Position = target + UDim2.fromOffset(0, 50) })
        local t2 = TweenService:Create(popV, ti, { Value = 0.92 })
        openTweens = { t1, t2 }
        t1.Completed:Connect(function(state)
            if state == Enum.PlaybackState.Completed and not shown then
                Main.Visible = false
                Main.Position = target
                popV.Value = 1
                animating = false
            end
        end)
        t1:Play() t2:Play()
    end
end
local function hide() setShown(false) end

local function winBtn(txt, cx, onClick)
    local b = new("TextButton", {
        Text = txt, Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = C.Sub,
        BackgroundTransparency = 1, AutoButtonColor = false,
        Position = UDim2.fromOffset(cx - 14, 8), Size = UDim2.fromOffset(28, 24), Parent = Main,
    })
    if onClick then connect(b.MouseButton1Click, onClick) end
    pressFx(b, 0.85)
    return b
end
winBtn("×", 785, hide)

--------------------------------------------------
-- ชิ้นส่วนที่ใช้ซ้ำ: สวิตช์ / สไลเดอร์
--------------------------------------------------
-- แถบสีรุ้ง (ใช้กับสไลเดอร์เลือกสี)
local RAINBOW = (function()
    local k = {}
    for i = 0, 6 do
        table.insert(k, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
    end
    return ColorSequence.new(k)
end)()

-- ช่องติ๊กถูก (แทนสวิตช์เลื่อน): ปิด = กรอบว่าง / เปิด = พื้นขาวมีเครื่องหมายถูก
-- ใช้ชื่อฟังก์ชันและค่าที่คืนเหมือนเดิมทุกอย่าง (Button / Set / Get) การ์ดอื่นเลยไม่ต้องแก้
local CHECK_ON  = Color3.fromRGB(238, 238, 242)
local CHECK_OFF = Color3.fromRGB(34, 34, 38)
local CHECK_INK = Color3.fromRGB(16, 16, 18)
local function makeToggle(parent, x, y, default, cb)
    -- กล่อง 26x26 ชิดขอบขวาเท่าเดิม (สวิตช์เก่ากว้าง 40) และกึ่งกลางแนวตั้งเท่าเดิม (สูง 22)
    local t = new("TextButton", {
        Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        Position = UDim2.fromOffset(x + 14, y - 2), Size = UDim2.fromOffset(26, 26),
        BackgroundColor3 = default and CHECK_ON or CHECK_OFF,
        BackgroundTransparency = default and 0 or 0.35, Parent = parent,
    }, { corner(8) })
    local stroke = new("UIStroke", {
        Color = default and CHECK_ON or Color3.fromRGB(150, 150, 158), Thickness = 1.6, Parent = t,
    })

    -- เครื่องหมายถูก วาดจากแท่งสี่เหลี่ยม 2 อัน (ไม่ใช้ตัวอักษร จะได้ไม่เป็นกล่องว่างในบางเครื่อง)
    local tick = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = t,
    })
    local tickScale = new("UIScale", { Scale = default and 1 or 0, Parent = tick })
    local function arm(cx, cy, len, rot)
        return new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
            Size = UDim2.fromOffset(len, 3.2), Rotation = rot, BackgroundColor3 = CHECK_INK,
            BorderSizePixel = 0, Parent = tick,
        }, { corner(2) })
    end
    arm(8.6, 15.2, 7.4, 48)       -- ขาสั้นของเครื่องหมายถูก
    arm(15.6, 12.7, 14.2, -46)    -- ขายาว

    -- พื้นที่กดทั้งแถว (โปร่งใส) แตะตรงไหนของแถวก็สลับทันที ไม่ต้องเล็งที่ช่องเล็ก ๆ
    local rowW = parent.Size.X.Offset > 0 and parent.Size.X.Offset or 280
    local hit = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.fromOffset(rowW, 36), Position = UDim2.fromOffset(0, y - 7),
        ZIndex = 5, Parent = parent,
    })
    local pressPos, pressT
    local tsc = new("UIScale", { Parent = t })
    connect(hit.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        TweenService:Create(tsc, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = 0.88 }):Play()
    end)
    local function tRelease()
        TweenService:Create(tsc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            { Scale = 1 }):Play()
    end
    connect(hit.InputEnded, tRelease)
    connect(hit.MouseLeave, tRelease)

    local v = default
    local function set(nv)
        v = nv
        local ti = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        TweenService:Create(t, ti, {
            BackgroundColor3 = v and CHECK_ON or CHECK_OFF,
            BackgroundTransparency = v and 0 or 0.35,
        }):Play()
        TweenService:Create(stroke, ti, {
            Color = v and CHECK_ON or Color3.fromRGB(150, 150, 158),
        }):Play()
        TweenService:Create(tickScale,
            v and TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out) or ti,
            { Scale = v and 1 or 0 }):Play()
        if cb then cb(v) end
    end
    -- สลับเฉพาะตอน "แตะ" (นิ้วลงแล้วยกขึ้นที่เดิม) เลื่อน/ลากผ่านไม่ติด
    connect(hit.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        pressPos = Vector2.new(i.Position.X, i.Position.Y)
        pressT = os.clock()
    end)
    connect(hit.Activated, function(i)
        -- ถ้านิ้วลากไกลจากจุดที่กดลง (เลื่อน/ลาก) ไม่ถือว่าเป็นการแตะ
        if pressPos and i and i.Position then
            local moved = (Vector2.new(i.Position.X, i.Position.Y) - pressPos).Magnitude
            if moved > 14 then pressPos = nil return end
        end
        pressPos = nil
        set(not v)
    end)
    return { Button = t, Set = set, Get = function() return v end }
end

local function makeSlider(parent, x, y, w, init, onChange, rainbowBar)
    local track = new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 6),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = parent,
    }, { corner(3) })
    local fill = new("Frame", {
        Size = UDim2.fromScale(init, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track,
    }, {
        corner(3),
        new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(120, 120, 120), Color3.fromRGB(240, 240, 240)) }),
    })
    if rainbowBar then
        track.BackgroundTransparency = 0
        track.Size = UDim2.fromOffset(w, 8)
        new("UIGradient", { Color = RAINBOW, Parent = track })
        fill.Visible = false
    end
    local knob = new("Frame", {
        Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(init, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track,
    }, { corner(8) })
    local hit = new("TextButton", {
        Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 16, 0, 28),
        Position = UDim2.fromOffset(-8, -11), Parent = track,
    })
    local active, gx, gw
    local function setA(a)
        a = math.clamp(a, 0, 1)
        fill.Size = UDim2.fromScale(a, 1)
        knob.Position = UDim2.fromScale(a, 0.5)
        if onChange then onChange(a) end
    end
    local function fromX(px)
        local x0 = gx or track.AbsolutePosition.X
        local w0 = gw or track.AbsoluteSize.X
        setA((px - x0) / w0)
    end
    connect(hit.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
            and i.UserInputType ~= Enum.UserInputType.Touch then return end
        active = i
        gx, gw = track.AbsolutePosition.X, track.AbsoluteSize.X
        fromX(i.Position.X)
    end)
    connect(UserInputService.InputChanged, function(i)
        if not active then return end
        if active.UserInputType == Enum.UserInputType.Touch then
            if i ~= active then return end
        elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then
            return
        end
        fromX(i.Position.X)
    end)
    connect(UserInputService.InputEnded, function(i)
        if active and (i == active or i.UserInputType == Enum.UserInputType.MouseButton1) then
            active = nil
            gx, gw = nil, nil
        end
    end)
    return setA
end

--------------------------------------------------
-- หน้าต่าง ๆ (Pages)
--------------------------------------------------
local pages = {}
for _, item in ipairs(NAV) do
    pages[item.key] = new("CanvasGroup", {
        Name = item.key, Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
        Visible = false, Parent = Main,
    })
end

---------- Home ----------
do
    local p = pages.home
    local tabNames = { "ผู้เล่น", "ฟาร์ม", "ดึงของ/ย้ายของ", "เทเลพอร์ต" }
    local tabX     = { 214, 296, 410, 543 }     -- กึ่งกลางของแต่ละแท็บ (เว้นตามความยาวชื่อ ไม่ให้ทับกัน)
    local tabHalf  = { 28, 26, 62, 44 }         -- ครึ่งหนึ่งของความกว้างเส้นขีดใต้แท็บ
    local tabLabels = {}
    local tabPages = {}              -- เนื้อหาของแต่ละแท็บ (ตอนนี้มีแท็บ "ผู้เล่น")
    local TAB_OFF = Color3.fromRGB(215, 215, 215)   -- แท็บที่ไม่ได้เลือก (สว่างขึ้นให้อ่านง่าย)
    local underline = new("Frame", {
        Position = UDim2.fromOffset(tabX[1] - tabHalf[1], 130), Size = UDim2.fromOffset(tabHalf[1] * 2, 3),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = p,
    }, { corner(1) })
    for i, name in ipairs(tabNames) do
        local bw = tabHalf[i] * 2 + 24              -- ความกว้างพื้นที่กด ตามความยาวชื่อ
        local b = button(p, tabX[i] - bw / 2, 102, bw, 28)
        pressFx(b, 0.92)
        local lb = label(b, name, 0, 0, bw, 28, 20, i == 1 and WHITE or TAB_OFF,
            Enum.Font.GothamBold, Enum.TextXAlignment.Center)
        lb.TextStrokeColor3, lb.TextStrokeTransparency = Color3.new(0, 0, 0), 0.55   -- ขอบดำบางๆ ให้เด่นบนรูป
        tabLabels[i] = lb
        connect(b.MouseButton1Click, function()
            for j, l in ipairs(tabLabels) do
                l.TextColor3 = (j == i) and WHITE or TAB_OFF
            end
            for j, pg in pairs(tabPages) do pg.Visible = (j == i) end
            TweenService:Create(underline, TweenInfo.new(0.18), {
                Position = UDim2.fromOffset(tabX[i] - tabHalf[i], 130),
                Size = UDim2.fromOffset(tabHalf[i] * 2, 3),
            }):Play()
        end)
    end
    ---------- แท็บ ผู้เล่น ----------
    tabPages[1] = new("Frame", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1, Visible = true, Parent = p,
    })
    do
        local tp = tabPages[1]
        local card = glassCard(tp, 204, 152, 280, 150, 14)
        label(card, "วิ่งเร็ว", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดวิ่งเร็ว", 16, 48, 200, 24, 14, C.Text, Enum.Font.GothamMedium)

        label(card, "ความเร็ว (พิมพ์ตัวเลขได้ไม่จำกัด)", 16, 82, 250, 18, 11, C.Sub, Enum.Font.Gotham)
        local boxFrame = new("Frame", {
            Position = UDim2.fromOffset(16, 104), Size = UDim2.fromOffset(248, 32),
            BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
            BorderSizePixel = 0, Parent = card,
        }, { corner(9) })
        local boxStroke = new("UIStroke", {
            Color = Color3.fromRGB(110, 112, 120), Thickness = 1, Parent = boxFrame,
        })
        local speedBox = new("TextBox", {
            Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0),
            BackgroundTransparency = 1, Text = "50", PlaceholderText = "ใส่ตัวเลขความเร็ว",
            PlaceholderColor3 = C.Sub, TextColor3 = C.Text, Font = Enum.Font.GothamMedium,
            TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false, Parent = boxFrame,
        })

        local Speed = { Enabled = false, Value = 50, Original = nil }

        local function getHum()
            local ch = LocalPlayer.Character
            return ch and ch:FindFirstChildOfClass("Humanoid")
        end

        local function restore()
            local hum = getHum()
            if hum and Speed.Original then hum.WalkSpeed = Speed.Original end
            Speed.Original = nil
        end
        SpeedRestore = restore

        -- อ่านตัวเลขจากช่อง (รับทศนิยมได้ ไม่มีเพดาน)
        local function applyBox()
            local n = tonumber(speedBox.Text)
            if n and n == n and n ~= math.huge and n ~= -math.huge and n >= 0 then
                Speed.Value = n
                boxStroke.Color = Color3.fromRGB(110, 112, 120)
            else
                speedBox.Text = tostring(Speed.Value)     -- พิมพ์ผิด คืนค่าเดิม
                boxStroke.Color = Color3.fromRGB(255, 80, 80)
                task.delay(0.8, function() boxStroke.Color = Color3.fromRGB(110, 112, 120) end)
            end
        end
        connect(speedBox.FocusLost, applyBox)

        makeToggle(card, 224, 49, false, function(v)
            applyBox()
            Speed.Enabled = v
            SelfMove.Run = v
            if v then
                local hum = getHum()
                if hum and not Speed.Original then Speed.Original = hum.WalkSpeed end
            else
                restore()
            end
        end)

        -- ย้ำค่าความเร็วทุกเฟรม กันเกมรีเซ็ตกลับ
        connect(RunService.Heartbeat, function()
            if not Speed.Enabled then return end
            local hum = getHum()
            if not hum then return end
            if not Speed.Original and hum.WalkSpeed ~= Speed.Value then
                Speed.Original = hum.WalkSpeed
            end
            if hum.WalkSpeed ~= Speed.Value then hum.WalkSpeed = Speed.Value end
        end)

        -- ตายแล้วเกิดใหม่ ให้จำค่าเดิมของตัวละครใหม่
        connect(LocalPlayer.CharacterAdded, function() Speed.Original = nil end)
    end

    ---------- การ์ด บิน ----------
    do
        local tp = tabPages[1]
        local card = glassCard(tp, 498, 152, 280, 176, 14)
        label(card, "บิน", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดบิน", 16, 48, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
        label(card, "ความเร็วบิน (พิมพ์ตัวเลขได้ไม่จำกัด)", 16, 82, 250, 18, 11, C.Sub, Enum.Font.Gotham)

        local boxFrame = new("Frame", {
            Position = UDim2.fromOffset(16, 104), Size = UDim2.fromOffset(248, 32),
            BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
            BorderSizePixel = 0, Parent = card,
        }, { corner(9) })
        local boxStroke = new("UIStroke", {
            Color = Color3.fromRGB(110, 112, 120), Thickness = 1, Parent = boxFrame,
        })
        local flyBox = new("TextBox", {
            Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0),
            BackgroundTransparency = 1, Text = "50", PlaceholderText = "ใส่ตัวเลขความเร็วบิน",
            PlaceholderColor3 = C.Sub, TextColor3 = C.Text, Font = Enum.Font.GothamMedium,
            TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false, Parent = boxFrame,
        })
        label(card, "คอม: Space ขึ้น / Ctrl ลง   มือถือ: ปุ่มกระโดดขึ้น", 16, 144, 250, 18, 11,
            C.Sub, Enum.Font.Gotham)
        label(card, "เดินไปทางที่กล้องมอง = บินไปทางนั้น", 16, 160, 250, 14, 10, C.Sub, Enum.Font.Gotham)

        local Fly = { Enabled = false, Value = 50, BV = nil, BG = nil }

        local function getChar()
            local ch = LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            return hum, root
        end

        local function cleanParts()
            if Fly.BV then pcall(function() Fly.BV:Destroy() end) Fly.BV = nil end
            if Fly.BG then pcall(function() Fly.BG:Destroy() end) Fly.BG = nil end
        end

        local function stopFly()
            cleanParts()
            local hum, root = getChar()
            if hum then hum.PlatformStand = false end
            if root then root.AssemblyLinearVelocity = Vector3.zero end
        end
        FlyRestore = stopFly

        local function applyBox()
            local n = tonumber(flyBox.Text)
            if n and n == n and n ~= math.huge and n ~= -math.huge and n >= 0 then
                Fly.Value = n
                boxStroke.Color = Color3.fromRGB(110, 112, 120)
            else
                flyBox.Text = tostring(Fly.Value)
                boxStroke.Color = Color3.fromRGB(255, 80, 80)
                task.delay(0.8, function() boxStroke.Color = Color3.fromRGB(110, 112, 120) end)
            end
        end
        connect(flyBox.FocusLost, applyBox)

        makeToggle(card, 224, 49, false, function(v)
            applyBox()
            Fly.Enabled = v
            SelfMove.Fly = v
            if not v then stopFly() end
        end)

        connect(RunService.Heartbeat, function()
            if not Fly.Enabled then return end
            local hum, root = getChar()
            if not (hum and root) or hum.Health <= 0 then return end

            -- สร้างตัวขับเคลื่อน (สร้างใหม่เองถ้าตายแล้วเกิดใหม่)
            if not (Fly.BV and Fly.BV.Parent == root) then
                cleanParts()
                Fly.BV = new("BodyVelocity", {
                    MaxForce = Vector3.new(math.huge, math.huge, math.huge),
                    Velocity = Vector3.zero, Parent = root,
                })
                Fly.BG = new("BodyGyro", {
                    MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 1e5, D = 1e3,
                    CFrame = root.CFrame, Parent = root,
                })
            end
            hum.PlatformStand = true

            local cam = workspace.CurrentCamera
            local look = cam.CFrame.LookVector
            local flatMag = Vector3.new(look.X, 0, look.Z).Magnitude
            local flatLook = flatMag > 0.001 and Vector3.new(look.X, 0, look.Z) / flatMag or Vector3.zero

            local md = hum.MoveDirection                       -- ทิศที่จอย/WASD ดันไป (แนวราบ)
            local vel = Vector3.zero
            if md.Magnitude > 0.01 then
                local fwd = md:Dot(flatLook)                   -- ดันไปข้างหน้ามากแค่ไหน
                local pitch = look.Y / math.max(flatMag, 0.05) -- เงย/ก้มกล้อง
                local dir = md + Vector3.new(0, fwd * pitch, 0)
                if dir.Magnitude > 0 then
                    vel = dir.Unit * Fly.Value * math.min(md.Magnitude, 1)
                end
            end

            local up = 0
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then up += 1 end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then up -= 1 end
            vel += Vector3.new(0, up * Fly.Value, 0)

            Fly.BV.Velocity = vel
            if flatMag > 0.001 then
                Fly.BG.CFrame = CFrame.lookAt(root.Position, root.Position + flatLook)
            end
        end)

        connect(LocalPlayer.CharacterAdded, function() Fly.BV, Fly.BG = nil, nil end)
    end

    ---------- การ์ด เดินทะลุ ----------
    do
        local tp = tabPages[1]
        local card = glassCard(tp, 204, 316, 280, 98, 14)
        label(card, "เดินทะลุ", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดเดินทะลุ", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
        label(card, "เดินทะลุกำแพง/วัตถุได้ (ถ้าจะลอยให้เปิดบินคู่กัน)", 16, 68, 256, 18, 11,
            C.Sub, Enum.Font.Gotham)

        local NC = { Enabled = false }
        local changed = setmetatable({}, { __mode = "k" })   -- ชิ้นส่วนที่เราปิดการชนไว้

        local function restore()
            for part in pairs(changed) do
                if part.Parent then part.CanCollide = true end
                changed[part] = nil
            end
        end
        NoclipRestore = restore

        makeToggle(card, 224, 41, false, function(v)
            NC.Enabled = v
            if not v then restore() end
        end)

        -- ปิดการชนของตัวละครเราทุกเฟรม (ก่อนฟิสิกส์คำนวณ) เกมเปิดกลับมาก็ปิดซ้ำ
        connect(RunService.Stepped, function()
            if not NC.Enabled then return end
            local ch = LocalPlayer.Character
            if not ch then return end
            for _, part in ipairs(ch:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    changed[part] = true
                    part.CanCollide = false
                end
            end
        end)
    end

    ---------- การ์ด กระโดดไม่จำกัด ----------
    do
        local tp = tabPages[1]
        local card = glassCard(tp, 498, 342, 280, 98, 14)
        label(card, "กระโดดไม่จำกัด", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดกระโดดไม่จำกัด", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
        label(card, "กดกระโดดซ้ำกลางอากาศได้เรื่อยๆ", 16, 68, 256, 18, 11, C.Sub, Enum.Font.Gotham)

        local IJ = { Enabled = false }
        makeToggle(card, 224, 41, false, function(v) IJ.Enabled = v end)

        connect(UserInputService.JumpRequest, function()
            if not IJ.Enabled then return end
            local ch = LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end)
    end

    ---------- แท็บ ฟาร์ม ----------
    tabPages[2] = new("Frame", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1, Visible = false, Parent = p,
    })
    do
        local card = glassCard(tabPages[2], 204, 152, 280, 176, 14)
        label(card, "ออโต้ตัดไม้", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดออโต้ตัดไม้", 16, 48, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
        local status = label(card, "สถานะ: ปิดอยู่", 16, 114, 256, 18, 11, C.Sub, Enum.Font.Gotham)

        label(card, "วาปไปต้นไม้ที่ตัด", 16, 138, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
        local REACH = 18            -- ระยะที่ตีเข้า (ไกลกว่านี้เซิร์ฟเวอร์ไม่นับ)
        local Walk = { Enabled = false, Target = nil, Since = 0, LastPos = nil, LastCheck = 0 }
        local MAX_PER_SWING = 10    -- จำนวนต้นต่อรอบ (ถ้าแลค/หลุด ให้ลดลง)
        local SWING_DELAY = 0.05     -- เวลาระหว่างรอบ (วินาที) ยิ่งน้อยยิ่งเร็ว
        local fails = setmetatable({}, { __mode = "k" })    -- ตีไม่เข้าติดกันกี่ครั้ง
        local cache, cacheTime = {}, 0                      -- รายชื่อต้นไม้ (อัปเดตทุก 1 วิ)
        local Chop = { Enabled = false, NextHit = 0 }
        local bars = {}             -- หลอดเลือดของแต่ละต้น
        local pending = setmetatable({}, { __mode = "k" })  -- ต้นที่ยังรอเซิร์ฟเวอร์ตอบ
        local hitCount = 100000     -- เลขกำกับการตีแต่ละครั้ง (เริ่มสูง ๆ กันชนกับของเกม)
        local skip = setmetatable({}, { __mode = "k" })   -- ต้นที่ตีไม่เข้า พักไว้ก่อน

        -- ขวาน/เลื่อยยนต์ที่ถืออยู่ตอนนี้ (ตัวจริงใน Inventory)
        local function getAxe()
            local ch = LocalPlayer.Character
            local handle = ch and ch:FindFirstChild("ToolHandle")
            local ref = handle and handle:FindFirstChild("OriginalItem")
            local item = ref and ref.Value
            if not item then return nil end
            local kind = item:GetAttribute("ToolName")
            if kind == "GenericAxe" or kind == "Chainsaw" then return item end
            return nil
        end

        local SkipBig = true        -- ข้ามต้นใหญ่
        local BIG_HP = 300          -- เลือดเกินนี้ถือว่าต้นใหญ่

        local function isTree(m)
            if not m:IsA("Model") then return false end
            local hp = m:GetAttribute("Health")
            if hp and hp <= 0 then return false end
            if SkipBig and (m:GetAttribute("MaxHealth") or hp or 0) > BIG_HP then return false end
            return m:GetAttribute("Resource") == "Tree"
                or m.Name == "Small Tree" or m.Name == "Snowy Small Tree"
        end

        -- กล่องหมอกสีขาวที่ยังไม่ถูกเปิด (คิดเป็นกรอบสี่เหลี่ยมบนพื้น)
        local function fogRects()
            local list = {}
            for _, f in ipairs(game:GetService("CollectionService"):GetTagged("FogBlock")) do
                if f:IsA("BasePart") and f:IsDescendantOf(workspace) and not f:GetAttribute("Destroyed") then
                    local cf, s = f.CFrame, f.Size / 2
                    local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
                    local hx = math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z
                    local hz = math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z
                    local c = cf.Position
                    table.insert(list, { c.X - hx, c.X + hx, c.Z - hz, c.Z + hz })
                end
            end
            return list
        end

        -- เส้นจาก a ไป b ตัดผ่านหมอกไหม
        local function behindFog(a, b, rects)
            for _, q in ipairs(rects) do
                local t0, t1, hit = 0, 1, true
                for _, ax in ipairs({ { a.X, b.X - a.X, q[1], q[2] }, { a.Z, b.Z - a.Z, q[3], q[4] } }) do
                    local from, dir, lo, hi = ax[1], ax[2], ax[3], ax[4]
                    if math.abs(dir) < 1e-6 then
                        if from < lo or from > hi then hit = false break end
                    else
                        local x, y = (lo - from) / dir, (hi - from) / dir
                        if x > y then x, y = y, x end
                        t0, t1 = math.max(t0, x), math.min(t1, y)
                        if t0 > t1 then hit = false break end
                    end
                end
                if hit then return true end
            end
            return false
        end

        -- ต้นไม้ทั้งหมดในเขตที่เปิดแล้ว เรียงจากใกล้ไปไกล
        local function openTrees(pos)
            local out = {}
            local map = workspace:FindFirstChild("Map")
            if not map then return out end
            local camp = map:FindFirstChild("Campground")
            local fire = camp and camp:FindFirstChild("MainFire")
            local origin = fire and fire:GetPivot().Position or pos
            local rects = fogRects()
            for _, folderName in ipairs({ "Foliage", "Landmarks" }) do
                local folder = map:FindFirstChild(folderName)
                for _, m in ipairs(folder and folder:GetChildren() or {}) do
                    if isTree(m) then
                        local p3 = m:GetPivot().Position
                        if not behindFog(origin, p3, rects) then
                            table.insert(out, { m, (p3 - pos).Magnitude })
                        end
                    end
                end
            end
            table.sort(out, function(x, y) return x[2] < y[2] end)
            return out
        end

        local function removeBar(tree)
            if bars[tree] then
                bars[tree].Gui:Destroy()
                bars[tree] = nil
            end
        end

        local function addBar(tree)
            if bars[tree] then return end
            local part = tree.PrimaryPart or tree:FindFirstChildWhichIsA("BasePart", true)
            local hp = tree:GetAttribute("Health")
            if not (part and hp) then return end
            local gui = new("BillboardGui", {
                Name = "DragonTreeHP", Adornee = part, AlwaysOnTop = true, MaxDistance = 300,
                Size = UDim2.fromOffset(70, 20), StudsOffset = Vector3.new(0, 5, 0), Parent = parentGui,
            })
            local txt = label(gui, "", 0, 0, 70, 12, 11, WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
            txt.TextStrokeTransparency = 0.3
            local back = new("Frame", {
                Position = UDim2.fromOffset(0, 13), Size = UDim2.fromOffset(70, 6),
                BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui,
            }, { corner(3) })
            local fill = new("Frame", {
                Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(0, 200, 80),
                BorderSizePixel = 0, Parent = back,
            }, { corner(3) })
            bars[tree] = { Gui = gui, Fill = fill, Text = txt, Max = tree:GetAttribute("MaxHealth") or hp }
        end

        local function updateBars()
            for tree, b in pairs(bars) do
                local hp = tree:GetAttribute("Health")
                if not tree.Parent or not hp or hp <= 0 then
                    removeBar(tree)
                else
                    b.Max = math.max(b.Max, hp)
                    local r = math.clamp(hp / b.Max, 0, 1)
                    b.Fill.Size = UDim2.fromScale(r, 1)
                    b.Fill.BackgroundColor3 = Color3.fromRGB(230, 60, 60):Lerp(Color3.fromRGB(0, 200, 80), r)
                    b.Text.Text = math.ceil(hp) .. " / " .. math.ceil(b.Max)
                end
            end
        end

        local function clearBars()
            for tree in pairs(bars) do removeBar(tree) end
        end
        ChopRestore = function() Chop.Enabled = false clearBars() end

        ---------- ช่องพิมพ์ระยะฟัน ----------
        label(card, "ระยะฟัน (พิมพ์ตัวเลข)", 16, 82, 150, 24, 14, C.Text, Enum.Font.GothamMedium)
        local reachFrame = new("Frame", {
            Position = UDim2.fromOffset(176, 79), Size = UDim2.fromOffset(88, 30),
            BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
            BorderSizePixel = 0, Parent = card,
        }, { corner(9) })
        local reachStroke = new("UIStroke", {
            Color = Color3.fromRGB(110, 112, 120), Thickness = 1, Parent = reachFrame,
        })
        local reachBox = new("TextBox", {
            Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0),
            BackgroundTransparency = 1, Text = tostring(REACH), PlaceholderText = "ระยะ",
            PlaceholderColor3 = C.Sub, TextColor3 = C.Text, Font = Enum.Font.GothamMedium,
            TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center,
            ClearTextOnFocus = false, Parent = reachFrame,
        })
        connect(reachBox.FocusLost, function()
            local n = tonumber(reachBox.Text)
            if n and n == n and n >= 0 and n ~= math.huge then
                REACH = n
                reachStroke.Color = Color3.fromRGB(110, 112, 120)
            else
                reachBox.Text = tostring(REACH)      -- พิมพ์ผิด คืนค่าเดิม
                reachStroke.Color = Color3.fromRGB(255, 80, 80)
                task.delay(0.8, function() reachStroke.Color = Color3.fromRGB(110, 112, 120) end)
            end
        end)

        local function flatDist(a, b)
            return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
        end

        local STALL = 1.5       -- เลือดไม่ลดเกินกี่วินาที ให้ข้ามไปต้นต่อไป

        -- ตัวกรองยิงเส้นหาพื้น (ไม่นับตัวเราและต้นไม้)
        local function groundParams(ch, trees)
            local ignore = { ch }
            for _, item in ipairs(trees) do ignore[#ignore + 1] = item[1] end
            local p = RaycastParams.new()
            p.FilterType = Enum.RaycastFilterType.Exclude
            p.FilterDescendantsInstances = ignore
            p.RespectCanCollide = true
            p.IgnoreWater = true
            return p
        end

        -- หาจุดยืนรอบต้นไม้ 8 ทิศ ต้องมีพื้นจริง ไม่ชัน และไม่มีอะไรทับตัว
        local function safeSpot(ch, root, tree, trees)
            local pos = tree:GetPivot().Position
            local boxCf, size = tree:GetBoundingBox()
            local base = boxCf.Position.Y - size.Y / 2
            local params = groundParams(ch, trees)
            local hum = ch:FindFirstChildOfClass("Humanoid")
            local height = (hum and hum.HipHeight or 2) + root.Size.Y / 2 + 0.5
            local dir = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z)
            dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(1, 0, 0)
            for i = 0, 7 do
                local side = CFrame.Angles(0, math.rad(45 * i), 0) * dir
                local from = Vector3.new(pos.X, base + 15, pos.Z) + side * 7
                local hit = workspace:Raycast(from, Vector3.new(0, -35, 0), params)
                if hit and hit.Normal.Y > 0.7 and hit.Instance.Transparency < 1
                    and math.abs(hit.Position.Y - base) <= 8 then
                    local spot = hit.Position + Vector3.new(0, height, 0)
                    if not workspace:Raycast(hit.Position + Vector3.new(0, 0.2, 0),
                        Vector3.new(0, height + 1.5, 0), params) then
                        return spot, pos
                    end
                end
            end
        end

        -- วาปไปข้างต้นไม้ แล้วอยู่ตรงนั้นจนต้นล้ม
        local function warpToTree(ch, root, trees)
            if ch:GetAttribute("DragonCoinBusy") then return end    -- รอเก็บเหรียญเสร็จก่อน
            local now = os.clock()
            local cur = Walk.Target
            if cur then
                -- พักสั้น ๆ (ตีถี่ไป) ไม่นับว่าเลิก จะเปลี่ยนต้นเมื่อต้นล้มหรือตีไม่เข้าจริง ๆ
                if cur.Parent and isTree(cur) and (skip[cur] or 0) < now + 1 then
                    local hp = cur:GetAttribute("Health")
                    if hp ~= Walk.LastHp then Walk.LastHp, Walk.Since = hp, now end
                    if now - Walk.Since < STALL then return end    -- เลือดยังลดอยู่ อยู่ตีต่อ
                    skip[cur] = now + 30        -- เลือดไม่ลดเลย ข้ามต้นนี้
                end
                Walk.Target = nil
                Walk.LastCheck = 0          -- ต้นเดิมจบแล้ว วาปต้นต่อไปทันที
            end
            if now - Walk.LastCheck < 0.1 then return end   -- เว้นจังหวะ ไม่วาปรัว

            local best, bestDist = nil, math.huge
            for _, item in ipairs(trees) do
                local tree = item[1]
                if tree.Parent and isTree(tree) and (skip[tree] or 0) < now then
                    local d = flatDist(tree:GetPivot().Position, root.Position)
                    if d < bestDist then best, bestDist = tree, d end
                end
            end
            if not best then return end
            Walk.Target, Walk.Since, Walk.LastHp = best, now, best:GetAttribute("Health")

            local spot, pos = safeSpot(ch, root, best, trees)
            if not spot then            -- หาพื้นที่ยืนปลอดภัยไม่ได้ ไม่วาป
                skip[best] = now + 30
                Walk.Target = nil
                Walk.LastCheck = now
                return
            end
            local back = root.CFrame
            local backSafe = workspace:Raycast(back.Position, Vector3.new(0, -12, 0), groundParams(ch, trees))
            ch:PivotTo(CFrame.lookAt(spot, Vector3.new(pos.X, spot.Y, pos.Z)))
            root.AssemblyLinearVelocity = Vector3.zero

            -- กันตกแมพ: ถ้าร่วงลงหลังวาป ให้ดึงกลับจุดเดิมทันที
            if backSafe then
                task.spawn(function()
                    local t = os.clock()
                    while os.clock() - t < 1.5 and ch.Parent and root.Parent do
                        if root.Position.Y < spot.Y - 12 then
                            ch:PivotTo(back)
                            root.AssemblyLinearVelocity = Vector3.zero
                            skip[best] = os.clock() + 60
                            Walk.Target = nil
                            break
                        end
                        task.wait()
                    end
                end)
            end
            Walk.LastCheck = now
        end

        -- แจ้งเตือนมุมขวาบน พร้อมแถบโหลดสีแดงนับถอยหลังแล้วปิดเอง
        local noTreeShown = false
        local function showNoTree()
            local NAME = GUI_NAME .. "_Notify"
            local old = parentGui:FindFirstChild(NAME)
            if old then old:Destroy() end

            local TIME = 3      -- เวลาที่โชว์ (วินาที)
            local RED = Color3.fromRGB(255, 55, 65)
            local function round(obj, r)
                new("UICorner", { CornerRadius = UDim.new(0, r), Parent = obj })
            end

            local gui = new("ScreenGui", {
                Name = NAME, ResetOnSpawn = false, IgnoreGuiInset = true,
                DisplayOrder = 999, Parent = parentGui,
            })
            local box = new("Frame", {
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 280, 0, 16),
                Size = UDim2.fromOffset(250, 64), BackgroundColor3 = Color3.fromRGB(16, 16, 16),
                BackgroundTransparency = 0.12, BorderSizePixel = 0, Parent = gui,
            })
            round(box, 14)
            new("UIStroke", { Color = RED, Transparency = 0.35, Thickness = 1.5, Parent = box })

            local icon = new("TextLabel", {
                Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(32, 32),
                BackgroundColor3 = RED, Text = "!", TextSize = 22,
                Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), Parent = box,
            })
            round(icon, 16)
            local function text(str, y, size, font, color)
                new("TextLabel", {
                    Position = UDim2.fromOffset(54, y), Size = UDim2.fromOffset(186, 18),
                    BackgroundTransparency = 1, Text = str, TextSize = size, Font = font,
                    TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, Parent = box,
                })
            end
            text("ไม่พบต้นไม้", 11, 16, Enum.Font.GothamBold, Color3.new(1, 1, 1))
            text("ไม่มีต้นไม้ในเขตที่เปิดแล้ว", 31, 11, Enum.Font.Gotham, Color3.fromRGB(170, 170, 170))

            local track = new("Frame", {
                Position = UDim2.new(0, 12, 1, -10), Size = UDim2.new(1, -24, 0, 4),
                BackgroundColor3 = Color3.fromRGB(60, 24, 28), BorderSizePixel = 0, Parent = box,
            })
            round(track, 2)
            local fill = new("Frame", {
                Size = UDim2.fromScale(1, 1), BackgroundColor3 = RED,
                BorderSizePixel = 0, Parent = track,
            })
            round(fill, 2)

            TweenService:Create(box, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Position = UDim2.new(1, -16, 0, 16) }):Play()
            TweenService:Create(fill, TweenInfo.new(TIME, Enum.EasingStyle.Linear),
                { Size = UDim2.fromScale(0, 1) }):Play()

            task.delay(TIME, function()
                if not gui.Parent then return end
                local out = TweenService:Create(box, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                    { Position = UDim2.new(1, 280, 0, 16) })
                out:Play()
                out.Completed:Wait()
                gui:Destroy()
            end)
        end

        makeToggle(card, 224, 139, false, function(v)
            Walk.Enabled = v
            Walk.Target = nil
        end)

        makeToggle(card, 224, 49, false, function(v)
            Chop.Enabled = v
            status.Text = v and "สถานะ: กำลังทำงาน" or "สถานะ: ปิดอยู่"
            cacheTime = 0
            noTreeShown = false
            if not v then clearBars() end
        end)

        connect(RunService.Heartbeat, function()
            if not Chop.Enabled or os.clock() < Chop.NextHit then return end
            Chop.NextHit = os.clock() + SWING_DELAY
            updateBars()

            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if not (root and hum and hum.Health > 0) then return end

            local axe = getAxe()
            if not axe then status.Text = "สถานะ: ยังไม่ได้ถือขวาน" return end

            local folder = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
            local remote = folder and folder:FindFirstChild("ToolDamageObject")
            if not remote then status.Text = "สถานะ: ใช้ได้เฉพาะในแมตช์" return end

            if os.clock() - cacheTime >= 1 then
                cache, cacheTime = openTrees(root.Position), os.clock()
            end
            local trees = cache
            if #trees == 0 then
                if not noTreeShown then     -- เด้งครั้งเดียว จนกว่าจะเจอต้นไม้อีก
                    noTreeShown = true
                    showNoTree()
                end
                status.Text = "สถานะ: ไม่พบต้นไม้"
                return
            end
            noTreeShown = false
            if Walk.Enabled then warpToTree(ch, root, trees) end
            local sent = 0
            for _, item in ipairs(trees) do
                if sent >= MAX_PER_SWING then break end
                local tree = item[1]
                if isTree(tree) and tree.Parent and not pending[tree] and (skip[tree] or 0) < os.clock()
                    and flatDist(tree:GetPivot().Position, root.Position) <= REACH then
                    sent += 1
                    pending[tree] = true
                    addBar(tree)
                    hitCount += 1
                    local hitId = hitCount .. "_" .. math.abs(LocalPlayer.UserId)
                    task.spawn(function()
                        local ok, result = pcall(remote.InvokeServer, remote, tree, axe, hitId, root.CFrame)
                        if ok and result and result.Success then
                            fails[tree] = 0
                        else
                            fails[tree] = (fails[tree] or 0) + 1
                            if fails[tree] >= 30 then        -- ไม่เข้าหลายครั้งติด ค่อยพักยาว
                                skip[tree] = os.clock() + 5
                                fails[tree] = 0
                                removeBar(tree)
                            else
                                skip[tree] = os.clock() + 0.05
                            end
                        end
                        pending[tree] = nil
                    end)
                end
            end
            status.Text = "สถานะ: ต้นไม้ในเขตเปิด " .. #trees .. " ต้น / กำลังตี " .. sent
        end)
    end

    ---------- การ์ด ออโต้เก็บเหรียญทอง ----------
    do
        local card = glassCard(tabPages[2], 204, 334, 280, 94, 14)
        label(card, "ออโต้เก็บเหรียญทอง", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดออโต้เก็บเหรียญทอง", 16, 48, 200, 24, 14, C.Text, Enum.Font.GothamMedium)

        local Coin = { Enabled = false, Busy = false, Next = 0 }
        local skip = setmetatable({}, { __mode = "k" })

        local function warpTo(cf)
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if not root then return end
            ch:PivotTo(cf)
            root.AssemblyLinearVelocity = Vector3.zero
        end

        makeToggle(card, 224, 49, false, function(v)
            Coin.Enabled = v
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if v then       -- จำที่เดิมตอนเปิด (ถ้าอีกระบบกำลังวาปอยู่ ใช้ที่เดิมของระบบนั้น)
                Coin.Home = root and (ch:GetAttribute("DragonBack") or root.CFrame)
                Coin.Char = ch
            elseif Coin.Home and Coin.Char == ch then     -- ปิดแล้ววาปกลับทันที (ตายแล้วเกิดใหม่จะไม่วาป)
                warpTo(Coin.Home)
            end
        end)

        local function collect(ch, root, remote, list)
            local back = root.CFrame            -- จำที่เดิมไว้
            ch:SetAttribute("DragonBack", back)
            ch:SetAttribute("DragonCoinBusy", true)
            pcall(function()
                for _, coin in ipairs(list) do
                    if not (Coin.Enabled and root.Parent) then break end
                    if coin.Parent then
                        ch:PivotTo(CFrame.new(coin:GetPivot().Position + Vector3.new(0, 3, 0)))
                        root.AssemblyLinearVelocity = Vector3.zero
                        task.wait(0.25)         -- รอเซิร์ฟเวอร์เห็นตำแหน่งใหม่
                        local ok, result = pcall(remote.InvokeServer, remote, coin)
                        if not (ok and result and result.Success) then
                            skip[coin] = os.clock() + 30
                        else
                            skip[coin] = os.clock() + 5
                        end
                    end
                end
            end)
            if root.Parent then                 -- วาปกลับที่เดิม
                ch:PivotTo(not Coin.Enabled and Coin.Home or back)
                root.AssemblyLinearVelocity = Vector3.zero
            end
            ch:SetAttribute("DragonCoinBusy", nil)
            ch:SetAttribute("DragonBack", nil)
        end

        connect(RunService.Heartbeat, function()
            if not Coin.Enabled or Coin.Busy or os.clock() < Coin.Next then return end
            Coin.Next = os.clock() + 1

            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if not (root and hum and hum.Health > 0) then return end
            if ch:GetAttribute("DragonCoinBusy") then return end    -- รออีกระบบวาปเสร็จก่อน

            local events = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
            local remote = events and events:FindFirstChild("RequestCollectCoints")   -- ชื่อในเกมสะกดแบบนี้
            if not remote then return end

            local list = {}
            for _, coin in ipairs(game:GetService("CollectionService"):GetTagged("Coins")) do
                if coin:IsA("Model") and coin:IsDescendantOf(workspace) and (skip[coin] or 0) < os.clock() then
                    list[#list + 1] = coin
                end
            end
            if #list == 0 then return end

            Coin.Busy = true
            task.spawn(function()
                collect(ch, root, remote, list)
                Coin.Busy = false
            end)
        end)

        local restore = ChopRestore
        ChopRestore = function()
            if restore then restore() end
            Coin.Enabled = false
        end
    end

    ---------- การ์ด ออโต้เก็บดอกไม้ ----------
    do
        local card = glassCard(tabPages[2], 204, 434, 280, 92, 14)
        label(card, "ออโต้เก็บดอกไม้", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดออโต้เก็บดอกไม้", 16, 48, 200, 24, 14, C.Text, Enum.Font.GothamMedium)

        local Flower = { Enabled = false, Busy = false, Next = 0 }
        local skip = setmetatable({}, { __mode = "k" })

        local function warpTo(cf)
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if not root then return end
            ch:PivotTo(cf)
            root.AssemblyLinearVelocity = Vector3.zero
        end

        makeToggle(card, 224, 49, false, function(v)
            Flower.Enabled = v
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if v then       -- จำที่เดิมตอนเปิด (ถ้าอีกระบบกำลังวาปอยู่ ใช้ที่เดิมของระบบนั้น)
                Flower.Home = root and (ch:GetAttribute("DragonBack") or root.CFrame)
                Flower.Char = ch
            elseif Flower.Home and Flower.Char == ch then     -- ปิดแล้ววาปกลับทันที (ตายแล้วเกิดใหม่จะไม่วาป)
                warpTo(Flower.Home)
            end
        end)

        local function collect(ch, root, remote, list)
            local back = root.CFrame            -- จำที่เดิมไว้
            ch:SetAttribute("DragonBack", back)
            ch:SetAttribute("DragonCoinBusy", true)
            pcall(function()
                for _, flower in ipairs(list) do
                    if not (Flower.Enabled and root.Parent) then break end
                    if flower.Parent then
                        ch:PivotTo(CFrame.new(flower:GetPivot().Position + Vector3.new(0, 3, 0)))
                        root.AssemblyLinearVelocity = Vector3.zero
                        task.wait(0.25)         -- รอเซิร์ฟเวอร์เห็นตำแหน่งใหม่
                        local ok, result = pcall(remote.InvokeServer, remote, flower)
                        if not (ok and result and result.Success) then
                            skip[flower] = os.clock() + 30
                        else
                            skip[flower] = os.clock() + 5
                            flower:Destroy()    -- เกมลบดอกไม้ฝั่งเราเองหลังเก็บ
                        end
                    end
                end
            end)
            if root.Parent then                 -- วาปกลับที่เดิม
                ch:PivotTo(not Flower.Enabled and Flower.Home or back)
                root.AssemblyLinearVelocity = Vector3.zero
            end
            ch:SetAttribute("DragonCoinBusy", nil)
            ch:SetAttribute("DragonBack", nil)
        end

        connect(RunService.Heartbeat, function()
            if not Flower.Enabled or Flower.Busy or os.clock() < Flower.Next then return end
            Flower.Next = os.clock() + 1

            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if not (root and hum and hum.Health > 0) then return end
            if ch:GetAttribute("DragonCoinBusy") then return end    -- รออีกระบบวาปเสร็จก่อน

            local events = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
            local remote = events and events:FindFirstChild("RequestPickFlower")
            if not remote then return end

            local list = {}
            for _, flower in ipairs(game:GetService("CollectionService"):GetTagged("Flower")) do
                if flower:IsA("Model") and flower:IsDescendantOf(workspace) and (skip[flower] or 0) < os.clock() then
                    list[#list + 1] = flower
                end
            end
            if #list == 0 then return end

            Flower.Busy = true
            task.spawn(function()
                collect(ch, root, remote, list)
                Flower.Busy = false
            end)
        end)

        local restore = ChopRestore
        ChopRestore = function()
            if restore then restore() end
            Flower.Enabled = false
        end
    end

    ---------- การ์ด ออโต้ขากระต่าย ----------
    do
        local card = glassCard(tabPages[2], 498, 296, 280, 94, 14)
        label(card, "ออโต้ขากระต่าย", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        local hint = label(card, "เปิดออโต้ขากระต่าย", 16, 48, 200, 24, 14, C.Text, Enum.Font.GothamMedium)

        local HEIGHT = 8        -- ลอยค้างสูงเท่านี้แล้วตีเลย (ถ้าตีไม่โดนให้ลดลง)
        local Hunt = { Enabled = false, Run = 0, Id = 700000 }
        local skip = setmetatable({}, { __mode = "k" })
        local toggle

        local function parts()
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then return ch, root end
        end

        local function getRemote(name)
            local events = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
            return events and events:FindFirstChild(name)
        end

        local function heldItem()
            local ch = LocalPlayer.Character
            local handle = ch and ch:FindFirstChild("ToolHandle")
            local ref = handle and handle:FindFirstChild("OriginalItem")
            return ref and ref.Value
        end

        -- ใส่ของฝั่งเซิร์ฟเวอร์โดยไม่ต้องถือเอง
        local function equip(item)
            local ev = getRemote("EquipItemHandle")
            if ev and item and heldItem() ~= item then ev:FireServer("FireAllClients", item) end
        end

        -- คืนของในมือเดิมหลังใช้เสร็จ
        local function restoreHand(used)
            local held = heldItem()
            local ev = getRemote(held and "EquipItemHandle" or "UnequipItemHandle")
            if ev then ev:FireServer("FireAllClients", held or used) end
        end

        local function findInInventory(check)
            local inv = LocalPlayer:FindFirstChild("Inventory")
            local best, bestScore = nil, 0
            for _, item in ipairs(inv and inv:GetChildren() or {}) do
                local score = check(item)
                if score and score > bestScore then best, bestScore = item, score end
            end
            return best
        end

        local function getWeapon()
            return findInInventory(function(item)
                local kind = item:GetAttribute("ToolName")
                if kind and kind ~= "Firearm" and kind ~= "ThrownWeapon" and kind ~= "Flamethrower" then
                    return item:GetAttribute("WeaponDamage")
                end
            end)
        end

        local function findFoot()
            local items = workspace:FindFirstChild("Items")
            for _, item in ipairs(items and items:GetChildren() or {}) do
                if item.Name == "Bunny Foot" then return item end
            end
        end

        local function alive(m)
            if not m.Parent or m:GetAttribute("Dead") then return false end
            local npc = m:FindFirstChild("NPC")
            return not (npc and npc:IsA("Humanoid") and npc.Health <= 0)
        end

        local function nearestBunny(pos)
            local folder = workspace:FindFirstChild("Characters")
            local best, bestDist = nil, math.huge
            for _, m in ipairs(folder and folder:GetChildren() or {}) do
                if m.Name == "Bunny" and alive(m) and not m:GetAttribute("Tamed")
                    and (skip[m] or 0) < os.clock() then
                    local d = (m:GetPivot().Position - pos).Magnitude
                    if d < bestDist then best, bestDist = m, d end
                end
            end
            return best
        end

        local function moveTo(cf)
            local ch, root = parts()
            if not ch then return end
            ch:PivotTo(cf)
            root.AssemblyLinearVelocity = Vector3.zero
        end

        -- ลอยเหนือหัวกระต่ายแล้วตีจนตาย (เกิน 12 วิ ข้ามไปตัวอื่น)
        local function attack(bunny, running)
            -- ต้องถืออาวุธเองจริง ๆ เซิร์ฟเวอร์ถึงจะคิดดาเมจ
            local weapon, remote = heldItem(), getRemote("ToolDamageObject")
            if not (weapon and weapon:GetAttribute("WeaponDamage") and remote) then
                hint.Text = "ถือขวาน/อาวุธก่อน"
                task.wait(0.5)
                return
            end
            hint.Text = "เปิดออโต้ขากระต่าย"
            local follow = RunService.Heartbeat:Connect(function()
                if running() and bunny.Parent then
                    moveTo(CFrame.new(bunny:GetPivot().Position + Vector3.new(0, HEIGHT, 0)))
                end
            end)
            local start = os.clock()
            while running() and alive(bunny) and os.clock() - start < 20 do
                if heldItem() ~= weapon then break end
                local _, root = parts()
                if not root then break end
                Hunt.Id += 1
                local hitId = Hunt.Id .. "_" .. math.abs(LocalPlayer.UserId)
                task.spawn(function()
                    pcall(remote.InvokeServer, remote, bunny, weapon, hitId, root.CFrame)
                end)
                task.wait(0.25)
            end
            follow:Disconnect()
            if alive(bunny) then
                skip[bunny] = os.clock() + 30
            else
                skip[bunny] = os.clock() + 120
                task.wait(1.5)      -- รอของดรอป
            end
        end

        -- ลากขากระต่าย กลับมาวางตรงจุดที่กดเปิด
        local function takeFoot(foot)
            local start, stopDrag = getRemote("RequestStartDraggingItem"), getRemote("StopDraggingItem")
            if not (start and stopDrag and Hunt.Home) then return end
            moveTo(CFrame.new(foot:GetPivot().Position + Vector3.new(0, 3, 0)))
            task.wait(0.4)
            start:FireServer(foot)
            task.wait(0.2)
            if foot.Parent then foot:PivotTo(Hunt.Home * CFrame.new(0, 1, -4)) end
            task.wait(0.2)
            stopDrag:FireServer(foot)
        end

        local function stop()
            local ch = LocalPlayer.Character
            if Hunt.Home and Hunt.Char == ch then moveTo(Hunt.Home) end
            if ch and Hunt.Own then
                ch:SetAttribute("DragonCoinBusy", nil)
                ch:SetAttribute("DragonBack", nil)
            end
            Hunt.Own, Hunt.Home = false, nil
        end

        toggle = makeToggle(card, 224, 49, false, function(v)
            Hunt.Enabled = v
            Hunt.Run += 1
            if not v then stop() return end

            local ch, root = parts()
            if not ch then return end
            Hunt.Home = ch:GetAttribute("DragonBack") or root.CFrame   -- จุดที่กดเปิด
            Hunt.Char = ch
            local run = Hunt.Run
            local function running()
                return Hunt.Enabled and Hunt.Run == run and LocalPlayer.Character == ch and parts() ~= nil
            end

            task.spawn(function()
                while running() and ch:GetAttribute("DragonCoinBusy") do task.wait(0.2) end
                if running() then
                    ch:SetAttribute("DragonCoinBusy", true)     -- กันระบบวาปอื่นแย่ง
                    ch:SetAttribute("DragonBack", Hunt.Home)
                    Hunt.Own = true
                end
                while running() do
                    local foot = findFoot()
                    if foot then
                        takeFoot(foot)
                        if running() then toggle.Set(false) end     -- ได้แล้ว วาปกลับและปิด
                        break
                    end
                    local _, hrp = parts()
                    local bunny = nearestBunny(hrp.Position)
                    if bunny then attack(bunny, running) else task.wait(1) end
                end
            end)
        end)

        local restore = ChopRestore
        ChopRestore = function()
            if restore then restore() end
            Hunt.Enabled = false
        end
    end

    ---------- การ์ด ออโต้หนังหมาป่า ----------
    do
        local card = glassCard(tabPages[2], 498, 398, 280, 94, 14)
        label(card, "ออโต้หนังหมาป่า", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        local hint = label(card, "เปิดออโต้หนังหมาป่า", 16, 48, 200, 24, 14, C.Text, Enum.Font.GothamMedium)

        local HEIGHT = 8        -- ลอยค้างสูงเท่านี้แล้วตีเลย (ถ้าตีไม่โดนให้ลดลง)
        local Hunt = { Enabled = false, Run = 0, Id = 900000 }
        local skip = setmetatable({}, { __mode = "k" })
        local toggle

        local function parts()
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then return ch, root end
        end

        local function getRemote(name)
            local events = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
            return events and events:FindFirstChild(name)
        end

        local function heldItem()
            local ch = LocalPlayer.Character
            local handle = ch and ch:FindFirstChild("ToolHandle")
            local ref = handle and handle:FindFirstChild("OriginalItem")
            return ref and ref.Value
        end

        -- ใส่ของฝั่งเซิร์ฟเวอร์โดยไม่ต้องถือเอง
        local function equip(item)
            local ev = getRemote("EquipItemHandle")
            if ev and item and heldItem() ~= item then ev:FireServer("FireAllClients", item) end
        end

        -- คืนของในมือเดิมหลังใช้เสร็จ
        local function restoreHand(used)
            local held = heldItem()
            local ev = getRemote(held and "EquipItemHandle" or "UnequipItemHandle")
            if ev then ev:FireServer("FireAllClients", held or used) end
        end

        local function findInInventory(check)
            local inv = LocalPlayer:FindFirstChild("Inventory")
            local best, bestScore = nil, 0
            for _, item in ipairs(inv and inv:GetChildren() or {}) do
                local score = check(item)
                if score and score > bestScore then best, bestScore = item, score end
            end
            return best
        end

        local function getWeapon()
            return findInInventory(function(item)
                local kind = item:GetAttribute("ToolName")
                if kind and kind ~= "Firearm" and kind ~= "ThrownWeapon" and kind ~= "Flamethrower" then
                    return item:GetAttribute("WeaponDamage")
                end
            end)
        end

        local function findPelt()
            local items = workspace:FindFirstChild("Items")
            for _, item in ipairs(items and items:GetChildren() or {}) do
                if item.Name == "Wolf Pelt" then return item end
            end
        end

        local function alive(m)
            if not m.Parent or m:GetAttribute("Dead") then return false end
            local npc = m:FindFirstChild("NPC")
            return not (npc and npc:IsA("Humanoid") and npc.Health <= 0)
        end

        local function nearestWolf(pos)
            local folder = workspace:FindFirstChild("Characters")
            local best, bestDist = nil, math.huge
            for _, m in ipairs(folder and folder:GetChildren() or {}) do
                if m.Name == "Wolf" and alive(m) and not m:GetAttribute("Tamed")
                    and (skip[m] or 0) < os.clock() then
                    local d = (m:GetPivot().Position - pos).Magnitude
                    if d < bestDist then best, bestDist = m, d end
                end
            end
            return best
        end

        local function moveTo(cf)
            local ch, root = parts()
            if not ch then return end
            ch:PivotTo(cf)
            root.AssemblyLinearVelocity = Vector3.zero
        end

        -- ลอยเหนือหัวหมาป่าแล้วตีจนตาย (เกิน 12 วิ ข้ามไปตัวอื่น)
        local function attack(wolf, running)
            -- ต้องถืออาวุธเองจริง ๆ เซิร์ฟเวอร์ถึงจะคิดดาเมจ
            local weapon, remote = heldItem(), getRemote("ToolDamageObject")
            if not (weapon and weapon:GetAttribute("WeaponDamage") and remote) then
                hint.Text = "ถือขวาน/อาวุธก่อน"
                task.wait(0.5)
                return
            end
            hint.Text = "เปิดออโต้หนังหมาป่า"
            local follow = RunService.Heartbeat:Connect(function()
                if running() and wolf.Parent then
                    moveTo(CFrame.new(wolf:GetPivot().Position + Vector3.new(0, HEIGHT, 0)))
                end
            end)
            local start = os.clock()
            while running() and alive(wolf) and os.clock() - start < 45 do
                if heldItem() ~= weapon then break end
                local _, root = parts()
                if not root then break end
                Hunt.Id += 1
                local hitId = Hunt.Id .. "_" .. math.abs(LocalPlayer.UserId)
                task.spawn(function()
                    pcall(remote.InvokeServer, remote, wolf, weapon, hitId, root.CFrame)
                end)
                task.wait(0.25)
            end
            follow:Disconnect()
            if alive(wolf) then
                skip[wolf] = os.clock() + 30
            else
                skip[wolf] = os.clock() + 120
                task.wait(1.5)      -- รอของดรอป
            end
        end

        -- ลากหนังหมาป่า กลับมาวางตรงจุดที่กดเปิด
        local function takePelt(pelt)
            local start, stopDrag = getRemote("RequestStartDraggingItem"), getRemote("StopDraggingItem")
            if not (start and stopDrag and Hunt.Home) then return end
            moveTo(CFrame.new(pelt:GetPivot().Position + Vector3.new(0, 3, 0)))
            task.wait(0.4)
            start:FireServer(pelt)
            task.wait(0.2)
            if pelt.Parent then pelt:PivotTo(Hunt.Home * CFrame.new(0, 1, -4)) end
            task.wait(0.2)
            stopDrag:FireServer(pelt)
        end

        local function stop()
            local ch = LocalPlayer.Character
            if Hunt.Home and Hunt.Char == ch then moveTo(Hunt.Home) end
            if ch and Hunt.Own then
                ch:SetAttribute("DragonCoinBusy", nil)
                ch:SetAttribute("DragonBack", nil)
            end
            Hunt.Own, Hunt.Home = false, nil
        end

        toggle = makeToggle(card, 224, 49, false, function(v)
            Hunt.Enabled = v
            Hunt.Run += 1
            if not v then stop() return end

            local ch, root = parts()
            if not ch then return end
            Hunt.Home = ch:GetAttribute("DragonBack") or root.CFrame   -- จุดที่กดเปิด
            Hunt.Char = ch
            local run = Hunt.Run
            local function running()
                return Hunt.Enabled and Hunt.Run == run and LocalPlayer.Character == ch and parts() ~= nil
            end

            task.spawn(function()
                while running() and ch:GetAttribute("DragonCoinBusy") do task.wait(0.2) end
                if running() then
                    ch:SetAttribute("DragonCoinBusy", true)     -- กันระบบวาปอื่นแย่ง
                    ch:SetAttribute("DragonBack", Hunt.Home)
                    Hunt.Own = true
                end
                while running() do
                    local pelt = findPelt()
                    if pelt then
                        takePelt(pelt)
                        if running() then toggle.Set(false) end     -- ได้แล้ว วาปกลับและปิด
                        break
                    end
                    local _, hrp = parts()
                    local wolf = nearestWolf(hrp.Position)
                    if wolf then attack(wolf, running) else task.wait(1) end
                end
            end)
        end)

        local restore = ChopRestore
        ChopRestore = function()
            if restore then restore() end
            Hunt.Enabled = false
        end
    end

    ---------- การ์ด คิลออร่า ----------
    do
        local card = glassCard(tabPages[2], 498, 152, 280, 132, 14)
        label(card, "คิลออร่า", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)

        local KA = { Enabled = false, Range = 50, Next = 0, Id = 500000 }
        local busy = setmetatable({}, { __mode = "k" })
        local Players = game:GetService("Players")

        local function heldItem()
            local ch = LocalPlayer.Character
            local handle = ch and ch:FindFirstChild("ToolHandle")
            local ref = handle and handle:FindFirstChild("OriginalItem")
            return ref and ref.Value
        end

        local title = label(card, "เปิดคิลออร่า", 16, 48, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
        title.Name = "KillAuraToggleText"
        makeToggle(card, 224, 49, false, function(v)
            KA.Enabled = v
            title.Text = "เปิดคิลออร่า"
        end)

        local rangeText = label(card, "ระยะ: " .. KA.Range, 16, 80, 200, 20, 13, C.Text, Enum.Font.GothamMedium)
        makeSlider(card, 16, 112, 248, (KA.Range - 1) / 199, function(a)   -- 1 - 200
            KA.Range = math.floor(1 + a * 199 + 0.5)
            rangeText.Text = "ระยะ: " .. KA.Range
        end)

        -- ตีเฉพาะศัตรู/สัตว์ ไม่ตีผู้เล่น สัตว์เลี้ยง เด็กที่หาย และพ่อค้า
        local function isEnemy(m)
            if not m:IsA("Model") or Players:GetPlayerFromCharacter(m) then return false end
            if m:GetAttribute("Tamed") or m:GetAttribute("Owner") then return false end
            if m:GetAttribute("NotAttackable") or m:GetAttribute("Dead") then return false end
            local n = m.Name
            if n:find("Child") or n:find("Kid") or n:find("Trader") then return false end
            local hum = m:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health <= 0 then return false end
            local hp = m:GetAttribute("Health")
            return not (hp and hp <= 0)
        end

        connect(RunService.Heartbeat, function()
            if not KA.Enabled or os.clock() < KA.Next then return end
            KA.Next = os.clock() + 0.15

            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if not (root and hum and hum.Health > 0) then return end

            -- ใช้อาวุธที่ถืออยู่จริงเท่านั้น (เซิร์ฟเวอร์ถึงจะคิดดาเมจ)
            local weapon = heldItem()
            if not weapon then title.Text = "ถือขวาน/อาวุธก่อน" end
            local events = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
            local remote = events and events:FindFirstChild("ToolDamageObject")
            local folder = workspace:FindFirstChild("Characters")
            if not (weapon and remote and folder) then return end

            for _, m in ipairs(folder:GetChildren()) do
                if not busy[m] and isEnemy(m)
                    and (m:GetPivot().Position - root.Position).Magnitude <= KA.Range then
                    busy[m] = true
                    KA.Id += 1
                    local hitId = KA.Id .. "_" .. math.abs(LocalPlayer.UserId)
                    task.spawn(function()
                        local ok, res = pcall(remote.InvokeServer, remote, m, weapon, hitId, root.CFrame)
                        if KA.Enabled then
                            local hit = ok and type(res) == "table" and res.Success
                            title.Text = hit and "ตีโดนแล้ว" or "เซิร์ฟเวอร์ไม่รับการตี"
                        end
                        busy[m] = nil
                    end)
                end
            end
        end)

        local restore = ChopRestore
        ChopRestore = function()
            if restore then restore() end
            KA.Enabled = false
        end
    end

    ---------- แท็บ ดึงของ/ย้ายของ ----------
    tabPages[3] = new("Frame", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1, Visible = false, Parent = p,
    })
    do
        local tp = tabPages[3]
        local places = { "ตัวละคร", "โต๊ะคราฟต์", "ข้างกองไฟ", "กองไฟ" }
        local Bring = { Place = places[1], Amount = 20, Busy = false, Slot = 0, Last = 0 }

        local scroll = new("ScrollingFrame", {
            Position = UDim2.fromOffset(200, 142), Size = UDim2.fromOffset(582, H - 150),
            CanvasSize = UDim2.fromOffset(0, 540), BackgroundTransparency = 1,
            BorderSizePixel = 0, ScrollBarThickness = 4,
            ScrollingDirection = Enum.ScrollingDirection.Y, Parent = tp,
        })

        local function button(parent, x, y, w, h, text, z)
            return new("TextButton", {
                Text = text, AutoButtonColor = false, BorderSizePixel = 0,
                Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
                BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
                TextColor3 = C.Text, Font = Enum.Font.GothamMedium, TextSize = 14,
                TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z or 1, Parent = parent,
            }, { corner(9) })
        end

        ---------- หน้าต่างเลือกรายการ ----------
        local popup
        local function closePopup()
            if popup then popup:Destroy() popup = nil end
        end

        local function openPopup(title, options, isOn, onPick, single)
            closePopup()
            popup = new("Frame", {
                Position = UDim2.fromOffset(204, 142), Size = UDim2.fromOffset(574, H - 154),
                BackgroundColor3 = Color3.fromRGB(20, 20, 22), BorderSizePixel = 0,
                Active = true, ZIndex = 30, Parent = tp,
            }, { corner(12) })
            local head = label(popup, title, 14, 6, 400, 26, 16, C.Text, Enum.Font.GothamBold)
            head.ZIndex = 31
            connect(button(popup, 494, 6, 68, 26, "ปิด", 31).Activated, closePopup)
            local list = new("ScrollingFrame", {
                Position = UDim2.fromOffset(8, 40), Size = UDim2.new(1, -16, 1, -48),
                CanvasSize = UDim2.fromOffset(0, math.ceil(#options / 2) * 34),
                BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
                ZIndex = 31, Parent = popup,
            })
            for i, opt in ipairs(options) do
                local x = (i - 1) % 2 * 278
                local row = button(list, x, math.floor((i - 1) / 2) * 34, 272, 30, "", 32)
                local function paint()
                    local on = isOn(opt.Value)
                    row.Text = (on and "✓  " or "") .. opt.Text
                    row.BackgroundColor3 = on and Color3.fromRGB(95, 95, 105) or Color3.new(0, 0, 0)
                end
                paint()
                connect(row.Activated, function()
                    onPick(opt.Value)
                    if single then closePopup() else paint() end
                end)
            end
        end

        ---------- ระบบดึง ----------
        local function destination()
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if Bring.Place == "ตัวละคร" then
                return root and (root.CFrame * CFrame.new(0, 2, -5)).Position
            end
            local map = workspace:FindFirstChild("Map")
            local camp = map and map:FindFirstChild("Campground")
            if not camp then return nil end
            if Bring.Place == "โต๊ะคราฟต์" then
                local bench = camp:FindFirstChild("CraftingBench", true) or workspace:FindFirstChild("CraftingBench", true)
                return bench and bench:GetPivot().Position + Vector3.new(0, 8, 0)
            end
            local fire = camp:FindFirstChild("MainFire")
            if not fire then return nil end
            local pos = fire:GetPivot().Position
            if Bring.Place == "กองไฟ" then return pos + Vector3.new(0, 12, 0) end
            return pos + Vector3.new(11, 4, 0)
        end

        -- จุดวางแบบเรียงเป็นตาราง ของจะได้ไม่ซ้อนกันจนแลค (แถวละ 6, ชั้นละ 30 ชิ้น)
        local GAP = 4.5
        local function slotPosition(dest)
            if os.clock() - Bring.Last > 10 then Bring.Slot = 0 end    -- เว้นไปนาน เริ่มแถวแรกใหม่
            local i = Bring.Slot
            local col, row, layer = i % 6 - 2.5, math.floor(i / 6) % 5, math.floor(i / 30) % 4
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local forward = Vector3.xAxis                              -- ข้างกองไฟ: เรียงออกห่างจากไฟ
            if Bring.Place == "ตัวละคร" and root then
                local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
                if look.Magnitude > 0.1 then forward = look.Unit end
            end
            local right = forward:Cross(Vector3.yAxis)
            return dest + forward * (row * GAP) + right * (col * GAP) + Vector3.new(0, layer * 3, 0)
        end

        -- ดึงของ 1 ชิ้น (ทีละชิ้น หลายการ์ดจะต่อคิวกัน)
        local function pull(m)
            while Bring.Busy do task.wait(0.05) end
            local events = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
            local start = events and events:FindFirstChild("RequestStartDraggingItem")
            local stop = events and events:FindFirstChild("StopDraggingItem")
            local dest = destination()
            if not (start and stop and dest and m.Parent and m.PrimaryPart) then return false end
            -- กองไฟ/โต๊ะคราฟต์ ต้องปล่อยลงจุดเดียว ส่วนที่อื่นเรียงเป็นตาราง
            local grid = Bring.Place == "ตัวละคร" or Bring.Place == "ข้างกองไฟ"
            if (m.PrimaryPart.Position - dest).Magnitude <= (grid and 30 or 6) then return false end
            Bring.Busy = true
            local moved = false
            pcall(function()
                start:FireServer(m)
                task.wait(0.15)
                if m.Parent and m.PrimaryPart then
                    m:PivotTo(CFrame.new(grid and slotPosition(dest) or dest))
                    m.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
                    m.PrimaryPart.AssemblyAngularVelocity = Vector3.zero
                    Bring.Slot += 1
                    Bring.Last = os.clock()
                    moved = true
                end
                task.wait(0.1)
                stop:FireServer(m)
                task.wait(grid and 0.1 or 0.5)     -- เว้นจังหวะ ไม่ให้ของถมพร้อมกัน
            end)
            Bring.Busy = false
            return moved
        end

        local function floorItems()
            local folder = workspace:FindFirstChild("Items")
            local out = {}
            for _, m in ipairs(folder and folder:GetChildren() or {}) do
                if m:IsA("Model") and m.PrimaryPart and not m.Name:find("Chest") then out[#out + 1] = m end
            end
            return out
        end

        ---------- การ์ด ดึงไปที่ ----------
        local thai = {}     -- ชื่อในเกม -> ชื่อไทย
        do
            local card = glassCard(scroll, 4, 10, 280, 152, 14)
            label(card, "ดึงไปที่ 📍", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
            local box = button(card, 16, 42, 248, 30, Bring.Place .. "  ▼")
            connect(box.Activated, function()
                local opts = {}
                for _, n in ipairs(places) do opts[#opts + 1] = { Text = n, Value = n } end
                openPopup("เลือกเป้าหมายการดึง", opts, function(v) return v == Bring.Place end, function(v)
                    Bring.Place = v
                    box.Text = v .. "  ▼"
                end, true)
            end)
            local text = label(card, "จำนวนต่อชนิด: " .. Bring.Amount, 16, 86, 248, 20, 13, C.Text, Enum.Font.GothamMedium)
            makeSlider(card, 16, 122, 248, (Bring.Amount - 1) / 99, function(a)
                Bring.Amount = math.floor(1 + a * 99 + 0.5)
                text.Text = "จำนวนต่อชนิด: " .. Bring.Amount
            end)
        end

        ---------- การ์ดแต่ละหมวด ----------
        local function category(x, y, title, pickText, toggleText, list)
            local card = glassCard(scroll, x, y, 280, 120, 14)
            label(card, title, 16, 10, 248, 24, 16, C.Text, Enum.Font.GothamBold)
            local chosen, opts = {}, {}
            for _, e in ipairs(list) do
                thai[e[1]] = e[2]
                opts[#opts + 1] = { Text = e[2], Value = e[1] }
            end
            local box = button(card, 16, 42, 248, 30, pickText .. "  ▼")
            connect(box.Activated, function()
                openPopup(pickText, opts, function(v) return chosen[v] end, function(v)
                    chosen[v] = not chosen[v] or nil
                    local names = {}
                    for _, e in ipairs(list) do
                        if chosen[e[1]] then names[#names + 1] = e[2] end
                    end
                    box.Text = (#names > 0 and table.concat(names, ", ") or pickText) .. "  ▼"
                end)
            end)
            label(card, toggleText, 16, 82, 190, 24, 14, C.Text, Enum.Font.GothamMedium)
            local on, run = false, 0
            makeToggle(card, 224, 83, false, function(v)
                on = v
                run += 1
                if not v then return end
                local id = run
                task.spawn(function()
                    local count, pulled = {}, {}
                    while on and run == id and tp:IsDescendantOf(game) do
                        for _, m in ipairs(floorItems()) do
                            if not (on and run == id) then break end
                            local n = m.Name
                            if chosen[n] and not pulled[m] and (count[n] or 0) < Bring.Amount and pull(m) then
                                pulled[m] = true
                                count[n] = (count[n] or 0) + 1
                            end
                        end
                        task.wait(0.5)
                    end
                end)
            end)
        end

        category(298, 10, "อาหาร 🍇", "เลือกอาหาร", "ดึงอาหารที่เลือก", {
            { "Apple", "แอปเปิล" }, { "Berry", "เบอร์รี่" }, { "Cake", "เค้ก" }, { "Carrot", "แครอท" },
            { "Corn", "ข้าวโพด" }, { "Ribs", "ซี่โครง" }, { "Stew", "สตูว์" }, { "Hearty Stew", "สตูว์เข้มข้น" },
            { "Morsel", "เนื้อชิ้นเล็ก" }, { "Steak", "สเต็ก" }, { "Mackerel", "ปลาแมคเคอเรล" },
            { "Salmon", "ปลาแซลมอน" }, { "Strawberry", "สตรอว์เบอร์รี่" }, { "Pumpkin", "ฟักทอง" },
            { "Pumpkin Soup", "ซุปฟักทอง" },
        })
        category(4, 172, "เชื้อเพลิง 🔥", "เลือกเชื้อเพลิง", "ดึงเชื้อเพลิงที่เลือก", {
            { "Sapling", "ต้นกล้า" }, { "Chair", "เก้าอี้" }, { "Coal", "ถ่านหิน" },
            { "Fuel Canister", "ถังน้ำมัน" }, { "Biofuel", "เชื้อเพลิงชีวภาพ" }, { "Log", "ท่อนไม้" },
        })
        category(298, 140, "เศษเหล็ก 🧲", "เลือกเศษเหล็ก", "ดึงเศษเหล็ก", {
            { "Bolt", "น็อต" }, { "Broken Fan", "พัดลมพัง" }, { "Broken Microwave", "ไมโครเวฟพัง" },
            { "Metal Chair", "เก้าอี้เหล็ก" }, { "Old Car Engine", "เครื่องยนต์เก่า" }, { "Old Radio", "วิทยุเก่า" },
            { "Sheet Metal", "แผ่นเหล็ก" }, { "Tyre", "ยางรถ" }, { "UFO Junk", "ขยะยูเอฟโอ" },
            { "UFO Scrap", "เศษยูเอฟโอ" }, { "Washing Machine", "เครื่องซักผ้า" },
            { "Alien Battery", "แบตเตอรี่เอเลี่ยน" }, { "Feather", "ขนนก" }, { "Cultist Gem", "อัญมณีสาวก" },
            { "Defense Blueprint", "พิมพ์เขียวป้องกัน" }, { "Old Flashlight", "ไฟฉายเก่า" },
            { "Strong Flashlight", "ไฟฉายแรง" },
        })
        category(4, 302, "อาวุธ 🗡️", "เลือกอาวุธ", "ดึงอาวุธ", {
            { "Bandage", "ผ้าพันแผล" }, { "Iron Body", "เกราะเหล็ก" }, { "Leather Body", "เกราะหนัง" },
            { "MedKit", "กล่องปฐมพยาบาล" }, { "Revolver", "ปืนลูกโม่" }, { "Revolver Ammo", "กระสุนลูกโม่" },
            { "Rifle", "ปืนไรเฟิล" }, { "Rifle Ammo", "กระสุนไรเฟิล" }, { "Strong Axe", "ขวานแข็งแรง" },
            { "Spear", "หอก" }, { "Poison Spear", "หอกพิษ" }, { "Blowpipe", "ลูกดอกเป่า" },
            { "Tactical Shotgun", "ลูกซองยุทธวิธี" }, { "Giant Sack", "กระสอบยักษ์" }, { "Good Sack", "กระสอบดี" },
            { "Laser Sword", "ดาบเลเซอร์" }, { "Raygun", "ปืนรังสี" }, { "Morningstar", "กระบองหนาม" },
            { "Katana", "ดาบคาตานะ" }, { "Ice Sword", "ดาบน้ำแข็ง" }, { "Crossbow", "หน้าไม้" },
            { "Ice Bow", "ธนูน้ำแข็ง" }, { "Flamethrower", "ปืนพ่นไฟ" },
            { "NecromancerStaff", "คทาหมอผี" }, { "DissolveRay", "ปืนรังสีสลาย" },
        })
        category(298, 270, "เควสต์ & กุญแจ 🔑", "เลือกเควสต์ไอเทม", "ดึงเควสต์ไอเทม", {
            { "Crystal Skull Key", "กุญแจกะโหลกคริสตัล" }, { "Dino Kid's Lunchbox", "กล่องข้าวเด็กไดโน" },
            { "Dino Kid's Yoyo", "โยโย่เด็กไดโน" }, { "Squid Kid's Lunchbox", "กล่องข้าวเด็กหมึก" },
            { "Kraken Kid's Seashell", "เปลือกหอยเด็กคราเคน" }, { "Old Taming Flute", "ขลุ่ยฝึกสัตว์เก่า" },
            { "Cake", "เค้ก" }, { "Anvil Part 1", "ชิ้นส่วนทั่ง 1" }, { "Anvil Part 2", "ชิ้นส่วนทั่ง 2" },
            { "Anvil Part 3", "ชิ้นส่วนทั่ง 3" }, { "Cultist Gem", "อัญมณีสาวก" },
            { "Defense Blueprint", "พิมพ์เขียวป้องกัน" },
        })

        ---------- การ์ด ไอเทมบนพื้น ----------
        do
            local card = glassCard(scroll, 4, 432, 280, 90, 14)
            label(card, "ไอเทมบนพื้น (รีเฟรชออโต้)", 16, 10, 248, 24, 15, C.Text, Enum.Font.GothamBold)
            local box = button(card, 16, 44, 248, 30, "ดึงไอเทม (เลือกปุ๊บดึงปั๊บ)  ▼")
            connect(box.Activated, function()
                local count, opts = {}, {}
                for _, m in ipairs(floorItems()) do count[m.Name] = (count[m.Name] or 0) + 1 end
                for n, c in pairs(count) do
                    opts[#opts + 1] = { Text = (thai[n] or n) .. " (" .. c .. ")", Value = n }
                end
                table.sort(opts, function(a, b) return a.Value < b.Value end)
                openPopup("ไอเทมบนพื้น", opts, function() return false end, function(name)
                    local amount = Bring.Amount
                    task.spawn(function()
                        local done = 0
                        for _, m in ipairs(floorItems()) do
                            if done >= amount then break end
                            if m.Name == name and pull(m) then done += 1 end
                        end
                    end)
                end, true)
            end)
        end
    end

    ---------- แท็บ เทเลพอร์ต ----------
    tabPages[4] = new("Frame", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1, Visible = false, Parent = p,
    })
    do
        local card = glassCard(tabPages[4], 204, 152, 280, 100, 14)
        new("TextLabel", {
            Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(248, 24),
            BackgroundTransparency = 1, Text = "วาปไปกองไฟ", TextColor3 = C.Text,
            Font = Enum.Font.GothamBold, TextSize = 16,
            TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
        })
        local btn = new("TextButton", {
            Position = UDim2.fromOffset(164, 52), Size = UDim2.fromOffset(100, 34),
            BackgroundColor3 = Color3.fromRGB(238, 238, 242), BorderSizePixel = 0,
            Text = "กด", TextColor3 = Color3.fromRGB(20, 20, 20),
            Font = Enum.Font.GothamBold, TextSize = 14, Parent = card,
        }, { corner(9) })

        connect(btn.Activated, function()
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local map = workspace:FindFirstChild("Map")
            local camp = map and map:FindFirstChild("Campground")
            local fire = camp and camp:FindFirstChild("MainFire")
            if not (root and fire) then return end

            local pos = fire:GetPivot().Position
            local spot = pos + Vector3.new(11, 5, 0)    -- ข้างกองไฟ ไม่ทับไฟ
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { ch, fire }
            params.RespectCanCollide = true
            local hit = workspace:Raycast(pos + Vector3.new(11, 15, 0), Vector3.new(0, -40, 0), params)
            if hit then spot = hit.Position + Vector3.new(0, 4, 0) end

            ch:PivotTo(CFrame.lookAt(spot, Vector3.new(pos.X, spot.Y, pos.Z)))
            root.AssemblyLinearVelocity = Vector3.zero
        end)
    end

    new("Frame", {
        Position = UDim2.fromOffset(196, 135), Size = UDim2.fromOffset(582, 1),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = p,
    })
end

---------- การตั้งค่า ----------
local Cursor = {
    Enabled = false,                 -- รันแล้วปิดไว้ก่อน
    Color   = Color3.new(1, 1, 1),
    Rainbow = false,
    Speed   = 3,
    Size    = 26,                    -- ความสูงของเคอร์เซอร์ (px)
}

-- เคอร์เซอร์ที่เราวาดเอง (ลอยตามเมาส์) เป็นลูกศรคลาสสิก ขอบดำ ข้างในขาว
-- วาดจากแท่งสี่เหลี่ยมเล็ก ๆ ที่คำนวณจากรูปทรงลูกศร ไม่ต้องใช้รูป/ไฟล์ภายนอก
local CursorGui = new("ScreenGui", {
    Name = GUI_NAME .. "_Cursor", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 1000, Parent = parentGui,
})

local ARROW = {                       -- จุดมุมของลูกศร (ปลายแหลมอยู่ที่ 0,0)
    { 0, 0 }, { 0, 16 }, { 4, 12.5 }, { 7, 19 }, { 9.5, 18 }, { 6.5, 11.5 }, { 11.5, 11.5 },
}
local AW, AH, PAD = 12, 19, 2         -- กว้าง / สูง / ขอบเผื่อ (หน่วยของรูปทรง)
local BW, BH = AW + PAD * 2, AH + PAD * 2

-- หาช่วง x ที่รูปทรงลูกศรครอบคลุมที่ความสูง y
local function arrowSpans(y)
    local xs = {}
    for i = 1, #ARROW do
        local a, b = ARROW[i], ARROW[i % #ARROW + 1]
        if (a[2] <= y and b[2] > y) or (b[2] <= y and a[2] > y) then
            local t = (y - a[2]) / (b[2] - a[2])
            table.insert(xs, a[1] + t * (b[1] - a[1]))
        end
    end
    table.sort(xs)
    local out = {}
    for i = 1, #xs - 1, 2 do table.insert(out, { xs[i], xs[i + 1] }) end
    return out
end

-- ใช้ Frame ธรรมดา แล้วย้อมสีที่ชิ้นสีขาวข้างในโดยตรง (ไม่พึ่ง GroupColor3 ที่บาง executor ใช้ไม่ได้)
local CursorFill = {}
local CursorBox = new("Frame", {
    BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 10,
    AnchorPoint = Vector2.new(PAD / BW, PAD / BH),     -- ให้ปลายลูกศรตรงกับตำแหน่งเมาส์
    Size = UDim2.fromOffset(BW * 1.4, BH * 1.4), Parent = CursorGui,
})
do
    local ROWS, T = 40, 1.1
    local rowH = AH / ROWS
    local function rect(x, y, w, h, col, z)
        return new("Frame", {
            Position = UDim2.fromScale((x + PAD) / BW, (y + PAD) / BH),
            Size = UDim2.fromScale(w / BW, h / BH),
            BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = z or 1, Parent = CursorBox,
        })
    end
    for r = 0, ROWS - 1 do              -- ชั้นขอบดำ (ขยายออกไปรอบด้าน)
        local y = (r + 0.5) * rowH
        for _, sp in ipairs(arrowSpans(y)) do
            rect(sp[1] - T, y - rowH / 2 - T, sp[2] - sp[1] + T * 2, rowH + T * 2, Color3.new(0, 0, 0), 1)
        end
    end
    for r = 0, ROWS - 1 do              -- ชั้นสีขาวข้างใน
        local y = (r + 0.5) * rowH
        for _, sp in ipairs(arrowSpans(y)) do
            table.insert(CursorFill, rect(sp[1], y - rowH / 2, sp[2] - sp[1], rowH * 1.08, Color3.new(1, 1, 1), 2))
        end
    end
end

do
    local p = pages.settings

    -- หน้าการตั้งค่าเลื่อนขึ้น-ลงได้ (ไม่ต้องขยายหน้าต่าง)
    -- การ์ดด้านล่างยังเรียก glassCard(p, x, y, ...) ด้วยพิกัดหน้าต่างเหมือนเดิม ตัวนี้แปลงให้เอง
    local SC_X, SC_Y = 178, 40
    local sp = new("ScrollingFrame", {
        Position = UDim2.fromOffset(SC_X, SC_Y), Size = UDim2.fromOffset(W - SC_X, H - SC_Y),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = Color3.fromRGB(210, 210, 215), ScrollBarImageTransparency = 0.35,
        ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.fromOffset(0, H),
        Parent = p,
    })
    local scBottom = 0
    local baseGlassCard = glassCard
    local function glassCard(_, x, y, w, h, r)
        scBottom = math.max(scBottom, y - SC_Y + h)
        return baseGlassCard(sp, x - SC_X, y - SC_Y, w, h, r)
    end

    ----- การ์ด Background (ย้ายมาจากหน้าหลัก) -----
    local bgCard = glassCard(p, 204, 54, 280, 140, 14)
    label(bgCard, "Background", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(bgCard, "Show image", 16, 50, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    makeToggle(bgCard, 224, 51, true, function(v)
        BG.Enabled = v
        BG.Apply()
    end)
    label(bgCard, "Opacity", 16, 88, 120, 20, 14, C.Text, Enum.Font.GothamMedium)
    local opLb = label(bgCard, "60%", 204, 88, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(bgCard, 16, 122, 248, BG.Opacity, function(a)
        BG.Opacity = a
        opLb.Text = math.floor(a * 100 + 0.5) .. "%"
        BG.Apply()
    end)

    ----- การ์ด UI: ปรับขนาด + ล็อก -----
    local uiCard = glassCard(p, 204, 208, 280, 152, 14)
    label(uiCard, "UI", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(uiCard, "UI size", 16, 50, 120, 20, 14, C.Text, Enum.Font.GothamMedium)
    local sizeLb = label(uiCard, "100%", 204, 50, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(uiCard, 16, 84, 248, 0.5, function(a)          -- 50% - 150%
        local v = 0.5 + a
        v = math.floor(v * 20 + 0.5) / 20                       -- ขยับทีละ 5%
        sizeLb.Text = math.floor(v * 100 + 0.5) .. "%"
        setUserScale(v)
    end)
    label(uiCard, "Lock UI (no dragging)", 16, 108, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    makeToggle(uiCard, 224, 109, false, function(v) UIState.Locked = v end)

    ----- การ์ดกันโปรดีด: กันคนอื่นดีด/หวี่ยงเราออกนอกแมพ -----
    local afCard = glassCard(p, 204, 374, 280, 98, 14)
    label(afCard, "กันโปรดีด", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(afCard, "เปิดกันโปรดีด", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    label(afCard, "กันโดนดีด/หวี่ยงออกนอกแมพ", 16, 68, 250, 18, 11, C.Sub, Enum.Font.Gotham)

    -- วิธีทำงาน (ป้องกันตัวเองอย่างเดียว):
    --  1) ปิดการชนกับตัวละครของผู้เล่นคนอื่น (โปรดีดใช้การชนด้วยความเร็วสูงเป็นตัวดีดเรา)
    --  2) ถ้าตัวเราโดนความเร็ว/แรงหมุนผิดปกติ จะเคลียร์ความเร็วทิ้งทันที
    --  3) ถ้าโดนดีดไปไกลแล้ว จะดึงกลับไปจุดปลอดภัยล่าสุด
    local AF = { Enabled = true, FlingUntil = 0, LastSafe = nil }   -- เปิดตั้งแต่เริ่มรัน
    local changed = setmetatable({}, { __mode = "k" })   -- ชิ้นส่วนที่เราปิดการชนไว้

    local function restoreCollide()
        for part in pairs(changed) do
            if part.Parent then part.CanCollide = true end
            changed[part] = nil
        end
    end
    AFRestore = restoreCollide

    makeToggle(afCard, 224, 41, true, function(v)
        AF.Enabled = v
        if not v then
            restoreCollide()
            AF.LastSafe = nil
            AF.FlingUntil = 0
        end
    end)

    connect(RunService.Stepped, function()
        if not AF.Enabled then return end
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LocalPlayer and pl.Character then
                for _, part in ipairs(pl.Character:GetChildren()) do
                    if part:IsA("BasePart") and part.CanCollide then
                        changed[part] = true
                        part.CanCollide = false
                    end
                end
            end
        end
    end)

    connect(RunService.Heartbeat, function()
        if not AF.Enabled then return end
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (root and hum) or hum.Health <= 0 then
            AF.LastSafe = nil
            return
        end
        if hum.SeatPart then                    -- นั่งรถ/เก้าอี้อยู่ ไม่ยุ่ง
            AF.LastSafe = root.CFrame
            return
        end
        if SelfMove.Run or SelfMove.Fly then      -- เราวิ่งเร็ว/บินเอง ไม่ใช่โดนดีด
            AF.LastSafe = root.CFrame
            AF.FlingUntil = 0
            return
        end
        local v = root.AssemblyLinearVelocity
        local flat = Vector3.new(v.X, 0, v.Z).Magnitude
        local spin = root.AssemblyAngularVelocity.Magnitude
        local now = os.clock()
        if flat > 150 or math.abs(v.Y) > 500 or spin > 60 then
            AF.FlingUntil = now + 0.8
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
        if now < AF.FlingUntil then
            if AF.LastSafe and (root.Position - AF.LastSafe.Position).Magnitude > 20 then
                root.CFrame = AF.LastSafe
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end
        else
            AF.LastSafe = root.CFrame
        end
    end)
    connect(LocalPlayer.CharacterAdded, function() AF.LastSafe = nil end)

    ----- การ์ดปลดล็อคมุมมอง: ซูมออก/เข้าได้อิสระ + ปลดล็อคกล้องที่เกมบังคับไว้ -----
    -- วิธีทำงาน: ขยายระยะซูมสูงสุด/ต่ำสุด, ตั้งโหมดกล้องเป็นแบบปกติ (ไม่ล็อกบุคคลที่ 1),
    -- และถ้าเกมบังคับกล้องเป็น Scriptable/Fixed จะดึงกลับเป็น Custom ให้ตามตัวละคร
    -- (ปิดสวิตช์แล้วคืนค่าเดิมทั้งหมด)
    local camCard = glassCard(p, 204, 480, 280, 44, 14)
    label(camCard, "ปลดล็อคมุมมอง", 16, 10, 200, 24, 14, C.Text, Enum.Font.GothamMedium)

    local CamUnlock = { Enabled = false, Saved = nil }

    local function camSave()
        if CamUnlock.Saved then return end
        local ok = pcall(function()
            CamUnlock.Saved = {
                Max = LocalPlayer.CameraMaxZoomDistance,
                Min = LocalPlayer.CameraMinZoomDistance,
                Mode = LocalPlayer.CameraMode,
            }
        end)
        if not ok then CamUnlock.Saved = nil end
    end

    local function camRestore()
        local sv = CamUnlock.Saved
        CamUnlock.Saved = nil
        if not sv then return end
        pcall(function()
            LocalPlayer.CameraMaxZoomDistance = sv.Max
            LocalPlayer.CameraMinZoomDistance = sv.Min
            LocalPlayer.CameraMode = sv.Mode
        end)
    end
    CamRestore = camRestore

    local function camApply()
        pcall(function()
            LocalPlayer.CameraMode = Enum.CameraMode.Classic          -- ยกเลิกล็อกบุคคลที่ 1
            LocalPlayer.CameraMaxZoomDistance = 100000                -- ซูมออกได้ไกลมาก
            LocalPlayer.CameraMinZoomDistance = 0.5                   -- ซูมเข้าชิดตัวได้
        end)
        local cam = workspace.CurrentCamera
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if cam and hum and hum.Health > 0 then
            if cam.CameraType == Enum.CameraType.Scriptable or cam.CameraType == Enum.CameraType.Fixed then
                cam.CameraType = Enum.CameraType.Custom
            end
            if cam.CameraSubject ~= hum and not hum.SeatPart then
                cam.CameraSubject = hum
            end
        end
    end

    makeToggle(camCard, 224, 11, false, function(v)
        CamUnlock.Enabled = v
        if v then
            camSave()
            camApply()
        else
            camRestore()
        end
    end)

    connect(RunService.RenderStepped, function()
        if CamUnlock.Enabled then camApply() end    -- เกมบางเกมตั้งค่ากล้องกลับทุกเฟรม เลยย้ำไว้
    end)

    ----- การ์ดกันสั่น: กันกล้อง/หน้าจอสั่นจากเอฟเฟกต์ของเกม -----
    -- วิธีทำงาน: หลังกล้องของ Roblox คำนวณเสร็จ จะจำตำแหน่งกล้องที่ "นิ่ง" ไว้ แล้วก่อนวาดภาพ
    -- จะวางกล้องกลับเป็นตำแหน่งนั้น สคริปต์เกมที่มาเขย่ากล้องทีหลังเลยไม่มีผล
    -- และรีเซ็ต Humanoid.CameraOffset (ตัวที่เกมชอบใช้เขย่ากล้อง) เป็น 0 ทุกเฟรม
    local shCard = glassCard(p, 204, 538, 280, 98, 14)
    label(shCard, "กันสั่น", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(shCard, "เปิดกันสั่น", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    label(shCard, "กันกล้องสั่นจากระเบิด/ชน/เอฟเฟกต์เกม", 16, 68, 252, 18, 11, C.Sub, Enum.Font.Gotham)

    local Shake = { Enabled = false, Clean = nil }
    local BIND_A, BIND_B = "DragonAntiShakeA", "DragonAntiShakeB"
    pcall(function() RunService:UnbindFromRenderStep(BIND_A) end)    -- กันชื่อซ้ำถ้ารันสคริปต์ซ้อน
    pcall(function() RunService:UnbindFromRenderStep(BIND_B) end)

    RunService:BindToRenderStep(BIND_A, Enum.RenderPriority.Camera.Value + 1, function()
        if not Shake.Enabled then
            Shake.Clean = nil
            return
        end
        local cam = workspace.CurrentCamera
        if not cam or cam.CameraType == Enum.CameraType.Scriptable then   -- เกมคุมกล้องเอง (คัตซีน) ไม่ยุ่ง
            Shake.Clean = nil
            return
        end
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.CameraOffset ~= Vector3.zero then hum.CameraOffset = Vector3.zero end
        Shake.Clean = cam.CFrame
    end)
    RunService:BindToRenderStep(BIND_B, Enum.RenderPriority.Last.Value, function()
        local clean = Shake.Clean
        if not (Shake.Enabled and clean) then return end
        local cam = workspace.CurrentCamera
        if cam and cam.CFrame ~= clean then cam.CFrame = clean end
    end)
    ShakeRestore = function()
        Shake.Enabled = false
        pcall(function() RunService:UnbindFromRenderStep(BIND_A) end)
        pcall(function() RunService:UnbindFromRenderStep(BIND_B) end)
    end

    makeToggle(shCard, 224, 41, false, function(v)
        Shake.Enabled = v
        if not v then Shake.Clean = nil end
    end)

    ----- การ์ด AFK: กันหลุดออกจากเซิร์ฟ -----
    -- Roblox จะเตะคนที่ไม่ขยับ/ไม่กดอะไรประมาณ 20 นาที พอใกล้ถึงเวลาจะส่งสัญญาณ Idled ออกมา
    -- เราดักสัญญาณนั้นแล้วจำลองการคลิกหนึ่งครั้ง Roblox เลยนับเวลาใหม่ (ตัวละครไม่ได้ขยับจริง)
    local akCard = glassCard(p, 498, 426, 280, 98, 14)
    label(akCard, "AFK", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(akCard, "เปิดกันหลุดเซิร์ฟ", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    label(akCard, "ยืน AFK นาน ๆ ได้ ไม่โดนเตะออกเพราะไม่ขยับ", 16, 68, 250, 18, 11, C.Sub, Enum.Font.Gotham)

    local AFK = { Enabled = true }    -- เปิดตั้งแต่เริ่มรัน
    makeToggle(akCard, 224, 41, true, function(v) AFK.Enabled = v end)

    connect(LocalPlayer.Idled, function()
        if not AFK.Enabled then return end
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end)

    ----- การ์ดลดแลค: ปิดเอฟเฟกต์ เงา และอนิเมชันของตัวอื่น -----
    do
        local card = glassCard(p, 498, 538, 280, 98, 14)
        label(card, "ลดแลค", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดลดแลค", 16, 50, 200, 24, 14, C.Text, Enum.Font.GothamMedium)

        local Lighting = game:GetService("Lighting")
        local Lag = { On = false, Run = 0 }
        local saved = setmetatable({}, { __mode = "k" })    -- ค่าเดิม ไว้คืนตอนปิด

        local function set(obj, prop, value)
            pcall(function()
                if obj[prop] == value then return end
                saved[obj] = saved[obj] or {}
                if saved[obj][prop] == nil then saved[obj][prop] = obj[prop] end
                obj[prop] = value
            end)
        end

        local function clean(o)
            if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke")
                or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("PostEffect") then
                set(o, "Enabled", false)
            elseif o:IsA("BasePart") then
                set(o, "CastShadow", false)
            end
        end

        -- หยุดอนิเมชันของมอนสเตอร์/NPC/ผู้เล่นอื่น (ตัวเราไม่โดน)
        local function stopAnimations()
            local folder = workspace:FindFirstChild("Characters")
            for _, m in ipairs(folder and folder:GetChildren() or {}) do
                if m ~= LocalPlayer.Character then
                    local animator = m:FindFirstChildWhichIsA("Animator", true)
                    if animator then
                        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do track:Stop(0) end
                    end
                end
            end
        end

        local function restore()
            Lag.On = false
            Lag.Run += 1
            for obj, props in pairs(saved) do
                for prop, value in pairs(props) do pcall(function() obj[prop] = value end) end
            end
            table.clear(saved)
        end

        local function start()
            Lag.On = true
            Lag.Run += 1
            local run = Lag.Run
            task.spawn(function()
                set(Lighting, "GlobalShadows", false)
                for _, o in ipairs(Lighting:GetDescendants()) do clean(o) end
                for i, o in ipairs(workspace:GetDescendants()) do
                    if Lag.Run ~= run then return end
                    clean(o)
                    if i % 500 == 0 then task.wait() end    -- ทำทีละชุด จะได้ไม่กระตุก
                end
                while Lag.Run == run and card:IsDescendantOf(game) do
                    stopAnimations()
                    task.wait(0.5)
                end
            end)
        end

        connect(workspace.DescendantAdded, function(o)
            if Lag.On then task.defer(clean, o) end
        end)

        local before = ShakeRestore
        ShakeRestore = function()
            if before then before() end
            restore()
        end

        makeToggle(card, 224, 51, false, function(v)
            if v then start() else restore() end
        end)
    end

    ----- การ์ดเคอร์เซอร์เมาส์ -----
    local cc = glassCard(p, 498, 54, 280, 358, 14)
    label(cc, "Mouse Cursor", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(cc, "Enable cursor", 16, 50, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    makeToggle(cc, 224, 51, false, function(v) Cursor.Enabled = v end)

    -- แถว "Color" + วงกลมแสดงสีปัจจุบัน
    label(cc, "Color", 16, 88, 120, 22, 14, C.Text, Enum.Font.GothamMedium)
    local Preview = new("Frame", {
        Position = UDim2.fromOffset(242, 88), Size = UDim2.fromOffset(22, 22),
        BackgroundColor3 = Cursor.Color, BorderSizePixel = 0, Parent = cc,
    }, { corner(11) })
    new("UIStroke", { Color = Color3.fromRGB(110, 112, 120), Thickness = 1, Parent = Preview })

    -- ช่องสีสำเร็จรูป + สายรุ้ง
    local grid = new("Frame", {
        Position = UDim2.fromOffset(16, 120), Size = UDim2.fromOffset(248, 60),
        BackgroundTransparency = 1, Parent = cc,
    }, { new("UIGridLayout", {
        CellSize = UDim2.fromOffset(26, 26), CellPadding = UDim2.fromOffset(7, 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }) })
    local PRESETS = {
        Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 60, 60),  Color3.fromRGB(255, 150, 40),
        Color3.fromRGB(255, 230, 50),  Color3.fromRGB(60, 220, 90),  Color3.fromRGB(50, 220, 230),
        Color3.fromRGB(60, 120, 255),  Color3.fromRGB(150, 80, 255), Color3.fromRGB(255, 90, 200),
        Color3.fromRGB(120, 120, 120), Color3.fromRGB(10, 10, 10),
    }
    local strokes = {}
    local function mark(sel)
        for b, st in pairs(strokes) do
            st.Color = (b == sel) and WHITE or Color3.fromRGB(90, 92, 100)
            st.Thickness = (b == sel) and 2 or 1
        end
    end
    local function swatch(col, isRainbow, order)
        local b = new("TextButton", {
            Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = order,
            BackgroundColor3 = isRainbow and WHITE or col, Parent = grid,
        }, { corner(13) })
        if isRainbow then new("UIGradient", { Color = RAINBOW, Rotation = 45, Parent = b }) end
        strokes[b] = new("UIStroke", { Color = Color3.fromRGB(90, 92, 100), Thickness = 1, Parent = b })
        pressFx(b, 0.9)
        connect(b.MouseButton1Click, function()
            Cursor.Rainbow = isRainbow
            if not isRainbow then Cursor.Color = col end
            mark(b)
        end)
        return b
    end
    local first
    for i, col in ipairs(PRESETS) do
        local b = swatch(col, false, i)
        if i == 1 then first = b end
    end
    swatch(nil, true, #PRESETS + 1)    -- ช่องสายรุ้ง (สีวิ่งเปลี่ยนเอง)
    mark(first)

    -- เลือกสีเองได้ทุกสีจากแถบสีรุ้ง
    label(cc, "Custom color", 16, 190, 160, 20, 14, C.Text, Enum.Font.GothamMedium)
    local hueLb = label(cc, "0°", 204, 190, 60, 20, 13, C.Sub, Enum.Font.GothamMedium, Enum.TextXAlignment.Right)
    makeSlider(cc, 16, 222, 248, 0, function(a)
        Cursor.Rainbow = false
        Cursor.Color = Color3.fromHSV(a, 1, 1)
        hueLb.Text = math.floor(a * 360 + 0.5) .. "°"
        mark(nil)
    end, true)

    label(cc, "Rainbow speed", 16, 252, 160, 20, 14, C.Text, Enum.Font.GothamMedium)
    local spLb = label(cc, tostring(Cursor.Speed), 204, 252, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(cc, 16, 284, 248, (Cursor.Speed - 1) / 9, function(a)
        Cursor.Speed = 1 + math.floor(a * 9 + 0.5)
        spLb.Text = tostring(Cursor.Speed)
    end)

    label(cc, "Size", 16, 314, 160, 20, 14, C.Text, Enum.Font.GothamMedium)
    local szLb = label(cc, Cursor.Size .. "px", 204, 314, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(cc, 16, 346, 248, (Cursor.Size - 16) / 48, function(a)
        Cursor.Size = 16 + math.floor(a * 48 + 0.5)
        szLb.Text = Cursor.Size .. "px"
    end)

    local iconHidden = false   -- เราซ่อนเคอร์เซอร์ของเกมอยู่หรือไม่
    local lastCol
    local function tintCursor(col)
        if col == lastCol then return end
        lastCol = col
        for _, f in ipairs(CursorFill) do f.BackgroundColor3 = col end
    end
    connect(RunService.RenderStepped, function()
        local col = Cursor.Rainbow
            and Color3.fromHSV((os.clock() * Cursor.Speed * 0.1) % 1, 1, 1)
            or Cursor.Color
        Preview.BackgroundColor3 = col
        if not Cursor.Enabled then
            if CursorBox.Visible then CursorBox.Visible = false end
            if iconHidden then
                iconHidden = false
                UserInputService.MouseIconEnabled = true
            end
            return
        end
        iconHidden = true
        UserInputService.MouseIconEnabled = false
        -- UI ปิดอยู่ -> ซ่อนเคอร์เซอร์ทั้งของเราและของเกมไปด้วย (เปิด UI แล้วกลับมาเอง)
        if not (shown or Main.Visible) then
            if CursorBox.Visible then CursorBox.Visible = false end
            return
        end
        local pos = UserInputService:GetMouseLocation()
        local k = Cursor.Size / AH
        CursorBox.Visible = true
        CursorBox.Size = UDim2.fromOffset(BW * k, BH * k)
        CursorBox.Position = UDim2.fromOffset(pos.X, pos.Y)
        tintCursor(col)
    end)

    sp.CanvasSize = UDim2.fromOffset(0, scBottom + 16)
end

--------------------------------------------------
-- เมนูซ้าย + สลับหน้า
--------------------------------------------------
local currentKey
local function navY(i) return 106 + (i - 1) * 41 end

-- แถบไฮไลต์ที่ไหลไปหาเมนูที่เลือก
local navHL = new("Frame", {
    Position = UDim2.fromOffset(12, navY(1)), Size = UDim2.fromOffset(154, 36),
    BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, Parent = Sidebar,
}, { corner(10) })
new("Frame", {
    Position = UDim2.fromOffset(2, 8), Size = UDim2.fromOffset(3, 20),
    BackgroundColor3 = Color3.fromRGB(245, 245, 245), BorderSizePixel = 0, Parent = navHL,
}, { corner(2) })

-- เปลี่ยนหน้าแบบ cross-fade: หน้าเก่าเฟดออกไว ๆ หน้าใหม่ไถลขึ้นมา
local pageTweens = {}
local function fadePage(pg, k, show)
    if pageTweens[k] then pageTweens[k]:Cancel() end
    if show then
        if not pg.Visible then
            pg.GroupTransparency = 1
            pg.Position = UDim2.fromOffset(0, 14)
            pg.Visible = true
        end
        local tw = TweenService:Create(pg, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
        pageTweens[k] = tw
        tw:Play()
    else
        if not pg.Visible then return end
        local tw = TweenService:Create(pg, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { GroupTransparency = 1, Position = UDim2.fromOffset(0, -6) })
        pageTweens[k] = tw
        tw.Completed:Connect(function(state)
            if state == Enum.PlaybackState.Completed then pg.Visible = false end
        end)
        tw:Play()
    end
end

local function showPage(key, instant)
    local changed = (currentKey ~= key)
    currentKey = key
    local animate = (not instant) and Main.Visible and changed
    for k, pg in pairs(pages) do
        if animate then
            fadePage(pg, k, k == key)
        else
            if pageTweens[k] then pageTweens[k]:Cancel() end
            pg.Visible = (k == key)
            pg.GroupTransparency = 0
            pg.Position = UDim2.fromOffset(0, 0)
        end
    end
    for i, it in ipairs(navItems) do
        local on = (it.Key == key)
        TweenService:Create(it.Label, TweenInfo.new(0.2),
            { TextColor3 = on and WHITE or Color3.fromRGB(215, 215, 215) }):Play()
        if on then
            local pos = UDim2.fromOffset(12, navY(i))
            if animate then
                TweenService:Create(navHL, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                    { Position = pos }):Play()
            else
                navHL.Position = pos
            end
        end
    end
end

for i, item in ipairs(NAV) do
    local b = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BackgroundTransparency = 1,
        BorderSizePixel = 0, Position = UDim2.fromOffset(12, navY(i)), Size = UDim2.fromOffset(154, 36),
        Parent = Sidebar,
    }, { corner(10) })
    pressFx(b, 0.96)
    label(b, item.icon, 10, 0, 28, 36, 19, C.Text, Enum.Font.Gotham, Enum.TextXAlignment.Center)
    local lb = label(b, item.name, 42, 0, 108, 36, 18, C.Text, Enum.Font.GothamBold)
    lb.TextStrokeColor3, lb.TextStrokeTransparency = Color3.new(0, 0, 0), 0.55
    navItems[i] = { Key = item.key, Button = b, Label = lb }
    connect(b.MouseButton1Click, function() showPage(item.key) end)
    connect(b.MouseEnter, function()
        if currentKey ~= item.key then
            TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.95 }):Play()
        end
    end)
    connect(b.MouseLeave, function()
        TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
    end)
end
showPage("home", true)

--------------------------------------------------
-- เปิด/ปิด UI
--------------------------------------------------
local function toggleUI()
    if not KeyState.Unlocked then return end
    setShown(not shown)
end

connect(UserInputService.InputBegan, function(i, gp)
    if not gp and i.KeyCode == Enum.KeyCode.RightControl then toggleUI() end
end)

--------------------------------------------------
-- หน้าใส่คีย์ (ต้องใส่คีย์ถูกก่อน ถึงจะเปิด UI หลักได้)
--   กด ENTER -> ตรวจคีย์ (แถบโหลดวิ่ง) -> ผ่านแล้วกด ENTER อีกครั้งเพื่อเข้าใช้งาน
--------------------------------------------------
local VALID_KEY = "DEMO-DRGN-5R9T-8Y2C"
local OPEN_AFTER_KEY = false     -- false = คีย์ผ่านแล้วยังไม่เปิดเมนูหลัก (ต้องแตะ 3 นิ้วเปิดเอง) / true = เปิดให้เลย

local KeyGui = new("ScreenGui", {
    Name = GUI_NAME .. "_Key", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 1001,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, KeyGui) end
KeyGui.Parent = parentGui

do
    local KW, KH = 372, 304
    local BLUE   = Color3.fromRGB(240, 240, 240)   -- (ขาวแทนฟ้า)
    local NAVY   = Color3.fromRGB(8, 8, 8)
    local GREEN  = Color3.fromRGB(255, 255, 255)
    local RED    = Color3.fromRGB(205, 205, 205)
    local DIM    = Color3.fromRGB(128, 128, 128)
    local LINE   = Color3.fromRGB(88, 88, 88)
    local REST_POS = UDim2.new(0.5, 0, 0, 70)

    local card = new("CanvasGroup", {
        Name = "KeyCard", Active = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30),
        Size = UDim2.fromOffset(KW, KH), BackgroundColor3 = NAVY, BackgroundTransparency = 0.03,
        BorderSizePixel = 0, GroupTransparency = 1, Parent = KeyGui,
    }, { corner(18) })
    new("UIStroke", { Color = Color3.fromRGB(110, 110, 110), Transparency = 0.35, Thickness = 1.2, Parent = card })

    -- ย่อ/ขยายให้พอดีจอ
    local sc = new("UIScale", { Parent = card })
    local function fit()
        local vp = workspace.CurrentCamera.ViewportSize
        sc.Scale = math.clamp(math.min((vp.X - 24) / KW, (vp.Y - 90) / KH, 1.25), 0.5, 1.25)
    end
    fit()
    connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fit)

    -- เส้นแสงสีฟ้าที่ขอบบนซ้าย
    new("Frame", {
        Size = UDim2.fromOffset(130, 2), BackgroundColor3 = BLUE, BorderSizePixel = 0, Parent = card,
    }, { new("UIGradient", { Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }) })

    -- มุมกรอบ 4 มุม
    local function bar(x, y, w, h)
        new("Frame", {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = LINE, BorderSizePixel = 0, Parent = card,
        })
    end
    bar(7, 7, 10, 1.5);              bar(7, 7, 1.5, 10)
    bar(KW - 17, 7, 10, 1.5);        bar(KW - 8.5, 7, 1.5, 10)
    bar(7, KH - 8.5, 10, 1.5);       bar(7, KH - 17, 1.5, 10)
    bar(KW - 17, KH - 8.5, 10, 1.5); bar(KW - 8.5, KH - 17, 1.5, 10)

    -- รูปโปรไฟล์ในวงกลม (แทนไอคอนกุญแจ) ใช้รูปเดียวกับโลโก้ที่โหลดจากลิงก์
    local badge = new("ImageLabel", {
        Name = "Badge", Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(46, 46),
        BackgroundColor3 = Color3.fromRGB(20, 20, 20), BorderSizePixel = 0,
        ScaleType = Enum.ScaleType.Crop, Image = "", Parent = card,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })   -- วงกลมเต็ม
    local ring = new("UIStroke", {
        Color = BLUE, Thickness = 2, Transparency = 0.15,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = badge,
    })
    -- สำรอง: ถ้า executor โหลดรูปไม่ได้ จะโชว์ 🔒 แทนจนกว่ารูปจะมา
    local badgeFallback = label(badge, "🔒", 0, 0, 46, 46, 20, WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Center)
    BG.Subscribe(function(a)
        badge.Image = a
        badgeFallback.Visible = false
    end)

    -- หัวข้อ + เปอร์เซ็นต์
    local title  = label(card, "DRAGON HUB", 74, 22, 200, 26, 19, BLUE, Enum.Font.GothamBold)
    local sub    = label(card, "", 74, 41, 200, 16, 11, WHITE, Enum.Font.GothamBold)
    sub.Visible = false   -- ซ่อนข้อความใต้ชื่อ (KEY VERIFICATION) ทุกสถานะ
    local pct    = label(card, "0%", KW - 98, 12, 80, 28, 22, WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
    local pctSub = label(card, "LOCKED", KW - 98, 40, 80, 14, 9, DIM, Enum.Font.GothamBold, Enum.TextXAlignment.Right)

    -- แถบโหลด
    local track = new("Frame", {
        Position = UDim2.fromOffset(18, 82), Size = UDim2.fromOffset(KW - 36, 6),
        BackgroundColor3 = Color3.fromRGB(34, 34, 34), BorderSizePixel = 0, Parent = card,
    }, { corner(3) })
    local fill = new("Frame", {
        Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track,
    }, {
        corner(3),
        new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(110, 110, 110), Color3.fromRGB(255, 255, 255)) }),
    })
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BorderSizePixel = 0, Parent = track,
    }, { corner(6) })
    local status = label(card, "รอใส่คีย์...", 18, 94, KW - 36, 14, 9, DIM, Enum.Font.Gotham)

    -- ข้อความกลาง
    local msg1 = label(card, "กรุณาใส่คีย์เพื่อปลดล็อก", 0, 118, KW, 22, 15, WHITE, Enum.Font.GothamBold,
        Enum.TextXAlignment.Center)
    local msg2 = label(card, "", 0, 143, KW, 18, 12, DIM, Enum.Font.GothamMedium, Enum.TextXAlignment.Center)
    msg2.RichText = true
    msg2.Text = 'ใส่คีย์ให้ถูกต้อง แล้วกด <font color="#ffffff"><b>ENTER</b></font>'

    -- ช่องใส่คีย์
    local boxFrame = new("Frame", {
        Position = UDim2.fromOffset(18, 172), Size = UDim2.fromOffset(KW - 36, 44),
        BackgroundColor3 = Color3.fromRGB(14, 14, 14), BorderSizePixel = 0, Parent = card,
    }, { corner(14) })
    local boxStroke = new("UIStroke", { Color = LINE, Thickness = 1.5, Parent = boxFrame })
    local box = new("TextBox", {
        Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
        Text = "", PlaceholderText = "XXXX-XXXX-XXXX-XXXX", PlaceholderColor3 = Color3.fromRGB(95, 95, 95),
        TextColor3 = WHITE, Font = Enum.Font.Code, TextSize = 17, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Center, Parent = boxFrame,
    })
    local err = label(card, "", 0, 220, KW, 16, 12, RED, Enum.Font.GothamMedium, Enum.TextXAlignment.Center)

    -- ปุ่ม ENTER
    local btn = new("TextButton", {
        Position = UDim2.fromOffset(18, 244), Size = UDim2.fromOffset(KW - 36, 44),
        BackgroundColor3 = WHITE, Text = "", AutoButtonColor = false, BorderSizePixel = 0, Parent = card,
    }, {
        corner(22),
        new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(205, 205, 205), Color3.fromRGB(255, 255, 255)) }),
    })
    local btnLb = label(btn, "ENTER", 0, 0, KW - 36, 44, 16, Color3.fromRGB(10, 10, 10), Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    pressFx(btn, 0.97)

    -- พิมพ์แล้วแปลงเป็นตัวพิมพ์ใหญ่อัตโนมัติ
    connect(box:GetPropertyChangedSignal("Text"), function()
        local t = box.Text
        local u = t:upper()
        if t ~= u then box.Text = u end
    end)

    -- ความคืบหน้า (0-100)
    local prog = new("NumberValue", { Value = 0, Parent = KeyGui })
    connect(prog.Changed, function(v)
        fill.Size = UDim2.fromScale(v / 100, 1)
        knob.Position = UDim2.fromScale(v / 100, 0.5)
        pct.Text = math.floor(v + 0.5) .. "%"
    end)

    local function norm(str) return ((str:gsub("[%s%-]", "")):upper()) end

    local function shake()
        task.spawn(function()
            for _, dx in ipairs({ -10, 10, -7, 7, -3, 3, 0 }) do
                TweenService:Create(card, TweenInfo.new(0.04), { Position = REST_POS + UDim2.fromOffset(dx, 0) }):Play()
                task.wait(0.045)
            end
        end)
    end

    local busy, done = false, false

    local function onVerified()
        busy, done = false, true
        title.Text, title.TextColor3 = "KEY ACCEPTED", GREEN
        sub.Text, pctSub.Text = "READY TO ENTER", "COMPLETE"
        status.Text = "ยืนยันคีย์สำเร็จ"
        msg1.Text = "ปลดล็อกสำเร็จ"
        msg2.Text = 'กด <font color="#ffffff"><b>ENTER</b></font> เพื่อเข้าใช้งาน'
        boxStroke.Color = GREEN
        ring.Color = GREEN
        local bs = new("UIScale", { Parent = badge })   -- เด้งวงกลมนิดนึงตอนคีย์ผ่าน
        TweenService:Create(bs, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = 1.12 }):Play()
        task.delay(0.18, function()
            TweenService:Create(bs, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
        end)
        btnLb.Text = "ENTER"
        btn.BackgroundColor3 = WHITE
    end

    local function enterHub()
        KeyState.Unlocked = true
        TweenService:Create(card, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { GroupTransparency = 1, Position = REST_POS - UDim2.fromOffset(0, 24) }):Play()
        task.delay(0.3, function()
            pcall(function() KeyGui:Destroy() end)
        end)
        if OPEN_AFTER_KEY then setShown(true) end
    end

    local function submit()
        if busy then return end
        if done then enterHub() return end

        if norm(box.Text) ~= norm(VALID_KEY) then
            err.Text = box.Text == "" and "กรุณาใส่คีย์ก่อน" or "คีย์ไม่ถูกต้อง ลองใหม่อีกครั้ง"
            boxStroke.Color = RED
            shake()
            task.delay(1.2, function()
                if not done then boxStroke.Color = LINE end
            end)
            return
        end

        busy = true
        err.Text = ""
        box:ReleaseFocus()
        box.TextEditable = false
        title.Text = "VERIFYING..."
        sub.Text, pctSub.Text = "CHECKING KEY", "LOADING"
        status.Text = "กำลังตรวจสอบคีย์..."
        btn.BackgroundColor3 = Color3.fromRGB(120, 120, 120)
        task.spawn(function()
            local n = 0
            while busy do
                n = n % 3 + 1
                btnLb.Text = "กำลังตรวจสอบ" .. string.rep(".", n)
                task.wait(0.3)
            end
        end)
        prog.Value = 0
        local tw = TweenService:Create(prog, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
            { Value = 100 })
        tw.Completed:Connect(function() onVerified() end)
        tw:Play()
    end

    connect(btn.MouseButton1Click, submit)
    connect(box.FocusLost, function(enterPressed) if enterPressed then submit() end end)

    -- เลื่อนลงมาปรากฏ
    TweenService:Create(card, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        { GroupTransparency = 0, Position = REST_POS }):Play()
end

--------------------------------------------------
-- ลากหน้าต่าง
--------------------------------------------------
do
    local dragging, dragInput, startPos, startMouse, dragTarget

    local function clampPos(x, y)
        local vp = ScreenGui.AbsoluteSize
        local sz = Main.AbsoluteSize
        x = math.clamp(x, sz.X / 2, math.max(sz.X / 2, vp.X - sz.X / 2))
        y = math.clamp(y, sz.Y / 2, math.max(sz.Y / 2, vp.Y - sz.Y / 2))
        return x, y
    end

    connect(DragBar.InputBegan, function(i)
        if dragging or UIState.Locked then return end
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
            and i.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging, dragInput = true, i
        startPos = Main.AbsolutePosition - ScreenGui.AbsolutePosition + Main.AbsoluteSize / 2
        startMouse = Vector2.new(i.Position.X, i.Position.Y)
    end)

    connect(UserInputService.InputChanged, function(i)
        if not dragging then return end
        if dragInput.UserInputType == Enum.UserInputType.Touch then
            if i ~= dragInput then return end
        elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then
            return
        end
        local d = Vector2.new(i.Position.X, i.Position.Y) - startMouse
        local x, y = clampPos(startPos.X + d.X, startPos.Y + d.Y)
        dragTarget = Vector2.new(x, y)      -- ไม่ตั้งตำแหน่งตรง ๆ ให้ค่อย ๆ ไหลตามเอา
    end)

    connect(UserInputService.InputEnded, function(i)
        if dragging and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseButton1) then
            dragging = false
        end
    end)

    -- ไหลตามนิ้วแบบนุ่ม (ยิ่งใกล้เป้าหมายยิ่งช้าลง)
    connect(RunService.RenderStepped, function(dt)
        if not dragTarget then return end
        local cur = Main.AbsolutePosition - ScreenGui.AbsolutePosition + Main.AbsoluteSize / 2
        local d = dragTarget - cur
        if not dragging and d.Magnitude < 0.5 then
            Main.Position = UDim2.fromOffset(dragTarget.X, dragTarget.Y)
            dragTarget = nil
            return
        end
        local a = 1 - math.exp(-dt * 22)
        local n = cur + d * a
        Main.Position = UDim2.fromOffset(n.X, n.Y)
    end)
end

--------------------------------------------------
-- แตะ 3 นิ้ว "พร้อมกัน" 2 ครั้ง เพื่อเปิด/ปิด (มือถือ)
--   ใช้ได้ตอนกำลังเดินอยู่ (นิ้วที่ค้างบนจอยเดินจะไม่ถูกนับ)
--   นับเฉพาะ "กลุ่มนิ้วที่ลงจอพร้อมกัน" ครบ 3 นิ้วพอดี แล้วยกออกเร็ว ๆ
--------------------------------------------------
do
    local REQUIRED_FINGERS = 3
    local REQUIRED_TAPS    = 2
    local SIMUL_WINDOW     = 0.25  -- 3 นิ้วต้องลงจอห่างกันไม่เกินกี่วินาที
    local MAX_HOLD         = 0.6   -- แตะแล้วยกออกภายในกี่วินาที
    local TAP_GAP          = 1.0   -- แตะครั้งที่ 2 ต้องตามมาภายในกี่วินาที

    local touchGroup = {}          -- นิ้ว -> กลุ่มที่มันอยู่
    local groups = {}              -- กลุ่มที่ยังเปิดรับนิ้วใหม่ / ยังมีนิ้วค้าง
    local tapCount, lastTap = 0, 0

    local function finishGroup(g)
        for i, x in ipairs(groups) do
            if x == g then table.remove(groups, i) break end
        end
        local now = os.clock()
        -- กลุ่มที่นับได้: 3 นิ้วพอดี และยกออกครบภายในเวลาที่กำหนด (กลุ่มนิ้วจอยเดินจะค้างนานเลยไม่นับ)
        if g.fired then return end   -- กลุ่มนี้สั่งเปิด/ปิดไปแล้วตอนแตะลง
        if g.n ~= REQUIRED_FINGERS or (now - g.start) > MAX_HOLD then
            if g.n >= 2 then tapCount = 0 end
            return
        end
        if now - lastTap > TAP_GAP then tapCount = 0 end
        lastTap = now
        tapCount += 1
        if tapCount >= REQUIRED_TAPS then
            tapCount = 0
            toggleUI()
        end
    end

    local function release(input)
        local g = touchGroup[input]
        if not g then return end
        touchGroup[input] = nil
        g.alive -= 1
        if g.alive <= 0 then finishGroup(g) end
    end

    connect(UserInputService.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        local now = os.clock()

        -- เก็บกวาดนิ้วที่จบไปแล้วแต่ไม่ได้ยิงอีเวนต์ (กันค้าง)
        for t in pairs(touchGroup) do
            if t.UserInputState == Enum.UserInputState.End
                or t.UserInputState == Enum.UserInputState.Cancel then
                release(t)
            end
        end

        -- หากลุ่มที่ยังอยู่ในช่วง "ลงจอพร้อมกัน" ถ้าไม่มีก็เริ่มกลุ่มใหม่
        local g
        for _, x in ipairs(groups) do
            if now - x.start <= SIMUL_WINDOW then g = x break end
        end
        if not g then
            g = { start = now, n = 0, alive = 0 }
            table.insert(groups, g)
        end
        g.n += 1
        g.alive += 1
        touchGroup[input] = g

        -- แตะครั้งที่ 2: พอนิ้วที่ 3 แตะลงจอก็สลับ UI เลย ไม่ต้องรอยกนิ้ว
        if g.n == REQUIRED_FINGERS and not g.fired
            and tapCount == REQUIRED_TAPS - 1 and (now - lastTap) <= TAP_GAP then
            g.fired = true
            tapCount = 0
            toggleUI()
        end
    end)

    connect(UserInputService.InputEnded, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        release(input)
    end)
end

--------------------------------------------------
-- เก็บกวาดเมื่อรันซ้ำ
--------------------------------------------------
local function cleanup()
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    pcall(function() ScreenGui:Destroy() end)
    pcall(function() CursorGui:Destroy() end)
    pcall(function() KeyGui:Destroy() end)
    pcall(AFRestore)
    pcall(CamRestore)
    pcall(ShakeRestore)
    pcall(SpeedRestore)
    pcall(FlyRestore)
    pcall(NoclipRestore)
    pcall(ChopRestore)
    UserInputService.MouseIconEnabled = true
end
if getgenv then getgenv().LiquidGlassCleanup = cleanup end

return { Window = Main, Pages = pages, Toggle = toggleUI, ShowPage = showPage }
