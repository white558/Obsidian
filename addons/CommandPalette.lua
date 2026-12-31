local cloneref = (cloneref or clonereference or function(instance: any)
    return instance
end)

local UserInputService = cloneref(game:GetService("UserInputService"))
local TweenService = cloneref(game:GetService("TweenService"))

local CommandPalette = {
    Library = nil,

    Enabled = true,
    IncludeElements = true,
    IncludeOptions = true,

    MaxResults = 60,
    MaxRecents = 8,
    MaxVisibleRows = 8,

    IsOpen = false,
    AppliedToTab = false,

    Commands = {},
    Recents = {},
    Index = {},
    Results = {},
    Selected = 0,
    Query = "",
}

local DefaultStyle = {
    Width = 540,
    MaxVisibleRows = 8,
    RowHeight = 34,
    RowGap = 2,
    SearchHeight = 44,
    FooterHeight = 26,
    ListPadding = 6,
    Padding = 10,

    IconSize = 18,
    SearchIconSize = 16,
    SearchIconGap = 8,
    CategoryWidth = 96,

    TextSize = 14,
    ContextTextSize = 11,
    SearchTextSize = 15,
    CategoryTextSize = 11,
    HintTextSize = 12,
    FooterTextSize = 12,

    CornerRadius = "CornerRadius",

    PanelColor = "MainColor",
    BackdropColor = "BackgroundColor",
    OutlineColor = "OutlineColor",
    AccentColor = "AccentColor",
    FontColor = "FontColor",
    ScrollBarColor = "AccentColor",

    BackdropTransparency = 0.45,
    PanelStrokeTransparency = 0.15,
    MutedTransparency = 0.45,
    FaintTransparency = 0.65,
    RowTransparency = 1,
    RowSelectedTransparency = 0.78,
    ScrollBarTransparency = 0.3,
}

local KeyAliases = {
    ["Space"] = Enum.KeyCode.Space,
    ["Enter"] = Enum.KeyCode.Return,
    ["Return"] = Enum.KeyCode.Return,
    ["Esc"] = Enum.KeyCode.Escape,
    ["Escape"] = Enum.KeyCode.Escape,
    ["Up"] = Enum.KeyCode.Up,
    ["Down"] = Enum.KeyCode.Down,
    ["Left"] = Enum.KeyCode.Left,
    ["Right"] = Enum.KeyCode.Right,
    ["Backspace"] = Enum.KeyCode.Backspace,
    ["Tab"] = Enum.KeyCode.Tab,
    ["Delete"] = Enum.KeyCode.Delete,
    ["Home"] = Enum.KeyCode.Home,
    ["End"] = Enum.KeyCode.End,
    ["PageUp"] = Enum.KeyCode.PageUp,
    ["PageDown"] = Enum.KeyCode.PageDown,
}

local ModifierDisplayOrder = { "Ctrl", "Shift", "Alt" }

local QueryCache = {}

local function ToKeyCode(Value)
    if typeof(Value) == "EnumItem" then
        return Value
    end

    if typeof(Value) ~= "string" or Value == "" then
        return nil
    end

    local Alias = KeyAliases[Value] or KeyAliases[string.upper(string.sub(Value, 1, 1)) .. string.sub(Value, 2)]
    if Alias then
        return Alias
    end

    local Ok, KeyCode = pcall(function()
        return Enum.KeyCode[Value]
    end)
    if Ok and KeyCode then
        return KeyCode
    end

    Ok, KeyCode = pcall(function()
        return Enum.KeyCode[string.upper(Value)]
    end)
    if Ok and KeyCode then
        return KeyCode
    end

    return nil
end

local function ToModifierName(Value)
    if typeof(Value) == "EnumItem" then
        if Value == Enum.KeyCode.LeftControl or Value == Enum.KeyCode.RightControl then
            return "Ctrl"
        elseif Value == Enum.KeyCode.LeftShift or Value == Enum.KeyCode.RightShift then
            return "Shift"
        elseif Value == Enum.KeyCode.LeftAlt or Value == Enum.KeyCode.RightAlt then
            return "Alt"
        end

        return nil
    end

    if typeof(Value) ~= "string" then
        return nil
    end

    local Name = string.lower(Value)
    if Name == "ctrl" or Name == "control" or Name == "lctrl" or Name == "rctrl" or Name == "lcontrol" or Name == "rcontrol" then
        return "Ctrl"
    elseif Name == "shift" or Name == "lshift" or Name == "rshift" then
        return "Shift"
    elseif Name == "alt" or Name == "lalt" or Name == "ralt" then
        return "Alt"
    end

    return nil
end

local function NormalizeModifiers(Modifiers)
    local Set = {}

    if typeof(Modifiers) == "string" then
        local Name = ToModifierName(Modifiers)
        if Name then
            Set[Name] = true
        end
    elseif typeof(Modifiers) == "table" then
        for _, Value in Modifiers do
            local Name = ToModifierName(Value)
            if Name then
                Set[Name] = true
            end
        end
    end

    return Set
end

local function SchemeColor(Library, Key, Fallback)
    if typeof(Key) == "Color3" then
        return Key
    end

    local Scheme = Library and Library.Scheme
    if Scheme and Key then
        local Value = Scheme[Key]
        if typeof(Value) == "Color3" then
            return Value
        end
    end

    return Fallback or Color3.new(1, 1, 1)
end

local function BlendColor(Library, ColorKey, Alpha)
    local Color = SchemeColor(Library, ColorKey, Color3.new(1, 1, 1))
    local Base = SchemeColor(Library, "MainColor", Color3.new(0, 0, 0))
    return Base:Lerp(Color, math.clamp(Alpha, 0, 1))
end

local function ResolveStyle(Library, Info)
    local Style = {}
    for Key, Value in DefaultStyle do
        Style[Key] = Value
    end

    if Library and typeof(Library.ResolveStyle) == "function" then
        local Ok, Overrides = pcall(Library.ResolveStyle, Library, "CommandPalette", Info or {})
        if Ok and typeof(Overrides) == "table" then
            for Key, Value in Overrides do
                if Value ~= nil then
                    Style[Key] = Value
                end
            end
        end
    end

    if Library and typeof(Library.Style) == "table" and typeof(Library.Style.CommandPalette) == "table" then
        for Key, Value in Library.Style.CommandPalette do
            if Value ~= nil then
                Style[Key] = Value
            end
        end
    end

    return Style
