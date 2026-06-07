-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║   BLOX FRUITS SCRIPT HUB v3.0 - FIXED & OPTIMIZED                         ║
-- ║   Production-Ready with Actual Game Integration                           ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    CORE REFERENCES (CACHED)                              ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoidRootPart = character:WaitForChild("HumanoidRootPart")
local humanoid = character:WaitForChild("Humanoid")

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    CONFIGURATION TABLE                                   ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

local Config = {
    -- Auto Farm Settings
    AutoFarmEnabled = false,
    TargetLevel = 1,
    FarmRadius = 200,
    
    -- Combat Settings
    KillAuraEnabled = false,
    AbilityRotationEnabled = false,
    AutoAttackEnabled = false,
    
    -- Navigation
    TeleportEnabled = false,
    AutoCollectEnabled = false,
    
    -- Safety
    StaminaThreshold = 20,
    HPThreshold = 15,
    
    -- Stats
    MonstersKilled = 0,
    ExperienceGained = 0,
    BeliGained = 0,
}

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    RAYFIELD UI INITIALIZATION                            ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
    Name = "🎮 Blox Fruits Hub v3.0 - FIXED",
    LoadingTitle = "Loading Hub...",
    LoadingSubtitle = "Initializing core modules",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "BloxFruitsHub",
        FileName = "Config"
    },
    Discord = { Enabled = false },
    KeySystem = false,
})

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    UTILITY FUNCTIONS                                     ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

local function notify(title, message, duration)
    Rayfield:Notify({
        Title = title or "Notification",
        Content = message or "No message provided",
        Duration = duration or 5,
        Image = 4483362458,
    })
end

local function getCharacter()
    if not player or not player.Character then return nil end
    return player.Character
end

local function getHumanoidRootPart()
    local char = getCharacter()
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid()
    local char = getCharacter()
    if not char then return nil end
    return char:FindFirstChild("Humanoid")
end

local function getDistance(pos1, pos2)
    return (pos1 - pos2).Magnitude
end

local function isAlive(humanoid)
    return humanoid and humanoid.Health > 0
end

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    BLOX FRUITS SPECIFIC - MONSTER DETECTION              ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

local function findNearestMonster(radius)
    radius = radius or Config.FarmRadius
    local root = getHumanoidRootPart()
    if not root then return nil end
    
    local nearestMonster = nil
    local nearestDistance = radius
    
    -- Search for monsters in Workspace.Enemies folder
    local enemiesFolder = Workspace:FindFirstChild("Enemies")
    if not enemiesFolder then return nil end
    
    for _, monster in pairs(enemiesFolder:GetChildren()) do
        if monster:FindFirstChild("Humanoid") and monster:FindFirstChild("HumanoidRootPart") then
            local monsterHumanoid = monster:FindFirstChild("Humanoid")
            local monsterRoot = monster:FindFirstChild("HumanoidRootPart")
            
            if isAlive(monsterHumanoid) then
                local distance = getDistance(root.Position, monsterRoot.Position)
                if distance < nearestDistance then
                    nearestMonster = monster
                    nearestDistance = distance
                end
            end
        end
    end
    
    return nearestMonster
end

local function getAllMonstersInRadius(radius)
    radius = radius or Config.FarmRadius
    local root = getHumanoidRootPart()
    if not root then return {} end
    
    local monsters = {}
    local enemiesFolder = Workspace:FindFirstChild("Enemies")
    if not enemiesFolder then return {} end
    
    for _, monster in pairs(enemiesFolder:GetChildren()) do
        if monster:FindFirstChild("Humanoid") and monster:FindFirstChild("HumanoidRootPart") then
            local monsterHumanoid = monster:FindFirstChild("Humanoid")
            local monsterRoot = monster:FindFirstChild("HumanoidRootPart")
            
            if isAlive(monsterHumanoid) then
                local distance = getDistance(root.Position, monsterRoot.Position)
                if distance < radius then
                    table.insert(monsters, {
                        model = monster,
                        humanoid = monsterHumanoid,
                        rootPart = monsterRoot,
                        distance = distance
                    })
                end
            end
        end
    end
    
    table.sort(monsters, function(a, b) return a.distance < b.distance end)
    return monsters
end

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    BLOX FRUITS SPECIFIC - COMBAT SYSTEM                  ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

local function getEquippedWeapon()
    local char = getCharacter()
    if not char then return nil end
    return char:FindFirstChildOfClass("Tool")
end

local function activateWeapon()
    local weapon = getEquippedWeapon()
    if weapon and weapon:FindFirstChild("Handle") then
        pcall(function()
            weapon:Activate()
        end)
        return true
    end
    return false
end

local function performCombo(target)
    local root = getHumanoidRootPart()
    if not root or not target or not target:FindFirstChild("HumanoidRootPart") then return end
    
    local targetRoot = target.HumanoidRootPart
    local targetHuman = target:FindFirstChild("Humanoid")
    
    if not isAlive(targetHuman) then return end
    
    -- Position player for attack
    root.CFrame = CFrame.new(root.Position, targetRoot.Position)
    
    -- Perform attacks
    for i = 1, 3 do
        pcall(function()
            activateWeapon()
            task.wait(0.15)
        end)
    end
