local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local QuickActions = {
    Library = nil,

    Actions = {},
    Panel = nil,
    PanelOpen = false,
    PanelPositionSet = false,
    CloseOnRun = true,
    HotkeysEnabled = true,

    SectionGroupbox = nil,
    HotkeyConnection = nil,
}

local PanelStyle = {
    Width = 236,
    HeaderHeight = 34,
    TitleTextSize = 15,
    Padding = 7,
    RowGap = 4,
    RowHeight = 21,
    RowPadding = 8,
    TextSize = 14,
    HotkeyTextSize = 12,
    CategoryTextSize = 11,
    IconSize = 16,
    IconSpacing = 6,
    CloseButtonSize = 20,
    CornerRadius = "CornerRadius",
    RowCornerRadius = "Full",
    Background = "BackgroundColor",
    RowBackground = "MainColor",
    Stroke = "OutlineColor",
    AccentColor = "AccentColor",
    IconColor = "FontColor",
    TextColor = "FontColor",
    TextIdleTransparency = 0.4,
    TextHoverTransparency = 0,
    IconIdleTransparency = 0.4,
    IconHoverTransparency = 0,
    CategoryTransparency = 0.45,
    HotkeyTransparency = 0.35,
    Tween = 0.12,
}

local function GetLibrary()
    return QuickActions.Library
end

local function Trim(Text: string): string
    return (string.gsub(Text, "^%s*(.-)%s*$", "%1"))
end

local function ResolveStyle(Kind: string, Info: any, Fallback: { [string]: any }): { [string]: any }
    local Library = GetLibrary()
    local Style = table.clone(Fallback)
    local Overrides = typeof(Info) == "table" and (Info.Style or Info.Design) or nil

    if Library and typeof(Library.ResolveStyle) == "function" then
        local Success, Core = pcall(Library.ResolveStyle, Library, Kind, Info or {})
        if Success and typeof(Core) == "table" then
            local KindDefaults = typeof(Library.Defaults) == "table" and Library.Defaults[Kind] or nil
            local KindStyle = typeof(Library.Style) == "table" and Library.Style[Kind] or nil

            for Key in Fallback do
                local Heard = (typeof(KindDefaults) == "table" and KindDefaults[Key] ~= nil)
                    or (typeof(KindStyle) == "table" and KindStyle[Key] ~= nil)
                    or (typeof(Overrides) == "table" and Overrides[Key] ~= nil)
                if Heard and Core[Key] ~= nil then
                    Style[Key] = Core[Key]
                end
            end

            return Style
        end
    end

    if typeof(Overrides) == "table" then
        for Key, Value in Overrides do
            if Style[Key] ~= nil then
                Style[Key] = Value
            end
        end
    end

    return Style
end

local function ResolveCorner(Library: any, Value: any): UDim
    if Library and typeof(Library.StyleCorner) == "function" then
        local Ok, Corner = pcall(Library.StyleCorner, Library, Value)
        if Ok and typeof(Corner) == "UDim" then
            return Corner
        end
    end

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

local function AddCorner(Library: any, Parent: any, Value: any): any
    if Library and typeof(Library.CreateCorner) == "function" then
        local Ok, Corner = pcall(Library.CreateCorner, Library, Parent, Value)
        if Ok and Corner then
            return Corner
        end
    end

    local Corner = Instance.new("UICorner")
    Corner.CornerRadius = ResolveCorner(Library, Value)
    Corner.Parent = Parent

    if Library then
        if Value == "Full" and typeof(Library.PillCorners) == "table" then
            table.insert(Library.PillCorners, Corner)
        elseif typeof(Library.Corners) == "table" then
            table.insert(Library.Corners, Corner)
        end
    end

    return Corner
end

local function ApplyOutlineStroke(Library: any, Parent: any): any
    local Stroke = Instance.new("UIStroke")
    Stroke.Color = (Library and Library.Scheme and Library.Scheme.OutlineColor) or Color3.fromRGB(40, 40, 40)
    Stroke.Thickness = 1
    Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    Stroke.Parent = Parent

    if Library and typeof(Library.AddToRegistry) == "function" then
        Library:AddToRegistry(Stroke, { Color = "OutlineColor" })
    end

    return Stroke
end

