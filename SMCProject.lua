local SN = loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
