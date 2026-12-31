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
    RowHeight = 28,
    RowGap = 4,
    Padding = 6,
    HeaderHeight = 32,
    TextSize = 13,
    HotkeyTextSize = 11,
    IconSize = 15,
    CornerRadius = "Half",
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
    local Style = {}

    for Key, Value in Fallback do
        Style[Key] = Value
    end

    if Library and Library.ResolveStyle and Library.Defaults and Library.Defaults[Kind] then
        local Success, Resolved = pcall(Library.ResolveStyle, Library, Kind, Info or {})
        if Success and typeof(Resolved) == "table" then
            for Key, Value in Resolved do
                Style[Key] = Value
            end
        end
    end

    if typeof(Info) == "table" and typeof(Info.Style) == "table" then
        for Key, Value in Info.Style do
            Style[Key] = Value
        end
    end

    return Style
end

local function StopTween(Instance: any, Property: string)
    local Library = GetLibrary()
    if Library and Library.StopTween then
        pcall(Library.StopTween, Instance, Property)
    end
end

local function Make(ClassName: string, Properties: { [string]: any }): any
    local Library = GetLibrary()
    local Instance = Instance.new(ClassName)
    local Registry = {}

    for Property, Value in Properties do
        if typeof(Value) == "string" and Library and Library.Scheme and Library.Scheme[Value] ~= nil then
            Instance[Property] = Library.Scheme[Value]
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

    if Properties.Parent and Properties.ZIndex == nil then
        pcall(function()
            Instance.ZIndex = Properties.Parent.ZIndex
        end)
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

function QuickActions:EnsurePanel()
    if self.Panel and self.Panel.Parent then
        return self.Panel
    end

    local Library = self.Library
    assert(Library, "Must set QuickActions.Library first!")

    local Style = ResolveStyle("QuickActions", nil, PanelStyle)

    local Holder = Make("Frame", {
        Name = "ObsidianQuickActions",
        BackgroundColor3 = "BackgroundColor",
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(Style.Width, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.fromOffset(16, 16),
        Visible = false,
        ZIndex = 10,
        Parent = Library.ScreenGui or Library.Floats or Library.Overlay,
    })

    local Corner = Instance.new("UICorner")
    Corner.CornerRadius = UDim.new(0, Library.CornerRadius or 4)
    Corner.Parent = Holder
    if Library.Corners then
        table.insert(Library.Corners, Corner)
    end

    if Library.AddOutline then
        pcall(Library.AddOutline, Library, Holder)
    end

    if Library.RegisterBackgroundTarget then
        pcall(Library.RegisterBackgroundTarget, Library, Holder)
    end

    if Library.Scales then
        local Scale = Instance.new("UIScale")
        Scale.Parent = Holder
        table.insert(Library.Scales, Scale)
    end

    local Header = Make("Frame", {
        Name = "Header",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, Style.HeaderHeight),
        ZIndex = 11,
        Parent = Holder,
    })

    local HeaderIcon = self:CreateIcon(Header, "zap", "AccentColor")
    if HeaderIcon then
        HeaderIcon.Position = UDim2.fromOffset(10, math.floor((Style.HeaderHeight - Style.IconSize) / 2))
    end

    local TitleLabel = Make("TextLabel", {
        BackgroundTransparency = 1,
        Font = Library.Scheme and Library.Scheme.Font,
        Position = UDim2.fromOffset(HeaderIcon and 32 or 10, 0),
        Size = UDim2.new(1, -64, 1, 0),
        Text = "Quick Actions",
        TextColor3 = "FontColor",
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 12,
        Parent = Header,
    })

    local CloseButton = Make("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -6, 0.5, 0),
        Size = UDim2.fromOffset(22, 22),
        Text = "",
        ZIndex = 12,
        Parent = Header,
    })

    local CloseIcon = Library.GetIcon and Library:GetIcon("x")
    if CloseIcon then
        local Image = Make("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(13, 13),
            ImageColor3 = "FontColor",
            ImageTransparency = 0.35,
            ZIndex = 13,
            Parent = CloseButton,
        })
        pcall(Library.ApplyLucideIcon, Library, Image, CloseIcon)
    else
        CloseButton.Text = "x"
        CloseButton.TextColor3 = Library.Scheme and Library.Scheme.FontColor
        CloseButton.TextSize = 14
    end

    CloseButton.MouseButton1Click:Connect(function()
        self:HideBar()
    end)

    if Library.MakeDraggable then
        pcall(Library.MakeDraggable, Library, Holder, Header, true)
        if Library.DraggableElements and not table.find(Library.DraggableElements, Holder) then
            table.insert(Library.DraggableElements, Holder)
        end
    end

    local List = Make("Frame", {
        Name = "List",
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.fromOffset(0, Style.HeaderHeight),
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 11,
        Parent = Holder,
    })

    local Layout = Instance.new("UIListLayout")
    Layout.Padding = UDim.new(0, Style.RowGap)
    Layout.SortOrder = Enum.SortOrder.LayoutOrder
    Layout.Parent = List

    local Padding = Instance.new("UIPadding")
    Padding.PaddingTop = UDim.new(0, 2)
    Padding.PaddingBottom = UDim.new(0, Style.Padding)
    Padding.PaddingLeft = UDim.new(0, Style.Padding)
    Padding.PaddingRight = UDim.new(0, Style.Padding)
    Padding.Parent = List

    self.Panel = Holder
    self.PanelList = List
    self.PanelStyle = Style

    self:RenderPanel()
    return Holder
