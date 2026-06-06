-- ╔════════════════════════════════════════════════════════════════════╗
-- ║   BLOX FRUITS UTILITY HUB v2.0 - RAYFIELD INTEGRATED               ║
-- ║   Multi-Feature GUI with Modular Execution & TP Bypass             ║
-- ╚════════════════════════════════════════════════════════════════════╝

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    CORE INITIALIZATION                             ║
-- ╚════════════════════════════════════════════════════════════════════╝

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoidRootPart = character:WaitForChild("HumanoidRootPart")
local humanoid = character:WaitForChild("Humanoid")

-- Verify local environment
if not humanoidRootPart or not character then
    error("❌ Invalid local environment detected!")
    return
end

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    GLOBAL CONFIGURATION TABLE                      ║
-- ╚════════════════════════════════════════════════════════════════════╝

local Config = {
    -- Automation Settings
    AutoChestEnabled = false,
    ChestDetectionRange = 300,
    
    -- Movement Settings
    MovementSpeed = 150,
    CollectionDelay = 0.5,
    TPBypassEnabled = true,
    NoClipEnabled = false,
    
    -- Combat Settings
    AutoFarmEnabled = false,
    EnemyDetectionRange = 200,
    AttackDelay = 0.1,
    
    -- Server Hop Settings
    ServerHopEnabled = false,
    AutoServerHopOnEmpty = false,
    
    -- Status
    IsRunning = false,
    ChestsCollected = 0,
    EnemiesKilled = 0,
}

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    LOAD RAYFIELD UI LIBRARY                        ║
-- ╚════════════════════════════════════════════════════════════════════╝

local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
    Name = "🎮 Blox Fruits Utility Hub v2.0",
    LoadingTitle = "Initializing Hub...",
    LoadingSubtitle = "Loading core modules",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "RayfieldConfig",
        FileName = "BloxFruitsHub"
    },
    Discord = {
        Enabled = false,
    },
    KeySystem = false,
})

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    UTILITY FUNCTIONS                               ║
-- ╚════════════════════════════════════════════════════════════════════╝

local function notifyPlayer(title, message, duration)
    Rayfield:Notify({
        Title = title or "Notification",
        Content = message or "No message provided",
        Duration = duration or 5,
        Image = 4483362458,
    })
end

local function findCharacterPart()
    if not player or not player.Character then
        return nil
    end
    return player.Character:FindFirstChild("HumanoidRootPart")
end

local function getTweenInfo(distance)
    local speed = Config.MovementSpeed or 150
    local duration = math.max(distance / speed, 0.1)
    return TweenInfo.new(
        duration,
        Enum.EasingStyle.Linear,
        Enum.EasingDirection.InOut
    )
end

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    TELEPORT BYPASS SYSTEM                          ║
-- ╚════════════════════════════════════════════════════════════════════╝

local function enableNoClip(state)
    if not character or not character.Parent then return end
    
    for _, part in pairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = not state
        end
    end
end

local function teleportWithBypass(targetPosition)
    local root = findCharacterPart()
    if not root then return false end
    
    if not Config.TPBypassEnabled then
        root.CFrame = CFrame.new(targetPosition)
        return true
    end
    
    -- Enable noclip if bypass enabled
    if Config.NoClipEnabled then
        task.spawn(function()
            enableNoClip(true)
            task.wait(2)
            enableNoClip(false)
        end)
    end
    
    -- Create smooth tween
    local distance = (targetPosition - root.Position).Magnitude
    local tweenInfo = getTweenInfo(distance)
    
    local tween = TweenService:Create(root, tweenInfo, {CFrame = CFrame.new(targetPosition)})
    
    local success = pcall(function()
        tween:Play()
        tween.Completed:Connect(function()
            tween:Destroy()
        end)
    end)
    
    return success
end

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    CHEST DETECTION & COLLECTION                    ║
-- ╚════════════════════════════════════════════════════════════════════╝

local function findNearbyChests()
    local chests = {}
    local root = findCharacterPart()
    if not root then return chests end
    
    local success = pcall(function()
        for _, descendant in pairs(Workspace:GetDescendants()) do
            if descendant:IsA("Model") or descendant:IsA("Part") then
                local name = descendant.Name:lower()
                
                -- Check for chest identifiers
                if name:find("chest") or name:find("treasure") or name:find("loot") then
                    local chestPos = nil
                    
                    if descendant:IsA("Model") and descendant:FindFirstChild("HumanoidRootPart") then
                        chestPos = descendant.HumanoidRootPart.Position
                    elseif descendant:IsA("Part") then
                        chestPos = descendant.Position
                    end
                    
                    if chestPos then
                        local distance = (chestPos - root.Position).Magnitude
                        if distance < Config.ChestDetectionRange then
                            table.insert(chests, {
                                model = descendant,
                                position = chestPos,
                                distance = distance
                            })
                        end
                    end
                end
            end
        end
    end)
    
    if success then
        table.sort(chests, function(a, b) return a.distance < b.distance end)
    end
    
    return chests
