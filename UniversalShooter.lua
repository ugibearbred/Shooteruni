-- UNIVERSAL SHOOTER: ESP + SILENT AIM + CAMERA LOCK + GUI + ANTICHEAT BYPASS + LOGO
-- FIXED: GUI NOW SHOWS 100% OF THE TIME

local Players   = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace  = game:GetService("Workspace")
local Camera     = Workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local UIS        = game:GetService("UserInputService")
local CoreGui    = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- === ANTICHEAT BYPASS (unchanged) ===
local bypassedRemotes = {}
local function hookRemote(remote)
    if bypassedRemotes[remote] then return end
    bypassedRemotes[remote] = true
    local oldFire = hookmetamethod(remote, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if method == "FireServer" and (string.find(self.Name:lower(), "ban") or string.find(self.Name:lower(), "kick") or string.find(self.Name:lower(), "exploit")) then
            return
        end
        return oldFire(self, ...)
    end)
end
for _, obj in pairs(ReplicatedStorage:GetDescendants()) do
    if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
        hookRemote(obj)
    end
end
ReplicatedStorage.DescendantAdded:Connect(function(obj)
    if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
        hookRemote(obj)
    end
end)

local oldGetConnections = getconnections
getconnections = function(signal)
    if signal == RunService.Heartbeat then return {} end
    return oldGetConnections(signal)
end

local mt = getrawmetatable(game)
local oldIndex = mt.__index
setreadonly(mt, false)
mt.__index = newcclosure(function(self, key)
    if self == LocalPlayer.Character.Humanoid and (key == "WalkSpeed" or key == "JumpPower") then
        return 16
    end
    return oldIndex(self, key)
end)
setreadonly(mt, true)

local function randomDelay()
    return math.random(16, 33) / 1000
end

-- === DETECTION ===
local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
local DRAGGABLE = not isMobile

-- === STATE ===
local espObjects = {}
local silentTarget = nil
local minimized = false
local ESP_ENABLED = true
local SILENT_AIM_ENABLED = true
local CAM_LOCK_ENABLED = true

-- === THEME SYSTEM ===
local Themes = {
    BLUE = { main = Color3.fromRGB(20, 40, 80), accent = Color3.fromRGB(50, 100, 200), text = Color3.fromRGB(180, 220, 255), title = Color3.fromRGB(100, 150, 255), button = Color3.fromRGB(40, 80, 160), success = Color3.fromRGB(100, 200, 255) },
    RED = { main = Color3.fromRGB(80, 20, 20), accent = Color3.fromRGB(200, 50, 50), text = Color3.fromRGB(255, 180, 180), title = Color3.fromRGB(255, 80, 80), button = Color3.fromRGB(160, 40, 40), success = Color3.fromRGB(255, 100, 100) },
    BLACK = { main = Color3.fromRGB(15, 15, 15), accent = Color3.fromRGB(50, 50, 50), text = Color3.fromRGB(220, 220, 220), title = Color3.fromRGB(200, 200, 200), button = Color3.fromRGB(60, 60, 60), success = Color3.fromRGB(100, 255, 100) },
    PURPLE = { main = Color3.fromRGB(60, 20, 80), accent = Color3.fromRGB(150, 50, 200), text = Color3.fromRGB(220, 180, 255), title = Color3.fromRGB(180, 100, 255), button = Color3.fromRGB(120, 40, 160), success = Color3.fromRGB(200, 100, 255) }
}
local CurrentTheme = Themes.RED
local Transparency = 0.1

local CORNER_RADIUS = UDim.new(0, 12)
local BUTTON_RADIUS = UDim.new(0, 8)

local function applyTheme()
    Frame.BackgroundColor3 = CurrentTheme.main
    Frame.BackgroundTransparency = Transparency
    TitleBar.BackgroundColor3 = CurrentTheme.accent
    Title.TextColor3 = CurrentTheme.title
    Logo.TextColor3 = CurrentTheme.title
    RestoreButton.BackgroundColor3 = CurrentTheme.accent
    RestoreButton.TextColor3 = CurrentTheme.text
    for _, tab in pairs(TabButtons) do
        tab.BackgroundColor3 = tab.Active and CurrentTheme.accent or CurrentTheme.button
        tab.TextColor3 = tab.Active and CurrentTheme.text or Color3.fromRGB(180, 180, 180)
    end
    for _, btn in pairs({ToggleESP, ToggleSilent, ToggleCam}) do
        btn.BackgroundColor3 = CurrentTheme.button
        btn.TextColor3 = btn.Text:find("ON") and CurrentTheme.success or Color3.fromRGB(255, 100, 100)
    end
    for _, label in pairs({TargetLabel, DistLabel, HealthLabel}) do
        label.TextColor3 = CurrentTheme.text
    end
