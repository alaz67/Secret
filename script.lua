--[[
    Secret TP - All-in-One Script
    Kombiniert: Flash TP, Semi-Invisible, Auto Steal
    GUI im Screenshot-Stil mit Scroll-Funktion
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StatsService = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ===== SETTINGS =====
local sliderValue = 0.915
local laggerPower = 50
local speedBoostMax = 27.5
local targetFovValue = 70
local decorationTransparencyAmount = 0.75
local STEAL_RADIUS = 60
local STEAL_DURATION = 1.4

local savePath = "SecretTP_Settings.json"
local toggleStates = {}
local activeTriggers = {}
local boostConn = nil
local fovConn = nil
local StealData = {}
local isStealing = false
local autoStealActive = false
local heartbeatConn = nil

-- ===== SEMI-INVISIBLE VARIABLES =====
local conexoes = {SemiInvisivel = {}}
local invisivel = false
local clone, raizAntiga, quadril, faixaAnimacao, conexao, conexaoPersonagem
local OFFSET_PROFUNDIDADE = 0.09
local invisStealActive = false

-- ===== COLORS =====
local WHITE = Color3.fromRGB(255, 255, 255)
local GRAY = Color3.fromRGB(200, 200, 200)
local DARK_GRAY = Color3.fromRGB(30, 30, 30)
local BLACK = Color3.fromRGB(0, 0, 0)

-- ===== KEYBINDS =====
local alignKey = Enum.KeyCode.V
local alignDownKey = Enum.KeyCode.B
local resetKeybind = Enum.KeyCode.Z
local rejoinKeybind = Enum.KeyCode.X
local kickKeybind = Enum.KeyCode.C
local bindingAlignKey = false
local bindingAlignDownKey = false
local bindingResetKey = false
local bindingRejoinKey = false
local bindingKickKey = false

local stealBarFill = nil
local isResetting = false

-- ===== DECORATION TRANSPARENCY =====
local decorationParts = {}
local decorationOriginal = {}
local decorationWatcher = nil
local decorationEnabled = false

-- ===== UI REFERENCE =====
local progressBarBg = nil
local progressFill = nil
local percentLabel = nil
local infoLabel = nil

-- ===== HELPER FUNCTIONS =====
local function getCharacter()
    return LocalPlayer.Character
end

local function getHumanoid()
    local char = getCharacter()
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function getHRP()
    local char = getCharacter()
    if char then
        return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso")
    end
    return nil
end

local function roundToHalf(val)
    return math.round(val * 2) / 2
end

-- ===== DECORATION FUNCTIONS =====
local function getDecorationParts()
    local parts = {}
    local plots = Workspace:FindFirstChild("Plots")
    if not plots then return parts end
    for _, plot in ipairs(plots:GetChildren()) do
        local decorations = plot:FindFirstChild("Decorations")
        if decorations then
            for _, part in ipairs(decorations:GetDescendants()) do
                if part:IsA("BasePart") then
                    table.insert(parts, part)
                end
            end
        end
    end
    return parts
end

local function enableDecorationTransparency()
    local parts = getDecorationParts()
    for _, part in ipairs(parts) do
        if not decorationOriginal[part] then
            decorationOriginal[part] = part.Transparency
        end
        part.Transparency = decorationTransparencyAmount
        table.insert(decorationParts, part)
    end
end

local function disableDecorationTransparency()
    for part, orig in pairs(decorationOriginal) do
        if part and part.Parent then
            part.Transparency = orig
        end
    end
    decorationOriginal = {}
    decorationParts = {}
end

local function startDecorationWatcher()
    if decorationWatcher then decorationWatcher:Disconnect() end
    decorationWatcher = Workspace.DescendantAdded:Connect(function(obj)
        if not decorationEnabled then return end
        if obj:IsA("BasePart") then
            local plots = Workspace:FindFirstChild("Plots")
            if plots and obj:IsDescendantOf(plots) then
                local decorations = obj:FindFirstAncestor("Decorations")
                if decorations then
                    if not decorationOriginal[obj] then
                        decorationOriginal[obj] = obj.Transparency
                    end
                    task.wait(0.05)
                    if obj and obj.Parent then
                        obj.Transparency = decorationTransparencyAmount
                    end
                end
            end
        end
    end)
end

local function stopDecorationWatcher()
    if decorationWatcher then
        decorationWatcher:Disconnect()
        decorationWatcher = nil
    end
end

local function setDecorationEnabled(state)
    decorationEnabled = state
    if state then
        enableDecorationTransparency()
        startDecorationWatcher()
    else
        stopDecorationWatcher()
        disableDecorationTransparency()
    end
end

-- ===== INSTANT RESET =====
local function instantReset()
    local char = getCharacter()
    if isResetting or not char then return end
    isResetting = true
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp then
        hrp.LocalTransparencyModifier = 1
        hrp.CFrame = CFrame.new(0, 9.99999978e21, 9.99999978e21)
    end
    char:BreakJoints()
    local hum = getHumanoid()
    if hum then hum.Health = 0 end
    task.wait(0.5)
    isResetting = false
end

local function rejoin()
    TeleportService:Teleport(game.PlaceId, LocalPlayer)
end

-- ===== SAVE/LOAD =====
local function loadSettings()
    pcall(function()
        if isfile and isfile(savePath) then
            local content = readfile(savePath)
            local decoded = HttpService:JSONDecode(content)
            if decoded.sliderValue then sliderValue = math.clamp(decoded.sliderValue, 0.01, 1.00) end
            if decoded.laggerPower then laggerPower = math.clamp(decoded.laggerPower, 0, 100) end
            if decoded.speedBoostMax then speedBoostMax = math.clamp(decoded.speedBoostMax, 16, 60) end
            if decoded.targetFovValue then targetFovValue = math.clamp(decoded.targetFovValue, 30, 120) end
            if decoded.decorationTransparencyAmount then decorationTransparencyAmount = math.clamp(decoded.decorationTransparencyAmount, 0, 1) end
            if decoded.decorationEnabled ~= nil then decorationEnabled = decoded.decorationEnabled end
            if decoded.autoPotion ~= nil then toggleStates["Auto Potion"] = decoded.autoPotion end
            if decoded.speedBoost ~= nil then toggleStates["Speed Boost"] = decoded.speedBoost end
            if decoded.laggerOnSteal ~= nil then toggleStates["Lagger on Steal"] = decoded.laggerOnSteal end
            if decoded.fovToggle ~= nil then toggleStates["FOV"] = decoded.fovToggle end
            if decoded.autoSteal ~= nil then toggleStates["Auto Steal"] = decoded.autoSteal end
            if decoded.invisSteal ~= nil then toggleStates["Invis Steal"] = decoded.invisSteal end
            if decoded.alignKey then alignKey = Enum.KeyCode[decoded.alignKey] or Enum.KeyCode.V end
            if decoded.alignDownKey then alignDownKey = Enum.KeyCode[decoded.alignDownKey] or Enum.KeyCode.B end
            if decoded.resetKeybind then resetKeybind = Enum.KeyCode[decoded.resetKeybind] or Enum.KeyCode.Z end
            if decoded.rejoinKeybind then rejoinKeybind = Enum.KeyCode[decoded.rejoinKeybind] or Enum.KeyCode.X end
            if decoded.kickKeybind then kickKeybind = Enum.KeyCode[decoded.kickKeybind] or Enum.KeyCode.C end
        end
    end)
    if decorationEnabled then setDecorationEnabled(true) end
end

local function saveSettings()
    pcall(function()
        if writefile then
            local data = {
                sliderValue = sliderValue,
                laggerPower = laggerPower,
                speedBoostMax = speedBoostMax,
                targetFovValue = targetFovValue,
                decorationTransparencyAmount = decorationTransparencyAmount,
                decorationEnabled = decorationEnabled,
                autoPotion = toggleStates["Auto Potion"] or false,
                speedBoost = toggleStates["Speed Boost"] or false,
                laggerOnSteal = toggleStates["Lagger on Steal"] or false,
                fovToggle = toggleStates["FOV"] or false,
                autoSteal = toggleStates["Auto Steal"] or false,
                invisSteal = toggleStates["Invis Steal"] or false,
                alignKey = alignKey.Name,
                alignDownKey = alignDownKey.Name,
                resetKeybind = resetKeybind.Name,
                rejoinKeybind = rejoinKeybind.Name,
                kickKeybind = kickKeybind.Name,
            }
            writefile(savePath, HttpService:JSONEncode(data))
        end
    end)
end

loadSettings()

-- ===== LAGGER =====
local function triggerLagger()
    if not toggleStates["Lagger on Steal"] then return end
    task.spawn(function()
        local lagStrength = math.clamp(laggerPower / 40, 0.3, 3.0)
        settings().Network.IncomingReplicationLag = lagStrength
        task.wait(2)
        settings().Network.IncomingReplicationLag = 0
    end)
end

-- ===== SPEED BOOST =====
local function enableSpeedBoost()
    if boostConn then boostConn:Disconnect() end
    boostConn = RunService.Heartbeat:Connect(function()
        local char = LocalPlayer.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then return end
        local moveDir = hum.MoveDirection
        if moveDir.Magnitude > 0 then
            local flatDir = Vector3.new(moveDir.X, 0, moveDir.Z).Unit
            hrp.Velocity = Vector3.new(flatDir.X * speedBoostMax, hrp.Velocity.Y, flatDir.Z * speedBoostMax)
        end
    end)
end

local function disableSpeedBoost()
    if boostConn then
        boostConn:Disconnect()
        boostConn = nil
    end
end

-- ===== FOV =====
local function enableFovChanger()
    if fovConn then fovConn:Disconnect() end
    fovConn = RunService.RenderStepped:Connect(function()
        if toggleStates["FOV"] then
            Camera.FieldOfView = targetFovValue
        end
    end)
end

local function disableFovChanger()
    if fovConn then
        fovConn:Disconnect()
        fovConn = nil
    end
    Camera.FieldOfView = 70
end

if toggleStates["Speed Boost"] then enableSpeedBoost() end
if toggleStates["FOV"] then enableFovChanger() end

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.3)
    if toggleStates["Speed Boost"] then enableSpeedBoost() end
    if toggleStates["FOV"] then enableFovChanger() end
end)

