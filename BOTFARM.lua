if not game:IsLoaded() then game.Loaded:Wait() end
local players = game:GetService("Players")
local runService = game:GetService("RunService")
local virtualUser = game:GetService("VirtualUser")
local starterGui = game:GetService("StarterGui")
local lighting = game:GetService("Lighting")
local teleportService = game:GetService("TeleportService")
local guiService = game:GetService("GuiService")

while not players.LocalPlayer do task.wait() end
local localPlayer = players.LocalPlayer

-- Configurações
local cooldown = 2.50
local profundidadeEspera = 10
getgenv().MM2UnderMapFarm = true
getgenv().AntiAFK = true
getgenv().AutoRejoin = true
getgenv().ResetOnFull = true
getgenv().FPSBoost = true
getgenv().FPSLocker = true
getgenv().TargetFPS = 60

local targetCFrame = nil

local function sendNotification(title, text)
    pcall(function()
        starterGui:SetCore("SendNotification", {Title = title, Text = text, Duration = 5})
    end)
end

-- Auto-Rejoin
if getgenv().AutoRejoin then
    guiService.ErrorMessageChanged:Connect(function()
        if getgenv().AutoRejoin then
            task.wait(2)
            teleportService:Teleport(game.PlaceId, localPlayer)
        end
    end)
    sendNotification("Auto-Rejoin", "Auto-Rejoin Ligado!")
end

-- FPS Locker
if getgenv().FPSLocker then
    if setfpscap then
        setfpscap(getgenv().TargetFPS)
        sendNotification("FPS Locker", "FPS travado em " .. tostring(getgenv().TargetFPS) .. " FPS!")
    end
end

-- FPS Boost Ultra
local function optimizeObject(obj)
    if obj:IsA("BasePart") then
        obj.Material = Enum.Material.SmoothPlastic
        obj.Reflectance = 0
        obj.CastShadow = false
        if obj:IsA("MeshPart") then obj.TextureID = "" end
    elseif obj:IsA("Decal") or obj:IsA("Texture") or obj:IsA("SurfaceAppearance") then
        obj:Destroy()
    elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Beam") then
        obj.Enabled = false
    elseif obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
        obj.Enabled = false
    end
end

if getgenv().FPSBoost then
    pcall(function()
        lighting.GlobalShadows = false
        lighting.FogEnd = 9e9
        lighting.Brightness = 1
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        local terrain = workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            terrain.WaterWaveSize, terrain.WaterWaveSpeed, terrain.WaterReflectance, terrain.WaterTransparency, terrain.Decoration = 0, 0, 0, 0, false
        end
        for _, v in pairs(lighting:GetChildren()) do
            if v:IsA("PostEffect") or v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("BloomEffect") or v:IsA("DepthOfFieldEffect") or v:IsA("Atmosphere") then
                v.Enabled = false
            end
        end
        for _, obj in pairs(workspace:GetDescendants()) do optimizeObject(obj) end
        workspace.DescendantAdded:Connect(function(newObj) if getgenv().FPSBoost then optimizeObject(newObj) end end)
    end)
    sendNotification("FPS Boost Ultra", "Otimização máxima ativada!")
end

-- Anti-AFK
if getgenv().AntiAFK then
    sendNotification("Sistema Anti-AFK", "Anti-AFK Ligado!")
    localPlayer.Idled:Connect(function()
        if getgenv().AntiAFK then
            virtualUser:CaptureController()
            virtualUser:ClickButton2(Vector2.new())
        end
    end)
end

-- Remover Animações
local function removeAnimations(character)
    if not character then return end
    targetCFrame = nil
    local animateScript = character:WaitForChild("Animate", 5)
    if animateScript then animateScript:Destroy() end
    local humanoid = character:WaitForChild("Humanoid", 5)
    if humanoid then
        humanoid.Died:Connect(function() targetCFrame = nil end)
        local animator = humanoid:WaitForChild("Animator", 5)
        if animator then
            for _, track in pairs(animator:GetPlayingAnimationTracks()) do track:Stop(0) end
            animator.AnimationPlayed:Connect(function(track) track:Stop(0) end)
        end
    end
end