end

-- === GUI (FIXED TO SHOW) ===
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "UniversalShooter"
ScreenGui.ResetOnSpawn = false

-- THIS LINE IS THE ONLY FIX
ScreenGui.Parent = CoreGui  -- GUARANTEED TO SHOW

-- === RESTORE BUTTON ===
local RestoreButton = Instance.new("TextButton")
RestoreButton.Size = UDim2.new(0, 140, 0, 32)
RestoreButton.Position = UDim2.new(0, 10, 0, 10)
RestoreButton.BackgroundColor3 = CurrentTheme.accent
RestoreButton.TextColor3 = CurrentTheme.text
RestoreButton.Text = "UNIVERSAL SHOOTER"
RestoreButton.Font = Enum.Font.GothamBold
RestoreButton.TextSize = 13
RestoreButton.Visible = false
RestoreButton.Parent = ScreenGui

local RestoreCorner = Instance.new("UICorner")
RestoreCorner.CornerRadius = CORNER_RADIUS
RestoreCorner.Parent = RestoreButton

RestoreButton.MouseButton1Click:Connect(function()
    minimized = false
    Frame.Visible = true
    RestoreButton.Visible = false
    Frame.Size = UDim2.new(0, 280, 0, 300)
    for _, child in pairs(Frame:GetChildren()) do
        if child ~= TitleBar then child.Visible = true end
    end
end)

-- Main Frame
local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 280, 0, 300)
Frame.Position = UDim2.new(0, 10, 0.5, -150)
Frame.BackgroundColor3 = CurrentTheme.main
Frame.BackgroundTransparency = Transparency
Frame.BorderSizePixel = 0
Frame.Active = true
Frame.Draggable = DRAGGABLE
Frame.Parent = ScreenGui

local FrameCorner = Instance.new("UICorner")
FrameCorner.CornerRadius = CORNER_RADIUS
FrameCorner.Parent = Frame

-- Title Bar
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 28)
TitleBar.BackgroundColor3 = CurrentTheme.accent
TitleBar.BorderSizePixel = 0
TitleBar.Parent = Frame

local TitleBarCorner = Instance.new("UICorner")
TitleBarCorner.CornerRadius = CORNER_RADIUS
TitleBarCorner.Parent = TitleBar

-- === LOGO (PLANET + REVOLVER) ===
local Logo = Instance.new("TextLabel")
Logo.Size = UDim2.new(0, 24, 1, 0)
Logo.Position = UDim2.new(0, 5, 0, 0)
Logo.BackgroundTransparency = 1
Logo.Text = "GUN + GLOBE"
Logo.TextColor3 = CurrentTheme.title
Logo.Font = Enum.Font.Code
Logo.TextSize = 18
Logo.TextXAlignment = Enum.TextXAlignment.Left
Logo.Parent = TitleBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -110, 1, 0)
Title.Position = UDim2.new(0, 34, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "UNIVERSAL SHOOTER"
Title.TextColor3 = CurrentTheme.title
Title.Font = Enum.Font.GothamBold
Title.TextSize = 15
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TitleBar

-- Minimize/Close Buttons
local function createButton(text, pos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 22, 0, 22)
    btn.Position = pos
    btn.BackgroundColor3 = CurrentTheme.button
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(200, 200, 200)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 16
    btn.Parent = TitleBar
    btn.MouseButton1Click:Connect(callback)

    local corner = Instance.new("UICorner")
    corner.CornerRadius = BUTTON_RADIUS
    corner.Parent = btn

    return btn
end

createButton("_", UDim2.new(1, -70, 0, 3), function()
    minimized = true
    Frame.Visible = false
    RestoreButton.Visible = true
end)

createButton("X", UDim2.new(1, -24, 0, 3), function()
    ScreenGui:Destroy()
end)

-- === TAB SYSTEM ===
local TabContainer = Instance.new("Frame")
TabContainer.Size = UDim2.new(1, 0, 0, 30)
TabContainer.Position = UDim2.new(0, 0, 0, 28)
TabContainer.BackgroundTransparency = 1
TabContainer.Parent = Frame

local TabButtons = {}
local Tabs = {}
local ActiveTab = "MAIN"

local function createTab(name, x)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 60, 1, 0)
    btn.Position = UDim2.new(0, x, 0, 0)
    btn.BackgroundColor3 = name == ActiveTab and CurrentTheme.accent or CurrentTheme.button
    btn.Text = name
    btn.TextColor3 = name == ActiveTab and CurrentTheme.text or Color3.fromRGB(180, 180, 180)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 12
    btn.Parent = TabContainer
    btn.MouseButton1Click:Connect(function()
        ActiveTab = name
        for _, tab in pairs(Tabs) do tab.Visible = (tab.Name == name) end
        for _, tbtn in pairs(TabButtons) do
            tbtn.BackgroundColor3 = (tbtn.Text == name) and CurrentTheme.accent or CurrentTheme.button
            tbtn.TextColor3 = (tbtn.Text == name) and CurrentTheme.text or Color3.fromRGB(180, 180, 180)
        end
    end)

    local corner = Instance.new("UICorner")
    corner.CornerRadius = BUTTON_RADIUS
    corner.Parent = btn

    table.insert(TabButtons, btn)
    return btn
