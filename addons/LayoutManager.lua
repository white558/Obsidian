local cloneref = (cloneref or clonereference or function(instance: any)
    return instance
end)

local HttpService = cloneref(game:GetService("HttpService"))

local _isfile = type(isfile) == "function" and isfile or nil
local _isfolder = type(isfolder) == "function" and isfolder or nil
local _makefolder = type(makefolder) == "function" and makefolder or nil
local _readfile = type(readfile) == "function" and readfile or nil
local _writefile = type(writefile) == "function" and writefile or nil
local _delfile = type(delfile) == "function" and delfile or nil
local _listfiles = type(listfiles) == "function" and listfiles or nil

local PresetAliases = {
    lefthalf = "LeftHalf",
    left = "LeftHalf",
    righthalf = "RightHalf",
    right = "RightHalf",
    tophalf = "TopHalf",
    top = "TopHalf",
    bottomhalf = "BottomHalf",
    bottom = "BottomHalf",
    centered = "Centered",
    center = "Centered",
    centre = "Centered",
    maximized = "Maximized",
    maximize = "Maximized",
    max = "Maximized",
    full = "Maximized",
    fullscreen = "Maximized",
    topleft = "TopLeft",
    topright = "TopRight",
    bottomleft = "BottomLeft",
    bottomright = "BottomRight",
}

local function SanitizeName(Name)
    if type(Name) ~= "string" then
        return nil
    end

    Name = Name:gsub("^%s+", ""):gsub("%s+$", "")
    Name = Name:gsub('[<>:"/\\|%?%*]', "_")

    if Name == "" or Name == "." or Name == ".." then
        return nil
    end

    return Name
end

local function FileExists(Path)
    if not _isfile then
        return false
    end

    local ok, res = pcall(_isfile, Path)
    return ok and res == true
end

local function EncodeUDim2(Value)
    if typeof(Value) ~= "UDim2" then
        return nil
    end

    return {
        SX = Value.X.Scale,
        OX = Value.X.Offset,
        SY = Value.Y.Scale,
        OY = Value.Y.Offset,
    }
end

local function DecodeUDim2(Data)
    if type(Data) ~= "table" then
        return nil
    end

    return UDim2.new(
        tonumber(Data.SX) or 0,
        tonumber(Data.OX) or 0,
        tonumber(Data.SY) or 0,
        tonumber(Data.OY) or 0
    )
end

local function EffectiveOffset(Axis, Total)
    if Axis.Scale ~= 0 then
        return math.floor(Axis.Scale * Total) + Axis.Offset
    end

    return Axis.Offset
end

local LayoutManager = {
    Folder = "Obsidian/layouts",
    Library = nil,
    Active = nil,
    Selected = nil,
    RestoreTabs = true,
    Margin = 12,
    Gap = 8,
    Reserve = 64,
    Primary = nil,
    Windows = {},
    WindowOrder = {},
    Layouts = {},
    LayoutNames = {},
    PersistName = "last",
    PersistenceEnabled = false,
    UnloadHooked = false,
    OptionIndex = "LayoutManager_ActiveLayout",
    PresetNames = {
        "LeftHalf",
        "RightHalf",
        "TopHalf",
        "BottomHalf",
        "Centered",
        "Maximized",
        "TopLeft",
        "TopRight",
        "BottomLeft",
        "BottomRight",
    },
    PresetLabels = {
        LeftHalf = "Left half",
        RightHalf = "Right half",
        TopHalf = "Top half",
        BottomHalf = "Bottom half",
        Centered = "Centered",
        Maximized = "Maximized",
        TopLeft = "Top left",
        TopRight = "Top right",
        BottomLeft = "Bottom left",
        BottomRight = "Bottom right",
    },
}