if localPlayer.Character then removeAnimations(localPlayer.Character) end
localPlayer.CharacterAdded:Connect(removeAnimations)

-- Funções de Round e Bolsa
local function getCoinContainer()
    for _, obj in pairs(workspace:GetChildren()) do
        if obj:IsA("Model") and obj:FindFirstChild("CoinContainer") then return obj.CoinContainer end
    end
    return nil
end

local function isBagFull()
    local mainGui = localPlayer:FindFirstChild("PlayerGui") and localPlayer.PlayerGui:FindFirstChild("MainGUI")
    if mainGui then
        local coinBag = mainGui:FindFirstChild("CoinBag", true)
        if coinBag and coinBag.Visible then
            for _, obj in pairs(coinBag:GetDescendants()) do
                if obj:IsA("TextLabel") and obj.Visible then
                    local txt = string.upper(obj.Text)
                    if string.find(txt, "FULL") or txt == "40" or txt == "50" then
                        return true
                    end
                end
            end
        end
    end
    return false
end

-- Força o Reset com Notificação
local function forceReset(character, humanoid)
    targetCFrame = nil
    sendNotification("Auto Farm MM2", "Bolsa Cheia! A reiniciar...")
    task.wait(0.8)
    if humanoid then humanoid.Health = 0 end
    if character then
        character:BreakJoints()
        local head = character:FindFirstChild("Head")
        if head then head:Destroy() end
    end
end

local function isStrictlyInRound()
    local character = localPlayer.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not rootPart or not humanoid or humanoid.Health <= 0 or not getCoinContainer() then return false end

    local lobby = workspace:FindFirstChild("Lobby")
    if lobby and (rootPart.Position - lobby:GetPivot().Position).Magnitude < 180 then return false end

    local mainGui = localPlayer:FindFirstChild("PlayerGui") and localPlayer.PlayerGui:FindFirstChild("MainGUI")
    if mainGui then
        for _, guiObj in pairs(mainGui:GetDescendants()) do
            if guiObj:IsA("TextLabel") and guiObj.Visible and string.find(string.upper(guiObj.Text), "WAITING FOR YOUR TURN") then return false end
        end
        local coinBag = mainGui:FindFirstChild("CoinBag", true)
        if coinBag and not coinBag.Visible then return false end
    end
    return true
end

-- Trava Física
runService.Stepped:Connect(function()
    local character = localPlayer.Character
    if not character then return end
    if getgenv().MM2UnderMapFarm and isStrictlyInRound() and targetCFrame then
        for _, part in pairs(character:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
        local rootPart = character:FindFirstChild("HumanoidRootPart")
        if rootPart then
            rootPart.AssemblyLinearVelocity = Vector3.zero
            rootPart.AssemblyAngularVelocity = Vector3.zero
            rootPart.CFrame = targetCFrame
        end
    end
end)

-- Loop Principal
task.spawn(function()
    while getgenv().MM2UnderMapFarm do
        if isStrictlyInRound() then
            local character = localPlayer.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if isBagFull() then
                if getgenv().ResetOnFull then
                    forceReset(character, humanoid)
                end
                task.wait(1.5)
            else
                local coinContainer = getCoinContainer()
                local rootPart = character and character:FindFirstChild("HumanoidRootPart")
                if coinContainer and rootPart then
                    for _, coin in pairs(coinContainer:GetChildren()) do
                        if not getgenv().MM2UnderMapFarm or not isStrictlyInRound() or isBagFull() then break end
                        if coin:IsA("BasePart") and coin:FindFirstChild("TouchInterest") then
                            local posEmBaixo = coin.Position - Vector3.new(0, profundidadeEspera, 0)
                            local posNaMoeda = coin.Position
                            targetCFrame = CFrame.new(posEmBaixo)
                            task.wait(0.08)
                            for i = 1, 3 do
                                if not coin or not coin.Parent then break end
                                targetCFrame = CFrame.new(posEmBaixo:Lerp(posNaMoeda, i / 3))
                                task.wait(0.04)
                            end
                            targetCFrame = CFrame.new(posEmBaixo)
                            task.wait(cooldown)
                        end
                    end
                end
            end
        else
            targetCFrame = nil
        end
        task.wait(0.3)
    end
    targetCFrame = nil
end)