local function GetIconData(Library: any, IconName: any): any
    if not Library or IconName == nil then
        return nil
    end

    if typeof(Library.GetCustomIcon) == "function" then
        local Ok, Icon = pcall(Library.GetCustomIcon, Library, IconName)
        if Ok and typeof(Icon) == "table" and Icon.Url then
            return Icon
        end
    end

    if typeof(Library.GetIcon) == "function" then
        local Ok, Icon = pcall(Library.GetIcon, Library, IconName)
        if Ok and typeof(Icon) == "table" and Icon.Url then
            return Icon
        end
    end

    return nil
end

local function Make(ClassName: string, Properties: { [string]: any }): any
    local Library = GetLibrary()
    local Instance = Instance.new(ClassName)
    local Registry = {}
    local Parent = nil
    local Scheme = Library and Library.Scheme

    for Property, Value in Properties do
        if Property == "Parent" then
            Parent = Value
        elseif typeof(Value) == "function" then
            Instance[Property] = Value()
            Registry[Property] = Value
        elseif typeof(Value) == "string" and Scheme and Scheme[Value] ~= nil then
            Instance[Property] = Scheme[Value]
            Registry[Property] = Value
        else
            pcall(function()
                Instance[Property] = Value
            end)
        end
    end

    if next(Registry) and Library and Library.AddToRegistry then
        Library:AddToRegistry(Instance, Registry)
    end

    if Parent then
        Instance.Parent = Parent
        if Properties.ZIndex == nil then
            pcall(function()
                Instance.ZIndex = Parent.ZIndex
            end)
        end
    end

    return Instance
end

local function SafeCallback(Func: any, ...)
    local Library = GetLibrary()
    if typeof(Func) ~= "function" then
        return false
    end

    if Library and typeof(Library.SafeCallback) == "function" then
        local Success, Result = pcall(Library.SafeCallback, Library, Func, ...)
        return Success and Result ~= false
    end

    local Success, Result = pcall(Func, ...)
    return Success and Result ~= false
end

local function GetViewport(): Vector2
    local Camera = workspace.CurrentCamera
    if Camera and Camera.ViewportSize then
        return Camera.ViewportSize
    end

    return Vector2.new(1280, 720)
end

local function ParseHotkey(Hotkey: string): { Key: any?, Modifiers: { [string]: boolean } }?
    if typeof(Hotkey) ~= "string" or Hotkey == "" then
        return nil
    end

    local Modifiers = {}
    local KeyName

    for Part in string.gmatch(Hotkey, "[^%+]+") do
        local Name = string.upper(Trim(Part))
        if Name == "CTRL" or Name == "CONTROL" then
            Modifiers.Ctrl = true
        elseif Name == "SHIFT" then
            Modifiers.Shift = true
        elseif Name == "ALT" then
            Modifiers.Alt = true
        elseif Name ~= "" then
            KeyName = Name
        end
    end

    if not KeyName then
        return nil
    end

    local KeyCode = Enum.KeyCode[KeyName]
    if not KeyCode then
        return nil
    end

    return { Key = KeyCode, Modifiers = Modifiers }
end

local function IsModifierDown(Modifier: string): boolean
    local KeyCodes = {
        Ctrl = { Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl },
        Shift = { Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift },
        Alt = { Enum.KeyCode.LeftAlt, Enum.KeyCode.RightAlt },
    }

    for _, KeyCode in KeyCodes[Modifier] or {} do
        if UserInputService:IsKeyDown(KeyCode) then
            return true
        end
    end

    return false
end

local function HotkeyMatches(Hotkey: string, KeyCode: any): boolean
    local Parsed = ParseHotkey(Hotkey)
    if not Parsed or Parsed.Key ~= KeyCode then
        return false
    end

    for Modifier, Expected in Parsed.Modifiers do
        if IsModifierDown(Modifier) ~= Expected then
            return false
        end
    end

    if not Parsed.Modifiers.Ctrl and IsModifierDown("Ctrl") then
        return false
    end

    if not Parsed.Modifiers.Shift and IsModifierDown("Shift") then
        return false
    end

    if not Parsed.Modifiers.Alt and IsModifierDown("Alt") then
        return false
    end

    return true
end