end

local function ResolveCornerRadius(Library, Value)
    local Base = tonumber(Library and Library.CornerRadius) or 4

    if typeof(Value) == "UDim" then
        return Value
    elseif typeof(Value) == "number" then
        return UDim.new(0, math.max(Value, 0))
    elseif Value == "Half" then
        return UDim.new(0, math.max(Base / 2, 0))
    elseif Value == "Full" then
        return Base > 0 and UDim.new(1, 0) or UDim.new(0, 0)
    elseif Value == "CornerRadiusPlus2" then
        return UDim.new(0, Base + 2)
    end

    return UDim.new(0, Base)
end

local function Create(Library, ClassName, Properties)
    local InstanceGG = Instance.new(ClassName)
    local Registry = nil
    local Parent = nil
    local Scheme = Library and Library.Scheme

    for Key, Value in Properties do
        if Key == "Parent" then
            Parent = Value
        elseif typeof(Value) == "function" then
            InstanceGG[Key] = Value()
            Registry = Registry or {}
            Registry[Key] = Value
        elseif typeof(Value) == "string" and Scheme and Key ~= "Name" and Key ~= "Text" and Key ~= "PlaceholderText" then
            local SchemeValue = Scheme[Value]
            if SchemeValue ~= nil then
                InstanceGG[Key] = SchemeValue
                Registry = Registry or {}
                Registry[Key] = Value
            else
                InstanceGG[Key] = Value
            end
        else
            InstanceGG[Key] = Value
        end
    end

    if Registry and Library and typeof(Library.AddToRegistry) == "function" then
        Library:AddToRegistry(InstanceGG, Registry)
    end

    if Parent then
        if typeof(Parent) == "function" then
            Parent = Parent()
        end
        InstanceGG.Parent = Parent
    end

    return InstanceGG
end

local function ApplyFont(Library, TextObject)
    local Font = Library and Library.Scheme and Library.Scheme.Font
    if Font == nil then
        return
    end

    local Ok = pcall(function()
        TextObject.FontFace = Font
    end)
    if not Ok then
        pcall(function()
            TextObject.Font = Enum.Font.Code
        end)
    end
end

local function GetIconObject(Library, IconName)
    if not Library or IconName == nil then
        return nil
    end

    if typeof(Library.GetCustomIcon) == "function" then
        local Ok, Icon = pcall(Library.GetCustomIcon, Library, IconName)
        if Ok and Icon then
            return Icon
        end
    end

    if typeof(Library.GetIcon) == "function" then
        local Ok, Icon = pcall(Library.GetIcon, Library, IconName)
        if Ok and Icon then
            return Icon
        end
    end

    return nil
end

local function ApplyIcon(Library, ImageGui, IconName)
    if not ImageGui or IconName == nil then
        return false
    end

    local Icon = GetIconObject(Library, IconName)
    if not Icon then
        return false
    end

    if typeof(Library.ApplyLucideIcon) == "function" then
        local Ok = pcall(Library.ApplyLucideIcon, Library, ImageGui, Icon)
        if Ok then
            return true
        end
    end

    local Ok = pcall(function()
        ImageGui.Image = Icon.Url or ImageGui.Image
        ImageGui.ImageRectOffset = Icon.ImageRectOffset or ImageGui.ImageRectOffset
        ImageGui.ImageRectSize = Icon.ImageRectSize or ImageGui.ImageRectSize
    end)

    return Ok
end

local function FlashElement(Library, Element)
    local Holder = Element and (Element.Holder or Element.Container or Element.Base)
    if not Holder or not Holder.Parent then
        return
    end

    local Stroke = Instance.new("UIStroke")
    Stroke.Color = SchemeColor(Library, "AccentColor", Color3.fromRGB(125, 85, 255))
    Stroke.Thickness = 1.5
    Stroke.Transparency = 0

    if not pcall(function()
        Stroke.Parent = Holder
    end) then
        Stroke:Destroy()
        return
    end

    local Tween = TweenService:Create(
        Stroke,
        TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { Transparency = 1 }
    )
    Tween:Play()
    Tween.Completed:Once(function()
        if Stroke and Stroke.Parent then
            Stroke:Destroy()
        end
    end)
    task.delay(1.2, function()
        if Stroke and Stroke.Parent then
            Stroke:Destroy()
        end
    end)
end

local function JumpTo(Library, Tab, SubTab, Element)
    local Window = (Tab and Tab.Window) or Library.Window
    if Window and typeof(Window.Toggle) == "function" then
        pcall(Window.Toggle, Window, true)
    elseif typeof(Library.Toggle) == "function" then
        pcall(Library.Toggle, Library, true)
    end

    if Tab and typeof(Tab.Show) == "function" then
        pcall(Tab.Show, Tab)
    end

    if SubTab and typeof(SubTab.Show) == "function" then
        pcall(SubTab.Show, SubTab)
    end

    if Element then
        FlashElement(Library, Element)
    end
end

local function NormalizeText(Text)
    return string.lower(tostring(Text or ""))
end

local function ScoreText(Haystack, Needle)
    if Haystack == "" or Needle == "" then
        return nil
    end

    local Start = string.find(Haystack, Needle, 1, true)
    if Start then
        local Score = 1000 - math.min(Start - 1, 100) * 4 + #Needle * 12
        if Start == 1 then
            Score += 300
        end
        local Prev = Start > 1 and string.sub(Haystack, Start - 1, Start - 1) or ""
        if Prev == "" or string.match(Prev, "[%s%p_]") ~= nil then
            Score += 150
        end
        return Score
    end

    if #Needle > #Haystack then
        return nil
    end

    local NeedleIdx = 1
    local NeedleLen = #Needle
    local Score = 0
    local Run = 0
    local LastMatch = 0

    for HaystackIdx = 1, #Haystack do
        if NeedleIdx > NeedleLen then
            break
        end
        if string.sub(Haystack, HaystackIdx, HaystackIdx) == string.sub(Needle, NeedleIdx, NeedleIdx) then
            local Prev = HaystackIdx > 1 and string.sub(Haystack, HaystackIdx - 1, HaystackIdx - 1) or ""
            local Boundary = HaystackIdx == 1 or string.match(Prev, "[%s%p_]") ~= nil
            Run = (LastMatch == HaystackIdx - 1) and (Run + 1) or 1
            Score += 1 + (Boundary and 6 or 0) + math.min(Run - 1, 5) * 3
            LastMatch = HaystackIdx
            NeedleIdx += 1
        end
    end

    if NeedleIdx <= NeedleLen then
        return nil
    end

    return Score
