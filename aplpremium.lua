local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local LocalPlayer = Players.LocalPlayer

local AnalyticsUrl = "https://isnowanalytics.onrender.com/api/heartbeat"
local Session = HttpService:GenerateGUID(false):gsub("-", "")
local ScriptName = "apl-premium"
local Stopped = false

local function PingAnalytics()
    local ok, body = pcall(function()
        local query = "?script=" .. HttpService:UrlEncode(ScriptName)
            .. "&session=" .. HttpService:UrlEncode(Session)
            .. "&userId=" .. HttpService:UrlEncode(tostring(LocalPlayer.UserId))
            .. "&username=" .. HttpService:UrlEncode(LocalPlayer.Name)
            .. "&placeId=" .. HttpService:UrlEncode(tostring(game.PlaceId))
            .. "&jobId=" .. HttpService:UrlEncode(tostring(game.JobId or ""))
        return game:HttpGet(AnalyticsUrl .. query)
    end)
    if not ok or type(body) ~= "string" then
        return true
    end

    local decoded, result = pcall(function()
        return HttpService:JSONDecode(body)
    end)
    if decoded and type(result) == "table" and (result.banned or result.kick) then
        Stopped = true
        pcall(function()
            LocalPlayer:Kick(tostring(result.reason or "Access revoked"))
        end)
        return false
    end
    return true
end

if not PingAnalytics() then
    return
end

task.spawn(function()
    while not Stopped do
        task.wait(30)
        if not Stopped then
            PingAnalytics()
        end
    end
end)

local Loader = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/IsnowDev7/IsnowDev/refs/heads/main/aplpremium.lua"))()'
local Queued = false
local Retrying = false

local function ExecuteLoader()
    pcall(function()
        local Source = game:HttpGet("https://noxenauth.cloud/raw/nx_tpqfyf1oa5")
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