function QuickActions:SetLibrary(Library: any)
    self.Library = Library

    if Library and Library.OnUnload then
        Library:OnUnload(function()
            self:Destroy()
        end)
    end

    if not self.HotkeyConnection then
        self.HotkeyConnection = UserInputService.InputBegan:Connect(function(Input: InputObject)
            self:HandleInput(Input)
        end)

        if Library and Library.GiveSignal then
            pcall(function()
                Library:GiveSignal(self.HotkeyConnection)
            end)
        end
    end

    return self
end

function QuickActions:HandleInput(Input: InputObject)
    if not self.HotkeysEnabled then
        return
    end

    if Input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end

    if UserInputService.GetFocusedTextBox and UserInputService:GetFocusedTextBox() then
        return
    end

    for _, Action in self.Actions do
        if Action.Hotkey and HotkeyMatches(Action.Hotkey, Input.KeyCode) then
            self:Run(Action)
            break
        end
    end
end

function QuickActions:Add(Action: { [string]: any })
    assert(typeof(Action) == "table", "QuickActions:Add expects a table")

    local Text = tostring(Action.Text or Action.Name or ("Action " .. (#self.Actions + 1)))
    local Entry = {
        Name = Action.Name or Text,
        Text = Text,
        Icon = Action.Icon,
        Hotkey = Action.Hotkey or Action.Key,
        Category = Action.Category or "General",
        Tooltip = Action.Tooltip,
        Callback = Action.Callback or Action.Func,
    }

    if typeof(Entry.Callback) ~= "function" then
        error("QuickActions:Add requires Action.Callback (or Action.Func)")
    end

    for Index, Existing in self.Actions do
        if Existing.Name == Entry.Name then
            self.Actions[Index] = Entry
            self:Rebuild()
            return Entry
        end
    end

    table.insert(self.Actions, Entry)
    self:Rebuild()
    return Entry
end

function QuickActions:Remove(ActionOrName: any)
    for Index, Action in self.Actions do
        if Action == ActionOrName or Action.Name == ActionOrName or Action.Text == ActionOrName then
            table.remove(self.Actions, Index)
            self:Rebuild()
            return true
        end
    end

    return false
end

function QuickActions:Clear()
    table.clear(self.Actions)
    self:Rebuild()
end

function QuickActions:List()
    local Out = {}
    for Index, Action in self.Actions do
        Out[Index] = Action
    end

    return Out
end

function QuickActions:Run(ActionOrName: any): boolean
    local Target = ActionOrName

    if typeof(Target) ~= "table" then
        for _, Action in self.Actions do
            if Action.Name == Target or Action.Text == Target then
                Target = Action
                break
            end
        end
    end

    if typeof(Target) ~= "table" or typeof(Target.Callback) ~= "function" then
        return false
    end

    local Success = SafeCallback(Target.Callback, Target)

    if Success and self.CloseOnRun and self.PanelOpen then
        self:HideBar()
    end

    return Success
end

function QuickActions:SetHotkeysEnabled(Enabled: boolean)
    self.HotkeysEnabled = Enabled and true or false
end

function QuickActions:Rebuild()
    if self.Panel then
        self:RenderPanel()
    end
end

local function StyleMenuOptions(Style: { [string]: any }): { [string]: any }
    return {
        HeaderHeight = Style.HeaderHeight,
        TitleTextSize = Style.TitleTextSize,
        Padding = Style.Padding,
        Gap = Style.RowGap,
        Width = Style.Width,
        CornerRadius = Style.CornerRadius,
        Background = Style.Background,
        Color = Style.TextColor,
        CloseButtonSize = Style.CloseButtonSize,
    }
end

function QuickActions:EnsurePanel()
    if self.Panel and self.Panel.Parent then
        return self.Panel
    end

    local Library = self.Library
    assert(Library, "Must set QuickActions.Library first!")

    if typeof(Library.RegisterStyleTokens) == "function" then
        pcall(Library.RegisterStyleTokens, Library, "QuickActions", PanelStyle, true)
    end

    local Style = ResolveStyle("QuickActions", nil, PanelStyle)
    local Position = UDim2.fromOffset(16, 16)
    local Holder
    local List

    if typeof(Library.AddDraggableMenu) == "function" then
        local Success, Menu, Container = pcall(Library.AddDraggableMenu, Library, "Quick Actions", {
            Width = Style.Width,
            Position = Position,
            Close = true,
            OnClose = function()
                self:HideBar()
            end,
            Style = StyleMenuOptions(Style),
        })
        if Success and Menu and Container then
            Holder, List = Menu, Container
        end
    end

    if not Holder then
        Holder = Make("Frame", {
            Name = "ObsidianQuickActions",
            BackgroundColor3 = Style.Background,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(Style.Width, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = Position,
            ZIndex = 10,
            Parent = Library.Floats or Library.ScreenGui or Library.Overlay,
        })

        AddCorner(Library, Holder, Style.CornerRadius)
        if typeof(Library.AddOutline) == "function" then
            pcall(Library.AddOutline, Library, Holder)
        else
            ApplyOutlineStroke(Library, Holder)
        end

        if typeof(Library.Scales) == "table" then
            local Scale = Instance.new("UIScale")
            Scale.Scale = tonumber(Library.DPIScale) or 1
            Scale.Parent = Holder
            table.insert(Library.Scales, Scale)
        end

        local HeaderHeight = tonumber(Style.HeaderHeight) or 34
        local Header = Make("Frame", {
            Name = "Header",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, HeaderHeight),
            ZIndex = 11,
            Parent = Holder,
        })

        Make("TextLabel", {
            BackgroundTransparency = 1,
            FontFace = "Font",
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -46, 1, 0),
            Text = "Quick Actions",
            TextColor3 = Style.TextColor,
            TextSize = tonumber(Style.TitleTextSize) or 15,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 12,
            Parent = Header,
        })

        local CloseSize = tonumber(Style.CloseButtonSize) or 20
        local CloseButton = Make("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.new(1, -8, 0, HeaderHeight / 2),
            Size = UDim2.fromOffset(CloseSize, CloseSize),
            Text = "",
            ZIndex = 12,
            Parent = Header,
        })

        local CloseIcon = GetIconData(Library, "x")
        if CloseIcon then
            local Image = Make("ImageLabel", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(14, 14),
                ImageColor3 = Style.TextColor,
                ImageTransparency = 0.35,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = 13,
                Parent = CloseButton,
            })
            pcall(Library.ApplyLucideIcon, Library, Image, CloseIcon)
            CloseButton.MouseEnter:Connect(function()
                Image.ImageTransparency = 0
            end)
            CloseButton.MouseLeave:Connect(function()
                Image.ImageTransparency = 0.35
            end)
        else
            CloseButton.Text = "X"
            CloseButton.TextColor3 = Style.TextColor
            CloseButton.TextSize = 14
        end

        CloseButton.MouseButton1Click:Connect(function()
            self:HideBar()
        end)

        if typeof(Library.MakeDraggable) == "function" then
            pcall(Library.MakeDraggable, Library, Holder, Header, true)
            if typeof(Library.DraggableElements) == "table" and not table.find(Library.DraggableElements, Holder) then
                table.insert(Library.DraggableElements, Holder)
            end
        end

        local BodyPadding = tonumber(Style.Padding) or 7
        List = Make("Frame", {
            Name = "List",
            BackgroundTransparency = 1,
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromOffset(0, HeaderHeight),
            Size = UDim2.new(1, 0, 0, 0),
            ZIndex = 11,
            Parent = Holder,
        })

        local Layout = Instance.new("UIListLayout")
        Layout.Padding = UDim.new(0, tonumber(Style.RowGap) or 4)
        Layout.SortOrder = Enum.SortOrder.LayoutOrder
        Layout.Parent = List

        local Padding = Instance.new("UIPadding")
        Padding.PaddingTop = UDim.new(0, BodyPadding)
        Padding.PaddingBottom = UDim.new(0, BodyPadding)
        Padding.PaddingLeft = UDim.new(0, BodyPadding)
        Padding.PaddingRight = UDim.new(0, BodyPadding)
        Padding.Parent = List
    end

    Holder.Visible = false

    self.Panel = Holder
    self.PanelList = List
    self.PanelStyle = Style

    self:RenderPanel()
    return Holder