end

local function GetTokens(Query)
    local Cached = QueryCache[Query]
    if Cached then
        return Cached
    end

    local Tokens = {}
    for Token in string.gmatch(Query, "%S+") do
        table.insert(Tokens, Token)
    end

    if #QueryCache > 64 then
        QueryCache = {}
    end
    QueryCache[Query] = Tokens

    return Tokens
end

function CommandPalette:SetLibrary(Library)
    if self.Library ~= Library then
        self:_DisconnectInput()
        self._UnloadHooked = false
    end

    self.Library = Library

    if Library and typeof(Library.OnUnload) == "function" and not self._UnloadHooked then
        self._UnloadHooked = true
        local Ok = pcall(function()
            Library:OnUnload(function()
                self:Destroy()
            end)
        end)
        if not Ok then
            self._UnloadHooked = false
        end
    end

    self:_ConnectInput()

    return self
end

function CommandPalette:Bind(Key, Modifiers)
    if typeof(Key) == "string" and string.find(Key, "+", 1, true) then
        local Parts = string.split(Key, "+")
        local ParsedModifiers = {}

        for Index = 1, #Parts do
            local Part = string.match(Parts[Index], "^%s*(.-)%s*$") or ""
            if Index < #Parts then
                table.insert(ParsedModifiers, Part)
            else
                Key = Part
            end
        end

        Modifiers = ParsedModifiers
    end

    local KeyCode = ToKeyCode(Key)
    self.KeyName = typeof(Key) == "string" and Key or (KeyCode and KeyCode.Name) or "None"
    self.KeyCode = KeyCode
    self.Modifiers = NormalizeModifiers(Modifiers)

    self:_UpdateHint()

    return self
end

function CommandPalette:GetBinding()
    local Parts = {}
    for _, Name in ModifierDisplayOrder do
        if self.Modifiers and self.Modifiers[Name] then
            table.insert(Parts, Name)
        end
    end
    table.insert(Parts, self.KeyName or "None")
    return table.concat(Parts, " + ")
end

function CommandPalette:_GetKeyPickerModifiers()
    local Modifiers = {}
    if self.Modifiers and self.Modifiers.Ctrl then
        table.insert(Modifiers, "LCtrl")
    end
    if self.Modifiers and self.Modifiers.Shift then
        table.insert(Modifiers, "LShift")
    end
    if self.Modifiers and self.Modifiers.Alt then
        table.insert(Modifiers, "LAlt")
    end
    return Modifiers
end

function CommandPalette:_MatchesBind(KeyCode)
    if not self.KeyCode or KeyCode ~= self.KeyCode then
        return false
    end

    local function IsDown(KeyCodeList)
        for _, Code in KeyCodeList do
            local Ok, Down = pcall(function()
                return UserInputService:IsKeyDown(Code)
            end)
            if Ok and Down then
                return true
            end
        end
        return false
    end

    local Held = {
        Ctrl = IsDown({ Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl }),
        Shift = IsDown({ Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift }),
        Alt = IsDown({ Enum.KeyCode.LeftAlt, Enum.KeyCode.RightAlt }),
    }

    for Name, Down in Held do
        local Required = self.Modifiers and self.Modifiers[Name] == true
        if Required ~= Down then
            return false
        end
    end

    return true
end

function CommandPalette:_ConnectInput()
    if self._InputConnection then
        return
    end

    self._InputConnection = UserInputService.InputBegan:Connect(function(Input, Processed)
        self:_HandleInput(Input, Processed)
    end)
end

function CommandPalette:_DisconnectInput()
    if self._InputConnection then
        pcall(function()
            self._InputConnection:Disconnect()
        end)
        self._InputConnection = nil
    end
end

function CommandPalette:_HandleInput(Input, Processed)
    local Library = self.Library
    if not Library or Library.Unloaded then
        return
    end
    if Input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end

    local KeyCode = Input.KeyCode

    if self.IsOpen then
        if KeyCode == self.KeyCode and self:_MatchesBind(KeyCode) then
            self:Close()
            return
        end
        if KeyCode == Enum.KeyCode.Escape then
            self:Close()
            return
        elseif KeyCode == Enum.KeyCode.Down then
            self:_MoveSelection(1)
            return
        elseif KeyCode == Enum.KeyCode.Up then
            self:_MoveSelection(-1)
            return
        elseif KeyCode == Enum.KeyCode.Return or KeyCode == Enum.KeyCode.KeypadEnter then
            self:_ActivateSelection()
            return
        end
        return
    end

    if Processed then
        return
    end
    if Library.IsRobloxFocused == false then
        return
    end
    if not self.Enabled then
        return
    end
    if not self:_MatchesBind(KeyCode) then
        return
    end
    if UserInputService:GetFocusedTextBox() then
        return
    end

    self:Open()
end

function CommandPalette:AddCommand(Command)
    if typeof(Command) ~= "table" then
        error("CommandPalette:AddCommand expects a table", 2)
    end
    if not (Command.Name or Command.Text) then
        error("CommandPalette:AddCommand requires a Name", 2)
    end

    local Entry = {
        Id = Command.Id or Command.Name or Command.Text,
        Name = Command.Name or Command.Text,
        Category = Command.Category or "Command",
        Hint = Command.Hint,
        Keywords = Command.Keywords,
        Icon = Command.Icon,
        Callback = Command.Callback,
        Enabled = Command.Enabled,
        Custom = true,
    }

    table.insert(self.Commands, Entry)
    self.Dirty = true

    if self.IsOpen then
        self:Refresh()
    end

    return Entry
end

