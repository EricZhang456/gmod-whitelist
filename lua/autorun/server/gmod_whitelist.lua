local cvarEnabled = CreateConVar("gm_whitelist_enabled", "1", {FCVAR_DONTRECORD}, "Enables the whitelist plugin.", 0, 1)
local cvarKickMsg = CreateConVar("gm_whitelist_kick_msg", "", {FCVAR_DONTRECORD}, "Custom kick message for the whitelist message when client gets kicked")

local whitelistedSteamIds = {}

local function StringEmpty(s)
    return s == nil or s == ""
end

local function TrimString(s)
    return s:match( "^%s*(.-)%s*$" )
end

local function ParseConfig()
    if not file.IsDir("gmod-whitelist", "DATA") then
        file.CreateDir("gmod-whitelist")
    end
    local whitelistPath = "gmod-whitelist/whitelist.txt"
    if not file.Exists(whitelistPath, "DATA") then
        file.Write(whitelistPath, "")
    end
    local whitelistFile = file.Open(whitelistPath, "r", "DATA")
    if not whitelistFile then
        ErrorNoHaltWithStack("Cannot open whitelist file.");
        return
    end
    whitelistedSteamIds = {}
    while not whitelistFile:EndOfFile() do
        local line = TrimString(whitelistFile:ReadLine())
        if line:sub(1, 1) ~= "#" then
            table.insert(whitelistedSteamIds, line)
        end
    end
    whitelistFile:Close()
    ServerLog("Refreshed whitelisted users.\n")
end

local function IsSteamIdWhitelisted(str)
    for index, value in ipairs(whitelistedSteamIds) do
        if value == str then
            return true
        end
    end
    return false
end

concommand.Add("gm_whitelist_reload", function (ply, cmd, args, argStr)
    if SERVER then
        if not IsValid(ply) or ply:IsAdmin() then
            ParseConfig()
        end
    end
end, nil, "Reloads the whitelist")

hook.Add("Initialize", "GmodWhitelistInitCallback", function()
    ParseConfig()
end)

hook.Add("CheckPassword", "GmodWhitelistCheckPasswordCallback", function (steamID64, ipAddress, svPassword, clPassword, name)
    if not StringEmpty(svPassword) and svPassword ~= clPassword then
        return false, "#GameUI_ServerRejectBadPassword"
    end
    if cvarEnabled:GetBool() then
        if IsSteamIdWhitelisted(steamID64) then
            return true
        end
        local kickMsg = TrimString(cvarKickMsg:GetString())
        if StringEmpty(kickMsg) then
            kickMsg = "Client not whitelisted"
        end
        return false, kickMsg
    else
        return true
    end
end)
