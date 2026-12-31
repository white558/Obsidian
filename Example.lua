-- idk, try to use this and figure out how the lib works ig?

local repo = "https://raw.githubusercontent.com/white558/Obsidian/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

Library.ForceCheckbox = false
Library.ShowToggleFrameInKeybinds = true

local Loading = Library:CreateLoading({
    Title = "mspaint",
    Icon = 95816097006870,
    TotalSteps = 4
})

Loading:SetMessage("Initializing...")
Loading:SetDescription("Waiting for game to load...")
task.wait(1)

Loading:SetCurrentStep(1)
Loading:SetDescription("Loading configuration...")
task.wait(1)

Loading:SetCurrentStep(2)
Loading:ShowSidebarPage(true)
Loading.Sidebar:AddLabel("User: " .. game.Players.LocalPlayer.Name)
Loading.Sidebar:AddLabel("Version: v1.0.0")
task.wait(1)

Loading:SetCurrentStep(3)
Loading:SetDescription("Ready to start!")
task.wait(1)

Loading:SetCurrentStep(4)
Loading:Continue()

local Window = Library:CreateWindow({
	Title = "mspaint",
	Footer = "version: example",
	Icon = 95816097006870,
	CornerElements = false,
	NotifySide = "Right",
	ShowCustomCursor = true,
})


local Tabs = {
	Main = Window:AddTab("Main", "user", "Main features"),
	SpecialTab = Window:AddSpecialTab("Special Tab", "sparkle"),
	Key = Window:AddKeyTab("Key System"),
	Settings = Window:AddTab("Settings", "settings", "UI settings and configurations"),
}

local LeftGroupBox = Tabs.Main:AddLeftGroupbox("Groupbox", "boxes")

LeftGroupBox:AddToggle("MyToggle", {
	Text = "This is a toggle",
	Tooltip = "This is a tooltip",
	DisabledTooltip = "I am disabled!",

	Default = true,
	Disabled = false,
	Visible = true,
	Risky = false,

	Callback = function(Value)
		print("[cb] MyToggle changed to:", Value)
	end,
})
	:AddColorPicker("ColorPicker1", {
		Default = Color3.new(1, 0, 0),
		Title = "Some color1",
		Transparency = 0,

		Callback = function(Value)
			print("[cb] Color changed!", Value)
		end,
	})
	:AddColorPicker("ColorPicker2", {
		Default = Color3.new(0, 1, 0),
		Title = "Some color2",

		Callback = function(Value)
			print("[cb] Color changed!", Value)
		end,
	})

Toggles.MyToggle:OnChanged(function()
	print("MyToggle changed to:", Toggles.MyToggle.Value)
end)

Toggles.MyToggle:SetValue(false)

LeftGroupBox:AddCheckbox("MyCheckbox", {
	Text = "This is a checkbox",
	Tooltip = "This is a tooltip",
	DisabledTooltip = "I am disabled!",

	Default = true,
	Disabled = false,
	Visible = true,
	Risky = false,

	Callback = function(Value)
		print("[cb] MyCheckbox changed to:", Value)
	end,
})

Toggles.MyCheckbox:OnChanged(function()
	print("MyCheckbox changed to:", Toggles.MyCheckbox.Value)
end)

local MyButton = LeftGroupBox:AddButton({
	Text = "Button",
	Func = function()
		print("You clicked a button!")
	end,
	DoubleClick = false,

	Tooltip = "This is the main button",
	DisabledTooltip = "I am disabled!",

	Disabled = false,
	Visible = true,
	Risky = false,
})

MyButton:AddButton({
	Text = "Sub button",
	Func = function()
		print("You clicked a sub button!")
	end,
	DoubleClick = true,
	Tooltip = "This is the sub button",
	DisabledTooltip = "I am disabled!",
})

LeftGroupBox:AddButton({
	Text = "Disabled Button",
	Func = function()
		print("You somehow clicked a disabled button!")
	end,
	DoubleClick = false,
	Tooltip = "This is a disabled button",
	DisabledTooltip = "I am disabled!",
	Disabled = true,
})

LeftGroupBox:AddButton({
	Text = "Click me!",
	Func = function()
		Library:Notify({
			Title = "Button clicked!",
			Description = "You clicked the button!",
			Icon = "circle-check",
			BigIcon = 95816097006870,
			IconColor = Color3.new(1, 1, 1),
			Time = 2,
		})
	end,
	DoubleClick = false,
	Tooltip = "Click me!",
	DisabledTooltip = "I am disabled!",
})

LeftGroupBox:AddLabel("This is a label")
LeftGroupBox:AddLabel("This is a label\n\nwhich wraps its text!", true)
LeftGroupBox:AddLabel("This is a label exposed to Labels", true, "TestLabel")
LeftGroupBox:AddLabel("SecondTestLabel", {
	Text = "This is a label made with table options and an index",
	DoesWrap = true,
})

LeftGroupBox:AddLabel("SecondTestLabel", {
	Text = "This is a label that doesn't wrap it's own text",
	DoesWrap = false,
})

LeftGroupBox:AddDivider()

LeftGroupBox:AddSlider("MySlider", {
	Text = "This is my slider!",
	Default = 0,
	Min = 0,
	Max = 5,
	Rounding = 1,
	Compact = false,

	Callback = function(Value)
		print("[cb] MySlider was changed! New value:", Value)
	end,

	Tooltip = "I am a slider!",
	DisabledTooltip = "I am disabled!",

	Disabled = false,
	Visible = true,
})