function CommandPalette:RemoveCommand(NameOrId)
    local Removed = 0

    for Index = #self.Commands, 1, -1 do
        local Command = self.Commands[Index]
        if Command.Name == NameOrId or Command.Id == NameOrId then
            table.remove(self.Commands, Index)
            Removed += 1
        end
    end

    self.Dirty = true

    if self.IsOpen and Removed > 0 then
        self:Refresh()
    end

    return Removed
end

function CommandPalette:ClearCommands()
    table.clear(self.Commands)
    self.Dirty = true
    if self.IsOpen then
        self:Refresh()
    end
end

function CommandPalette:SetEnabled(Enabled)
    self.Enabled = Enabled ~= false
    if not self.Enabled then
        self:Close()
    end
    return self.Enabled
end

function CommandPalette:_PushRecent(Entry)
    if not Entry or not Entry.Id then
        return
    end

    for Index = #self.Recents, 1, -1 do
        if self.Recents[Index] == Entry.Id then
            table.remove(self.Recents, Index)
        end
    end

    table.insert(self.Recents, 1, Entry.Id)

    while #self.Recents > (self.MaxRecents or 8) do
        table.remove(self.Recents)
    end
end

function CommandPalette:_RebuildIndex()
    local Library = self.Library
    local Entries = {}
    local Ids = {}
    local SeenElements = {}
    local ElementCount = 0

    local function NextId(Base)
        local Id = Base
        local Number = 1
        while Ids[Id] do
            Number += 1
            Id = Base .. "#" .. Number
        end
        Ids[Id] = true
        return Id
    end

    local function PushEntry(Entry)
        Entry.Id = NextId(Entry.Id or (tostring(Entry.Category) .. ":" .. tostring(Entry.Name)))
        table.insert(Entries, Entry)
    end

    for _, Command in self.Commands do
        if Command.Enabled ~= false and typeof(Command.Callback) == "function" then
            PushEntry({
                Id = "command:" .. tostring(Command.Id or Command.Name),
                Name = Command.Name,
                Category = Command.Category or "Command",
                Context = Command.Hint or "Custom command",
                Keywords = Command.Keywords,
                Icon = Command.Icon or "terminal",
                Run = Command.Callback,
            })
        end
    end

    if self.IncludeElements and Library then
        local function AddElement(Element, Tab, SubTab, Groupbox)
            if typeof(Element) ~= "table" or SeenElements[Element] then
                return
            end
            SeenElements[Element] = true

            if Element.Destroyed or Element.Visible == false then
                return
            end

            local Text = Element.Text
            if typeof(Text) ~= "string" or Text == "" then
                return
            end

            local ElementType = Element.Type or "Element"
            local Category, Icon, Run, IdKind

            if ElementType == "Toggle" or ElementType == "Checkbox" then
                Category = ElementType
                Icon = "toggle-right"
                IdKind = "Toggle"
                Run = function()
                    if Element.Disabled then
                        return
                    end
                    if typeof(Element.SetValue) == "function" then
                        Element:SetValue(not Element.Value)
                    end
                end
            elseif ElementType == "Button" or ElementType == "SubButton" then
                Category = "Button"
                Icon = "mouse-pointer-click"
                IdKind = "Button"
                Run = function()
                    if Element.Disabled then
                        return
                    end
                    if typeof(Element.Func) == "function" then
                        Element.Func()
                    elseif typeof(Element.Callback) == "function" then
                        Element.Callback()
                    end
                end
            elseif ElementType == "KeyPicker" then
                Category = "Keybind"
                Icon = "keyboard"
                IdKind = "Keybind"
                Run = function()
                    JumpTo(Library, Tab, SubTab, Element)
                end
            else
                if not self.IncludeOptions then
                    return
                end
                Category = tostring(ElementType)
                Icon = "sliders-horizontal"
                IdKind = "Option"
                Run = function()
                    JumpTo(Library, Tab, SubTab, Element)
                end
            end

            local ContextParts = {}
            if Tab and Tab.Name then
                table.insert(ContextParts, tostring(Tab.Name))
            end
            if SubTab and SubTab.Name then
                table.insert(ContextParts, tostring(SubTab.Name))
            end
            if Groupbox and Groupbox.Name then
                table.insert(ContextParts, tostring(Groupbox.Name))
            end

            local Context = table.concat(ContextParts, " / ")
            if Context == "" then
                Context = "Library element"
            end

            local Keywords = Context
            if Groupbox and Groupbox.Description then
                Keywords = Keywords .. " " .. tostring(Groupbox.Description)
            end

            ElementCount += 1
            PushEntry({
                Id = "element:" .. IdKind .. ":" .. Context .. ":" .. Text,
                Name = Text,
                Category = Category,
                Context = Context,
                Keywords = Keywords,
                Icon = Icon,
                Run = Run,
            })
        end

        local function WalkGroupboxes(Owner, Tab, SubTab)
            local Groupboxes = Owner.Groupboxes
            if typeof(Groupboxes) ~= "table" then
                return
            end

            for _, Groupbox in Groupboxes do
                if typeof(Groupbox) == "table" and not Groupbox.Destroyed then
                    local Elements = Groupbox.Elements
                    if typeof(Elements) == "table" then
                        for _, Element in Elements do
                            AddElement(Element, Tab, SubTab, Groupbox)
                        end
                    end
                end
            end
        end

        for _, Tab in Library.Tabs do
            if typeof(Tab) == "table" and not Tab.Destroyed then
                PushEntry({
                    Id = "tab:" .. tostring(Tab.Name),
                    Name = tostring(Tab.Name or "Tab"),
                    Category = "Tab",
                    Context = Tab.Description or "Jump to tab",
                    Keywords = "tab jump go open " .. tostring(Tab.Name or ""),
                    Icon = "layout-list",
                    Run = function()
                        JumpTo(Library, Tab, nil, nil)
                    end,
                })

                WalkGroupboxes(Tab, Tab, nil)

                if typeof(Tab.SubTabs) == "table" then
                    for _, SubTab in Tab.SubTabs do
                        if typeof(SubTab) == "table" and not SubTab.Destroyed then
                            PushEntry({
                                Id = "subtab:" .. tostring(Tab.Name) .. ":" .. tostring(SubTab.Name),
                                Name = tostring(SubTab.Name or "SubTab"),
                                Category = "SubTab",
                                Context = tostring(Tab.Name or "Tab"),
                                Keywords = "subtab tab jump " .. tostring(Tab.Name or "") .. " " .. tostring(SubTab.Name or ""),
                                Icon = "list-tree",
                                Run = function()
                                    JumpTo(Library, Tab, SubTab, nil)
                                end,
                            })

                            WalkGroupboxes(SubTab, Tab, SubTab)
                        end
                    end
                end
            end
        end

        for _, Toggle in Library.Toggles do
            AddElement(Toggle, nil, nil, nil)
        end

        for _, Button in Library.Buttons do
            if typeof(Button) == "table" and Button.Func ~= nil then
                AddElement(Button, nil, nil, nil)
            end
        end

        if self.IncludeOptions then
            for _, Option in Library.Options do
                AddElement(Option, nil, nil, nil)
            end
        end
    end

    local ById = {}
    for _, Entry in Entries do
        ById[Entry.Id] = Entry
    end

    self.Index = Entries
    self._ById = ById
    self._ElementCount = ElementCount
    self.Dirty = false