end

local function interactWithChest(chest)
    if not chest or not chest.Parent then return false end
    
    local success = false
    
    pcall(function()
        -- Method 1: Try RemoteEvent
        for _, child in pairs(chest:GetChildren()) do
            if child:IsA("RemoteEvent") and child.Name:lower():find("open") then
                child:FireServer()
                success = true
                return
            end
        end
        
        -- Method 2: Try parent model events
        if chest.Parent then
            for _, child in pairs(chest.Parent:GetChildren()) do
                if child:IsA("RemoteEvent") then
                    child:FireServer()
                    success = true
                    return
                end
            end
        end
        
        -- Method 3: Direct collision trigger
        local root = findCharacterPart()
        if root then
            root.CFrame = CFrame.new(chest.Position + Vector3.new(0, 3, 0))
            task.wait(0.2)
            success = true
        end
    end)
    
    return success
end

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    AUTO CHEST FARM LOOP                            ║
-- ╚════════════════════════════════════════════════════════════════════╝

local autoChestLoop = nil

local function startAutoChestFarm()
    if autoChestLoop then return end
    
    autoChestLoop = task.spawn(function()
        notifyPlayer("✅ Auto Chest Farm", "Started farming chests...", 3)
        
        while Config.AutoChestEnabled do
            local root = findCharacterPart()
            if not root or not root.Parent then
                task.wait(1)
                continue
            end
            
            local chests = findNearbyChests()
            
            if #chests == 0 then
                -- Check for auto server hop
                if Config.AutoServerHopOnEmpty then
                    notifyPlayer("🔄 Server Hop", "No chests found! Hopping servers...", 3)
                    task.wait(2)
                    serverHop()
                end
                task.wait(2)
            else
                local nearestChest = chests[1]
                
                -- Teleport to chest
                teleportWithBypass(nearestChest.position + Vector3.new(0, 5, 0))
                task.wait(0.5)
                
                -- Interact with chest
                if interactWithChest(nearestChest.model) then
                    Config.ChestsCollected = Config.ChestsCollected + 1
                end
                
                task.wait(Config.CollectionDelay)
            end
        end
        
        autoChestLoop = nil
        notifyPlayer("⏹️ Auto Chest Farm", "Stopped farming chests", 3)
    end)
end

local function stopAutoChestFarm()
    Config.AutoChestEnabled = false
    if autoChestLoop then
        task.cancel(autoChestLoop)
        autoChestLoop = nil
    end
end

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    ENEMY DETECTION & AUTO FARM                     ║
-- ╚════════════════════════════════════════════════════════════════════╝

local function findNearbyEnemies()
    local enemies = {}
    local root = findCharacterPart()
    if not root then return enemies end
    
    pcall(function()
        local enemyFolders = {
            Workspace:FindFirstChild("Enemies"),
            Workspace:FindFirstChild("NPCs"),
        }
        
        for _, folder in pairs(enemyFolders) do
            if folder then
                for _, enemy in pairs(folder:GetChildren()) do
                    if enemy:FindFirstChild("Humanoid") and enemy:FindFirstChild("HumanoidRootPart") then
                        local distance = (enemy.HumanoidRootPart.Position - root.Position).Magnitude
                        if distance < Config.EnemyDetectionRange then
                            table.insert(enemies, {
                                model = enemy,
                                humanoid = enemy.Humanoid,
                                rootPart = enemy.HumanoidRootPart,
                                position = enemy.HumanoidRootPart.Position,
                                distance = distance
                            })
                        end
                    end
                end
            end
        end
    end)
    
    table.sort(enemies, function(a, b) return a.distance < b.distance end)
    return enemies
end

local function performAttack()
    local root = findCharacterPart()
    if not root then return end
    
    pcall(function()
        local tool = character:FindFirstChildOfClass("Tool")
        if tool then
            tool:Activate()
        else
            -- Simulate punch/attack
            local mouse = player:GetMouse()
            mouse:Move(Vector3.new(0, 0, 0))
        end
    end)
