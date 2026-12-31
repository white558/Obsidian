local cloneref = (cloneref or clonereference or function(instance: any)
    return instance
end)

local UserInputService = cloneref(game:GetService("UserInputService"))
local Workspace = cloneref(game:GetService("Workspace"))

local DocsURL = "https://docs.mspaint.cc/obsidian"
local RepoURL = "https://github.com/white558/Obsidian"

local KnownAddons = {
    {
        Global = "ObsidianThemeManager",
        Name = "ThemeManager",
        File = "addons/ThemeManager.lua",
        Description = "Themes, custom colour palettes, fonts, transparency and background controls.",
    },
    {
        Global = "ObsidianPerformanceWatchdog",
        Name = "PerformanceWatchdog",
        File = "addons/PerformanceWatchdog.lua",
        Description = "FPS/memory watchdog with slow-frame hotspots, suggestions, auto low-power mode and a mini HUD.",
    },
    {
        Global = "ObsidianHelpCenter",
        Name = "HelpCenter",
        File = "addons/HelpCenter.lua",
        Description = "This searchable help overlay.",
    },
    {
        Global = "ObsidianDesignManager",
        Name = "DesignManager",
        File = "addons/DesignManager.lua",
        Description = "Live design tokens for restyling every element kind.",
    },
    {
        Global = "ObsidianCommandPalette",
        Name = "CommandPalette",
        File = "addons/CommandPalette.lua",
        Description = "Searchable launcher for interface actions.",
    },
    {
        Global = "ObsidianLayoutManager",
        Name = "LayoutManager",
        File = "addons/LayoutManager.lua",
        Description = "Save and restore window size/position presets.",
    },
    {
        Global = "ObsidianKeybindEditor",
        Name = "KeybindEditor",
        File = "addons/KeybindEditor.lua",
        Description = "Overview and editor for every keybind.",
    },
    {
        Global = "ObsidianUpdateChecker",
        Name = "UpdateChecker",
        File = "addons/UpdateChecker.lua",
        Description = "Compares your Library copy with the latest release.",
    },
    {
        Global = "ObsidianQuickActions",
        Name = "QuickActions",
        File = "addons/QuickActions.lua",
        Description = "Pinned script actions bar.",
    },
    {
        Global = "ObsidianGhostMode",
        Name = "GhostMode",
        File = "addons/GhostMode.lua",
        Description = "Hides or makes the interface click-through.",
    },
}

local ElementHints = {
    Button = "Runs a function when clicked. Optional left icon and style overrides via the option table.",
    Checkbox = "Boolean row with a check mark. Custom icons can replace the check mark.",
    Toggle = "Switch-style on/off row bound to Options/Toggles registries.",
    Input = "Single-line text input with placeholder and clear-on-focus.",
    Slider = "Numeric slider between Min and Max with rounding, prefix and suffix.",
    Dropdown = "Single or multi-select list with search and special Player/Team lists.",
    PriorityDropdown = "Dropdown with prioritised ordering.",
    ColorPicker = "Colour picker with transparency; chainable with :AddColorPicker.",
    KeyPicker = "Keybind picker with Hold, Toggle and Toggle-hold modes.",
    Table = "Multi-column table with sorting.",
    Label = "Text row with optional wrapping and badge.",
    Divider = "Horizontal separator with optional centred text.",
    Viewport = "Embeds a live 3D viewport inside the groupbox.",
    Image = "Image preview with configurable size.",
    PlayerInfo = "Player avatar and name card.",
    Video = "Video player element.",
    UIPassthrough = "Region where clicks pass through to the game.",
    DependencyBox = "Container that only shows while its toggles match the condition.",
    ProgressBar = "Progress indicator with caption, value and indeterminate mode.",
    TextArea = "Multi-line text input.",
    Segmented = "Segmented control for exclusive choices.",
    Stepper = "Numeric stepper with minus/plus buttons.",
    Callout = "Info card with a title, body and type colour.",
    KeyValue = "Key/value stat list rows.",
    Snippet = "Copyable code snippet box.",
    SwatchGrid = "Grid of colour swatches.",
    RadioGroup = "Radio button group for exclusive choices.",
    LogViewer = "Scrollable log viewer with levels.",
    ListBox = "Searchable list box.",
    Section = "Collapsible section / accordion inside a groupbox.",
    Sparkline = "Small inline chart.",
    TagInput = "Text input that produces tags.",
    ImageGallery = "Grid gallery of images.",
}

local function ApplyScheme(Library, Instance, Properties)
    if not Instance then
        return
    end

    for Property, Key in Properties do
        local Value = Library.Scheme and Library.Scheme[Key]
        if Value ~= nil then
            pcall(function()
                Instance[Property] = Value
            end)
        end
    end

    if Library.AddToRegistry then
        Library:AddToRegistry(Instance, Properties)
    end
end

local function CopyToClipboard(Text: string)
    local Clip = setclipboard or toclipboard or (syn and syn.write_clipboard)
    if not Clip then
        return false
    end
    local Ok = pcall(Clip, Text)
    return Ok