end

function CommandPalette:_ScoreEntry(Entry, Query)
    local Tokens = GetTokens(Query)
    if #Tokens == 0 then
        return 0
    end

    local Name = NormalizeText(Entry.Name)
    local Keywords = NormalizeText(Entry.Keywords)
    local Context = NormalizeText(Entry.Context)
    local Category = NormalizeText(Entry.Category)
    local Total = 0

    for _, Token in Tokens do
        local Best = nil

        local NameScore = ScoreText(Name, Token)
        if NameScore then
            Best = NameScore * 2
        end

        local KeywordScore = ScoreText(Keywords, Token)
        if KeywordScore then
            local Value = KeywordScore
            if not Best or Value > Best then
                Best = Value
            end
        end

        local ContextScore = ScoreText(Context, Token)
        if ContextScore then
            local Value = ContextScore * 0.6
            if not Best or Value > Best then
                Best = Value
            end
        end

        local CategoryScore = ScoreText(Category, Token)
        if CategoryScore then
            local Value = CategoryScore * 0.7
            if not Best or Value > Best then
                Best = Value
            end
        end

        if not Best then
            return nil
        end

        Total += Best
    end

    return Total
end

function CommandPalette:_Filter()
    if not self._List then
        return
    end

    local Query = NormalizeText(self.Query)
    local Entries = self.Index or {}
    local Scored = {}

    if Query == "" then
        local Used = {}
        local Position = 0

        for _, Id in self.Recents do
            local Entry = self._ById and self._ById[Id]
            if Entry and not Used[Entry] then
                Used[Entry] = true
                Position += 1
                table.insert(Scored, { Entry = Entry, Score = 1e6 - Position })
            end
        end

        for _, Entry in Entries do
            if not Used[Entry] then
                Position += 1
                table.insert(Scored, { Entry = Entry, Score = -Position })
            end
        end
    else
        for _, Entry in Entries do
            local Score = self:_ScoreEntry(Entry, Query)
            if Score then
                table.insert(Scored, { Entry = Entry, Score = Score })
            end
        end

        table.sort(Scored, function(A, B)
            if A.Score == B.Score then
                return tostring(A.Entry.Name) < tostring(B.Entry.Name)
            end
            return A.Score > B.Score
        end)
    end

    local Results = {}
    local Limit = math.min(#Scored, self.MaxResults or 60)
    for Index = 1, Limit do
        Results[Index] = Scored[Index].Entry
    end

    self.Results = Results
    self.Selected = #Results > 0 and 1 or 0
    self:_RenderResults()
end

function CommandPalette:_RenderResults()
    if not self._List then
        return
    end

    local Library = self.Library
    local Style = self.Style
    local Results = self.Results or {}
    local Count = #Results
    local RowSize = self._RowSize
    local VisibleRows = math.max(1, math.min(Count, Style.MaxVisibleRows or self.MaxVisibleRows or 8))

    local ListHeight
    local CanvasHeight
    if Count > 0 then
        ListHeight = VisibleRows * RowSize - Style.RowGap + Style.ListPadding * 2
        CanvasHeight = Count * RowSize - Style.RowGap + Style.ListPadding * 2
    else
        ListHeight = Style.RowHeight + Style.ListPadding * 2
        CanvasHeight = 0
    end

    self._List.Size = UDim2.new(1, 0, 0, ListHeight)
    self._List.CanvasSize = UDim2.new(0, 0, 0, CanvasHeight)
    self._Panel.Size = UDim2.fromOffset(Style.Width, Style.SearchHeight + 1 + ListHeight + Style.FooterHeight)

    for Index = 1, Count do
        local Row = self._Rows[Index]
        if not Row then
            Row = self:_CreateRow()
            self._Rows[Index] = Row
        elseif not Row.Parent then
            Row.Parent = self._List
        end

        local Entry = Results[Index]
        Row.LayoutOrder = Index
        Row.Visible = true
        Row.BackgroundTransparency = Style.RowTransparency
        Row._Entry = Entry
        Row._Index = Index
        Row._Name.Text = tostring(Entry.Name or "")
        Row._Context.Text = tostring(Entry.Context or "")
        Row._Category.Text = tostring(Entry.Category or "")

        Row._Icon.Visible = false
        if Entry.Icon then
            Row._Icon.Visible = ApplyIcon(Library, Row._Icon, Entry.Icon)
        end
    end

    for Index = Count + 1, #self._Rows do
        local Row = self._Rows[Index]
        if Row and Row.Parent then
            Row.Visible = false
            Row._Entry = nil
            Row.Parent = nil
        end
    end

    self._EmptyLabel.Visible = Count == 0
    self._FooterCount.Text = tostring(Count) .. (Count == 1 and " result" or " results")

    self:_UpdateSelection(false)
end

function CommandPalette:_UpdateSelection(Scroll)
    local Style = self.Style
    if not Style or not self._Rows then
        return
    end

    for Index, Row in self._Rows do
        if Row and Row.Parent then
            local IsSelected = Index == self.Selected and Row.Visible
            Row.BackgroundTransparency = IsSelected and Style.RowSelectedTransparency or Style.RowTransparency
        end
    end

    if not Scroll or not self.Selected or self.Selected < 1 then
        return
    end

    local Row = self._Rows[self.Selected]
    if not Row or not Row.Visible then
        return
    end

    local Top = Style.ListPadding + (self.Selected - 1) * self._RowSize
    local Bottom = Top + Style.RowHeight
    local ViewTop = self._List.CanvasPosition.Y
    local ViewHeight = self._List.AbsoluteSize.Y

    if ViewHeight <= 0 then
        return
    end

    if Top - Style.ListPadding < ViewTop then
        self._List.CanvasPosition = Vector2.new(0, math.max(Top - Style.ListPadding, 0))
    elseif Bottom + Style.ListPadding > ViewTop + ViewHeight then
        self._List.CanvasPosition = Vector2.new(0, math.max(Bottom + Style.ListPadding - ViewHeight, 0))
    end
end

function CommandPalette:_MoveSelection(Delta)
    local Count = #(self.Results or {})
    if Count == 0 then
        return
    end

    local Selected = self.Selected + Delta
    if Selected < 1 then
        Selected = Count
    elseif Selected > Count then
        Selected = 1
    end

    self.Selected = Selected
    self:_UpdateSelection(true)
end

function CommandPalette:_ActivateSelection()
    local Entry = self.Results and self.Results[self.Selected]
    if Entry then
        self:_RunEntry(Entry)
    end
end

function CommandPalette:_RunEntry(Entry)
    if not Entry or typeof(Entry.Run) ~= "function" then
        return
    end

    self:Close()
    self:_PushRecent(Entry)

    local Ok, Err = pcall(Entry.Run, Entry)
    if not Ok then
        warn(string.format("[Obsidian CommandPalette] Command %q failed: %s", tostring(Entry.Name), tostring(Err)))
    end
end

function CommandPalette:_SetQuery(Text)
    self.Query = typeof(Text) == "string" and Text or ""
    self:_Filter()
end

function CommandPalette:_UpdateHint()
    if self._Hint and self._Hint.Parent then
        self._Hint.Text = self:GetBinding()
    end
end

function CommandPalette:_UpdateCountLabel()
    if self._CountLabel and typeof(self._CountLabel.SetText) == "function" then
        pcall(self._CountLabel.SetText, self._CountLabel, string.format("Indexed: %d commands", #(self.Index or {})))
    end
end

function CommandPalette:Refresh()
    self:_RebuildIndex()
    self:_UpdateCountLabel()

    if self.IsOpen then
        self:_Filter()
    else
        self.Results = {}
        self.Selected = 0
    end

    return #(self.Index or {})
end

function CommandPalette:Open()
    local Library = self.Library
    if not Library or Library.Unloaded then
        return false
    end
    if not self.Enabled then
        return false
    end
    if self.IsOpen then
        return true
    end
    if not self:_EnsureUI() then
        return false
    end

    self.IsOpen = true
    if self._SearchBox then
        self._SearchBox.Text = ""
    end
    self.Query = ""
    self:Refresh()
    self:_UpdateHint()
    self._Root.Visible = true

    if self._SearchBox then
        pcall(function()
            self._SearchBox:CaptureFocus()
        end)
    end

    return true
end

function CommandPalette:Close()
    if not self.IsOpen then
        return false
    end

    self.IsOpen = false

    if self._SearchBox then
        pcall(function()
            self._SearchBox:ReleaseFocus()
        end)
    end

    if self._Root then
        self._Root.Visible = false
    end

    return true
end

function CommandPalette:Toggle()
    if self.IsOpen then
        self:Close()
    else
        self:Open()
    end
    return self.IsOpen
end

function CommandPalette:_CreateRow()
    local Library = self.Library
    local Style = self.Style

    local Row = Create(Library, "TextButton", {
        Name = "Row",
        AutoButtonColor = false,
        BackgroundColor3 = Style.AccentColor,
        BackgroundTransparency = Style.RowTransparency,
        BorderSizePixel = 0,
        Text = "",
        Size = UDim2.new(1, -(Style.Padding * 2), 0, Style.RowHeight),
        ZIndex = 504,
        Parent = self._List,
    })

    local Corner = Instance.new("UICorner")
    Corner.CornerRadius = ResolveCornerRadius(Library, Style.CornerRadius)
    Corner.Parent = Row
    if Library and typeof(Library.Corners) == "table" then
        table.insert(Library.Corners, Corner)
    end

    local RowIcon = Create(Library, "ImageLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(Style.IconSize, Style.IconSize),
        Position = UDim2.new(0, Style.Padding, 0.5, -Style.IconSize / 2),
        ImageColor3 = Style.FontColor,
        ImageTransparency = Style.MutedTransparency,
        Visible = false,
        ZIndex = 505,
        Parent = Row,
    })

    local TextLeft = Style.Padding + Style.IconSize + Style.SearchIconGap
    local TextWidth = -(TextLeft + Style.Padding + Style.CategoryWidth + 8)

    local NameLabel = Create(Library, "TextLabel", {
        BackgroundTransparency = 1,
        FontFace = "Font",
        Position = UDim2.fromOffset(TextLeft, 4),
        Size = UDim2.new(1, TextWidth, 0, 16),
        Text = "",
        TextColor3 = Style.FontColor,
        TextSize = Style.TextSize,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 505,
        Parent = Row,
    })
    ApplyFont(Library, NameLabel)

    local ContextLabel = Create(Library, "TextLabel", {
        BackgroundTransparency = 1,
        FontFace = "Font",
        Position = UDim2.fromOffset(TextLeft, 19),
        Size = UDim2.new(1, TextWidth, 0, 12),
        Text = "",
        TextColor3 = Style.FontColor,
        TextTransparency = Style.MutedTransparency,
        TextSize = Style.ContextTextSize,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 505,
        Parent = Row,
    })
    ApplyFont(Library, ContextLabel)

    local CategoryLabel = Create(Library, "TextLabel", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0.5),
        FontFace = "Font",
        Position = UDim2.new(1, -Style.Padding, 0.5, 0),
        Size = UDim2.new(0, Style.CategoryWidth, 1, 0),
        Text = "",
        TextColor3 = Style.FontColor,
        TextTransparency = Style.MutedTransparency,
        TextSize = Style.CategoryTextSize,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 505,
        Parent = Row,
    })
    ApplyFont(Library, CategoryLabel)

    Row._Icon = RowIcon
    Row._Name = NameLabel
    Row._Context = ContextLabel
    Row._Category = CategoryLabel

    Row.MouseEnter:Connect(function()
        if Row._Index and Row._Entry and Row.Visible and self.Selected ~= Row._Index then
            self.Selected = Row._Index
            self:_UpdateSelection(false)
        end
    end)

    Row.MouseButton1Click:Connect(function()
        if Row._Entry then
            self:_RunEntry(Row._Entry)
        end
    end)

    return Row