end

function QuickActions:CreateIcon(Parent: any, IconName: string, ColorKey: string): any
    local Library = self.Library
    if not (IconName and Library and Library.GetCustomIcon) then
        return nil
    end

    local Success, Icon = pcall(Library.GetCustomIcon, Library, IconName)
    if not (Success and typeof(Icon) == "table" and Icon.Url) then
        return nil
    end

    local Style = self.PanelStyle or PanelStyle
    local Image = Make("ImageLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(Style.IconSize or 15, Style.IconSize or 15),
        ImageColor3 = ColorKey,
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 12,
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

    if #self.Actions == 0 then
        local Library = self.Library
        Make("TextLabel", {
            BackgroundTransparency = 1,
            Font = Library.Scheme and Library.Scheme.Font,
            Size = UDim2.new(1, 0, 0, 24),
            Text = "No quick actions registered.",
            TextColor3 = "FontColor",
            TextSize = 12,
            TextTransparency = 0.4,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 12,
            Parent = List,
        })
        return
    end

    local Library = self.Library
    local Style = self.PanelStyle or PanelStyle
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

    local LastCategory
    local Order = 0
    for _, Action in Sorted do
        if Action.Category ~= LastCategory then
            LastCategory = Action.Category
            Order = Order + 1
            Make("TextLabel", {
                BackgroundTransparency = 1,
                Font = Library.Scheme and Library.Scheme.Font,
                LayoutOrder = Order,
                Size = UDim2.new(1, 0, 0, 14),
                Text = string.upper(tostring(LastCategory or "General")),
                TextColor3 = "FontColor",
                TextSize = 10,
                TextTransparency = 0.45,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 12,
                Parent = List,
            })
        end

        Order = Order + 1
        local Row = Make("TextButton", {
            BackgroundColor3 = "MainColor",
            BorderSizePixel = 0,
            Font = Library.Scheme and Library.Scheme.Font,
            LayoutOrder = Order,
            Size = UDim2.new(1, 0, 0, Style.RowHeight),
            Text = "",
            TextTransparency = 1,
            AutoButtonColor = false,
            ZIndex = 12,
            Parent = List,
        })

        local RowCorner = Instance.new("UICorner")
        RowCorner.CornerRadius = UDim.new(0, math.max(2, (Library.CornerRadius or 4) / 2))
        RowCorner.Parent = Row

        local RowStroke = Instance.new("UIStroke")
        RowStroke.Color = (Library.Scheme and Library.Scheme.OutlineColor) or Row.BackgroundColor3
        RowStroke.Thickness = 1
        RowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        RowStroke.Parent = Row
        if Library.Registry then
            Library:AddToRegistry(RowStroke, { Color = "OutlineColor" })
        end

        local Icon = Action.Icon and self:CreateIcon(Row, Action.Icon, "FontColor") or nil
        if Icon then
            Icon.Position = UDim2.fromOffset(8, math.floor((Style.RowHeight - (Style.IconSize or 15)) / 2))
        end

        local TextLeft = Icon and (8 + (Style.IconSize or 15) + 7) or 8
        local TextRight = Action.Hotkey and math.max(52, 8 + 7 * #tostring(Action.Hotkey)) or 8

        local Label = Make("TextLabel", {
            BackgroundTransparency = 1,
            Font = Library.Scheme and Library.Scheme.Font,
            Position = UDim2.fromOffset(TextLeft, 0),
            Size = UDim2.new(1, -(TextLeft + TextRight), 1, 0),
            Text = Action.Text,
            TextColor3 = "FontColor",
            TextSize = Style.TextSize,
            TextTransparency = 0.4,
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
                Font = Library.Scheme and Library.Scheme.Font,
                Position = UDim2.new(1, -8, 0.5, 0),
                Size = UDim2.fromOffset(48, Style.RowHeight),
                Text = tostring(Action.Hotkey),
                TextColor3 = "AccentColor",
                TextSize = Style.HotkeyTextSize,
                TextTransparency = 0.35,
                TextXAlignment = Enum.TextXAlignment.Right,
                ZIndex = 13,
                Parent = Row,
            })
        end

        Row.MouseEnter:Connect(function()
            StopTween(Row, "BackgroundColor3")
            TweenService:Create(Row, TweenInfo.new(Style.Tween, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = (Library.Scheme and Library.Scheme.AccentColor) or Row.BackgroundColor3,
            }):Play()
            TweenService:Create(Label, TweenInfo.new(Style.Tween, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                TextTransparency = 0,
            }):Play()
            if Icon then
                TweenService:Create(Icon, TweenInfo.new(Style.Tween, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    ImageColor3 = (Library.Scheme and Library.Scheme.WhiteColor) or Icon.ImageColor3,
                }):Play()
            end
        end)

        Row.MouseLeave:Connect(function()
            StopTween(Row, "BackgroundColor3")
            TweenService:Create(Row, TweenInfo.new(Style.Tween, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = (Library.Scheme and Library.Scheme.MainColor) or Row.BackgroundColor3,
            }):Play()
            TweenService:Create(Label, TweenInfo.new(Style.Tween, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                TextTransparency = 0.4,
            }):Play()
            if Icon then
                TweenService:Create(Icon, TweenInfo.new(Style.Tween, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    ImageColor3 = (Library.Scheme and Library.Scheme.FontColor) or Icon.ImageColor3,
                }):Play()
            end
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