Options.MySlider:OnChanged(function()
	print("MySlider was changed! New value:", Options.MySlider.Value)
end)

Options.MySlider:SetValue(3)

LeftGroupBox:AddSlider("MySlider2", {
	Text = "This is my custom display slider!",
	Default = 0,
	Min = 0,
	Max = 5,
	Rounding = 0,
	Compact = false,

	FormatDisplayValue = function(slider, value)
		if value == slider.Max then return 'Everything' end
		if value == slider.Min then return 'Nothing' end
	end,

	Tooltip = "I am a slider!",
	DisabledTooltip = "I am disabled!",

	Disabled = false,
	Visible = true,
})

LeftGroupBox:AddInput("MyTextbox", {
	Default = "My textbox!",
	Numeric = false,
	Finished = false,
	ClearTextOnFocus = true,

	Text = "This is a textbox",
	Tooltip = "This is a tooltip",

	Placeholder = "Placeholder text",

	Callback = function(Value)
		print("[cb] Text updated. New text:", Value)
	end,
})

Options.MyTextbox:OnChanged(function()
	print("Text updated. New text:", Options.MyTextbox.Value)
end)

LeftGroupBox:AddButton("KeyPicker Button", function()
    print("clicked")
end):AddKeyPicker("MyKeyPickerButton", {
    Default = "E",
    Mode = "Press", -- or "Hold", "Always"
    Text = "My Keybind",
})


local DropdownGroupBox = Tabs.Main:AddRightGroupbox("Dropdowns")

DropdownGroupBox:AddDropdown("MyDropdown", {
	Values = { "This", "is", "a", "dropdown" },
	ValueImages = {
        ["a"] = "angry",
    },
	Default = 1,
	Multi = false,
	AllowNull = true,

	Text = "A dropdown",
	Tooltip = "This is a tooltip",
	DisabledTooltip = "I am disabled!",

	Searchable = false,

	Callback = function(Value)
		print("[cb] Dropdown got changed. New value:", Value)
	end,

	Disabled = false,
	Visible = true,
})

Options.MyDropdown:OnChanged(function()
	print("Dropdown got changed. New value:", Options.MyDropdown.Value)
end)

Options.MyDropdown:SetValue("This")

DropdownGroupBox:AddDropdown("MySearchableDropdown", {
	Values = { "This", "is", "a", "searchable", "dropdown" },
	Default = 1,
	Multi = false,

	Text = "A searchable dropdown",
	Tooltip = "This is a tooltip",
	DisabledTooltip = "I am disabled!",

	Searchable = true,

	Callback = function(Value)
		print("[cb] Dropdown got changed. New value:", Value)
	end,

	Disabled = false,
	Visible = true,
})

DropdownGroupBox:AddDropdown("MyDisplayFormattedDropdown", {
	Values = { "This", "is", "a", "formatted", "dropdown" },
	Default = 1,
	Multi = false,

	Text = "A display formatted dropdown",
	Tooltip = "This is a tooltip",
	DisabledTooltip = "I am disabled!",

	FormatDisplayValue = function(Value)
		if Value == "formatted" then
			return "display formatted"
		end

		return Value
	end,

	Searchable = false,

	Callback = function(Value)
		print("[cb] Display formatted dropdown got changed. New value:", Value)
	end,

	Disabled = false,
	Visible = true,
})

DropdownGroupBox:AddDropdown("MyMultiDropdown", {
	Values = { "This", "is", "a", "multi", "dropdown" },
	Default = 1,
	Multi = true,

	Text = "A multi dropdown",
	Tooltip = "This is a tooltip",

	Callback = function(Value)
		print("[cb] Multi dropdown got changed:")
		for key, value in next, Options.MyMultiDropdown.Value do
			print(key, value)
		end
	end,
})

Options.MyMultiDropdown:SetValue({
	This = true,
	is = true,
})

DropdownGroupBox:AddDropdown("MyDisabledDropdown", {
	Values = { "This", "is", "a", "dropdown" },
	Default = 1,
	Multi = false,

	Text = "A disabled dropdown",
	Tooltip = "This is a tooltip",
	DisabledTooltip = "I am disabled!",

	Callback = function(Value)
		print("[cb] Disabled dropdown got changed. New value:", Value)
	end,

	Disabled = true,
	Visible = true,
})

DropdownGroupBox:AddDropdown("MyDisabledValueDropdown", {
	Values = { "This", "is", "a", "dropdown", "with", "disabled", "value" },
	DisabledValues = { "disabled" },
	Default = 1,
	Multi = false,

	Text = "A dropdown with disabled value",
	Tooltip = "This is a tooltip",
	DisabledTooltip = "I am disabled!",

	Callback = function(Value)
		print("[cb] Dropdown with disabled value got changed. New value:", Value)
	end,

	Disabled = false,
	Visible = true,
})

DropdownGroupBox:AddDropdown("MyVeryLongDropdown", {
	Values = {
		"This",
		"is",
		"a",
		"very",
		"long",
		"dropdown",
		"with",
		"a",
		"lot",
		"of",
		"values",
		"but",
		"you",
		"can",
		"see",
		"more",
		"than",
		"8",
		"values",
	},
	Default = 1,
	Multi = false,

	MaxVisibleDropdownItems = 12,
	Text = "A very long dropdown",
	Tooltip = "This is a tooltip",
	DisabledTooltip = "I am disabled!",

	Searchable = false,

	Callback = function(Value)
		print("[cb] Very long dropdown got changed. New value:", Value)
	end,

	Disabled = false,
	Visible = true,
})