end

local autoFarmLoop = nil

local function startAutoFarm()
    if autoFarmLoop then return end
    
    autoFarmLoop = task.spawn(function()
        notifyPlayer("✅ Auto Farm", "Started farming enemies...", 3)
        
        while Config.AutoFarmEnabled do
            local root = findCharacterPart()
            if not root or not root.Parent then
                task.wait(1)
                continue
            end
            
            local enemies = findNearbyEnemies()
            
            if #enemies > 0 then
                local target = enemies[1]
                
                -- Position behind/above enemy
                local attackPos = target.position + Vector3.new(0, 5, -10)
                teleportWithBypass(attackPos)
                
                task.wait(0.3)
                
                -- Attack
                if target.humanoid and target.humanoid.Health > 0 then
                    performAttack()
                    Config.EnemiesKilled = Config.EnemiesKilled + 1
                end
            end
            
            task.wait(Config.AttackDelay)
        end
        
        autoFarmLoop = nil
        notifyPlayer("⏹️ Auto Farm", "Stopped farming enemies", 3)
    end)
end

local function stopAutoFarm()
    Config.AutoFarmEnabled = false
    if autoFarmLoop then
        task.cancel(autoFarmLoop)
        autoFarmLoop = nil
    end
end

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    SERVER HOP SYSTEM                               ║
-- ╚════════════════════════════════════════════════════════════════════╝

