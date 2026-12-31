local HttpService = game:GetService("HttpService")

local UpdateChecker = {
    Library = nil,

    Folder = "Obsidian",
    StateFile = "Obsidian/update-check.json",

    DefaultUrl = "https://raw.githubusercontent.com/white558/Obsidian/main/Library.lua",
    CacheTtl = 6 * 60 * 60,

    OptOut = false,
    AutoCheck = false,
    Checking = false,
    NotifiedVersion = nil,

    Cache = nil,
    LastResult = nil,

    SectionGroupbox = nil,
    StatusLabel = nil,
}

local function Trim(Text: string): string
    return (string.gsub(Text, "^%s*(.-)%s*$", "%1"))
end

local function SafeCall(Func: any, ...)
    if typeof(Func) ~= "function" then
        return
    end

    local Success, Result = pcall(Func, ...)
    if not Success then
        return nil
    end

    return Result
end

local function HasFileAccess(): boolean
    return typeof(isfile) == "function" and typeof(readfile) == "function" and typeof(writefile) == "function"
end

local function LooksLikeVersion(Value: any): boolean
    return typeof(Value) == "string"
        and #Value > 0
        and #Value <= 32
        and string.match(Value, "^[vV]?%d+[%w%.%-_]*$") ~= nil
end

local function CompareVersions(Left: string, Right: string): number?
    local function Parts(Version: string)
        local Clean = string.gsub(tostring(Version), "^[vV]", "")
        local Core = string.match(Clean, "^(%d+[%d%.]*)")
        if not Core then
            return nil
        end

        local Out = {}
        for Part in string.gmatch(Core, "[^%.]+") do
            local Number = tonumber(Part)
            if not Number then
                return nil
            end

            table.insert(Out, Number)
        end

        if #Out == 0 then
            return nil
        end

        return Out
    end

    local A = Parts(Left)
    local B = Parts(Right)
    if not A or not B then
        return nil
    end

    for Index = 1, math.max(#A, #B) do
        local X = A[Index] or 0
        local Y = B[Index] or 0
        if X > Y then
            return 1
        elseif X < Y then
            return -1
        end
    end

    return 0
end

local function ParseRemoteVersion(Content: string): string?
    if typeof(Content) ~= "string" or #Content == 0 then
        return nil
    end

    local Plain = Trim(Content)
    if LooksLikeVersion(Plain) then
        return Plain
    end

    local Padded = "\n" .. Content

    for _, Pattern in
        {
            '\n[ \t]*Version[ \t]*=[ \t]*(["\'])([^"\'\r\n]+)%1[ \t]*,?[ \t]*',
            '\n[ \t]*Library%.Version[ \t]*=[ \t]*(["\'])([^"\'\r\n]+)%1',
        }
    do
        for _, Match in string.gmatch(Padded, Pattern) do
            local Value = Trim(Match)
            if LooksLikeVersion(Value) then
                return Value
            end
        end
    end

    return nil
end

local function Fingerprint(Content: string): (number, number)
    local Length = #Content
    local Step = math.max(1, math.floor(Length / 8192))
    local Hash = 5381
    for Index = 1, Length, Step do
        Hash = (Hash * 33 + string.byte(Content, Index)) % 2147483647
    end

    return Length, Hash
end

function UpdateChecker:SetLibrary(Library: any)
    self.Library = Library

    if Library and Library.OnUnload then
        Library:OnUnload(function()
            self.Checking = false
        end)
    end

    if self.AutoCheck then
        task.defer(function()
            self:Check({ Silent = true })
        end)
    end

    return self
end

function UpdateChecker:GetCurrentVersion(): string
    local Library = self.Library
    if not Library then
        return "unknown"
    end

    if LooksLikeVersion(Library.Version) then
        return Library.Version
    end

    if typeof(Library.Version) == "number" then
        return tostring(Library.Version)
    end

    if typeof(Library.GetVersion) == "function" then
        local Success, Version = pcall(Library.GetVersion, Library)
        if Success and LooksLikeVersion(tostring(Version)) then
            return tostring(Version)
        end
    end

    return "unknown"
end

function UpdateChecker:SetEnabled(Enabled: boolean)
    self.OptOut = not Enabled

    if self.OptOut then
        self.NotifiedVersion = nil
    end

    self:SaveState()
end

function UpdateChecker:IsEnabled(): boolean
    return not self.OptOut
end

function UpdateChecker:SetUrl(Url: string)
    self.DefaultUrl = Url or self.DefaultUrl
end

function UpdateChecker:LoadState()
    if not HasFileAccess() then
        return
    end

    local Success, Content = pcall(readfile, self.StateFile)
    if not Success or typeof(Content) ~= "string" or #Content == 0 then
        return
    end

    local DecodedSuccess, Decoded = pcall(function()
        return HttpService:JSONDecode(Content)
    end)

    if not (DecodedSuccess and typeof(Decoded) == "table") then
        return
    end

    if typeof(Decoded.OptOut) == "boolean" then
        self.OptOut = Decoded.OptOut
    end

    if typeof(Decoded.AutoCheck) == "boolean" then
        self.AutoCheck = Decoded.AutoCheck
    end

    if typeof(Decoded.Cache) == "table" then
        self.Cache = Decoded.Cache
    end
end

function UpdateChecker:SaveState()
    if not HasFileAccess() then
        return
    end

    pcall(function()
        if typeof(isfolder) == "function" and typeof(makefolder) == "function" and not isfolder(self.Folder) then
            makefolder(self.Folder)
        end

        local Payload = {
            OptOut = self.OptOut,
            AutoCheck = self.AutoCheck,
            Cache = self.Cache,
        }
        writefile(self.StateFile, HttpService:JSONEncode(Payload))
    end)
end

function UpdateChecker:GetInfo()
    local Result = self.LastResult or self.Cache or {}
    return {
        Current = Result.Current or self:GetCurrentVersion(),
        Remote = Result.Remote,
        Outdated = Result.Outdated,
        Error = Result.Error,
        Url = Result.Url,
        CheckedAt = Result.CheckedAt,
        Length = Result.Length,
        Fingerprint = Result.Fingerprint,
        Checking = self.Checking,
    }
end

function UpdateChecker:Evaluate(Content: string, Url: string)
    local Current = self:GetCurrentVersion()
    local Remote = ParseRemoteVersion(Content)
    local Length, Hash = Fingerprint(Content)
    local Outdated

    if Remote and Current ~= "unknown" then
        local Compared = CompareVersions(Remote, Current)
        if Compared ~= nil then
            Outdated = Compared > 0
        end
    end

    return {
        Current = Current,
        Remote = Remote,
        Outdated = Outdated,
        CheckedAt = os.time(),
        Url = Url,
        Length = Length,
        Fingerprint = Hash,
    }
end

function UpdateChecker:Report(Result, Options)
    local Library = self.Library
    if not (Library and typeof(Library.Notify) == "function") then
        return
    end

    Options = Options or {}

    if Result.Error then
        if Options.NotifyOnError then
            pcall(function()
                Library:Notify({
                    Title = "Update check failed",
                    Description = tostring(Result.Error),
                    Icon = "triangle-alert",
                    Type = "Warning",
                    Time = 6,
                })
            end)
        end

        return
    end

    if Result.Outdated then
        if self.NotifiedVersion == Result.Remote and not Options.Force then
            return
        end

        self.NotifiedVersion = Result.Remote
        pcall(function()
            Library:Notify({
                Title = "Update available",
                Description = string.format("Obsidian %s -> %s", tostring(Result.Current), tostring(Result.Remote)),
                Icon = "download",
                Type = "Info",
                Time = 8,
            })
        end)
    elseif Result.Outdated == false and Options.NotifyWhenUpToDate then
        pcall(function()
            Library:Notify({
                Title = "Obsidian is up to date",
                Description = string.format("You are running v%s", tostring(Result.Current)),
                Icon = "check",
                Type = "Success",
                Time = 5,
            })
        end)
    end
end

function UpdateChecker:Check(Options)
    if not self.Library then
        return nil
    end

    Options = Options or {}

    if self.OptOut and not Options.IgnoreOptOut then
        return { Skipped = true, Reason = "opt-out" }
    end

    local Url = Options.Url or self.DefaultUrl
    local Ttl = tonumber(Options.CacheTtl) or self.CacheTtl
    local Now = os.time()

    if
        not Options.Force
        and typeof(self.Cache) == "table"
        and self.Cache.Url == Url
        and typeof(self.Cache.CheckedAt) == "number"
        and (Now - self.Cache.CheckedAt) < Ttl
    then
        self.LastResult = self.Cache
        if typeof(Options.Callback) == "function" then
            SafeCall(Options.Callback, self.Cache)
        end

        return self.Cache
    end

    if self.Checking then
        return { Pending = true, Url = Url }
    end

    self.Checking = true

    task.spawn(function()
        local Success, Content = pcall(function()
            return game:HttpGet(Url)
        end)

        self.Checking = false

        local Result
        if not Success or typeof(Content) ~= "string" then
            Result = {
                Current = self:GetCurrentVersion(),
                Url = Url,
                CheckedAt = os.time(),
                Error = tostring(Content or "request failed"),
            }
            self.LastResult = Result
        else
            Result = self:Evaluate(Content, Url)
            self.Cache = Result
            self.LastResult = Result
            self:SaveState()
        end

        if not Options.Silent then
            self:Report(Result, Options)
        end

        if typeof(Options.Callback) == "function" then
            SafeCall(Options.Callback, Result)
        end

        self:RefreshStatusLabel()
    end)

    return { Pending = true, Url = Url }
end

function UpdateChecker:GetStatusText(): string
    local Result = self.LastResult or self.Cache
    if not Result then
        return "Not checked yet."
    end

    if Result.Error then
        return "Check failed: " .. tostring(Result.Error)
    end

    if Result.Outdated == true then
        return string.format("Update available: %s -> %s", tostring(Result.Current), tostring(Result.Remote))
    elseif Result.Outdated == false then
        return string.format("Up to date (v%s).", tostring(Result.Current))
    end

    if Result.Remote then
        return string.format("Latest: %s (current: %s).", tostring(Result.Remote), tostring(Result.Current))
    end

    return "Could not check for updates."
end

function UpdateChecker:RefreshStatusLabel()
    if self.StatusLabel and not self.StatusLabel.Destroyed then
        pcall(function()
            self.StatusLabel:SetText(self:GetStatusText())
        end)
    end
end

function UpdateChecker:BuildSection(Tab)
    assert(self.Library, "Must set UpdateChecker.Library first!")
    assert(Tab, "UpdateChecker:BuildSection requires a tab")

    if not self.LoadedState then
        self:LoadState()
        self.LoadedState = true
    end

    local Groupbox = Tab:AddLeftGroupbox("Updates", "download")
    self.SectionGroupbox = Groupbox

    self.StatusLabel = Groupbox:AddLabel(self:GetStatusText())

    Groupbox:AddButton({
        Text = "Check for updates",
        Icon = "refresh-cw",
        Func = function()
            if self.StatusLabel and self.StatusLabel.SetText then
                self.StatusLabel:SetText("Checking...")
            end

            self:Check({
                Force = true,
                Callback = function()
                    self:RefreshStatusLabel()
                end,
            })
        end,
    })

    Groupbox:AddToggle("UpdateChecker_AutoCheck", {
        Text = "Check for updates on load",
        Default = self.AutoCheck,
        Callback = function(Value)
            self.AutoCheck = Value and true or false
            self:SaveState()
        end,
    })

    Groupbox:AddToggle("UpdateChecker_OptOut", {
        Text = "Disable update checks",
        Default = self.OptOut,
        Callback = function(Value)
            self:SetEnabled(not Value)
        end,
    })

    return Groupbox
end

UpdateChecker:LoadState()

getgenv().ObsidianUpdateChecker = UpdateChecker
return UpdateChecker