DropdownGroupBox:AddDropdown("MyPlayerDropdown", {
	SpecialType = "Player",
	ExcludeLocalPlayer = true,
	EnablePlayerImages = true,
	Text = "A player dropdown",
	Tooltip = "This is a tooltip",

	Callback = function(Value)
		print("[cb] Player dropdown got changed:", Value)
	end,
})

DropdownGroupBox:AddDropdown("MyTeamDropdown", {
	SpecialType = "Team",
	Text = "A team dropdown",
	Tooltip = "This is a tooltip",

	Callback = function(Value)
		print("[cb] Team dropdown got changed:", Value)
	end,
})

LeftGroupBox:AddLabel("Color"):AddColorPicker("ColorPicker", {
	Default = Color3.new(0, 1, 0),
	Title = "Some color",
	Transparency = 0,

	Callback = function(Value)
		print("[cb] Color changed!", Value)
	end,
})

Options.ColorPicker:OnChanged(function()
	print("Color changed!", Options.ColorPicker.Value)
	print("Transparency changed!", Options.ColorPicker.Transparency)
end)

Options.ColorPicker:SetValueRGB(Color3.fromRGB(0, 255, 140))

LeftGroupBox:AddLabel("Keybind"):AddKeyPicker("KeyPicker", {
	Default = "MB2",
	SyncToggleState = false,

	Mode = "Toggle",

	Text = "Auto lockpick safes",
	NoUI = false,

	Callback = function(Value)
		print("[cb] Keybind clicked!", Value)
	end,

	ChangedCallback = function(NewKey, NewModifiers)
		print("[cb] Keybind changed!", NewKey, table.unpack(NewModifiers or {}))
	end,
})

Options.KeyPicker:OnClick(function()
	print("Keybind clicked!", Options.KeyPicker:GetState())
end)

Options.KeyPicker:OnChanged(function()
	print("Keybind changed!", Options.KeyPicker.Value, table.unpack(Options.KeyPicker.Modifiers or {}))
end)

task.spawn(function()
	while task.wait(1) do
		local state = Options.KeyPicker:GetState()
		if state then
			print("KeyPicker is being held down")
		end

		if Library.Unloaded then
			break
		end
	end
end)

Options.KeyPicker:SetValue({ "MB2", "Hold" })

local KeybindNumber = 0

LeftGroupBox:AddLabel("Press Keybind"):AddKeyPicker("KeyPicker2", {
	Default = "X",

	Mode = "Press",
	WaitForCallback = false,

	Text = "Increase Number",

	Callback = function()
		KeybindNumber = KeybindNumber + 1
		print("[cb] Keybind clicked! Number increased to:", KeybindNumber)
	end
})

local LeftGroupBox2 = Tabs.Main:AddLeftGroupbox("Groupbox #2")
LeftGroupBox2:AddLabel(
	"This label spans multiple lines! We're gonna run out of UI space...\nJust kidding! Scroll down!\n\n\nHello from below!",
	true
)

local TabBox = Tabs.Main:AddRightTabbox()

local Tab1 = TabBox:AddTab("Tab 1")
Tab1:AddToggle("Tab1Toggle", { Text = "Tab1 Toggle" })
	:AddKeyPicker("KeyPicker", {
	Default = "F",
	SyncToggleState = true,

	Mode = "Toggle",

	Text = "Lockdown mode",
	NoUI = false,

	Callback = function(Value)
		print("[cb] Keybind clicked!", Value)
	end,
})

local Tab2 = TabBox:AddTab("Tab 2", "anchor")
Tab2:AddLabel("This is a UI Passthrough")

local CustomFrame = Instance.new("Frame")
CustomFrame.Size = UDim2.fromScale(1, 1)
local UIListLayout = Instance.new("UIListLayout")
UIListLayout.Padding = UDim.new(0, 8)
UIListLayout.FillDirection = Enum.FillDirection.Vertical
UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
UIListLayout.Parent = CustomFrame
local TextLabel = Instance.new("TextLabel")
TextLabel.AutomaticSize = Enum.AutomaticSize.XY
TextLabel.BackgroundTransparency = 1
TextLabel.TextSize = 10
TextLabel.Text = "Hi, I'm UI Passtrough!"
TextLabel.Parent = CustomFrame
local Button = Instance.new("TextButton")
Button.Size = UDim2.fromOffset(120, 35)
Button.TextSize = 10
Button.Text = "Click me!"
Button.Parent = CustomFrame
Button.MouseButton1Click:Connect(function()
	print("You clicked a button inside a UI Passthrough!")
end)

Tab2:AddUIPassthrough("CustomUI", {
    Instance = CustomFrame,
    Height = 120,
})

Tab2:AddDivider("This is a divider")

Tab2:AddLabel("Below is a viewport! You can interact with it!", true)

Tab2:AddViewport("MyViewport", {
    Object = Instance.new("Part"),
    Camera = Instance.new("Camera"),
    Interactive = true,
    AutoFocus = true,
})