local function serverHop()
    local root = findCharacterPart()
    if not root then return end
    
    notifyPlayer("🔄 Server Hop", "Fetching available servers...", 3)
    
    task.spawn(function()
        local success = pcall(function()
            local gameId = game.GameId
            local url = "https://games.roblox.com/v1/games/" .. gameId .. "/servers/Public?sortOrder=Asc&limit=100"
            
            local response = HttpService:JSONDecode(HttpService:GetAsync(url))
            
            if response and response.data and #response.data > 0 then
                local randomServer = response.data[math.random(1, #response.data)]
                if randomServer and randomServer.id then
                    notifyPlayer("🔄 Server Hop", "Hopping to new server: " .. randomServer.id, 2)
                    task.wait(1)
                    TeleportService:TeleportToPlaceInstance(gameId, randomServer.id, player)
                end
            end
        end)
        
        if not success then
            notifyPlayer("❌ Server Hop", "Failed to find available servers", 3)
        end
    end)
end

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    UI TABS CREATION                                ║
-- ╚════════════════════════════════════════════════════════════════════╝

-- TAB 1: AUTOMATION (FARMING CORE)
local AutomationTab = Window:CreateTab("🚀 Automation", 4483362458)

local AutoChestSection = AutomationTab:CreateSection("Auto Chest Farm")

local autoChestToggle = AutomationTab:CreateToggle({
    Name = "Enable Auto Chest Farm",
    CurrentValue = false,
    Flag = "AutoChestToggle",
    Callback = function(Value)
        Config.AutoChestEnabled = Value
        if Value then
            startAutoChestFarm()
        else
            stopAutoChestFarm()
        end
    end,
})

local chestRangeSlider = AutomationTab:CreateSlider({
    Name = "Chest Detection Range",
    Min = 50,
    Max = 500,
    Default = 300,
    Round = 10,
    Flag = "ChestRangeSlider",
    Callback = function(Value)
        Config.ChestDetectionRange = Value
    end,
})

local TPBypassToggle = AutomationTab:CreateToggle({
    Name = "Enable TP Bypass (Tween)",
    CurrentValue = true,
    Flag = "TPBypassToggle",
    Callback = function(Value)
        Config.TPBypassEnabled = Value
    end,
})

local NoClipToggle = AutomationTab:CreateToggle({
    Name = "Enable NoClip During TP",
    CurrentValue = false,
    Flag = "NoClipToggle",
    Callback = function(Value)
        Config.NoClipEnabled = Value
    end,
})

local ServerHopToggle = AutomationTab:CreateToggle({
    Name = "Auto Server Hop (Empty Map)",
    CurrentValue = false,
    Flag = "ServerHopToggle",
    Callback = function(Value)
        Config.AutoServerHopOnEmpty = Value
    end,
})

local ChestStatsLabel = AutomationTab:CreateLabel("Chests Collected: 0")

-- Update stats periodically
task.spawn(function()
    while true do
        task.wait(1)
        ChestStatsLabel:Set("Chests Collected: " .. Config.ChestsCollected)
    end
end)

-- TAB 2: COMBAT AUTOMATION
local CombatTab = Window:CreateTab("⚔️ Combat", 4483362458)

local AutoFarmSection = CombatTab:CreateSection("Auto Farm Nearest Enemy")

local autoFarmToggle = CombatTab:CreateToggle({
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

local enemyRangeSlider = CombatTab:CreateSlider({
    Name = "Enemy Detection Range",
    Min = 25,
    Max = 500,
    Default = 200,
    Round = 10,
    Flag = "EnemyRangeSlider",
    Callback = function(Value)
        Config.EnemyDetectionRange = Value
    end,
})

local attackDelaySlider = CombatTab:CreateSlider({
    Name = "Attack Delay (seconds)",
    Min = 0.05,
    Max = 1,
    Default = 0.1,
    Round = 0.05,
    Flag = "AttackDelaySlider",
    Callback = function(Value)
        Config.AttackDelay = Value
    end,
})

local EnemyKillsLabel = CombatTab:CreateLabel("Enemies Killed: 0")

-- Update combat stats
task.spawn(function()
    while true do
        task.wait(1)
        EnemyKillsLabel:Set("Enemies Killed: " .. Config.EnemiesKilled)
    end
end)

-- TAB 3: CONFIGURATION & SETTINGS
local SettingsTab = Window:CreateTab("⚙️ Settings", 4483362458)

local MovementSection = SettingsTab:CreateSection("Movement Settings")

local speedSlider = SettingsTab:CreateSlider({
    Name = "Movement Speed",
    Min = 50,
    Max = 300,
    Default = 150,
    Round = 5,
    Flag = "SpeedSlider",
    Callback = function(Value)
        Config.MovementSpeed = Value
    end,
})

local delaySlider = SettingsTab:CreateSlider({
    Name = "Collection Delay (seconds)",
    Min = 0.1,
    Max = 1.5,
    Default = 0.5,
    Round = 0.1,
    Flag = "DelaySlider",
    Callback = function(Value)
        Config.CollectionDelay = Value
    end,
})

local ServerSection = SettingsTab:CreateSection("Server Management")

local manualHopButton = SettingsTab:CreateButton({
    Name = "Manual Server Hop",
    Callback = function()
        serverHop()
    end,
})

local StatsSection = SettingsTab:CreateSection("Session Statistics")

local sessionStatsLabel = SettingsTab:CreateLabel("Session Active: 0s")

local function formatUptime()
    local startTime = tick()
    while true do
        task.wait(1)
        local uptime = math.floor(tick() - startTime)
        local hours = math.floor(uptime / 3600)
        local minutes = math.floor((uptime % 3600) / 60)
        local seconds = uptime % 60
        
        local timeStr = string.format("%02dh %02dm %02ds", hours, minutes, seconds)
        sessionStatsLabel:Set("Session Active: " .. timeStr)
    end
end

task.spawn(formatUptime)

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    CHARACTER RESPAWN HANDLING                      ║
-- ╚════════════════════════════════════════════════════════════════════╝

player.CharacterAdded:Connect(function(newCharacter)
    character = newCharacter
    humanoidRootPart = character:WaitForChild("HumanoidRootPart")
    humanoid = character:WaitForChild("Humanoid")
    
    notifyPlayer("✅ Respawned", "Character loaded. Resuming tasks...", 2)
end)

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    KEYBOARD SHORTCUTS                              ║
-- ╚════════════════════════════════════════════════════════════════════╝

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.KeyCode == Enum.KeyCode.F then
        Config.AutoChestEnabled = not Config.AutoChestEnabled
        autoChestToggle:Set(Config.AutoChestEnabled)
    elseif input.KeyCode == Enum.KeyCode.G then
        Config.AutoFarmEnabled = not Config.AutoFarmEnabled
        autoFarmToggle:Set(Config.AutoFarmEnabled)
    elseif input.KeyCode == Enum.KeyCode.H then
        serverHop()
    end
end)

-- ╔════════════════════════════════════════════════════════════════════╗
-- ║                    SCRIPT INITIALIZATION COMPLETE                  ║
-- ╚════════════════════════════════════════════════════════════════════╝

notifyPlayer("✅ Hub Loaded", "Blox Fruits Utility Hub v2.0 Ready!", 5)
print("✅ Blox Fruits Utility Hub v2.0 Loaded Successfully!")
print("📖 Keyboard Shortcuts:")
print("   • F Key - Toggle Auto Chest Farm")
print("   • G Key - Toggle Auto Combat Farm")
print("   • H Key - Manual Server Hop")