end

local function EscapeRichText(Text: string)
    local Escaped = string.gsub(tostring(Text or ""), "&", "&amp;")
    Escaped = string.gsub(Escaped, "<", "&lt;")
    Escaped = string.gsub(Escaped, ">", "&gt;")
    return Escaped
end

local function ColorToHex(Color: any)
    if typeof(Color) ~= "Color3" then
        return "#ffffff"
    end
    return string.format(
        "#%02x%02x%02x",
        math.clamp(math.floor(Color.R * 255 + 0.5), 0, 255),
        math.clamp(math.floor(Color.G * 255 + 0.5), 0, 255),
        math.clamp(math.floor(Color.B * 255 + 0.5), 0, 255)
    )
end

local function FormatContent(Content: string, AccentHex: string)
    local Lines = string.split(tostring(Content or ""), "\n")
    local Out = {}

    for _, Raw in ipairs(Lines) do
        local Line = EscapeRichText(Raw)
        Line = string.gsub(Line, "`([^`]+)`", '<font color="' .. AccentHex .. '">%1</font>')
        Line = string.gsub(Line, "%*%*(.-)%*%*", "<b>%1</b>")

        local Title = string.match(Line, "^#%s+(.+)$")
        local SubTitle = string.match(Line, "^##%s+(.+)$")
        local SmallTitle = string.match(Line, "^###%s+(.+)$")
        local Bullet = string.match(Line, "^%-%s+(.+)$")

        if Title then
            Line = '<font color="' .. AccentHex .. '"><b>' .. Title .. "</b></font>"
        elseif SubTitle then
            Line = "<b>" .. SubTitle .. "</b>"
        elseif SmallTitle then
            Line = "<b>" .. SmallTitle .. "</b>"
        elseif Bullet then
            Line = "  - " .. Bullet
        end

        table.insert(Out, Line)
    end

    return table.concat(Out, "\n")
end

local function CollectGroupboxes(Groupboxes: any)
    local List = {}
    if typeof(Groupboxes) ~= "table" then
        return List
    end

    for _, Groupbox in pairs(Groupboxes) do
        if typeof(Groupbox) == "table" then
            table.insert(List, Groupbox)
        end
    end

    table.sort(List, function(A: any, B: any)
        return tostring(A.Name or "") < tostring(B.Name or "")
    end)

    return List
end

local function ParseKeyCode(Key: any)
    if typeof(Key) == "EnumItem" then
        return Key
    end
    if typeof(Key) ~= "string" then
        return nil
    end

    local Ok, KeyCode = pcall(function()
        return Enum.KeyCode[Key]
    end)
    if Ok and KeyCode then
        return KeyCode
    end
    return nil
end

local HelpCenter = {
    Library = nil,
    Pages = {},
    Order = {},
    Addons = {},
    Opened = false,
    BindKey = nil,
    CurrentPage = nil,
}