local Tab3 = TabBox:AddTab("", "armchair")
Tab3:AddButton("Test Dialog", function()
	local Dialog
	Dialog = Window:AddDialog("DialogueIdx", {
		Title = "Test Dialog",
		Description = "This is a test dialog. Please confirm or cancel.",
		AutoDismiss = true,
		OutsideClickDismiss = true,
		FooterButtons = {
			Cancel = {
				Title = "Cancel",
				Variant = "Ghost",
				Order = 1,
				Callback = function()
					print("Cancelled the dialog.")
				end
			},
			Secondary = {
				Title = "Secondary",
				Variant = "Secondary",
				Order = 2,
				Callback = function()
					print("Secondary action.")
				end
			},
			Delete = {
				Title = "Delete",
				Variant = "Destructive",
				Order = 3,
				Callback = function()
					print("Deleted the asset.")
				end
			},
			Confirm = {
				Title = "Confirm",
				Variant = "Primary",
				WaitTime = 3,
				Order = 4,
				Callback = function(self)
					print("Confirmed the dialog.")
				end
			}
		}
	})

	Dialog:AddToggle("DisableSecondary", {
		Text = "Disable Secondary Button",
		Default = false,
		Callback = function(value)
			Dialog:SetButtonDisabled("Secondary", value)
		end
	})

	Dialog:AddInput("InputTest", {
		Text = "Type something here:",
		Callback = function(value) print("Typed:", value) end
	})

	Dialog:AddToggle("SwapDeleteOrder", {
		Text = "Send Delete to Right",
		Default = false,
		Callback = function(value)
			Dialog:SetButtonOrder("Delete", value and 5 or 3)
		end
	})
end)

Library:OnUnload(function()
	print("Unloaded!")
end)

local GroupBox = Tabs.SpecialTab:AddGroupbox("Groupbox", "apple")
GroupBox:AddLabel("As you can see, in this tab the groupbox is fullsize!")
GroupBox:AddLabel("Hi\nHi from second line\nHi from third line", true)

GroupBox:AddToggle("EnableAudio", {
    Text = "Enable Audio",
    Default = false
})

local AudioSettings = GroupBox:AddDependencyBox()

AudioSettings:AddSlider("Volume", {
    Text = "Volume",
    Default = 50,
    Min = 0,
    Max = 100,
    Rounding = 0
})

AudioSettings:SetupDependencies({
    { Toggles.EnableAudio, true },
})

GroupBox:AddDivider()

GroupBox:AddLabel("This is a video!")

local MyEpicVideo = GroupBox:AddVideo("EpicVideo", {
    Video = "rbxassetid://5608321996",
	Height = 300,
})

local Playing = false

GroupBox:AddButton("Play/Pause", function()
    local Playing = not MyEpicVideo.Playing
    MyEpicVideo:SetPlaying(Playing)
end)

GroupBox:AddToggle("IsThisTheEnd", {
    Text = "Is this the end?",
    Default = false
})

local NoThisIsntTheEnd = GroupBox:AddDependencyGroupbox()

NoThisIsntTheEnd:AddLabel("No, this isn't the end!")

NoThisIsntTheEnd:AddButton("Click me, there's something special", function()
	local Notification = Library:Notify({
		Title = "Warning",
		Description = "Your CPU is on fire. Your PC will explode in: 5",
		Icon = "triangle-alert",
		Steps = 5,
	})

	for i = 1, 5 do
		Notification:ChangeStep(i)
		Notification:ChangeDescription("Your CPU is on fire. Your PC will explode in: " .. (5 - i))
		task.wait(1)
	end

	Notification:Destroy()
	Instance.new("Explosion", Library.LocalPlayer.Character.HumanoidRootPart).Position = Library.LocalPlayer.Character.HumanoidRootPart.Position
	Library.LocalPlayer.Character.Humanoid.Health:BreakJoints()
end)

NoThisIsntTheEnd:SetupDependencies({
    { Toggles.IsThisTheEnd, true },
})

Tabs.Key:AddLabel({
	Text = "Key: Banana",
	DoesWrap = true,
	Size = 16,
})

Tabs.Key:AddKeyBox(function(ReceivedKey)
	local Success = ReceivedKey == "Banana"

	print("Expected Key: Banana - Received Key:", ReceivedKey, "| Success:", Success)
	Library:Notify({
		Title = "Expected Key: Banana",
		Description = "Received Key: " .. ReceivedKey .. "\nSuccess: " .. tostring(Success),
		Time = 4,
	})
end)

Library:AddDraggableLabel("This is a Draggable Label")

local MenuGroup = Tabs.Settings:AddLeftGroupbox("Menu", "wrench")

MenuGroup:AddToggle("KeybindMenuOpen", {
	Default = Library.KeybindFrame.Visible,
	Text = "Open Keybind Menu",
	Callback = function(value)
		Library.KeybindFrame.Visible = value
	end,
})
MenuGroup:AddToggle("ShowCustomCursor", {
	Text = "Custom Cursor",
	Default = true,
	Callback = function(Value)
		Library.ShowCustomCursor = Value
	end,
})
MenuGroup:AddDropdown("NotificationSide", {
	Values = { "Left", "Right" },
	Default = "Right",

	Text = "Notification Side",

	Callback = function(Value)
		Library:SetNotifySide(Value)
	end,
})
MenuGroup:AddDropdown("DPIDropdown", {
	Values = { "50%", "75%", "100%", "125%", "150%", "175%", "200%" },
	Default = "100%",

	Text = "DPI Scale",

	Callback = function(Value)
		Value = Value:gsub("%%", "")
		local DPI = tonumber(Value)

		Library:SetDPIScale(DPI)
	end,
})

