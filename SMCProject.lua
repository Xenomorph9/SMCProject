local SN = loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local player = Players.LocalPlayer
local tossClient = player:WaitForChild("PlayerScripts"):WaitForChild("TossClient")
local Toss = require(tossClient:WaitForChild("Toss"))
local State = require(tossClient:WaitForChild("State"))
local act = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Act")

local Window = SN:CreateWindow({
    Title = "SMC Project",
    Subtitle = "Throw An Egg Into Space",
    ToggleKey = Enum.KeyCode.RightShift,
    Size = UDim2.fromOffset(390, 300),
    Theme = "Dark"
})

local Tab = Window:CreateTab({Name = "Controls", Icon = "rocket"})
Tab:CreateSection("Training")

Tab:CreateToggle({
    Name = "Perfect throws",
    Default = true,
    Flag = "PerfectThrows",
    Callback = function(on)
        State.autoPerfect = on
        print("[SN] Perfect throws:", on and "ON" or "OFF")
    end
})

Tab:CreateToggle({
    Name = "Auto throw",
    Default = false,
    Flag = "AutoThrow",
    Callback = function(on, active)
        if not on then
            print("[SN] Auto throw: OFF")
            return
        end

        local started = 0
        local failures = 0
        print("[SN] Auto throw: ON")

        while active() do
            local ok, result = pcall(function()
                if Toss.canStart() then
                    return Toss.begin()
                end
                return false
            end)

            if not ok then
                failures += 1
                if failures == 1 then
                    warn("[SN] Auto throw error: " .. tostring(result))
                end
                if failures >= 5 then
                    warn("[SN] Auto throw stopped after repeated errors")
                    break
                end
                task.wait(0.5)
            else
                failures = 0
                if result then
                    started += 1
                    print("[SN] Throws started:", started)
                    task.wait(1.2)
                else
                    task.wait(0.25)
                end
            end
        end

        print("[SN] Auto throw loop ended; throws started:", started)
    end
})

Tab:CreateToggle({
    Name = "Auto curl boost",
    Default = false,
    Flag = "AutoCurlBoost",
    Callback = function(on, active)
        if not on then
            print("[SN] Auto curl boost: OFF")
            return
        end

        local lastId = 0
        local calls = 0

        local function tryBoost()
            if not active() or player:GetAttribute("Benching") ~= true then
                return
            end

            local id = player:GetAttribute("CurlBubble")
            if typeof(id) ~= "number" or id == 0 or id == lastId then
                return
            end

            lastId = id
            local ok, err = pcall(function()
                act:FireServer("curlBoost", id)
            end)

            if ok then
                calls += 1
                print("[SN] Curl boost popup:", id, "calls:", calls)
            else
                warn("[SN] Curl boost failed: " .. tostring(err))
            end
        end

        local bubbleConnection = player:GetAttributeChangedSignal("CurlBubble"):Connect(tryBoost)
        local benchConnection = player:GetAttributeChangedSignal("Benching"):Connect(tryBoost)
        tryBoost()

        while active() do
            task.wait(0.25)
        end

        bubbleConnection:Disconnect()
        benchConnection:Disconnect()
        print("[SN] Auto curl boost loop ended; calls:", calls)
    end
})

Tab:CreateSection("Events")

Tab:CreateToggle({
    Name = "Auto 2x Pet Luck",
    Default = false,
    Flag = "AutoPetLuck",
    Callback = function(on, active)
        if not on then
            print("[SN] Auto 2x Pet Luck: OFF")
            return
        end

        local tossPresents = player:WaitForChild("PlayerGui"):WaitForChild("TossPresents", 30)
        if not tossPresents then
            warn("[SN] Auto 2x Pet Luck: TossPresents not found")
            return
        end

        local claimed = {}
        local caught = 0

        local function claim(frame)
            if claimed[frame] then
                return
            end
            if not frame:IsA("Frame") or not frame.Name:match("^Present%d+$") then
                return
            end
            claimed[frame] = true

            local button = frame:FindFirstChild("Button", true)
            if not button then
                for _ = 1, 25 do
                    task.wait(0.02)
                    button = frame:FindFirstChild("Button", true)
                    if button then
                        break
                    end
                end
            end
            if not button then
                return
            end

            local ok = pcall(function()
                firesignal(button.MouseButton1Down)
            end)
            if not ok then
                local fallbackOk = pcall(function()
                    for _, c in ipairs(getconnections(button.MouseButton1Down)) do
                        if type(c.Function) == "function" then
                            c.Function()
                        end
                    end
                end)
                if not fallbackOk then
                    return
                end
            end

            caught += 1
            print("[SN] Pet Luck present caught:", caught)
        end

        for _, frame in ipairs(tossPresents:GetChildren()) do
            task.spawn(claim, frame)
        end

        local presentConnection = tossPresents.ChildAdded:Connect(function(frame)
            if typeof(frame) == "Instance" and frame:IsA("Frame") and frame.Name:match("^Present%d+$") then
                task.spawn(claim, frame)
            end
        end)

        print("[SN] Auto 2x Pet Luck: ON")

        while active() do
            task.wait(0.25)
        end

        presentConnection:Disconnect()
        print("[SN] Auto 2x Pet Luck loop ended; caught:", caught)
    end
})

Tab:CreateSection("Session")

Tab:CreateToggle({
    Name = "Anti AFK",
    Default = false,
    Flag = "AntiAfk",
    Callback = function(on, active)
        if not on then
            print("[SN] Anti AFK: OFF")
            return
        end

        local nudges = 0
        local idleConnection = player.Idled:Connect(function()
            if not active() then
                return
            end

            local ok, err = pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:MoveMouse(Vector2.new(0, 1))
                VirtualUser:ClickButton1(Vector2.new(0, 0))
            end)

            if ok then
                nudges += 1
                print("[SN] Anti AFK nudge:", nudges)
            else
                warn("[SN] Anti AFK input failed: " .. tostring(err))
            end
        end)

        print("[SN] Anti AFK: ON")

        while active() do
            task.wait(0.25)
        end

        idleConnection:Disconnect()
        print("[SN] Anti AFK loop ended; nudges:", nudges)
    end
})