end

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    TELEPORT SYSTEM (HUMAN-LIKE)                          ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

local function tweenTeleport(targetPosition, speed)
    speed = speed or 100
    local root = getHumanoidRootPart()
    if not root then return false end
    
    local distance = getDistance(root.Position, targetPosition)
    local duration = math.max(distance / speed, 0.1)
    
    local tweenInfo = TweenInfo.new(
        duration,
        Enum.EasingStyle.Linear,
        Enum.EasingDirection.InOut
    )
    
    local tween = TweenService:Create(root, tweenInfo, {
        CFrame = CFrame.new(targetPosition)
    })
    
    pcall(function()
        tween:Play()
        tween.Completed:Wait()
    end)
    
    return true
end

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    AUTO FARM SYSTEM (CORE LOOP)                          ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

local autoFarmLoop = nil

local function startAutoFarm()
    if autoFarmLoop then return end
    
    autoFarmLoop = task.spawn(function()
        notify("✅ Auto Farm Started", "Farming monsters...", 3)
        
        while Config.AutoFarmEnabled do
            local root = getHumanoidRootPart()
            local humanoid = getHumanoid()
            
            if not root or not humanoid or not isAlive(humanoid) then
                task.wait(1)
                continue
            end
            
            -- Get nearest monster
            local targetMonster = findNearestMonster(Config.FarmRadius)
            
            if targetMonster then
                local targetRoot = targetMonster:FindFirstChild("HumanoidRootPart")
                if targetRoot then
                    -- Teleport near monster
                    tweenTeleport(targetRoot.Position + Vector3.new(0, 5, 0), 200)
                    task.wait(0.3)
                    
                    -- Attack
                    performCombo(targetMonster)
                    
                    Config.MonstersKilled = Config.MonstersKilled + 1
                end
            else
                -- No monsters found, wait
                task.wait(1)
            end
            
            task.wait(0.5)
        end
        
        autoFarmLoop = nil
        notify("⏹️ Auto Farm Stopped", "Farming stopped", 2)
    end)
end

local function stopAutoFarm()
    Config.AutoFarmEnabled = false
    if autoFarmLoop then
        task.cancel(autoFarmLoop)
        autoFarmLoop = nil
    end
end

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    KILL AURA SYSTEM                                      ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

local killAuraLoop = nil

local function startKillAura()
    if killAuraLoop then return end
    
    killAuraLoop = task.spawn(function()
        notify("✅ Kill Aura Activated", "Attacking all nearby enemies...", 3)
        
        while Config.KillAuraEnabled do
            local root = getHumanoidRootPart()
            local humanoid = getHumanoid()
            
            if not root or not humanoid or not isAlive(humanoid) then
                task.wait(1)
                continue
            end
            
            -- Get all monsters nearby
            local monsters = getAllMonstersInRadius(100)
            
            for _, monsterData in pairs(monsters) do
                if isAlive(monsterData.humanoid) then
                    -- Quick attack without teleporting
                    root.CFrame = CFrame.new(root.Position, monsterData.rootPart.Position)
                    performCombo(monsterData.model)
                end
            end
            
            task.wait(0.2)
        end
        
        killAuraLoop = nil
        notify("⏹️ Kill Aura Deactivated", "Stopped attacking", 2)
    end)
end

local function stopKillAura()
    Config.KillAuraEnabled = false
    if killAuraLoop then
        task.cancel(killAuraLoop)
        killAuraLoop = nil
    end
end

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    AUTO COLLECT SYSTEM                                   ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

local autoCollectLoop = nil

local function startAutoCollect()
    if autoCollectLoop then return end
    
    autoCollectLoop = task.spawn(function()
        notify("✅ Auto Collect Started", "Collecting drops...", 3)
        
        while Config.AutoCollectEnabled do
            local root = getHumanoidRootPart()
            if not root then
                task.wait(1)
                continue
            end
            
            -- Find all loot items
            for _, item in pairs(Workspace:GetChildren()) do
                if item:IsA("Model") or item:IsA("Part") then
                    local itemName = item.Name:lower()
                    
                    -- Check for loot items (adjust names based on actual Blox Fruits drops)
                    if itemName:find("cash") or itemName:find("money") or itemName:find("drop") or 
                       itemName:find("fruit") or itemName:find("beli") then
                        
                        local itemPos = item:IsA("Model") and item:FindFirstChild("HumanoidRootPart") and 
                                       item.HumanoidRootPart.Position or item.Position
                        
                        local distance = getDistance(root.Position, itemPos)
                        
                        if distance < 200 then
                            tweenTeleport(itemPos + Vector3.new(0, 3, 0), 300)
                            task.wait(0.2)
                        end
                    end
                end
            end
            
            task.wait(0.5)
        end
        
        autoCollectLoop = nil
        notify("⏹️ Auto Collect Stopped", "Stopped collecting", 2)
    end)
end