MenuGroup:AddSlider("UICornerSlider", {
	Text = "Corner Radius",
	Default = Library.CornerRadius,
	Min = 0,
	Max = 20,
	Rounding = 0,
	Callback = function(value)
		Window:SetCornerRadius(value)
	end
})

MenuGroup:AddDivider()
MenuGroup:AddLabel("Menu bind")
	:AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })

MenuGroup:AddButton("Unload", function()
	Library:Unload()
end)

Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)

SaveManager:IgnoreThemeSettings()

SaveManager:SetIgnoreIndexes({ "MenuKeybind" })

ThemeManager:SetFolder("MyScriptHub")
SaveManager:SetFolder("MyScriptHub/specific-game")
SaveManager:SetSubFolder("specific-place")

SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:AddThemeOptions(Tabs.Settings)

SaveManager:LoadAutoloadConfig()

-- ============================================================================
-- OVERHAUL DEMOS
-- ----------------------------------------------------------------------------
-- Everything below demonstrates features added by the Obsidian overhaul.
-- The existing calls above are untouched and keep working exactly as before.
-- Every demo runs inside pcall / feature checks, so loading this file against
-- an older library build never errors: missing APIs are skipped with a warn().
-- Copy any block you like into your own script.
-- ============================================================================

local function Demo(Name, Callback)
	local Ok, Err = pcall(Callback)
	if not Ok then
		warn(("[Example] %s skipped: %s"):format(Name, tostring(Err)))
	end
end

local OverhaulTab = Window:AddTab("Overhaul", "sparkles", "New elements, icons and styling")

local IconsGroup = OverhaulTab:AddLeftGroupbox("Icons", "sparkles")
local StyleGroup = OverhaulTab:AddRightGroupbox("Styling", "palette")
local NewElementsLeft = OverhaulTab:AddLeftGroupbox("New elements", "layout-grid")
local NewElementsRight = OverhaulTab:AddRightGroupbox("More elements", "boxes")
local FeatureGroup = OverhaulTab:AddRightGroupbox("Element features", "sliders-horizontal")

-- ============================================================================
-- 1. Button icons, checkbox icons, toggle knob icons
-- ============================================================================

-- Button with a left icon. `Icon` accepts a lucide name, a numeric asset id,
-- "rbxassetid://...", "rbxasset://...", "content://..." or "rbxthumb://...".
Demo("Button left icon", function()
	IconsGroup:AddButton({
		Text = "Teleport to spawn",
		Icon = "map-pin",
		IconSide = "Left",
		IconColor = "AccentColor",
		IconSize = 16,
		IconSpacing = 6,
		Func = function()
			print("[overhaul] teleported!")
		end,
	})
end)

-- Right-side icon using a custom asset id, plus the chainable setters.
Demo("Button icon setters", function()
	local SideButton = IconsGroup:AddButton({
		Text = "Custom asset icon",
		Icon = 95816097006870,
		IconSide = "Right",
		Func = function()
			print("[overhaul] asset icon clicked")
		end,
	})

	SideButton:SetIcon("star"):SetIconSide("Left"):SetIconColor("AccentColor"):SetIconSize(14)

	-- Row where each cell carries its own icon:
	local Row = IconsGroup:AddButton({ Text = "Reset", Icon = "rotate-ccw", Func = function() end })
	Row:AddButton({ Text = "Apply", Icon = "check", IconSide = "Right", Func = function() end })
end)

-- Checkbox: the custom icon replaces the checkmark when checked.
Demo("Checkbox icons", function()
	IconsGroup:AddCheckbox("OverhaulFavorite", {
		Text = "Favorite (heart replaces the checkmark)",
		Icon = "heart", -- alias of CheckedIcon
		UncheckedIcon = "heart-off",
		IconColor = "AccentColor",
		UncheckedIconColor = "FontColor",
		IconSize = 12,
		UncheckedIconTransparency = 0.5,
		Default = true,
		Callback = function(Value)
			print("[overhaul] favorite:", Value)
		end,
	})

	IconsGroup:AddCheckbox("OverhaulAssetCheck", {
		Text = "Custom asset icon when checked",
		Icon = 95816097006870,
		UncheckedIcon = "circle",
	})

	local DynamicCheck = IconsGroup:AddCheckbox("OverhaulDynamicCheck", { Text = "Dynamic checkbox icons", Default = false })
	DynamicCheck:SetIcon("star", { UncheckedIcon = "star-off", IconColor = "AccentColor" })
	DynamicCheck:SetCheckedIcon("heart"):SetIconRotation(15)
end)

-- Toggle switch with an optional knob icon.
Demo("Toggle knob icon", function()
	IconsGroup:AddToggle("OverhaulKnobToggle", {
		Text = "Auto-farm (knob icon)",
		Icon = "sparkles",
		IconColor = "BackgroundColor",
		Default = true,
		Callback = function(Value)
			print("[overhaul] auto-farm:", Value)
		end,
	})
end)

-- ============================================================================
-- 2. Styling: per-instance Info.Style and global Library:SetStyle
-- ============================================================================

-- Per-instance style overrides: pass a `Style` table on any element that
-- consumes the design tokens (Button, Checkbox, Toggle, Input, Slider, ...).
Demo("Per-instance Style", function()
	StyleGroup:AddButton({
		Text = "Styled button",
		Icon = "wand-sparkles",
		IconSide = "Left",
		Style = { Height = 28, CornerRadius = 8, TextSize = 15, Background = "AccentColor" },
		Func = function()
			print("[overhaul] styled button clicked")
		end,
	})

	StyleGroup:AddSlider("OverhaulStyledSlider", {
		Text = "Styled slider",
		Default = 40,
		Min = 0,
		Max = 100,
		Rounding = 0,
		Style = { BarHeight = 18, BallSize = 16, TrackFrom = "AccentColor" },
	})
end)