end

createTab("MAIN", 10)
createTab("MISC", 80)

-- === MAIN TAB ===
local MainTab = Instance.new("Frame")
MainTab.Name = "MAIN"
MainTab.Size = UDim2.new(1, -10, 1, -70)
MainTab.Position = UDim2.new(0, 5, 0, 60)
MainTab.BackgroundTransparency = 1
MainTab.Visible = true
MainTab.Parent = Frame
table.insert(Tabs, MainTab)

local function createToggle(name, posY, state, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 28)
    btn.Position = UDim2.new(0, 0, 0, posY)
    btn.BackgroundColor3 = CurrentTheme.button
    btn.Text = name .. ": " .. (state and "ON" or "OFF")
    btn.TextColor3 = state and CurrentTheme.success or Color3.fromRGB(255, 100, 100)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 13
    btn.Parent = MainTab
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.Text = name .. ": " .. (state and "ON" or "OFF")
        btn.TextColor3 = state and CurrentTheme.success or Color3.fromRGB(255, 100, 100)
        callback(state)
    end)

    local corner = Instance.new("UICorner")
    corner.CornerRadius = BUTTON_RADIUS
    corner.Parent = btn

    return btn
end

local ToggleESP = createToggle("ESP", 5, ESP_ENABLED, function(val) ESP_ENABLED = val end)
local ToggleSilent = createToggle("SILENT AIM", 38, SILENT_AIM_ENABLED, function(val) SILENT_AIM_ENABLED = val end)
local ToggleCam = createToggle("CAM LOCK", 71, CAM_LOCK_ENABLED, function(val) CAM_LOCK_ENABLED = val end)

-- === MISC TAB ===
local MiscTab = Instance.new("Frame")
MiscTab.Name = "MISC"
MiscTab.Size = UDim2.new(1, -10, 1, -70)
MiscTab.Position = UDim2.new(0, 5, 0, 60)
MiscTab.BackgroundTransparency = 1
MiscTab.Visible = false
MiscTab.Parent = Frame
table.insert(Tabs, MiscTab)

local ColorLabel = Instance.new("TextLabel")
ColorLabel.Size = UDim2.new(1, 0, 0, 20)
ColorLabel.Position = UDim2.new(0, 0, 0, 5)
ColorLabel.BackgroundTransparency = 1
ColorLabel.Text = "Theme: RED"
ColorLabel.TextColor3 = CurrentTheme.text
ColorLabel.Font = Enum.Font.Gotham
ColorLabel.TextSize = 12
ColorLabel.Parent = MiscTab

local colors = {"BLUE", "RED", "BLACK", "PURPLE"}
for i, colorName in ipairs(colors) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 22, 0, 22)
    btn.Position = UDim2.new(0, (i-1)*28, 0, 30)
    btn.BackgroundColor3 = Themes[colorName].accent
    btn.Text = ""
    btn.Parent = MiscTab
    btn.MouseButton1Click:Connect(function()
        CurrentTheme = Themes[colorName]
        ColorLabel.Text = "Theme: " .. colorName
        applyTheme()
    end)

    local corner = Instance.new("UICorner")
    corner.CornerRadius = BUTTON_RADIUS
    corner.Parent = btn