end

function QuickActions:CreateIcon(Parent: any, IconName: string, ColorKey: string): any
    local Library = self.Library
    local Icon = GetIconData(Library, IconName)
    if not Icon then
        return nil
    end

    local Style = self.PanelStyle or PanelStyle
    local IconSize = tonumber(Style.IconSize) or 16
    local Image = Make("ImageLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(IconSize, IconSize),
        ImageColor3 = ColorKey,
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 13,
        Parent = Parent,
    })

    pcall(Library.ApplyLucideIcon, Library, Image, Icon)
    return Image
end

function QuickActions:RenderPanel()
    local List = self.PanelList
    if not List then
        return
    end

    for _, Child in List:GetChildren() do
        if not (Child:IsA("UIListLayout") or Child:IsA("UIPadding")) then
            Child:Destroy()
        end
    end

    local Library = self.Library
    local Style = self.PanelStyle or PanelStyle
    local TextColor = Style.TextColor or "FontColor"
    local AccentColor = Style.AccentColor or "AccentColor"
    local TextIdle = tonumber(Style.TextIdleTransparency) or 0.4
    local TextHover = tonumber(Style.TextHoverTransparency) or 0
    local IconIdle = tonumber(Style.IconIdleTransparency) or 0.4
    local IconHover = tonumber(Style.IconHoverTransparency) or 0
    local TweenInfoValue = TweenInfo.new(tonumber(Style.Tween) or 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    if #self.Actions == 0 then
        Make("TextLabel", {
            BackgroundTransparency = 1,
            FontFace = "Font",
            Size = UDim2.new(1, 0, 0, 24),
            Text = "No quick actions registered.",
            TextColor3 = TextColor,
            TextSize = tonumber(Style.CategoryTextSize) or 11,
            TextTransparency = tonumber(Style.CategoryTransparency) or 0.45,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 12,
            Parent = List,
        })
        return
    end

    local Sorted = {}
    for Index, Action in self.Actions do
        Sorted[Index] = Action
    end

    table.sort(Sorted, function(A, B)
        local AC = tostring(A.Category or "General")
        local BC = tostring(B.Category or "General")
        if AC ~= BC then
            return AC < BC
        end

        return tostring(A.Name) < tostring(B.Name)
    end)

    local RowHeight = tonumber(Style.RowHeight) or 21
    local RowPadding = tonumber(Style.RowPadding) or 8
    local IconSize = tonumber(Style.IconSize) or 16
    local IconSpacing = tonumber(Style.IconSpacing) or 6

    local LastCategory
    local Order = 0
    for _, Action in Sorted do
        if Action.Category ~= LastCategory then
            LastCategory = Action.Category
            Order = Order + 1
            Make("TextLabel", {
                BackgroundTransparency = 1,
                FontFace = "Font",
                LayoutOrder = Order,
                Size = UDim2.new(1, 0, 0, 14),
                Text = string.upper(tostring(LastCategory or "General")),
                TextColor3 = TextColor,
                TextSize = tonumber(Style.CategoryTextSize) or 11,
                TextTransparency = tonumber(Style.CategoryTransparency) or 0.45,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 12,
                Parent = List,
            })
        end

        Order = Order + 1
        local Row = Make("TextButton", {
            BackgroundColor3 = Style.RowBackground or "MainColor",
            BorderSizePixel = 0,
            LayoutOrder = Order,
            Size = UDim2.new(1, 0, 0, RowHeight),
            Text = "",
            TextTransparency = 1,
            AutoButtonColor = false,
            ZIndex = 12,
            Parent = List,
        })

        AddCorner(Library, Row, Style.RowCornerRadius or "Full")
        ApplyOutlineStroke(Library, Row)

        local Icon = Action.Icon and self:CreateIcon(Row, Action.Icon, Style.IconColor or TextColor) or nil
        if Icon then
            Icon.Size = UDim2.fromOffset(IconSize, IconSize)
            Icon.Position = UDim2.fromOffset(RowPadding, math.floor((RowHeight - IconSize) / 2))
            Icon.ImageTransparency = IconIdle
        end

        local TextLeft = Icon and (RowPadding + IconSize + IconSpacing) or RowPadding
        local TextRight = Action.Hotkey and math.max(52, RowPadding + 7 * #tostring(Action.Hotkey)) or RowPadding

        local Label = Make("TextLabel", {
            BackgroundTransparency = 1,
            FontFace = "Font",
            Position = UDim2.fromOffset(TextLeft, 0),
            Size = UDim2.new(1, -(TextLeft + TextRight), 1, 0),
            Text = Action.Text,
            TextColor3 = TextColor,
            TextSize = tonumber(Style.TextSize) or 14,
            TextTransparency = TextIdle,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 13,
            Parent = Row,
        })

        local HotkeyLabel
        if Action.Hotkey then
            HotkeyLabel = Make("TextLabel", {
                AnchorPoint = Vector2.new(1, 0.5),
                BackgroundTransparency = 1,
                FontFace = "Font",
                Position = UDim2.new(1, -RowPadding, 0.5, 0),
                Size = UDim2.fromOffset(48, RowHeight),
                Text = tostring(Action.Hotkey),
                TextColor3 = AccentColor,
                TextSize = tonumber(Style.HotkeyTextSize) or 12,
                TextTransparency = tonumber(Style.HotkeyTransparency) or 0.35,
                TextXAlignment = Enum.TextXAlignment.Right,
                ZIndex = 13,
                Parent = Row,
            })
        end

        local ActiveTweens = {}

        local function ClearTweens()
            for Index = #ActiveTweens, 1, -1 do
                local Tween = ActiveTweens[Index]
                ActiveTweens[Index] = nil
                if Tween and Tween.Cancel then
                    pcall(function()
                        Tween:Cancel()
                    end)
                end
            end
        end

        local function SetHovered(Hovering: boolean)
            ClearTweens()
            local Info = TweenInfoValue
            table.insert(ActiveTweens, TweenService:Create(Label, Info, {
                TextTransparency = Hovering and TextHover or TextIdle,
            }))
            if Icon then
                table.insert(ActiveTweens, TweenService:Create(Icon, Info, {
                    ImageTransparency = Hovering and IconHover or IconIdle,
                }))
            end
            for _, Tween in ActiveTweens do
                Tween:Play()
            end
        end

        Row.MouseEnter:Connect(function()
            SetHovered(true)
        end)

        Row.MouseLeave:Connect(function()
            SetHovered(false)
        end)

        Row.MouseButton1Click:Connect(function()
            self:Run(Action)
        end)

        if Action.Tooltip and Library.AddTooltip then
            pcall(Library.AddTooltip, Action.Tooltip, nil, Row)
        end
    end
end

function QuickActions:ShowBar()
    local Library = self.Library
    assert(Library, "Must set QuickActions.Library first!")

    local Holder = self:EnsurePanel()
    self:RenderPanel()

    if not self.PanelPositionSet then
        local Viewport = GetViewport()
        local Style = self.PanelStyle or PanelStyle
        Holder.Position = UDim2.fromOffset(math.max(8, Viewport.X - Style.Width - 16), math.max(8, Viewport.Y - 340))
        self.PanelPositionSet = true
    end

    Holder.Visible = true
    self.PanelOpen = true
end

function QuickActions:HideBar()
    if self.Panel then
        self.Panel.Visible = false
    end

    self.PanelOpen = false
end

function QuickActions:ToggleBar()
    if self.PanelOpen then
        self:HideBar()
    else
        self:ShowBar()
    end
end

function QuickActions:BuildSection(Tab: any)
    local Library = self.Library
    assert(Library, "Must set QuickActions.Library first!")
    assert(Tab, "QuickActions:BuildSection requires a tab")

    local Groupbox = Tab:AddLeftGroupbox("Quick Actions", "zap")
    self.SectionGroupbox = Groupbox

    Groupbox:AddButton({
        Text = "Toggle quick action bar",
        Icon = "panel-right",
        Func = function()
            self:ToggleBar()
        end,
    })

    for _, Action in self.Actions do
        local Text = tostring(Action.Text)
        if Action.Hotkey then
            Text = string.format("%s  [%s]", Text, tostring(Action.Hotkey))
        end

        Groupbox:AddButton({
            Text = Text,
            Icon = Action.Icon,
            Tooltip = Action.Tooltip,
            Func = function()
                self:Run(Action)
            end,
        })
    end

    return Groupbox
end

function QuickActions:Destroy()
    if self.HotkeyConnection then
        pcall(function()
            self.HotkeyConnection:Disconnect()
        end)
        self.HotkeyConnection = nil
    end

    if self.Panel then
        if self.Library and self.Library.DraggableElements then
            local Index = table.find(self.Library.DraggableElements, self.Panel)
            if Index then
                table.remove(self.Library.DraggableElements, Index)
            end
        end

        pcall(function()
            self.Panel:Destroy()
        end)
        self.Panel = nil
        self.PanelList = nil
    end

    self.PanelOpen = false
end

getgenv().ObsidianQuickActions = QuickActions
return QuickActions