-- Global token tweaks: restyle every instance of a kind at once. Colors may be
-- scheme keys ("AccentColor") or Color3 values.
Demo("Global Library:SetStyle", function()
	Library:SetStyle("Button", { CornerRadius = 10, IconSize = 18 })
	Library:SetStyle("Checkbox", { CornerRadius = 6, CheckIconSize = 12 })
	Library:SetStyle("Slider", { BarHeight = 16 })

	-- Read / revert overrides again when you want to:
	-- Library:GetStyle("Button")
	-- Library:ResetStyle("Button")   -- nil resets every kind
end)

-- Label and Divider gained options too.
Demo("Label and Divider styles", function()
	local BadgeLabel = StyleGroup:AddLabel({
		Text = "Status: Ready",
		Icon = "circle-check",
		IconColor = "AccentColor",
		Alignment = "Left",
	})
	BadgeLabel:SetBadge("NEW")

	StyleGroup:AddDivider({
		Title = "Appearance",
		Alignment = "left",
		LineStyle = "gradient", -- "solid" | "dashed" | "gradient"
		Color = "AccentColor",
		Icon = "settings",
	})
end)

-- ============================================================================
-- 3. New elements (extras A + B): ProgressBar, ButtonGrid, TextArea,
--    Callout, KeyValue, Segmented, Stepper
-- ============================================================================

Demo("ProgressBar", function()
	local Bar = NewElementsLeft:AddProgressBar("OverhaulProgress", {
		Text = "Loading map",
		Value = 0,
		Min = 0,
		Max = 100,
		ShowValue = true,
		Height = 8,
		Animated = true,
	})
	Bar:SetValue(40)
end)

Demo("ButtonGrid", function()
	local Grid = NewElementsLeft:AddButtonGrid("OverhaulQuickTiles", {
		Columns = 2,
		Items = {
			{ Text = "Teleport", Icon = "map-pin", Tooltip = "Go to base", Callback = function() end },
			{ Text = "Copy link", Icon = "copy", Callback = function() end },
			{ Text = "Delete save", Icon = "trash-2", Risky = true, Callback = function() end },
		},
	})
	Grid:AddItem({ Text = "Reload", Icon = "refresh-cw", Callback = function() end })
end)

Demo("TextArea", function()
	NewElementsLeft:AddTextArea("OverhaulNotes", {
		Text = "Notes",
		Placeholder = "Type here...",
		Lines = 3, -- 0 = auto-grow with content
		MaxLength = 500,
		Finished = true, -- Callback fires on blur
		Changed = function(Value)
			print("[overhaul] notes:", Value)
		end,
	})
end)

Demo("Callout", function()
	local Card = NewElementsLeft:AddCallout({
		Title = "Heads up",
		Description = "This feature may be flagged on some games.",
		Icon = "triangle-alert",
		Variant = "Warning", -- Info | Success | Warning | Error | Accent
		Dismiss = true,
		Actions = {
			{ Text = "Docs", Callback = function() print("[overhaul] docs") end },
			{ Text = "Enable", Variant = "Primary", Callback = function() end },
		},
	})
	Card:SetTitle("Heads up!")
end)

Demo("KeyValue", function()
	local Stats = NewElementsLeft:AddKeyValue("OverhaulSession", {
		Text = "Session",
		Rows = { { Key = "User", Value = "Fighter" }, { Key = "Ping", Value = "42 ms" } },
		Copyable = true,
	})
	Stats:Set("Ping", "38 ms")
end)

Demo("Segmented", function()
	NewElementsLeft:AddSegmented("OverhaulQuality", {
		Text = "Quality",
		Values = { "Low", "Medium", "High" },
		Default = "Medium",
		Icons = { Low = "feather", High = "sparkles" },
		Callback = function(Value)
			print("[overhaul] quality:", Value)
		end,
	})
end)

Demo("Stepper", function()
	NewElementsLeft:AddStepper("OverhaulCount", {
		Text = "Count",
		Default = 1,
		Min = 0,
		Max = 100,
		Step = 1,
		Suffix = "x",
		Callback = function(Value)
			print("[overhaul] count:", Value)
		end,
	})
end)

-- ============================================================================
-- 4. New elements (extras C + D + E): Snippet, SwatchGrid, RadioGroup,
--    LogViewer, Section, ListBox, Sparkline, TagInput, ImageGallery
-- ============================================================================

Demo("Snippet", function()
	local Box = NewElementsRight:AddSnippet("OverhaulLoader", {
		Text = "Loader",
		Value = "loadstring(game:HttpGet('https://example.com/script.lua'))()",
		Copyable = true,
		MaxLines = 4,
	})
	Box:SetText("Loader v2")
end)

Demo("SwatchGrid", function()
	local Palette = NewElementsRight:AddSwatchGrid("OverhaulPalette", {
		Text = "Palette",
		Values = { { Name = "Purple", Color = Color3.fromRGB(125, 85, 255) }, "AccentColor", Color3.new(1, 0, 0) },
		Columns = 6,
		Selected = 1,
		Callback = function(Index, Color, Name)
			print("[overhaul] swatch:", Index, Color, Name)
		end,
	})
	Palette:Select(2)
end)