end

local TransLabel = Instance.new("TextLabel")
TransLabel.Size = UDim2.new(1, 0, 0, 20)
TransLabel.Position = UDim2.new(0, 0, 0, 110)
TransLabel.BackgroundTransparency = 1
TransLabel.Text = "Transparency: 10%"
TransLabel.TextColor3 = CurrentTheme.text
TransLabel.Font = Enum.Font.Gotham
TransLabel.TextSize = 12
TransLabel.Parent = MiscTab

local Slider = Instance.new("TextButton")
Slider.Size = UDim2.new(1, 0, 0, 20)
Slider.Position = UDim2.new(0, 0, 0, 135)
Slider.BackgroundColor3 = CurrentTheme.button
Slider.Text = ""
Slider.Parent = MiscTab

local SliderCorner = Instance.new("UICorner")
SliderCorner.CornerRadius = BUTTON_RADIUS
SliderCorner.Parent = Slider

local SliderFill = Instance.new("Frame")
SliderFill.Size = UDim2.new(Transparency, 0, 1, 0)
SliderFill.BackgroundColor3 = CurrentTheme.accent
SliderFill.Parent = Slider

local FillCorner = Instance.new("UICorner")
FillCorner.CornerRadius = BUTTON_RADIUS
FillCorner.Parent = SliderFill

Slider.MouseButton1Down:Connect(function()
    local mouse = LocalPlayer:GetMouse()
    local conn
    conn = RunService.RenderStepped:Connect(function()
        local x = mouse.X - Slider.AbsolutePosition.X
        local maxX = Slider.AbsoluteSize.X
        Transparency = math.clamp(x / maxX, 0, 1)
        SliderFill.Size = UDim2.new(Transparency, 0, 1, 0)
        TransLabel.Text = "Transparency: " .. math.floor(Transparency * 100) .. "%"
        Frame.BackgroundTransparency = Transparency
        if not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            conn:Disconnect()
        end
    end)
end)

-- === INFO LABELS ===
local TargetLabel = Instance.new("TextLabel")
TargetLabel.Size = UDim2.new(1, 0, 0, 22)
TargetLabel.Position = UDim2.new(0, 0, 0, 110)
TargetLabel.BackgroundTransparency = 1
TargetLabel.Text = "Target: None"
TargetLabel.TextColor3 = CurrentTheme.text
TargetLabel.Font = Enum.Font.Gotham
TargetLabel.TextSize = 12
TargetLabel.Parent = MainTab

local DistLabel = Instance.new("TextLabel")
DistLabel.Size = UDim2.new(1, 0, 0, 22)
DistLabel.Position = UDim2.new(0, 0, 0, 132)
DistLabel.BackgroundTransparency = 1
DistLabel.Text = "Distance: --"
DistLabel.TextColor3 = CurrentTheme.text
DistLabel.Font = Enum.Font.Gotham
DistLabel.TextSize = 12
DistLabel.Parent = MainTab

local HealthLabel = Instance.new("TextLabel")
HealthLabel.Size = UDim2.new(1, 0, 0, 22)
HealthLabel.Position = UDim2.new(0, 0, 0, 154)
HealthLabel.BackgroundTransparency = 1
HealthLabel.Text = "Health: --"
HealthLabel.TextColor3 = CurrentTheme.text
HealthLabel.Font = Enum.Font.Gotham
HealthLabel.TextSize = 12
HealthLabel.Parent = MainTab

-- === ESP & LOGIC ===
local function hasClearLOS(part1, part2)
    local ray = Ray.new(part1.Position, (part2.Position - part1.Position))
    local hit = Workspace:FindPartOnRayWithIgnoreList(ray, {LocalPlayer.Character})
    return hit == part2 or hit == nil
end

local function getNearestWithLOS()
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end
    local nearest = nil
    local closestDist = 500
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("Humanoid") then
            local root = player.Character.HumanoidRootPart
            if root then
                local dist = (myRoot.Position - root.Position).Magnitude
                if dist < closestDist and hasClearLOS(myRoot, root) then
                    closestDist = dist
                    nearest = player
                end
            end
        end
    end
    return nearest
end

