-- [[ 1. PERSISTENCE ENGINE ]]
-- Uses queue_on_teleport to re-run the script automatically after a server hop
local queue_on_teleport = (queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport))

if queue_on_teleport then
    queue_on_teleport([[
        repeat task.wait() until game:IsLoaded()
        -- Note: If hosting online, replace the below with your raw URL
        -- loadstring(game:HttpGet("https://link-to-your-script"))()
    ]])
end

-- [[ 2. BOOTER & SETTINGS ]]
repeat task.wait() until game:IsLoaded()

-- Defaults set to false as requested
_G.AutoFarmEnabled = false
_G.NotebookESP = false
_G.AutoRunOnHop = true 

local player = game.Players.LocalPlayer
local pGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera
local VIM = game:GetService("VirtualInputManager")
local RS = game:GetService("RunService")
local TS = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")

if pGui:FindFirstChild("Buckshot") then pGui.Buckshot:Destroy() end

-- [[ 3. UI CONSTRUCT ]]
local sg = Instance.new("ScreenGui", pGui)
sg.Name = "Buckshot"
sg.ResetOnSpawn = false

local main = Instance.new("Frame", sg)
main.Size = UDim2.new(0, 220, 0, 190)
main.Position = UDim2.new(0, 20, 0.5, -95)
main.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)

local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(255, 50, 50)
stroke.Thickness = 2

local title = Instance.new("TextLabel", main)
title.Size = UDim2.new(1, 0, 0, 35)
title.Text = "BUCKSHOT V2"
title.TextColor3 = Color3.new(1, 1, 1)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 16

local container = Instance.new("Frame", main)
container.Size = UDim2.new(1, 0, 1, -40)
container.Position = UDim2.new(0, 0, 0, 35)
container.BackgroundTransparency = 1
local layout = Instance.new("UIListLayout", container)
layout.Padding = UDim.new(0, 8)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local function createToggle(name, default, callback)
    local btn = Instance.new("TextButton", container)
    btn.Size = UDim2.new(0.85, 0, 0, 35)
    btn.BackgroundColor3 = default and Color3.fromRGB(100, 30, 30) or Color3.fromRGB(30, 30, 30)
    btn.Text = name .. ": " .. (default and "ON" or "OFF")
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 11
    btn.AutoButtonColor = false
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    
    btn.MouseButton1Click:Connect(function()
        local state = callback()
        TS:Create(btn, TweenInfo.new(0.2), {
            BackgroundColor3 = state and Color3.fromRGB(100, 30, 30) or Color3.fromRGB(30, 30, 30)
        }):Play()
        btn.Text = name .. ": " .. (state and "ON" or "OFF")
    end)
    return btn
end

local farmBtn = createToggle("AUTO FARM", _G.AutoFarmEnabled, function() 
    _G.AutoFarmEnabled = not _G.AutoFarmEnabled 
    return _G.AutoFarmEnabled 
end)

createToggle("NOTEBOOK ESP", _G.NotebookESP, function() 
    _G.NotebookESP = not _G.NotebookESP 
    return _G.NotebookESP 
end)

createToggle("AUTO-JOIN", _G.AutoRunOnHop, function() 
    _G.AutoRunOnHop = not _G.AutoRunOnHop 
    return _G.AutoRunOnHop 
end)

-- [[ 4. UTILS ]]
local function serverHop()
    farmBtn.Text = "HOPPING..."
    local success, result = pcall(function()
        return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Desc&limit=100")
    end)
    if success then
        local data = game:GetService("HttpService"):JSONDecode(result).data
        for _, v in ipairs(data) do
            if v.playing < v.maxPlayers and v.id ~= game.JobId then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, v.id)
                return
            end
        end
    end
end

-- [[ 5. THE ENGINE ]]
task.spawn(function()
    while true do
        RS.Heartbeat:Wait()
        
        -- Notebook ESP
        local nF = workspace:FindFirstChild("Game") and workspace.Game:FindFirstChild("Map") and workspace.Game.Map:FindFirstChild("Notebooks")
        if nF then
            for _, item in ipairs(nF:GetChildren()) do
                local h = item:FindFirstChild("ItemHighlight")
                if _G.NotebookESP and not h then
                    local hl = Instance.new("Highlight", item)
                    hl.Name = "ItemHighlight"
                    hl.FillColor = Color3.fromRGB(255, 255, 0)
                elseif not _G.NotebookESP and h then 
                    h:Destroy() 
                end
            end
        end

        -- Menu Auto-Bypass
        if _G.AutoRunOnHop then
            local menu = pGui:FindFirstChild("Main")
            if menu then
                for _, v in pairs(menu:GetDescendants()) do
                    if v:IsA("TextButton") and v.Visible and (v.Name:find("Play") or v.Text:find("Play")) then
                        GuiService.SelectedObject = v
                        VIM:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
                        task.wait(0.1)
                        VIM:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
                    end
                end
            end
        end

        -- Buckshot Farm Engine
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChild("Humanoid")

        if _G.AutoFarmEnabled and root and hum then
            local target = nil
            for _, v in pairs(workspace:GetDescendants()) do
                if v.Name:find("YTP_") and (v:IsA("Model") or v:IsA("BasePart")) then
                    target = v 
                    break
                end
            end

            if target then
                local hitbox = target:FindFirstChild("InteractionHitbox") or target:FindFirstChildWhichIsA("BasePart")
                if hitbox and hitbox.Parent then
                    root.CFrame = CFrame.new(hitbox.Position + Vector3.new(0, -1.8, 0))
                    root.Anchored = true 
                    
                    -- RenderStepped connection for that instant aim lock
                    local camLock = RS.RenderStepped:Connect(function()
                        if hitbox and hitbox.Parent then
                            camera.CFrame = CFrame.lookAt(camera.CFrame.Position, hitbox.Position + Vector3.new(0, 1.2, 0))
                        end
                    end)

                    hum.Jump = true 
                    
                    local startTime = os.time()
                    while target.Parent and (os.time() - startTime) < 5 do
                        VIM:SendMouseButtonEvent(camera.ViewportSize.X/2, camera.ViewportSize.Y/2, 0, true, game, 1)
                        task.wait(0.01)
                        VIM:SendMouseButtonEvent(camera.ViewportSize.X/2, camera.ViewportSize.Y/2, 0, false, game, 1)
                        
                        local cd = target:FindFirstChildWhichIsA("ClickDetector", true)
                        if cd then fireclickdetector(cd) end
                        task.wait(0.05)
                    end

                    camLock:Disconnect()
                    root.Anchored = false 
                    if target.Parent then serverHop() return end 
                end
            else
                task.wait(2)
                serverHop()
                break
            end
        end
    end
end)