Demo("RadioGroup", function()
	NewElementsRight:AddRadioGroup("OverhaulMode", {
		Text = "Mode",
		Values = { "Safe", "Normal", "Legit" },
		Default = "Safe",
		Callback = function(Value)
			print("[overhaul] mode:", Value)
		end,
	})
end)

Demo("LogViewer", function()
	local Log = NewElementsRight:AddLogViewer({
		Text = "Output",
		Height = 120,
		MaxLines = 100,
		Timestamps = true,
		Copyable = true,
	})
	Log:Log("script loaded", "Info")
	Log:LogLines({ { "hook attached", "Success" }, { "lag detected", "Warning" }, { "boom", "Error" } })
end)

-- A Section is a collapsible groupbox: add child elements to it like you would
-- on any groupbox.
Demo("Section", function()
	local Advanced = NewElementsRight:AddSection({
		Title = "Advanced",
		Icon = "sliders-horizontal",
		Collapsed = true,
	})
	Advanced:AddToggle("OverhaulAdvancedToggle", { Text = "Advanced toggle", Default = false })
	Advanced:AddSlider("OverhaulAdvancedSlider", { Text = "Intensity", Default = 50, Min = 0, Max = 100 })
end)

Demo("ListBox", function()
	NewElementsRight:AddListBox("OverhaulTargets", {
		Text = "Targets",
		Values = { "Alpha", "Bravo", "Charlie" },
		Default = "Bravo",
		Searchable = true,
		Height = 132,
		Icons = { Alpha = "user", Bravo = "shield", Charlie = "swords" },
		Callback = function(Selected)
			print("[overhaul] selected:", Selected)
		end,
	})

	NewElementsRight:AddListBox("OverhaulFeatures", {
		Text = "Features",
		Values = { esp = "ESP", aim = "Aimbot", fps = "FPS Boost" },
		Default = { esp = true },
		Multi = true,
		Height = 110,
		Changed = function(Values)
			print("[overhaul] features:", next(Values) and Values.esp, Values.aim, Values.fps)
		end,
	})
end)

Demo("Sparkline", function()
	local Spark = NewElementsLeft:AddSparkline({
		Text = "FPS",
		Height = 40,
		MaxPoints = 60,
		Min = 0,
		Max = 120,
		Color = "AccentColor",
		Color2 = "BlueColor",
	})
	Spark:SetValues({ 55, 58, 61, 60, 62 })
	Spark:Push(64)
end)

Demo("TagInput", function()
	local Tags = NewElementsLeft:AddTagInput("OverhaulTags", {
		Text = "Tags",
		Default = { "esp", "aimbot" },
		Placeholder = "Add tag & press Enter",
		MaxTags = 12,
		Callback = function(List)
			print("[overhaul] tags:", table.concat(List, ", "))
		end,
	})
	Tags:AddTag("speed")
end)

Demo("ImageGallery", function()
	local Gallery = NewElementsRight:AddGallery("OverhaulScreens", {
		Images = {
			{ Image = 95816097006870, Caption = "Preview" },
			{ Image = "rbxassetid://5608321996", Caption = "Clip" },
		},
		Height = 180,
		AutoPlay = false,
		Interval = 3,
		ShowArrows = true,
		ShowDots = true,
	})
	Gallery:GoTo(1)
end)

-- ============================================================================
-- 5. New features on existing elements
-- ============================================================================

-- Slider: ticks, step snapping and a value input box (type a number / click).
Demo("Slider ticks and value box", function()
	FeatureGroup:AddSlider("OverhaulFov", {
		Text = "Field of view",
		Default = 70,
		Min = 40,
		Max = 120,
		Rounding = 0,
		Step = 5,
		ShowTicks = true,
		TickLabels = true,
		ShowValueBox = "onclick", -- "rightclick" | "onclick" | "always" | "none"
		ResetOnDoubleClick = true,
		Suffix = "°",
		TrackFrom = "AccentColor",
		TrackTo = "OutlineColor",
		Callback = function(Value)
			print("[overhaul] fov:", Value)
		end,
	})
end)

-- Range slider: two handles, Callback receives (Low, High).
Demo("RangeSlider", function()
	FeatureGroup:AddRangeSlider("OverhaulFpsRange", {
		Text = "Edit range",
		Min = 0,
		Max = 240,
		Rounding = 0,
		Step = 10,
		Default = { 30, 120 },
		ShowTicks = true,
		TickLabels = true,
		Suffix = "fps",
		Callback = function(Low, High)
			print("[overhaul] range:", Low, High)
		end,
	})
end)

-- Dropdown: chips, clear button, keyboard navigation and rich rows.
Demo("Dropdown chips and keyboard", function()
	FeatureGroup:AddDropdown("OverhaulChips", {
		Text = "Targets",
		Multi = true,
		AllowNull = true,
		Searchable = true,
		KeyboardNavigation = true,
		ShowChips = true,
		ClearButton = true,
		Placeholder = "Pick targets",
		Values = { Alpha = "Alpha Team", Beta = "Beta Team", Gamma = "Gamma Team" },
		ValueDescriptions = { Alpha = "Members of alpha squad" },
		ValueTooltips = { Beta = "Beta squad (tooltip in expanded panel)" },
		ValueIcons = { Alpha = "angry" },
		MaxSelected = 2,
		EmptyText = "Nothing matches",
		Callback = function(Value)
			print("[overhaul] targets:", Value)
		end,
	})
end)

