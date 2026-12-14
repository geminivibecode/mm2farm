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
getgenv().FPSLocker = true -- Ativa/desativa o limite de FPS
getgenv().TargetFPS = 60 -- Define o FPS desejado (ex: 30, 60, 120, 240, 999)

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

-- Sistema de FPS Locker (Trava o FPS no valor escolhido)
if getgenv().FPSLocker then
    if setfpscap then
        setfpscap(getgenv().TargetFPS)
        sendNotification("FPS Locker", "FPS travado em " .. tostring(getgenv().TargetFPS) .. " FPS!")
    else
        sendNotification("FPS Locker", "Executor não suporta setfpscap!")
    end
end

-- Função que limpa e otimiza qualquer objeto/mapa novo
local function optimizeObject(obj)
    if obj:IsA("BasePart") then
        obj.Material = Enum.Material.SmoothPlastic
        obj.Reflectance = 0
        obj.CastShadow = false
        if obj:IsA("MeshPart") then
            obj.TextureID = "" -- Remove texturas 3D pesadas
        end
    elseif obj:IsA("Decal") or obj:IsA("Texture") or obj:IsA("SurfaceAppearance") then
        obj:Destroy()
    elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Beam") then
        obj.Enabled = false
    elseif obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
        obj.Enabled = false
    end
end

-- Sistema de FPS Boost Ultra (Otimiza o jogo inteiro e mapas futuros)
if getgenv().FPSBoost then
    pcall(function()
        lighting.GlobalShadows = false
        lighting.FogEnd = 9e9
        lighting.Brightness = 1
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01

        -- Desativa terreno complexo (água/relva 3D)
        local terrain = workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            terrain.WaterWaveSize = 0
            terrain.WaterWaveSpeed = 0
            terrain.WaterReflectance = 0
            terrain.WaterTransparency = 0
            terrain.Decoration = false
        end

        -- Desativa efeitos de iluminação e céu pesado
        for _, v in pairs(lighting:GetChildren()) do
            if v:IsA("PostEffect") or v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("BloomEffect") or v:IsA("DepthOfFieldEffect") or v:IsA("Atmosphere") then
                v.Enabled = false
            end
        end

        -- Otimiza tudo o que já existe no mapa
        for _, obj in pairs(workspace:GetDescendants()) do
            optimizeObject(obj)
        end

        -- Otimiza automaticamente os novos mapas quando o round mudar
        workspace.DescendantAdded:Connect(function(newObj)
            if getgenv().FPSBoost then
                optimizeObject(newObj)
            end
        end)
    end)
    sendNotification("FPS Boost Ultra", "Otimização máxima ativada!")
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
