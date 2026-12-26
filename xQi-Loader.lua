if not game:IsLoaded() then game.Loaded:Wait() end

local Config = {
    Website   = "https://obsessionhub.vercel.app",        -- key site, no trailing slash
    GetKeyURL = "https://obsessionhub.vercel.app/getkey",

    ScriptBase = "https://raw.githubusercontent.com/FvckJiro/MineCraft/refs/heads/main/src/",
    Discord   = "https://discord.gg/ZSzRAdpDNQ",          -- "" to hide the button
    Premium   = "https://discord.gg/ZSzRAdpDNQ",      -- "" to hide the button

    RememberKey = true,
    CloseAfterLoad = true,

    KickOnExpire = true,
    RecheckSeconds = 30, -- never checks faster than every 30 seconds

    Scripts = {
        { name = "SFA",   file = "SFA.lua",  requiresKey = false, placeIds = { 134649509355224, 10776692342 } },
        { name = "PD", placeIds = { 7336302630, 2862098693 },
            free = { name = "PD Freemium", file = "PD.lua",         requiresKey = false },
            paid = { name = "PD Premium",  file = "PD_Premium.lua", requiresKey = true },
        },
        { name = "APL", file = "APL.lua", requiresKey = false, placeIds = { 127888232241302, 10774764208 } },
        { name = "FSH",   file = "FSH.lua",   requiresKey = false, placeIds = { 5750914919, 16732694052 } },
        { name = "BB",  file = "BB.lua",  requiresKey = false, placeIds = { 13772394625, 4777817887 } },
        { name = "SAPP", file = "SAPP.lua", requiresKey = false, placeIds = { 135402322419238, 10769563057 } },
        { name = "DG",   file = "DG.lua",   requiresKey = false, placeIds = { 94217045453265, 9051406594 } },
        { name = "MM2",  file = "MM2.lua",  requiresKey = false, placeIds = { 142823291, 66654135 } },
        { name = "SAE",  file = "SAE.lua",  requiresKey = false, placeIds = { 107778070777162, 10563114921 } },
        { name = "SF",   file = "SF.lua",   requiresKey = false, placeIds = { 109020905733214, 9187332740 } },
        { name = "RAP",  file = "RAP.lua",  requiresKey = false, placeIds = { 124216119978534, 10035204815 } },
        { name = "DF",   file = "DF.lua",   requiresKey = false, placeIds = { 132239307080610, 10526853622 } },
        { name = "GF",   file = "GF.lua",   requiresKey = false, placeIds = { 75687962646869, 10766957927 } },
        { name = "GB",   file = "GB.lua",   requiresKey = false, placeIds = { 137629355240872, 10768652372 } },
        { name = "VS",   file = "VS.lua",   requiresKey = false, placeIds = { 100283815455755, 9224753153 } },
        { name = "LTF",  file = "LTF.lua",  requiresKey = false, placeIds = { 118805555015549, 10684750879 } },
        { name = "AH",   file = "AH.lua",   requiresKey = false, placeIds = { 10148749921, 78515283254292 } },
        { name = "BFE",  file = "BFE.lua",  requiresKey = false, placeIds = { 74023858073178, 10766620257 } },
        { name = "IV",   file = "IV.lua",   requiresKey = false, placeIds = { 8356562067 } },
        { name = "RASM", file = "RASM.lua", requiresKey = false, placeIds = { 115068315659966, 10765938934 } },
        { name = "TFFA", file = "TFFA.lua", requiresKey = false, placeIds = { 120219252362013 } },
    },
}

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer

local function notify(title, text, duration)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = title, Text = text, Duration = duration or 4,
        })
    end)
end

--========================[ key system ]========================--
local KEY_PATTERN = "^%u%u%u+%-%w%w%w%w%-%w%w%w%w%-%w%w%w%w$"
local KEY_FILE = "xQi/key.txt"
local OLD_KEY_FILE = "ObsessionHub_key.txt" -- read so existing users keep their key