do
    function HelpCenter:SetLibrary(Library: any)
        self.Library = Library

        if Library and Library.OnUnload and not self._unloadBound then
            self._unloadBound = true
            Library:OnUnload(function()
                self:Destroy()
            end)
        end

        return self
    end

    function HelpCenter:_AssertLibrary()
        local Library = self.Library
        assert(Library, "HelpCenter: call SetLibrary(Library) first.")
        return Library
    end

    function HelpCenter:_GetVersion()
        local Library = self.Library
        if not Library then
            return "unknown"
        end

        local Version = Library.Version
        if Version == nil and typeof(Library.GetVersion) == "function" then
            local Ok, Value = pcall(Library.GetVersion, Library)
            if Ok then
                Version = Value
            end
        end

        return tostring(Version or "unknown")
    end

    function HelpCenter:AddPage(Info: any)
        if typeof(Info) ~= "table" or Info.Title == nil then
            return nil
        end

        local Page = {
            Title = tostring(Info.Title),
            Icon = Info.Icon or "book-open",
            Content = tostring(Info.Content or ""),
            Keywords = if Info.Keywords then tostring(Info.Keywords) else "",
            Builtin = false,
        }

        self.Pages[Page.Title] = Page
        if not table.find(self.Order, Page.Title) then
            table.insert(self.Order, Page.Title)
        end

        if self.Opened then
            self._allPages = self:_GetAllPages()
            self:_RenderPageList()
        end

        return Page
    end

    function HelpCenter:RegisterAddon(Name: string, Info: any)
        if not Name then
            return
        end

        table.insert(self.Addons, {
            Name = tostring(Name),
            Description = if typeof(Info) == "table" and Info.Description then tostring(Info.Description) else "",
            Version = if typeof(Info) == "table" then Info.Version else nil,
        })
    end

    function HelpCenter:_CollectTypeCounts()
        local Library = self.Library
        local TypeCounts = {}
        local Seen = {}

        local function AddGroupboxElements(Groupboxes)
            for _, Groupbox in ipairs(CollectGroupboxes(Groupboxes)) do
                for _, Element in ipairs(Groupbox.Elements or {}) do
                    local Type = tostring(Element.Type or "Element")
                    TypeCounts[Type] = (TypeCounts[Type] or 0) + 1
                end
            end
        end

        for _, Tab in pairs(Library.Tabs or {}) do
            if typeof(Tab) == "table" and Tab.Name ~= nil and not Seen[Tab.Name] then
                Seen[Tab.Name] = true
                AddGroupboxElements(Tab.Groupboxes)
                for _, SubTab in pairs(Tab.SubTabs or {}) do
                    if typeof(SubTab) == "table" then
                        AddGroupboxElements(SubTab.Groupboxes)
                    end
                end
            end
        end

        return TypeCounts
    end

    function HelpCenter:_BuildInterfaceLines()
        local Library = self.Library
        local Lines = { "# Your interface", "" }
        local TabCount, GroupboxCount, ElementCount = 0, 0, 0
        local Seen = {}

        local function AddGroupboxes(Groupboxes, Indent: string)
            for _, Groupbox in ipairs(CollectGroupboxes(Groupboxes)) do
                GroupboxCount += 1
                table.insert(Lines, Indent .. "- " .. tostring(Groupbox.Name or "Groupbox"))
                for _, Element in ipairs(Groupbox.Elements or {}) do
                    local Text = tostring(Element.Text or "")
                    if Text ~= "" then
                        ElementCount += 1
                        table.insert(
                            Lines,
                            Indent .. "  - " .. Text .. " (" .. tostring(Element.Type or "Element") .. ")"
                        )
                    end
                end
            end
        end

        for _, Tab in pairs(Library.Tabs or {}) do
            if typeof(Tab) == "table" and Tab.Name ~= nil and not Seen[Tab.Name] then
                Seen[Tab.Name] = true
                TabCount += 1
                table.insert(Lines, "## " .. tostring(Tab.Name))
                if typeof(Tab.Description) == "string" and Tab.Description ~= "" then
                    table.insert(Lines, Tab.Description)
                end
                AddGroupboxes(Tab.Groupboxes, "")
                for _, SubTab in pairs(Tab.SubTabs or {}) do
                    if typeof(SubTab) == "table" and SubTab.Name ~= nil then
                        table.insert(Lines, "- Sub-tab: " .. tostring(SubTab.Name))
                        AddGroupboxes(SubTab.Groupboxes, "  ")
                    end
                end
                table.insert(Lines, "")
            end
        end

        if TabCount == 0 then
            table.insert(
                Lines,
                "No tabs have been created yet. Add a tab with Window:AddTab(\"Main\"), then open Help again."
            )
        else
            table.insert(
                Lines,
                string.format(
                    "Summary: %d tab(s), %d groupbox(es), %d labelled element(s).",
                    TabCount,
                    GroupboxCount,
                    ElementCount
                )
            )
        end

        return Lines
    end

    function HelpCenter:_BuildElementLines()
        local TypeCounts = self:_CollectTypeCounts()
        local Lines = { "# Element reference", "" }

        local UsedTypes = {}
        for Type in pairs(TypeCounts) do
            table.insert(UsedTypes, Type)
        end
        table.sort(UsedTypes)

        if #UsedTypes > 0 then
            table.insert(Lines, "## Used in this interface")
            for _, Type in ipairs(UsedTypes) do
                table.insert(Lines, "### " .. Type .. " (" .. tostring(TypeCounts[Type]) .. ")")
                table.insert(Lines, ElementHints[Type] or "Element registered by the library.")
            end
            table.insert(Lines, "")
        end

        table.insert(Lines, "## Element types and hints")
        local HintTypes = {}
        for Type in pairs(ElementHints) do
            table.insert(HintTypes, Type)
        end
        table.sort(HintTypes)

        for _, Type in ipairs(HintTypes) do
            if not TypeCounts[Type] then
                table.insert(Lines, "### " .. Type)
                table.insert(Lines, ElementHints[Type])
            end
        end

        return Lines
    end

    function HelpCenter:_BuildKeybindLines()
        local Library = self.Library
        local Lines = { "# Keybinds", "" }
        local Count = 0

        for Idx, Option in pairs(Library.Options or {}) do
            if typeof(Option) == "table" and Option.Type == "KeyPicker" then
                Count += 1
                table.insert(
                    Lines,
                    string.format(
                        "- %s: %s (%s)",
                        tostring(Option.Text or Idx),
                        tostring(Option.DisplayValue or Option.Value or "None"),
                        tostring(Option.Mode or "Toggle")
                    )
                )
            end
        end

        if Count == 0 then
            table.insert(Lines, "No keybind pickers are registered yet.")
        end

        table.insert(Lines, string.format("- Toggle window: %s", tostring(Library.ToggleKeybind or "unknown")))
        if Library.NotificationHistoryKeybind then
            table.insert(
                Lines,
                string.format("- Notification history: %s", tostring(Library.NotificationHistoryKeybind))
            )
        end
        if self.BindKey then
            table.insert(Lines, string.format("- Help Center: %s", tostring(self.BindKey)))
        end
        table.insert(Lines, "")
        table.insert(Lines, "Attach keybinds to a toggle or button with element:AddKeyPicker(Idx, Info).")

        return Lines
    end

    function HelpCenter:_BuildAddonLines()
        local Lines = { "# Addons", "", "Addons are standalone files under addons/ attached with Addon:SetLibrary(Library).", "" }
        local Env = (getgenv and getgenv()) or _G
        local Count = 0

        for _, Info in ipairs(KnownAddons) do
            if Env[Info.Global] ~= nil then
                Count += 1
                table.insert(Lines, "## " .. Info.Name)
                table.insert(Lines, Info.Description)
                if Info.File then
                    table.insert(Lines, "File: " .. Info.File)
                end
                table.insert(Lines, "")
            end
        end

        for _, Info in ipairs(self.Addons) do
            Count += 1
            table.insert(Lines, "## " .. Info.Name)
            if Info.Description ~= "" then
                table.insert(Lines, Info.Description)
            end
            table.insert(Lines, "")
        end

        if Count == 0 then
            table.insert(
                Lines,
                "No addons detected yet. Load addons/ThemeManager.lua, addons/SaveManager.lua, addons/PerformanceWatchdog.lua or addons/HelpCenter.lua."
            )
            table.insert(Lines, "")
        end

        table.insert(
            Lines,
            "Bundled addons: addons/ThemeManager.lua (themes), addons/SaveManager.lua (configs), addons/PerformanceWatchdog.lua (FPS watchdog), addons/HelpCenter.lua (this overlay)."
        )

        return Lines
    end

    function HelpCenter:_GetBuiltinPages()
        local Pages = {}

        local function Add(Title: string, Icon: string, Content: any, Keywords: string?)
            table.insert(Pages, {
                Title = Title,
                Icon = Icon,
                Content = if typeof(Content) == "table" then table.concat(Content, "\n") else tostring(Content or ""),
                Keywords = Keywords or "",
                Builtin = true,
            })
        end

        Add(
            "Getting started",
            "book-open",
            {
                "# Obsidian UI Library",
                "Version: " .. self:_GetVersion(),
                "",
                "Build an interface from a window, tabs and groupboxes, then add elements.",
                "",
                "## Quick start",
                "1. Create a window: Library:CreateWindow({ Title = \"My Script\" })",
                "2. Add a tab: Window:AddTab(\"Main\")",
                "3. Add a groupbox: Tab:AddLeftGroupbox(\"Options\", \"settings\")",
                "4. Add elements: Groupbox:AddToggle(\"MyToggle\", { Text = \"Enable\", Default = true, Callback = function(Value) end })",
                "",
                "## Tips",
                "- Call Addon:SetLibrary(Library) before any other addon method.",
                "- Use `addons/SaveManager.lua` for saved configs and `addons/ThemeManager.lua` for themes.",
                "- Hover the window and press Ctrl+F to filter elements by name; Esc clears the search.",
                "- `Library:SetPerformanceMode(true)` disables heavy animations when FPS is low.",
                "- Press the Help key (default F1 once bound) to toggle this overlay.",
                "",
                "Docs: " .. DocsURL,
                "Repository: " .. RepoURL,
            },
            "intro start quick start window tab groupbox docs tips"
        )

        Add("Your interface", "layout-dashboard", self:_BuildInterfaceLines(), "tabs groupboxes elements interface generated")

        Add("Element reference", "list", self:_BuildElementLines(), "elements types hints reference api")

        Add("Keybinds", "keyboard", self:_BuildKeybindLines(), "keybinds keys shortcuts keypicker")

        Add("Addons", "puzzle", self:_BuildAddonLines(), "addons plugins list theme save performance")

        Add(
            "Performance",
            "activity",
            {
                "# Performance",
                "",
                "Large interfaces cost frames. Keep them smooth:",
                "",
                "## Built-in switches",
                "- `Library:SetPerformanceMode(true)` disables groupbox, dropdown, keypicker, button click and sub-tab animations, and turns off window glow and shadow.",
                "- `Library:SetPerformanceMode(false)` restores the previous animation state.",
                "- `addons/PerformanceWatchdog.lua` samples FPS, ping and memory, reports slow-frame hotspots per tab and can enable performance mode automatically.",
                "",
                "## Watchdog usage",
                "- PerformanceWatchdog:Start({ MinFPS = 30, SampleSeconds = 3, AutoLowPower = true, RestoreFPS = 52 })",
                "- PerformanceWatchdog:GetStats() returns FPS, AvgFPS, Memory, Ping, Hotspot and Suggestions.",
                "- PerformanceWatchdog:BuildSection(tab) adds toggles, sliders and live readings.",
                "",
                "## Tips",
                "- Collapse groupboxes you are not reading.",
                "- Prefer one large dropdown over many long ones; dropdowns re-layout when opened.",
                "- Remove elements you no longer need with element:Destroy().",
            },
            "performance fps lag low power animations watchdog memory"
        )

        Add(
            "Docs and links",
            "link",
            {
                "# Docs and links",
                "",
                "- Obsidian documentation: " .. DocsURL,
                "- Repository: " .. RepoURL,
                "- Base URL for addons: " .. RepoURL .. "/addons/",
                "",
                "## Usage tips",
                "- Addon files live in `addons/` and are loaded with `loadstring(game:HttpGet(...))()`.",
                "- Call `Addon:SetLibrary(Library)` before using an addon.",
                "- Options are plain tables with optional keys, so older calls keep working.",
                "- Every addon registers an unload handler through `Library:OnUnload(callback)`.",
                "- Add your own page with `HelpCenter:AddPage({ Title = ..., Content = ... })`.",
            },
            "docs links url github usage tips"
        )

        return Pages
    end

    function HelpCenter:_GetAllPages()
        local Pages = {}
        local Seen = {}

        for _, Page in ipairs(self:_GetBuiltinPages()) do
            if not Seen[Page.Title] and not self.Pages[Page.Title] then
                Seen[Page.Title] = true
                table.insert(Pages, Page)
            end
        end

        for _, Title in ipairs(self.Order) do
            local Page = self.Pages[Title]
            if Page and not Seen[Page.Title] then
                Seen[Page.Title] = true
                table.insert(Pages, Page)
            end
        end

        return Pages
    end

    function HelpCenter:GetPages()
        local Titles = {}
        for _, Page in ipairs(self:_GetAllPages()) do
            table.insert(Titles, Page.Title)
        end
        return Titles
    end

    function HelpCenter:_MatchesQuery(Page: any, Query: string)
        if Query == nil or Query == "" then
            return true
        end

        local Haystack = string.lower(Page.Title .. " " .. tostring(Page.Keywords or "") .. " " .. Page.Content)
        for Word in string.gmatch(Query, "%S+") do
            if not string.find(Haystack, Word, 1, true) then
                return false
            end
        end
        return true
    end

    function HelpCenter:_CreatePageButton(Page: any, Order: number)
        local Library = self.Library
        local Active = self.CurrentPage == Page.Title

        local Button = Instance.new("TextButton")
        Button.Name = "Page_" .. Page.Title
        Button.AutoButtonColor = false
        Button.BorderSizePixel = 0
        Button.BackgroundTransparency = if Active then 0 else 1
        Button.LayoutOrder = Order
        Button.Size = UDim2.new(1, -4, 0, 28)
        Button.Text = ""
        Button.ZIndex = 30
        Button.Parent = self._listScroll

        ApplyScheme(Library, Button, {
            BackgroundColor3 = if Active then "AccentColor" else "MainColor",
            TextColor3 = "FontColor",
        })

        local Icon = if Library.GetCustomIcon then Library:GetCustomIcon(Page.Icon) else nil
        local LeftInset = 8

        if Icon then
            local IconImage = Instance.new("ImageLabel")
            IconImage.BackgroundTransparency = 1
            IconImage.Size = UDim2.fromOffset(14, 14)
            IconImage.AnchorPoint = Vector2.new(0, 0.5)
            IconImage.Position = UDim2.new(0, 8, 0.5, 0)
            IconImage.ZIndex = 31
            IconImage.Parent = Button
            ApplyScheme(Library, IconImage, {
                ImageColor3 = if Active then "WhiteColor" else "FontColor",
            })
            if Library.ApplyLucideIcon then
                Library:ApplyLucideIcon(IconImage, Icon)
            else
                IconImage.Image = Icon.Url
            end
            LeftInset = 28
        end

        local Label = Instance.new("TextLabel")
        Label.BackgroundTransparency = 1
        Label.Position = UDim2.fromOffset(LeftInset, 0)
        Label.Size = UDim2.new(1, -(LeftInset + 6), 1, 0)
        Label.Text = Page.Title
        Label.TextSize = 13
        Label.TextXAlignment = Enum.TextXAlignment.Left
        Label.TextTruncate = Enum.TextTruncate.AtEnd
        Label.Font = if Library.Scheme and Library.Scheme.Font then Library.Scheme.Font else Enum.Font.Code
        Label.ZIndex = 31
        Label.Parent = Button
        ApplyScheme(Library, Label, {
            TextColor3 = if Active then "WhiteColor" else "FontColor",
        })

        Button.Activated:Connect(function()
            self:_SelectPage(Page.Title)
        end)

        return Button
    end

    function HelpCenter:_RenderPageList()
        if not self._listScroll then
            return
        end

        for _, Child in ipairs(self._listScroll:GetChildren()) do
            if Child:IsA("TextButton") or Child:IsA("TextLabel") then
                Child:Destroy()
            end
        end

        local Query = self._query or ""
        self._filtered = {}
        for _, Page in ipairs(self._allPages or {}) do
            if self:_MatchesQuery(Page, Query) then
                table.insert(self._filtered, Page)
            end
        end

        local Order = 0
        for _, Page in ipairs(self._filtered) do
            Order += 1
            self:_CreatePageButton(Page, Order)
        end

        if #self._filtered == 0 then
            local Empty = Instance.new("TextLabel")
            Empty.BackgroundTransparency = 1
            Empty.LayoutOrder = 1
            Empty.Size = UDim2.new(1, -8, 0, 24)
            Empty.Text = "No matching pages"
            Empty.TextSize = 12
            Empty.TextXAlignment = Enum.TextXAlignment.Left
            Empty.ZIndex = 30
            Empty.Parent = self._listScroll
            ApplyScheme(self.Library, Empty, {
                TextColor3 = "FontColor",
            })
        end
    end

    function HelpCenter:_SelectPage(Title: string?)
        local Pages = self._allPages or {}
        local Target = nil

        if Title then
            for _, Page in ipairs(Pages) do
                if Page.Title == Title then
                    Target = Page
                    break
                end
            end
        end

        if not Target then
            for _, Page in ipairs(Pages) do
                Target = Page
                break
            end
        end

        if not Target then
            self.CurrentPage = nil
            if self._body then
                self._body.Text = "<b>No help pages available.</b>"
            end
            return
        end

        self.CurrentPage = Target.Title

        if self._body then
            local Accent = (self.Library.Scheme and self.Library.Scheme.AccentColor) or Color3.fromRGB(125, 85, 255)
            self._body.Text = FormatContent(Target.Content, ColorToHex(Accent))
        end

        if self._bodyScroll then
            pcall(function()
                self._bodyScroll.CanvasPosition = Vector2.zero
            end)
        end

        self:_RenderPageList()
    end

    function HelpCenter:_SetQuery(Query: string?)
        self._query = string.lower(tostring(Query or ""))
        if self.Opened then
            self:_RenderPageList()
        end
    end

    function HelpCenter:Search(Query: string?)
        local Text = tostring(Query or "")
        self._query = string.lower(Text)

        if self._searchBox and self._searchBox.Text ~= Text then
            self._searchBox.Text = Text
        end

        local Results = {}
        for _, Page in ipairs(self:_GetAllPages()) do
            if self:_MatchesQuery(Page, self._query) then
                table.insert(Results, Page.Title)
            end
        end

        if self.Opened then
            self._allPages = self:_GetAllPages()
            self:_RenderPageList()
        end

        return Results
    end

    function HelpCenter:_FitPanel()
        local Panel = self._panel
        if not Panel then
            return
        end

        local Camera = Workspace.CurrentCamera
        local Viewport = if Camera then Camera.ViewportSize else Vector2.new(1280, 720)
        local Width = math.clamp(Viewport.X - 60, 420, 680)
        local Height = math.clamp(Viewport.Y - 60, 320, 460)
        Panel.Size = UDim2.fromOffset(Width, Height)
    end

    function HelpCenter:EnsureUI()
        local Library = self.Library
        if not Library then
            return false
        end

        local Parent = Library.Overlay or Library.ScreenGui
        if not Parent then
            return false
        end

        if self._root and self._root.Parent == Parent then
            return true
        end

        if self._root then
            pcall(function()
                self._root:Destroy()
            end)
            self._root = nil
        end

        local Root = Instance.new("Frame")
        Root.Name = "ObsidianHelpCenter"
        Root.BackgroundTransparency = 1
        Root.Size = UDim2.fromScale(1, 1)
        Root.Visible = false
        Root.ZIndex = 25
        Root.Parent = Parent

        local Backdrop = Instance.new("TextButton")
        Backdrop.Name = "Backdrop"
        Backdrop.AutoButtonColor = false
        Backdrop.BorderSizePixel = 0
        Backdrop.Text = ""
        Backdrop.BackgroundTransparency = 0.45
        Backdrop.Size = UDim2.fromScale(1, 1)
        Backdrop.ZIndex = 26
        Backdrop.Parent = Root
        ApplyScheme(Library, Backdrop, {
            BackgroundColor3 = "BackgroundColor",
        })
        Backdrop.Activated:Connect(function()
            self:Close()
        end)

        local Panel = Instance.new("Frame")
        Panel.Name = "Panel"
        Panel.Active = true
        Panel.AnchorPoint = Vector2.new(0.5, 0.5)
        Panel.Position = UDim2.fromScale(0.5, 0.5)
        Panel.Size = UDim2.fromOffset(620, 430)
        Panel.BorderSizePixel = 0
        Panel.ZIndex = 27
        Panel.Parent = Root
        ApplyScheme(Library, Panel, {
            BackgroundColor3 = "MainColor",
        })

        local PanelCorner = Instance.new("UICorner")
        PanelCorner.CornerRadius = UDim.new(0, Library.CornerRadius or 4)
        PanelCorner.Parent = Panel
        if typeof(Library.Corners) == "table" then
            table.insert(Library.Corners, PanelCorner)
        end

        if Library.AddOutline then
            pcall(function()
                Library:AddOutline(Panel)
            end)
        end

        local Font = if Library.Scheme and Library.Scheme.Font then Library.Scheme.Font else Enum.Font.Code

        local Title = Instance.new("TextLabel")
        Title.Name = "Title"
        Title.BackgroundTransparency = 1
        Title.Position = UDim2.new(0, 16, 0, 12)
        Title.Size = UDim2.new(1, -64, 0, 22)
        Title.Text = "Help Center"
        Title.TextSize = 16
        Title.TextXAlignment = Enum.TextXAlignment.Left
        Title.Font = Font
        Title.ZIndex = 29
        Title.Parent = Panel
        ApplyScheme(Library, Title, {
            TextColor3 = "FontColor",
        })

        local CloseButton = Instance.new("TextButton")
        CloseButton.Name = "Close"
        CloseButton.AutoButtonColor = false
        CloseButton.BorderSizePixel = 0
        CloseButton.AnchorPoint = Vector2.new(1, 0)
        CloseButton.Position = UDim2.new(1, -12, 0, 10)
        CloseButton.Size = UDim2.fromOffset(24, 24)
        CloseButton.Text = "X"
        CloseButton.TextSize = 13
        CloseButton.Font = Font
        CloseButton.ZIndex = 29
        CloseButton.Parent = Panel
        ApplyScheme(Library, CloseButton, {
            BackgroundColor3 = "BackgroundColor",
            TextColor3 = "FontColor",
        })
        CloseButton.Activated:Connect(function()
            self:Close()
        end)

        local CloseCorner = Instance.new("UICorner")
        CloseCorner.CornerRadius = UDim.new(0, math.max(2, math.floor((Library.CornerRadius or 4) / 2)))
        CloseCorner.Parent = CloseButton

        local SearchBox = Instance.new("TextBox")
        SearchBox.Name = "Search"
        SearchBox.BackgroundTransparency = 0
        SearchBox.BorderSizePixel = 0
        SearchBox.ClearTextOnFocus = false
        SearchBox.PlaceholderText = "Search help topics..."
        SearchBox.PlaceholderColor3 = Color3.fromRGB(140, 140, 140)
        SearchBox.Text = ""
        SearchBox.TextSize = 13
        SearchBox.TextXAlignment = Enum.TextXAlignment.Left
        SearchBox.Font = Font
        SearchBox.Position = UDim2.new(0, 12, 0, 42)
        SearchBox.Size = UDim2.new(1, -24, 0, 30)
        SearchBox.ZIndex = 29
        SearchBox.Parent = Panel
        ApplyScheme(Library, SearchBox, {
            BackgroundColor3 = "BackgroundColor",
            TextColor3 = "FontColor",
        })

        local SearchPadding = Instance.new("UIPadding")
        SearchPadding.PaddingLeft = UDim.new(0, 8)
        SearchPadding.PaddingRight = UDim.new(0, 8)
        SearchPadding.Parent = SearchBox

        local SearchCorner = Instance.new("UICorner")
        SearchCorner.CornerRadius = UDim.new(0, math.max(2, math.floor((Library.CornerRadius or 4) / 2)))
        SearchCorner.Parent = SearchBox

        SearchBox.Changed:Connect(function(Property: string)
            if Property == "Text" then
                self:_SetQuery(SearchBox.Text)
            end
        end)

        local ListScroll = Instance.new("ScrollingFrame")
        ListScroll.Name = "Pages"
        ListScroll.BackgroundTransparency = 1
        ListScroll.BorderSizePixel = 0
        ListScroll.ScrollBarThickness = 3
        ListScroll.Position = UDim2.new(0, 12, 0, 82)
        ListScroll.Size = UDim2.new(0, 180, 1, -94)
        ListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        pcall(function()
            ListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        end)
        ListScroll.ZIndex = 28
        ListScroll.Parent = Panel
        ApplyScheme(Library, ListScroll, {
            ScrollBarImageColor3 = "AccentColor",
        })

        local ListLayout = Instance.new("UIListLayout")
        ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
        ListLayout.Padding = UDim.new(0, 4)
        ListLayout.Parent = ListScroll

        local BodyScroll = Instance.new("ScrollingFrame")
        BodyScroll.Name = "Body"
        BodyScroll.BackgroundTransparency = 1
        BodyScroll.BorderSizePixel = 0
        BodyScroll.ScrollBarThickness = 3
        BodyScroll.Position = UDim2.new(0, 204, 0, 82)
        BodyScroll.Size = UDim2.new(1, -216, 1, -94)
        BodyScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        pcall(function()
            BodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        end)
        BodyScroll.ZIndex = 28
        BodyScroll.Parent = Panel
        ApplyScheme(Library, BodyScroll, {
            ScrollBarImageColor3 = "AccentColor",
        })

        local Body = Instance.new("TextLabel")
        Body.Name = "Content"
        Body.BackgroundTransparency = 1
        Body.RichText = true
        Body.TextWrapped = true
        Body.TextXAlignment = Enum.TextXAlignment.Left
        Body.TextYAlignment = Enum.TextYAlignment.Top
        Body.AutomaticSize = Enum.AutomaticSize.Y
        Body.Size = UDim2.new(1, -10, 0, 0)
        Body.TextSize = 14
        Body.Text = ""
        Body.Font = Font
        Body.ZIndex = 29
        Body.Parent = BodyScroll
        ApplyScheme(Library, Body, {
            TextColor3 = "FontColor",
        })

        self._root = Root
        self._panel = Panel
        self._listScroll = ListScroll
        self._bodyScroll = BodyScroll
        self._body = Body
        self._searchBox = SearchBox
        return true
    end

    function HelpCenter:Open(PageName: string?)
        local Library = self:_AssertLibrary()

        if not self:EnsureUI() then
            if Library.Notify then
                pcall(function()
                    Library:Notify({
                        Title = "Help Center",
                        Description = "Create a window before opening the help overlay.",
                        Time = 3,
                        Type = "Warning",
                        Icon = "triangle-alert",
                    })
                end)
            end
            return false
        end

        self._allPages = self:_GetAllPages()
        self:_FitPanel()
        self._root.Visible = true
        self.Opened = true
        self:_SelectPage(PageName or self.CurrentPage)
        return true
    end

    function HelpCenter:Close()
        if self._root then
            self._root.Visible = false
        end
        self.Opened = false
        return self
    end

    function HelpCenter:Toggle(PageName: string?)
        if self.Opened then
            self:Close()
        else
            self:Open(PageName)
        end
        return self
    end

    function HelpCenter:Bind(Key: any)
        local Library = self:_AssertLibrary()

        if self._bindConnection then
            pcall(function()
                self._bindConnection:Disconnect()
            end)
            self._bindConnection = nil
        end

        local KeyCode = ParseKeyCode(Key)
        if not KeyCode then
            if Library.Notify then
                pcall(function()
                    Library:Notify({
                        Title = "Help Center",
                        Description = "Unknown keybind: " .. tostring(Key),
                        Time = 3,
                        Type = "Error",
                        Icon = "triangle-alert",
                    })
                end)
            end
            return false
        end

        self.BindKey = tostring(Key)
        self._bindConnection = UserInputService.InputBegan:Connect(function(Input: InputObject, GameProcessed: boolean)
            if GameProcessed then
                return
            end

            if Input.KeyCode == KeyCode then
                self:Toggle()
            elseif Input.KeyCode == Enum.KeyCode.Escape and self.Opened then
                self:Close()
            end
        end)

        if self._sectionLabel and self._sectionLabel.SetText then
            pcall(function()
                self._sectionLabel:SetText("Toggle help with " .. self.BindKey .. ".")
            end)
        end

        return true
    end

    function HelpCenter:BuildSection(tab: any)
        local Library = self:_AssertLibrary()
        if not tab then
            return nil
        end

        local Groupbox
        if tab.AddLeftGroupbox then
            Groupbox = tab:AddLeftGroupbox("Help Center", "book-open")
        elseif tab.AddRightGroupbox then
            Groupbox = tab:AddRightGroupbox("Help Center", "book-open")
        end

        if not Groupbox then
            return nil
        end

        Groupbox:AddLabel(
            string.format("Obsidian %s - docs, element hints and keybinds in one overlay.", self:_GetVersion()),
            true
        )

        Groupbox:AddButton({
            Text = "Open Help Center",
            Func = function()
                self:Open()
            end,
        })

        Groupbox:AddButton({
            Text = "Getting started",
            Func = function()
                self:Open("Getting started")
            end,
        })

        Groupbox:AddButton({
            Text = "Copy docs link",
            Func = function()
                local Copied = CopyToClipboard(DocsURL)
                if Library.Notify then
                    pcall(function()
                        Library:Notify({
                            Title = "Help Center",
                            Description = if Copied then "Copied " .. DocsURL else "Clipboard is unavailable.",
                            Time = 3,
                            Icon = "copy",
                            Type = if Copied then "Success" else "Warning",
                        })
                    end)
                end
            end,
        })

        self._sectionLabel = Groupbox:AddLabel(
            if self.BindKey then "Toggle help with " .. tostring(self.BindKey) .. "." else "No keybind set - call HelpCenter:Bind(\"F1\").",
            true
        )

        return Groupbox
    end

    function HelpCenter:Destroy()
        if self._bindConnection then
            pcall(function()
                self._bindConnection:Disconnect()
            end)
            self._bindConnection = nil
        end

        if self._root then
            pcall(function()
                self._root:Destroy()
            end)
            self._root = nil
        end

        self.Opened = false
        self._panel = nil
        self._listScroll = nil
        self._bodyScroll = nil
        self._body = nil
        self._searchBox = nil
        self._sectionLabel = nil
    end
end

getgenv().ObsidianHelpCenter = HelpCenter
return HelpCenter
