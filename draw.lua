local DrawingLibrary = {}

DrawingLibrary.Drawings = {}
DrawingLibrary.Instances = {}
DrawingLibrary.ESPConnections = {}

DrawingLibrary.Subjects = {}
DrawingLibrary.SubjectListeners = {}

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer      = Players.LocalPlayer
local Camera           = workspace.CurrentCamera

local function getRoot()
    local ok, hui = pcall(gethui)
    if ok and hui then return hui end
    local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok2 and cg then return cg end
    return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local _guiRoot = getRoot()

local DARK  = Color3.fromRGB(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local MAX_DISPLAY_ORDER = 2147483647
local FADE_TIME  = 0.15
local LERP_SPEED = 10

-- ScreenGui for Highlights and FOV/Circle (things that need UIStroke/UICorner)
local _espGui do
    local sg = Instance.new("ScreenGui")
    sg.Name           = "\0\0ESP"
    sg.IgnoreGuiInset = true
    sg.ResetOnSpawn   = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.DisplayOrder   = MAX_DISPLAY_ORDER
    sg.Parent         = _guiRoot
    _espGui           = sg
end

-- ─── Drawing.new wrappers ───────────────────────────────────────────────────

local drawn = {}

local function newSquare(filled)
    local d = Drawing.new("Square")
    d.Filled = filled or false
    d.Thickness = 1
    d.Visible = false
    d.Transparency = 1
    drawn[#drawn + 1] = d
    return d
end

local function newLine()
    local d = Drawing.new("Line")
    d.Visible = false
    d.Transparency = 1
    drawn[#drawn + 1] = d
    return d
end

local function newText()
    local d = Drawing.new("Text")
    d.Center = true
    d.Outline = true
    d.Font = 2
    d.Size = 13
    d.Visible = false
    drawn[#drawn + 1] = d
    return d
end

local function newCircleDrawing()
    local d = Drawing.new("Circle")
    d.Visible = false
    d.Transparency = 1
    drawn[#drawn + 1] = d
    return d
end

local V = Vector2.new
local floor = math.floor
local min, max, clamp, abs = math.min, math.max, math.clamp, math.abs
local sqrt, atan2, deg, rad, tan, cos, sin = math.sqrt, math.atan2, math.deg, math.rad, math.tan, math.cos, math.sin

-- ─── Colour helpers ─────────────────────────────────────────────────────────

local function lerpColor(a, b, t)
    return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end

local function sampleGradient(colors, t)
    if #colors == 0 then return WHITE end
    if #colors == 1 then return colors[1] end
    t = clamp(t, 0, 1)
    local seg = t * (#colors - 1)
    local idx = floor(seg)
    local frac = seg - idx
    return lerpColor(colors[clamp(idx + 1, 1, #colors)], colors[clamp(idx + 2, 1, #colors)], frac)
end

-- Corner gradient: 3 colors = left, top/bottom, right
-- t goes 0..1 around perimeter: top(0..0.25), right(0.25..0.5), bottom(0.5..0.75), left(0.75..1)
local function sampleCornerGradient(colors, t)
    if #colors < 3 then return sampleGradient(colors, t) end
    local left, mid, right = colors[1], colors[2], colors[3]
    t = t % 1
    if t < 0.125 then return lerpColor(left, mid, t / 0.125)
    elseif t < 0.375 then return mid
    elseif t < 0.5 then return lerpColor(mid, right, (t - 0.375) / 0.125)
    elseif t < 0.625 then return lerpColor(right, mid, (t - 0.5) / 0.125)
    elseif t < 0.875 then return mid
    else return lerpColor(mid, left, (t - 0.875) / 0.125)
    end
end

-- For UIGradient (FOV/Circle fill)
local function buildSequence(colors)
    local n = #colors
    if n == 0 then return ColorSequence.new(WHITE) end
    if n == 1 then return ColorSequence.new(colors[1]) end
    local kps = {}
    for i = 1, n do kps[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), colors[i]) end
    return ColorSequence.new(kps)
end

local function patchColor(colors, index, newColor)
    local copy = {}
    for i, c in ipairs(colors) do copy[i] = c end
    copy[clamp(index, 1, #copy)] = newColor
    return copy, buildSequence(copy)
end

-- ─── Pool helpers (like final_build / good.lua) ─────────────────────────────

local function rectPool(pool, index, at, size, color, alpha)
    local piece = pool[index]
    if not piece then piece = newSquare(true); pool[index] = piece end
    piece.Position = at
    piece.Size = size
    piece.Color = color
    piece.Transparency = alpha or 1
    piece.Visible = true
    return index + 1
end

local function linePool(pool, index, from, to, color, thickness, alpha)
    local piece = pool[index]
    if not piece then piece = newLine(); pool[index] = piece end
    piece.From = from
    piece.To = to
    piece.Color = color
    piece.Thickness = thickness
    piece.Transparency = alpha or 1
    piece.Visible = true
    return index + 1
end

local function hidePool(pool, from)
    for i = from, #pool do pool[i].Visible = false end
end

local function destroyPool(pool)
    for _, d in ipairs(pool) do pcall(function() d:Remove() end) end
end

-- ─── Registry helpers ───────────────────────────────────────────────────────

local function AddDrawing(drawing)
    table.insert(DrawingLibrary.Drawings, drawing)
    return drawing
end

local function AddInstance(instance)
    table.insert(DrawingLibrary.Instances, instance)
    return instance
end

-- ─── Subject (preview) helpers ──────────────────────────────────────────────

local function isSubject(player)
    return type(player) == "table" and player.IsPreview == true
end

function DrawingLibrary:AddSubject(subject)
    if not subject or table.find(self.Subjects, subject) then return subject end
    table.insert(self.Subjects, subject)
    for _, listener in ipairs(self.SubjectListeners) do task.spawn(listener, subject) end
    return subject
end
DrawingLibrary.AttachPreview = DrawingLibrary.AddSubject

local function TrackSubjects(library, target, properties, setup)
    local lower = string.lower(target)
    if lower ~= "preview" and (lower ~= "all" or properties.Preview == false) then return end
    for _, subject in ipairs(library.Subjects) do setup(subject) end
    table.insert(library.SubjectListeners, setup)
end

-- ─── Projection ─────────────────────────────────────────────────────────────

local function Project(player, position)
    if isSubject(player) then
        local point, onScreen = player:Project(position)
        return Vector3.new(point.X, point.Y, 0), onScreen
    end
    return Camera:WorldToViewportPoint(position)
end

local function SubjectHidden(player)
    return isSubject(player) and not player:IsVisible()
end

-- ─── Per-frame guards ───────────────────────────────────────────────────────

local function shouldSkipPlayer(player, properties)
    if properties.TeammatesOnly and not (player.Team ~= nil and player.Team == LocalPlayer.Team) then return true end
    if properties.IgnoreTeammates and player.Team == LocalPlayer.Team and player.Team ~= nil then return true end
    if not player or not player.Parent or not player.Character then return true end
    local humanoid = player.Character:FindFirstChild("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return true end
    return false
end

local function evalVisibility(player, properties)
    if not properties.VisibilityFn then return false, true end
    local vis = properties.VisibilityFn(player)
    if properties.VisibleOnly and not vis then return true, vis end
    if properties.HiddenOnly  and vis     then return true, vis end
    return false, vis
end

-- ─── Dynamic bounding box ───────────────────────────────────────────────────

local BODY_PARTS = {
    "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
    "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg",
}

local function GetDynamicBox(character, player)
    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    local anyOnScreen = false
    local partCount = 0

    for _, name in ipairs(BODY_PARTS) do
        local part = character:FindFirstChild(name)
        if not part or not part:IsA("BasePart") then continue end
        local cf = part.CFrame
        local sz = part.Size * 0.5
        for _, ox in ipairs({sz.X, -sz.X}) do
            for _, oy in ipairs({sz.Y, -sz.Y}) do
                for _, oz in ipairs({sz.Z, -sz.Z}) do
                    local sp, onScreen = Project(player, cf * Vector3.new(ox, oy, oz))
                    if onScreen then
                        anyOnScreen = true
                        if sp.X < minX then minX = sp.X end
                        if sp.X > maxX then maxX = sp.X end
                        if sp.Y < minY then minY = sp.Y end
                        if sp.Y > maxY then maxY = sp.Y end
                    end
                end
            end
        end
        partCount += 1
    end

    if not anyOnScreen or partCount == 0 then return nil, nil, false end
    local pad = 2
    return V(minX - pad, minY - pad), V(maxX - minX + pad * 2, maxY - minY + pad * 2), true
end

local GetCharacterBox = GetDynamicBox

-- ─── Weapon name helper ─────────────────────────────────────────────────────

local function GetWeaponName(player, character, customPath)
    if customPath then
        if typeof(customPath) == "Instance" then return customPath.Name
        elseif type(customPath) == "string" then
            local root = game
            for segment in string.gmatch(customPath, "[^/]+") do
                root = root:FindFirstChild(segment)
                if not root then break end
            end
            if root then return root.Name end
        end
    end
    if character then
        for _, obj in ipairs(character:GetChildren()) do
            if obj:IsA("Tool") then return obj.Name end
        end
    end
    if player then
        local backpack = player:FindFirstChild("Backpack")
        if backpack then
            for _, obj in ipairs(backpack:GetChildren()) do
                if obj:IsA("Tool") then return obj.Name end
            end
        end
    end
    return "None"
end

-- ─── ClearAll ───────────────────────────────────────────────────────────────

function DrawingLibrary:ClearAll()
    for _, conn in pairs(self.ESPConnections) do
        if conn.Disconnect then conn:Disconnect() end
    end
    self.ESPConnections = {}
    for _, drawing in pairs(self.Drawings) do
        if drawing.Remove then drawing:Remove() end
    end
    self.Drawings = {}
    for _, instance in pairs(self.Instances) do
        if instance.Destroy then instance:Destroy() end
    end
    self.Instances = {}
    for _, d in ipairs(drawn) do pcall(function() d:Remove() end) end
    drawn = {}
end

-- ─── Box rendering ──────────────────────────────────────────────────────────
-- Boxes use Drawing.new exclusively.
-- Outline: filled rects 1px larger on each side (like final_build/good.lua)
-- Corner gradient: 1px-wide filled rects along sides, color sampled per segment
-- Fill gradient: horizontal strips with lerped colors

local DEFAULT_GRADIENT = {
    Color3.fromRGB(255, 0,   0),
    Color3.fromRGB(0,   255, 0),
    Color3.fromRGB(0,   0, 255),
}

local CORNER_SEGS_PER_SIDE = 8
local FILL_MAX_STRIPS = 24

local function CreateBoxObjects()
    return {
        bars = {}, outlines = {}, fillStrips = {},
        gradPhase = 0, fillPhase = 0,
        fadeAlpha = 0, hidden = true,
    }
end

local function hideBoxObj(obj)
    if obj.hidden then return end
    obj.hidden = true
    hidePool(obj.bars, 1)
    hidePool(obj.outlines, 1)
    hidePool(obj.fillStrips, 1)
end

local function fadeOutBox(obj, dt)
    if obj.hidden then return end
    obj.fadeAlpha = max(0, (obj.fadeAlpha or 1) - dt / FADE_TIME)
    if obj.fadeAlpha <= 0 then
        hideBoxObj(obj)
        return
    end
    local alpha = obj.fadeAlpha
    for _, d in ipairs(obj.bars) do if d.Visible then d.Transparency = alpha end end
    for _, d in ipairs(obj.outlines) do if d.Visible then d.Transparency = alpha end end
    for _, d in ipairs(obj.fillStrips) do if d.Visible then d.Transparency = alpha end end
end

local function destroyBoxObj(obj)
    destroyPool(obj.bars)
    destroyPool(obj.outlines)
    destroyPool(obj.fillStrips)
end

local function drawBoxFrame(obj, x1, y1, x2, y2, thick, color, outlineColor, alpha)
    local w, h = x2 - x1, y2 - y1
    if w <= 0 or h <= 0 then hidePool(obj.bars, 1); hidePool(obj.outlines, 1); return end

    local i, o = 1, 1

    -- Outlines: filled rects, 1px bigger on each side, DARK
    o = rectPool(obj.outlines, o, V(x1 - 1, y1 - 1), V(w + 2, thick + 2), outlineColor, alpha)
    o = rectPool(obj.outlines, o, V(x1 - 1, y2 - thick - 1), V(w + 2, thick + 2), outlineColor, alpha)
    o = rectPool(obj.outlines, o, V(x1 - 1, y1 - 1), V(thick + 2, h + 2), outlineColor, alpha)
    o = rectPool(obj.outlines, o, V(x2 - thick - 1, y1 - 1), V(thick + 2, h + 2), outlineColor, alpha)

    -- Bars: the actual box lines
    i = rectPool(obj.bars, i, V(x1, y1), V(w, thick), color, alpha)
    i = rectPool(obj.bars, i, V(x1, y2 - thick), V(w, thick), color, alpha)
    i = rectPool(obj.bars, i, V(x1, y1), V(thick, h), color, alpha)
    i = rectPool(obj.bars, i, V(x2 - thick, y1), V(thick, h), color, alpha)

    hidePool(obj.bars, i)
    hidePool(obj.outlines, o)
end

local function drawCornerGradientBox(obj, x1, y1, x2, y2, thick, colors, phase, outlineColor, alpha)
    local w, h = x2 - x1, y2 - y1
    if w <= 0 or h <= 0 then hidePool(obj.bars, 1); hidePool(obj.outlines, 1); return end

    local n = CORNER_SEGS_PER_SIDE
    local total = n * 4
    local i, o = 1, 1

    -- Outlines first
    o = rectPool(obj.outlines, o, V(x1 - 1, y1 - 1), V(w + 2, thick + 2), outlineColor, alpha)
    o = rectPool(obj.outlines, o, V(x1 - 1, y2 - thick - 1), V(w + 2, thick + 2), outlineColor, alpha)
    o = rectPool(obj.outlines, o, V(x1 - 1, y1 - 1), V(thick + 2, h + 2), outlineColor, alpha)
    o = rectPool(obj.outlines, o, V(x2 - thick - 1, y1 - 1), V(thick + 2, h + 2), outlineColor, alpha)

    -- Segments around perimeter with gradient colors
    local segW = w / n
    local segH = h / n

    for s = 0, total - 1 do
        local side = floor(s / n)
        local idx = s % n
        local t = (s / total + phase) % 1
        local c = sampleCornerGradient(colors, t)

        local px, py, sw, sh
        if side == 0 then -- top
            px, py = x1 + idx * segW, y1
            sw, sh = math.ceil(segW) + 1, thick
        elseif side == 1 then -- right
            px, py = x2 - thick, y1 + idx * segH
            sw, sh = thick, math.ceil(segH) + 1
        elseif side == 2 then -- bottom (reversed)
            px, py = x2 - (idx + 1) * segW, y2 - thick
            sw, sh = math.ceil(segW) + 1, thick
        else -- left (reversed)
            px, py = x1, y2 - (idx + 1) * segH
            sw, sh = thick, math.ceil(segH) + 1
        end

        i = rectPool(obj.bars, i, V(floor(px), floor(py)), V(sw, sh), c, alpha)
    end

    hidePool(obj.bars, i)
    hidePool(obj.outlines, o)
end

local function drawFillGradient(obj, x1, y1, w, h, colors, alpha, fillTransparency)
    if h <= 0 or w <= 0 then hidePool(obj.fillStrips, 1); return end
    local fa = alpha * (1 - fillTransparency)
    local strips = min(FILL_MAX_STRIPS, h)
    local fi = 1
    for s = 1, strips do
        local sy1 = floor(h * (s - 1) / strips)
        local sy2 = floor(h * s / strips)
        if sy2 <= sy1 then sy2 = sy1 + 1 end
        local t = ((sy1 + sy2) * 0.5) / h
        local c = sampleGradient(colors, t)
        fi = rectPool(obj.fillStrips, fi, V(x1, y1 + sy1), V(w, sy2 - sy1), c, fa)
    end
    hidePool(obj.fillStrips, fi)
end

-- ─── MakeBox ────────────────────────────────────────────────────────────────

function DrawingLibrary:MakeBox(targetOrProperties, properties)
    if type(targetOrProperties) == "table" then
        properties = targetOrProperties
        local sq = newSquare(false)
        sq.Color = properties.Color or WHITE
        sq.Thickness = properties.Thickness or 1
        sq.Visible = properties.Visible or false
        if properties.Position then sq.Position = properties.Position end
        if properties.Size then sq.Size = properties.Size end
        return AddDrawing({
            Object = sq,
            UpdateVisible = function(self, state) self.Object.Visible = state end,
            UpdateColor   = function(self, color) self.Object.Color = color end,
            UpdateOutlineColor = function(self, c) end,
            Remove = function(self) pcall(function() self.Object:Remove() end) end,
        })
    end

    if type(targetOrProperties) ~= "string" then return end
    properties = properties or {}

    local isAll          = (string.lower(targetOrProperties) == "all")
    local specificPlayer = not isAll and Players:FindFirstChild(targetOrProperties) or nil

    local espObjects  = {}
    local connections = {}

    local function SetupPlayer(player)
        if player == LocalPlayer and not properties.ShowLocal then return end
        if not espObjects[player] then espObjects[player] = CreateBoxObjects() end
    end

    local function RemovePlayer(player)
        local obj = espObjects[player]
        if not obj then return end
        destroyBoxObj(obj)
        espObjects[player] = nil
    end

    if isAll then
        for _, p in ipairs(Players:GetPlayers()) do SetupPlayer(p) end
        local jc = Players.PlayerAdded:Connect(SetupPlayer)
        local lc = Players.PlayerRemoving:Connect(RemovePlayer)
        table.insert(connections, jc); table.insert(self.ESPConnections, jc)
        table.insert(connections, lc); table.insert(self.ESPConnections, lc)
    elseif specificPlayer then
        SetupPlayer(specificPlayer)
    end
    TrackSubjects(self, targetOrProperties, properties, SetupPlayer)

    local allHidden = false
    local renderConn = RunService.RenderStepped:Connect(function(dt)
        if not properties.Visible then
            if not allHidden then
                for _, obj in pairs(espObjects) do fadeOutBox(obj, dt) end
                local anyAlive = false
                for _, obj in pairs(espObjects) do if not obj.hidden then anyAlive = true; break end end
                if not anyAlive then allHidden = true end
            end
            return
        end
        allHidden = false

        local camPos       = Camera.CFrame.Position
        local maxDist      = properties.MaxDistance
        local thick        = properties.Thickness or 1
        local baseColor    = properties.Color or WHITE
        local gradEnabled  = properties.Gradient == true
        local fillEnabled  = gradEnabled and (properties.Fill == true)
        local cornerGrad   = properties.CornerGradient == true
        local cornerSpeed  = properties.CornerGradientMovingSpeed or properties.MovingSpeed or 1
        local fillGradSpeed = properties.FillGradientMovingSpeed or 0
        local outlineColor = properties.OutlineColor or DARK
        local gradColors   = properties.GradientColors or DEFAULT_GRADIENT
        local fillColors   = properties.FillGradientColors or gradColors
        local fillTrans    = properties.FillTransparency or 0.5

        for player, obj in pairs(espObjects) do
            if SubjectHidden(player) or shouldSkipPlayer(player, properties) then
                fadeOutBox(obj, dt); continue
            end

            local character = player.Character
            if maxDist then
                local root = character:FindFirstChild("HumanoidRootPart")
                if root and (camPos - root.Position).Magnitude > maxDist then
                    fadeOutBox(obj, dt); continue
                end
            end

            local pos, size, onScreen = GetDynamicBox(character, player)
            if not onScreen then fadeOutBox(obj, dt); continue end

            local skipVis, vis = evalVisibility(player, properties)
            if skipVis then fadeOutBox(obj, dt); continue end

            local color = baseColor
            if properties.VisibilityFn and properties.UseHiddenColor and not vis then
                color = properties.HiddenColor or Color3.fromRGB(255, 60, 60)
            end

            obj.fadeAlpha = min(1, (obj.fadeAlpha or 0) + dt / FADE_TIME)
            obj.hidden = false

            local x1 = floor(pos.X)
            local y1 = floor(pos.Y)
            local x2 = floor(pos.X + size.X)
            local y2 = floor(pos.Y + size.Y)
            local alpha = obj.fadeAlpha

            if cornerGrad and gradColors then
                obj.gradPhase = (obj.gradPhase or 0) + dt * cornerSpeed
                drawCornerGradientBox(obj, x1, y1, x2, y2, thick, gradColors, obj.gradPhase % 1, outlineColor, alpha)
            else
                drawBoxFrame(obj, x1, y1, x2, y2, thick, color, outlineColor, alpha)
            end

            if fillEnabled then
                if fillGradSpeed > 0 then
                    obj.fillPhase = ((obj.fillPhase or 0) + dt * fillGradSpeed) % 1
                end
                -- Rotate fill colors based on phase
                drawFillGradient(obj, x1, y1, size.X, size.Y, fillColors, alpha, fillTrans)
            else
                hidePool(obj.fillStrips, 1)
            end
        end
    end)
    table.insert(connections, renderConn)
    table.insert(self.ESPConnections, renderConn)

    local wrapper = {
        Objects = espObjects,
        UpdateVisible           = function(self, state) properties.Visible = state end,
        UpdateColor             = function(self, c) properties.Color = c end,
        UpdateThickness         = function(self, t) properties.Thickness = t end,
        UpdateTeammatesOnly     = function(self, s) properties.TeammatesOnly = s end,
        UpdateTeamCheck         = function(self, s) properties.IgnoreTeammates = s end,
        UpdateGradientSpeed     = function(self, s) properties.FillGradientMovingSpeed = s end,
        UpdateMovingSpeed       = function(self, s) properties.CornerGradientMovingSpeed = s end,
        UpdateGradientSpin      = function(self, s) properties.GradientSpin = s end,
        UpdateMaxDistance        = function(self, d) properties.MaxDistance = d end,
        UpdateVisibilityFn      = function(self, fn) properties.VisibilityFn   = fn end,
        UpdateVisibleOnly       = function(self, s)  properties.VisibleOnly    = s  end,
        UpdateHiddenOnly        = function(self, s)  properties.HiddenOnly     = s  end,
        UpdateHiddenColor       = function(self, c)  properties.HiddenColor    = c  end,
        UpdateUseHiddenColor    = function(self, s)  properties.UseHiddenColor = s  end,
        UpdateOutlineColor      = function(self, c) properties.OutlineColor = c end,
        UpdateFillTransparency  = function(self, a) properties.FillTransparency = a end,
        UpdateGradientColors    = function(self, colors) properties.GradientColors = colors end,
        UpdateGradientColor     = function(self, index, newColor)
            local base = properties.GradientColors or DEFAULT_GRADIENT
            local copy = {}; for i, c in ipairs(base) do copy[i] = c end
            copy[clamp(index, 1, #copy)] = newColor
            properties.GradientColors = copy
        end,
        UpdateGradient          = function(self, state) properties.Gradient = state end,
        UpdateFill              = function(self, state) properties.Fill = state end,
        UpdateCornerGradient    = function(self, state) properties.CornerGradient = state end,
        Remove = function(self)
            for _, conn in pairs(connections) do if conn.Disconnect then conn:Disconnect() end end
            for player, _ in pairs(self.Objects) do RemovePlayer(player) end
            self.Objects = {}
        end,
    }
    return AddDrawing(wrapper)
end

-- ─── MakeText ───────────────────────────────────────────────────────────────

function DrawingLibrary:MakeText(targetOrProperties, properties)
    if type(targetOrProperties) == "table" then
        properties = targetOrProperties
        local t = newText()
        t.Color = properties.Color or WHITE
        t.Text = properties.Text or "Text"
        t.Size = properties.Size or 14
        t.Center = properties.Center ~= false
        t.Outline = properties.Outline ~= false
        t.Visible = properties.Visible or false
        if properties.Position then
            local p = properties.Position
            if typeof(p) == "UDim2" then
                -- approximate: use offset
            elseif typeof(p) == "Vector2" then
                t.Position = p
            end
        end
        return AddDrawing({
            Object = t,
            UpdateText     = function(self, v) self.Object.Text = tostring(v) end,
            UpdateSize     = function(self, v) self.Object.Size = v end,
            UpdateFont     = function(self, v) self.Object.Font = v end,
            UpdatePosition = function(self, v)
                if typeof(v) == "Vector2" then self.Object.Position = v
                elseif typeof(v) == "UDim2" then self.Object.Position = V(v.X.Offset, v.Y.Offset) end
            end,
            UpdateColor        = function(self, v) self.Object.Color = v end,
            UpdateOutlineColor = function(self, v) end,
            UpdateVisible      = function(self, v) self.Object.Visible = v end,
            Remove = function(self) pcall(function() self.Object:Remove() end) end,
        })
    elseif type(targetOrProperties) == "string" then
        return self:_CreateDynamicESP(targetOrProperties, "Text", properties or {})
    end
end

-- ─── MakeName ───────────────────────────────────────────────────────────────

function DrawingLibrary:MakeName(targetOrProperties, properties)
    properties = properties or {}
    if type(targetOrProperties) == "string" then
        properties.Text = function(player) return player.Name end
    end
    return self:MakeText(targetOrProperties, properties)
end

-- ─── MakeLine ───────────────────────────────────────────────────────────────

function DrawingLibrary:MakeLine(targetOrProperties, properties)
    if type(targetOrProperties) == "table" then
        properties = targetOrProperties
        local line = newLine()
        line.Color = properties.Color or WHITE
        line.Thickness = properties.Thickness or 1
        line.Visible = properties.Visible or false
        if properties.From then line.From = properties.From end
        if properties.To then line.To = properties.To end
        return AddDrawing({
            Object = line,
            UpdateVisible = function(self, state) self.Object.Visible = state end,
            UpdateColor   = function(self, color) self.Object.Color = color end,
            Remove = function(self) pcall(function() self.Object:Remove() end) end,
        })
    elseif type(targetOrProperties) == "string" then
        return self:_CreateDynamicESP(targetOrProperties, "Line", properties or {})
    end
end

-- ─── Dynamic ESP (Text/Line per-player) ─────────────────────────────────────

function DrawingLibrary:_CreateDynamicESP(target, drawingType, properties)
    local isAll          = (string.lower(target) == "all")
    local specificPlayer = not isAll and Players:FindFirstChild(target) or nil
    local espObjects  = {}
    local connections = {}

    local function CreateDrawing()
        if drawingType == "Text" then
            local t = newText()
            t.Color = properties.Color or WHITE
            t.Size = properties.Size or 14
            t.Center = properties.Center ~= false
            t.Outline = properties.Outline ~= false
            return { obj = t, fadeAlpha = 0 }
        elseif drawingType == "Line" then
            local l = newLine()
            l.Color = properties.Color or WHITE
            l.Thickness = properties.Thickness or 1
            return { obj = l, fadeAlpha = 0 }
        end
    end

    local function SetupPlayer(player)
        if player == LocalPlayer and not properties.ShowLocal then return end
        if not espObjects[player] then espObjects[player] = CreateDrawing() end
    end

    local function RemovePlayer(player)
        if espObjects[player] then
            pcall(function() espObjects[player].obj:Remove() end)
            espObjects[player] = nil
        end
    end

    if isAll then
        for _, p in ipairs(Players:GetPlayers()) do SetupPlayer(p) end
        local jc = Players.PlayerAdded:Connect(SetupPlayer)
        local lc = Players.PlayerRemoving:Connect(RemovePlayer)
        table.insert(connections, jc); table.insert(self.ESPConnections, jc)
        table.insert(connections, lc); table.insert(self.ESPConnections, lc)
    elseif specificPlayer then
        SetupPlayer(specificPlayer)
    end
    TrackSubjects(self, target, properties, SetupPlayer)

    local renderConn = RunService.RenderStepped:Connect(function(dt)
        for player, data in pairs(espObjects) do
            local obj = data.obj
            local shouldHide = false
            if not properties.Visible then shouldHide = true end
            if not shouldHide and SubjectHidden(player) then shouldHide = true end
            if not shouldHide and shouldSkipPlayer(player, properties) then shouldHide = true end

            local skipVis, vis = false, true
            if not shouldHide then
                skipVis, vis = evalVisibility(player, properties)
                if skipVis then shouldHide = true end
            end

            local character = not shouldHide and player.Character
            local pos, size, onScreen
            if character then
                pos, size, onScreen = GetDynamicBox(character, player)
                if not onScreen then shouldHide = true end
            else
                shouldHide = true
            end

            if shouldHide then
                data.fadeAlpha = max(0, data.fadeAlpha - dt / FADE_TIME)
                if data.fadeAlpha <= 0 then
                    obj.Visible = false
                else
                    if drawingType == "Text" then
                        obj.Transparency = 1 - data.fadeAlpha
                    elseif drawingType == "Line" then
                        obj.Transparency = data.fadeAlpha
                    end
                end
                continue
            end

            data.fadeAlpha = min(1, data.fadeAlpha + dt / FADE_TIME)

            local color = properties.Color or WHITE
            if properties.VisibilityFn and properties.UseHiddenColor and not vis then
                color = properties.HiddenColor or Color3.fromRGB(255, 60, 60)
            end

            local humanoid = character:FindFirstChild("Humanoid")

            if drawingType == "Text" then
                obj.Position = V(pos.X + size.X / 2, pos.Y - 2)

                local textContent = properties.Text or "Name"
                local finalStr, pathVal = "", nil

                if properties.Path then
                    if typeof(properties.Path) == "Instance" then
                        pathVal = properties.Path:IsA("ValueBase") and properties.Path.Value or properties.Path.Name
                    elseif type(properties.Path) == "string" then
                        pathVal = player:GetAttribute(properties.Path)
                        if pathVal == nil and character then pathVal = character:GetAttribute(properties.Path) end
                        if pathVal == nil then
                            local child = player:FindFirstChild(properties.Path) or (character and character:FindFirstChild(properties.Path))
                            if child and child:IsA("ValueBase") then pathVal = child.Value end
                        end
                    end
                end

                if type(textContent) == "function" then
                    finalStr = textContent(player, pathVal) or ""
                elseif type(textContent) == "string" then
                    if string.find(textContent, "[health]", 1, true) then
                        finalStr = string.gsub(textContent, "%[health%]", tostring(floor(humanoid.Health)))
                    elseif string.lower(textContent) == "health" then
                        finalStr = "HP: " .. tostring(floor(humanoid.Health))
                    else
                        finalStr = textContent
                    end
                    if pathVal ~= nil then
                        if string.find(finalStr, "{value}", 1, true) then
                            finalStr = string.gsub(finalStr, "{value}", tostring(pathVal))
                        else
                            finalStr = finalStr .. tostring(pathVal)
                        end
                    end
                else
                    finalStr = tostring(textContent)
                end

                obj.Text = finalStr
                obj.Color = color
                obj.Transparency = 1 - data.fadeAlpha
                obj.Visible = true

            elseif drawingType == "Line" then
                local viewport = Camera.ViewportSize
                local fromPos = isSubject(player) and player:Origin() or properties.From or V(viewport.X / 2, viewport.Y)
                local toPos = V(pos.X + size.X / 2, pos.Y + size.Y)

                obj.From = fromPos
                obj.To = toPos
                obj.Color = color
                obj.Thickness = properties.Thickness or 1
                obj.Transparency = data.fadeAlpha
                obj.Visible = true
            end
        end
    end)
    table.insert(connections, renderConn)
    table.insert(self.ESPConnections, renderConn)

    local wrapperData = {
        Objects = espObjects,
        UpdateVisible       = function(self, state) properties.Visible = state end,
        UpdateTeamCheck     = function(self, state) properties.IgnoreTeammates = state end,
        UpdateColor         = function(self, c) properties.Color = c end,
        UpdateText          = function(self, t) properties.Text  = t end,
        UpdateFont          = function(self, f) properties.Font  = f end,
        UpdateTeammatesOnly = function(self, s) properties.TeammatesOnly = s end,
        UpdateSize          = function(self, s) properties.Size  = s end,
        UpdateVisibilityFn  = function(self, fn) properties.VisibilityFn    = fn end,
        UpdateVisibleOnly   = function(self, s)  properties.VisibleOnly     = s  end,
        UpdateHiddenOnly    = function(self, s)  properties.HiddenOnly      = s  end,
        UpdateHiddenColor   = function(self, c)  properties.HiddenColor     = c  end,
        UpdateUseHiddenColor = function(self, s) properties.UseHiddenColor  = s  end,
        UpdateOutlineColor  = function(self, c) properties.OutlineColor = c end,
        Remove = function(self)
            for _, conn in pairs(connections) do if conn.Disconnect then conn:Disconnect() end end
            for _, data in pairs(self.Objects) do pcall(function() data.obj:Remove() end) end
            self.Objects = {}
        end,
    }
    local wrapper = setmetatable(wrapperData, {
        __index = function(_, k)
            if k == "From" then return properties.From
            elseif k == "To" then return properties.To end
        end,
        __newindex = function(_, k, v)
            if k == "From" then properties.From = v
            elseif k == "To" then properties.To = v
            else rawset(wrapperData, k, v) end
        end,
    })
    return AddDrawing(wrapper)
end

-- ─── MakeSkeleton ───────────────────────────────────────────────────────────

local SKELETON_LIMBS = {
    { "LeftUpperArm",  "LeftLowerArm" },
    { "LeftLowerArm",  "LeftHand" },
    { "RightUpperArm", "RightLowerArm" },
    { "RightLowerArm", "RightHand" },
    { "LeftUpperLeg",  "LeftLowerLeg" },
    { "LeftLowerLeg",  "LeftFoot" },
    { "RightUpperLeg", "RightLowerLeg" },
    { "RightLowerLeg", "RightFoot" },
    { "UpperTorso",    "LeftUpperArm" },
    { "UpperTorso",    "RightUpperArm" },
    { "UpperTorso",    "Head" },
    { "LowerTorso",    "LeftUpperLeg" },
    { "LowerTorso",    "RightUpperLeg" },
    { "UpperTorso",    "LowerTorso" },
    { "Torso",    "Left Arm" },
    { "Torso",    "Right Arm" },
    { "Torso",    "Left Leg" },
    { "Torso",    "Right Leg" },
    { "Torso",    "Head" },
}

function DrawingLibrary:MakeSkeleton(target, properties)
    properties = properties or {}
    if type(target) ~= "string" then return end

    local isAll          = (string.lower(target) == "all")
    local specificPlayer = not isAll and Players:FindFirstChild(target) or nil
    local espObjects  = {}
    local connections = {}

    local function CreateSkeletonLines()
        local bones = {}
        local outlines = {}
        for i = 1, #SKELETON_LIMBS do
            outlines[i] = newLine()
            bones[i] = newLine()
        end
        return { bones = bones, outlines = outlines, hidden = true, fadeAlpha = 0 }
    end

    local function SetupPlayer(player)
        if player == LocalPlayer and not properties.ShowLocal then return end
        if not espObjects[player] then espObjects[player] = CreateSkeletonLines() end
    end

    local function RemovePlayer(player)
        local obj = espObjects[player]
        if not obj then return end
        destroyPool(obj.bones)
        destroyPool(obj.outlines)
        espObjects[player] = nil
    end

    if isAll then
        for _, p in ipairs(Players:GetPlayers()) do SetupPlayer(p) end
        local jc = Players.PlayerAdded:Connect(SetupPlayer)
        local lc = Players.PlayerRemoving:Connect(RemovePlayer)
        table.insert(connections, jc); table.insert(self.ESPConnections, jc)
        table.insert(connections, lc); table.insert(self.ESPConnections, lc)
    elseif specificPlayer then
        SetupPlayer(specificPlayer)
    end
    TrackSubjects(self, target, properties, SetupPlayer)

    local allHidden = false
    local renderConn = RunService.RenderStepped:Connect(function(dt)
        if not properties.Visible then
            if not allHidden then
                for _, obj in pairs(espObjects) do
                    obj.fadeAlpha = max(0, obj.fadeAlpha - dt / FADE_TIME)
                    if obj.fadeAlpha <= 0 then
                        for _, l in ipairs(obj.bones) do l.Visible = false end
                        for _, o in ipairs(obj.outlines) do o.Visible = false end
                        obj.hidden = true
                    else
                        for _, l in ipairs(obj.bones) do l.Transparency = obj.fadeAlpha end
                        for _, o in ipairs(obj.outlines) do o.Transparency = obj.fadeAlpha end
                    end
                end
                local anyAlive = false
                for _, obj in pairs(espObjects) do if not obj.hidden then anyAlive = true; break end end
                if not anyAlive then allHidden = true end
            end
            return
        end
        allHidden = false

        local thick = properties.Thickness or 1
        local outlineThick = thick + 2
        local color = properties.Color or WHITE
        local outlineColor = properties.OutlineColor or DARK
        local camPos = Camera.CFrame.Position
        local maxDist = properties.MaxDistance

        for player, obj in pairs(espObjects) do
            local shouldHide = false
            if SubjectHidden(player) or shouldSkipPlayer(player, properties) then shouldHide = true end

            local character = not shouldHide and player.Character
            if not character then shouldHide = true end

            if not shouldHide and maxDist then
                local root = character:FindFirstChild("HumanoidRootPart")
                if root and (camPos - root.Position).Magnitude > maxDist then shouldHide = true end
            end

            local skipVis, vis = false, true
            if not shouldHide then
                skipVis, vis = evalVisibility(player, properties)
                if skipVis then shouldHide = true end
            end

            if shouldHide then
                obj.fadeAlpha = max(0, obj.fadeAlpha - dt / FADE_TIME)
                if obj.fadeAlpha <= 0 then
                    if not obj.hidden then
                        for _, l in ipairs(obj.bones) do l.Visible = false end
                        for _, o in ipairs(obj.outlines) do o.Visible = false end
                        obj.hidden = true
                    end
                else
                    for _, l in ipairs(obj.bones) do l.Transparency = obj.fadeAlpha end
                    for _, o in ipairs(obj.outlines) do o.Transparency = obj.fadeAlpha end
                end
                continue
            end

            local drawColor = color
            if properties.VisibilityFn and properties.UseHiddenColor and not vis then
                drawColor = properties.HiddenColor or Color3.fromRGB(255, 60, 60)
            end

            obj.fadeAlpha = min(1, obj.fadeAlpha + dt / FADE_TIME)
            obj.hidden = false
            local alpha = obj.fadeAlpha

            for i, pair in ipairs(SKELETON_LIMBS) do
                local bone = obj.bones[i]
                local outline = obj.outlines[i]
                local partA = character:FindFirstChild(pair[1])
                local partB = character:FindFirstChild(pair[2])

                if not partA or not partB then
                    bone.Visible = false
                    outline.Visible = false
                    continue
                end

                local spA, onA = Project(player, partA.Position)
                local spB, onB = Project(player, partB.Position)

                if not onA or not onB then
                    bone.Visible = false
                    outline.Visible = false
                    continue
                end

                local fromV = V(spA.X, spA.Y)
                local toV = V(spB.X, spB.Y)

                outline.From = fromV
                outline.To = toV
                outline.Color = outlineColor
                outline.Thickness = outlineThick
                outline.Transparency = alpha
                outline.Visible = true

                bone.From = fromV
                bone.To = toV
                bone.Color = drawColor
                bone.Thickness = thick
                bone.Transparency = alpha
                bone.Visible = true
            end
        end
    end)
    table.insert(connections, renderConn)
    table.insert(self.ESPConnections, renderConn)

    local wrapper = {
        Objects = espObjects,
        UpdateVisible       = function(self, state) properties.Visible = state end,
        UpdateColor         = function(self, c) properties.Color = c end,
        UpdateThickness     = function(self, t) properties.Thickness = t end,
        UpdateOutlineColor  = function(self, c) properties.OutlineColor = c end,
        UpdateTeamCheck     = function(self, s) properties.IgnoreTeammates = s end,
        UpdateTeammatesOnly = function(self, s) properties.TeammatesOnly = s end,
        UpdateMaxDistance    = function(self, d) properties.MaxDistance = d end,
        UpdateVisibilityFn  = function(self, fn) properties.VisibilityFn = fn end,
        UpdateVisibleOnly   = function(self, s) properties.VisibleOnly = s end,
        UpdateHiddenOnly    = function(self, s) properties.HiddenOnly = s end,
        UpdateHiddenColor   = function(self, c) properties.HiddenColor = c end,
        UpdateUseHiddenColor = function(self, s) properties.UseHiddenColor = s end,
        Remove = function(self)
            for _, conn in pairs(connections) do if conn.Disconnect then conn:Disconnect() end end
            for player, _ in pairs(self.Objects) do RemovePlayer(player) end
            self.Objects = {}
        end,
    }
    return AddDrawing(wrapper)
end

-- ─── MakeHighlight ──────────────────────────────────────────────────────────
-- Highlights still use Roblox Instances (they are 3D adornments, not 2D drawings)

function DrawingLibrary:MakeHighlight(targetOrProperties, properties)
    if type(targetOrProperties) == "table" then
        properties = targetOrProperties
        local hl = Instance.new("Highlight")
        hl.Adornee             = properties.Adornee or nil
        hl.Parent              = properties.Parent or _guiRoot
        hl.FillColor           = properties.FillColor or WHITE
        hl.OutlineColor        = properties.OutlineColor or WHITE
        hl.FillTransparency    = properties.FillTransparency or 0.5
        hl.OutlineTransparency = properties.OutlineTransparency or 0
        hl.DepthMode           = properties.DepthMode or Enum.HighlightDepthMode.AlwaysOnTop
        hl.Enabled             = properties.Enabled == nil and true or properties.Enabled
        return AddInstance({ Object = hl, Remove = function(self) self.Object:Destroy() end })
    elseif type(targetOrProperties) == "string" then
        local target      = targetOrProperties
        properties        = properties or {}
        local isAll       = (string.lower(target) == "all")
        local highlights  = {}
        local connections = {}
        local hs = setmetatable({}, { __mode = "k" })

        local function SetupHighlight(player)
            if player == LocalPlayer and not properties.ShowLocal then return end
            local function onCharAdded(char)
                local old = highlights[player]
                if old then old:Destroy() end
                local hl = Instance.new("Highlight")
                hl.Adornee             = char
                hl.Parent              = properties.Parent or _guiRoot
                hl.FillColor           = properties.FillColor or WHITE
                hl.OutlineColor        = properties.OutlineColor or WHITE
                hl.FillTransparency    = properties.FillTransparency or 0.5
                hl.OutlineTransparency = properties.OutlineTransparency or 0
                hl.DepthMode           = properties.DepthMode or Enum.HighlightDepthMode.AlwaysOnTop
                hl.Enabled             = properties.Enabled == nil and true or properties.Enabled
                highlights[player]     = hl
            end
            if player.Character then onCharAdded(player.Character) end
            local conn = player.CharacterAdded:Connect(onCharAdded)
            table.insert(connections, conn)
            table.insert(self.ESPConnections, conn)
        end

        if isAll then
            for _, p in ipairs(Players:GetPlayers()) do SetupHighlight(p) end
            local jc = Players.PlayerAdded:Connect(SetupHighlight)
            table.insert(connections, jc); table.insert(self.ESPConnections, jc)
            local lc = Players.PlayerRemoving:Connect(function(p) local hl = highlights[p]; if hl then hl:Destroy(); highlights[p] = nil end end)
            table.insert(connections, lc); table.insert(self.ESPConnections, lc)
        else
            local sp = Players:FindFirstChild(target)
            if sp then SetupHighlight(sp) end
        end

        local allOff = false
        local renderConn = RunService.RenderStepped:Connect(function()
            local globalOn = properties.Enabled == nil and true or properties.Enabled
            if not globalOn then
                if not allOff then
                    for _, hl in pairs(highlights) do if hl and hl.Parent then hl.Enabled = false end end
                    allOff = true
                end
                return
            end
            allOff = false

            local camPos  = Camera.CFrame.Position
            local maxDist = properties.MaxDistance
            local myTeam  = LocalPlayer.Team

            for player, hl in pairs(highlights) do
                if not (hl and hl.Parent) then continue end
                local sh = hs[hl]; if not sh then sh = {}; hs[hl] = sh end

                local enabled = true
                local team = player.Team
                if properties.IgnoreTeammates and team == myTeam and team ~= nil then enabled = false end
                if enabled and maxDist then
                    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                    if root and (camPos - root.Position).Magnitude > maxDist then enabled = false end
                end

                local vis = true
                if enabled and properties.VisibilityFn then
                    vis = properties.VisibilityFn(player)
                    if properties.VisibleOnly and not vis then enabled = false end
                    if properties.HiddenOnly  and vis     then enabled = false end
                end

                if enabled then
                    local fc, oc
                    if properties.TeamColors then
                        fc = (team and properties.TeamColors[team.Name]) or properties.TeamColors.Default or WHITE; oc = fc
                    elseif properties.VisibilityFn and properties.UseHiddenColor and not vis then
                        fc = properties.HiddenColor or Color3.fromRGB(255, 60, 60); oc = properties.HiddenOutlineColor or sh.oc or hl.OutlineColor
                    else
                        fc = properties.FillColor or sh.fc or hl.FillColor; oc = properties.OutlineColor or sh.oc or hl.OutlineColor
                    end
                    if sh.fc ~= fc then sh.fc = fc; hl.FillColor = fc end
                    if sh.oc ~= oc then sh.oc = oc; hl.OutlineColor = oc end
                    local ft = properties.FillTransparency
                    if ft ~= nil and sh.ft ~= ft then sh.ft = ft; hl.FillTransparency = ft end
                    local ot = properties.OutlineTransparency
                    if ot ~= nil and sh.ot ~= ot then sh.ot = ot; hl.OutlineTransparency = ot end
                end
                if sh.en ~= enabled then sh.en = enabled; hl.Enabled = enabled end
            end
        end)
        table.insert(connections, renderConn); table.insert(self.ESPConnections, renderConn)

        local wrapper = {
            UpdateVisible = function(self, state) properties.Enabled = state; table.clear(hs); for _, hl in pairs(highlights) do hl.Enabled = state end end,
            UpdateColor = function(self, c) properties.FillColor = c; table.clear(hs); for _, hl in pairs(highlights) do hl.FillColor = c end end,
            UpdateOutlineColor = function(self, c) properties.OutlineColor = c; table.clear(hs); for _, hl in pairs(highlights) do hl.OutlineColor = c end end,
            UpdateTeamCheck   = function(self, s) properties.IgnoreTeammates = s end,
            UpdateMaxDistance = function(self, d) properties.MaxDistance = d end,
            UpdateTeamColors  = function(self, colors)
                properties.TeamColors = colors; table.clear(hs)
                for player, hl in pairs(highlights) do
                    local t = player.Team; local c = (t and colors[t.Name]) or colors.Default or WHITE
                    hl.FillColor = c; hl.OutlineColor = c
                end
            end,
            UpdateVisibilityFn = function(self, fn) properties.VisibilityFn = fn end,
            UpdateVisibleOnly  = function(self, s) properties.VisibleOnly = s end,
            UpdateHiddenOnly   = function(self, s) properties.HiddenOnly = s end,
            UpdateFillTransparency = function(self, a) properties.FillTransparency = a; table.clear(hs); for _, hl in pairs(highlights) do if hl and hl.Parent then hl.FillTransparency = a end end end,
            UpdateOutlineTransparency = function(self, a) properties.OutlineTransparency = a; table.clear(hs); for _, hl in pairs(highlights) do if hl and hl.Parent then hl.OutlineTransparency = a end end end,
            UpdateUseHiddenColor    = function(self, s) properties.UseHiddenColor    = s end,
            UpdateHiddenColor       = function(self, c) properties.HiddenColor       = c end,
            UpdateHiddenOutlineColor = function(self, c) properties.HiddenOutlineColor = c end,
            UpdateDepthMode = function(self, mode) properties.DepthMode = mode; for _, hl in pairs(highlights) do if hl and hl.Parent then hl.DepthMode = mode end end end,
            Remove = function() for _, conn in pairs(connections) do if conn.Disconnect then conn:Disconnect() end end; for _, hl in pairs(highlights) do if hl and hl.Parent then hl:Destroy() end end; highlights = {} end,
        }
        return AddInstance(wrapper)
    end
end

-- ─── MakeCircle ─────────────────────────────────────────────────────────────
-- Circle uses Drawing.new("Circle") for the main shape, plus outline circle

function DrawingLibrary:MakeCircle(properties)
    properties = properties or {}
    local radius = properties.Radius or 50

    local outline = newCircleDrawing()
    outline.Radius = radius + 1
    outline.Color = properties.OutlineColor or DARK
    outline.Thickness = (properties.Thickness or 1) + 2
    outline.Filled = false
    outline.Visible = properties.Visible or false

    local circle = newCircleDrawing()
    circle.Radius = radius
    circle.Color = properties.Color or WHITE
    circle.Thickness = properties.Thickness or 1
    circle.Filled = properties.Filled or false
    circle.Visible = properties.Visible or false

    if properties.Position then
        circle.Position = properties.Position
        outline.Position = properties.Position
    end

    -- Corner gradient on circle: use colored arc segments (lines around circumference)
    local gradSegments = {}
    local CIRCLE_GRAD_SEGS = 32
    local gradPhase = 0

    local function updateGradSegments(alpha)
        local gradColors = properties.GradientColors or DEFAULT_GRADIENT
        local cx, cy = circle.Position.X, circle.Position.Y
        local r = properties.Radius or 50
        local thick = properties.Thickness or 1

        for i = 1, CIRCLE_GRAD_SEGS do
            local seg = gradSegments[i]
            if not seg then seg = newLine(); gradSegments[i] = seg end

            local t1 = ((i - 1) / CIRCLE_GRAD_SEGS + gradPhase) % 1
            local t2 = (i / CIRCLE_GRAD_SEGS + gradPhase) % 1
            local a1 = (i - 1) / CIRCLE_GRAD_SEGS * math.pi * 2
            local a2 = i / CIRCLE_GRAD_SEGS * math.pi * 2

            seg.From = V(cx + cos(a1) * r, cy + sin(a1) * r)
            seg.To = V(cx + cos(a2) * r, cy + sin(a2) * r)
            seg.Color = sampleCornerGradient(gradColors, t1)
            seg.Thickness = thick
            seg.Transparency = alpha or 1
            seg.Visible = true
        end
    end

    local function hideGradSegments()
        for _, seg in ipairs(gradSegments) do seg.Visible = false end
    end

    local circObj = {
        Object = circle, Outline = outline,
        Connection = nil,
        UpdateVisible = function(self, v)
            self.Object.Visible = v; self.Outline.Visible = v
            if not v then hideGradSegments() end
        end,
        UpdateColor = function(self, c) self.Object.Color = c end,
        UpdatePosition = function(self, p)
            self.Object.Position = p; self.Outline.Position = p
        end,
        UpdateRadius = function(self, r)
            properties.Radius = r
            self.Object.Radius = r; self.Outline.Radius = r + 1
        end,
        UpdateGradientColors = function(self, colors) properties.GradientColors = colors end,
        UpdateMovingSpeed = function(self, s) properties.MovingSpeed = s end,
        UpdateCornerGradient = function(self, state)
            properties.CornerGradient = state
            if not state then
                hideGradSegments()
                circle.Visible = properties.Visible or false
            end
        end,
        Remove = function(self)
            if self.Connection then self.Connection:Disconnect() end
            pcall(function() self.Object:Remove() end)
            pcall(function() self.Outline:Remove() end)
            destroyPool(gradSegments)
        end,
    }

    circObj.Connection = RunService.RenderStepped:Connect(function(dt)
        if not (properties.Visible) then return end
        if properties.CornerGradient == true then
            gradPhase = (gradPhase + dt * (properties.MovingSpeed or 1)) % 1
            updateGradSegments(1)
            circle.Visible = false
        else
            hideGradSegments()
            circle.Visible = true
        end
    end)

    return AddDrawing(circObj)
end

-- ─── MakeFov ────────────────────────────────────────────────────────────────
-- FOV still uses ScreenGui for the round frame + UIStroke + UIGradient (circles need UICorner)

function DrawingLibrary:MakeFov(properties)
    properties = properties or {}
    local radius = properties.Radius or 100
    local defaultColors = properties.GradientColors or DEFAULT_GRADIENT

    local fovFrame = Instance.new("Frame")
    fovFrame.BorderSizePixel = 0
    fovFrame.BackgroundColor3 = WHITE
    fovFrame.BackgroundTransparency = 1
    fovFrame.Size = UDim2.fromOffset(radius * 2, radius * 2)
    fovFrame.Visible = properties.Visible or false
    fovFrame.ZIndex = 5
    fovFrame.Parent = _espGui

    local fovCorner = Instance.new("UICorner"); fovCorner.CornerRadius = UDim.new(1, 0); fovCorner.Parent = fovFrame

    local fovStroke = Instance.new("UIStroke")
    fovStroke.Color = properties.Color or WHITE
    fovStroke.Thickness = properties.Thickness or 1
    fovStroke.Parent = fovFrame

    local strokeGrad = Instance.new("UIGradient")
    strokeGrad.Color = buildSequence(defaultColors)
    strokeGrad.Enabled = properties.CornerGradient == true
    strokeGrad.Parent = fovStroke

    local outlineFrame = Instance.new("Frame")
    outlineFrame.BorderSizePixel = 0
    outlineFrame.BackgroundTransparency = 1
    outlineFrame.Size = UDim2.fromOffset(radius * 2 + 4, radius * 2 + 4)
    outlineFrame.Visible = properties.Visible or false
    outlineFrame.ZIndex = 4
    outlineFrame.Parent = _espGui

    local outlineCorner = Instance.new("UICorner"); outlineCorner.CornerRadius = UDim.new(1, 0); outlineCorner.Parent = outlineFrame
    local outlineStroke = Instance.new("UIStroke")
    outlineStroke.Color = properties.OutlineColor or DARK
    outlineStroke.Thickness = (properties.Thickness or 1) + 2
    outlineStroke.Parent = outlineFrame

    local fillFrame = Instance.new("Frame")
    fillFrame.BorderSizePixel = 0
    fillFrame.BackgroundColor3 = WHITE
    fillFrame.BackgroundTransparency = properties.FillTransparency or 0.7
    fillFrame.Size = UDim2.fromOffset(radius * 2, radius * 2)
    fillFrame.Visible = properties.Visible and (properties.Fill == true) or false
    fillFrame.ZIndex = 3
    fillFrame.Parent = _espGui

    local fillCorner = Instance.new("UICorner"); fillCorner.CornerRadius = UDim.new(1, 0); fillCorner.Parent = fillFrame
    local fovUIG = Instance.new("UIGradient"); fovUIG.Color = buildSequence(defaultColors); fovUIG.Parent = fillFrame

    local gradSpin = 0
    local cornerPhase = 0
    local last = {}

    local function findClosestOnScreenPos(refCenter)
        local best, bestDist = nil, math.huge
        for _, player in ipairs(Players:GetPlayers()) do
            if player == LocalPlayer then continue end
            if not (player.Character and player.Character:FindFirstChild("HumanoidRootPart")) then continue end
            if properties.IgnoreTeammates and player.Team == LocalPlayer.Team and player.Team ~= nil then continue end
            local humanoid = player.Character:FindFirstChild("Humanoid")
            if not (humanoid and humanoid.Health > 0) then continue end
            local targetPart = player.Character:FindFirstChild("Head") or player.Character:FindFirstChild("HumanoidRootPart")
            if not targetPart then continue end
            local pos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
            if onScreen then
                local dist = (V(pos.X, pos.Y) - refCenter).Magnitude
                if dist < bestDist then bestDist = dist; best = V(pos.X, pos.Y) end
            end
        end
        return best
    end

    local function findBarrelScreenPos()
        local char = LocalPlayer.Character; if not char then return nil end
        local tool = char:FindFirstChildOfClass("Tool"); local part
        if tool then part = tool:FindFirstChild("Muzzle", true) or tool:FindFirstChild("Barrel", true) or tool:FindFirstChildWhichIsA("BasePart", true) end
        part = part or char:FindFirstChild("HumanoidRootPart"); if not part then return nil end
        local pos, onScreen = Camera:WorldToViewportPoint(part.Position); if not onScreen then return nil end
        return V(pos.X, pos.Y)
    end

    local fovObject = {
        Frame = fovFrame, Outline = outlineFrame, Fill = fillFrame,
        Gradient = fovUIG, Stroke = fovStroke, StrokeGrad = strokeGrad,
        Connection = nil,

        UpdateRadius = function(self, r)
            table.clear(last); properties.Radius = r
            fovFrame.Size = UDim2.fromOffset(r * 2, r * 2)
            outlineFrame.Size = UDim2.fromOffset(r * 2 + 4, r * 2 + 4)
            fillFrame.Size = UDim2.fromOffset(r * 2, r * 2)
        end,
        UpdateVisible = function(self, state)
            table.clear(last); properties.Visible = state
            fovFrame.Visible = state; outlineFrame.Visible = state
            fillFrame.Visible = state and (properties.Fill == true)
        end,
        UpdateColor = function(self, c) properties.Color = c; fovStroke.Color = c end,
        UpdateOutlineColor = function(self, c) properties.OutlineColor = c; outlineStroke.Color = c end,
        UpdateStickMode        = function(self, m) properties.StickMode        = m end,
        UpdateGradientSpeed    = function(self, s) properties.GradientSpeed    = s end,
        UpdateWallCheck        = function(self, s) properties.CheckWalls       = s end,
        UpdateTeamCheck        = function(self, s) properties.IgnoreTeammates  = s end,
        UpdateFillTransparency = function(self, a) properties.FillTransparency = a; fillFrame.BackgroundTransparency = a end,
        UpdateGradientColors   = function(self, c) properties.GradientColors = c; fovUIG.Color = buildSequence(c); strokeGrad.Color = buildSequence(c) end,
        UpdateGradientColor    = function(self, i, c)
            local base = properties.GradientColors or DEFAULT_GRADIENT
            local nc, seq = patchColor(base, i, c); properties.GradientColors = nc
            fovUIG.Color = seq; strokeGrad.Color = seq
        end,
        UpdateGradient = function(self, s) table.clear(last); properties.Gradient = s; fovUIG.Enabled = s; fillFrame.Visible = s and (properties.Fill == true) and (properties.Visible or false) end,
        UpdateFill = function(self, s) table.clear(last); properties.Fill = s; fillFrame.Visible = s and (properties.Gradient == true) and (properties.Visible or false) end,
        UpdateCornerGradient = function(self, s) properties.CornerGradient = s; strokeGrad.Enabled = s end,
        UpdateMovingSpeed = function(self, s) properties.MovingSpeed = s end,

        GetClosestPlayer = function(self)
            local closestPlayer, shortestDistance = nil, properties.Radius or 100
            local raycastParams
            if properties.CheckWalls and LocalPlayer.Character then
                raycastParams = RaycastParams.new(); raycastParams.FilterType = Enum.RaycastFilterType.Exclude
                raycastParams.FilterDescendantsInstances = {LocalPlayer.Character}
            end
            local vp = Camera.ViewportSize; local center = V(vp.X / 2, vp.Y / 2)
            for _, player in ipairs(Players:GetPlayers()) do
                if player == LocalPlayer then continue end
                if not (player.Character and player.Character:FindFirstChild("HumanoidRootPart")) then continue end
                if properties.IgnoreTeammates and player.Team == LocalPlayer.Team and player.Team ~= nil then continue end
                local humanoid = player.Character:FindFirstChild("Humanoid")
                if not (humanoid and humanoid.Health > 0) then continue end
                local targetPart = player.Character:FindFirstChild("Head") or player.Character.HumanoidRootPart
                local pos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
                if onScreen then
                    local dist = (V(pos.X, pos.Y) - center).Magnitude
                    if dist < shortestDistance then
                        if properties.CheckWalls and raycastParams and LocalPlayer.Character:FindFirstChild("Head") then
                            local headPos = LocalPlayer.Character.Head.Position
                            local result = workspace:Raycast(headPos, targetPart.Position - headPos, raycastParams)
                            if result and not result.Instance:IsDescendantOf(player.Character) then continue end
                        end
                        shortestDistance = dist; closestPlayer = player
                    end
                end
            end
            return closestPlayer
        end,

        Remove = function(self)
            if self.Connection then self.Connection:Disconnect(); self.Connection = nil end
            fovFrame:Destroy(); outlineFrame:Destroy(); fillFrame:Destroy()
        end,
    }

    fovObject.Connection = RunService.RenderStepped:Connect(function(dt)
        if not properties.Visible then
            if last.fv ~= false then last.fv = false; fillFrame.Visible = false end
            return
        end

        local vp = Camera.ViewportSize; local center = V(vp.X / 2, vp.Y / 2)
        local stickMode = properties.StickMode
        if stickMode == "Target" then center = findClosestOnScreenPos(center) or center
        elseif stickMode == "Barrel" then center = findBarrelScreenPos() or center end

        local r = properties.Radius or 100
        local cx, cy = floor(center.X + 0.5), floor(center.Y + 0.5)
        if cx ~= last.cx or cy ~= last.cy or r ~= last.r then
            last.cx, last.cy, last.r = cx, cy, r
            fovFrame.Position = UDim2.fromOffset(cx - r, cy - r)
            outlineFrame.Position = UDim2.fromOffset(cx - r - 2, cy - r - 2)
            fillFrame.Position = UDim2.fromOffset(cx - r, cy - r)
        end

        local gradEnabled = properties.Gradient == true
        local fv = gradEnabled and (properties.Fill == true)
        if last.fv ~= fv then last.fv = fv; fillFrame.Visible = fv end
        if last.ge ~= gradEnabled then last.ge = gradEnabled; fovUIG.Enabled = gradEnabled end

        if gradEnabled and properties.GradientSpin == true then
            gradSpin = (gradSpin + dt * (properties.GradientSpeed or 90)) % 360
            fovUIG.Rotation = gradSpin
        end

        if properties.CornerGradient == true then
            local speed = properties.MovingSpeed or 1
            cornerPhase = (cornerPhase + dt * speed) % 1
            strokeGrad.Offset = Vector2.new(cornerPhase * 2 - 1, 0)
        end
    end)

    return AddDrawing(fovObject)
end

-- ─── MakeHealthBar ──────────────────────────────────────────────────────────
-- Health bar uses Drawing.new filled squares + gradient strips

local DEFAULT_HP_GRADIENT = {
    Color3.fromRGB(255, 0,   0),
    Color3.fromRGB(255, 200, 0),
    Color3.fromRGB(0,   255, 0),
}

function DrawingLibrary:MakeHealthBar(target, properties)
    properties = properties or {}
    if type(target) ~= "string" then return end

    local isAll          = (string.lower(target) == "all")
    local specificPlayer = not isAll and Players:FindFirstChild(target) or nil

    local barObjects  = {}
    local connections = {}

    local function getBarType() return properties.BarType or "Gradient" end

    local function CreateBarForPlayer(player)
        if player == LocalPlayer and not properties.ShowLocal then return end
        if barObjects[player] then return end

        barObjects[player] = {
            bg = newSquare(true),
            fillStrips = {},
            solidFill = newSquare(true),
            distText = newText(),
            weapText = newText(),
            hidden = true, fadeAlpha = 0,
            displayFrac = 0,
        }
        barObjects[player].bg.Color = properties.BackgroundColor or DARK
        barObjects[player].distText.Size = properties.DistanceSize or 13
        barObjects[player].weapText.Size = properties.WeaponSize or 13
    end

    local function RemoveBarForPlayer(player)
        local obj = barObjects[player]; if not obj then return end
        pcall(function() obj.bg:Remove() end)
        pcall(function() obj.solidFill:Remove() end)
        destroyPool(obj.fillStrips)
        pcall(function() obj.distText:Remove() end)
        pcall(function() obj.weapText:Remove() end)
        barObjects[player] = nil
    end

    local function hideBarObj(obj, dt)
        obj.fadeAlpha = max(0, (obj.fadeAlpha or 1) - (dt or 0.016) / FADE_TIME)
        if obj.fadeAlpha <= 0 then
            if obj.hidden then return end
            obj.hidden = true
            obj.bg.Visible = false
            obj.solidFill.Visible = false
            hidePool(obj.fillStrips, 1)
            obj.distText.Visible = false
            obj.weapText.Visible = false
        else
            obj.bg.Transparency = obj.fadeAlpha * (1 - (properties.BackgroundAlpha or 0.5))
            obj.solidFill.Transparency = obj.fadeAlpha * (1 - (properties.BarTransparency or 0))
        end
    end

    if isAll then
        for _, p in ipairs(Players:GetPlayers()) do CreateBarForPlayer(p) end
        local jc = Players.PlayerAdded:Connect(CreateBarForPlayer)
        local lc = Players.PlayerRemoving:Connect(RemoveBarForPlayer)
        table.insert(connections, jc); table.insert(self.ESPConnections, jc)
        table.insert(connections, lc); table.insert(self.ESPConnections, lc)
    elseif specificPlayer then
        CreateBarForPlayer(specificPlayer)
    end
    TrackSubjects(self, target, properties, CreateBarForPlayer)

    local allHidden = false
    local renderConn = RunService.RenderStepped:Connect(function(dt)
        if not properties.Visible then
            if not allHidden then
                for _, obj in pairs(barObjects) do hideBarObj(obj, dt) end
                local anyAlive = false
                for _, obj in pairs(barObjects) do if not obj.hidden then anyAlive = true; break end end
                if not anyAlive then allHidden = true end
            end
            return
        end
        allHidden = false

        local worldCamPos = Camera.CFrame.Position
        local maxDist     = properties.MaxDistance
        local barW        = properties.BarWidth or 4
        local offset      = properties.Offset   or 6
        local barType     = getBarType()
        local gradColors  = properties.GradientColors or DEFAULT_HP_GRADIENT

        for player, obj in pairs(barObjects) do
            if SubjectHidden(player) or shouldSkipPlayer(player, properties) then hideBarObj(obj, dt); continue end

            local character = player.Character
            if maxDist then
                local root = character:FindFirstChild("HumanoidRootPart")
                if root and (worldCamPos - root.Position).Magnitude > maxDist then hideBarObj(obj, dt); continue end
            end

            local pos, size, onScreen = GetDynamicBox(character, player)
            if not onScreen then hideBarObj(obj, dt); continue end

            local skipVis = evalVisibility(player, properties)
            if skipVis then hideBarObj(obj, dt); continue end

            obj.fadeAlpha = min(1, (obj.fadeAlpha or 0) + dt / FADE_TIME)
            obj.hidden = false

            local camPos = isSubject(player) and player:CameraPosition() or worldCamPos
            local humanoid = character:FindFirstChild("Humanoid")
            local bx = pos.X - offset - barW
            local by = pos.Y
            local bh = size.Y

            local maxHp = humanoid.MaxHealth > 0 and humanoid.MaxHealth or 100
            local targetFrac = clamp(humanoid.Health / maxHp, 0, 1)
            obj.displayFrac = obj.displayFrac + (targetFrac - obj.displayFrac) * min(1, dt * LERP_SPEED)
            local barH = bh * obj.displayFrac

            local alpha = obj.fadeAlpha
            local bgAlpha = alpha * (1 - (properties.BackgroundAlpha or 0.5))
            local fillAlpha = alpha * (1 - (properties.BarTransparency or 0))

            -- Background
            obj.bg.Position = V(bx - 1, by - 1)
            obj.bg.Size = V(barW + 2, bh + 2)
            obj.bg.Color = properties.BackgroundColor or DARK
            obj.bg.Transparency = bgAlpha
            obj.bg.Visible = true

            if barType == "Solid" then
                hidePool(obj.fillStrips, 1)
                obj.solidFill.Position = V(bx, by + (bh - barH))
                obj.solidFill.Size = V(barW, max(barH, 0))
                obj.solidFill.Color = properties.SolidColor or properties.Color or WHITE
                obj.solidFill.Transparency = fillAlpha
                obj.solidFill.Visible = true
            else
                obj.solidFill.Visible = false
                -- Gradient strips (bottom to top, colors go red→yellow→green)
                local strips = min(FILL_MAX_STRIPS, max(1, floor(barH)))
                local fi = 1
                for s = 1, strips do
                    local sy1 = floor(barH * (s - 1) / strips)
                    local sy2 = floor(barH * s / strips)
                    if sy2 <= sy1 then sy2 = sy1 + 1 end
                    local t = 1 - ((sy1 + sy2) * 0.5) / max(barH, 1)
                    local c = sampleGradient(gradColors, t)
                    fi = rectPool(obj.fillStrips, fi, V(bx, by + (bh - barH) + sy1), V(barW, sy2 - sy1), c, fillAlpha)
                end
                hidePool(obj.fillStrips, fi)
            end

            if properties.ShowDistance then
                local root = character.PrimaryPart or character:FindFirstChild("HumanoidRootPart")
                local txt = (root and floor((camPos - root.Position).Magnitude) or 0) .. "m"
                obj.distText.Text = txt
                obj.distText.Color = properties.DistanceColor or WHITE
                obj.distText.Size = properties.DistanceSize or 13
                obj.distText.Position = V(pos.X + size.X / 2, pos.Y + size.Y + 2)
                obj.distText.Transparency = 1 - alpha
                obj.distText.Visible = true
            else
                obj.distText.Visible = false
            end

            if properties.ShowWeapon then
                local txt = "[" .. GetWeaponName(player, character, properties.WeaponPath) .. "]"
                obj.weapText.Text = txt
                obj.weapText.Color = properties.WeaponColor or WHITE
                obj.weapText.Size = properties.WeaponSize or 13
                local yOff = properties.ShowDistance and 16 or 2
                obj.weapText.Position = V(pos.X + size.X / 2, pos.Y + size.Y + yOff)
                obj.weapText.Transparency = 1 - alpha
                obj.weapText.Visible = true
            else
                obj.weapText.Visible = false
            end
        end
    end)
    table.insert(connections, renderConn); table.insert(self.ESPConnections, renderConn)

    local wrapper = {
        Objects = barObjects,
        UpdateVisible      = function(self, state) properties.Visible = state end,
        UpdateGradientColors = function(self, colors) properties.GradientColors = colors end,
        UpdateGradient     = function(self, state) properties.Gradient = state end,
        UpdateGradientColor = function(self, i, c)
            local base = properties.GradientColors or DEFAULT_HP_GRADIENT
            local copy = {}; for idx, col in ipairs(base) do copy[idx] = col end
            copy[clamp(i, 1, #copy)] = c
            properties.GradientColors = copy
        end,
        UpdateBarTransparency = function(self, a) properties.BarTransparency = a end,
        UpdateBackgroundAlpha = function(self, a) properties.BackgroundAlpha = a end,
        UpdateBackgroundColor = function(self, c) properties.BackgroundColor = c end,
        UpdateBarWidth      = function(self, w) properties.BarWidth = w end,
        UpdateOffset        = function(self, o) properties.Offset = o end,
        UpdateTeammatesOnly = function(self, s) properties.TeammatesOnly = s end,
        UpdateTeamCheck     = function(self, s) properties.IgnoreTeammates = s end,
        UpdateMaxDistance   = function(self, d) properties.MaxDistance = d end,
        UpdateVisibilityFn  = function(self, fn) properties.VisibilityFn = fn end,
        UpdateVisibleOnly   = function(self, s) properties.VisibleOnly = s end,
        UpdateHiddenOnly    = function(self, s) properties.HiddenOnly = s end,
        UpdateShowDistance  = function(self, s) properties.ShowDistance = s end,
        UpdateShowWeapon    = function(self, s) properties.ShowWeapon = s end,
        UpdateBarType       = function(self, t) properties.BarType = t end,
        UpdateSolidColor    = function(self, c) properties.SolidColor = c end,
        Remove = function(self)
            for _, conn in pairs(connections) do if conn.Disconnect then conn:Disconnect() end end
            for player, _ in pairs(self.Objects) do RemoveBarForPlayer(player) end
        end,
    }
    return AddDrawing(wrapper)
end

return DrawingLibrary