local requestFn = (syn and syn.request)
    or (http and http.request)
    or http_request
    or (fluxus and fluxus.request)
    or request

local setClip = setclipboard or toclipboard or (syn and syn.write_clipboard)

local function getHWID()
    local ok, id = pcall(function() if gethwid then return gethwid() end end)
    if ok and id and #tostring(id) >= 4 then return tostring(id) end
    ok, id = pcall(function() return game:GetService("RbxAnalyticsService"):GetClientId() end)
    if ok and id and #tostring(id) >= 4 then return tostring(id) end
    return "UID-" .. tostring(LocalPlayer and LocalPlayer.UserId or "0")
end

local function saveKey(key)
    if not (Config.RememberKey and writefile) then return end
    pcall(function()
        if makefolder and isfolder and not isfolder("xQi") then makefolder("xQi") end
        writefile(KEY_FILE, key)
    end)
end

local function loadSavedKey()
    if not (Config.RememberKey and isfile and readfile) then return "" end
    for _, path in ipairs({ KEY_FILE, OLD_KEY_FILE }) do
        local ok, value = pcall(function() return isfile(path) and readfile(path) end)
        if ok and type(value) == "string" and value ~= "" then return value end
    end
    return ""
end

local REASONS = {
    hwid_mismatch = "Key is locked to another device",
    blacklisted = "This device is blacklisted",
    invalid_or_expired = "Key is invalid or expired",
    bad_request = "Wrong key format",
}

-- returns ok, reason, transient (transient = the server gave no verdict), secondsLeft (ok only, nil = lifetime)
local function verifyKey(key)
    key = tostring(key or ""):gsub("%s+", ""):upper()
    if not key:match(KEY_PATTERN) then return false, "Wrong key format" end
    if not requestFn then return false, "Your executor has no HTTP request function", true end

    local ok, response = pcall(requestFn, {
        Url = Config.Website .. "/check-key",
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode({ key = key, hwid = getHWID() }),
    })
    if not ok or not response then return false, "Can't reach the server", true end

    local status = response.StatusCode
    if status and (status < 200 or status >= 300) then
        return false, "Server error (" .. tostring(status) .. ")", true
    end

    local decoded, data = pcall(HttpService.JSONDecode, HttpService, response.Body)
    if not decoded or type(data) ~= "table" then return false, "Bad server response", true end
    if data.valid then return true, nil, nil, tonumber(data.left) end -- 4th value: seconds left, nil = lifetime
    return false, REASONS[data.reason] or "Key is invalid or expired"
end

local keyWatchStarted = false
local function startKeyWatch(key, secondsLeft)
    if not Config.KickOnExpire or keyWatchStarted then return end
    keyWatchStarted = true
    local interval = math.max(30, Config.RecheckSeconds or 180)

    local function kick(text)
        pcall(function() LocalPlayer:Kick("\n[xQi]\n" .. text .. "\nGet a new key to keep playing.") end)
    end

    task.spawn(function()
        local untilCheck = interval  -- server recheck catches revokes
        local untilExpiry = secondsLeft -- exact expiry timer, nil = lifetime key
        while true do
            local step = untilCheck
            if untilExpiry and untilExpiry < step then step = untilExpiry end
            local waited = task.wait(math.max(step, 0.1))
            untilCheck = untilCheck - waited
            if untilExpiry then untilExpiry = untilExpiry - waited end

            if untilExpiry and untilExpiry <= 0 then
                kick("Your key has expired.")
                break
            end
            if untilCheck <= 0 then
                local ok, _, transient, left = verifyKey(key)
                -- kick only on a clear rejection, never because of a network problem
                if not ok and not transient then
                    kick("Your key expired or is no longer valid.")
                    break
                end
                if ok then untilExpiry = left end -- resync with the server clock
                untilCheck = interval
            end
        end
    end)
end