local function stopAutoCollect()
    Config.AutoCollectEnabled = false
    if autoCollectLoop then
        task.cancel(autoCollectLoop)
        autoCollectLoop = nil
    end
end

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    UI TABS & CONTROLS                                    ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

-- TAB 1: AUTO FARM
local FarmTab = Window:CreateTab("🚀 Auto Farm", 4483362458)

local FarmSection = FarmTab:CreateSection("Auto Farm Control")

local autoFarmToggle = FarmTab:CreateToggle({
    Name = "Enable Auto Farm",
    CurrentValue = false,
    Flag = "AutoFarmToggle",
    Callback = function(Value)
        Config.AutoFarmEnabled = Value
        if Value then
            startAutoFarm()
        else
            stopAutoFarm()
        end
    end,
})

local farmRadiusSlider = FarmTab:CreateSlider({
    Name = "Farm Radius",
    Min = 50,
    Max = 500,
    Default = 200,
    Round = 10,
    Flag = "FarmRadiusSlider",
    Callback = function(Value)
        Config.FarmRadius = Value
    end,
})

local farmStatsLabel = FarmTab:CreateLabel("Monsters Killed: 0")

task.spawn(function()
    while true do
        task.wait(1)
        farmStatsLabel:Set("Monsters Killed: " .. Config.MonstersKilled)
    end
end)

-- TAB 2: COMBAT
local CombatTab = Window:CreateTab("⚔️ Combat", 4483362458)

local CombatSection = CombatTab:CreateSection("Combat Features")

local killAuraToggle = CombatTab:CreateToggle({
    Name = "Enable Kill Aura",
    CurrentValue = false,
    Flag = "KillAuraToggle",
    Callback = function(Value)
        Config.KillAuraEnabled = Value
        if Value then
            startKillAura()
        else
            stopKillAura()
        end
    end,
})

local autoCollectToggle = CombatTab:CreateToggle({
    Name = "Enable Auto Collect",
    CurrentValue = false,
    Flag = "AutoCollectToggle",
    Callback = function(Value)
        Config.AutoCollectEnabled = Value
        if Value then
            startAutoCollect()
        else
            stopAutoCollect()
        end
    end,
})

-- TAB 3: SETTINGS
local SettingsTab = Window:CreateTab("⚙️ Settings", 4483362458)

local SafetySection = SettingsTab:CreateSection("Safety Settings")

local hpThresholdSlider = SettingsTab:CreateSlider({
    Name = "HP Threshold (%)",
    Min = 5,
    Max = 50,
    Default = 15,
    Round = 1,
    Flag = "HPThreshold",
    Callback = function(Value)
        Config.HPThreshold = Value
    end,
})

local StatsSection = SettingsTab:CreateSection("Session Stats")

local sessionLabel = SettingsTab:CreateLabel("Session Time: 0s")
local startTime = tick()

task.spawn(function()
    while true do
        task.wait(1)
        local elapsed = math.floor(tick() - startTime)
        local hours = math.floor(elapsed / 3600)
        local minutes = math.floor((elapsed % 3600) / 60)
        local seconds = elapsed % 60
        sessionLabel:Set(string.format("Session Time: %02dh %02dm %02ds", hours, minutes, seconds))
    end
end)

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    CHARACTER RESPAWN HANDLING                            ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

player.CharacterAdded:Connect(function(newCharacter)
    character = newCharacter
    humanoidRootPart = character:WaitForChild("HumanoidRootPart")
    humanoid = character:WaitForChild("Humanoid")
    notify("✅ Respawned", "Character loaded", 2)
end)

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    KEYBOARD SHORTCUTS                                    ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.KeyCode == Enum.KeyCode.F then
        Config.AutoFarmEnabled = not Config.AutoFarmEnabled
        autoFarmToggle:Set(Config.AutoFarmEnabled)
        if Config.AutoFarmEnabled then startAutoFarm() else stopAutoFarm() end
    elseif input.KeyCode == Enum.KeyCode.G then
        Config.KillAuraEnabled = not Config.KillAuraEnabled
        killAuraToggle:Set(Config.KillAuraEnabled)
        if Config.KillAuraEnabled then startKillAura() else stopKillAura() end
    elseif input.KeyCode == Enum.KeyCode.C then
        Config.AutoCollectEnabled = not Config.AutoCollectEnabled
        autoCollectToggle:Set(Config.AutoCollectEnabled)
        if Config.AutoCollectEnabled then startAutoCollect() else stopAutoCollect() end
    end
end)

-- ╔═══════════════════════════════════════════════════════════════════════════╗
-- ║                    INITIALIZATION COMPLETE                               ║
-- ╚═══════════════════════════════════════════════════════════════════════════╝

notify("✅ Hub Loaded", "Blox Fruits Hub v3.0 Ready!", 5)
print("✅ Blox Fruits Hub v3.0 Loaded Successfully!")
print("📖 Keyboard Shortcuts:")
print("   • F Key - Toggle Auto Farm")
print("   • G Key - Toggle Kill Aura")
print("   • C Key - Toggle Auto Collect")
