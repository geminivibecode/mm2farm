-- Espera o jogo carregar completamente (essencial para o AutoExecute)
if not game:IsLoaded() then
    game.Loaded:Wait()
end

local players = game:GetService("Players")
local runService = game:GetService("RunService")
local virtualUser = game:GetService("VirtualUser")
local starterGui = game:GetService("StarterGui")
local lighting = game:GetService("Lighting")

-- Garante que o LocalPlayer já foi criado antes de continuar
while not players.LocalPlayer do
    task.wait()
end
local localPlayer = players.LocalPlayer

-- Configurações
local cooldown = 2.50 -- Tempo de espera em baixo do mapa (2.50 segundos)
local profundidadeEspera = 10 -- Fica 10 studs mesmo por baixo da moeda
getgenv().MM2UnderMapFarm = true -- Muda para false para desligar
getgenv().AntiAFK = true -- Muda para false se quiseres desligar o Anti-AFK
getgenv().FPSBoost = true -- Muda para false se quiseres manter os gráficos normais

local targetCFrame = nil

-- Função para mostrar notificação no canto inferior direito
local function sendNotification(title, text)
    pcall(function()
        starterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = 5
        })
    end)
end

-- Sistema de FPS Boost (Otimiza gráficos sem estragar a jogabilidade)
if getgenv().FPSBoost then
    pcall(function()
        lighting.GlobalShadows = false
        lighting.FogEnd = 9e9
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01

        for _, v in pairs(lighting:GetChildren()) do
            if v:IsA("PostEffect") or v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("BloomEffect") or v:IsA("DepthOfFieldEffect") then
                v.Enabled = false
            end
        end

        for _, obj in pairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                obj.Material = Enum.Material.SmoothPlastic
                obj.Reflectance = 0
                obj.CastShadow = false
            elseif obj:IsA("Decal") or obj:IsA("Texture") then
                obj:Destroy()
            elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
                obj.Enabled = false
            end
        end
    end)
    sendNotification("FPS Boost", "FPS Boost Ligado!")
end

-- Ativa e notifica o estado do Anti-AFK
if getgenv().AntiAFK then
    sendNotification("Sistema Anti-AFK", "Anti-AFK Ligado!")
    
    localPlayer.Idled:Connect(function()
        if getgenv().AntiAFK then
            virtualUser:CaptureController()
            virtualUser:ClickButton2(Vector2.new())
        end
    end)
else
    sendNotification("Sistema Anti-AFK", "Anti-AFK Desligado!")
end

-- 1. Remove todas as animações do personagem (sempre que nascer ou mudar de round)
local function removeAnimations(character)
    if not character then return end

    local animateScript = character:WaitForChild("Animate", 5)
    if animateScript then
        animateScript:Destroy()
    end

    local humanoid = character:WaitForChild("Humanoid", 5)
    if humanoid then
        local animator = humanoid:WaitForChild("Animator", 5)
        if animator then
            for _, track in pairs(animator:GetPlayingAnimationTracks()) do
                track:Stop(0)
            end
            animator.AnimationPlayed:Connect(function(track)
                track:Stop(0)
            end)
        end
    end
end

if localPlayer.Character then
    removeAnimations(localPlayer.Character)
end
localPlayer.CharacterAdded:Connect(removeAnimations)

-- 2. Procura as moedas do mapa atual
local function getCoinContainer()
    for _, obj in pairs(workspace:GetChildren()) do
        if obj:IsA("Model") and obj:FindFirstChild("CoinContainer") then
            return obj.CoinContainer
        end
    end
    return nil
end

-- 3. Verifica se estás dentro do round (ignora Lobby, Spectate e Bolsa Cheia)
local function isStrictlyInRound()
    local character = localPlayer.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    if not rootPart or not humanoid or humanoid.Health <= 0 then
        return false
    end

    if not getCoinContainer() then
        return false
    end

    local lobby = workspace:FindFirstChild("Lobby")
    if lobby and (rootPart.Position - lobby:GetPivot().Position).Magnitude < 180 then
        return false
    end

    local playerGui = localPlayer:FindFirstChild("PlayerGui")
    local mainGui = playerGui and playerGui:FindFirstChild("MainGUI")
    if mainGui then
        for _, guiObj in pairs(mainGui:GetDescendants()) do
            if guiObj:IsA("TextLabel") and guiObj.Visible and string.find(string.upper(guiObj.Text), "WAITING FOR YOUR TURN") then
                return false
            end
        end

        local coinBag = mainGui:FindFirstChild("CoinBag", true)
        if coinBag then
            if not coinBag.Visible then return false end
            local fullLabel = coinBag:FindFirstChild("Full", true)
            if fullLabel and fullLabel.Visible then return false end
        end
    end

    return true
end

-- 4. Noclip + Trava física abaixo do mapa
runService.Stepped:Connect(function()
    local character = localPlayer.Character
    if not character then return end

    if getgenv().MM2UnderMapFarm and isStrictlyInRound() and targetCFrame then
        for _, part in pairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
            end
        end

        local rootPart = character:FindFirstChild("HumanoidRootPart")
        if rootPart then
            rootPart.AssemblyLinearVelocity = Vector3.zero
            rootPart.AssemblyAngularVelocity = Vector3.zero
            rootPart.CFrame = targetCFrame
        end
    end
end)

-- 5. Loop: TP para baixo da coin -> Sobe rápido e apanha -> Volta para baixo -> Espera 2.50s
task.spawn(function()
    while getgenv().MM2UnderMapFarm do
        if isStrictlyInRound() then
            local coinContainer = getCoinContainer()
            local character = localPlayer.Character
            local rootPart = character and character:FindFirstChild("HumanoidRootPart")

            if coinContainer and rootPart then
                for _, coin in pairs(coinContainer:GetChildren()) do
                    if not getgenv().MM2UnderMapFarm or not isStrictlyInRound() then
                        break
                    end

                    if coin:IsA("BasePart") and coin:FindFirstChild("TouchInterest") then
                        local posEmBaixo = coin.Position - Vector3.new(0, profundidadeEspera, 0)
                        local posNaMoeda = coin.Position

                        targetCFrame = CFrame.new(posEmBaixo)
                        task.wait(0.08)

                        for i = 1, 3 do
                            if not coin or not coin.Parent then break end
                            local alpha = i / 3
                            targetCFrame = CFrame.new(posEmBaixo:Lerp(posNaMoeda, alpha))
                            task.wait(0.04)
                        end

                        targetCFrame = CFrame.new(posEmBaixo)
                        task.wait(cooldown)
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