--========================[ game list ]========================--
local function scriptUrl(entry)
    if entry.url and entry.url ~= "" then return entry.url end
    return (Config.ScriptBase or "") .. (entry.file or "")
end

local function looksLikeHttpError(body)
    local head = body:sub(1, 64):lower()
    return head:match("^%s*404") ~= nil
        or head:match("^%s*400") ~= nil
        or head:find("not found", 1, true) ~= nil
        or head:match("^%s*<!doctype") ~= nil
        or head:match("^%s*<html") ~= nil
end

local function candidateUrls(entry)
    local urls = { scriptUrl(entry) }
    if not (entry.url and entry.url ~= "") then
        local base = Config.ScriptBase or ""
        local file = entry.file or ""
        -- fallback: same repo without refs/heads, then the master branch
        local alt1 = base:gsub("/refs/heads/", "/")
        local alt2 = alt1:gsub("/main/", "/master/")
        for _, b in ipairs({ alt1, alt2 }) do
            local u = b .. file
            if u ~= urls[1] and u ~= urls[#urls] then table.insert(urls, u) end
        end
    end
    return urls
end

local function loadScript(entry)
    local source, lastErr
    for _, url in ipairs(candidateUrls(entry)) do
        local ok, body = pcall(function() return game:HttpGet(url, true) end)
        if ok and type(body) == "string" and #body > 0 and not looksLikeHttpError(body) then
            source = body
            break
        end
        lastErr = ok and "404 / not found at " .. url or tostring(body)
    end
    if not source then
        notify("xQi", "Couldn't download " .. entry.name .. " (file missing on GitHub)", 6)
        warn("[xQi] download failed for " .. entry.name .. ": " .. tostring(lastErr))
        return false
    end
    local fn, err = loadstring(source, "=" .. entry.name)
    if not fn then
        notify("xQi", "Script error: " .. tostring(err), 6)
        return false
    end
    task.spawn(fn)
    return true
end

-- matches the Place ID or the Universe ID
local function detectScript()
    local universal
    for _, entry in ipairs(Config.Scripts) do
        if entry.universal then universal = universal or entry end
        for _, id in ipairs(entry.placeIds or {}) do
            local n = tonumber(id)
            if n and (n == game.PlaceId or n == game.GameId) then return entry end
        end
    end
    return universal
end

local detected = detectScript()

local function markVerified()
    -- the game scripts may read this flag, so the name is unchanged
    if getgenv then pcall(function() getgenv().ObsessionVerified = true end) end
end

--========================[ no-window fast path ]========================--
-- entries with free/paid always open the window so the user can pick
local choices = detected and detected.free and detected.paid and detected or nil

if detected and not choices then
    if not detected.requiresKey then
        notify("xQi", "Loading " .. detected.name .. "...")
        loadScript(detected)
        return
    end
    local saved = loadSavedKey()
    if saved ~= "" then
        local savedOk, _, _, savedLeft = verifyKey(saved)
        if savedOk then
            markVerified()
            notify("xQi", "Key verified - loading " .. detected.name)
            if loadScript(detected) then startKeyWatch(saved, savedLeft) end
            return
        end
    end
end

--========================[ window ]========================--
if getgenv and getgenv().xQiLoaderClose then pcall(getgenv().xQiLoaderClose) end

local rgb, dim2, dim, vec2 = Color3.fromRGB, UDim2.new, UDim.new, Vector2.new

local ACCENT = rgb(255, 40, 55)
local TEXT, MUTED = rgb(245, 245, 245), rgb(110, 110, 116)
local GOOD, BAD = rgb(70, 200, 120), rgb(255, 92, 106)

local UI_FAMILY = "rbxasset://fonts/families/TitilliumWeb.json"
local FONT = Font.new(UI_FAMILY, Enum.FontWeight.SemiBold, Enum.FontStyle.Normal)
local FONT_SMALL = Font.new(UI_FAMILY, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
local FONT_LOGO = Font.new("rbxasset://fonts/families/Michroma.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)

local WIDTH, HEIGHT = 600, 390
local connections = {}
local closed = false

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

local function create(class, props)
    local instance = Instance.new(class)
    local parent = props.Parent
    props.Parent = nil
    for key, value in pairs(props) do instance[key] = value end
    instance.Parent = parent
    return instance
end

local function tween(instance, props, time)
    TweenService:Create(instance, TweenInfo.new(time or 0.2, Enum.EasingStyle.Quad), props):Play()
end

local function frame(parent, position, size, color, radius)
    local f = create("Frame", {
        Parent = parent, Position = position, Size = size,
        BackgroundColor3 = color, BorderSizePixel = 0,
    })
    if radius then create("UICorner", { Parent = f, CornerRadius = dim(0, radius) }) end
    return f
end

local function label(parent, position, size, text, textSize, color, font)
    return create("TextLabel", {
        Parent = parent, Position = position, Size = size, Text = text,
        TextSize = textSize, TextColor3 = color or TEXT, FontFace = font or FONT,
        BackgroundTransparency = 1, BorderSizePixel = 0,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    })
end

local function button(parent, position, size, text, primary)
    local idle = primary and rgb(150, 26, 40) or rgb(33, 33, 35)
    local hover = primary and rgb(180, 32, 48) or rgb(44, 44, 49)
    local b = create("TextButton", {
        Parent = parent, Position = position, Size = size, Text = text,
        TextSize = 15, TextColor3 = TEXT, FontFace = FONT, AutoButtonColor = false,
        BackgroundColor3 = idle, BorderSizePixel = 0,
    })
    create("UICorner", { Parent = b, CornerRadius = dim(0, 6) })
    connect(b.MouseEnter, function() tween(b, { BackgroundColor3 = hover }, 0.15) end)
    connect(b.MouseLeave, function() tween(b, { BackgroundColor3 = idle }, 0.15) end)
    return b
end

local ok, hidden = pcall(function() return gethui and gethui() end)
local root = create("ScreenGui", {
    Parent = (ok and hidden) or CoreGui,
    Name = "\0",
    DisplayOrder = 999,
    IgnoreGuiInset = true,
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local main = frame(root, dim2(0.5, 0, 0.5, 0), dim2(0, WIDTH, 0, HEIGHT), rgb(14, 14, 16), 10)
main.AnchorPoint = vec2(0.5, 0.5)
main.Active = true
create("UIStroke", { Parent = main, Color = rgb(23, 23, 29) })
local scale = create("UIScale", { Parent = main })

local function close()
    if closed then return end
    closed = true
    for _, connection in ipairs(connections) do connection:Disconnect() end
    root:Destroy()
    if getgenv then getgenv().xQiLoaderClose = nil end
end
if getgenv then getgenv().xQiLoaderClose = close end

-- sidebar
frame(main, dim2(0, 180, 0, 0), dim2(0, 1, 1, -25), rgb(21, 21, 23))

local logo = label(main, dim2(0, 0, 0, 8), dim2(0, 180, 0, 50), 'xQ<font color="rgb(255, 255, 255)">i</font>', 28, ACCENT, FONT_LOGO)
logo.RichText = true
logo.TextXAlignment = Enum.TextXAlignment.Center
create("UIGradient", { Parent = logo, Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(165, 165, 165)) })
create("UIStroke", { Parent = logo, Color = ACCENT, Thickness = 1.5, Transparency = 0.7 })

local line = frame(main, dim2(0, 25, 0, 62), dim2(0, 130, 0, 2), ACCENT)
create("UIGradient", {
    Parent = line,
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1, 1),
    }),
})

local gameCard = frame(main, dim2(0, 10, 0, 76), dim2(0, 160, 0, 62), rgb(29, 29, 29), 7)
local gameIcon = create("ImageLabel", {
    Parent = gameCard, Position = dim2(0, 8, 0, 9), Size = dim2(0, 44, 0, 44),
    BackgroundColor3 = rgb(40, 40, 45), BorderSizePixel = 0,
    Image = "rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=150&h=150",
})
create("UICorner", { Parent = gameIcon, CornerRadius = dim(0, 6) })
local gameName = label(gameCard, dim2(0, 60, 0, 8), dim2(1, -66, 0, 30), "Game " .. tostring(game.PlaceId), 14)
gameName.TextWrapped = true
label(gameCard, dim2(0, 60, 0, 40), dim2(1, -66, 0, 15),
    detected and "Supported" or "Not in our list", 13, detected and GOOD or MUTED, FONT_SMALL)

task.spawn(function()
    local success, info = pcall(function()
        return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
    end)
    if success and info and info.Name and not closed then
        -- drop [tags], (tags) and emojis the font cannot draw
        local name = info.Name:gsub("%b[]", ""):gsub("%b()", ""):gsub("[\128-\255]+", "")
        name = name:gsub("^[%s%p]+", ""):gsub("%s+", " ")
        gameName.Text = name ~= "" and name or info.Name
    end
end)

local executor = "Unknown"
pcall(function()
    if identifyexecutor then executor = identifyexecutor() or executor
    elseif getexecutorname then executor = getexecutorname() or executor end
end)

label(main, dim2(0, 16, 0, 150), dim2(0, 150, 0, 14), "EXECUTOR", 12, MUTED)
label(main, dim2(0, 16, 0, 166), dim2(0, 150, 0, 18), tostring(executor), 15)
label(main, dim2(0, 16, 0, 194), dim2(0, 150, 0, 14), "STATUS", 12, MUTED)
local statusLabel = label(main, dim2(0, 16, 0, 210), dim2(0, 150, 0, 18), "", 15)

local function setStatus(text, color)
    statusLabel.Text = text
    statusLabel.TextColor3 = color
end

if not detected then setStatus("Game not supported", BAD)
elseif choices then setStatus("Choose a version", MUTED)
else setStatus("Key required", BAD) end

-- top bar
frame(main, dim2(0, 181, 0, 55), dim2(1, -181, 0, 1), rgb(21, 21, 23))
local tab = frame(main, dim2(0, 188, 0, 8), dim2(0, 112, 0, 39), rgb(25, 25, 29), 7)
tab.ClipsDescendants = true
local tabText = label(tab, dim2(0, 0, 0, 0), dim2(1, 0, 1, 0), "Key System", 16)
tabText.TextXAlignment = Enum.TextXAlignment.Center
frame(tab, dim2(0, 12, 1, -2), dim2(1, -24, 0, 6), ACCENT, 999)

local closeButton = button(main, dim2(1, -42, 0, 14), dim2(0, 28, 0, 28), "X")
connect(closeButton.MouseButton1Click, close)

-- key section
local outline = frame(main, dim2(0, 192, 0, 66), dim2(1, -204, 1, -101), rgb(25, 25, 29), 7)
local inline = frame(outline, dim2(0, 1, 0, 1), dim2(1, -2, 1, -2), rgb(22, 22, 24), 7)
local header = frame(inline, dim2(0, 0, 0, 0), dim2(1, 0, 0, 35), rgb(19, 19, 21), 7)
create("ImageLabel", {
    Parent = header, Position = dim2(0, 10, 0, 7), Size = dim2(0, 22, 0, 22),
    BackgroundTransparency = 1, ImageColor3 = ACCENT,
    Image = "http://www.roblox.com/asset/?id=6022668898",
})
label(header, dim2(0, 40, 0, 0), dim2(1, -50, 1, 0), "License Key", 16)
frame(header, dim2(0, 0, 1, -1), dim2(1, 0, 0, 1), rgb(36, 36, 37))

local keyBox = create("TextBox", {
    Parent = inline, Position = dim2(0, 12, 0, 49), Size = dim2(1, -24, 0, 36),
    BackgroundColor3 = rgb(33, 33, 35), BorderSizePixel = 0,
    FontFace = FONT, TextSize = 15, TextColor3 = TEXT, ClearTextOnFocus = false,
    PlaceholderText = "Paste your key here", PlaceholderColor3 = rgb(86, 86, 87),
    Text = loadSavedKey(), TextTruncate = Enum.TextTruncate.AtEnd,
})
create("UICorner", { Parent = keyBox, CornerRadius = dim(0, 6) })

local submitButton = button(inline, dim2(0, 12, 0, 95), dim2(0.5, -15, 0, 34), "Submit", true)
local getKeyButton = button(inline, dim2(0.5, 3, 0, 95), dim2(0.5, -15, 0, 34), "Get a key")

local premiumButton
if Config.Premium ~= "" then
    premiumButton = button(inline, dim2(0, 12, 0, 137), dim2(1, -24, 0, 34), "Buy Premium")
end

local message = label(inline, dim2(0, 12, 0, 179), dim2(1, -24, 0, 36), "", 14, MUTED, FONT_SMALL)
message.TextWrapped = true

if Config.RememberKey and writefile then
    label(inline, dim2(0, 12, 1, -28), dim2(1, -24, 0, 16),
        "Your key is saved, you only enter it once", 13, MUTED, FONT_SMALL)
end

local function say(text, color)
    message.Text = text
    message.TextColor3 = color or MUTED
end

-- links
local linkY = HEIGHT - 25 - 40
local hasDiscord = Config.Discord ~= ""
local discordButton
if hasDiscord then
    discordButton = button(main, dim2(0, 10, 0, linkY - 38), dim2(0, 160, 0, 32), "Discord")
end
local websiteButton = button(main, dim2(0, 10, 0, linkY), dim2(0, 160, 0, 32), "Website")

-- footer
local info = frame(main, dim2(0, 0, 1, -25), dim2(1, 0, 0, 25), rgb(23, 23, 25), 10)
frame(info, dim2(0, 0, 0, 0), dim2(1, 0, 0, 8), rgb(23, 23, 25))
label(info, dim2(0, 10, 0, 3), dim2(0.5, 0, 0, 18), "xQi", 14, rgb(72, 72, 73))
local member = label(info, dim2(0.5, -10, 0, 3), dim2(0.5, 0, 0, 18),
    '<font color="rgb(72, 72, 73)">Member, </font>xqi', 14, ACCENT)
member.RichText = true
member.TextXAlignment = Enum.TextXAlignment.Right

-- actions
local function copy(text, done)
    if setClip and pcall(setClip, text) then
        say(done, GOOD)
    else
        say("Copy this link: " .. text, TEXT)
    end
end

connect(getKeyButton.MouseButton1Click, function()
    copy(Config.GetKeyURL, "Key link copied - paste it in your browser")
end)
connect(websiteButton.MouseButton1Click, function()
    copy(Config.Website, "Website link copied")
end)
if discordButton then
    connect(discordButton.MouseButton1Click, function() copy(Config.Discord, "Discord link copied") end)
end
if premiumButton then
    connect(premiumButton.MouseButton1Click, function() copy(Config.Premium, "Premium link copied") end)
end

local busy = false
local function submit()
    if busy or closed then return end
    local key = tostring(keyBox.Text or ""):gsub("%s+", ""):upper()
    if key == "" then return say("Paste your key first", BAD) end

    busy = true
    submitButton.Text = "Checking..."
    say("Checking your key...")

    local valid, reason, transient, secondsLeft = verifyKey(key)
    if closed then return end
    submitButton.Text = "Submit"

    if not valid then
        busy = false
        say(reason, BAD)
        setStatus(transient and "Check failed" or "Invalid key", BAD)
        return
    end

    saveKey(key)
    markVerified()
    setStatus("Verified", GOOD)
    if not detected then
        busy = false
        return say("Key is valid, but this game isn't supported yet", GOOD)
    end

    say("Key verified! Loading " .. gameName.Text .. "...", GOOD)
    if loadScript(detected) then
        -- stays busy so the script cannot be loaded twice
        if detected.requiresKey then startKeyWatch(key, secondsLeft) end
        if Config.CloseAfterLoad then task.delay(0.6, close) end
    else
        busy = false
        say("Couldn't load the script - try again", BAD)
    end
end

if choices then
    outline.Visible = false

    local picker = frame(main, outline.Position, outline.Size, rgb(25, 25, 29), 7)
    local panel = frame(picker, dim2(0, 1, 0, 1), dim2(1, -2, 1, -2), rgb(22, 22, 24), 7)
    label(panel, dim2(0, 12, 0, 8), dim2(1, -24, 0, 20), "Choose your version", 16)

    local freeButton = button(panel, dim2(0, 12, 0, 45), dim2(1, -24, 0, 80), "Freemium\nNo key needed")
    local paidButton = button(panel, dim2(0, 12, 0, 137), dim2(1, -24, 0, 80), "Premium\nLicense key required", true)
    local pickerMessage = label(panel, dim2(0, 12, 0, 229), dim2(1, -24, 0, 36), "", 14, MUTED, FONT_SMALL)
    pickerMessage.TextWrapped = true

    local backButton = button(header, dim2(1, -70, 0, 5), dim2(0, 62, 0, 25), "Back")

    -- paid keys are bought, so the /getkey link is not offered here
    getKeyButton.Visible = false
    submitButton.Size = dim2(1, -24, 0, 34)

    connect(freeButton.MouseButton1Click, function()
        if busy or closed then return end
        busy = true
        pickerMessage.Text = "Loading " .. choices.free.name .. "..."
        pickerMessage.TextColor3 = MUTED
        if loadScript(choices.free) then
            if Config.CloseAfterLoad then task.delay(0.6, close) end
        else
            busy = false
            pickerMessage.Text = "Couldn't load the script - try again"
            pickerMessage.TextColor3 = BAD
        end
    end)

    connect(paidButton.MouseButton1Click, function()
        if busy or closed then return end
        detected = choices.paid
        picker.Visible = false
        outline.Visible = true
        setStatus("Key required", BAD)
        if keyBox.Text ~= "" then submit() end -- saved key: verify right away
    end)

    connect(backButton.MouseButton1Click, function()
        if busy or closed then return end
        detected = choices
        outline.Visible = false
        picker.Visible = true
        say("")
        setStatus("Choose a version", MUTED)
    end)
end

connect(submitButton.MouseButton1Click, submit)
connect(keyBox.FocusLost, function(enter) if enter then submit() end end)

-- drag with mouse or finger
local active, dragStart, startPosition
connect(main.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        active, dragStart, startPosition = input, input.Position, main.Position
    end
end)
connect(UserInputService.InputChanged, function(input)
    if not active then return end
    local matches
    if active.UserInputType == Enum.UserInputType.Touch then
        matches = input == active
    else
        matches = input.UserInputType == Enum.UserInputType.MouseMovement
    end
    if matches then
        local delta = input.Position - dragStart
        main.Position = dim2(startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end)
connect(UserInputService.InputEnded, function(input)
    if input == active or (active and input.UserInputType == Enum.UserInputType.MouseButton1) then
        active = nil
    end
end)

-- fit the screen, then pop in
local camera = workspace.CurrentCamera
local function fittedScale()
    local screen = camera.ViewportSize
    return math.min(1.2, (screen.X - 24) / WIDTH, (screen.Y - 24) / HEIGHT)
end
connect(camera:GetPropertyChangedSignal("ViewportSize"), function() scale.Scale = fittedScale() end)
scale.Scale = fittedScale() * 0.92
tween(scale, { Scale = fittedScale() })
