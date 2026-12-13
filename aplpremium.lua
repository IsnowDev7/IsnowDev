local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local LocalPlayer = Players.LocalPlayer

local AnalyticsUrl = "https://isnowanalytics.onrender.com/api/heartbeat"
local Session = HttpService:GenerateGUID(false):gsub("-", "")
local ScriptName = "apl-premium"

local function PingAnalytics()
    pcall(function()
        game:HttpGet(AnalyticsUrl .. "?script=" .. ScriptName .. "&session=" .. Session)
    end)
end

PingAnalytics()
task.spawn(function()
    while task.wait(30) do
        PingAnalytics()
    end
end)

local Loader = 'loadstring(game:HttpGet("https://noxenauth.cloud/raw/nx_2l6t88ohlx"))()'
local Queued = false
local Retrying = false

local function ExecuteLoader()
    pcall(function()
        local Source = game:HttpGet("https://noxenauth.cloud/raw/nx_2l6t88ohlx")
        local Script = loadstring(Source)
        if type(Script) == "function" then
            Script()
        end
    end)
end

local function QueueLoader()
    if Queued then
        return
    end

    local Queue = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)

    if type(Queue) == "function" then
        Queued = true
        pcall(Queue, Loader)
    end
end

local function Reconnect()
    if Retrying then
        return
    end

    Retrying = true
    QueueLoader()

    task.delay(3, function()
        Retrying = false
        pcall(function()
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
    end)
end

QueueLoader()
task.spawn(ExecuteLoader)

LocalPlayer.OnTeleport:Connect(function(State)
    if State == Enum.TeleportState.Started or State == Enum.TeleportState.InProgress then
        QueueLoader()
    end
end)

TeleportService.TeleportInitFailed:Connect(function(Player, Result)
    if Player == LocalPlayer then
        task.delay(2, Reconnect)
    end
end)

pcall(function()
    game:GetService("CoreGui").DescendantAdded:Connect(function(Object)
        if Object:IsA("TextLabel") and string.find(Object.Text:lower(), "disconnected", 1, true) then
            Reconnect()
        end
    end)
end)