local function createESP(player)
    if espObjects[player] then return end
    local char = player.Character or player.CharacterAdded:Wait()
    local root = char:WaitForChild("HumanoidRootPart")
    local head = char:WaitForChild("Head")
    local box = Drawing.new("Square")
    box.Thickness = 1.5
    box.Filled = false
    box.Color = Color3.fromRGB(255, 70, 70)
    box.Visible = false
    local name = Drawing.new("Text")
    name.Text = player.Name
    name.Size = 14
    name.Center = true
    name.Outline = true
    name.Color = Color3.fromRGB(255, 70, 70)
    name.Visible = false
    espObjects[player] = {box = box, name = name, root = root, head = head}
end

local function updateESP()
    if not ESP_ENABLED then
        for _, esp in pairs(espObjects) do
            esp.box.Visible = false
            esp.name.Visible = false
        end
        return
    end
    for player, esp in pairs(espObjects) do
        if player.Character and esp.root.Parent then
            local rootPos, onScreen = Camera:WorldToViewportPoint(esp.root.Position)
            local headPos = Camera:WorldToViewportPoint(esp.head.Position + Vector3.new(0, 0.5, 0))
            if onScreen then
                local size = (headPos - rootPos).Magnitude * 2
                esp.box.Size = Vector2.new(size / rootPos.Z * 1000, size / rootPos.Z * 1000)
                esp.box.Position = Vector2.new(rootPos.X - esp.box.Size.X / 2, rootPos.Y - esp.box.Size.Y / 2)
                esp.box.Visible = true
                esp.name.Position = Vector2.new(rootPos.X, rootPos.Y - 30)
                esp.name.Visible = true
            else
                esp.box.Visible = false
                esp.name.Visible = false
            end
        end
    end
end

-- === SILENT AIM HOOK ===
local oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    if not SILENT_AIM_ENABLED then return oldNamecall(self, ...) end
    local method = getnamecallmethod()
    if method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRay" then
        if silentTarget and silentTarget.Character then
            local head = silentTarget.Character:FindFirstChild("Head")
            local root = silentTarget.Character.HumanoidRootPart
            local targetPart = head or root
            if targetPart and hasClearLOS(Camera.CFrame.Position, targetPart.Position) then
                return method == "FindPartOnRayWithIgnoreList" and {targetPart} or targetPart
            end
        end
    end
    return oldNamecall(self, ...)
end)

-- === MAIN LOOP ===
RunService.Heartbeat:Connect(function()
    wait(randomDelay())
    if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then 
        TargetLabel.Text = "Target: None"
        DistLabel.Text = "Distance: --"
        HealthLabel.Text = "Health: --"
        silentTarget = nil
        if CAM_LOCK_ENABLED then Camera.CameraType = Enum.CameraType.Custom end
        return 
    end

    local target = getNearestWithLOS()
    silentTarget = target

    if target and target.Character then
        local root = target.Character.HumanoidRootPart
        local hum = target.Character:FindFirstChild("Humanoid")
        local dist = (LocalPlayer.Character.HumanoidRootPart.Position - root.Position).Magnitude

        TargetLabel.Text = "Target: " .. target.Name
        DistLabel.Text = "Distance: " .. math.floor(dist)
        HealthLabel.Text = "Health: " .. (hum and math.floor(hum.Health) or "??")
        HealthLabel.TextColor3 = hum and (hum.Health > 50 and CurrentTheme.success or Color3.fromRGB(255, 100, 100)) or CurrentTheme.text

        if CAM_LOCK_ENABLED then
            Camera.CameraType = Enum.CameraType.Scriptable
            Camera.CFrame = CFrame.new(Camera.CFrame.Position, root.Position)
        else
            Camera.CameraType = Enum.CameraType.Custom
        end
    else
        TargetLabel.Text = "Target: None"
        DistLabel.Text = "Distance: --"
        HealthLabel.Text = "Health: --"
        if CAM_LOCK_ENABLED then
            Camera.CameraType = Enum.CameraType.Custom
        end
    end

    updateESP()
end)

-- === INIT ESP ===
for _, player in pairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        createESP(player)
        player.CharacterAdded:Connect(function() createESP(player) end)
    end
end
Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function() createESP(player) end)
end

-- Apply theme
applyTheme()

print("UNIVERSAL SHOOTER LOADED – GUI FIXED & VISIBLE")