-- ===== SEMI-INVISIBLE FUNCTIONS =====
local function removerPastas()
    local nomeJogador = LocalPlayer.Name
    local pastaJogador = workspace:FindFirstChild(nomeJogador)
    if not pastaJogador then return end
    local rigDuplo = pastaJogador:FindFirstChild("DoubleRig")
    if rigDuplo then rigDuplo:Destroy() end
    local restricoes = pastaJogador:FindFirstChild("Constraints")
    if restricoes then restricoes:Destroy() end
    local conexaoFilhoAdicionado = pastaJogador.ChildAdded:Connect(function(filho)
        if filho.Name == "DoubleRig" or filho.Name == "Constraints" then
            filho:Destroy()
        end
    end)
    table.insert(conexoes.SemiInvisivel, conexaoFilhoAdicionado)
end

local function fazerClone()
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") and LocalPlayer.Character.Humanoid.Health > 0 then
        quadril = LocalPlayer.Character.Humanoid.HipHeight
        raizAntiga = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not raizAntiga or not raizAntiga.Parent then return false end
        local paiTemporario = Instance.new("Model")
        paiTemporario.Parent = game
        LocalPlayer.Character.Parent = paiTemporario
        clone = raizAntiga:Clone()
        clone.Parent = LocalPlayer.Character
        raizAntiga.Parent = game.Workspace.CurrentCamera
        clone.CFrame = raizAntiga.CFrame
        LocalPlayer.Character.PrimaryPart = clone
        LocalPlayer.Character.Parent = game.Workspace
        for _, v in pairs(LocalPlayer.Character:GetDescendants()) do
            if v:IsA("Weld") or v:IsA("Motor6D") then
                if v.Part0 == raizAntiga then v.Part0 = clone end
                if v.Part1 == raizAntiga then v.Part1 = clone end
            end
        end
        paiTemporario:Destroy()
        return true
    end
    return false
end

local function reverterClone()
    if not raizAntiga or not raizAntiga:IsDescendantOf(game.Workspace) or not LocalPlayer.Character or LocalPlayer.Character.Humanoid.Health <= 0 then
        return false
    end
    local paiTemporario = Instance.new("Model")
    paiTemporario.Parent = game
    LocalPlayer.Character.Parent = paiTemporario
    raizAntiga.Parent = LocalPlayer.Character
    LocalPlayer.Character.PrimaryPart = raizAntiga
    LocalPlayer.Character.Parent = game.Workspace
    raizAntiga.CanCollide = true
    for _, v in pairs(LocalPlayer.Character:GetDescendants()) do
        if v:IsA("Weld") or v:IsA("Motor6D") then
            if v.Part0 == clone then v.Part0 = raizAntiga end
            if v.Part1 == clone then v.Part1 = raizAntiga end
        end
    end
    if clone then
        local posicaoAntiga = clone.CFrame
        clone:Destroy()
        clone = nil
        raizAntiga.CFrame = posicaoAntiga
    end
    raizAntiga = nil
    if LocalPlayer.Character and LocalPlayer.Character.Humanoid then
        LocalPlayer.Character.Humanoid.HipHeight = quadril
    end
    return true
end

local function truqueAnimacao()
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") and LocalPlayer.Character.Humanoid.Health > 0 then
        local anim = Instance.new("Animation")
        anim.AnimationId = "http://www.roblox.com/asset/?id=18537363391"
        local humanoide = LocalPlayer.Character.Humanoid
        local animador = humanoide:FindFirstChild("Animator") or Instance.new("Animator", humanoide)
        faixaAnimacao = animador:LoadAnimation(anim)
        faixaAnimacao.Priority = Enum.AnimationPriority.Action4
        faixaAnimacao:Play(0, 1, 0)
        anim:Destroy()
        local conexaoAnimacaoParada = faixaAnimacao.Stopped:Connect(function()
            if invisivel then truqueAnimacao() end
        end)
        table.insert(conexoes.SemiInvisivel, conexaoAnimacaoParada)
        task.delay(0, function()
            faixaAnimacao.TimePosition = 0.7
            task.delay(1, function()
                faixaAnimacao:AdjustSpeed(math.huge)
            end)
        end)
    end
end

local function ativarInvisibilidade()
    if not LocalPlayer.Character or LocalPlayer.Character.Humanoid.Health <= 0 then
        return false
    end
    removerPastas()
    local sucesso = fazerClone()
    if sucesso then
        task.wait(0.1)
        truqueAnimacao()
        conexao = RunService.PreSimulation:Connect(function(dt)
            if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") and LocalPlayer.Character.Humanoid.Health > 0 and raizAntiga then
                local raiz = LocalPlayer.Character.PrimaryPart or LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if raiz then
                    local cf = raiz.CFrame - Vector3.new(0, LocalPlayer.Character.Humanoid.HipHeight + (raiz.Size.Y / 2) - 1 + OFFSET_PROFUNDIDADE, 0)
                    raizAntiga.CFrame = cf * CFrame.Angles(math.rad(180), 0, 0)
                    raizAntiga.Velocity = raiz.Velocity
                    raizAntiga.CanCollide = false
                end
            end
        end)
        table.insert(conexoes.SemiInvisivel, conexao)
        conexaoPersonagem = LocalPlayer.CharacterAdded:Connect(function(novoChar)
            if invisivel then
                if faixaAnimacao then
                    faixaAnimacao:Stop()
                    faixaAnimacao:Destroy()
                    faixaAnimacao = nil
                end
                if conexao then conexao:Disconnect() end
                reverterClone()
                removerPastas()
                invisivel = false
                for _, conn in ipairs(conexoes.SemiInvisivel) do
                    if conn then conn:Disconnect() end
                end
                conexoes.SemiInvisivel = {}
            end
        end)
        table.insert(conexoes.SemiInvisivel, conexaoPersonagem)
        return true
    end
    return false
end

local function desativarInvisibilidade()
    if faixaAnimacao then
        faixaAnimacao:Stop()
        faixaAnimacao:Destroy()
        faixaAnimacao = nil
    end
    if conexao then conexao:Disconnect() end
    if conexaoPersonagem then conexaoPersonagem:Disconnect() end
    local sucesso = reverterClone()
    removerPastas()
    return sucesso
end

local function toggleInvisibility()
    if not invisivel then
        removerPastas()
        if ativarInvisibilidade() then
            invisivel = true
        end
        return invisivel
    else
        desativarInvisibilidade()
        invisivel = false
        for _, conn in ipairs(conexoes.SemiInvisivel) do
            if conn then conn:Disconnect() end
        end
        conexoes.SemiInvisivel = {}
        return false
    end
end

-- ===== AUTO STEAL FUNCTIONS =====
local function isMyPlotByName(pn)
    local plots = workspace:FindFirstChild("Plots")
    if not plots then return false end
    local plot = plots:FindFirstChild(pn)
    if not plot then return false end
    local sign = plot:FindFirstChild("PlotSign")
    if sign then
        local yb = sign:FindFirstChild("YourBase")
        if yb and yb:IsA("BillboardGui") then return yb.Enabled == true end
    end
    return false
end

local function findNearestPrompt()
    local hrp = getHRP()
    if not hrp then return nil end
    local plots = workspace:FindFirstChild("Plots")
    if not plots then return nil end
    local nearest, dist = nil, math.huge
    for _, plot in ipairs(plots:GetChildren()) do
        if isMyPlotByName(plot.Name) then continue end
        local pods = plot:FindFirstChild("AnimalPodiums")
        if not pods then continue end
        for _, pod in ipairs(pods:GetChildren()) do
            local base = pod:FindFirstChild("Base")
            if not base then continue end
            local spawn = base:FindFirstChild("Spawn")
            if not spawn then continue end
            local d = (spawn.Position - hrp.Position).Magnitude
            if d <= STEAL_RADIUS and d < dist then
                local att = spawn:FindFirstChild("PromptAttachment")
                if att then
                    for _, p in ipairs(att:GetChildren()) do
                        if p:IsA("ProximityPrompt") and p.ActionText and p.ActionText:find("Steal") then
                            nearest, dist = p, d
                        end
                    end
                end
            end
        end
    end
    return nearest
end

local function updateProgressBar(p)
    if progressFill then
        progressFill.Size = UDim2.new(p, 0, 1, 0)
    end
    if percentLabel then
        percentLabel.Text = math.floor(p * 100) .. "%"
    end
end

local function executeSteal(prompt)
    if isStealing then return end
    if not StealData[prompt] then
        StealData[prompt] = {hold = {}, trigger = {}, ready = true}
        if getconnections then
            for _, c in ipairs(getconnections(prompt.PromptButtonHoldBegan)) do
                if c.Function then table.insert(StealData[prompt].hold, c.Function) end
            end
            for _, c in ipairs(getconnections(prompt.Triggered)) do
                if c.Function then table.insert(StealData[prompt].trigger, c.Function) end
            end
        end
    end
    local data = StealData[prompt]
    if not data.ready then return end
    data.ready = false
    isStealing = true
    
    if toggleStates["Invis Steal"] and not invisivel then
        task.spawn(function()
            toggleInvisibility()
        end)
    end
    
    local startTime = tick()
    task.spawn(function()
        for _, f in ipairs(data.hold) do pcall(f) end
        while tick() - startTime < STEAL_DURATION do
            local elapsed = tick() - startTime
            local p = math.clamp(elapsed / STEAL_DURATION, 0, 1)
            updateProgressBar(p)
            task.wait()
        end
        updateProgressBar(1)
        for _, f in ipairs(data.trigger) do pcall(f) end
        task.wait(0.05)
        updateProgressBar(0)
        data.ready = true
        isStealing = false
        
        if toggleStates["Invis Steal"] and invisivel then
            task.spawn(function()
                toggleInvisibility()
            end)
        end
    end)
end

local function startAutoSteal()
    if autoStealActive then return end
    autoStealActive = true
    if heartbeatConn then return end
    heartbeatConn = RunService.Heartbeat:Connect(function()
        if isStealing then return end
        local success, prompt = pcall(findNearestPrompt)
        if success and prompt then pcall(executeSteal, prompt) end
    end)
end

local function stopAutoSteal()
    autoStealActive = false
    if heartbeatConn then 
        heartbeatConn:Disconnect() 
        heartbeatConn = nil 
    end
    isStealing = false
    updateProgressBar(0)
end

-- ===== FLASH TP FUNCTIONS =====
local function EquipCarpet()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local carpet = backpack and backpack:FindFirstChild("Flying Carpet") or (char and char:FindFirstChild("Flying Carpet"))
    if carpet and char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum:EquipTool(carpet)
            task.wait(0.02)
        end
    end
end

local function EquipFlash()
    local flashTool = LocalPlayer.Backpack:FindFirstChild("Flash Teleport") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Flash Teleport"))
    if flashTool then
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            hum:EquipTool(flashTool)
        end
    end