-- Input: in-box icon, clear button, character counter and numeric validation.
Demo("Input icon and clear", function()
	FeatureGroup:AddInput("OverhaulPort", {
		Text = "Port",
		Default = "8080",
		Placeholder = "1-65535",
		Numeric = true,
		Integer = true,
		Min = 1,
		Max = 65535,
		Clamp = true,
		MaxLength = 5,
		Finished = true, -- commit on Enter and on blur
		Icon = "network",
		ClearButton = true,
		ShowCharacterCount = true,
	})
end)

-- PriorityDropdown: priority colors, labels, display modes and keyboard moves.
Demo("PriorityDropdown features", function()
	local Priority = FeatureGroup:AddPriorityDropdown("OverhaulPriority", {
		Text = "Target Priority",
		Values = { "Sniper", "Medic", "Heavy", "Scout" },
		Default = { "Medic", "Sniper" },
		DisplayMode = "top", -- "top" | "count" | "list"
		PriorityColors = true,
		PriorityLabels = { "Highest", "High", "Medium", "Low" },
		Searchable = true,
		Expandable = true,
		Callback = function(Order)
			print("[overhaul] priority:", table.concat(Order, ", "))
		end,
	})
	Priority:MoveUp("Scout")
end)

-- ============================================================================
-- 6. ThemeManager: new features
-- ============================================================================

Demo("ThemeManager features", function()
	ThemeManager:OnThemeChanged(function(Info)
		print("[overhaul] theme changed:", Info.Name)
	end)

	ThemeManager:RegisterTheme("Overhaul Brand", { Colors = { AccentColor = "#7d55ff" } }, { Category = "Dark" })

	-- More things you can call (see docs/addons.md):
	-- ThemeManager:ApplyTheme("Catppuccin Latte")            -- 50 built-in themes
	-- ThemeManager:SetMode("Auto", { DayTheme = "GitHub Light", NightTheme = "Default" })
	-- ThemeManager:SaveCustomTheme("My Theme")
	-- ThemeManager:ExportTheme("My Theme", { Format = "palette" })
	-- ThemeManager:RandomTheme({ Source = "Light" })
end)

-- ============================================================================
-- 7. New addons (each optional, loaded in its own pcall)
-- ============================================================================

local OverhaulAddonFiles = {
	{ "CommandPalette", "addons/CommandPalette.lua" },
	{ "LayoutManager", "addons/LayoutManager.lua" },
	{ "HelpCenter", "addons/HelpCenter.lua" },
	{ "UpdateChecker", "addons/UpdateChecker.lua" },
	{ "QuickActions", "addons/QuickActions.lua" },
}

local OverhaulAddons = {}

for _, Entry in ipairs(OverhaulAddonFiles) do
	local Ok, Addon = pcall(function()
		return loadstring(game:HttpGet(repo .. Entry[2]))()
	end)
	if Ok and type(Addon) == "table" then
		OverhaulAddons[Entry[1]] = Addon
	else
		warn(("[Example] addon %s is not available: %s"):format(Entry[1], tostring(Addon)))
	end
end

-- Ctrl+K command palette indexing every tab, element and your own commands.
Demo("CommandPalette", function()
	local CommandPalette = OverhaulAddons.CommandPalette
	CommandPalette:SetLibrary(Library)
	CommandPalette:Bind("K", { "Ctrl" })
	CommandPalette:AddCommand({
		Name = "Unload UI",
		Icon = "power",
		Keywords = "exit quit close",
		Callback = function()
			Library:Unload()
		end,
	})
	CommandPalette:Build(Tabs.Settings)
end)

-- Window layout presets (size, position, sidebar, active tab) + snap templates.
Demo("LayoutManager", function()
	local LayoutManager = OverhaulAddons.LayoutManager
	LayoutManager:SetLibrary(Library)
	LayoutManager:SetFolder("Obsidian/layouts")
	LayoutManager:EnablePersistence("last")
	LayoutManager:BuildSection(Tabs.Settings)
end)

-- F1 in-UI help modal with auto-generated pages for your tabs and elements.
Demo("HelpCenter", function()
	local HelpCenter = OverhaulAddons.HelpCenter
	HelpCenter:SetLibrary(Library)
	HelpCenter:Bind("F1")
	HelpCenter:AddPage({
		Title = "My script",
		Icon = "book-open",
		Content = "# My script\n- Press F1 for help",
	})
	HelpCenter:BuildSection(Tabs.Settings)
end)

-- Non-blocking update check against a remote Library.lua version.
Demo("UpdateChecker", function()
	local UpdateChecker = OverhaulAddons.UpdateChecker
	UpdateChecker:SetLibrary(Library)
	UpdateChecker:Check({ Url = repo .. "Library.lua", Silent = true })
	UpdateChecker:BuildSection(Tabs.Settings)
end)

-- Reusable actions: pinned buttons plus an optional floating action bar.
Demo("QuickActions", function()
	local QuickActions = OverhaulAddons.QuickActions
	QuickActions:SetLibrary(Library)
	QuickActions:Add({
		Text = "Copy JobId",
		Icon = "hash",
		Hotkey = "F6",
		Category = "Utility",
		Callback = function()
			if setclipboard then
				setclipboard(tostring(game.JobId))
			end
		end,
	})
	QuickActions:BuildSection(Tabs.Settings)
end)