end

function CommandPalette:_EnsureUI()
    local Library = self.Library
    if not Library then
        return false
    end

    local Overlay = Library.Overlay
    if not Overlay or not Overlay.Parent then
        return false
    end

    if self._Root and self._Root.Parent and self._OverlayRef == Overlay then
        return true
    end

    self:_DestroyUI()

    local Style = ResolveStyle(Library, {})
    self.Style = Style
    self._RowSize = Style.RowHeight + Style.RowGap

    local Root = Create(Library, "Frame", {
        Name = "ObsidianCommandPalette",
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0, 0),
        Size = UDim2.fromScale(1, 1),
        Active = true,
        Visible = false,
        ZIndex = 500,
        Parent = Overlay,
    })

    local Backdrop = Create(Library, "TextButton", {
        Name = "Backdrop",
        AutoButtonColor = false,
        BackgroundColor3 = Style.BackdropColor,
        BackgroundTransparency = Style.BackdropTransparency,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        Text = "",
        Active = true,
        ZIndex = 500,
        Parent = Root,
    })
    Backdrop.MouseButton1Click:Connect(function()
        self:Close()
    end)

    local Panel = Create(Library, "Frame", {
        Name = "Panel",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(Style.Width, Style.SearchHeight + 1 + Style.RowHeight + Style.ListPadding * 2 + Style.FooterHeight),
        BackgroundColor3 = Style.PanelColor,
        BorderSizePixel = 0,
        ZIndex = 502,
        Parent = Root,
    })

    Create(Library, "UIStroke", {
        Color = Style.OutlineColor,
        Thickness = 1,
        Transparency = Style.PanelStrokeTransparency,
        Parent = Panel,
    })

    local PanelCorner = Instance.new("UICorner")
    PanelCorner.CornerRadius = ResolveCornerRadius(Library, Style.CornerRadius)
    PanelCorner.Parent = Panel
    if typeof(Library.Corners) == "table" then
        table.insert(Library.Corners, PanelCorner)
    end

    local PanelScale = Instance.new("UIScale")
    PanelScale.Scale = tonumber(Library.DPIScale) or 1
    PanelScale.Parent = Panel
    if typeof(Library.Scales) == "table" then
        table.insert(Library.Scales, PanelScale)
    end

    local SearchRow = Create(Library, "Frame", {
        Name = "SearchRow",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, Style.SearchHeight),
        ZIndex = 503,
        Parent = Panel,
    })

    local SearchIcon = Create(Library, "ImageLabel", {
        Name = "SearchIcon",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(Style.SearchIconSize, Style.SearchIconSize),
        Position = UDim2.new(0, Style.Padding, 0.5, -Style.SearchIconSize / 2),
        ImageColor3 = Style.FontColor,
        ImageTransparency = Style.MutedTransparency,
        ZIndex = 504,
        Parent = SearchRow,
    })
    ApplyIcon(Library, SearchIcon, "search")

    local HintWidth = 120

    local SearchBox = Create(Library, "TextBox", {
        Name = "SearchBox",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
        FontFace = "Font",
        PlaceholderColor3 = function()
            return BlendColor(Library, "FontColor", 0.55)
        end,
        PlaceholderText = "Search commands...",
        Text = "",
        TextColor3 = Style.FontColor,
        TextSize = Style.SearchTextSize,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(Style.Padding + Style.SearchIconSize + Style.SearchIconGap, 0),
        Size = UDim2.new(1, -(Style.Padding * 2 + Style.SearchIconSize + Style.SearchIconGap + HintWidth), 1, 0),
        ZIndex = 504,
        Parent = SearchRow,
    })
    ApplyFont(Library, SearchBox)

    local Hint = Create(Library, "TextLabel", {
        Name = "Hint",
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        FontFace = "Font",
        Position = UDim2.new(1, -Style.Padding, 0.5, 0),
        Size = UDim2.new(0, HintWidth, 1, 0),
        Text = self:GetBinding(),
        TextColor3 = Style.FontColor,
        TextTransparency = Style.FaintTransparency,
        TextSize = Style.HintTextSize,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 504,
        Parent = SearchRow,
    })
    ApplyFont(Library, Hint)

    Create(Library, "Frame", {
        Name = "Divider",
        BackgroundColor3 = Style.OutlineColor,
        BackgroundTransparency = 0.3,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, Style.SearchHeight),
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = 503,
        Parent = Panel,
    })

    local List = Create(Library, "ScrollingFrame", {
        Name = "List",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ClipsDescendants = true,
        Position = UDim2.fromOffset(0, Style.SearchHeight + 1),
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Style.ScrollBarColor,
        ScrollBarImageTransparency = Style.ScrollBarTransparency,
        Size = UDim2.new(1, 0, 0, Style.RowHeight + Style.ListPadding * 2),
        ZIndex = 503,
        Parent = Panel,
    })

    Create(Library, "UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, Style.RowGap),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = List,
    })

    Create(Library, "UIPadding", {
        PaddingBottom = UDim.new(0, Style.ListPadding),
        PaddingTop = UDim.new(0, Style.ListPadding),
        Parent = List,
    })

    local EmptyLabel = Create(Library, "TextLabel", {
        Name = "Empty",
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        FontFace = "Font",
        Position = UDim2.new(0.5, 0, 0, Style.SearchHeight + 1 + Style.RowHeight + Style.ListPadding),
        Size = UDim2.new(1, 0, 0, Style.RowHeight),
        Text = "No matching commands",
        TextColor3 = Style.FontColor,
        TextTransparency = Style.MutedTransparency,
        TextSize = Style.TextSize,
        Visible = false,
        ZIndex = 505,
        Parent = Panel,
    })
    ApplyFont(Library, EmptyLabel)

    local Footer = Create(Library, "Frame", {
        Name = "Footer",
        AnchorPoint = Vector2.new(0, 1),
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, Style.FooterHeight),
        ZIndex = 503,
        Parent = Panel,
    })

    local FooterHint = Create(Library, "TextLabel", {
        Name = "FooterHint",
        BackgroundTransparency = 1,
        FontFace = "Font",
        Position = UDim2.fromOffset(Style.Padding, 0),
        Size = UDim2.new(1, -(Style.Padding * 2), 1, 0),
        Text = "Up/Down Navigate   Enter Run   Esc Close",
        TextColor3 = Style.FontColor,
        TextTransparency = Style.FaintTransparency,
        TextSize = Style.FooterTextSize,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 504,
        Parent = Footer,
    })
    ApplyFont(Library, FooterHint)

    local FooterCount = Create(Library, "TextLabel", {
        Name = "FooterCount",
        AnchorPoint = Vector2.new(1, 0),
        BackgroundTransparency = 1,
        FontFace = "Font",
        Position = UDim2.new(1, -Style.Padding, 0, 0),
        Size = UDim2.new(0, 140, 1, 0),
        Text = "0 results",
        TextColor3 = Style.FontColor,
        TextTransparency = Style.MutedTransparency,
        TextSize = Style.FooterTextSize,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 504,
        Parent = Footer,
    })
    ApplyFont(Library, FooterCount)

    SearchBox.Changed:Connect(function(Property)
        if Property == "Text" then
            self:_SetQuery(SearchBox.Text)
        end
    end)

    self._Root = Root
    self._Backdrop = Backdrop
    self._Panel = Panel
    self._SearchBox = SearchBox
    self._Hint = Hint
    self._List = List
    self._EmptyLabel = EmptyLabel
    self._Footer = Footer
    self._FooterCount = FooterCount
    self._Rows = {}
    self._OverlayRef = Overlay

    return true