end

local function ExecuteAlign()
    if bindingAlignKey then return end
    EquipCarpet()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local plots = workspace:FindFirstChild("Plots")
    if root and plots then
        local target = nil
        local dist = math.huge
        for _, plot in ipairs(plots:GetChildren()) do
            if plot.Name == LocalPlayer.Name then continue end
            local podiums = plot:FindFirstChild("AnimalPodiums")
            if podiums then
                for _, pod in ipairs(podiums:GetChildren()) do
                    local base = pod:FindFirstChild("Base")
                    local spawn = base and base:FindFirstChild("Spawn")
                    if spawn then
                        local yDiff = math.abs(spawn.Position.Y - root.Position.Y)
                        if yDiff < 5 then
                            local d = (spawn.Position - root.Position).Magnitude
                            if d < dist then
                                dist = d
                                target = spawn
                            end
                        end
                    end
                end
            end
        end
        if target then
            root.CFrame = target.CFrame + Vector3.new(0, 3, 0)
            task.wait(0.05)
            local _, currentYaw, _ = Camera.CFrame:ToOrientation()
            Camera.CameraType = Enum.CameraType.Scriptable
            Camera.CFrame = CFrame.new(Camera.CFrame.Position) * CFrame.fromOrientation(0.75, currentYaw, 0)
            task.wait(0.05)
            Camera.CameraType = Enum.CameraType.Custom
            root.CFrame = root.CFrame * CFrame.Angles(0, math.pi, 0)
            task.wait(0.12)
            EquipFlash()
        end
    end
end

local function ExecuteAlignDown()
    if bindingAlignDownKey then return end
    EquipCarpet()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local plots = workspace:FindFirstChild("Plots")
    if root and plots then
        local target = nil
        local dist = math.huge
        for _, plot in ipairs(plots:GetChildren()) do
            if plot.Name == LocalPlayer.Name then continue end
            local podiums = plot:FindFirstChild("AnimalPodiums")
            if podiums then
                for _, pod in ipairs(podiums:GetChildren()) do
                    local base = pod:FindFirstChild("Base")
                    local spawn = base and base:FindFirstChild("Spawn")
                    if spawn then
                        local yDiff = math.abs(spawn.Position.Y - root.Position.Y)
                        if yDiff < 5 then
                            local d = (spawn.Position - root.Position).Magnitude
                            if d < dist then
                                dist = d
                                target = spawn
                            end
                        end
                    end
                end
            end
        end
        if target then
            root.CFrame = target.CFrame + Vector3.new(0, 3, 0)
            task.wait(0.05)
            local _, currentYaw, _ = Camera.CFrame:ToOrientation()
            Camera.CameraType = Enum.CameraType.Scriptable
            Camera.CFrame = CFrame.new(Camera.CFrame.Position) * CFrame.fromOrientation(-0.45, currentYaw, 0)
            task.wait(0.05)
            Camera.CameraType = Enum.CameraType.Custom
            root.CFrame = root.CFrame * CFrame.Angles(0, math.pi, 0)
            task.wait(0.12)
            EquipFlash()
        end
    end
end

-- ===== PROXIMITY PROMPT HANDLER =====
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
    if activeTriggers[prompt] then return end
    activeTriggers[prompt] = true
    local start = os.clock()
    local fired = false
    local conn
    if stealBarFill then stealBarFill.Size = UDim2.new(0, 0, 1, 0) end
    conn = RunService.PreRender:Connect(function()
        if not prompt or not prompt.Parent then
            conn:Disconnect()
            activeTriggers[prompt] = nil
            if stealBarFill then
                TweenService:Create(stealBarFill, TweenInfo.new(0.25), {Size = UDim2.new(0, 0, 1, 0)}):Play()
            end
            return
        end
        local progress = math.clamp((os.clock() - start) / prompt.HoldDuration, 0, 1)
        if stealBarFill then
            stealBarFill.Size = UDim2.new(progress, 0, 1, 0)
        end
        if not fired and progress >= sliderValue then
            fired = true
            conn:Disconnect()
            activeTriggers[prompt] = nil
            if stealBarFill then
                stealBarFill.Size = UDim2.new(1, 0, 1, 0)
                task.delay(0.15, function()
                    if stealBarFill then
                        TweenService:Create(stealBarFill, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                            Size = UDim2.new(0, 0, 1, 0)
                        }):Play()
                    end
                end)
            end
            local char = LocalPlayer.Character
            local tool = char and char:FindFirstChildOfClass("Tool")
            if tool then
                if toggleStates["Lagger on Steal"] then triggerLagger() end
                tool:Activate()
                if toggleStates["Auto Potion"] then
                    task.spawn(function()
                        task.wait(0.09)
                        local potion = LocalPlayer.Backpack:FindFirstChild("Giant Potion") or (char and char:FindFirstChild("Giant Potion"))
                        if potion then
                            local hum = char:FindFirstChildOfClass("Humanoid")
                            if hum then
                                hum:EquipTool(potion)
                                task.wait(0.05)
                                potion:Activate()
                            end
                        end
                    end)
                end
                if toggleStates["Speed Boost"] then enableSpeedBoost() end
            end
        end
    end)
    prompt.PromptButtonHoldEnded:Connect(function()
        if not fired then
            conn:Disconnect()
            activeTriggers[prompt] = nil
            if stealBarFill then
                TweenService:Create(stealBarFill, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                    Size = UDim2.new(0, 0, 1, 0)
                }):Play()
            end
        end
    end)
end)

