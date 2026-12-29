local SN = loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local player = Players.LocalPlayer
local tossClient = player:WaitForChild("PlayerScripts"):WaitForChild("TossClient")
local Toss = require(tossClient:WaitForChild("Toss"))
local State = require(tossClient:WaitForChild("State"))
local Meter = require(tossClient:WaitForChild("ThrowMeter"))
local Runs = require(tossClient:WaitForChild("Runs"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local act = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Act")

local bypassLocks = false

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
    Callback = function(on, active)
        if not on then
            print("[SN] Perfect throws: OFF")
            return
        end

        local stopped = 0
        print("[SN] Perfect throws: ON")

        while active() do
            if Meter.isOpen() then
                local view = Runs.views and Runs.views[player.UserId]
                local m = view and view.meterM
                if typeof(m) == "number" and m >= 0.99 then
                    local ok = pcall(Meter.stopNow)
                    if ok then
                        stopped += 1
                        if stopped % 10 == 1 then
                            print("[SN] Perfect stops:", stopped)
                        end
                    end
                end
            end
            task.wait(0.02)
        end

        print("[SN] Perfect throws loop ended; stops:", stopped)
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

Tab:CreateSection("Upgrades")

Tab:CreateToggle({
    Name = "Bypass level locks",
    Default = false,
    Flag = "BypassLocks",
    Callback = function(on)
        bypassLocks = on
        print("[SN] Bypass level locks:", on and "ON" or "OFF")
    end
})

Tab:CreateToggle({
    Name = "Auto upgrade curl",
    Default = false,
    Flag = "AutoUpgradeCurl",
    Callback = function(on, active)
        if not on then
            print("[SN] Auto upgrade curl: OFF")
            return
        end

        local bought = 0
        local rejects = 0
        local notified = {}
        print("[SN] Auto upgrade curl: ON")

        while active() do
            local data = State.data
            if typeof(data) ~= "table" then
                task.wait(0.5)
                continue
            end

            local level = (data.Bench or 0) + 1
            local tier = Config.Benches[level]
            if not tier then
                print("[SN] Auto upgrade curl: MAX bench")
                break
            end

            if notified.lockedTier ~= nil and notified.lockedTier ~= level then
                notified.lockedTier = nil
                notified.cashTier = nil
            end

            local locked, needLevel = false, nil
            pcall(function()
                locked, needLevel = Config.barLocked(data, level)
            end)

            if locked and not bypassLocks then
                if notified.waitTier ~= level then
                    notified.waitTier = level
                    print("[SN] Tier " .. level .. " locked (need LEVEL " .. tostring(needLevel) .. ") - waiting")
                end
                task.wait(1)
                continue
            end

            if locked then
                if notified.lockedTier ~= level then
                    notified.lockedTier = level
                    print("[SN] Tier " .. level .. " locked (LEVEL " .. tostring(needLevel) .. ") - bypass attempt")
                end
            end

            if (data.Cash or 0) < (tier.cost or 0) then
                if notified.cashTier ~= level and not locked then
                    notified.cashTier = level
                    print("[SN] Waiting for cash: need " .. tostring(tier.cost) .. ", have " .. tostring(data.Cash))
                end
                task.wait(0.5)
                continue
            end

            local ok, err = pcall(function()
                act:FireServer("upgrade", "Bench")
            end)
            if not ok then
                rejects += 1
                if rejects == 1 then
                    warn("[SN] Auto upgrade curl error: " .. tostring(err))
                end
                if rejects >= 5 then
                    warn("[SN] Auto upgrade curl stopped after repeated errors")
                    break
                end
                task.wait(1)
                continue
            end

            bought += 1
            rejects = 0
            notified.waitTier = nil
            print("[SN] Curl upgrade bought:", level - 1, "->", level, tier.name)

            local before = data.Bench
            local deadline = os.clock() + 3
            while active() and os.clock() < deadline do
                local fresh = State.data
                if typeof(fresh) == "table" and fresh.Bench ~= before then
                    break
                end
                task.wait(0.1)
            end

            local fresh = State.data
            if typeof(fresh) == "table" and fresh.Bench == before then
                if locked then
                    print("[SN] Server rejected locked tier " .. level .. " - lock is server-side")
                    task.wait(15)
                else
                    task.wait(2)
                end
            else
                task.wait(0.25)
            end
        end

        print("[SN] Auto upgrade curl loop ended; bought:", bought)
    end
})

Tab:CreateToggle({
    Name = "Auto Toss pass (free)",
    Default = false,
    Flag = "NativeAutoToss",
    Callback = function(on, active)
        if not on then
            print("[SN] Auto Toss pass: OFF")
            return
        end

        local function arm()
            local d = State.data
            if typeof(d) == "table" then
                d.AutoTossPass = 1
                d.AutoToss = true
            end
        end

        local conn = State.dataChanged:Connect(arm)
        arm()
        print("[SN] Auto Toss pass: unlocked (client gate)")

        while active() do
            arm()
            task.wait(2)
        end

        conn:Disconnect()
        local d = State.data
        if typeof(d) == "table" then
            d.AutoToss = false
            d.AutoTossPass = 0
        end
        print("[SN] Auto Toss pass loop ended")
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

        local clicked = {}
        local caught = 0

        local function clickAt(frame)
            local position = Vector2.new(0, 0)
            pcall(function()
                position = frame.AbsolutePosition + frame.AbsoluteSize / 2
            end)
            return {
                UserInputType = Enum.UserInputType.MouseButton1,
                UserInputState = Enum.UserInputState.Begin,
                Position = Vector3.new(position.X, position.Y, 0),
            }
        end

        local function claim(frame)
            if not frame:IsA("Frame") or not frame.Name:match("^Present%d+$") then
                return
            end
            if frame.Visible ~= true then
                clicked[frame] = nil
                return
            end
            if clicked[frame] then
                return
            end

            local button = frame:FindFirstChild("Button", true)
            if not button then
                return
            end

            local input = clickAt(frame)
            local ok = false
            pcall(function()
                for _, c in ipairs(getconnections(button.InputBegan)) do
                    if type(c.Function) == "function" and pcall(c.Function, input) then
                        ok = true
                        break
                    end
                end
            end)
            if not ok then
                ok = pcall(function()
                    firesignal(button.InputBegan, input)
                end)
            end
            if not ok then
                ok = pcall(function()
                    firesignal(button.MouseButton1Down)
                end)
            end
            if not ok then
                return
            end

            clicked[frame] = true
            caught += 1
            print("[SN] Pet Luck present caught:", caught)
        end

        print("[SN] Auto 2x Pet Luck: ON")

        while active() do
            for _, frame in ipairs(tossPresents:GetChildren()) do
                claim(frame)
            end
            task.wait(0.05)
        end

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

        local UserInputService = game:GetService("UserInputService")
        local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
        local realAct = Net.Act

        -- Layer 1: swallow the game's idle reports so the server never hops us
        local guard = setmetatable({}, {__index = realAct})
        guard.FireServer = function(self, cmd, ...)
            if cmd == "afk" or cmd == "afkHop" or cmd == "afkSave" then
                return
            end
            return realAct.FireServer(realAct, cmd, ...)
        end
        Net.Act = guard

        -- Layer 2: keep the client's own idle clock fresh with fake mouse movement
        local fakeInput = {
            UserInputType = Enum.UserInputType.MouseMovement,
            UserInputState = Enum.UserInputState.Change,
            Position = Vector3.new(0, 0, 0),
        }
        local ticks = 0
        local nudges = 0
        local idleConnection = player.Idled:Connect(function()
            if not active() then
                return
            end
            local ok = pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:MoveMouse(Vector2.new(0, 1))
                VirtualUser:ClickButton1(Vector2.new(0, 0))
            end)
            if ok then
                nudges += 1
            end
        end)

        print("[SN] Anti AFK: ON (idle reports blocked + input ticks)")

        while active() do
            task.wait(25)
            if not active() then
                break
            end
            local ok, err = pcall(function()
                for _, c in ipairs(getconnections(UserInputService.InputChanged)) do
                    if type(c.Function) == "function" then
                        c.Function(fakeInput)
                    end
                end
            end)
            if ok then
                ticks += 1
                print("[SN] Anti AFK tick:", ticks, "nudges:", nudges)
            else
                warn("[SN] Anti AFK tick failed: " .. tostring(err))
            end
        end

        Net.Act = realAct
        idleConnection:Disconnect()
        print("[SN] Anti AFK loop ended; ticks:", ticks, "nudges:", nudges)
    end
})