end

function CommandPalette:_DestroyUI()
    self.IsOpen = false

    if self._SearchBox then
        pcall(function()
            self._SearchBox:ReleaseFocus()
        end)
    end

    if self._Root then
        pcall(function()
            self._Root:Destroy()
        end)
    end

    self._Root = nil
    self._Backdrop = nil
    self._Panel = nil
    self._SearchBox = nil
    self._Hint = nil
    self._List = nil
    self._EmptyLabel = nil
    self._Footer = nil
    self._FooterCount = nil
    self._Rows = {}
    self._OverlayRef = nil
    self.Results = {}
    self.Selected = 0
end

function CommandPalette:Destroy()
    self:_DestroyUI()
    self:_DisconnectInput()
    self._UnloadHooked = false
    self.AppliedToTab = false
    self.AppliedToGroupbox = nil
    self._CountLabel = nil
    self._ById = nil
    self.Index = {}
    self.Dirty = true
end

function CommandPalette:Build(tab)
    assert(self.Library, "Must set CommandPalette.Library first!")
    assert(tab and tab.AddLeftGroupbox, "CommandPalette:Build expects a tab from the Library")

    if self.AppliedToTab and self.AppliedToGroupbox then
        return self.AppliedToGroupbox
    end

    local Groupbox = tab:AddLeftGroupbox("Command Palette", "search")
    self.AppliedToTab = true
    self.AppliedToGroupbox = Groupbox

    Groupbox:AddButton({
        Text = "Open Command Palette",
        Func = function()
            self:Open()
        end,
    }):AddKeyPicker("CommandPalette_Keybind", {
        Text = "Command palette hotkey",
        Default = self.KeyName or "K",
        DefaultModifiers = self:_GetKeyPickerModifiers(),
        Mode = "Press",
        Modes = { "Press" },
        NoUI = false,
        Changed = function(KeyCode, InputModifiers)
            if not KeyCode then
                return
            end

            local Names = {}
            for _, Modifier in InputModifiers or {} do
                table.insert(Names, Modifier)
            end

            self:Bind(KeyCode, Names)
        end,
    })

    Groupbox:AddToggle("CommandPalette_Enabled", {
        Text = "Enable Command Palette",
        Default = self.Enabled,
        Callback = function(Value)
            self:SetEnabled(Value)
        end,
    })

    Groupbox:AddToggle("CommandPalette_IndexElements", {
        Text = "Index library elements",
        Default = self.IncludeElements,
        Callback = function(Value)
            self.IncludeElements = Value ~= false
            self:Refresh()
        end,
    })

    Groupbox:AddToggle("CommandPalette_IndexOptions", {
        Text = "Index sliders, inputs & dropdowns",
        Default = self.IncludeOptions,
        Callback = function(Value)
            self.IncludeOptions = Value ~= false
            self:Refresh()
        end,
    })

    Groupbox:AddDropdown("CommandPalette_MaxResults", {
        Text = "Max results",
        Values = { "20", "40", "60", "100" },
        Default = tostring(self.MaxResults),
        Callback = function(Value)
            local Number = tonumber(Value)
            if Number then
                self.MaxResults = Number
            end
            self:Refresh()
        end,
    })

    Groupbox:AddButton({
        Text = "Refresh command index",
        Func = function()
            self:Refresh()
            if typeof(self.Library.Notify) == "function" then
                self.Library:Notify({
                    Title = "Command Palette",
                    Description = string.format("Indexed %d commands.", #(self.Index or {})),
                    Time = 2,
                    Icon = "circle-check",
                })
            end
        end,
    })

    self._CountLabel = Groupbox:AddLabel(string.format("Indexed: %d commands", #(self.Index or {})))
    self:Refresh()

    return Groupbox
end

CommandPalette:Bind("K", { "Ctrl" })

getgenv().ObsidianCommandPalette = CommandPalette
return CommandPalette