-- ===== GUI CREATION =====
local function setupUI()
    local sg = LocalPlayer.PlayerGui:FindFirstChild("SecretTP")
    if sg then sg:Destroy() end
    
    sg = Instance.new("ScreenGui")
    sg.Name = "SecretTP"
    sg.ResetOnSpawn = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = LocalPlayer.PlayerGui

    -- ===== WATERMARK =====
    local WatermarkFrame = Instance.new("Frame")
    WatermarkFrame.Name = "TopWatermark"
    WatermarkFrame.Size = UDim2.new(0, 160, 0, 52)
    WatermarkFrame.Position = UDim2.new(0.5, -80, 0, 4)
    WatermarkFrame.BackgroundColor3 = BLACK
    WatermarkFrame.BackgroundTransparency = 0.25
    WatermarkFrame.BorderSizePixel = 0
    WatermarkFrame.Parent = sg
    Instance.new("UICorner", WatermarkFrame).CornerRadius = UDim.new(0, 8)

    local wmStroke = Instance.new("UIStroke")
    wmStroke.Thickness = 2
    wmStroke.Color = WHITE
    wmStroke.Transparency = 0.15
    wmStroke.Parent = WatermarkFrame

    local TitleLabel = Instance.new("TextLabel")
    TitleLabel.Size = UDim2.new(1, 0, 0, 12)
    TitleLabel.Position = UDim2.new(0, 0, 0, 2)
    TitleLabel.BackgroundTransparency = 1
    TitleLabel.Text = "Secret TP"
    TitleLabel.TextColor3 = WHITE
    TitleLabel.Font = Enum.Font.GothamBold
    TitleLabel.TextSize = 10
    TitleLabel.TextStrokeColor3 = BLACK
    TitleLabel.TextStrokeTransparency = 0.4
    TitleLabel.Parent = WatermarkFrame

    local StatsLabel = Instance.new("TextLabel")
    StatsLabel.Size = UDim2.new(1, 0, 0, 14)
    StatsLabel.Position = UDim2.new(0, 0, 0, 13)
    StatsLabel.BackgroundTransparency = 1
    StatsLabel.Font = Enum.Font.FredokaOne
    StatsLabel.TextSize = 13
    StatsLabel.TextColor3 = WHITE
    StatsLabel.TextStrokeColor3 = BLACK
    StatsLabel.TextStrokeTransparency = 0
    StatsLabel.Text = "0 | 0"
    StatsLabel.TextXAlignment = Enum.TextXAlignment.Center
    StatsLabel.Parent = WatermarkFrame

    -- Steal Bar in Watermark
    local WatermarkStealTrack = Instance.new("Frame")
    WatermarkStealTrack.Size = UDim2.new(0.85, 0, 0, 6)
    WatermarkStealTrack.Position = UDim2.new(0.075, 0, 0, 28)
    WatermarkStealTrack.BackgroundColor3 = Color3.fromRGB(20, 25, 45)
    WatermarkStealTrack.BorderSizePixel = 0
    WatermarkStealTrack.Parent = WatermarkFrame
    Instance.new("UICorner", WatermarkStealTrack).CornerRadius = UDim.new(1, 0)

    local wmStealStroke = Instance.new("UIStroke", WatermarkStealTrack)
    wmStealStroke.Color = WHITE
    wmStealStroke.Thickness = 1.0
    wmStealStroke.Transparency = 0.4

    local wmStealInner = Instance.new("Frame", WatermarkStealTrack)
    wmStealInner.Size = UDim2.new(1, -2, 1, -2)
    wmStealInner.Position = UDim2.new(0, 1, 0, 1)
    wmStealInner.BackgroundColor3 = Color3.fromRGB(15, 18, 35)
    wmStealInner.BorderSizePixel = 0
    Instance.new("UICorner", wmStealInner).CornerRadius = UDim.new(1, 0)

    stealBarFill = Instance.new("Frame", wmStealInner)
    stealBarFill.Size = UDim2.new(0, 0, 1, 0)
    stealBarFill.BackgroundColor3 = WHITE
    stealBarFill.BorderSizePixel = 0
    Instance.new("UICorner", stealBarFill).CornerRadius = UDim.new(1, 0)

    local DiscordWatermark = Instance.new("TextLabel")
    DiscordWatermark.Size = UDim2.new(1, 0, 0, 10)
    DiscordWatermark.Position = UDim2.new(0, 0, 0, 39)
    DiscordWatermark.BackgroundTransparency = 1
    DiscordWatermark.Text = "discord.gg/secrethub"
    DiscordWatermark.TextColor3 = WHITE
    DiscordWatermark.TextStrokeColor3 = BLACK
    DiscordWatermark.TextStrokeTransparency = 0
    DiscordWatermark.Font = Enum.Font.Gotham
    DiscordWatermark.TextSize = 8
    DiscordWatermark.Parent = WatermarkFrame

    -- ===== MAIN FRAME (SCROLLBAR) =====
    local MainFrame = Instance.new("Frame")
    MainFrame.Size = UDim2.new(0, 280, 0, 400)
    MainFrame.Position = UDim2.new(0.5, -140, 0.5, -200)
    MainFrame.BackgroundColor3 = BLACK
    MainFrame.BackgroundTransparency = 0.15
    MainFrame.BorderSizePixel = 0
    MainFrame.Active = true
    MainFrame.Draggable = true
    MainFrame.Parent = sg

    local g = Instance.new("UIGradient")
    g.Rotation = 45
    g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 30, 30)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 10, 10))
    })
    g.Parent = MainFrame
    Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 14)

    local mainStroke = Instance.new("UIStroke")
    mainStroke.Thickness = 4.5
    mainStroke.Color = WHITE
    mainStroke.Transparency = 0.08
    mainStroke.Parent = MainFrame

    -- Title Bar
    local TitleBar = Instance.new("Frame")
    TitleBar.Size = UDim2.new(1, -14, 0, 34)
    TitleBar.Position = UDim2.new(0, 7, 0, 7)
    TitleBar.BackgroundColor3 = Color3.fromRGB(20, 25, 40)
    TitleBar.BackgroundTransparency = 0.10
    TitleBar.Parent = MainFrame
    Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 9)

    local LogoDot = Instance.new("Frame")
    LogoDot.Size = UDim2.new(0, 18, 0, 18)
    LogoDot.Position = UDim2.new(0, 7, 0.5, -9)
    LogoDot.BackgroundColor3 = WHITE
    LogoDot.Parent = TitleBar
    Instance.new("UICorner", LogoDot).CornerRadius = UDim.new(1, 0)
    local logoStroke = Instance.new("UIStroke")
    logoStroke.Thickness = 1.5
    logoStroke.Color = GRAY
    logoStroke.Transparency = 0.3
    logoStroke.Parent = LogoDot

    local LogoN = Instance.new("TextLabel")
    LogoN.Size = UDim2.new(1, 0, 1, 0)
    LogoN.BackgroundTransparency = 1
    LogoN.Text = "S"
    LogoN.TextColor3 = BLACK
    LogoN.Font = Enum.Font.GothamBlack
    LogoN.TextSize = 11
    LogoN.Parent = LogoDot

    local TitleLbl = Instance.new("TextLabel")
    TitleLbl.Size = UDim2.new(1, -65, 1, 0)
    TitleLbl.Position = UDim2.new(0, 32, 0, 0)
    TitleLbl.BackgroundTransparency = 1
    TitleLbl.Text = "Secret TP"
    TitleLbl.TextColor3 = WHITE
    TitleLbl.Font = Enum.Font.GothamBold
    TitleLbl.TextSize = 12
    TitleLbl.Parent = TitleBar

    -- ===== SCROLLING FRAME =====
    local ScrollFrame = Instance.new("ScrollingFrame")
    ScrollFrame.Size = UDim2.new(1, -10, 1, -55)
    ScrollFrame.Position = UDim2.new(0, 5, 0, 48)
    ScrollFrame.BackgroundTransparency = 1
    ScrollFrame.BorderSizePixel = 0
    ScrollFrame.ScrollBarThickness = 4
    ScrollFrame.ScrollBarImageColor3 = WHITE
    ScrollFrame.CanvasSize = UDim2.new(0, 0, 0, 580)
    ScrollFrame.Parent = MainFrame

    -- ===== CONTENT INSIDE SCROLLFRAME =====
    local Content = Instance.new("Frame")
    Content.Size = UDim2.new(1, 0, 0, 580)
    Content.BackgroundTransparency = 1
    Content.Parent = ScrollFrame

    -- Auto Steal Toggle
    local autoStealLabel = Instance.new("TextLabel")
    autoStealLabel.Size = UDim2.new(0, 108, 0, 15)
    autoStealLabel.Position = UDim2.new(0.05, 0, 0, 10)
    autoStealLabel.BackgroundTransparency = 1
    autoStealLabel.Text = "Auto Steal"
    autoStealLabel.TextColor3 = GRAY
    autoStealLabel.Font = Enum.Font.GothamBold
    autoStealLabel.TextSize = 9
    autoStealLabel.Parent = Content

    local autoStealBtn = Instance.new("TextButton")
    autoStealBtn.Size = UDim2.new(0, 28, 0, 13)
    autoStealBtn.Position = UDim2.new(0.92, -30, 0, 11)
    autoStealBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
    autoStealBtn.Text = ""
    autoStealBtn.AutoButtonColor = false
    autoStealBtn.Parent = Content
    Instance.new("UICorner", autoStealBtn).CornerRadius = UDim.new(1, 0)

    local autoStealToggleStroke = Instance.new("UIStroke")
    autoStealToggleStroke.Thickness = 1.2
    autoStealToggleStroke.Color = WHITE
    autoStealToggleStroke.Transparency = 0.5
    autoStealToggleStroke.Parent = autoStealBtn

    local autoStealKnob = Instance.new("Frame")
    autoStealKnob.Size = UDim2.new(0, 9, 0, 9)
    autoStealKnob.Position = UDim2.new(0, 2, 0.5, -4.5)
    autoStealKnob.BackgroundColor3 = GRAY
    autoStealKnob.Parent = autoStealBtn
    Instance.new("UICorner", autoStealKnob).CornerRadius = UDim.new(1, 0)

    local autoStealKnobStroke = Instance.new("UIStroke")
    autoStealKnobStroke.Thickness = 1
    autoStealKnobStroke.Color = WHITE
    autoStealKnobStroke.Transparency = 0.5
    autoStealKnobStroke.Parent = autoStealKnob

    local autoStealState = toggleStates["Auto Steal"] or false
    toggleStates["Auto Steal"] = autoStealState
    if autoStealState then
        autoStealBtn.BackgroundColor3 = WHITE
        autoStealKnob.Position = UDim2.new(1, -11, 0.5, -4.5)
        autoStealKnob.BackgroundColor3 = BLACK
        autoStealToggleStroke.Transparency = 0
        autoStealKnobStroke.Transparency = 0.3
        startAutoSteal()
    end

    autoStealBtn.MouseButton1Click:Connect(function()
        autoStealState = not autoStealState
        toggleStates["Auto Steal"] = autoStealState
        local t = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        if autoStealState then
            TweenService:Create(autoStealBtn, t, {BackgroundColor3 = WHITE}):Play()
            TweenService:Create(autoStealKnob, t, {Position = UDim2.new(1, -11, 0.5, -4.5), BackgroundColor3 = BLACK}):Play()
            TweenService:Create(autoStealToggleStroke, t, {Transparency = 0}):Play()
            TweenService:Create(autoStealKnobStroke, t, {Transparency = 0.3}):Play()
            startAutoSteal()
        else
            TweenService:Create(autoStealBtn, t, {BackgroundColor3 = Color3.fromRGB(35, 40, 55)}):Play()
            TweenService:Create(autoStealKnob, t, {Position = UDim2.new(0, 2, 0.5, -4.5), BackgroundColor3 = GRAY}):Play()
            TweenService:Create(autoStealToggleStroke, t, {Transparency = 0.5}):Play()
            TweenService:Create(autoStealKnobStroke, t, {Transparency = 0.5}):Play()
            stopAutoSteal()
        end
        saveSettings()
    end)

    -- Invis Steal Toggle
    local invisStealLabel = Instance.new("TextLabel")
    invisStealLabel.Size = UDim2.new(0, 108, 0, 15)
    invisStealLabel.Position = UDim2.new(0.05, 0, 0, 32)
    invisStealLabel.BackgroundTransparency = 1
    invisStealLabel.Text = "Invis Steal"
    invisStealLabel.TextColor3 = GRAY
    invisStealLabel.Font = Enum.Font.GothamBold
    invisStealLabel.TextSize = 9
    invisStealLabel.Parent = Content

    local invisStealBtn = Instance.new("TextButton")
    invisStealBtn.Size = UDim2.new(0, 28, 0, 13)
    invisStealBtn.Position = UDim2.new(0.92, -30, 0, 33)
    invisStealBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
    invisStealBtn.Text = ""
    invisStealBtn.AutoButtonColor = false
    invisStealBtn.Parent = Content
    Instance.new("UICorner", invisStealBtn).CornerRadius = UDim.new(1, 0)

    local invisStealToggleStroke = Instance.new("UIStroke")
    invisStealToggleStroke.Thickness = 1.2
    invisStealToggleStroke.Color = WHITE
    invisStealToggleStroke.Transparency = 0.5
    invisStealToggleStroke.Parent = invisStealBtn

    local invisStealKnob = Instance.new("Frame")
    invisStealKnob.Size = UDim2.new(0, 9, 0, 9)
    invisStealKnob.Position = UDim2.new(0, 2, 0.5, -4.5)
    invisStealKnob.BackgroundColor3 = GRAY
    invisStealKnob.Parent = invisStealBtn
    Instance.new("UICorner", invisStealKnob).CornerRadius = UDim.new(1, 0)

    local invisStealKnobStroke = Instance.new("UIStroke")
    invisStealKnobStroke.Thickness = 1
    invisStealKnobStroke.Color = WHITE
    invisStealKnobStroke.Transparency = 0.5
    invisStealKnobStroke.Parent = invisStealKnob

    local invisStealState = toggleStates["Invis Steal"] or false
    toggleStates["Invis Steal"] = invisStealState
    if invisStealState then
        invisStealBtn.BackgroundColor3 = WHITE
        invisStealKnob.Position = UDim2.new(1, -11, 0.5, -4.5)
        invisStealKnob.BackgroundColor3 = BLACK
        invisStealToggleStroke.Transparency = 0
        invisStealKnobStroke.Transparency = 0.3
        if not invisivel then
            toggleInvisibility()
        end
    end

    invisStealBtn.MouseButton1Click:Connect(function()
        invisStealState = not invisStealState
        toggleStates["Invis Steal"] = invisStealState
        local t = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        if invisStealState then
            TweenService:Create(invisStealBtn, t, {BackgroundColor3 = WHITE}):Play()
            TweenService:Create(invisStealKnob, t, {Position = UDim2.new(1, -11, 0.5, -4.5), BackgroundColor3 = BLACK}):Play()
            TweenService:Create(invisStealToggleStroke, t, {Transparency = 0}):Play()
            TweenService:Create(invisStealKnobStroke, t, {Transparency = 0.3}):Play()
            if not invisivel then
                toggleInvisibility()
            end
        else
            TweenService:Create(invisStealBtn, t, {BackgroundColor3 = Color3.fromRGB(35, 40, 55)}):Play()
            TweenService:Create(invisStealKnob, t, {Position = UDim2.new(0, 2, 0.5, -4.5), BackgroundColor3 = GRAY}):Play()
            TweenService:Create(invisStealToggleStroke, t, {Transparency = 0.5}):Play()
            TweenService:Create(invisStealKnobStroke, t, {Transparency = 0.5}):Play()
            if invisivel then
                toggleInvisibility()
            end
        end
        saveSettings()
    end)

    -- Speed Boost Toggle
    local speedBoostLabel = Instance.new("TextLabel")
    speedBoostLabel.Size = UDim2.new(0, 108, 0, 15)
    speedBoostLabel.Position = UDim2.new(0.05, 0, 0, 54)
    speedBoostLabel.BackgroundTransparency = 1
    speedBoostLabel.Text = "Speed Boost"
    speedBoostLabel.TextColor3 = GRAY
    speedBoostLabel.Font = Enum.Font.GothamBold
    speedBoostLabel.TextSize = 9
    speedBoostLabel.Parent = Content

    local speedBoostBtn = Instance.new("TextButton")
    speedBoostBtn.Size = UDim2.new(0, 28, 0, 13)
    speedBoostBtn.Position = UDim2.new(0.92, -30, 0, 55)
    speedBoostBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
    speedBoostBtn.Text = ""
    speedBoostBtn.AutoButtonColor = false
    speedBoostBtn.Parent = Content
    Instance.new("UICorner", speedBoostBtn).CornerRadius = UDim.new(1, 0)

    local speedBoostToggleStroke = Instance.new("UIStroke")
    speedBoostToggleStroke.Thickness = 1.2
    speedBoostToggleStroke.Color = WHITE
    speedBoostToggleStroke.Transparency = 0.5
    speedBoostToggleStroke.Parent = speedBoostBtn

    local speedBoostKnob = Instance.new("Frame")
    speedBoostKnob.Size = UDim2.new(0, 9, 0, 9)
    speedBoostKnob.Position = UDim2.new(0, 2, 0.5, -4.5)
    speedBoostKnob.BackgroundColor3 = GRAY
    speedBoostKnob.Parent = speedBoostBtn
    Instance.new("UICorner", speedBoostKnob).CornerRadius = UDim.new(1, 0)

    local speedBoostKnobStroke = Instance.new("UIStroke")
    speedBoostKnobStroke.Thickness = 1
    speedBoostKnobStroke.Color = WHITE
    speedBoostKnobStroke.Transparency = 0.5
    speedBoostKnobStroke.Parent = speedBoostKnob

    local speedBoostState = toggleStates["Speed Boost"] or false
    toggleStates["Speed Boost"] = speedBoostState
    if speedBoostState then
        speedBoostBtn.BackgroundColor3 = WHITE
        speedBoostKnob.Position = UDim2.new(1, -11, 0.5, -4.5)
        speedBoostKnob.BackgroundColor3 = BLACK
        speedBoostToggleStroke.Transparency = 0
        speedBoostKnobStroke.Transparency = 0.3
        enableSpeedBoost()
    end

    speedBoostBtn.MouseButton1Click:Connect(function()
        speedBoostState = not speedBoostState
        toggleStates["Speed Boost"] = speedBoostState
        local t = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        if speedBoostState then
            TweenService:Create(speedBoostBtn, t, {BackgroundColor3 = WHITE}):Play()
            TweenService:Create(speedBoostKnob, t, {Position = UDim2.new(1, -11, 0.5, -4.5), BackgroundColor3 = BLACK}):Play()
            TweenService:Create(speedBoostToggleStroke, t, {Transparency = 0}):Play()
            TweenService:Create(speedBoostKnobStroke, t, {Transparency = 0.3}):Play()
            enableSpeedBoost()
        else
            TweenService:Create(speedBoostBtn, t, {BackgroundColor3 = Color3.fromRGB(35, 40, 55)}):Play()
            TweenService:Create(speedBoostKnob, t, {Position = UDim2.new(0, 2, 0.5, -4.5), BackgroundColor3 = GRAY}):Play()
            TweenService:Create(speedBoostToggleStroke, t, {Transparency = 0.5}):Play()
            TweenService:Create(speedBoostKnobStroke, t, {Transparency = 0.5}):Play()
            disableSpeedBoost()
        end
        saveSettings()
    end)

    -- FOV Toggle
    local fovLabel = Instance.new("TextLabel")
    fovLabel.Size = UDim2.new(0, 108, 0, 15)
    fovLabel.Position = UDim2.new(0.05, 0, 0, 76)
    fovLabel.BackgroundTransparency = 1
    fovLabel.Text = "FOV Changer"
    fovLabel.TextColor3 = GRAY
    fovLabel.Font = Enum.Font.GothamBold
    fovLabel.TextSize = 9
    fovLabel.Parent = Content

    local fovBtn = Instance.new("TextButton")
    fovBtn.Size = UDim2.new(0, 28, 0, 13)
    fovBtn.Position = UDim2.new(0.92, -30, 0, 77)
    fovBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
    fovBtn.Text = ""
    fovBtn.AutoButtonColor = false
    fovBtn.Parent = Content
    Instance.new("UICorner", fovBtn).CornerRadius = UDim.new(1, 0)

    local fovToggleStroke = Instance.new("UIStroke")
    fovToggleStroke.Thickness = 1.2
    fovToggleStroke.Color = WHITE
    fovToggleStroke.Transparency = 0.5
    fovToggleStroke.Parent = fovBtn

    local fovKnob = Instance.new("Frame")
    fovKnob.Size = UDim2.new(0, 9, 0, 9)
    fovKnob.Position = UDim2.new(0, 2, 0.5, -4.5)
    fovKnob.BackgroundColor3 = GRAY
    fovKnob.Parent = fovBtn
    Instance.new("UICorner", fovKnob).CornerRadius = UDim.new(1, 0)

    local fovKnobStroke = Instance.new("UIStroke")
    fovKnobStroke.Thickness = 1
    fovKnobStroke.Color = WHITE
    fovKnobStroke.Transparency = 0.5
    fovKnobStroke.Parent = fovKnob

    local fovState = toggleStates["FOV"] or false
    toggleStates["FOV"] = fovState
    if fovState then
        fovBtn.BackgroundColor3 = WHITE
        fovKnob.Position = UDim2.new(1, -11, 0.5, -4.5)
        fovKnob.BackgroundColor3 = BLACK
        fovToggleStroke.Transparency = 0
        fovKnobStroke.Transparency = 0.3
        enableFovChanger()
    end

    fovBtn.MouseButton1Click:Connect(function()
        fovState = not fovState
        toggleStates["FOV"] = fovState
        local t = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        if fovState then
            TweenService:Create(fovBtn, t, {BackgroundColor3 = WHITE}):Play()
            TweenService:Create(fovKnob, t, {Position = UDim2.new(1, -11, 0.5, -4.5), BackgroundColor3 = BLACK}):Play()
            TweenService:Create(fovToggleStroke, t, {Transparency = 0}):Play()
            TweenService:Create(fovKnobStroke, t, {Transparency = 0.3}):Play()
            enableFovChanger()
        else
            TweenService:Create(fovBtn, t, {BackgroundColor3 = Color3.fromRGB(35, 40, 55)}):Play()
            TweenService:Create(fovKnob, t, {Position = UDim2.new(0, 2, 0.5, -4.5), BackgroundColor3 = GRAY}):Play()
            TweenService:Create(fovToggleStroke, t, {Transparency = 0.5}):Play()
            TweenService:Create(fovKnobStroke, t, {Transparency = 0.5}):Play()
            disableFovChanger()
        end
        saveSettings()
    end)

    -- Lagger on Steal Toggle
    local laggerLabel = Instance.new("TextLabel")
    laggerLabel.Size = UDim2.new(0, 108, 0, 15)
    laggerLabel.Position = UDim2.new(0.05, 0, 0, 98)
    laggerLabel.BackgroundTransparency = 1
    laggerLabel.Text = "Lagger on Steal"
    laggerLabel.TextColor3 = GRAY
    laggerLabel.Font = Enum.Font.GothamBold
    laggerLabel.TextSize = 9
    laggerLabel.Parent = Content

    local laggerBtn = Instance.new("TextButton")
    laggerBtn.Size = UDim2.new(0, 28, 0, 13)
    laggerBtn.Position = UDim2.new(0.92, -30, 0, 99)
    laggerBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
    laggerBtn.Text = ""
    laggerBtn.AutoButtonColor = false
    laggerBtn.Parent = Content
    Instance.new("UICorner", laggerBtn).CornerRadius = UDim.new(1, 0)

    local laggerToggleStroke = Instance.new("UIStroke")
    laggerToggleStroke.Thickness = 1.2
    laggerToggleStroke.Color = WHITE
    laggerToggleStroke.Transparency = 0.5
    laggerToggleStroke.Parent = laggerBtn

    local laggerKnob = Instance.new("Frame")
    laggerKnob.Size = UDim2.new(0, 9, 0, 9)
    laggerKnob.Position = UDim2.new(0, 2, 0.5, -4.5)
    laggerKnob.BackgroundColor3 = GRAY
    laggerKnob.Parent = laggerBtn
    Instance.new("UICorner", laggerKnob).CornerRadius = UDim.new(1, 0)

    local laggerKnobStroke = Instance.new("UIStroke")
    laggerKnobStroke.Thickness = 1
    laggerKnobStroke.Color = WHITE
    laggerKnobStroke.Transparency = 0.5
    laggerKnobStroke.Parent = laggerKnob

    local laggerState = toggleStates["Lagger on Steal"] or false
    toggleStates["Lagger on Steal"] = laggerState
    if laggerState then
        laggerBtn.BackgroundColor3 = WHITE
        laggerKnob.Position = UDim2.new(1, -11, 0.5, -4.5)
        laggerKnob.BackgroundColor3 = BLACK
        laggerToggleStroke.Transparency = 0
        laggerKnobStroke.Transparency = 0.3
    end

    laggerBtn.MouseButton1Click:Connect(function()
        laggerState = not laggerState
        toggleStates["Lagger on Steal"] = laggerState
        local t = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        if laggerState then
            TweenService:Create(laggerBtn, t, {BackgroundColor3 = WHITE}):Play()
            TweenService:Create(laggerKnob, t, {Position = UDim2.new(1, -11, 0.5, -4.5), BackgroundColor3 = BLACK}):Play()
            TweenService:Create(laggerToggleStroke, t, {Transparency = 0}):Play()
            TweenService:Create(laggerKnobStroke, t, {Transparency = 0.3}):Play()
        else
            TweenService:Create(laggerBtn, t, {BackgroundColor3 = Color3.fromRGB(35, 40, 55)}):Play()
            TweenService:Create(laggerKnob, t, {Position = UDim2.new(0, 2, 0.5, -4.5), BackgroundColor3 = GRAY}):Play()
            TweenService:Create(laggerToggleStroke, t, {Transparency = 0.5}):Play()
            TweenService:Create(laggerKnobStroke, t, {Transparency = 0.5}):Play()
        end
        saveSettings()
    end)

    -- Auto Potion Toggle
    local potionLabel = Instance.new("TextLabel")
    potionLabel.Size = UDim2.new(0, 108, 0, 15)
    potionLabel.Position = UDim2.new(0.05, 0, 0, 120)
    potionLabel.BackgroundTransparency = 1
    potionLabel.Text = "Auto Potion"
    potionLabel.TextColor3 = GRAY
    potionLabel.Font = Enum.Font.GothamBold
    potionLabel.TextSize = 9
    potionLabel.Parent = Content

    local potionBtn = Instance.new("TextButton")
    potionBtn.Size = UDim2.new(0, 28, 0, 13)
    potionBtn.Position = UDim2.new(0.92, -30, 0, 121)
    potionBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
    potionBtn.Text = ""
    potionBtn.AutoButtonColor = false
    potionBtn.Parent = Content
    Instance.new("UICorner", potionBtn).CornerRadius = UDim.new(1, 0)

    local potionToggleStroke = Instance.new("UIStroke")
    potionToggleStroke.Thickness = 1.2
    potionToggleStroke.Color = WHITE
    potionToggleStroke.Transparency = 0.5
    potionToggleStroke.Parent = potionBtn

    local potionKnob = Instance.new("Frame")
    potionKnob.Size = UDim2.new(0, 9, 0, 9)
    potionKnob.Position = UDim2.new(0, 2, 0.5, -4.5)
    potionKnob.BackgroundColor3 = GRAY
    potionKnob.Parent = potionBtn
    Instance.new("UICorner", potionKnob).CornerRadius = UDim.new(1, 0)

    local potionKnobStroke = Instance.new("UIStroke")
    potionKnobStroke.Thickness = 1
    potionKnobStroke.Color = WHITE
    potionKnobStroke.Transparency = 0.5
    potionKnobStroke.Parent = potionKnob

    local potionState = toggleStates["Auto Potion"] or false
    toggleStates["Auto Potion"] = potionState
    if potionState then
        potionBtn.BackgroundColor3 = WHITE
        potionKnob.Position = UDim2.new(1, -11, 0.5, -4.5)
        potionKnob.BackgroundColor3 = BLACK
        potionToggleStroke.Transparency = 0
        potionKnobStroke.Transparency = 0.3
    end

    potionBtn.MouseButton1Click:Connect(function()
        potionState = not potionState
        toggleStates["Auto Potion"] = potionState
        local t = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        if potionState then
            TweenService:Create(potionBtn, t, {BackgroundColor3 = WHITE}):Play()
            TweenService:Create(potionKnob, t, {Position = UDim2.new(1, -11, 0.5, -4.5), BackgroundColor3 = BLACK}):Play()
            TweenService:Create(potionToggleStroke, t, {Transparency = 0}):Play()
            TweenService:Create(potionKnobStroke, t, {Transparency = 0.3}):Play()
        else
            TweenService:Create(potionBtn, t, {BackgroundColor3 = Color3.fromRGB(35, 40, 55)}):Play()
            TweenService:Create(potionKnob, t, {Position = UDim2.new(0, 2, 0.5, -4.5), BackgroundColor3 = GRAY}):Play()
            TweenService:Create(potionToggleStroke, t, {Transparency = 0.5}):Play()
            TweenService:Create(potionKnobStroke, t, {Transparency = 0.5}):Play()
        end
        saveSettings()
    end)

    -- Edit Priority Label
    local priorityLabel = Instance.new("TextLabel")
    priorityLabel.Size = UDim2.new(1, 0, 0, 15)
    priorityLabel.Position = UDim2.new(0, 0, 0, 145)
    priorityLabel.BackgroundTransparency = 1
    priorityLabel.Text = "Edit Priority"
    priorityLabel.TextColor3 = GRAY
    priorityLabel.Font = Enum.Font.GothamBold
    priorityLabel.TextSize = 8
    priorityLabel.TextXAlignment = Enum.TextXAlignment.Center
    priorityLabel.Parent = Content

    -- Gen Value Priority
    local genLabel = Instance.new("TextLabel")
    genLabel.Size = UDim2.new(1, 0, 0, 14)
    genLabel.Position = UDim2.new(0, 0, 0, 160)
    genLabel.BackgroundTransparency = 1
    genLabel.Text = "Gen    Value    Priority"
    genLabel.TextColor3 = Color3.fromRGB(100, 100, 100)
    genLabel.Font = Enum.Font.Gotham
    genLabel.TextSize = 8
    genLabel.TextXAlignment = Enum.TextXAlignment.Center
    genLabel.Parent = Content

    -- Invis Depth
    local depthLabel = Instance.new("TextLabel")
    depthLabel.Size = UDim2.new(1, 0, 0, 14)
    depthLabel.Position = UDim2.new(0, 0, 0, 174)
    depthLabel.BackgroundTransparency = 1
    depthLabel.Text = "Invis Depth    8.5"
    depthLabel.TextColor3 = GRAY
    depthLabel.Font = Enum.Font.Gotham
    depthLabel.TextSize = 8
    depthLabel.TextXAlignment = Enum.TextXAlignment.Center
    depthLabel.Parent = Content

    -- Invis Rot
    local rotLabel = Instance.new("TextLabel")
    rotLabel.Size = UDim2.new(1, 0, 0, 14)
    rotLabel.Position = UDim2.new(0, 0, 0, 188)
    rotLabel.BackgroundTransparency = 1
    rotLabel.Text = "Invis Rot    242°"
    rotLabel.TextColor3 = GRAY
    rotLabel.Font = Enum.Font.Gotham
    rotLabel.TextSize = 8
    rotLabel.TextXAlignment = Enum.TextXAlignment.Center
    rotLabel.Parent = Content

    -- ===== TP BUTTONS =====
    local tpBtn = Instance.new("TextButton")
    tpBtn.Size = UDim2.new(0.42, 0, 0, 24)
    tpBtn.Position = UDim2.new(0.05, 0, 0, 210)
    tpBtn.BackgroundColor3 = WHITE
    tpBtn.Text = "TP"
    tpBtn.TextColor3 = BLACK
    tpBtn.Font = Enum.Font.GothamBold
    tpBtn.TextSize = 11
    tpBtn.Parent = Content
    Instance.new("UICorner", tpBtn).CornerRadius = UDim.new(0, 5)

    tpBtn.MouseButton1Click:Connect(function()
        ExecuteAlign()
    end)

    local tpDownBtn = Instance.new("TextButton")
    tpDownBtn.Size = UDim2.new(0.42, 0, 0, 24)
    tpDownBtn.Position = UDim2.new(0.53, 0, 0, 210)
    tpDownBtn.BackgroundColor3 = WHITE
    tpDownBtn.Text = "TP Down"
    tpDownBtn.TextColor3 = BLACK
    tpDownBtn.Font = Enum.Font.GothamBold
    tpDownBtn.TextSize = 11
    tpDownBtn.Parent = Content
    Instance.new("UICorner", tpDownBtn).CornerRadius = UDim.new(0, 5)

    tpDownBtn.MouseButton1Click:Connect(function()
        ExecuteAlignDown()
    end)

    -- Auto TP on Execute
    local autoTPLabel = Instance.new("TextLabel")
    autoTPLabel.Size = UDim2.new(1, 0, 0, 14)
    autoTPLabel.Position = UDim2.new(0, 0, 0, 240)
    autoTPLabel.BackgroundTransparency = 1
    autoTPLabel.Text = "Auto TP on Execute"
    autoTPLabel.TextColor3 = GRAY
    autoTPLabel.Font = Enum.Font.Gotham
    autoTPLabel.TextSize = 8
    autoTPLabel.TextXAlignment = Enum.TextXAlignment.Center
    autoTPLabel.Parent = Content

    -- Scanning Status
    local scanningLabel = Instance.new("TextLabel")
    scanningLabel.Size = UDim2.new(1, 0, 0, 14)
    scanningLabel.Position = UDim2.new(0, 0, 0, 257)
    scanningLabel.BackgroundTransparency = 1
    scanningLabel.Text = "Scanning - 3 found"
    scanningLabel.TextColor3 = Color3.fromRGB(100, 100, 100)
    scanningLabel.Font = Enum.Font.Gotham
    scanningLabel.TextSize = 8
    scanningLabel.TextXAlignment = Enum.TextXAlignment.Center
    scanningLabel.Parent = Content

    -- ===== FLASH START SLIDER =====
    local flashSection = Instance.new("Frame")
    flashSection.Size = UDim2.new(0.9, 0, 0, 28)
    flashSection.Position = UDim2.new(0.05, 0, 0, 275)
    flashSection.BackgroundTransparency = 1
    flashSection.Parent = Content

    local flashLabel = Instance.new("TextLabel", flashSection)
    flashLabel.Size = UDim2.new(1,0,0,9)
    flashLabel.Text = "FLASH START %"
    flashLabel.TextColor3 = GRAY
    flashLabel.Font = Enum.Font.GothamBold
    flashLabel.TextSize = 7
    flashLabel.TextXAlignment = Enum.TextXAlignment.Center
    flashLabel.BackgroundTransparency = 1

    local percentLabel = Instance.new("TextLabel", flashSection)
    percentLabel.Size = UDim2.new(1, 0, 0, 14)
    percentLabel.Position = UDim2.new(0, 0, 0, 8)
    percentLabel.Text = string.format("%.1f%%", sliderValue * 100)
    percentLabel.TextColor3 = WHITE
    percentLabel.Font = Enum.Font.GothamBold
    percentLabel.TextSize = 7
    percentLabel.TextXAlignment = Enum.TextXAlignment.Center
    percentLabel.BackgroundTransparency = 1

    local flashTrack = Instance.new("Frame", flashSection)
    flashTrack.Size = UDim2.new(1,0,0,4)
    flashTrack.Position = UDim2.new(0,0,0,25)
    flashTrack.BackgroundColor3 = Color3.fromRGB(25, 30, 50)
    Instance.new("UICorner", flashTrack).CornerRadius = UDim.new(1,0)

    local flashFill = Instance.new("Frame", flashTrack)
    flashFill.Size = UDim2.new(sliderValue,0,1,0)
    flashFill.BackgroundColor3 = WHITE
    Instance.new("UICorner", flashFill).CornerRadius = UDim.new(1,0)

    local flashKnob = Instance.new("Frame", flashTrack)
    flashKnob.Size = UDim2.new(0,8,0,8)
    flashKnob.Position = UDim2.new(sliderValue,-4,0.5,-4)
    flashKnob.BackgroundColor3 = BLACK
    Instance.new("UICorner", flashKnob).CornerRadius = UDim.new(1,0)
    Instance.new("UIStroke", flashKnob).Color = WHITE

    local function updateFlash(v)
        local rounded = math.round(v / 0.005) * 0.005
        local rawPct = math.clamp(rounded, 0.01, 1.00)
        sliderValue = rawPct
        flashFill.Size = UDim2.new(sliderValue, 0, 1, 0)
        flashKnob.Position = UDim2.new(sliderValue, -4, 0.5, -4)
        percentLabel.Text = string.format("%.1f%%", sliderValue * 100)
        saveSettings()
    end

    local draggingFlash = false
    flashTrack.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingFlash = true
            MainFrame.Draggable = false
            local rawPos = (input.Position.X - flashTrack.AbsolutePosition.X) / flashTrack.AbsoluteSize.X
            updateFlash(rawPos)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if draggingFlash and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local rawPos = (input.Position.X - flashTrack.AbsolutePosition.X) / flashTrack.AbsoluteSize.X
            updateFlash(rawPos)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingFlash = false
            MainFrame.Draggable = true
        end
    end)

    updateFlash(sliderValue)

    -- ===== LAGGER POWER SLIDER =====
    local laggerSection = Instance.new("Frame")
    laggerSection.Size = UDim2.new(0.9, 0, 0, 28)
    laggerSection.Position = UDim2.new(0.05, 0, 0, 308)
    laggerSection.BackgroundTransparency = 1
    laggerSection.Parent = Content

    local laggerSliderLabel = Instance.new("TextLabel", laggerSection)
    laggerSliderLabel.Size = UDim2.new(1,0,0,9)
    laggerSliderLabel.Text = "LAGGER POWER"
    laggerSliderLabel.TextColor3 = GRAY
    laggerSliderLabel.Font = Enum.Font.GothamBold
    laggerSliderLabel.TextSize = 7
    laggerSliderLabel.TextXAlignment = Enum.TextXAlignment.Center
    laggerSliderLabel.BackgroundTransparency = 1

    local laggerValueLabel = Instance.new("TextLabel", laggerSection)
    laggerValueLabel.Size = UDim2.new(1, 0, 0, 14)
    laggerValueLabel.Position = UDim2.new(0, 0, 0, 8)
    laggerValueLabel.Text = tostring(laggerPower)
    laggerValueLabel.TextColor3 = WHITE
    laggerValueLabel.Font = Enum.Font.GothamBold
    laggerValueLabel.TextSize = 7
    laggerValueLabel.TextXAlignment = Enum.TextXAlignment.Center
    laggerValueLabel.BackgroundTransparency = 1

    local laggerTrack = Instance.new("Frame", laggerSection)
    laggerTrack.Size = UDim2.new(1,0,0,4)
    laggerTrack.Position = UDim2.new(0,0,0,25)
    laggerTrack.BackgroundColor3 = Color3.fromRGB(25, 30, 50)
    Instance.new("UICorner", laggerTrack).CornerRadius = UDim.new(1,0)

    local laggerFill = Instance.new("Frame", laggerTrack)
    laggerFill.Size = UDim2.new(laggerPower/100,0,1,0)
    laggerFill.BackgroundColor3 = WHITE
    Instance.new("UICorner", laggerFill).CornerRadius = UDim.new(1,0)

    local laggerKnob = Instance.new("Frame", laggerTrack)
    laggerKnob.Size = UDim2.new(0,8,0,8)
    laggerKnob.Position = UDim2.new(laggerPower/100,-4,0.5,-4)
    laggerKnob.BackgroundColor3 = BLACK
    Instance.new("UICorner", laggerKnob).CornerRadius = UDim.new(1,0)
    Instance.new("UIStroke", laggerKnob).Color = WHITE

    local function updateLagger(v)
        laggerPower = math.clamp(v, 0, 100)
        laggerFill.Size = UDim2.new(laggerPower/100, 0, 1, 0)
        laggerKnob.Position = UDim2.new(laggerPower/100, -4, 0.5, -4)
        laggerValueLabel.Text = tostring(math.floor(laggerPower))
        saveSettings()
    end

    local draggingLagger = false
    laggerTrack.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingLagger = true
            MainFrame.Draggable = false
            updateLagger((input.Position.X - laggerTrack.AbsolutePosition.X) / laggerTrack.AbsoluteSize.X * 100)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if draggingLagger and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateLagger((input.Position.X - laggerTrack.AbsolutePosition.X) / laggerTrack.AbsoluteSize.X * 100)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingLagger = false
            MainFrame.Draggable = true
        end
    end)

    updateLagger(laggerPower)

    -- ===== SPEED SLIDER =====
    local speedSection = Instance.new("Frame")
    speedSection.Size = UDim2.new(0.9, 0, 0, 28)
    speedSection.Position = UDim2.new(0.05, 0, 0, 341)
    speedSection.BackgroundTransparency = 1
    speedSection.Parent = Content

    local speedSliderLabel = Instance.new("TextLabel", speedSection)
    speedSliderLabel.Size = UDim2.new(1,0,0,9)
    speedSliderLabel.Text = "SPEED CONFIG"
    speedSliderLabel.TextColor3 = GRAY
    speedSliderLabel.Font = Enum.Font.GothamBold
    speedSliderLabel.TextSize = 7
    speedSliderLabel.TextXAlignment = Enum.TextXAlignment.Center
    speedSliderLabel.BackgroundTransparency = 1

    local speedValueLabel = Instance.new("TextLabel", speedSection)
    speedValueLabel.Size = UDim2.new(1, 0, 0, 14)
    speedValueLabel.Position = UDim2.new(0, 0, 0, 8)
    speedValueLabel.Text = tostring(math.floor(speedBoostMax))
    speedValueLabel.TextColor3 = WHITE
    speedValueLabel.Font = Enum.Font.GothamBold
    speedValueLabel.TextSize = 7
    speedValueLabel.TextXAlignment = Enum.TextXAlignment.Center
    speedValueLabel.BackgroundTransparency = 1

    local speedTrack = Instance.new("Frame", speedSection)
    speedTrack.Size = UDim2.new(1,0,0,4)
    speedTrack.Position = UDim2.new(0,0,0,25)
    speedTrack.BackgroundColor3 = Color3.fromRGB(25, 30, 50)
    Instance.new("UICorner", speedTrack).CornerRadius = UDim.new(1,0)

    local speedFill = Instance.new("Frame", speedTrack)
    speedFill.Size = UDim2.new((speedBoostMax - 16) / (60 - 16),0,1,0)
    speedFill.BackgroundColor3 = WHITE
    Instance.new("UICorner", speedFill).CornerRadius = UDim.new(1,0)

    local speedKnob = Instance.new("Frame", speedTrack)
    speedKnob.Size = UDim2.new(0,8,0,8)
    speedKnob.Position = UDim2.new((speedBoostMax - 16) / (60 - 16),-4,0.5,-4)
    speedKnob.BackgroundColor3 = BLACK
    Instance.new("UICorner", speedKnob).CornerRadius = UDim.new(1,0)
    Instance.new("UIStroke", speedKnob).Color = WHITE

    local function updateSpeedSlider(v)
        speedBoostMax = math.clamp(v, 16, 60)
        local pct = (speedBoostMax - 16) / (60 - 16)
        speedFill.Size = UDim2.new(pct, 0, 1, 0)
        speedKnob.Position = UDim2.new(pct, -4, 0.5, -4)
        speedValueLabel.Text = tostring(math.floor(speedBoostMax))
        saveSettings()
        if toggleStates["Speed Boost"] then
            enableSpeedBoost()
        end
    end

    local draggingSpeed = false
    speedTrack.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSpeed = true
            MainFrame.Draggable = false
            local rawPct = (input.Position.X - speedTrack.AbsolutePosition.X) / speedTrack.AbsoluteSize.X
            updateSpeedSlider(16 + (rawPct * (60 - 16)))
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if draggingSpeed and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local rawPct = (input.Position.X - speedTrack.AbsolutePosition.X) / speedTrack.AbsoluteSize.X
            updateSpeedSlider(16 + (rawPct * (60 - 16)))
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSpeed = false
            MainFrame.Draggable = true
        end
    end)

    updateSpeedSlider(speedBoostMax)

    -- ===== FOV SLIDER =====
    local fovSliderSection = Instance.new("Frame")
    fovSliderSection.Size = UDim2.new(0.9, 0, 0, 28)
    fovSliderSection.Position = UDim2.new(0.05, 0, 0, 374)
    fovSliderSection.BackgroundTransparency = 1
    fovSliderSection.Parent = Content

    local fovSliderLabel = Instance.new("TextLabel", fovSliderSection)
    fovSliderLabel.Size = UDim2.new(1,0,0,9)
    fovSliderLabel.Text = "FOV CONFIG"
    fovSliderLabel.TextColor3 = GRAY
    fovSliderLabel.Font = Enum.Font.GothamBold
    fovSliderLabel.TextSize = 7
    fovSliderLabel.TextXAlignment = Enum.TextXAlignment.Center
    fovSliderLabel.BackgroundTransparency = 1

    local fovSliderValueLabel = Instance.new("TextLabel", fovSliderSection)
    fovSliderValueLabel.Size = UDim2.new(1, 0, 0, 14)
    fovSliderValueLabel.Position = UDim2.new(0, 0, 0, 8)
    fovSliderValueLabel.Text = tostring(math.floor(targetFovValue))
    fovSliderValueLabel.TextColor3 = WHITE
    fovSliderValueLabel.Font = Enum.Font.GothamBold
    fovSliderValueLabel.TextSize = 7
    fovSliderValueLabel.TextXAlignment = Enum.TextXAlignment.Center
    fovSliderValueLabel.BackgroundTransparency = 1

    local fovSliderTrack = Instance.new("Frame", fovSliderSection)
    fovSliderTrack.Size = UDim2.new(1,0,0,4)
    fovSliderTrack.Position = UDim2.new(0,0,0,25)
    fovSliderTrack.BackgroundColor3 = Color3.fromRGB(25, 30, 50)
    Instance.new("UICorner", fovSliderTrack).CornerRadius = UDim.new(1,0)

    local fovSliderFill = Instance.new("Frame", fovSliderTrack)
    fovSliderFill.Size = UDim2.new((targetFovValue - 30) / (120 - 30),0,1,0)
    fovSliderFill.BackgroundColor3 = WHITE
    Instance.new("UICorner", fovSliderFill).CornerRadius = UDim.new(1,0)

    local fovSliderKnob = Instance.new("Frame", fovSliderTrack)
    fovSliderKnob.Size = UDim2.new(0,8,0,8)
    fovSliderKnob.Position = UDim2.new((targetFovValue - 30) / (120 - 30),-4,0.5,-4)
    fovSliderKnob.BackgroundColor3 = BLACK
    Instance.new("UICorner", fovSliderKnob).CornerRadius = UDim.new(1,0)
    Instance.new("UIStroke", fovSliderKnob).Color = WHITE

    local function updateFovSlider(v)
        targetFovValue = math.clamp(v, 30, 120)
        local pct = (targetFovValue - 30) / (120 - 30)
        fovSliderFill.Size = UDim2.new(pct, 0, 1, 0)
        fovSliderKnob.Position = UDim2.new(pct, -4, 0.5, -4)
        fovSliderValueLabel.Text = tostring(math.floor(targetFovValue))
        saveSettings()
    end

    local draggingFovSlider = false
    fovSliderTrack.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingFovSlider = true
            MainFrame.Draggable = false
            local rawPct = (input.Position.X - fovSliderTrack.AbsolutePosition.X) / fovSliderTrack.AbsoluteSize.X
            updateFovSlider(30 + (rawPct * (120 - 30)))
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if draggingFovSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local rawPct = (input.Position.X - fovSliderTrack.AbsolutePosition.X) / fovSliderTrack.AbsoluteSize.X
            updateFovSlider(30 + (rawPct * (120 - 30)))
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingFovSlider = false
            MainFrame.Draggable = true
        end
    end)

    updateFovSlider(targetFovValue)

    -- ===== TRANSPARENCY SLIDER =====
    local transSection = Instance.new("Frame")
    transSection.Size = UDim2.new(0.9, 0, 0, 28)
    transSection.Position = UDim2.new(0.05, 0, 0, 407)
    transSection.BackgroundTransparency = 1
    transSection.Parent = Content

    local transSliderLabel = Instance.new("TextLabel", transSection)
    transSliderLabel.Size = UDim2.new(1,0,0,9)
    transSliderLabel.Text = "TRANSPARENCY AMOUNT"
    transSliderLabel.TextColor3 = GRAY
    transSliderLabel.Font = Enum.Font.GothamBold
    transSliderLabel.TextSize = 7
    transSliderLabel.TextXAlignment = Enum.TextXAlignment.Center
    transSliderLabel.BackgroundTransparency = 1

    local transValueLabel = Instance.new("TextLabel", transSection)
    transValueLabel.Size = UDim2.new(1, 0, 0, 14)
    transValueLabel.Position = UDim2.new(0, 0, 0, 8)
    transValueLabel.Text = string.format("%.0f%%", decorationTransparencyAmount * 100)
    transValueLabel.TextColor3 = WHITE
    transValueLabel.Font = Enum.Font.GothamBold
    transValueLabel.TextSize = 7
    transValueLabel.TextXAlignment = Enum.TextXAlignment.Center
    transValueLabel.BackgroundTransparency = 1

    local transTrack = Instance.new("Frame", transSection)
    transTrack.Size = UDim2.new(1,0,0,4)
    transTrack.Position = UDim2.new(0,0,0,25)
    transTrack.BackgroundColor3 = Color3.fromRGB(25, 30, 50)
    Instance.new("UICorner", transTrack).CornerRadius = UDim.new(1,0)

    local transFill = Instance.new("Frame", transTrack)
    transFill.Size = UDim2.new(decorationTransparencyAmount,0,1,0)
    transFill.BackgroundColor3 = WHITE
    Instance.new("UICorner", transFill).CornerRadius = UDim.new(1,0)

    local transKnob = Instance.new("Frame", transTrack)
    transKnob.Size = UDim2.new(0,8,0,8)
    transKnob.Position = UDim2.new(decorationTransparencyAmount,-4,0.5,-4)
    transKnob.BackgroundColor3 = BLACK
    Instance.new("UICorner", transKnob).CornerRadius = UDim.new(1,0)
    Instance.new("UIStroke", transKnob).Color = WHITE

    local function updateTransparency(v)
        decorationTransparencyAmount = math.clamp(v, 0, 1)
        transFill.Size = UDim2.new(decorationTransparencyAmount, 0, 1, 0)
        transKnob.Position = UDim2.new(decorationTransparencyAmount, -4, 0.5, -4)
        transValueLabel.Text = string.format("%.0f%%", decorationTransparencyAmount * 100)
        saveSettings()
        if decorationEnabled then
            setDecorationEnabled(false)
            task.wait(0.1)
            setDecorationEnabled(true)
        end
    end

    local draggingTrans = false
    transTrack.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingTrans = true
            MainFrame.Draggable = false
            local rawPct = (input.Position.X - transTrack.AbsolutePosition.X) / transTrack.AbsoluteSize.X
            updateTransparency(rawPct)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if draggingTrans and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local rawPct = (input.Position.X - transTrack.AbsolutePosition.X) / transTrack.AbsoluteSize.X
            updateTransparency(rawPct)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingTrans = false
            MainFrame.Draggable = true
        end
    end)

    updateTransparency(decorationTransparencyAmount)

    -- ===== INSTANT RESET BUTTON =====
    local resetBtn = Instance.new("TextButton")
    resetBtn.Size = UDim2.new(0.42, 0, 0, 24)
    resetBtn.Position = UDim2.new(0.05, 0, 0, 440)
    resetBtn.BackgroundColor3 = WHITE
    resetBtn.Text = "Instant Reset"
    resetBtn.TextColor3 = BLACK
    resetBtn.Font = Enum.Font.GothamBold
    resetBtn.TextSize = 10
    resetBtn.Parent = Content
    Instance.new("UICorner", resetBtn).CornerRadius = UDim.new(0, 5)

    resetBtn.MouseButton1Click:Connect(function()
        instantReset()
    end)

    -- ===== REJOIN BUTTON =====
    local rejoinBtn = Instance.new("TextButton")
    rejoinBtn.Size = UDim2.new(0.42, 0, 0, 24)
    rejoinBtn.Position = UDim2.new(0.53, 0, 0, 440)
    rejoinBtn.BackgroundColor3 = WHITE
    rejoinBtn.Text = "Rejoin"
    rejoinBtn.TextColor3 = BLACK
    rejoinBtn.Font = Enum.Font.GothamBold
    rejoinBtn.TextSize = 10
    rejoinBtn.Parent = Content
    Instance.new("UICorner", rejoinBtn).CornerRadius = UDim.new(0, 5)

    rejoinBtn.MouseButton1Click:Connect(function()
        rejoin()
    end)

    -- ===== KICK BUTTON =====
    local kickBtn = Instance.new("TextButton")
    kickBtn.Size = UDim2.new(0.42, 0, 0, 24)
    kickBtn.Position = UDim2.new(0.05, 0, 0, 470)
    kickBtn.BackgroundColor3 = WHITE
    kickBtn.Text = "Kick User"
    kickBtn.TextColor3 = BLACK
    kickBtn.Font = Enum.Font.GothamBold
    kickBtn.TextSize = 10
    kickBtn.Parent = Content
    Instance.new("UICorner", kickBtn).CornerRadius = UDim.new(0, 5)

    kickBtn.MouseButton1Click:Connect(function()
        game:Shutdown()
    end)

    -- ===== KEYBIND INFO =====
    local keybindInfo = Instance.new("TextLabel")
    keybindInfo.Size = UDim2.new(1, 0, 0, 30)
    keybindInfo.Position = UDim2.new(0, 0, 0, 500)
    keybindInfo.BackgroundTransparency = 1
    keybindInfo.Text = "V = TP | B = TP Down | Z = Reset | X = Rejoin | C = Kick"
    keybindInfo.TextColor3 = Color3.fromRGB(120, 120, 120)
    keybindInfo.Font = Enum.Font.Gotham
    keybindInfo.TextSize = 8
    keybindInfo.TextXAlignment = Enum.TextXAlignment.Center
    keybindInfo.Parent = Content

    -- ===== BOTTOM DISCORD =====
    local BottomDiscord = Instance.new("TextLabel")
    BottomDiscord.Size = UDim2.new(1, 0, 0, 11)
    BottomDiscord.Position = UDim2.new(0, 0, 0, 535)
    BottomDiscord.BackgroundTransparency = 1
    BottomDiscord.Text = "discord.gg/secrethub"
    BottomDiscord.TextColor3 = WHITE
    BottomDiscord.Font = Enum.Font.Gotham
    BottomDiscord.TextSize = 8
    BottomDiscord.TextXAlignment = Enum.TextXAlignment.Center
    BottomDiscord.Parent = Content

    -- ===== STATS UPDATE =====
    RunService.Heartbeat:Connect(function()
        local success, pingValue = pcall(function()
            return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
        end)
        local ping = success and math.floor(pingValue) or 0
        local fps = 60
        pcall(function()
            fps = math.floor(1 / RunService.RenderStepped:Wait())
        end)
        StatsLabel.Text = ping .. " | " .. fps
    end)

    -- ===== KEYBINDS =====
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if bindingAlignKey then
            if input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode ~= Enum.KeyCode.MouseButton1 then
                alignKey = input.KeyCode
                bindingAlignKey = false
                saveSettings()
            end
            return
        end
        if bindingAlignDownKey then
            if input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode ~= Enum.KeyCode.MouseButton1 then
                alignDownKey = input.KeyCode
                bindingAlignDownKey = false
                saveSettings()
            end
            return
        end
        if input.KeyCode == alignKey then
            ExecuteAlign()
        elseif input.KeyCode == alignDownKey then
            ExecuteAlignDown()
        elseif input.KeyCode == resetKeybind then
            instantReset()
        elseif input.KeyCode == rejoinKeybind then
            rejoin()
        elseif input.KeyCode == kickKeybind then
            game:Shutdown()
        end
    end)

    LocalPlayer.CharacterAdded:Connect(function(newChar)
        task.wait(0.3)
        if toggleStates["Speed Boost"] then enableSpeedBoost() end
        if toggleStates["FOV"] then enableFovChanger() end
    end)
end

-- ===== START =====
setupUI()

print("Secret TP geladen! discord.gg/secrethub")