do
    function LayoutManager:SetLibrary(LibraryTable)
        self.Library = LibraryTable
        return self
    end

    function LayoutManager:SetWindow(Window)
        self.Window = Window
        return self
    end

    function LayoutManager:SetFolder(Folder)
        if type(Folder) == "string" and Folder ~= "" then
            self.Folder = Folder:gsub("\\", "/"):gsub("/+$", "")
            self.Layouts = {}
            self.LayoutNames = {}
        end

        self:BuildFolderTree()
        return self
    end

    function LayoutManager:GetPath(Name)
        return self.Folder .. "/" .. Name .. ".json"
    end

    function LayoutManager:BuildFolderTree()
        if not _makefolder or not _isfolder then
            return false
        end

        local current = ""
        for Part in string.gmatch(self.Folder, "[^/\\]+") do
            current = current == "" and Part or (current .. "/" .. Part)

            local ok, res = pcall(_isfolder, current)
            if not (ok and res == true) then
                pcall(_makefolder, current)
            end
        end

        return true
    end

    function LayoutManager:Notify(Title, Description, Icon)
        local Lib = self.Library
        if Lib and type(Lib.Notify) == "function" then
            pcall(Lib.Notify, Lib, {
                Title = Title or "LayoutManager",
                Description = Description or "",
                Icon = Icon or "layout-dashboard",
                Time = 3,
            })
        end
    end

    --// Windows \\--
    function LayoutManager:GetWindow()
        if self.Window then
            return self.Window
        end

        local Lib = self.Library
        if Lib and type(Lib.Window) == "table" then
            return Lib.Window
        end

        return nil
    end

    function LayoutManager:RegisterWindow(Name, Window)
        Window = Window or self:GetWindow()
        if type(Window) ~= "table" then
            return nil
        end

        local key = SanitizeName(Name) or ("Window" .. tostring(#self.WindowOrder + 1))
        self.Windows[key] = Window

        if not table.find(self.WindowOrder, key) then
            table.insert(self.WindowOrder, key)
        end

        if not self.Primary or not self.Windows[self.Primary] then
            self.Primary = key
        end

        return key
    end

    function LayoutManager:UnregisterWindow(Name)
        local key = SanitizeName(Name)
        if not key or not self.Windows[key] then
            return false
        end

        self.Windows[key] = nil
        local index = table.find(self.WindowOrder, key)
        if index then
            table.remove(self.WindowOrder, index)
        end

        if self.Primary == key then
            self.Primary = self.WindowOrder[1]
        end

        return true
    end

    function LayoutManager:GetWindowList()
        local list = {}

        for _, Name in ipairs(self.WindowOrder) do
            local Window = self.Windows[Name]
            if Window then
                table.insert(list, { Name = Name, Window = Window })
            end
        end

        if #list == 0 then
            local Window = self:GetWindow()
            if Window then
                list[1] = { Name = "Main", Window = Window }
            end
        end

        return list
    end

    function LayoutManager:GetPrimaryWindow()
        if self.Primary and self.Windows[self.Primary] then
            return self.Windows[self.Primary]
        end

        return self:GetWindow()
    end

    function LayoutManager:GetPrimaryName()
        if self.Primary and self.Windows[self.Primary] then
            return self.Primary
        end

        local LibWindow = self:GetWindow()
        local list = self:GetWindowList()

        for _, Entry in ipairs(list) do
            if Entry.Window == LibWindow then
                return Entry.Name
            end
        end

        if list[1] then
            return list[1].Name
        end

        return "Main"
    end

    function LayoutManager:GetTargetWindow(Options)
        if Options then
            if type(Options.Window) == "table" then
                return Options.Window
            end
            if type(Options.WindowName) == "string" and self.Windows[Options.WindowName] then
                return self.Windows[Options.WindowName]
            end
        end

        return self:GetPrimaryWindow()
    end

    --// Geometry \\--
    function LayoutManager:GetViewportSize()
        local Camera = workspace.CurrentCamera
        local Size = Camera and Camera.ViewportSize

        if typeof(Size) == "Vector2" and Size.X > 0 and Size.Y > 0 then
            return Size
        end

        return Vector2.new(1920, 1080)
    end

    function LayoutManager:GetMinSize()
        if typeof(self.MinSize) == "Vector2" then
            return self.MinSize
        end

        local Lib = self.Library
        if Lib and typeof(Lib.MinSize) == "Vector2" then
            return Lib.MinSize
        end

        return Vector2.new(480, 360)
    end

    function LayoutManager:SetGeometry(Window, Size, Position)
        if type(Window) ~= "table" then
            return false
        end

        if type(Window.SetSizePosition) == "function" then
            return (pcall(Window.SetSizePosition, Window, Size, Position))
        end

        local Applied = false

        if typeof(Size) == "UDim2" and type(Window.SetSize) == "function" then
            Applied = pcall(Window.SetSize, Window, Size) or Applied
        end

        if typeof(Position) == "UDim2" and type(Window.SetPosition) == "function" then
            Applied = pcall(Window.SetPosition, Window, Position) or Applied
        end

        if not Applied and Window.MainFrame then
            local Frame = Window.MainFrame
            local ok = pcall(function()
                if typeof(Size) == "UDim2" then
                    Frame.Size = Size
                end
                if typeof(Position) == "UDim2" then
                    Frame.Position = Position
                end
            end)
            Applied = ok
        end

        return Applied
    end

    function LayoutManager:CaptureWindow(Window)
        if type(Window) ~= "table" then
            return nil
        end

        local Size, Position

        if type(Window.GetSizePosition) == "function" then
            local ok, s, p = pcall(Window.GetSizePosition, Window)
            if ok then
                Size, Position = s, p
            end
        end

        if not Size and Window.MainFrame then
            Size = Window.MainFrame.Size
            Position = Window.MainFrame.Position
        end

        local Record = {
            Size = EncodeUDim2(Size),
            Position = EncodeUDim2(Position),
        }

        if type(Window.IsMinimized) == "function" then
            local ok, Minimized = pcall(Window.IsMinimized, Window)
            if ok and typeof(Minimized) == "boolean" then
                Record.Minimized = Minimized
            end
        end

        if type(Window.GetSidebarWidth) == "function" then
            local ok, Width = pcall(Window.GetSidebarWidth, Window)
            if ok and typeof(Width) == "number" then
                Record.SidebarWidth = Width
            end
        end

        if type(Window.IsSidebarCompacted) == "function" then
            local ok, Compacted = pcall(Window.IsSidebarCompacted, Window)
            if ok and typeof(Compacted) == "boolean" then
                Record.SidebarCompacted = Compacted
            end
        end

        return Record
    end

    function LayoutManager:Capture()
        local list = self:GetWindowList()
        if #list == 0 then
            return nil
        end

        local Data = {
            Version = 1,
            SavedAt = os.time(),
            Windows = {},
        }

        local LibWindow = self:GetWindow()

        for _, Entry in ipairs(list) do
            Data.Windows[Entry.Name] = self:CaptureWindow(Entry.Window)

            if Entry.Window == LibWindow then
                Data.PrimaryWindow = Entry.Name

                if self.RestoreTabs ~= false and self.Library then
                    local Tab = self.Library.ActiveTab
                    if Tab then
                        Data.ActiveTab = Tab.Name

                        local SubTab = Tab.ActiveSubTab
                        if SubTab then
                            Data.ActiveSubTab = SubTab.Name
                        end
                    end
                end
            end
        end

        if not Data.PrimaryWindow then
            Data.PrimaryWindow = list[1].Name
        end

        return Data
    end

    function LayoutManager:ApplyWindowRecord(Window, Record)
        if type(Window) ~= "table" or type(Record) ~= "table" then
            return false
        end

        local Minimized = false
        if type(Window.IsMinimized) == "function" then
            local ok, value = pcall(Window.IsMinimized, Window)
            Minimized = ok and value == true
        end

        if Minimized and type(Window.SetMinimized) == "function" then
            pcall(Window.SetMinimized, Window, false)
        end

        local ok = self:SetGeometry(Window, DecodeUDim2(Record.Size), DecodeUDim2(Record.Position))

        if typeof(Record.SidebarWidth) == "number" and type(Window.SetSidebarWidth) == "function" then
            pcall(Window.SetSidebarWidth, Window, Record.SidebarWidth)
        end

        if Record.SidebarCompacted == true and type(Window.SetCompact) == "function" then
            pcall(Window.SetCompact, Window, true)
        end

        if Record.Minimized == true and type(Window.SetMinimized) == "function" then
            pcall(Window.SetMinimized, Window, true)
        end

        return ok
    end

    function LayoutManager:ApplyTabs(TabName, SubTabName)
        local Lib = self.Library
        if not Lib or type(TabName) ~= "string" then
            return false
        end

        local Tabs = Lib.Tabs
        if type(Tabs) ~= "table" then
            return false
        end

        local Tab = Tabs[TabName]
        if not Tab then
            for _, Candidate in pairs(Tabs) do
                if type(Candidate) == "table" and Candidate.Name == TabName then
                    Tab = Candidate
                    break
                end
            end
        end

        if not Tab then
            return false
        end

        if type(Tab.Show) == "function" and Lib.ActiveTab ~= Tab then
            pcall(Tab.Show, Tab)
        end

        if type(SubTabName) == "string" and type(Tab.SubTabs) == "table" then
            local SubTab = Tab.SubTabs[SubTabName]
            if not SubTab then
                for _, Candidate in pairs(Tab.SubTabs) do
                    if type(Candidate) == "table" and Candidate.Name == SubTabName then
                        SubTab = Candidate
                        break
                    end
                end
            end

            if SubTab and type(SubTab.Show) == "function" and Tab.ActiveSubTab ~= SubTab then
                pcall(SubTab.Show, SubTab)
            end
        end

        return true
    end

    function LayoutManager:ApplyLayout(Data, Options)
        if type(Data) ~= "table" or type(Data.Windows) ~= "table" then
            return false, "invalid layout data"
        end

        local Lookup = {}

        for _, Entry in ipairs(self:GetWindowList()) do
            Lookup[Entry.Name] = Entry.Window
        end

        for Name, Window in pairs(self.Windows) do
            Lookup[Name] = Lookup[Name] or Window
        end

        local PrimaryName = Data.PrimaryWindow or self:GetPrimaryName()
        if not Lookup[PrimaryName] then
            Lookup[PrimaryName] = self:GetPrimaryWindow()
        end

        local Applied = 0

        for Name, Record in pairs(Data.Windows) do
            local Window = Lookup[Name]
            if Window and type(Record) == "table" then
                if self:ApplyWindowRecord(Window, Record) then
                    Applied += 1
                end
            end
        end

        if Applied == 0 then
            return false, "no matching windows"
        end

        if self.RestoreTabs ~= false and Data.ActiveTab then
            self:ApplyTabs(Data.ActiveTab, Data.ActiveSubTab)
        end

        return true
    end

    --// Presets \\--
    function LayoutManager:NormalizePreset(Name)
        if type(Name) ~= "string" then
            return nil
        end

        local key = Name:lower():gsub("[%s_%-]+", "")

        if PresetAliases[key] then
            return PresetAliases[key]
        end

        for _, Preset in ipairs(self.PresetNames) do
            if Preset:lower() == key then
                return Preset
            end
        end

        return nil
    end

    function LayoutManager:GetBounds(Options)
        local Viewport = self:GetViewportSize()
        local MinSize = self:GetMinSize()
        local Margin = math.max(0, (Options and tonumber(Options.Margin)) or self.Margin or 12)
        local Gap = (Options and tonumber(Options.Gap)) or self.Gap or 8
        local Reserve = self.Reserve or 64

        local Left = Margin
        local Top = Margin
        local MaxW = math.max(1, Viewport.X - Reserve - Left)
        local MaxH = math.max(1, Viewport.Y - Reserve - Top)
        local Width = math.max(1, math.min(Viewport.X - Margin * 2, MaxW))
        local Height = math.max(1, math.min(Viewport.Y - Margin * 2, MaxH))

        return {
            Viewport = Viewport,
            MinSize = MinSize,
            Margin = Margin,
            Gap = Gap,
            X = Left,
            Y = Top,
            Width = Width,
            Height = Height,
        }
    end

    function LayoutManager:GetPresetRect(PresetName, Options)
        local Preset = self:NormalizePreset(PresetName)
        if not Preset then
            return nil
        end

        local Bounds = self:GetBounds(Options)
        local Viewport = Bounds.Viewport
        local MinSize = Bounds.MinSize
        local Gap = Bounds.Gap

        local HalfW = math.max(MinSize.X, math.floor((Bounds.Width - Gap) / 2))
        local HalfH = math.max(MinSize.Y, math.floor((Bounds.Height - Gap) / 2))
        local FullW = math.max(MinSize.X, math.floor(Bounds.Width))
        local FullH = math.max(MinSize.Y, math.floor(Bounds.Height))

        local X, Y, W, H

        if Preset == "Maximized" then
            X, Y, W, H = Bounds.X, Bounds.Y, FullW, FullH
        elseif Preset == "LeftHalf" then
            X, Y, W, H = Bounds.X, Bounds.Y, HalfW, FullH
        elseif Preset == "RightHalf" then
            X, Y, W, H = Bounds.X + Bounds.Width - HalfW, Bounds.Y, HalfW, FullH
        elseif Preset == "TopHalf" then
            X, Y, W, H = Bounds.X, Bounds.Y, FullW, HalfH
        elseif Preset == "BottomHalf" then
            X, Y, W, H = Bounds.X, Bounds.Y + Bounds.Height - HalfH, FullW, HalfH
        elseif Preset == "TopLeft" then
            X, Y, W, H = Bounds.X, Bounds.Y, HalfW, HalfH
        elseif Preset == "TopRight" then
            X, Y, W, H = Bounds.X + Bounds.Width - HalfW, Bounds.Y, HalfW, HalfH
        elseif Preset == "BottomLeft" then
            X, Y, W, H = Bounds.X, Bounds.Y + Bounds.Height - HalfH, HalfW, HalfH
        elseif Preset == "BottomRight" then
            X, Y, W, H = Bounds.X + Bounds.Width - HalfW, Bounds.Y + Bounds.Height - HalfH, HalfW, HalfH
        else
            W, H = FullW, FullH

            local Window = self:GetTargetWindow(Options)
            if Window then
                local Record = self:CaptureWindow(Window)
                local Size = Record and DecodeUDim2(Record.Size)

                if Size then
                    local CurW = EffectiveOffset(Size.X, Viewport.X)
                    local CurH = EffectiveOffset(Size.Y, Viewport.Y)

                    if CurW > 0 then
                        W = math.clamp(CurW, MinSize.X, FullW)
                    end
                    if CurH > 0 then
                        H = math.clamp(CurH, MinSize.Y, FullH)
                    end
                end
            end

            X = Bounds.X + math.floor((Bounds.Width - W) / 2)
            Y = Bounds.Y + math.floor((Bounds.Height - H) / 2)
        end

        return {
            Preset = Preset,
            Size = UDim2.fromOffset(W, H),
            Position = UDim2.fromOffset(X, Y),
        }
    end

    function LayoutManager:Preset(PresetName, Options)
        local Rect = self:GetPresetRect(PresetName, Options)
        if not Rect then
            return false, "unknown preset: " .. tostring(PresetName)
        end

        local Window = self:GetTargetWindow(Options)
        if not Window then
            return false, "no window available"
        end

        if not self:SetGeometry(Window, Rect.Size, Rect.Position) then
            return false, "window does not support SetSizePosition"
        end

        return true, Rect.Preset
    end

    --// Multi-window arrangement \\--
    function LayoutManager:Arrange(Style, Options)
        local Entries = self:GetWindowList()

        if Options and type(Options.Windows) == "table" then
            local Subset = {}

            for _, Entry in ipairs(Options.Windows) do
                if type(Entry) == "string" then
                    for _, Candidate in ipairs(Entries) do
                        if Candidate.Name == Entry then
                            table.insert(Subset, Candidate)
                        end
                    end
                elseif type(Entry) == "table" then
                    table.insert(Subset, { Name = tostring(#Subset + 1), Window = Entry })
                end
            end

            if #Subset > 0 then
                Entries = Subset
            end
        end

        local Count = #Entries
        if Count == 0 then
            return false, "no windows available"
        end

        local Bounds = self:GetBounds(Options)
        local Viewport = Bounds.Viewport
        local MinSize = Bounds.MinSize
        local Gap = Bounds.Gap

        local AvailX = Bounds.Width
        local AvailY = Bounds.Height

        local Mode = type(Style) == "string" and Style:lower() or "grid"

        if Mode == "cascade" then
            local Step = (Options and tonumber(Options.Step)) or 32
            local Applied = 0

            for Index, Entry in ipairs(Entries) do
                local Record = self:CaptureWindow(Entry.Window)
                local Size = Record and DecodeUDim2(Record.Size)

                local W = Size and EffectiveOffset(Size.X, Viewport.X) or math.floor(AvailX * 0.6)
                local H = Size and EffectiveOffset(Size.Y, Viewport.Y) or math.floor(AvailY * 0.6)

                W = math.clamp(W, MinSize.X, AvailX)
                H = math.clamp(H, MinSize.Y, AvailY)

                local Offset = (Index - 1) * Step
                local X = math.min(Bounds.X + Offset, math.max(Bounds.X, Bounds.X + Bounds.Width - W))
                local Y = math.min(Bounds.Y + Offset, math.max(Bounds.Y, Bounds.Y + Bounds.Height - H))

                if self:SetGeometry(Entry.Window, UDim2.fromOffset(W, H), UDim2.fromOffset(X, Y)) then
                    Applied += 1
                end
            end

            if Applied == 0 then
                return false, "window does not support SetSizePosition"
            end

            return true, Applied
        end

        local Cols, Rows

        if Mode == "row" or Mode == "horizontal" then
            Cols, Rows = Count, 1
        elseif Mode == "column" or Mode == "vertical" then
            Cols, Rows = 1, Count
        else
            Cols = math.ceil(math.sqrt(Count))
            Rows = math.ceil(Count / Cols)
        end

        local CellW = math.max(MinSize.X, math.floor((AvailX - Gap * (Cols - 1)) / Cols))
        local CellH = math.max(MinSize.Y, math.floor((AvailY - Gap * (Rows - 1)) / Rows))

        local Applied = 0

        for Index, Entry in ipairs(Entries) do
            local Col = (Index - 1) % Cols
            local Row = math.floor((Index - 1) / Cols)
            local X = Bounds.X + Col * (CellW + Gap)
            local Y = Bounds.Y + Row * (CellH + Gap)

            if self:SetGeometry(Entry.Window, UDim2.fromOffset(CellW, CellH), UDim2.fromOffset(X, Y)) then
                Applied += 1
            end
        end

        if Applied == 0 then
            return false, "window does not support SetSizePosition"
        end

        return true, Applied
    end

    --// Storage \\--
    function LayoutManager:ReadLayout(Key)
        local Path = self:GetPath(Key)
        if not _readfile or not FileExists(Path) then
            return nil
        end

        local ok, Content = pcall(_readfile, Path)
        if not ok then
            return nil
        end

        local decoded, Data = pcall(HttpService.JSONDecode, HttpService, Content)
        if not decoded or type(Data) ~= "table" or type(Data.Windows) ~= "table" then
            return nil
        end

        self.Layouts[Key] = Data
        return Data
    end

    function LayoutManager:GetLayout(Name)
        local Key = SanitizeName(Name)
        if not Key then
            return nil
        end

        if self.Layouts[Key] then
            return self.Layouts[Key]
        end

        return self:ReadLayout(Key)
    end

    function LayoutManager:Refresh()
        self:BuildFolderTree()

        local Names = {}
        local Seen = {}

        if _listfiles and _isfolder then
            local folderOk, folderRes = pcall(_isfolder, self.Folder)
            if folderOk and folderRes then
                local ok, Files = pcall(_listfiles, self.Folder)

                if ok and type(Files) == "table" then
                    for _, File in ipairs(Files) do
                        local Base = tostring(File):match("([^/\\]+)$") or tostring(File)
                        local Bare = Base:match("^(.+)%.json$")
                        local Key = Bare and SanitizeName(Bare)

                        if Key and not Seen[Key] then
                            local Data = self.Layouts[Key] or self:ReadLayout(Key)
                            if Data then
                                Seen[Key] = true
                                table.insert(Names, Key)
                            end
                        end
                    end
                end
            end
        end

        for Key in pairs(self.Layouts) do
            if not Seen[Key] then
                Seen[Key] = true
                table.insert(Names, Key)
            end
        end

        table.sort(Names, function(a, b)
            return a:lower() < b:lower()
        end)

        self.LayoutNames = Names
        return Names
    end

    function LayoutManager:List()
        local names = self:Refresh()
        local copy = {}

        for index, name in ipairs(names) do
            copy[index] = name
        end

        return copy
    end

    function LayoutManager:Save(Name)
        local Key = SanitizeName(Name)
        if not Key then
            return false, "invalid layout name"
        end

        local Data = self:Capture()
        if not Data then
            return false, "no window available"
        end

        Data.Name = Key

        local encodedOk, Encoded = pcall(HttpService.JSONEncode, HttpService, Data)
        if not encodedOk then
            return false, "failed to encode layout"
        end

        local Written = false

        if _writefile then
            self:BuildFolderTree()

            local ok, err = pcall(_writefile, self:GetPath(Key), Encoded)
            if not ok then
                return false, "failed to write layout: " .. tostring(err)
            end

            Written = true
        end

        self.Layouts[Key] = Data
        self.Active = Key

        if not table.find(self.LayoutNames, Key) then
            table.insert(self.LayoutNames, Key)
            table.sort(self.LayoutNames, function(a, b)
                return a:lower() < b:lower()
            end)
        end

        self:Notify(
            "Layout saved",
            Written and ('"' .. Key .. '" saved.') or ('"' .. Key .. '" kept in memory (no file access).'),
            "save"
        )

        return true, Key
    end

    function LayoutManager:Apply(Name, Options)
        local Key = SanitizeName(Name)
        if not Key then
            return false, "invalid layout name"
        end

        local Data = self:GetLayout(Key)
        if not Data then
            return false, "layout not found: " .. Key
        end

        local ok, err = self:ApplyLayout(Data, Options)
        if not ok then
            return false, err
        end

        self.Active = Key
        return true, Key
    end

    function LayoutManager:Delete(Name)
        local Key = SanitizeName(Name)
        if not Key then
            return false, "invalid layout name"
        end

        local Path = self:GetPath(Key)
        local Existed = self.Layouts[Key] ~= nil or FileExists(Path)

        self.Layouts[Key] = nil

        local index = table.find(self.LayoutNames, Key)
        if index then
            table.remove(self.LayoutNames, index)
        end

        if self.Active == Key then
            self.Active = nil
        end

        if FileExists(Path) then
            if not _delfile then
                return false, "cannot delete layout file"
            end

            local ok, err = pcall(_delfile, Path)
            if not ok then
                return false, "failed to delete layout: " .. tostring(err)
            end
        end

        if Existed then
            self:Notify("Layout deleted", '"' .. Key .. '" was deleted.', "trash-2")
            return true
        end

        return false, "layout not found: " .. Key
    end

    function LayoutManager:Export(Name)
        local Key = SanitizeName(Name)
        if not Key then
            return nil
        end

        local Data = self:GetLayout(Key)
        if not Data then
            return nil
        end

        local ok, Encoded = pcall(HttpService.JSONEncode, HttpService, Data)
        if not ok then
            return nil
        end

        return Encoded
    end

    function LayoutManager:Import(Name, Json)
        local Key = SanitizeName(Name)
        if not Key or type(Json) ~= "string" or Json == "" then
            return false, "invalid layout name or data"
        end

        local ok, Data = pcall(HttpService.JSONDecode, HttpService, Json)
        if not ok or type(Data) ~= "table" or type(Data.Windows) ~= "table" then
            return false, "invalid layout JSON"
        end

        Data.Name = Key
        self.Layouts[Key] = Data

        if _writefile then
            self:BuildFolderTree()
            local written, err = pcall(_writefile, self:GetPath(Key), Json)
            if not written then
                return false, "failed to write layout: " .. tostring(err)
            end
        end

        if not table.find(self.LayoutNames, Key) then
            table.insert(self.LayoutNames, Key)
            table.sort(self.LayoutNames, function(a, b)
                return a:lower() < b:lower()
            end)
        end

        return true, Key
    end

    --// Persistence across sessions \\--
    function LayoutManager:EnablePersistence(Name)
        self.PersistName = SanitizeName(Name) or "last"
        self.PersistenceEnabled = true

        local Lib = self.Library
        if Lib and type(Lib.OnUnload) == "function" and not self.UnloadHooked then
            self.UnloadHooked = pcall(Lib.OnUnload, Lib, function()
                if self.PersistenceEnabled then
                    pcall(self.Save, self, self.PersistName)
                end
            end)
        end

        return true
    end

    function LayoutManager:DisablePersistence()
        self.PersistenceEnabled = false
        return true
    end

    function LayoutManager:RestorePersisted()
        if not self.PersistenceEnabled then
            return false, "persistence is not enabled"
        end

        return self:Apply(self.PersistName)
    end

    --// SaveManager integration \\--
    function LayoutManager:AttachSaveManager(SaveManager)
        if type(SaveManager) ~= "table" then
            return false
        end

        self.SaveManager = SaveManager
        SaveManager.Parser = SaveManager.Parser or {}
        SaveManager.Parser.Layout = {
            Save = function(idx, object)
                return {
                    type = "Layout",
                    idx = idx,
                    value = LayoutManager.Active or (object and object.Value),
                }
            end,
            Load = function(_, data)
                if type(data) == "table" and type(data.value) == "string" then
                    pcall(LayoutManager.Apply, LayoutManager, data.value)
                end
            end,
        }

        local Lib = self.Library
        if Lib and type(Lib.Options) == "table" then
            local Index = self.OptionIndex

            if not Lib.Options[Index] then
                Lib.Options[Index] = {
                    Type = "Layout",
                    Idx = Index,
                    Value = self.Active,
                    SetValue = function(object, Value)
                        object.Value = Value
                        if type(Value) == "string" then
                            pcall(LayoutManager.Apply, LayoutManager, Value)
                        end
                    end,
                }
            end
        end

        return true
    end

    --// UI \\--
    function LayoutManager:BuildSection(Tab, Options)
        assert(self.Library, "Must set LayoutManager.Library first (LayoutManager:SetLibrary(Library))")

        if type(Tab) ~= "table" then
            return nil
        end

        local Groupbox

        if type(Tab.AddLeftGroupbox) == "function" then
            Groupbox = Tab:AddLeftGroupbox("Layouts", "layout-dashboard")
        elseif type(Tab.AddRightGroupbox) == "function" then
            Groupbox = Tab:AddRightGroupbox("Layouts", "layout-dashboard")
        elseif type(Tab.AddGroupbox) == "function" then
            Groupbox = Tab:AddGroupbox({ Side = 1, Name = "Layouts", IconName = "layout-dashboard" })
        end

        if not Groupbox then
            return nil
        end

        self.Groupbox = Groupbox

        local Lib = self.Library
        local names = self:Refresh()
        local displayToKey = {}
        local displayValues = {}

        for _, name in ipairs(names) do
            displayValues[#displayValues + 1] = name
            displayToKey[name] = name
        end

        if #displayValues == 0 then
            displayValues = { "(no saved layouts)" }
        end

        local DefaultSelection = (self.Selected and table.find(names, self.Selected) and self.Selected)
            or names[1]
            or displayValues[1]

        Groupbox:AddDropdown("LayoutManager_LayoutList", {
            Text = "Saved layouts",
            Values = displayValues,
            Default = DefaultSelection,
            Multi = false,
            AllowNull = false,
            Callback = function(Value)
                if displayToKey[Value] then
                    self.Selected = displayToKey[Value]
                end
            end,
        })

        Groupbox:AddInput("LayoutManager_LayoutName", {
            Text = "Layout name",
            Default = "",
            Placeholder = "my layout",
            ClearTextOnFocus = false,
            Finished = false,
        })

        local function RefreshOptions()
            local list = self:Refresh()
            local values = {}
            local map = {}

            for _, name in ipairs(list) do
                values[#values + 1] = name
                map[name] = name
            end

            if #values == 0 then
                values = { "(no saved layouts)" }
            end

            displayToKey = map

            local dropdown = Lib.Options and Lib.Options.LayoutManager_LayoutList
            if dropdown and type(dropdown.SetValues) == "function" then
                pcall(dropdown.SetValues, dropdown, values)

                local first = list[1]
                if first and type(dropdown.SetValue) == "function" then
                    pcall(dropdown.SetValue, dropdown, first)
                end
            end

            return list
        end

        local function GetName()
            local input = Lib.Options and Lib.Options.LayoutManager_LayoutName
            local name = input and input.Value

            if type(name) == "string" then
                name = name:gsub("^%s+", ""):gsub("%s+$", "")
            end

            if type(name) ~= "string" or name == "" then
                name = self.Selected
            end

            return name
        end

        Groupbox:AddButton("Save layout", function()
            local name = GetName()
            if not name then
                self:Notify("LayoutManager", "Enter a layout name first.", "triangle-alert")
                return
            end

            local ok, err = self:Save(name)
            if ok then
                RefreshOptions()
                local dropdown = Lib.Options and Lib.Options.LayoutManager_LayoutList
                if dropdown and type(dropdown.SetValue) == "function" then
                    pcall(dropdown.SetValue, dropdown, name)
                end
                self.Selected = name
            else
                self:Notify("LayoutManager", tostring(err), "triangle-alert")
            end
        end):AddButton("Apply layout", function()
            local name = GetName()
            if not name then
                self:Notify("LayoutManager", "Select or enter a layout first.", "triangle-alert")
                return
            end

            local ok, err = self:Apply(name)
            if not ok then
                self:Notify("LayoutManager", tostring(err), "triangle-alert")
            end
        end)

        Groupbox:AddButton({
            Text = "Delete layout",
            DoubleClick = true,
            Func = function()
                local name = GetName()
                if not name then
                    return
                end

                local ok, err = self:Delete(name)
                if ok then
                    RefreshOptions()
                else
                    self:Notify("LayoutManager", tostring(err), "triangle-alert")
                end
            end,
        })

        local presetLabels = {}
        local labelToPreset = {}

        for _, preset in ipairs(self.PresetNames) do
            local label = self.PresetLabels[preset] or preset
            presetLabels[#presetLabels + 1] = label
            labelToPreset[label] = preset
        end

        local selectedPreset = "LeftHalf"

        Groupbox:AddDropdown("LayoutManager_PresetList", {
            Text = "Snap preset",
            Values = presetLabels,
            Default = presetLabels[1],
            Multi = false,
            AllowNull = false,
            Callback = function(Value)
                if labelToPreset[Value] then
                    selectedPreset = labelToPreset[Value]
                end
            end,
        })

        Groupbox:AddButton("Apply preset", function()
            local ok, err = self:Preset(selectedPreset)
            if not ok then
                self:Notify("LayoutManager", tostring(err), "triangle-alert")
            end
        end)

        local arrangeStyles = { "Grid", "Horizontal", "Vertical", "Cascade" }
        local selectedArrange = "Grid"

        Groupbox:AddDropdown("LayoutManager_ArrangeStyle", {
            Text = "Arrange windows",
            Values = arrangeStyles,
            Default = "Grid",
            Multi = false,
            AllowNull = false,
            Callback = function(Value)
                if type(Value) == "string" then
                    selectedArrange = Value
                end
            end,
        })

        Groupbox:AddButton("Arrange now", function()
            local ok, err = self:Arrange(selectedArrange)
            if not ok then
                self:Notify("LayoutManager", tostring(err), "triangle-alert")
            end
        end)

        Groupbox:AddToggle("LayoutManager_Snapping", {
            Text = "Edge snapping",
            Default = false,
            Callback = function(Value)
                local Window = self:GetPrimaryWindow()
                if Window and type(Window.SetSnapping) == "function" then
                    pcall(Window.SetSnapping, Window, Value == true)
                end
            end,
        })

        Groupbox:AddToggle("LayoutManager_RestoreTabs", {
            Text = "Restore active tab",
            Default = self.RestoreTabs ~= false,
            Callback = function(Value)
                self.RestoreTabs = Value == true
            end,
        })

        if Options and Options.AutoRestore and self.PersistenceEnabled then
            self:RestorePersisted()
        end

        return Groupbox
    end

    LayoutManager:BuildFolderTree()
end

getgenv().ObsidianLayoutManager = LayoutManager
return LayoutManager
