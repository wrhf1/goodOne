-- Lindora for the rev.hook backend. Made by backend/build.mjs: edit the files there, not this one.
local __modules, __cache = {}, {}
local function require(name)
	if __cache[name] == nil then
		__cache[name] = __modules[name]()
	end
	return __cache[name]
end

__modules["Library"] = function()
local cloneref = (cloneref or clonereference or function(instance: any)
	return instance
end)
local InputService: UserInputService = cloneref(game:GetService("UserInputService"))
local TextService: TextService = cloneref(game:GetService("TextService"))
local CoreGui: CoreGui = cloneref(game:GetService("CoreGui"))
local Teams: Teams = cloneref(game:GetService("Teams"))
local Players: Players = cloneref(game:GetService("Players"))
local RunService: RunService = cloneref(game:GetService("RunService"))
local TweenService: TweenService = cloneref(game:GetService("TweenService"))

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Mouse = cloneref(LocalPlayer:GetMouse())

local DrawingLib = { drawing_replaced = true, new = function(...) error("Drawing is not supported.") end }
local IsBadDrawingLib = false

if typeof(getgenv) == "function" and typeof(getgenv().Drawing) == "table" then
    DrawingLib = getgenv().Drawing
end

local setclipboard = setclipboard or nil
local getgenv = getgenv or function()
	return shared
end
local ProtectGui = protectgui or (syn and syn.protect_gui) or function() end
local GetHUI = gethui or function()
	return CoreGui
end

local assert = function(condition, errorMessage)
	if not condition then
		error(if errorMessage then errorMessage else "assert failed", 3)
	end
end

local function SafeParentUI(Instance: Instance, Parent: Instance | () -> Instance)
	local success, _error = pcall(function()
		if not Parent then
			Parent = CoreGui
		end

		local DestinationParent
		if typeof(Parent) == "function" then
			DestinationParent = Parent()
		else
			DestinationParent = Parent
		end

		Instance.Parent = DestinationParent
	end)

	if not (success and Instance.Parent) then
		Instance.Parent = LocalPlayer:WaitForChild("PlayerGui", math.huge)
	end
end

local function ParentUI(UI: Instance, SkipHiddenUI: boolean?)
	if SkipHiddenUI then
		SafeParentUI(UI, CoreGui)
		return
	end

	pcall(ProtectGui, UI)
	SafeParentUI(UI, GetHUI)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
ScreenGui.DisplayOrder = 999
ScreenGui.ResetOnSpawn = false
ParentUI(ScreenGui)

local ModalElement = Instance.new("TextButton")
ModalElement.BackgroundTransparency = 1
ModalElement.Modal = false
ModalElement.Size = UDim2.fromScale(0, 0)
ModalElement.AnchorPoint = Vector2.zero
ModalElement.Text = ""
ModalElement.ZIndex = -999
ModalElement.Parent = ScreenGui

local LibraryMainOuterFrame = nil

local Toggles = {}
local Options = {}
local Labels = {}
local Buttons = {}
local Tooltips = {}
local Dialogues = {}

-- https://github.com/deividcomsono/Obsidian/blob/main/Library.lua#L30
local BaseURL = "https://raw.githubusercontent.com/mstudio45/LinoriaLib/refs/heads/main/"
local CustomImageManager = {}
local CustomImageManagerAssets = {
    Cursor = {
        RobloxId = 9619665977,
        Path = "LinoriaLib/assets/Cursor.png",
        URL = BaseURL .. "assets/Cursor.png",

        Id = nil,
    },

    DropdownArrow = {
        RobloxId = 6282522798,
        Path = "LinoriaLib/assets/DropdownArrow.png",
        URL = BaseURL .. "assets/DropdownArrow.png",

        Id = nil,
    },

    Checker = {
        RobloxId = 12977615774,
        Path = "LinoriaLib/assets/Checker.png",
        URL = BaseURL .. "assets/Checker.png",

        Id = nil,
    },

    CheckerLong = {
        RobloxId = 12978095818,
        Path = "LinoriaLib/assets/CheckerLong.png",
        URL = BaseURL .. "assets/CheckerLong.png",

        Id = nil,
    },

    SaturationMap = {
        RobloxId = 4155801252,
        Path = "LinoriaLib/assets/SaturationMap.png",
        URL = BaseURL .. "assets/SaturationMap.png",

        Id = nil,
    }
}
do
    local function RecursiveCreatePath(Path: string, IsFile: boolean?)
        if not isfolder or not makefolder then
            return
        end

        local Segments = Path:split("/")
        local TraversedPath = ""

        if IsFile then
            table.remove(Segments, #Segments)
        end

        for _, Segment in ipairs(Segments) do
            if not isfolder(TraversedPath .. Segment) then
                makefolder(TraversedPath .. Segment)
            end

            TraversedPath = TraversedPath .. Segment .. "/"
        end

        return TraversedPath
    end

    CustomImageManager.CreatePath = RecursiveCreatePath

    function CustomImageManager.AddAsset(AssetName: string, RobloxAssetId: number, URL: string, ForceRedownload: boolean?)
        if CustomImageManagerAssets[AssetName] ~= nil then
            error(string.format("Asset %q already exists", AssetName))
        end

        assert(typeof(RobloxAssetId) == "number", "RobloxAssetId must be a number")

        CustomImageManagerAssets[AssetName] = {
            RobloxId = RobloxAssetId,
            Path = string.format("Obsidian/custom_assets/%s", AssetName),
            URL = URL,

            Id = nil,
        }

        CustomImageManager.DownloadAsset(AssetName, ForceRedownload)
    end

    function CustomImageManager.GetAsset(AssetName: string)
        if not CustomImageManagerAssets[AssetName] then
            return nil
        end

        local AssetData = CustomImageManagerAssets[AssetName]
        if AssetData.Id then
            return AssetData.Id
        end

        local AssetID = string.format("rbxassetid://%s", AssetData.RobloxId)

        if getcustomasset then
            local Success, NewID = pcall(getcustomasset, AssetData.Path)

            if Success and NewID then
                AssetID = NewID
            end
        end

        AssetData.Id = AssetID
        return AssetID
    end

    function CustomImageManager.DownloadAsset(AssetName: string, ForceRedownload: boolean?)
        if not getcustomasset or not writefile or not isfile then
            return false, "missing functions"
        end

        local AssetData = CustomImageManagerAssets[AssetName]

        RecursiveCreatePath(AssetData.Path, true)

        if ForceRedownload ~= true and isfile(AssetData.Path) then
            return true, nil
        end

        local success, errorMessage = pcall(function()
            writefile(AssetData.Path, game:HttpGet(AssetData.URL))
        end)

        return success, errorMessage
    end

    for AssetName, _ in CustomImageManagerAssets do
        CustomImageManager.DownloadAsset(AssetName)
    end
end

local DPIScale = 1;
local CONTROL_HEIGHT = 26 -- buttons, inputs, dropdowns
local ITEM_HEIGHT = 24 -- rows of a dropdown list
local TransparencyCache = {} -- transparency each instance returns to when the menu fades in

local Library = {
    Registry = {};
    RegistryMap = {};
    HudRegistry = {};

    -- colors and font --
    FontColor = Color3.fromRGB(242, 242, 242);
    MainColor = Color3.fromRGB(46, 46, 46);
    BackgroundColor = Color3.fromRGB(19, 19, 19);

    AccentColor = Color3.fromRGB(214, 180, 122);
    DisabledAccentColor = Color3.fromRGB(108, 108, 108);

    OutlineColor = Color3.fromRGB(60, 60, 60);
    DisabledOutlineColor = Color3.fromRGB(52, 52, 52);

    DisabledTextColor = Color3.fromRGB(108, 108, 108);

    -- worked out from the colors above, see Library:UpdateDerivedColors() --
    CardColor = nil;
    SubTextColor = nil;
    AccentTextColor = nil;

    RiskColor = Color3.fromRGB(255, 50, 50);

    Black = Color3.new(0, 0, 0);
    Font = Enum.Font.BuilderSansMedium;
    FontBold = Enum.Font.BuilderSansBold;

    -- appearance (use the Set... functions to change these after the window exists) --
    CornerRadius = 6; -- 0 = square
    WindowTransparency = 0; -- 0 to 1
    Gradient = 0; -- 0 = flat window, page and cards, 1 = full gradient
    WindowFrames = {}; -- what SetWindowTransparency applies to
    AnimationSpeed = 1; -- 0 = no animations, 2 = twice as fast
    ToggleStyle = "Switch"; -- "Switch" or "Checkbox", read when a toggle is created
    TextOutline = false; -- black outline around text

    -- frames --
    OpenedFrames = {};
    DependencyBoxes = {};
    DependencyGroupboxes = {};

    -- signals --
    UnloadSignals = {};
    Signals = {};

    -- gui --
    ActiveTab = nil;
    TotalTabs = 0;

    ScreenGui = ScreenGui;
    KeybindFrame = nil;
    KeybindContainer = nil;
    Window = { Holder = nil; Tabs = {}; };

    -- variables --
    VideoLink = "";
    
    Toggled = false;
    ToggleKeybind = nil;

    IsMobile = false;
    DevicePlatform = Enum.Platform.None;

    CanDrag = true;
    CantDragForced = false;

    Unloaded = false;

    -- notification --
    Notify = nil;
    NotifySide = "Left";
    ShowCustomCursor = true;
    ShowToggleFrameInKeybinds = true;
    NotifyOnError = false; -- true = Library:Notify for SafeCallback (still warns in the developer console)

    -- addons --
    SaveManager = nil;
    ThemeManager = nil;

    -- for better usage --
    Toggles = Toggles;
    Options = Options;
    Labels = Labels;
    Buttons = Buttons;
    Dialogues = Dialogues;
    ActiveDialog = nil;

    ImageManager = CustomImageManager;
    ShowCursorBinding = string.sub(tostring({}), 10);
}

if RunService:IsStudio() then
   Library.IsMobile = InputService.TouchEnabled and not InputService.MouseEnabled 
else
    pcall(function() Library.DevicePlatform = InputService:GetPlatform() end) -- For safety so the UI library doesn't error.
    Library.IsMobile = (Library.DevicePlatform == Enum.Platform.Android or Library.DevicePlatform == Enum.Platform.IOS)
end

Library.MinSize = if Library.IsMobile then Vector2.new(550, 200) else Vector2.new(550, 300)

--// Functions \\--
local function ApplyDPIScale(Position)
    return UDim2.new(Position.X.Scale, Position.X.Offset * DPIScale, Position.Y.Scale, Position.Y.Offset * DPIScale)
end

local function ApplyTextScale(TextSize)
    return TextSize * DPIScale
end

local function GetTableSize(t)
    local n = 0
    for _, _ in pairs(t) do
        n = n + 1
    end
    return n
end

local function GetPlayers(ExcludeLocalPlayer, ReturnInstances)
    local PlayerList = Players:GetPlayers()

    if ExcludeLocalPlayer then
        local Idx = table.find(PlayerList, LocalPlayer)

        if Idx then
            table.remove(PlayerList, Idx)
        end
    end

    table.sort(PlayerList, function(Player1, Player2)
        return Player1.Name:lower() < Player2.Name:lower()
    end)

    if ReturnInstances == true then
        return PlayerList
    end

    local FixedPlayerList = {}
    for _, player in next, PlayerList do
        FixedPlayerList[#FixedPlayerList + 1] = player.Name
    end

    return FixedPlayerList
end

local function GetTeams(ReturnInstances)
    local TeamList = Teams:GetTeams()

    table.sort(TeamList, function(Team1, Team2)
        return Team1.Name:lower() < Team2.Name:lower()
    end)

    if ReturnInstances == true then
        return TeamList
    end

    local FixedTeamList = {}
    for _, team in next, TeamList do
        FixedTeamList[#FixedTeamList + 1] = team.Name
    end

    return FixedTeamList
end

local function Trim(Text: string)
    return Text:match("^%s*(.-)%s*$")
end

--// Icon Module \\--
type Icon = {
    Url: string,
    Id: number,
    IconName: string,
    ImageRectOffset: Vector2,
    ImageRectSize: Vector2,
}

type IconModule = {
    Icons: { string },
    GetAsset: (Name: string) -> Icon?,
}

local FetchIcons, Icons = pcall(function()
    return (loadstring(
        game:HttpGet("https://raw.githubusercontent.com/mstudio45/lucide-roblox-direct/refs/heads/main/source.lua")
    ) :: () -> IconModule)()
end)

function IsValidCustomIcon(Icon: string)
    return typeof(Icon) == "string"
        and (Icon:match("rbxasset") or Icon:match("roblox%.com/asset/%?id=") or Icon:match("rbxthumb://type="))
end

function Library:GetIcon(IconName: string)
    if not FetchIcons or not Icons then
        return
    end

    local Success, Icon = pcall(Icons.GetAsset, IconName)
    if not Success then
        return
    end

    return Icon
end

function Library:GetCustomIcon(IconName: string)
    if not IsValidCustomIcon(IconName) then
        return Library:GetIcon(IconName)
    else
        return {
            Url = IconName,
            ImageRectOffset = Vector2.zero,
            ImageRectSize = Vector2.zero,
            Custom = true,
        }
    end
end

-- Saves a PNG from the web and returns an asset id for it, or nil if this executor can't
function Library:DownloadImage(Url: string)
    if not (getcustomasset and writefile and isfile) then
        return nil
    end

    local Success, Asset = pcall(function()
        local Path = "LinoriaLib/images/" .. Url:gsub("[^%w]", "_"):sub(-80) .. ".png"
        if not isfile(Path) then
            local Data = game:HttpGet(Url)
            assert(Data:sub(1, 4) == "\137PNG", "not a PNG")

            CustomImageManager.CreatePath(Path, true)
            writefile(Path, Data)
        end

        return getcustomasset(Path)
    end)
    return if Success then Asset else nil
end

function Library:SetIconModule(module: IconModule)
    FetchIcons = true
    Icons = module
end

function Library:GetBetterColor(Color: Color3, Add: number): Color3
    Add = Add * 2
    return Color3.fromRGB(
        math.clamp(Color.R * 255 + Add, 0, 255),
        math.clamp(Color.G * 255 + Add, 0, 255),
        math.clamp(Color.B * 255 + Add, 0, 255)
    )
end

--// Library Functions \\--
function Library:Validate(Table: { [string]: any }, Template: { [string]: any }): { [string]: any }
    if typeof(Table) ~= "table" then
        return Template
    end

    for k, v in pairs(Template) do
        if typeof(k) == "number" then
            continue
        end

        if typeof(v) == "table" then
            Table[k] = Library:Validate(Table[k], v)
        elseif Table[k] == nil then
            Table[k] = v
        end
    end

    return Table
end

function Library:SetDPIScale(value: number) 
    assert(type(value) == "number", "Expected type number for DPI scale but got " .. typeof(value))
    
    DPIScale = value / 100
    Library.MinSize = (if Library.IsMobile then Vector2.new(550, 200) else Vector2.new(550, 300)) * DPIScale
end

function Library:SafeCallback(Func, ...)
    -- https://github.com/deividcomsono/Obsidian/blob/main/Library.lua#L1100
    if not (Func and typeof(Func) == "function") then
        return
    end

    local Result = table.pack(xpcall(Func, function(Error)
        task.defer(error, debug.traceback(Error, 2))
        if Library.NotifyOnError then
            Library:Notify(Error)
        end

        return Error
    end, ...))

    if not Result[1] then
        return nil
    end

    return table.unpack(Result, 2, Result.n)
end

function Library:AttemptSave()
    if (not Library.SaveManager) then return end
    Library.SaveManager:Save()
end

function Library:Create(Class, Properties)
    local _Instance = Class

    if typeof(Class) == "string" then
        _Instance = Instance.new(Class)
    end

    for Property, Value in next, Properties do
        if (Property == "Size" or Property == "Position") then
            Value = ApplyDPIScale(Value)
        elseif Property == "TextSize" then
            Value = ApplyTextScale(Value)
        end

        local success, err = pcall(function()
            _Instance[Property] = Value
        end)

        if (not success) then
            warn(err)
        end
    end

    return _Instance
end

function Library:ApplyTextStroke(Inst)
    Inst.TextStrokeTransparency = 1

    local Stroke = Library:Create("UIStroke", {
        Color = Color3.new(0, 0, 0);
        Thickness = 1;
        LineJoinMode = Enum.LineJoinMode.Miter;
        Enabled = Library.TextOutline;
        Parent = Inst;
    })

    Library:AddToRegistry(Stroke, { Enabled = "TextOutline"; })

    return Stroke
end

function Library:CreateLabel(Properties, IsHud)
    local _Instance = Library:Create("TextLabel", {
        BackgroundTransparency = 1;
        Font = Library.Font;
        TextColor3 = Library.FontColor;
        TextSize = 16;
        TextStrokeTransparency = 0;
    })

    Library:ApplyTextStroke(_Instance)

    Library:AddToRegistry(_Instance, {
        TextColor3 = "FontColor";
    }, IsHud)

    return Library:Create(_Instance, Properties)
end

function Library:MakeDraggable(Instance, Cutoff, IsMainWindow)
    Instance.Active = true

    if Library.IsMobile == false then
        Instance.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                if IsMainWindow == true and Library.CantDragForced == true then
                    return
                end
           
                local ObjPos = Vector2.new(
                    Mouse.X - Instance.AbsolutePosition.X,
                    Mouse.Y - Instance.AbsolutePosition.Y
                )

                if ObjPos.Y > (Cutoff or 40) then
                    return
                end

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                    Library:Tween(Instance, 0.12, { Position = UDim2.new(
                        0,
                        Mouse.X - ObjPos.X + (Instance.Size.X.Offset * Instance.AnchorPoint.X),
                        0,
                        Mouse.Y - ObjPos.Y + (Instance.Size.Y.Offset * Instance.AnchorPoint.Y)
                    ) })

                    RunService.RenderStepped:Wait()
                end
            end
        end)
    else
        local Dragging, DraggingInput, DraggingStart, StartPosition

        InputService.TouchStarted:Connect(function(Input)
            if IsMainWindow == true and Library.CantDragForced == true then
                Dragging = false
                return
            end

            if not Dragging and Library:MouseIsOverFrame(Instance, Input) and (IsMainWindow == true and (Library.CanDrag == true and Library.Window.Holder.Visible == true) or true) then
                DraggingInput = Input
                DraggingStart = Input.Position
                StartPosition = Instance.Position

                local OffsetPos = Input.Position - DraggingStart
                if OffsetPos.Y > (Cutoff or 40) then
                    Dragging = false
                    return
                end

                Dragging = true
            end
        end)
        InputService.TouchMoved:Connect(function(Input)
            if IsMainWindow == true and Library.CantDragForced == true then
                Dragging = false
                return
            end

            if Input == DraggingInput and Dragging and (IsMainWindow == true and (Library.CanDrag == true and Library.Window.Holder.Visible == true) or true) then
                local OffsetPos = Input.Position - DraggingStart

                Instance.Position = UDim2.new(
                    StartPosition.X.Scale,
                    StartPosition.X.Offset + OffsetPos.X,
                    StartPosition.Y.Scale,
                    StartPosition.Y.Offset + OffsetPos.Y
                )
            end
        end)
        InputService.TouchEnded:Connect(function(Input)
            if Input == DraggingInput then 
                Dragging = false
            end
        end)
    end
end

function Library:MakeDraggableUsingParent(Instance, Parent, Cutoff, IsMainWindow)
    Instance.Active = true

    if Library.IsMobile == false then
        Instance.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                if IsMainWindow == true and Library.CantDragForced == true then
                    return
                end
  
                local ObjPos = Vector2.new(
                    Mouse.X - Parent.AbsolutePosition.X,
                    Mouse.Y - Parent.AbsolutePosition.Y
                )

                if ObjPos.Y > (Cutoff or 40) then
                    return
                end

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                    Library:Tween(Parent, 0.12, { Position = UDim2.new(
                        0,
                        Mouse.X - ObjPos.X + (Parent.Size.X.Offset * Parent.AnchorPoint.X),
                        0,
                        Mouse.Y - ObjPos.Y + (Parent.Size.Y.Offset * Parent.AnchorPoint.Y)
                    ) })

                    RunService.RenderStepped:Wait()
                end
            end
        end)
    else  
        Library:MakeDraggable(Parent, Cutoff, IsMainWindow)
    end
end

-- Calls OnMove every frame until the mouse is released, for sliders. Keeps the tab from scrolling meanwhile.
function Library:TrackDrag(OnMove)
    if Library.IsMobile then
        Library.CanDrag = false
    end

    local ActiveTab = Library.Window.Tabs[Library.ActiveTab]
    local Sides = if ActiveTab then ActiveTab:GetSides() else {}

    for _, Side in next, Sides do
        Side.ScrollingEnabled = false
    end

    while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
        OnMove()
        RunService.RenderStepped:Wait()
    end

    for _, Side in next, Sides do
        Side.ScrollingEnabled = true
    end

    if Library.IsMobile then
        Library.CanDrag = true
    end

    Library:AttemptSave()
end

function Library:MakeResizable(Instance, MinSize)
    if Library.IsMobile then
        return
    end

    Instance.Active = true
    
    local ResizerImage_Size = 25 * DPIScale
    local ResizerImage_HoverTransparency = 0.5

    local Resizer = Library:Create("Frame", {
        SizeConstraint = Enum.SizeConstraint.RelativeXX;
        BackgroundColor3 = Color3.new(0, 0, 0);
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Size = UDim2.new(0, 30, 0, 30);
        Position = UDim2.new(1, -30, 1, -30);
        Visible = true;
        ClipsDescendants = true;
        ZIndex = 1;
        Parent = Instance;--Library.ScreenGui;
    })

    local ResizerImage = Library:Create("ImageButton", {
        BackgroundColor3 = Library.AccentColor;
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Size = UDim2.new(2, 0, 2, 0);
        Position = UDim2.new(1, -30, 1, -30);
        ZIndex = 2;
        Parent = Resizer;
    })

    local ResizerImageUICorner = Library:Create("UICorner", {
        CornerRadius = UDim.new(0.5, 0);
        Parent = ResizerImage;
    })

    Library:AddToRegistry(ResizerImage, { BackgroundColor3 = "AccentColor"; })

    Resizer.Size = UDim2.fromOffset(ResizerImage_Size, ResizerImage_Size)
    Resizer.Position = UDim2.new(1, -ResizerImage_Size, 1, -ResizerImage_Size)
    MinSize = MinSize or Library.MinSize

    local OffsetPos
    Resizer.Parent = Instance

    local function FinishResize(Transparency)
        ResizerImage.Position = UDim2.new()
        ResizerImage.Size = UDim2.new(2, 0, 2, 0)
        ResizerImage.Parent = Resizer
        ResizerImage.BackgroundTransparency = Transparency
        ResizerImageUICorner.Parent = ResizerImage
        OffsetPos = nil
    end

    ResizerImage.MouseButton1Down:Connect(function()
        if not OffsetPos then
            OffsetPos = Vector2.new(Mouse.X - (Instance.AbsolutePosition.X + Instance.AbsoluteSize.X), Mouse.Y - (Instance.AbsolutePosition.Y + Instance.AbsoluteSize.Y))

            ResizerImage.BackgroundTransparency = 1
            ResizerImage.Size = UDim2.fromOffset(Library.ScreenGui.AbsoluteSize.X, Library.ScreenGui.AbsoluteSize.Y)
            ResizerImage.Position = UDim2.new()
            ResizerImageUICorner.Parent = nil
            ResizerImage.Parent = Library.ScreenGui
        end
    end)

    ResizerImage.MouseMoved:Connect(function()
        if OffsetPos then		
            local MousePos = Vector2.new(Mouse.X - OffsetPos.X, Mouse.Y - OffsetPos.Y)
            local FinalSize = Vector2.new(math.clamp(MousePos.X - Instance.AbsolutePosition.X, MinSize.X, math.huge), math.clamp(MousePos.Y - Instance.AbsolutePosition.Y, MinSize.Y, math.huge))
            Instance.Size = UDim2.fromOffset(FinalSize.X, FinalSize.Y)
        end
    end)

    ResizerImage.MouseEnter:Connect(function()
        FinishResize(ResizerImage_HoverTransparency)
    end)

    ResizerImage.MouseLeave:Connect(function()
        FinishResize(1)
    end)

    ResizerImage.MouseButton1Up:Connect(function()
        FinishResize(ResizerImage_HoverTransparency)
    end)

    return Resizer
end

function Library:AddToolTip(InfoStr, DisabledInfoStr, HoverInstance)
    InfoStr = typeof(InfoStr) == "string" and InfoStr or nil
    DisabledInfoStr = typeof(DisabledInfoStr) == "string" and DisabledInfoStr or nil

    local Tooltip = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;

        ZIndex = 100;
        Parent = Library.ScreenGui;

        Visible = false;
    })

    Library:ApplyBorder(Tooltip)

    local Label = Library:CreateLabel({
        Position = UDim2.fromOffset(8, 5);
        
        TextSize = 14;
        Text = InfoStr;
        TextColor3 = Library.FontColor;
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = Tooltip.ZIndex + 1;

        Parent = Tooltip;
    })

    Library:AddToRegistry(Tooltip, {
        BackgroundColor3 = "MainColor";
        BorderColor3 = "OutlineColor";
    })

    Library:AddToRegistry(Label, {
        TextColor3 = "FontColor",
    })

    local TooltipTable = {
        Tooltip = Tooltip;
        Disabled = false;

        Signals = {};
    }
    local IsHovering = false

    local function UpdateText(Text)
        if Text == nil then return end

        local X, Y = Library:GetTextBounds(Text, Library.Font, 14 * DPIScale)

        Label.Text = Text
        Tooltip.Size = UDim2.fromOffset(X + 16 * DPIScale, Y + 10 * DPIScale)
        Label.Size = UDim2.fromOffset(X, Y)
    end

    local function GiveSignal(Connection: RBXScriptConnection | RBXScriptSignal)
        local ConnectionType = typeof(Connection)
        if Connection and (ConnectionType == "RBXScriptConnection" or ConnectionType == "RBXScriptSignal") then
            table.insert(TooltipTable.Signals, Connection)
        end

        return Connection
    end

    UpdateText(InfoStr)

    GiveSignal(HoverInstance.MouseEnter:Connect(function()
        if Library:MouseIsOverOpenedFrame() then
            Tooltip.Visible = false
            return
        end

        if not TooltipTable.Disabled then
            if InfoStr == nil or InfoStr == "" then
                Tooltip.Visible = false
                return
            end

            if Label.Text ~= InfoStr then
                UpdateText(InfoStr)
            end
        else
            if DisabledInfoStr == nil or DisabledInfoStr == "" then
                Tooltip.Visible = false
                return
            end

            if Label.Text ~= DisabledInfoStr then 
                UpdateText(DisabledInfoStr)
            end
        end

        IsHovering = true

        Tooltip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        Tooltip.Visible = true

        while IsHovering do
            if TooltipTable.Disabled == true and DisabledInfoStr == nil then break end

            RunService.Heartbeat:Wait()
            Tooltip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        end

        IsHovering = false
        Tooltip.Visible = false
    end))

    GiveSignal(HoverInstance.MouseLeave:Connect(function()
        IsHovering = false
        Tooltip.Visible = false
    end))
    
    if LibraryMainOuterFrame then
        GiveSignal(LibraryMainOuterFrame:GetPropertyChangedSignal("Visible"):Connect(function()
            if LibraryMainOuterFrame.Visible == false then
                IsHovering = false
                Tooltip.Visible = false
            end
        end))
    end

    function TooltipTable:Destroy()
        for Idx = #TooltipTable.Signals, 1, -1 do
            local Connection = table.remove(TooltipTable.Signals, Idx)
            if Connection and Connection.Connected then
                Connection:Disconnect()
            end
        end

        Tooltip:Destroy()
    end

    table.insert(Tooltips, TooltipTable)
    return TooltipTable
end

function Library:MouseIsOverFrame(Frame, Input)
    local Pos = Mouse
    if Library.IsMobile and Input then 
        Pos = Input.Position
    end

    local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize
    if Pos.X >= AbsPos.X and Pos.X <= AbsPos.X + AbsSize.X
        and Pos.Y >= AbsPos.Y and Pos.Y <= AbsPos.Y + AbsSize.Y then

        return true
    end

    return false
end

function Library:IsFrameInsideDialog(Frame)
    if not Library.ActiveDialog then return false end

    local Pos = Frame.AbsolutePosition
    local AbsPos, AbsSize = Library.ActiveDialog.Container.AbsolutePosition, Library.ActiveDialog.Container.AbsoluteSize
   
    if Pos.X >= AbsPos.X and Pos.X <= AbsPos.X + AbsSize.X
        and Pos.Y >= AbsPos.Y and Pos.Y <= AbsPos.Y + AbsSize.Y then

        return true
    end

    return false
end

function Library:MouseIsOverOpenedFrame(Input)
    -- Inside active dialog
    if Library.ActiveDialog then
        if Library:MouseIsOverFrame(Library.ActiveDialog.Container, Input) then
            return false
        end

        return true
    end

    -- Inside opened frames
    for Frame, _ in next, Library.OpenedFrames do
        if Library:MouseIsOverFrame(Frame, Input) then
            return true
        end
    end

    return false
end

function Library:OnHighlight(HighlightInstance, Instance, Properties, PropertiesDefault, condition)
    local function undoHighlight()
        local Reg = Library.RegistryMap[Instance]

        for Property, ColorIdx in next, PropertiesDefault do
            Instance[Property] = Library[ColorIdx] or ColorIdx

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx
            end
        end
    end

    local function doHighlight()
        if condition and not condition() then 
            undoHighlight()
            return 
        end

        if Library.ActiveDialog and not Library:IsFrameInsideDialog(Instance) then
            undoHighlight()
            return
        end

        local Reg = Library.RegistryMap[Instance]

        for Property, ColorIdx in next, Properties do
            Instance[Property] = Library[ColorIdx] or ColorIdx

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx
            end
        end
    end

    HighlightInstance.MouseEnter:Connect(doHighlight)
    HighlightInstance.MouseMoved:Connect(doHighlight)
    HighlightInstance.MouseLeave:Connect(undoHighlight)
end

function Library:UpdateDependencyBoxes()
    for _, Depbox in next, Library.DependencyBoxes do
        Depbox:Update()
    end
end

function Library:UpdateDependencyGroupboxes()
    for _, Depbox in next, Library.DependencyGroupboxes do
        Depbox:Update()
    end
end

function Library:MapValue(Value, MinA, MaxA, MinB, MaxB)
    return (1 - ((Value - MinA) / (MaxA - MinA))) * MinB + ((Value - MinA) / (MaxA - MinA)) * MaxB
end

function Library:GetTextBounds(Text, Font, Size, Resolution)
    -- Ignores rich text formatting --
    if typeof(Resolution) == "number" then
        Resolution = Vector2.new(Resolution, 10000)
    end

    local Bounds = TextService:GetTextSize(Text:gsub("<%/?[%w:]+[^>]*>", ""), Size, Font, Resolution or Vector2.new(1920, 1080))
    return Bounds.X, Bounds.Y
end

function Library:GetDarkerColor(Color)
    local H, S, V = Color3.toHSV(Color)
    return Color3.fromHSV(H, S, V / 1.5)
end

-- Text on top of the accent color: dark on bright accents, white on dark ones.
function Library:GetContrastColor(Color)
    local Luminance = 0.299 * Color.R + 0.587 * Color.G + 0.114 * Color.B
    return if Luminance > 0.6 then Color3.fromRGB(18, 18, 20) else Color3.new(1, 1, 1)
end

function Library:UpdateDerivedColors()
    Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
    Library.AccentTextColor = Library:GetContrastColor(Library.AccentColor)
    Library.CardColor = Library.BackgroundColor:Lerp(Library.MainColor, 0.45)
    Library.SubTextColor = Library.FontColor:Lerp(Library.BackgroundColor, 0.4)
end
Library:UpdateDerivedColors()

function Library:GiveSignal(Connection: RBXScriptConnection | RBXScriptSignal) -- Only used for signals not attached to library instances, as those should be cleaned up on object destruction by Roblox
    local ConnectionType = typeof(Connection)
    if Connection and (ConnectionType == "RBXScriptConnection" or ConnectionType == "RBXScriptSignal") then
        table.insert(Library.Signals, Connection)
    end

    return Connection
end

--// Appearance \\--
-- Moves properties to new values on a spring. Changing the target halfway keeps the current speed,
-- so quick clicks bend the motion instead of restarting it. From sets where to start.
local Springs = {} -- [Instance] = { [Property] = { Goal, Speed, Values, Velocities, Type } }

local function Unpack(Value)
    local Type = typeof(Value)
    if Type == "UDim2" then
        return { Value.X.Scale, Value.X.Offset, Value.Y.Scale, Value.Y.Offset }, Type
    elseif Type == "Color3" then
        return { Value.R, Value.G, Value.B }, Type
    elseif Type == "Vector2" then
        return { Value.X, Value.Y }, Type
    end

    return { Value }, Type
end

local function Pack(Values, Type)
    if Type == "UDim2" then
        return UDim2.new(Values[1], math.round(Values[2]), Values[3], math.round(Values[4]))
    elseif Type == "Color3" then
        return Color3.new(math.clamp(Values[1], 0, 1), math.clamp(Values[2], 0, 1), math.clamp(Values[3], 0, 1))
    elseif Type == "Vector2" then
        return Vector2.new(Values[1], Values[2])
    end

    return Values[1]
end

function Library:Tween(Inst, Time, Properties, From)
    for Property, Value in next, From or {} do
        Library:StopTween(Inst, Property)
        Inst[Property] = Value
    end

    for Property, Value in next, Properties do
        if Library.AnimationSpeed <= 0 then
            Library:StopTween(Inst, Property)
            Inst[Property] = Value
            continue
        end

        Springs[Inst] = Springs[Inst] or {}
        local Spring = Springs[Inst][Property]
        if not Spring then
            local Values, Type = Unpack(Inst[Property])
            Spring = { Values = Values; Velocities = table.create(#Values, 0); Type = Type; }
            Springs[Inst][Property] = Spring
        end

        Spring.Goal = Value
        Spring.Speed = 7 * Library.AnimationSpeed / Time -- about 1% left to go after Time
    end
end

function Library:StopTween(Inst, Property)
    if Springs[Inst] then
        Springs[Inst][Property] = nil
    end
end

Library:GiveSignal(RunService.RenderStepped:Connect(function(Delta)
    -- Copies, because setting a property can start another spring
    for Inst, Properties in next, table.clone(Springs) do
        for Property, Spring in next, table.clone(Properties) do
            local Goal = Unpack(Spring.Goal)
            local Decay = math.exp(-Spring.Speed * Delta)
            local Done = true

            for Idx, Target in next, Goal do
                local Distance = Spring.Values[Idx] - Target
                local Push = (Spring.Velocities[Idx] + Spring.Speed * Distance) * Delta

                Spring.Values[Idx] = Target + (Distance + Push) * Decay
                Spring.Velocities[Idx] = (Spring.Velocities[Idx] - Spring.Speed * Push) * Decay

                if math.abs(Spring.Values[Idx] - Target) > 0.001 or math.abs(Spring.Velocities[Idx]) > 0.01 then
                    Done = false
                end
            end

            if Done then
                Properties[Property] = nil
            end
            Inst[Property] = if Done then Spring.Goal else Pack(Spring.Values, Spring.Type)
        end

        if next(Properties) == nil then
            Springs[Inst] = nil
        end
    end
end))

-- Heights that boxes are growing or shrinking to. Parents add these up instead of the sizes halfway.
local BoxHeights = setmetatable({}, { __mode = "k" })

local function GetContentHeight(Container)
    local Height = 0

    for _, Element in next, Container:GetChildren() do
        if Element:IsA("GuiObject") and Element.Visible then
            local Target = BoxHeights[Element]
            Height = Height + (if Target then Target.Height else Element.Size.Y.Offset)
        end
    end

    return Height
end

-- Clip is the frame that hides what does not fit while the box moves
local function SetBoxHeight(Box, Clip, Height, OnDone)
    local Current = BoxHeights[Box]
    if Current and Current.Height == Height then
        return
    end

    local Target = { Height = Height }
    BoxHeights[Box] = Target

    local Size = UDim2.new(Box.Size.X.Scale, Box.Size.X.Offset, 0, Height)
    local function Finish()
        if BoxHeights[Box] == Target then
            Clip.ClipsDescendants = false
            if OnDone then
                OnDone()
            end
        end
    end

    if not Library.Toggled or Library.AnimationSpeed <= 0 then
        Library:StopTween(Box, "Size")
        Box.Size = Size
        Finish()
        return
    end

    Clip.ClipsDescendants = true
    Library:Tween(Box, 0.35, { Size = Size })
    task.delay(0.4 / Library.AnimationSpeed, Finish)
end

-- Dropdown lists roll open and closed
local function OpenList(List, Size)
    if not Library.OpenedFrames[List] then
        return
    end

    if not List.Visible then
        List.Size = UDim2.fromOffset(Size.X.Offset, 0)
        List.Visible = true
    end
    Library:Tween(List, 0.3, { Size = Size })
end

local function CloseList(List)
    if not List.Visible then
        return
    end

    Library:Tween(List, 0.2, { Size = UDim2.fromOffset(List.Size.X.Offset, 0) })

    local function Hide()
        if not Library.OpenedFrames[List] then
            List.Visible = false
        end
    end
    if Library.AnimationSpeed > 0 then
        task.delay(0.2 / Library.AnimationSpeed, Hide)
    else
        Hide()
    end
end

-- For popups that just became visible
local function PopIn(Frame)
    local Scale = Frame:FindFirstChildOfClass("UIScale") or Library:Create("UIScale", { Parent = Frame; })
    Library:Tween(Scale, 0.25, { Scale = 1 }, { Scale = 0.9 })
end

-- Sets a transparency without the menu fade undoing it later.
function Library:SetFadeProperty(Inst, Property, Value)
    local Cache = TransparencyCache[Inst]
    if Cache then
        Cache[Property] = Value
    end

    if Library.Toggled or not Cache then
        Inst[Property] = Value
    end
end

-- Scale multiplies Library.CornerRadius, "Full" makes a pill.
function Library:AddCorner(Inst, Scale)
    local function GetRadius()
        if Scale == "Full" then
            return if Library.CornerRadius > 0 then UDim.new(1, 0) else UDim.new(0, 0)
        end

        return UDim.new(0, math.round(Library.CornerRadius * (Scale or 1) * DPIScale))
    end

    local Corner = Library:Create("UICorner", {
        CornerRadius = GetRadius();
        Parent = Inst;
    })

    Library:AddToRegistry(Corner, { CornerRadius = GetRadius; })
    return Corner
end

-- Draws Inner as a rounded box with an animated outline. The outline follows Inner.BorderColor3,
-- or Outer.BorderColor3 while Outer is highlighted, so theming and OnHighlight keep working on BorderColor3.
function Library:ApplyBorder(Inner, Outer, Scale)
    Inner.BorderSizePixel = 0
    Library:AddCorner(Inner, Scale)

    local function GetColor()
        if Outer and Outer.BorderColor3 ~= Library.Black then
            return Outer.BorderColor3
        end

        return Inner.BorderColor3
    end

    if Outer then
        Outer.BackgroundTransparency = 1
        Outer.BorderSizePixel = 0
    end

    local Stroke = Library:Create("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
        Color = GetColor();
        Thickness = 1;
        Parent = Inner;
    })

    local function Update()
        Library:Tween(Stroke, 0.2, { Color = GetColor() })
    end

    Inner:GetPropertyChangedSignal("BorderColor3"):Connect(Update)
    if Outer then
        Outer:GetPropertyChangedSignal("BorderColor3"):Connect(Update)
    end

    return Stroke
end

-- The box behind groupboxes and tabboxes. Outer only leaves room for the outline, tabs clip their edges.
local function CreateCard(Parent)
    local Outer = Library:Create("Frame", {
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Size = UDim2.new(1, 0, 0, 0);
        ZIndex = 2;
        Parent = Parent;
    })

    local Inner = Library:Create("Frame", {
        BackgroundColor3 = Library.CardColor;
        BorderColor3 = Library.OutlineColor;
        Size = UDim2.new(1, -2, 1, -2);
        Position = UDim2.new(0, 1, 0, 1);
        ZIndex = 4;
        Parent = Outer;
    })

    Library:AddToRegistry(Inner, {
        BackgroundColor3 = "CardColor";
        BorderColor3 = "OutlineColor";
    })
    Library:ApplyBorder(Inner)
    Library:AddSurfaceGradient(Inner, "CardColor", 0.08, -0.12, 90)

    return Outer, Inner
end

-- Shades from one version of a color to another. Above 0 is lighter, below 0 is darker.
function Library:AddSurfaceGradient(Inst, ColorIdx, From, To, Rotation)
    local function Shade(Amount)
        local Color = Library[ColorIdx]
        Amount *= Library.Gradient
        if 0.299 * Color.R + 0.587 * Color.G + 0.114 * Color.B > 0.5 then
            Amount *= 0.25 -- light themes get dirty quickly
        end

        return Color:Lerp(if Amount > 0 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0), math.abs(Amount))
    end
    local function GetColor()
        return ColorSequence.new(Shade(From), Shade(To))
    end

    -- A gradient multiplies the background, so that has to be white
    Library.RegistryMap[Inst].Properties.BackgroundColor3 = nil
    Inst.BackgroundColor3 = Color3.new(1, 1, 1)

    local Gradient = Library:Create("UIGradient", {
        Color = GetColor();
        Rotation = Rotation;
        Parent = Inst;
    })
    Library:AddToRegistry(Gradient, { Color = GetColor; })
end

function Library:SetGradient(Strength: number)
    Library.Gradient = math.clamp(Strength, 0, 1)
    Library:UpdateColorsUsingRegistry()
end

function Library:SetCornerRadius(Radius: number)
    Library.CornerRadius = math.max(Radius, 0)
    Library:UpdateColorsUsingRegistry()
end

function Library:SetTextOutline(Enabled: boolean)
    Library.TextOutline = Enabled
    Library:UpdateColorsUsingRegistry()
end

function Library:SetAnimationSpeed(Speed: number)
    Library.AnimationSpeed = math.max(Speed, 0)
end

function Library:SetFont(Font: Enum.Font, FontBold: Enum.Font?)
    local OldBold = Library.FontBold

    Library.Font = Font
    Library.FontBold = FontBold or Font

    for _, Desc in next, ScreenGui:GetDescendants() do
        if Desc:IsA("TextLabel") or Desc:IsA("TextBox") or Desc:IsA("TextButton") then
            if Desc.Font == OldBold and Desc:GetAttribute("Bold") == nil then
                Desc:SetAttribute("Bold", true)
            end

            Desc.Font = if Desc:GetAttribute("Bold") then Library.FontBold else Library.Font
        end
    end

    -- Some sizes are measured from the text
    for _, Option in next, Library.Options do
        if Option.Display then
            task.spawn(Library.SafeCallback, Library, Option.Display, Option) -- a key picker waits a frame
        end
    end
    for _, Tab in next, Library.Window.Tabs do
        Tab:SetName(Tab.Name)
    end
    if Library.Window.LayoutTitle then
        Library.Window:LayoutTitle()
    end
    if Library.Watermark.Visible then
        Library:SetWatermark(Library.WatermarkText.Text)
    end
end

function Library:SetWindowTransparency(Transparency: number)
    Library.WindowTransparency = math.clamp(Transparency, 0, 1)

    for _, Frame in next, Library.WindowFrames do
        Library:SetFadeProperty(Frame, "BackgroundTransparency", Library.WindowTransparency)
    end
end

function Library:AddToRegistry(Instance, Properties, IsHud)
    local Idx = #Library.Registry + 1
    local Data = {
        Instance = Instance;
        Properties = Properties;
        Idx = Idx;
    }

    table.insert(Library.Registry, Data)
    Library.RegistryMap[Instance] = Data

    if IsHud then
        table.insert(Library.HudRegistry, Data)
    end
end

function Library:RemoveFromRegistry(Instance)
    local Data = Library.RegistryMap[Instance]

    if Data then
        for Idx = #Library.Registry, 1, -1 do
            if Library.Registry[Idx] == Data then
                table.remove(Library.Registry, Idx)
            end
        end

        for Idx = #Library.HudRegistry, 1, -1 do
            if Library.HudRegistry[Idx] == Data then
                table.remove(Library.HudRegistry, Idx)
            end
        end

        Library.RegistryMap[Instance] = nil
    end
end

function Library:UpdateColorsUsingRegistry()
    Library:UpdateDerivedColors()

    -- TODO: Could have an "active" list of objects
    -- where the active list only contains Visible objects.

    -- IMPL: Could setup .Changed events on the AddToRegistry function
    -- that listens for the "Visible" propert being changed.
    -- Visible: true => Add to active list, and call UpdateColors function
    -- Visible: false => Remove from active list.

    -- The above would be especially efficient for a rainbow menu color or live color-changing.

    for Idx, Object in next, Library.Registry do
        for Property, ColorIdx in next, Object.Properties do
            Library:StopTween(Object.Instance, Property)

            if typeof(ColorIdx) == "string" then
                Object.Instance[Property] = Library[ColorIdx]
            elseif typeof(ColorIdx) == "function" then
                Object.Instance[Property] = ColorIdx()
            end
        end
    end
end

function Library:Unload()
    for Idx = #Library.Signals, 1, -1 do
        local Connection = table.remove(Library.Signals, Idx)
        if Connection and Connection.Connected then
            Connection:Disconnect()
        end
    end

    for _, UnloadCallback in Library.UnloadSignals do
        Library:SafeCallback(UnloadCallback)
    end

    for _, Tooltip in Tooltips do
        Library:SafeCallback(Tooltip.Destroy, Tooltip)
    end

    Library.Unloaded = true
    ScreenGui:Destroy()

    getgenv().Linoria = nil
end

function Library:OnUnload(Callback)
    table.insert(Library.UnloadSignals, Callback)
end

Library:GiveSignal(ScreenGui.DescendantRemoving:Connect(function(Instance)
    if Library.Unloaded then
        return
    end

    if Library.RegistryMap[Instance] then
        Library:RemoveFromRegistry(Instance)
    end
end))

--// Templates \\--
local Templates = { -- TO-DO: do it for missing elements.
    --// Window \\--
    Window = {
        Title = "No Title",
        AutoShow = false,
        Position = UDim2.fromOffset(175, 50),
        Size = UDim2.fromOffset(0, 0),
        AnchorPoint = Vector2.zero,
        TabPadding = 1,
        MenuFadeTime = 0.2,
        NotifySide = "Left",
        ShowCustomCursor = true,
        UnlockMouseWhileOpen = true,
        Center = false,
        Subtitle = "",
        Icon = "",
        Profile = nil, -- see Window:SetProfile, false for no profile
        TabStyle = "Auto" -- "Sidebar", "Top", or "Auto": sidebar when the window is at least 640 wide
    },

    --// Elements \\--
    Video = {
        Video = "",
        Looped = false,
        Playing = false,
        Volume = 1,
        Height = 200,
        Visible = true,
    },
    UIPassthrough = {
        Instance = nil,
        Height = 24,
        Visible = true,
    }
}

--// Addons \\--
local BaseAddons = {}
do
    local BaseAddonsFuncs = {}

        function BaseAddonsFuncs:AddKeyPicker(Idx, Info)
        local ParentObj = self
        local ToggleLabel = self.TextLabel
        --local Container = self.Container;

        assert(Info.Default, string.format("AddKeyPicker (IDX: %s): Missing default value.", tostring(Idx)))

        local KeyPicker = {
            Value = nil; -- Key
            Modifiers = {}; -- Modifiers
            DisplayValue = nil; -- Picker Text

            Toggled = false;
            Mode = Info.Mode or "Toggle"; -- Always, Toggle, Hold, Press
            Type = "KeyPicker";
            Callback = Info.Callback or function(Value) end;
            ChangedCallback = Info.ChangedCallback or function(New) end;
            SyncToggleState = Info.SyncToggleState or false;
        }

        if KeyPicker.Mode == "Press" then
            assert(ParentObj.Type == "Label", "KeyPicker with the mode \"Press\" can be only applied on Labels.")
            
            KeyPicker.SyncToggleState = false
            Info.Modes = { "Press" }
            Info.Mode = "Press"
        end

        if KeyPicker.SyncToggleState then
            KeyPicker.Toggled = ParentObj.Value == true -- start from the toggle's own default
            Info.Modes = { "Toggle", "Hold" }

            if not table.find(Info.Modes, Info.Mode) then
                Info.Mode = "Toggle"
            end
        end

        local Picking = false

        -- Special Keys
        local SpecialKeys = {
            ["MB1"] = Enum.UserInputType.MouseButton1,
            ["MB2"] = Enum.UserInputType.MouseButton2,
            ["MB3"] = Enum.UserInputType.MouseButton3
        }

        local SpecialKeysInput = {
            [Enum.UserInputType.MouseButton1] = "MB1",
            [Enum.UserInputType.MouseButton2] = "MB2",
            [Enum.UserInputType.MouseButton3] = "MB3"
        }

        -- Modifiers
        local Modifiers = {
            ["LAlt"] = Enum.KeyCode.LeftAlt,
            ["RAlt"] = Enum.KeyCode.RightAlt,

            ["LCtrl"] = Enum.KeyCode.LeftControl,
            ["RCtrl"] = Enum.KeyCode.RightControl,

            ["LShift"] = Enum.KeyCode.LeftShift,
            ["RShift"] = Enum.KeyCode.RightShift,

            ["Tab"] = Enum.KeyCode.Tab,
            ["CapsLock"] = Enum.KeyCode.CapsLock
        }

        local ModifiersInput = {
            [Enum.KeyCode.LeftAlt] = "LAlt",
            [Enum.KeyCode.RightAlt] = "RAlt",

            [Enum.KeyCode.LeftControl] = "LCtrl",
            [Enum.KeyCode.RightControl] = "RCtrl",

            [Enum.KeyCode.LeftShift] = "LShift",
            [Enum.KeyCode.RightShift] = "RShift",

            [Enum.KeyCode.Tab] = "Tab",
            [Enum.KeyCode.CapsLock] = "CapsLock"
        }

        local IsModifierInput = function(Input)
            return Input.UserInputType == Enum.UserInputType.Keyboard and ModifiersInput[Input.KeyCode] ~= nil
        end

        local GetActiveModifiers = function()
            local ActiveModifiers = {}

            for Name, Input in Modifiers do
                if table.find(ActiveModifiers, Name) then continue end
                if not InputService:IsKeyDown(Input) then continue end

                table.insert(ActiveModifiers, Name)
            end

            return ActiveModifiers
        end

        local AreModifiersHeld = function(Required)
            if not (typeof(Required) == "table" and GetTableSize(Required) > 0) then 
                return true
            end

            local ActiveModifiers = GetActiveModifiers()
            local Holding = true

            for _, Name in Required do
                if table.find(ActiveModifiers, Name) then continue end

                Holding = false
                break
            end

            return Holding
        end

        local IsInputDown = function(Input)
            if not Input then 
                return false
            end

            if SpecialKeysInput[Input.UserInputType] ~= nil then
                return InputService:IsMouseButtonPressed(Input.UserInputType) and not InputService:GetFocusedTextBox()
            elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                return InputService:IsKeyDown(Input.KeyCode) and not InputService:GetFocusedTextBox()
            else
                return false
            end
        end

        local ConvertToInputModifiers = function(CurrentModifiers)
            local InputModifiers = {}

            for _, name in CurrentModifiers do
                table.insert(InputModifiers, Modifiers[name])
            end

            return InputModifiers
        end

        local VerifyModifiers = function(CurrentModifiers)
            if typeof(CurrentModifiers) ~= "table" then
                return {}
            end

            local ValidModifiers = {}

            for _, name in CurrentModifiers do
                if not Modifiers[name] then continue end

                table.insert(ValidModifiers, name)
            end

            return ValidModifiers
        end

        local PickOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 28, 0, 15);
            ZIndex = 6;
            Parent = ToggleLabel;
        })

        local PickInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 7;
            Parent = PickOuter;
        })

        Library:AddToRegistry(PickInner, {
            BackgroundColor3 = "BackgroundColor";
            BorderColor3 = "OutlineColor";
        })

        Library:ApplyBorder(PickInner, PickOuter, 0.7)

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = 13;
            Text = Info.Default;
            TextWrapped = true;
            ZIndex = 8;
            Parent = PickInner;
        })

        -- Keybinds Text
        local KeybindsToggle = {}
        do
            local KeybindsToggleContainer = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 0, 18);
                Visible = false;
                ZIndex = 110;
                Parent = Library.KeybindContainer;
            })

            local KeybindsToggleOuter = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(0, 13, 0, 13);
                Position = UDim2.new(0, 0, 0, 6);
                Visible = true;
                ZIndex = 110;
                Parent = KeybindsToggleContainer;
            })

            Library:AddToRegistry(KeybindsToggleOuter, {
                BorderColor3 = "Black";
            })

            local KeybindsToggleInner = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 111;
                Parent = KeybindsToggleOuter;
            })

            Library:AddToRegistry(KeybindsToggleInner, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })

            local KeybindsToggleStroke = Library:ApplyBorder(KeybindsToggleInner, KeybindsToggleOuter, 0.6)

            local KeybindsToggleLabel = Library:CreateLabel({
                BackgroundTransparency = 1;
                Size = UDim2.new(0, 216, 1, 0);
                Position = UDim2.new(1, 6, 0, -1);
                TextSize = 14;
                Text = "";
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 111;
                Parent = KeybindsToggleInner;
            })

            Library:Create("UIListLayout", {
                Padding = UDim.new(0, 4);
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Right;
                VerticalAlignment = Enum.VerticalAlignment.Center;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = KeybindsToggleLabel;
            })

            local KeybindsToggleRegion = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(0, 170, 1, 0);
                ZIndex = 113;
                Parent = KeybindsToggleOuter;
            })

            Library:OnHighlight(KeybindsToggleRegion, KeybindsToggleOuter,
                { BorderColor3 = "AccentColor" },
                { BorderColor3 = "Black" },
                function()
                    return true
                end
            )

            function KeybindsToggle:Display(State)
                KeybindsToggleInner.BackgroundColor3 = State and Library.AccentColor or Library.MainColor
                KeybindsToggleInner.BorderColor3 = State and Library.AccentColorDark or Library.OutlineColor
                KeybindsToggleLabel.TextColor3 = State and Library.AccentColor or Library.FontColor

                Library.RegistryMap[KeybindsToggleInner].Properties.BackgroundColor3 = State and "AccentColor" or "MainColor"
                Library.RegistryMap[KeybindsToggleInner].Properties.BorderColor3 = State and "AccentColorDark" or "OutlineColor"
                Library.RegistryMap[KeybindsToggleLabel].Properties.TextColor3 = State and "AccentColor" or "FontColor"
            end

            function KeybindsToggle:SetText(Text)
                KeybindsToggleLabel.Text = Text
            end

            function KeybindsToggle:SetVisibility(bool)
                KeybindsToggleContainer.Visible = bool
            end

            function KeybindsToggle:SetNormal(bool)
                KeybindsToggle.Normal = bool

                KeybindsToggleInner.BackgroundTransparency = if KeybindsToggle.Normal then 1 else 0
                KeybindsToggleStroke.Enabled = not KeybindsToggle.Normal

                KeybindsToggleLabel.Position = if KeybindsToggle.Normal then UDim2.new(1, -13, 0, -1) else UDim2.new(1, 6, 0, -1)
            end

            KeyPicker.DoClick = function(...) end --// make luau lsp shut up
            Library:GiveSignal(KeybindsToggleRegion.InputBegan:Connect(function(Input)
                if Library.Unloaded then
                    return
                end

                if KeybindsToggle.Normal then return end
                                        
                if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                    KeyPicker.Toggled = not KeyPicker.Toggled
                    KeyPicker:DoClick()
                end
            end))

            KeybindsToggle.Loaded = true
        end

        local ModeSelectOuter = Library:Create("Frame", {
            BorderSizePixel = 0;
            BackgroundTransparency = 1;
            Size = UDim2.new(0, 80, 0, 0);
            Visible = false;
            ZIndex = 14;
            Parent = ScreenGui;
        })

        local function UpdateMenuOuterPos()
            ModeSelectOuter.Position = UDim2.fromOffset(ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4, ToggleLabel.AbsolutePosition.Y)
        end

        UpdateMenuOuterPos()
        ToggleLabel:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdateMenuOuterPos)

        local ModeSelectInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 0, 3);
            ZIndex = 15;
            Parent = ModeSelectOuter;
        })
        Library:ApplyBorder(ModeSelectInner)

        Library:AddToRegistry(ModeSelectInner, {
            BackgroundColor3 = "BackgroundColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ModeSelectInner;
        })

        local Modes = Info.Modes or { "Always", "Toggle", "Hold" }
        local ModeButtons = {}
        local UnbindButton = {}

        for Idx, Mode in next, Modes do
            local ModeButton = {}

            local Label = Library:CreateLabel({
                Active = false;
                Size = UDim2.new(1, 0, 0, 15);
                TextSize = 13;
                Text = Mode;
                ZIndex = 16;
                Parent = ModeSelectInner;
            })
            ModeSelectInner.Size = ModeSelectInner.Size + UDim2.new(0, 0, 0, 15)
            ModeSelectOuter.Size = ModeSelectOuter.Size + UDim2.new(0, 0, 0, 18)

            function ModeButton:Select()
                for _, Button in next, ModeButtons do
                    Button:Deselect()
                end

                KeyPicker.Mode = Mode

                Label.TextColor3 = Library.AccentColor
                Library.RegistryMap[Label].Properties.TextColor3 = "AccentColor"

                ModeSelectOuter.Visible = false
            end

            function ModeButton:Deselect()
                KeyPicker.Mode = nil

                Label.TextColor3 = Library.FontColor
                Library.RegistryMap[Label].Properties.TextColor3 = "FontColor"
            end

            Label.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    ModeButton:Select()
                end
            end)

            if Mode == KeyPicker.Mode then
                ModeButton:Select()
            end

            ModeButtons[Mode] = ModeButton
        end

        -- Create Unbind button --
        do
            local UnbindInner = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Position = UDim2.new(0, 0, 0, ModeSelectInner.Size.Y.Offset + 5);
                Size = UDim2.new(1, 0, 0, 18);
                ZIndex = 15;
                Parent = ModeSelectOuter;
            })
            Library:ApplyBorder(UnbindInner)

            ModeSelectOuter.Size = ModeSelectOuter.Size + UDim2.new(0, 0, 0, 18)

            Library:AddToRegistry(UnbindInner, {
                BackgroundColor3 = "BackgroundColor";
                BorderColor3 = "OutlineColor";
            })

            local UnbindLabel = Library:CreateLabel({
                Active = false;
                Size = UDim2.new(1, 0, 0, 15);
                TextSize = 13;
                Text = "Unbind Key";
                ZIndex = 16;
                Parent = UnbindInner;
            })

            KeyPicker.SetValue = function(...) end --// make luau lsp shut up
            function UnbindButton:UnbindKey()
                KeyPicker:SetValue({ nil, KeyPicker.Mode, {} })
                ModeSelectOuter.Visible = false
            end

            UnbindLabel.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    UnbindButton:UnbindKey()
                end
            end)
        end

        function KeyPicker:Display(Text)
            DisplayLabel.Text = Text or KeyPicker.DisplayValue

            PickOuter.Size = UDim2.new(0, 999999, 0, 18)
            RunService.RenderStepped:Wait()
            PickOuter.Size = UDim2.new(0, math.max(28, DisplayLabel.TextBounds.X + 12), 0, 18)
        end

        function KeyPicker:Update()
            if Info.NoUI then
                return
            end

            local State = KeyPicker:GetState()
            local ShowToggle = Library.ShowToggleFrameInKeybinds and KeyPicker.Mode == "Toggle"

            if KeyPicker.SyncToggleState and ParentObj.Value ~= State then
                ParentObj:SetValue(State)
            end

            if KeybindsToggle.Loaded then
                KeybindsToggle:SetNormal(not ShowToggle)

                KeybindsToggle:SetVisibility(true)
                KeybindsToggle:SetText(string.format("[%s] %s (%s)", tostring(KeyPicker.DisplayValue), Info.Text, KeyPicker.Mode))
                KeybindsToggle:Display(State)
            end

            local YSize = 0
            local XSize = 0

            for _, Frame in next, Library.KeybindContainer:GetChildren() do
                if Frame:IsA("Frame") and Frame.Visible then
                    YSize = YSize + 18
                    local Label = Frame:FindFirstChild("TextLabel", true)
                    if not Label then continue end
                    
                    local LabelSize = Label.TextBounds.X + 20
                    if (LabelSize > XSize) then
                        XSize = LabelSize
                    end
                end
            end

            Library.KeybindFrame.Size = UDim2.new(0, math.max(XSize + 20, 220), 0, (YSize + 34) * DPIScale)
            UpdateMenuOuterPos()
        end

        function KeyPicker:GetState()
            if KeyPicker.Mode == "Always" then
                return true
            
            elseif KeyPicker.Mode == "Hold" then
                local Key = KeyPicker.Value
                if Key == "None" then
                    return false
                end

                if not AreModifiersHeld(KeyPicker.Modifiers) then
                    return false
                end

                if SpecialKeys[Key] ~= nil then
                    return InputService:IsMouseButtonPressed(SpecialKeys[Key]) and not InputService:GetFocusedTextBox()
                else
                    return InputService:IsKeyDown(Enum.KeyCode[Key]) and not InputService:GetFocusedTextBox()
                end

            else
                return KeyPicker.Toggled
            end
        end

        function KeyPicker:SetValue(Data, SkipCallback)
            local Key, Mode, Modifiers = Data[1], Data[2], Data[3]

            local IsKeyValid, UserInputType = pcall(function()
                if Key == "None" then
                    Key = nil
                    return nil
                end
                
                if SpecialKeys[Key] == nil then 
                    return Enum.KeyCode[Key]
                end

                return SpecialKeys[Key]
            end)

            if Key == nil then
                KeyPicker.Value = "None"
            elseif IsKeyValid then
                KeyPicker.Value = Key
            else
                KeyPicker.Value = "Unknown"
            end

            KeyPicker.Modifiers = VerifyModifiers(if typeof(Modifiers) == "table" then Modifiers else KeyPicker.Modifiers)
            KeyPicker.DisplayValue = if GetTableSize(KeyPicker.Modifiers) > 0 then (table.concat(KeyPicker.Modifiers, " + ") .. " + " .. KeyPicker.Value) else KeyPicker.Value

            DisplayLabel.Text = KeyPicker.DisplayValue

            if Mode ~= nil and ModeButtons[Mode] ~= nil then 
                ModeButtons[Mode]:Select()
            end

            KeyPicker:Display()
            KeyPicker:Update()

            if SkipCallback == true then return end
            local NewModifiers = ConvertToInputModifiers(KeyPicker.Modifiers)
            Library:SafeCallback(KeyPicker.ChangedCallback, UserInputType, NewModifiers)
            Library:SafeCallback(KeyPicker.Changed, UserInputType, NewModifiers)
        end

        function KeyPicker:OnClick(Callback)
            KeyPicker.Clicked = Callback
        end

        function KeyPicker:OnChanged(Callback)
            KeyPicker.Changed = Callback
            -- Callback(KeyPicker.Value)
        end

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, KeyPicker)
        end

        function KeyPicker:DoClick()
            if KeyPicker.Mode == "Press" then
                if KeyPicker.Toggled and Info.WaitForCallback == true then
                    return
                end

                KeyPicker.Toggled = true
            end

            Library:SafeCallback(KeyPicker.Callback, KeyPicker.Toggled)
            Library:SafeCallback(KeyPicker.Clicked, KeyPicker.Toggled)

            if KeyPicker.Mode == "Press" then
                KeyPicker.Toggled = false
            end
        end

        function KeyPicker:SetModePickerVisibility(bool)
            ModeSelectOuter.Visible = bool
            if bool then
                PopIn(ModeSelectOuter)
            end
        end

        function KeyPicker:GetModePickerVisibility()
            return ModeSelectOuter.Visible
        end

        PickOuter.InputBegan:Connect(function(PickerInput)
            if PickerInput.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame() then
                Picking = true

                KeyPicker:Display("...")

                -- Wait for an non modifier key --
                local Input
                local ActiveModifiers = {}

                local GetInput = function()
                    Input = InputService.InputBegan:Wait()
                    if InputService:GetFocusedTextBox() then
                        return true
                    end

                    return false
                end

                repeat
                    task.wait()

                    -- Wait for any input --
                    KeyPicker:Display("...")

                    if GetInput() then
                        Picking = false
                        KeyPicker:Update()
                        return
                    end

                    -- Escape --
                    if Input.KeyCode == Enum.KeyCode.Escape then
                        break
                    end

                    -- Handle modifier keys --
                    if IsModifierInput(Input) then
                        local StopLoop = false

                        repeat
                            task.wait()
                            if InputService:IsKeyDown(Input.KeyCode) then
                                task.wait(0.075)

                                if InputService:IsKeyDown(Input.KeyCode) then
                                    -- Add modifier to the key list --
                                    if not table.find(ActiveModifiers, ModifiersInput[Input.KeyCode]) then
                                        ActiveModifiers[#ActiveModifiers + 1] = ModifiersInput[Input.KeyCode]
                                        KeyPicker:Display(table.concat(ActiveModifiers, " + ") .. " + ...")
                                    end

                                    -- Wait for another input --
                                    if GetInput() then
                                        StopLoop = true
                                        break -- Invalid Input
                                    end

                                    -- Escape --
                                    if Input.KeyCode == Enum.KeyCode.Escape then
                                        break
                                    end

                                    -- Stop loop if its a normal key --
                                    if not IsModifierInput(Input) then
                                        break
                                    end
                                else
                                    if not table.find(ActiveModifiers, ModifiersInput[Input.KeyCode]) then
                                        break -- Modifier is meant to be used as a normal key --
                                    end
                                end
                            end
                        until false

                        if StopLoop then
                            Picking = false
                            KeyPicker:Update()
                            return
                        end
                    end

                    break -- Input found, end loop
                until false

                local Key = "Unknown"
                if SpecialKeysInput[Input.UserInputType] ~= nil then
                    Key = SpecialKeysInput[Input.UserInputType]
                elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                    Key = Input.KeyCode == Enum.KeyCode.Escape and "None" or Input.KeyCode.Name
                end

                ActiveModifiers = if Input.KeyCode == Enum.KeyCode.Escape or Key == "Unknown" then {} else ActiveModifiers

                KeyPicker.Toggled = false
                KeyPicker:SetValue({ Key, KeyPicker.Mode, ActiveModifiers })

                -- RunService.RenderStepped:Wait()
                repeat task.wait() until not IsInputDown(Input) or InputService:GetFocusedTextBox()
                Picking = false

            elseif PickerInput.UserInputType == Enum.UserInputType.MouseButton2 and not Library:MouseIsOverOpenedFrame() then
                local visible = KeyPicker:GetModePickerVisibility()
                
                if visible == false then
                    for _, option in next, Options do
                        if option.Type == "KeyPicker" then
                            option:SetModePickerVisibility(false)
                        end
                    end
                end

                KeyPicker:SetModePickerVisibility(not visible)
            end
        end)

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if Library.Unloaded then
                return
            end

            if KeyPicker.Value == "Unknown" then return end
        
            if (not Picking) and (not InputService:GetFocusedTextBox()) then
                local Key = KeyPicker.Value
                local HoldingModifiers = AreModifiersHeld(KeyPicker.Modifiers)
                local HoldingKey = false

                if HoldingModifiers then
                    if Input.UserInputType == Enum.UserInputType.Keyboard then
                        if Input.KeyCode.Name == Key then
                            HoldingKey = true
                        end
                    elseif SpecialKeysInput[Input.UserInputType] == Key then
                        HoldingKey = true
                    end
                end

                if KeyPicker.Mode == "Toggle" then
                    if HoldingKey then
                        KeyPicker.Toggled = not KeyPicker.Toggled
                        KeyPicker:DoClick()
                    end
                elseif KeyPicker.Mode == "Press" then
                    if HoldingKey then
                        KeyPicker:DoClick()
                    end
                end

                KeyPicker:Update()
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                local AbsPos, AbsSize = ModeSelectOuter.AbsolutePosition, ModeSelectOuter.AbsoluteSize

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    KeyPicker:SetModePickerVisibility(false)
                end
            end
        end))

        Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
            if Library.Unloaded then
                return
            end

            if (not Picking) then
                KeyPicker:Update()
            end
        end))
        
        KeyPicker:SetValue({ Info.Default, Info.Mode or "Toggle", Info.DefaultModifiers }, true)
        KeyPicker.DisplayFrame = PickOuter

        KeyPicker.Default = KeyPicker.Value
        KeyPicker.DefaultModifiers = table.clone(KeyPicker.Modifiers or {})

        Options[Idx] = KeyPicker

        return self
    end

    function BaseAddonsFuncs:AddColorPicker(Idx, Info)
        local ParentObj = self
        local ToggleLabel = self.TextLabel
        --local Container = self.Container;

        assert(Info.Default, string.format("AddColorPicker (IDX: %s): Missing default value.", tostring(Idx)))

        local HasTransparency = Info.Transparency ~= false

        local ColorPicker = {
            Value = Info.Default;

            Transparency = Info.Transparency or 0;
            Type = "ColorPicker";
            Title = typeof(Info.Title) == "string" and Info.Title or "Color picker",
            Callback = Info.Callback or function(Color) end;
            Changed = nil,
        }

        local PreviousValues = {
            Value = nil,
            Transparency = nil
        }

        local function RunCallback()
            local NewValue = ColorPicker.Value
            local NewTransparency = ColorPicker.Transparency

            if NewValue == PreviousValues.Value and NewTransparency == PreviousValues.Transparency then
                return
            end

            PreviousValues.Value = ColorPicker.Value
            PreviousValues.Transparency = ColorPicker.Transparency

            Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value, ColorPicker.Transparency)
            Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value, ColorPicker.Transparency)
        end

        function ColorPicker:SetHSVFromRGB(Color)
            local H, S, V = Color:ToHSV()

            ColorPicker.Hue = H
            ColorPicker.Sat = S
            ColorPicker.Vib = V
        end

        ColorPicker:SetHSVFromRGB(ColorPicker.Value)

        local DisplayFrame = Library:Create("Frame", {
            BackgroundColor3 = ColorPicker.Value;
            BorderColor3 = Library:GetDarkerColor(ColorPicker.Value);
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(0, 26, 0, 16);
            ZIndex = 6;
            Parent = ToggleLabel;
        })
        Library:ApplyBorder(DisplayFrame, nil, 0.7)

        -- Transparency image taken from https://github.com/matas3535/SplixPrivateDrawingLibrary/blob/main/Library.lua cus i'm lazy
        local CheckerFrame = Library:Create("ImageLabel", {
            BorderSizePixel = 0;
            Size = UDim2.fromScale(1, 1);
            ZIndex = 5;
            Image = CustomImageManager.GetAsset("Checker");
            Visible = HasTransparency;
            Parent = DisplayFrame;
        })

        Library:AddCorner(CheckerFrame, 0.7)

        -- 1/16/23
        -- Rewrote this to be placed inside the Library ScreenGui
        -- There was some issue which caused RelativeOffset to be way off
        -- Thus the color picker would never show

        local PickerFrameOuter = Library:Create("Frame", {
            Name = "Color";
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.fromOffset(242, HasTransparency and 312 or 268);
            Visible = false;
            ZIndex = 15;
            Parent = ScreenGui,
        })

        -- Under the color, or higher when it would leave the screen
        local function UpdatePickerPosition()
            local MaxY = math.max(ScreenGui.AbsoluteSize.Y - (HasTransparency and 312 or 268) * DPIScale - 6, 0)
            PickerFrameOuter.Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, math.min(DisplayFrame.AbsolutePosition.Y + 22, MaxY))
        end
        UpdatePickerPosition()
        DisplayFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdatePickerPosition)

        local PickerFrameInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 16;
            Parent = PickerFrameOuter;
        })

        Library:ApplyBorder(PickerFrameInner, PickerFrameOuter)

        local SatVibMapOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 10, 0, 30);
            Size = UDim2.new(0, 200, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        })

        local SatVibMapInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = SatVibMapOuter;
        })

        local SatVibMap = Library:Create("ImageLabel", {
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Image = CustomImageManager.GetAsset("SaturationMap");
            Parent = SatVibMapInner;
        })

        Library:ApplyBorder(SatVibMapInner, SatVibMapOuter, 0.7)
        Library:AddCorner(SatVibMap, 0.7)

        local CursorOuter = Library:Create("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5);
            Size = UDim2.new(0, 6, 0, 6);
            BackgroundTransparency = 1;
            Image = CustomImageManager.GetAsset("Cursor");
            ImageColor3 = Color3.new(0, 0, 0);
            ZIndex = 19;
            Parent = SatVibMap;
        })

        -- local CursorInner = 
        Library:Create("ImageLabel", {
            Size = UDim2.new(0, CursorOuter.Size.X.Offset - 2, 0, CursorOuter.Size.Y.Offset - 2);
            Position = UDim2.new(0, 1, 0, 1);
            BackgroundTransparency = 1;
            Image = CustomImageManager.GetAsset("Cursor");
            ZIndex = 20;
            Parent = CursorOuter;
        })

        local HueSelectorOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 218, 0, 30);
            Size = UDim2.new(0, 14, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        })

        local HueSelectorInner = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = HueSelectorOuter;
        })

        HueSelectorOuter.BackgroundTransparency = 1
        HueSelectorOuter.BorderSizePixel = 0
        Library:AddCorner(HueSelectorInner, 0.7)

        local HueCursor = Library:Create("Frame", { 
            BackgroundColor3 = Color3.new(1, 1, 1);
            AnchorPoint = Vector2.new(0, 0.5);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, 0, 0, 1);
            ZIndex = 18;
            Parent = HueSelectorInner;
        })

        local HueBoxOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(10, 237),
            Size = UDim2.new(0.5, -13, 0, 22),
            ZIndex = 18,
            Parent = PickerFrameInner;
        })

        local HueBoxInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18,
            Parent = HueBoxOuter;
        })

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 232, 232))
            });
            Rotation = 90;
            Parent = HueBoxInner;
        })

        local HueBox = Library:Create("TextBox", {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            Font = Library.Font;
            PlaceholderColor3 = Library.SubTextColor;
            PlaceholderText = "Hex color",
            Text = "#FFFFFF",
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 20,
            Parent = HueBoxInner;
        })

        Library:ApplyTextStroke(HueBox)

        local RgbBoxBase = Library:Create(HueBoxOuter:Clone(), {
            Position = UDim2.new(0.5, 3, 0, 237),
            Size = UDim2.new(0.5, -13, 0, 22),
            Parent = PickerFrameInner
        })

        local RgbBox = Library:Create(RgbBoxBase.Frame:FindFirstChild("TextBox"), {
            Text = "255, 255, 255",
            PlaceholderText = "RGB color",
            TextColor3 = Library.FontColor
        })

        -- After the clone, so that both boxes follow the theme
        Library:ApplyBorder(HueBoxInner, HueBoxOuter, 0.7)
        Library:ApplyBorder(RgbBoxBase.Frame, RgbBoxBase, 0.7)

        local TransparencyBoxOuter, TransparencyBoxInner, TransparencyCursor, TransparencyInput

        if HasTransparency then
            Library:CreateLabel({
                Position = UDim2.fromOffset(10, 266);
                Size = UDim2.new(1, -70, 0, 16);
                Text = "Transparency";
                TextSize = 14;
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 20;
                Parent = PickerFrameInner;
            })

            TransparencyInput = Library:Create("TextBox", {
                BackgroundTransparency = 1;
                ClearTextOnFocus = false;
                Font = Library.Font;
                Position = UDim2.new(1, -60, 0, 266);
                Size = UDim2.fromOffset(50, 16);
                Text = "";
                TextColor3 = Library.SubTextColor;
                TextSize = 14;
                TextXAlignment = Enum.TextXAlignment.Right;
                ZIndex = 20;
                Parent = PickerFrameInner;
            })
            Library:ApplyTextStroke(TransparencyInput)
            Library:AddToRegistry(TransparencyInput, { TextColor3 = "SubTextColor"; })

            TransparencyBoxOuter = Library:Create("Frame", {
                BorderColor3 = Color3.new(0, 0, 0);
                Position = UDim2.fromOffset(10, 286);
                Size = UDim2.new(1, -20, 0, 16);
                ZIndex = 19;
                Parent = PickerFrameInner;
            })

            TransparencyBoxInner = Library:Create("Frame", {
                BackgroundColor3 = ColorPicker.Value;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 19;
                Parent = TransparencyBoxOuter;
            })

            Library:AddToRegistry(TransparencyBoxInner, { BorderColor3 = "OutlineColor" })
            Library:ApplyBorder(TransparencyBoxInner, TransparencyBoxOuter, 0.7)

            Library:AddCorner(Library:Create("ImageLabel", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 1, 0);
                Image = CustomImageManager.GetAsset("CheckerLong");
                ZIndex = 20;
                Parent = TransparencyBoxInner;
            }), 0.7)

            TransparencyCursor = Library:Create("Frame", { 
                BackgroundColor3 = Color3.new(1, 1, 1);
                AnchorPoint = Vector2.new(0.5, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(0, 1, 1, 0);
                ZIndex = 21;
                Parent = TransparencyBoxInner;
            })
        end

        -- local DisplayLabel = 
        Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 14);
            Position = UDim2.fromOffset(10, 8);
            Font = Library.FontBold;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextSize = 14;
            Text = ColorPicker.Title,--Info.Default;
            TextWrapped = false;
            ZIndex = 16;
            Parent = PickerFrameInner;
        })

        local ContextMenu = {}
        do
            ContextMenu.Options = {}
            ContextMenu.Container = Library:Create("Frame", {
                BorderColor3 = Color3.new(),
                ZIndex = 14,

                Visible = false,
                Parent = ScreenGui
            })

            ContextMenu.Inner = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.fromScale(1, 1);
                ZIndex = 15;
                Parent = ContextMenu.Container;
            })

            Library:ApplyBorder(ContextMenu.Inner, ContextMenu.Container)

            Library:Create("UIListLayout", {
                Name = "Layout",
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = ContextMenu.Inner;
            })

            Library:Create("UIPadding", {
                Name = "Padding",
                PaddingLeft = UDim.new(0, 4),
                Parent = ContextMenu.Inner,
            })

            local function updateMenuPosition()
                ContextMenu.Container.Position = UDim2.fromOffset(
                    (DisplayFrame.AbsolutePosition.X + DisplayFrame.AbsoluteSize.X) + 4,
                    DisplayFrame.AbsolutePosition.Y + 1
                )
            end

            local function updateMenuSize()
                local menuWidth = 60
                for i, label in next, ContextMenu.Inner:GetChildren() do
                    if label:IsA("TextLabel") then
                        menuWidth = math.max(menuWidth, label.TextBounds.X)
                    end
                end

                ContextMenu.Container.Size = UDim2.fromOffset(
                    menuWidth + 8,
                    ContextMenu.Inner.Layout.AbsoluteContentSize.Y + 4
                )
            end

            DisplayFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateMenuPosition)
            ContextMenu.Inner.Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateMenuSize)

            task.spawn(updateMenuPosition)
            task.spawn(updateMenuSize)

            Library:AddToRegistry(ContextMenu.Inner, {
                BackgroundColor3 = "BackgroundColor";
                BorderColor3 = "OutlineColor";
            })

            function ContextMenu:Show()
                if Library.IsMobile then
                    Library.CanDrag = false
                end

                self.Container.Visible = true
                PopIn(self.Container)
            end

            function ContextMenu:Hide()
                if Library.IsMobile then
                    Library.CanDrag = true
                end
                
                self.Container.Visible = false
            end

            function ContextMenu:AddOption(Str, Callback)
                if typeof(Callback) ~= "function" then
                    Callback = function() end
                end

                local Button = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, 0, 0, 15);
                    TextSize = 13;
                    Text = Str;
                    ZIndex = 16;
                    Parent = self.Inner;
                    TextXAlignment = Enum.TextXAlignment.Left,
                })

                Library:OnHighlight(Button, Button, 
                    { TextColor3 = "AccentColor" },
                    { TextColor3 = "FontColor" }
                )

                Button.InputBegan:Connect(function(Input)
                    if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
                        return
                    end

                    Callback()
                end)
            end

            ContextMenu:AddOption("Copy color", function()
                Library.ColorClipboard = ColorPicker.Value
                Library:Notify("Copied color!", 2)
            end)

            ColorPicker.SetValueRGB = function(...) end --// make luau lsp shut up
            ContextMenu:AddOption("Paste color", function()
                if not Library.ColorClipboard then
                    Library:Notify("You have not copied a color!", 2)
                    return
                end

                ColorPicker:SetValueRGB(Library.ColorClipboard, ColorPicker.Transparency)
            end)

            ContextMenu:AddOption("Copy HEX", function()
                pcall(setclipboard, ColorPicker.Value:ToHex())
                Library:Notify("Copied hex code to clipboard!", 2)
            end)

            ContextMenu:AddOption("Copy RGB", function()
                pcall(setclipboard, table.concat({ math.round(ColorPicker.Value.R * 255), math.round(ColorPicker.Value.G * 255), math.round(ColorPicker.Value.B * 255) }, ", "))
                Library:Notify("Copied RGB values to clipboard!", 2)
            end)
        end
        ColorPicker.ContextMenu = ContextMenu

        Library:AddToRegistry(PickerFrameInner, { BackgroundColor3 = "BackgroundColor"; BorderColor3 = "OutlineColor"; })
        Library:AddToRegistry(SatVibMapInner, { BackgroundColor3 = "BackgroundColor"; BorderColor3 = "OutlineColor"; })

        Library:AddToRegistry(HueBoxInner, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
        Library:AddToRegistry(RgbBoxBase.Frame, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
        Library:AddToRegistry(RgbBox, { TextColor3 = "FontColor", })
        Library:AddToRegistry(HueBox, { TextColor3 = "FontColor", })

        local SequenceTable = {}

        for Hue = 0, 1, 0.1 do
            table.insert(SequenceTable, ColorSequenceKeypoint.new(Hue, Color3.fromHSV(Hue, 1, 1)))
        end

        -- local HueSelectorGradient =
        Library:Create("UIGradient", {
            Color = ColorSequence.new(SequenceTable);
            Rotation = 90;
            Parent = HueSelectorInner;
        })

        function ColorPicker:Display()
            ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib)
            SatVibMap.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1)

            Library:Create(DisplayFrame, {
                BackgroundColor3 = ColorPicker.Value;
                BackgroundTransparency = ColorPicker.Transparency;
                BorderColor3 = Library:GetDarkerColor(ColorPicker.Value);
            })

            if TransparencyBoxInner then
                TransparencyBoxInner.BackgroundColor3 = ColorPicker.Value
                TransparencyCursor.Position = UDim2.new(1 - ColorPicker.Transparency, 0, 0, 0)
                TransparencyInput.Text = math.round(ColorPicker.Transparency * 100) .. "%"
            end

            CursorOuter.Position = UDim2.new(ColorPicker.Sat, 0, 1 - ColorPicker.Vib, 0)
            HueCursor.Position = UDim2.new(0, 0, ColorPicker.Hue, 0)

            HueBox.Text = "#" .. ColorPicker.Value:ToHex()
            RgbBox.Text = table.concat({ math.round(ColorPicker.Value.R * 255), math.round(ColorPicker.Value.G * 255), math.round(ColorPicker.Value.B * 255) }, ", ")
        end

        function ColorPicker:OnChanged(Func)
            ColorPicker.Changed = Func
        end

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, ColorPicker)
        end

        function ColorPicker:Show()
            for Frame, Val in next, Library.OpenedFrames do
                if Frame.Name == "Color" then
                    Frame.Visible = false
                    Library.OpenedFrames[Frame] = nil
                end
            end

            UpdatePickerPosition()
            PickerFrameOuter.Visible = true
            PopIn(PickerFrameOuter)
            Library.OpenedFrames[PickerFrameOuter] = true
        end

        function ColorPicker:Hide()
            PickerFrameOuter.Visible = false
            Library.OpenedFrames[PickerFrameOuter] = nil
        end

        function ColorPicker:SetValue(HSV, Transparency)
            if typeof(HSV) == "Color3" then
                ColorPicker:SetValueRGB(HSV, Transparency)
                return
            end

            local Color = Color3.fromHSV(HSV[1], HSV[2], HSV[3])

            ColorPicker.Transparency = Transparency or 0
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Display()

            RunCallback()
        end

        function ColorPicker:SetValueRGB(Color, Transparency)
            ColorPicker.Transparency = Transparency or 0
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Display()

            RunCallback()
        end

        HueBox.FocusLost:Connect(function(enter)
            if enter then
                local success, result = pcall(Color3.fromHex, HueBox.Text)
                if success and typeof(result) == "Color3" then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(result)
                end
            end

            ColorPicker:Display()
            RunCallback()
            Library:AttemptSave()
        end)

        RgbBox.FocusLost:Connect(function(enter)
            if enter then
                local r, g, b = RgbBox.Text:match("(%d+),%s*(%d+),%s*(%d+)")
                if r and g and b then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(Color3.fromRGB(r, g, b))
                end
            end

            ColorPicker:Display()
            RunCallback()
            Library:AttemptSave()
        end)

        SatVibMap.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do
                    local MinX = SatVibMap.AbsolutePosition.X
                    local MaxX = MinX + SatVibMap.AbsoluteSize.X
                    local MouseX = math.clamp(Mouse.X, MinX, MaxX)

                    local MinY = SatVibMap.AbsolutePosition.Y
                    local MaxY = MinY + SatVibMap.AbsoluteSize.Y
                    local MouseY = math.clamp(Mouse.Y, MinY, MaxY)

                    ColorPicker.Sat = (MouseX - MinX) / (MaxX - MinX)
                    ColorPicker.Vib = 1 - ((MouseY - MinY) / (MaxY - MinY))
                    ColorPicker:Display()

                    RunCallback()

                    RunService.RenderStepped:Wait()
                end

                Library:AttemptSave()
            end
        end)

        HueSelectorInner.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do
                    local MinY = HueSelectorInner.AbsolutePosition.Y
                    local MaxY = MinY + HueSelectorInner.AbsoluteSize.Y
                    local MouseY = math.clamp(Mouse.Y, MinY, MaxY)

                    ColorPicker.Hue = ((MouseY - MinY) / (MaxY - MinY))
                    ColorPicker:Display()

                    RunCallback()

                    RunService.RenderStepped:Wait()
                end

                Library:AttemptSave()
            end
        end)

        DisplayFrame.InputBegan:Connect(function(Input)
            if Library:MouseIsOverOpenedFrame(Input) then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                if PickerFrameOuter.Visible then
                    ColorPicker:Hide()
                else
                    ContextMenu:Hide()
                    ColorPicker:Show()
                end
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
                ContextMenu:Show()
                ColorPicker:Hide()
            end
        end)

        if TransparencyBoxInner then
            TransparencyInput.FocusLost:Connect(function()
                local Percent = tonumber((TransparencyInput.Text:gsub("[%s%%]", "")))
                if Percent and Percent == Percent then
                    ColorPicker.Transparency = math.clamp(Percent / 100, 0, 1)
                end

                ColorPicker:Display()
                RunCallback()
                Library:AttemptSave()
            end)

            TransparencyBoxInner.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                    while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do
                        local MinX = TransparencyBoxInner.AbsolutePosition.X
                        local MaxX = MinX + TransparencyBoxInner.AbsoluteSize.X
                        local MouseX = math.clamp(Mouse.X, MinX, MaxX)

                        ColorPicker.Transparency = 1 - ((MouseX - MinX) / (MaxX - MinX))
                        ColorPicker:Display()

                        RunCallback()

                        RunService.RenderStepped:Wait()
                    end

                    Library:AttemptSave()
                end
            end)
        end

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if Library.Unloaded then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                local AbsPos, AbsSize = PickerFrameOuter.AbsolutePosition, PickerFrameOuter.AbsoluteSize

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    ColorPicker:Hide()
                end

                if not Library:MouseIsOverFrame(ContextMenu.Container) then
                    ContextMenu:Hide()
                end
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton2 and ContextMenu.Container.Visible then
                if not Library:MouseIsOverFrame(ContextMenu.Container) and not Library:MouseIsOverFrame(DisplayFrame) then
                    ContextMenu:Hide()
                end
            end
        end))

        ColorPicker:Display()
        ColorPicker.DisplayFrame = DisplayFrame

        ColorPicker.Default = ColorPicker.Value

        Options[Idx] = ColorPicker

        return self
    end

    function BaseAddonsFuncs:AddDropdown(Idx, Info)
        Info.ReturnInstanceInstead = if typeof(Info.ReturnInstanceInstead) == "boolean" then Info.ReturnInstanceInstead else false

        if Info.SpecialType == "Player" then
            Info.ExcludeLocalPlayer = if typeof(Info.ExcludeLocalPlayer) == "boolean" then Info.ExcludeLocalPlayer else false

            Info.Values = GetPlayers(Info.ExcludeLocalPlayer, Info.ReturnInstanceInstead)
            Info.AllowNull = true
        elseif Info.SpecialType == "Team" then
            Info.Values = GetTeams(Info.ReturnInstanceInstead)
            Info.AllowNull = true
        end

        assert(Info.Values, string.format("AddDropdown (IDX: %s): Missing dropdown value list.", tostring(Idx)))
        if not (Info.AllowNull or Info.Default) then
            Info.Default = 1
            warn(string.format("AddDropdown (IDX: %s): Missing default value, selected the first index instead. Pass `AllowNull` as true if this was intentional.", tostring(Idx)))
        end

        Info.Searchable = if typeof(Info.Searchable) == "boolean" then Info.Searchable else false
        Info.FormatDisplayValue = if typeof(Info.FormatDisplayValue) == "function" then Info.FormatDisplayValue else nil
        Info.FormatListValue = if typeof(Info.FormatListValue) == "function" then Info.FormatListValue else nil

        local Dropdown = {
            Values = Info.Values;
            Value = Info.Multi and {};
            DisabledValues = Info.DisabledValues or {};

            Multi = Info.Multi;
            Type = "Dropdown";
            SpecialType = Info.SpecialType; -- can be either "Player" or "Team"
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            Callback = Info.Callback or function(Value) end;
            Changed = Info.Changed or function(Value) end;

            OriginalText = Info.Text; Text = Info.Text;
            ExcludeLocalPlayer = Info.ExcludeLocalPlayer;
            ReturnInstanceInstead = Info.ReturnInstanceInstead;
        }

        local Tooltip

        local ParentObj = self
        local ToggleLabel = self.TextLabel
        local Container = self.Container

        local RelativeOffset = 0

        for _, Element in next, Container:GetChildren() do
            if not Element:IsA("UIListLayout") then
                RelativeOffset = RelativeOffset + Element.Size.Y.Offset
            end
        end

        local DropdownOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 60, 0, 18);
            Visible = Dropdown.Visible;
            ZIndex = 6;
            Parent = ToggleLabel;
        })

        Library:AddToRegistry(DropdownOuter, {
            BorderColor3 = "Black";
        })

        local DropdownInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DropdownOuter;
        })

        Library:AddToRegistry(DropdownInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 232, 232))
            });
            Rotation = 90;
            Parent = DropdownInner;
        })

        Library:ApplyBorder(DropdownInner, DropdownOuter)

        local DropdownInnerSearch
        if Info.Searchable then
            DropdownInnerSearch = Library:Create("TextBox", {
                BackgroundTransparency = 1;
                Visible = false;

                Position = UDim2.new(0, 8, 0, 0);
                Size = UDim2.new(1, -28, 1, 0);

                Font = Library.Font;
                PlaceholderColor3 = Library.SubTextColor;
                PlaceholderText = "Search...";

                Text = "";
                TextColor3 = Library.FontColor;
                TextSize = 14;
                TextStrokeTransparency = 0;
                TextXAlignment = Enum.TextXAlignment.Left;

                ClearTextOnFocus = false;

                ZIndex = 7;
                Parent = DropdownOuter;
            })

            Library:ApplyTextStroke(DropdownInnerSearch)

            Library:AddToRegistry(DropdownInnerSearch, {
                TextColor3 = "FontColor";
            })
        end

        local DropdownArrow = Library:Create("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5);
            BackgroundTransparency = 1;
            Position = UDim2.new(1, -18, 0.5, 0);
            Size = UDim2.new(0, 10, 0, 10);
            Image = CustomImageManager.GetAsset("DropdownArrow");
            ZIndex = 8;
            Parent = DropdownInner;
        })
        Library:AddToRegistry(DropdownArrow, { ImageColor3 = "FontColor"; })

        local ItemList = Library:CreateLabel({
            Position = UDim2.new(0, 8, 0, 0);
            Size = UDim2.new(1, -28, 1, 0);
            TextSize = 14;
            Text = "--";
            TextXAlignment = Enum.TextXAlignment.Left;
            TextWrapped = false;
            TextTruncate = Enum.TextTruncate.AtEnd;
            RichText = true;
            ZIndex = 7;
            Parent = DropdownInner;
        })

        Library:OnHighlight(DropdownOuter, DropdownOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                return not Dropdown.Disabled
            end
        )

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, DropdownOuter)
            Tooltip.Disabled = Dropdown.Disabled
        end

        local MAX_DROPDOWN_ITEMS = if typeof(Info.MaxVisibleDropdownItems) == "number" then math.clamp(Info.MaxVisibleDropdownItems, 4, 16) else 8

        local ListOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            ZIndex = 20;
            Visible = false;
            Parent = ScreenGui;
        })

        local OpenedXSizeForList = 0

        local function RecalculateListPosition()
            ListOuter.Position = UDim2.fromOffset(DropdownOuter.AbsolutePosition.X, DropdownOuter.AbsolutePosition.Y + DropdownOuter.Size.Y.Offset + 5)
        end

        local function RecalculateListSize(YSize)
            local Y = YSize or math.clamp(GetTableSize(Dropdown.Values) * (ITEM_HEIGHT * DPIScale), 0, MAX_DROPDOWN_ITEMS * (ITEM_HEIGHT * DPIScale)) + 6
            OpenList(ListOuter, UDim2.fromOffset(OpenedXSizeForList, Y))
        end

        RecalculateListPosition()
        RecalculateListSize()

        DropdownOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(RecalculateListPosition)
        DropdownOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(RecalculateListSize)

        local ListInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListOuter;
        })

        Library:AddToRegistry(ListInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:ApplyBorder(ListInner, ListOuter)

        local Scrolling = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            CanvasSize = UDim2.new(0, 0, 0, 0);
            Position = UDim2.new(0, 0, 0, 3);
            Size = UDim2.new(1, 0, 1, -6);
            ZIndex = 21;
            Parent = ListInner;

            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",

            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Library.AccentColor,
        })

        Library:AddToRegistry(Scrolling, {
            ScrollBarImageColor3 = "AccentColor"
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 0);
            FillDirection = Enum.FillDirection.Vertical;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Scrolling;
        })

        function Dropdown:UpdateColors()
            local TextColor = Dropdown.Disabled and "DisabledTextColor" or "FontColor"

            ItemList.TextColor3 = Library[TextColor]
            Library.RegistryMap[ItemList].Properties.TextColor3 = TextColor

            DropdownArrow.ImageColor3 = Library[TextColor]
            Library.RegistryMap[DropdownArrow].Properties.ImageColor3 = TextColor
        end

        function Dropdown:GenerateDisplayText(SelectedValue)
            local Str = ""

            if Info.Multi and typeof(SelectedValue) == "table" then
                for Idx, Value in next, Dropdown.Values do
                    if SelectedValue[Value] then
                        Str = Str .. tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(Value) or Value) .. ", "
                    end
                end

                Str = Str:sub(1, #Str - 2)
                Str = (Str == "" and "--" or Str)
            else
                if not SelectedValue then
                    return "--"
                end

                Str = tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(SelectedValue) or SelectedValue)
            end

            return Str
        end

        function Dropdown:Display()
            local Str = Dropdown:GenerateDisplayText(Dropdown.Value)
            ItemList.Text = Str

            local X = Library.OpenedFrames[ListOuter] and OpenedXSizeForList or Library:GetTextBounds(ItemList.Text, Library.Font, ItemList.TextSize, Vector2.new(ToggleLabel.AbsoluteSize.X, math.huge)) + 32 * DPIScale
            DropdownOuter.Size = UDim2.new(0, X, 0, 18)
        end

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local T = {}

                for Value, Bool in next, Dropdown.Value do
                    table.insert(T, Value)
                end

                return T
            else
                return Dropdown.Value and 1 or 0
            end
        end

        function Dropdown:BuildDropdownList()
            local Values = Dropdown.Values
            local DisabledValues = Dropdown.DisabledValues
            local Buttons = {}

            for _, Element in next, Scrolling:GetChildren() do
                if not Element:IsA("UIListLayout") then
                    Element:Destroy()
                end
            end

            local Count = 0
            OpenedXSizeForList = DropdownOuter.AbsoluteSize.X + 0.5

            for Idx, Value in next, Values do
                local StringValue = tostring(Info.FormatListValue and Info.FormatListValue(Value) or Value)
                if Info.Searchable and not string.find(string.lower(StringValue), string.lower(DropdownInnerSearch.Text), 1, true) then
                    continue
                end

                local IsDisabled = table.find(DisabledValues, StringValue)
                local Table = {}

                Count = Count + 1

                local Button = Library:Create("TextButton", {
                    AutoButtonColor = false,
                    BackgroundColor3 = Library.MainColor;
                    BorderSizePixel = 0;
                    Size = UDim2.new(1, -8, 0, ITEM_HEIGHT);
                    Text = "";
                    ZIndex = 23;
                    Parent = Scrolling;
                })

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = "MainColor";
                })
                Library:AddCorner(Button, 0.7)

                local ButtonLabel = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, -6, 1, 0);
                    Position = UDim2.new(0, 6, 0, 0);
                    TextSize = 14;
                    Text = Info.FormatDisplayValue and tostring(Info.FormatDisplayValue(StringValue)) or StringValue;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    RichText = true;
                    ZIndex = 25;
                    Parent = Button;
                })

                Library:OnHighlight(Button, Button,
                    { BackgroundColor3 = "OutlineColor" },
                    { BackgroundColor3 = "MainColor" },
                    function()
                        return not IsDisabled
                    end
                )

                local Selected

                if Info.Multi then
                    Selected = Dropdown.Value[Value]
                else
                    Selected = Dropdown.Value == Value
                end

                function Table:UpdateButton()
                    if Info.Multi then
                        Selected = Dropdown.Value[Value]
                    else
                        Selected = Dropdown.Value == Value
                    end

                    ButtonLabel.TextColor3 = Selected and Library.AccentColor or (IsDisabled and Library.DisabledAccentColor or Library.FontColor)
                    Library.RegistryMap[ButtonLabel].Properties.TextColor3 = Selected and "AccentColor" or (IsDisabled and "DisabledAccentColor" or "FontColor")
                end

                if not IsDisabled then
                    Button.MouseButton1Click:Connect(function(Input)
                        local Try = not Selected

                        if Dropdown:GetActiveValues() == 1 and (not Try) and (not Info.AllowNull) then
                        else
                            if Info.Multi then
                                Selected = Try

                                if Selected then
                                    Dropdown.Value[Value] = true
                                else
                                    Dropdown.Value[Value] = nil
                                end
                            else
                                Selected = Try

                                if Selected then
                                    Dropdown.Value = Value
                                else
                                    Dropdown.Value = nil
                                end

                                for _, OtherButton in next, Buttons do
                                    OtherButton:UpdateButton()
                                end
                            end

                            Table:UpdateButton()
                            Dropdown:Display()
                            
                            Library:UpdateDependencyBoxes()
                            Library:UpdateDependencyGroupboxes()
                            Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                            Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

                            Library:AttemptSave()
                        end
                    end)
                end

                Table:UpdateButton()
                Dropdown:Display()

                local Str = Dropdown:GenerateDisplayText(Value)
                local X = Library:GetTextBounds(Str, Library.Font, ItemList.TextSize, Vector2.new(ToggleLabel.AbsoluteSize.X, math.huge)) + 32 * DPIScale
                if X > OpenedXSizeForList then
                    OpenedXSizeForList = X
                end

                Buttons[Button] = Table
            end
            
            Scrolling.CanvasSize = UDim2.fromOffset(0, (Count * (ITEM_HEIGHT * DPIScale)))

            -- Workaround for silly roblox bug - not sure why it happens but sometimes the dropdown list will be empty
            -- ... and for some reason refreshing the Visible property fixes the issue??????? thanks roblox!
            Scrolling.Visible = false
            Scrolling.Visible = true

            local Y = math.clamp(Count * (ITEM_HEIGHT * DPIScale), 0, MAX_DROPDOWN_ITEMS * (ITEM_HEIGHT * DPIScale)) + 6
            RecalculateListSize(Y)
        end

        function Dropdown:SetValues(NewValues)
            if NewValues then
                Dropdown.Values = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddValues(NewValues)
            if typeof(NewValues) == "table" then
                for _, val in pairs(NewValues) do
                    table.insert(Dropdown.Values, val)
                end
            elseif typeof(NewValues) == "string" then
                table.insert(Dropdown.Values, NewValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetDisabledValues(NewValues)
            if NewValues then
                Dropdown.DisabledValues = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddDisabledValues(DisabledValues)
            if typeof(DisabledValues) == "table" then
                for _, val in pairs(DisabledValues) do
                    table.insert(Dropdown.DisabledValues, val)
                end
            elseif typeof(DisabledValues) == "string" then
                table.insert(Dropdown.DisabledValues, DisabledValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetVisible(Visibility)
            Dropdown.Visible = Visibility

            DropdownOuter.Visible = Dropdown.Visible
            if not Dropdown.Visible then 
                Dropdown:CloseDropdown()
            end
        end

        function Dropdown:SetDisabled(Disabled)
            Dropdown.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            if Disabled then
                Dropdown:CloseDropdown()
            end

            Dropdown:Display()
            Dropdown:UpdateColors()
        end

        function Dropdown:OpenDropdown()
            if Dropdown.Disabled then
                return
            end

            if Library.IsMobile then
                Library.CanDrag = false
            end

            if Info.Searchable then
                ItemList.Visible = false
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = true
            end
            
            Library.OpenedFrames[ListOuter] = true
            Library:Tween(DropdownArrow, 0.25, { Rotation = 180 })

            Dropdown:Display()
            RecalculateListSize()
        end

        function Dropdown:CloseDropdown()
            if Library.IsMobile then         
                Library.CanDrag = true
            end

            if Info.Searchable then
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = false
                ItemList.Visible = true
            end
        
            Library.OpenedFrames[ListOuter] = nil
            CloseList(ListOuter)
            Library:Tween(DropdownArrow, 0.25, { Rotation = 0 })

            Dropdown:Display()
            RecalculateListSize()
        end

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func

            -- if Dropdown.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Dropdown.Value);
        end

        function Dropdown:SetValue(Value)
            if Dropdown.Multi then
                local Table = {}

                for Val, Active in pairs(Value or {}) do
                    if typeof(Active) ~= "boolean" then
                        Table[Active] = true
                    elseif Active and table.find(Dropdown.Values, Val) then
                        Table[Val] = true
                    end
                end

                Dropdown.Value = Table
            else
                if table.find(Dropdown.Values, Value) then
                    Dropdown.Value = Value
                elseif not Value then
                    Dropdown.Value = nil
                end
            end

            Dropdown:BuildDropdownList()

            if not Dropdown.Disabled then
                Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
            end
        end

        function Dropdown:SetText(...)
            -- This is an Compat dropdown for Toggles, it doesn't have an TextLabel --
            return
        end

        DropdownOuter.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                if Library.OpenedFrames[ListOuter] then
                    Dropdown:CloseDropdown()
                else
                    Dropdown:OpenDropdown()
                end
            end
        end)

        if Info.Searchable then
            DropdownInnerSearch:GetPropertyChangedSignal("Text"):Connect(function()
                Dropdown:BuildDropdownList()
            end)
        end

        InputService.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                local AbsPos, AbsSize = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - DropdownOuter.AbsoluteSize.Y - 6) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    Dropdown:CloseDropdown()
                end
            end
        end)

        Dropdown:BuildDropdownList()
        Dropdown:Display()

        local Defaults = {}

        if typeof(Info.Default) == "string" then
            local DefaultIdx = table.find(Dropdown.Values, Info.Default)
            if DefaultIdx then
                table.insert(Defaults, DefaultIdx)
            end

        elseif typeof(Info.Default) == "table" then
            for _, Value in next, Info.Default do
                local DefaultIdx = table.find(Dropdown.Values, Value)
                if DefaultIdx then
                    table.insert(Defaults, DefaultIdx)
                end
            end

        elseif typeof(Info.Default) == "number" and Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index]
                end

                if (not Info.Multi) then break end
            end

            Dropdown:BuildDropdownList()
            Dropdown:Display()
        end

        task.delay(0.1, Dropdown.UpdateColors, Dropdown)

        Dropdown.DisplayFrame = DropdownOuter
        if ParentObj.Addons then
            table.insert(ParentObj.Addons, Dropdown)
        end

        Dropdown.Default = Defaults
        Dropdown.DefaultValues = Dropdown.Values

        Options[Idx] = Dropdown

        return self
    end

    BaseAddons.__index = BaseAddonsFuncs
    BaseAddons.__namecall = function(Table, Key, ...)
        return BaseAddonsFuncs[Key](...)
    end
end

--// Groupbox Addons \\--
local BaseGroupbox = {}
do
    local BaseGroupboxFuncs = {}

    -- Title on the left, value on the right. The title is cut off before it runs into the value.
    local function CreateValueRow(Container, Text, Visible, Editable)
        local Row = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, -4, 0, 16);
            Visible = Visible;
            ZIndex = 5;
            Parent = Container;
        })

        local Title = Library:CreateLabel({
            Size = UDim2.fromScale(1, 1);
            TextSize = 14;
            Text = Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextTruncate = Enum.TextTruncate.AtEnd;
            ZIndex = 5;
            Parent = Row;
            RichText = true;
        })

        local Value = Library:Create(Editable and "TextBox" or "TextLabel", {
            AnchorPoint = Vector2.new(1, 0);
            BackgroundTransparency = 1;
            Position = UDim2.fromScale(1, 0);
            Font = Library.Font;
            Text = "";
            TextColor3 = Library.SubTextColor;
            TextSize = 14;
            TextXAlignment = Enum.TextXAlignment.Right;
            RichText = not Editable;
            ZIndex = 6;
            Parent = Row;
        })
        Library:ApplyTextStroke(Value)
        Library:AddToRegistry(Value, { TextColor3 = "SubTextColor"; })

        local function SetValueText(NewText)
            local X = Library:GetTextBounds(NewText, Library.Font, 14 * DPIScale)
            local Width = math.max(X + 2, 24 * DPIScale)

            Value.Text = NewText
            Value.Size = UDim2.new(0, Width, 1, 0)
            Title.Size = UDim2.new(1, -(Width + 6 * DPIScale), 1, 0)
        end

        return Row, Title, Value, SetValueText
    end

    -- Rounds the way AddSlider always has: 0 decimals rounds down
    local function RoundTo(Value, Decimals)
        if Decimals == 0 then
            return math.floor(Value)
        end

        return tonumber(string.format("%." .. Decimals .. "f", Value))
    end

    local function CreateKnob(Track)
        local Knob = Library:Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5);
            BackgroundColor3 = Library.FontColor;
            BorderSizePixel = 0;
            Position = UDim2.fromScale(0, 0.5);
            Size = UDim2.fromOffset(12, 12);
            ZIndex = 8;
            Parent = Track;
        })
        Library:AddCorner(Knob, "Full")
        Library:AddToRegistry(Knob, { BackgroundColor3 = "FontColor"; })

        return Knob
    end

    -- A thin rounded bar with an accent fill, inside a taller frame that is easy to hit
    local function CreateTrack(Container, Visible, Height)
        local Outer = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 14);
            Visible = Visible;
            ZIndex = 5;
            Parent = Container;
        })
        Library:AddToRegistry(Outer, { BorderColor3 = "Black"; })

        local Track = Library:Create("Frame", {
            AnchorPoint = Vector2.new(0, 0.5);
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            Position = UDim2.fromScale(0, 0.5);
            Size = UDim2.new(1, 0, 0, Height);
            ZIndex = 6;
            Parent = Outer;
        })
        Library:AddToRegistry(Track, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
        Library:ApplyBorder(Track, Outer, "Full")

        local Fill = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.fromScale(0, 1);
            ZIndex = 7;
            Parent = Track;
        })
        Library:AddToRegistry(Fill, { BackgroundColor3 = "AccentColor"; })
        Library:AddCorner(Fill, "Full")

        return Outer, Track, Fill
    end

    -- For elements built only from the listed frames (their spacers included)
    local function AddSetVisible(Element, Groupbox, Frames)
        function Element:SetVisible(Visible)
            Element.Visible = Visible

            for _, Frame in next, Frames do
                Frame.Visible = Visible
            end

            Groupbox:Resize()
        end
    end

    function BaseGroupboxFuncs:AddBlank(Size, Visible)
        local Groupbox = self
        local Container = Groupbox.Container

        return Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, Size);
            Visible = if typeof(Visible) == "boolean" then Visible else true;
            ZIndex = 1;
            Parent = Container;
        })
    end

    function BaseGroupboxFuncs:AddDivider(...)
        local Params = select(1, ...)
        local Text
        local MarginTop = 3
        local MarginBottom = 10

        if typeof(Params) == "table" then
            Text = Params.Text
            MarginTop = Params.MarginTop or Params.Margin or 3
            MarginBottom = Params.MarginBottom or Params.Margin or 10
        elseif typeof(Params) == "string" then
            Text = Params
        end

        local Groupbox = self
        local Container = self.Container

        Groupbox:AddBlank(MarginTop)

        local DividerOuter = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, -4, 0, Text and 14 or 1);
            ZIndex = 5;
            Parent = Container;
        })

        local function AddLine(AnchorX, Size)
            local Line = Library:Create("Frame", {
                AnchorPoint = Vector2.new(AnchorX, 0.5);
                BackgroundColor3 = Library.OutlineColor;
                BorderSizePixel = 0;
                Position = UDim2.fromScale(AnchorX, 0.5);
                ZIndex = 5;
                Parent = DividerOuter;
            })
            Line.Size = Size

            Library:AddToRegistry(Line, { BackgroundColor3 = "OutlineColor"; })
        end

        if Text then
            local Label = Library:CreateLabel({
                Size = UDim2.fromScale(1, 1);
                Text = Text;
                TextColor3 = Library.SubTextColor;
                TextSize = 13;
                ZIndex = 6;
                Parent = DividerOuter;
                RichText = true;
            })
            Library.RegistryMap[Label].Properties.TextColor3 = "SubTextColor"

            local X = Library:GetTextBounds(Text, Library.Font, 13 * DPIScale)
            local LineSize = UDim2.new(0.5, -(math.floor(X / 2) + 8 * DPIScale), 0, 1)

            AddLine(0, LineSize)
            AddLine(1, LineSize)
        else
            AddLine(0.5, UDim2.new(1, 0, 0, 1))
        end

        Groupbox:AddBlank(MarginBottom)
        Groupbox:Resize()

        table.insert(Groupbox.Elements, {
            Holder = DividerOuter,
            Type = "Divider",
        })
    end

    function BaseGroupboxFuncs:AddLabel(...)
        local Data = {}

        if select(2, ...) ~= nil and typeof(select(2, ...)) == "table" then
            if select(1, ...) ~= nil then
                assert(typeof(select(1, ...)) == "string", "Expected string for Idx, got " .. typeof(select(1, ...)))
            end
            
            local Params = select(2, ...)

            Data.Text = Params.Text or ""
            Data.DoesWrap = Params.DoesWrap or false
            Data.Idx = select(1, ...)
        else
            Data.Text = select(1, ...) or ""
            Data.DoesWrap = select(2, ...) or false
            Data.Idx = select(3, ...) or nil
        end

        Data.OriginalText = Data.Text
        
        local Label = {
            Type = "Label"
        }

        -- local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local TextLabel = Library:CreateLabel({
            Size = UDim2.new(1, -4, 0, 18);
            TextSize = 14;
            Text = Data.Text;
            TextWrapped = Data.DoesWrap or false,
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
            RichText = true;
        })

        if Data.DoesWrap then
            local Y = select(2, Library:GetTextBounds(Data.Text, Library.Font, 14 * DPIScale, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
            TextLabel.Size = UDim2.new(1, -4, 0, Y)
        else
            Library:Create("UIListLayout", {
                Padding = UDim.new(0, 6 * DPIScale);
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Right;
                VerticalAlignment = Enum.VerticalAlignment.Center;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TextLabel;
            })
        end

        Label.TextLabel = TextLabel
        Label.Container = Container

        function Label:SetText(Text)
            TextLabel.Text = Text

            if Data.DoesWrap then
                local Y = select(2, Library:GetTextBounds(Text, Library.Font, 14 * DPIScale, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
                TextLabel.Size = UDim2.new(1, -4, 0, Y)
            end

            Groupbox:Resize()
        end

        if (not Data.DoesWrap) then
            setmetatable(Label, BaseAddons)
        else
            TextLabel:GetPropertyChangedSignal("Font"):Connect(function()
                Label:SetText(TextLabel.Text)
            end)
        end

        -- Blank = 
        Groupbox:AddBlank(6)
        Groupbox:Resize()

        table.insert(Groupbox.Elements, Label)
        
        if Data.Idx then
            -- Options[Data.Idx] = Label;
            Labels[Data.Idx] = Label
        else
            table.insert(Labels, Label)
        end

        return Label
    end
    
    function BaseGroupboxFuncs:AddButton(...)
        local Button = typeof(select(1, ...)) == "table" and select(1, ...) or {
            Text = select(1, ...),
            Func = select(2, ...)
        }
        Button.OriginalText = Button.Text
        Button.Func = Button.Func or Button.Callback
        assert(typeof(Button.Func) == "function", "AddButton: `Func` callback is missing.")

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container
        local IsVisible = if typeof(Button.Visible) == "boolean" then Button.Visible else true

        local function CreateBaseButton(Button)
            local Outer = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(1, -4, 0, CONTROL_HEIGHT);
                Visible = IsVisible;
                ZIndex = 5;
            })

            local Inner = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 6;
                Parent = Outer;
            })

            local Label = Library:CreateLabel({
                Size = UDim2.new(1, 0, 1, 0);
                TextSize = 14;
                Text = Button.Text;
                ZIndex = 6;
                Parent = Inner;
                RichText = true;
            })

            Library:Create("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 232, 232))
                });
                Rotation = 90;
                Parent = Inner;
            })

            Library:AddToRegistry(Outer, {
                BorderColor3 = "Black";
            })

            Library:AddToRegistry(Inner, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })

            Library:ApplyBorder(Inner, Outer)

            if Button.Variant == "Primary" then
                Library.RegistryMap[Inner].Properties = { BackgroundColor3 = "AccentColor"; BorderColor3 = "AccentColor"; }
                Inner.BackgroundColor3 = Library.AccentColor
                Inner.BorderColor3 = Library.AccentColor

                Library.RegistryMap[Label].Properties.TextColor3 = "AccentTextColor"
            end

            Library:OnHighlight(Outer, Outer,
                { BorderColor3 = "AccentColor" },
                { BorderColor3 = "Black" },
                function()
                    return not Button.Disabled
                end
            )

            local function Hover(Hovering)
                local Color = Library[Library.RegistryMap[Inner].Properties.BackgroundColor3]
                Library:Tween(Inner, 0.2, { BackgroundColor3 = if Hovering and not Button.Disabled then Library:GetBetterColor(Color, 5) else Color })
            end

            Outer.MouseEnter:Connect(function() Hover(true) end)
            Outer.MouseLeave:Connect(function() Hover(false) end)

            return Outer, Inner, Label
        end

        local function SetButtonColors(Button)
            local TextColor = if Button.Disabled then "DisabledTextColor" elseif Button.Variant == "Primary" then "AccentTextColor" else "FontColor"
            Button.Label.TextColor3 = Library[TextColor]
            Library.RegistryMap[Button.Label].Properties.TextColor3 = TextColor

            if Button.Variant == "Primary" then
                local Fill = if Button.Disabled then "MainColor" else "AccentColor"
                Library.RegistryMap[Button.Inner].Properties.BackgroundColor3 = Fill
                Library.RegistryMap[Button.Inner].Properties.BorderColor3 = if Button.Disabled then "OutlineColor" else Fill
                Button.Inner.BackgroundColor3 = Library[Fill]
                Button.Inner.BorderColor3 = Library[Library.RegistryMap[Button.Inner].Properties.BorderColor3]
            end
        end

        local function InitEvents(Button)
            local function WaitForEvent(event, timeout, validator)
                local bindable = Instance.new("BindableEvent")
                local connection = event:Once(function(...)

                    if typeof(validator) == "function" and validator(...) then
                        bindable:Fire(true)
                    else
                        bindable:Fire(false)
                    end
                end)
                task.delay(timeout, function()
                    connection:disconnect()
                    bindable:Fire(false)
                end)
                return bindable.Event:Wait()
            end

            local function ValidateClick(Input)
                if Library:MouseIsOverOpenedFrame(Input) then
                    return false
                end

                if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    return true
                elseif Input.UserInputType == Enum.UserInputType.Touch then
                    return true
                else
                    return false
                end
            end

            Button.Outer.InputBegan:Connect(function(Input)
                if Button.Disabled then
                    return
                end

                if not ValidateClick(Input) then return end
                if Button.Locked then return end

                if Button.DoubleClick then
                    if Button.Variant ~= "Primary" then
                        Button.Label.TextColor3 = Library.AccentColor
                    end
                    Button.Label.Text = "Are you sure?"
                    Button.Locked = true

                    local clicked = WaitForEvent(Button.Outer.InputBegan, 0.5, ValidateClick)

                    Button:UpdateColors()
                    Button.Label.Text = Button.Text
                    task.defer(rawset, Button, "Locked", false)

                    if clicked then
                        Library:SafeCallback(Button.Func)
                    end

                    return
                end

                Library:SafeCallback(Button.Func)
            end)
        end

        Button.Outer, Button.Inner, Button.Label = CreateBaseButton(Button)
        Button.Outer.Parent = Container

        InitEvents(Button)

        function Button:AddButton(...)
            local SubButton = typeof(select(1, ...)) == "table" and select(1, ...) or {
                Text = select(1, ...),
                Func = select(2, ...)
            }
            SubButton.OriginalText = SubButton.Text
            SubButton.Func = SubButton.Func or SubButton.Callback
            assert(typeof(SubButton.Func) == "function", "AddButton: `Func` callback is missing.")

            self.Outer.Size = UDim2.new(0.5, -5, 0, CONTROL_HEIGHT * DPIScale)

            SubButton.Outer, SubButton.Inner, SubButton.Label = CreateBaseButton(SubButton)

            SubButton.Outer.Position = UDim2.new(1, 6, 0, 0)
            SubButton.Outer.Size = UDim2.fromScale(1, 1)
            SubButton.Outer.Parent = self.Outer

            function SubButton:UpdateColors()
                SetButtonColors(SubButton)
            end

            function SubButton:AddToolTip(tooltip, disabledTooltip)
                if typeof(tooltip) == "string" or typeof(disabledTooltip) == "string" then
                    if SubButton.TooltipTable then
                        SubButton.TooltipTable:Destroy()
                    end
                
                    SubButton.TooltipTable = Library:AddToolTip(tooltip, disabledTooltip, self.Outer)
                    SubButton.TooltipTable.Disabled = SubButton.Disabled
                end

                return SubButton
            end

            function SubButton:SetDisabled(Disabled)
                SubButton.Disabled = Disabled

                if SubButton.TooltipTable then
                    SubButton.TooltipTable.Disabled = Disabled
                end

                SubButton:UpdateColors()
            end

            function SubButton:SetText(Text)
                if typeof(Text) == "string" then
                    SubButton.Text = Text
                    SubButton.Label.Text = SubButton.Text
                end
            end

            if typeof(SubButton.Tooltip) == "string" or typeof(SubButton.DisabledTooltip) == "string" then
                SubButton:AddToolTip(SubButton.Tooltip, SubButton.DisabledTooltip, SubButton.Outer)
                SubButton.TooltipTable.Disabled = SubButton.Disabled
            end

            task.delay(0.1, SubButton.UpdateColors, SubButton)
            InitEvents(SubButton)

            table.insert(Buttons, SubButton)
            return SubButton
        end

        function Button:UpdateColors()
            SetButtonColors(Button)
        end

        function Button:AddToolTip(tooltip, disabledTooltip)
            if typeof(tooltip) == "string" or typeof(disabledTooltip) == "string" then
                if Button.TooltipTable then
                    Button.TooltipTable:Destroy()
                end

                Button.TooltipTable = Library:AddToolTip(tooltip, disabledTooltip, self.Outer)
                Button.TooltipTable.Disabled = Button.Disabled
            end

            return Button
        end

        if typeof(Button.Tooltip) == "string" or typeof(Button.DisabledTooltip) == "string" then
            Button:AddToolTip(Button.Tooltip, Button.DisabledTooltip, Button.Outer)
            Button.TooltipTable.Disabled = Button.Disabled
        end

        function Button:SetVisible(Visibility)
            IsVisible = Visibility

            Button.Outer.Visible = IsVisible
            if Blank then Blank.Visible = IsVisible end

            Groupbox:Resize()
        end

        function Button:SetText(Text)
            if typeof(Text) == "string" then
                Button.Text = Text
                Button.Label.Text = Button.Text
            end
        end

        function Button:SetDisabled(Disabled)
            Button.Disabled = Disabled

            if Button.TooltipTable then
                Button.TooltipTable.Disabled = Disabled
            end

            Button:UpdateColors()
        end

        task.delay(0.1, Button.UpdateColors, Button)
        Blank = Groupbox:AddBlank(8, IsVisible)
        Groupbox:Resize()

        table.insert(Groupbox.Elements, Button)
        table.insert(Buttons, Button)

        return Button
    end

    function BaseGroupboxFuncs:AddInput(Idx, Info)
        assert(Info.Text, string.format("AddInput (IDX: %s): Missing `Text` string.", tostring(Idx)))

        Info.ClearTextOnFocus = if typeof(Info.ClearTextOnFocus) == "boolean" then Info.ClearTextOnFocus else true

        local Textbox = {
            Value = Info.Default or "";
            Numeric = Info.Numeric or false;
            Finished = Info.Finished or false;
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            AllowEmpty = if typeof(Info.AllowEmpty) == "boolean" then Info.AllowEmpty else true;
            EmptyReset = if typeof(Info.EmptyReset) == "string" then Info.EmptyReset else "---";
            Type = "Input";

            Callback = Info.Callback or function(Value) end;
        }

        local Groupbox = self
        local Container = Groupbox.Container
        local Blank

        local InputLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 16);
            TextSize = 14;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
        })

        local LabelBlank = Groupbox:AddBlank(4, Textbox.Visible)

        local TextBoxOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, CONTROL_HEIGHT);
            ZIndex = 5;
            Parent = Container;
        })

        local TextBoxInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = TextBoxOuter;
        })

        Library:AddToRegistry(TextBoxInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:ApplyBorder(TextBoxInner, TextBoxOuter)

        Library:OnHighlight(TextBoxOuter, TextBoxOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" }
        )

        local TooltipTable
        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            TooltipTable = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, TextBoxOuter)
            TooltipTable.Disabled = Textbox.Disabled
        end

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 232, 232))
            });
            Rotation = 90;
            Parent = TextBoxInner;
        })

        local TextBoxContainer = Library:Create("Frame", {
            BackgroundTransparency = 1;
            ClipsDescendants = true;

            Position = UDim2.new(0, 6, 0, 0);
            Size = UDim2.new(1, -12, 1, 0);

            ZIndex = 7;
            Parent = TextBoxInner;
        })

        local Box = Library:Create("TextBox", {
            BackgroundTransparency = 1;

            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.fromScale(5, 1),

            Font = Library.Font;
            PlaceholderColor3 = Library.SubTextColor;
            PlaceholderText = Info.Placeholder or "";

            Text = Info.Default or (if Textbox.AllowEmpty == false then Textbox.EmptyReset else "---");
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;

            TextEditable = not Textbox.Disabled;
            ClearTextOnFocus = not Textbox.Disabled and Info.ClearTextOnFocus;

            ZIndex = 7;
            Parent = TextBoxContainer;
        })

        Library:ApplyTextStroke(Box)

        Library:AddToRegistry(Box, {
            TextColor3 = "FontColor";
        })

        function Textbox:OnChanged(Func)
            Textbox.Changed = Func

            -- if Textbox.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Textbox.Value);
        end

        function Textbox:UpdateColors()
            Box.TextColor3 = Textbox.Disabled and Library.DisabledAccentColor or Library.FontColor

            Library.RegistryMap[Box].Properties.TextColor3 = Textbox.Disabled and "DisabledAccentColor" or "FontColor"
        end

        function Textbox:Display()
            TextBoxOuter.Visible = Textbox.Visible
            InputLabel.Visible = Textbox.Visible
            LabelBlank.Visible = Textbox.Visible
            if Blank then Blank.Visible = Textbox.Visible end

            Groupbox:Resize()
        end

        function Textbox:SetValue(Text)
            if not Textbox.AllowEmpty and Trim(Text) == "" then
                Text = Textbox.EmptyReset
            end

            if Info.MaxLength and #Text > Info.MaxLength then
                Text = Text:sub(1, Info.MaxLength)
            end

            if Textbox.Numeric then
                if #tostring(Text) > 0 and not tonumber(Text) then
                    Text = Textbox.Value
                end
            end

            Textbox.Value = Text
            Box.Text = Text

            if not Textbox.Disabled then
                Library:SafeCallback(Textbox.Callback, Textbox.Value)
                Library:SafeCallback(Textbox.Changed, Textbox.Value)
            end
        end

        function Textbox:SetVisible(Visibility)
            Textbox.Visible = Visibility

            Textbox:Display()
        end

        function Textbox:SetDisabled(Disabled)
            Textbox.Disabled = Disabled

            Box.TextEditable = not Disabled
            Box.ClearTextOnFocus = not Disabled and Info.ClearTextOnFocus

            if TooltipTable then
                TooltipTable.Disabled = Disabled
            end

            Textbox:UpdateColors()
        end

        if Textbox.Finished then
            Box.FocusLost:Connect(function(enter)
                if not enter then return end

                Textbox:SetValue(Box.Text)
                Library:AttemptSave()
            end)
        else
            Box:GetPropertyChangedSignal("Text"):Connect(function()
                Textbox:SetValue(Box.Text)
                Library:AttemptSave()
            end)
        end

        -- https://devforum.roblox.com/t/how-to-make-textboxes-follow-current-cursor-position/1368429/6
        -- thank you nicemike40 :)

        local function Update()
            local PADDING = 2
            local reveal = TextBoxContainer.AbsoluteSize.X

            if not Box:IsFocused() or Box.TextBounds.X <= reveal - 2 * PADDING then
                -- we aren't focused, or we fit so be normal
                Box.Position = UDim2.new(0, PADDING, 0, 0)
            else
                -- we are focused and don't fit, so adjust position
                local cursor = Box.CursorPosition
                if cursor ~= -1 then
                    -- calculate pixel width of text from start to cursor
                    local subtext = string.sub(Box.Text, 1, cursor-1)
                    local width = TextService:GetTextSize(subtext, Box.TextSize, Box.Font, Vector2.new(math.huge, math.huge)).X

                    -- check if we're inside the box with the cursor
                    local currentCursorPos = Box.Position.X.Offset + width

                    -- adjust if necessary
                    if currentCursorPos < PADDING then
                        Box.Position = UDim2.fromOffset(PADDING-width, 0)
                    elseif currentCursorPos > reveal - PADDING - 1 then
                        Box.Position = UDim2.fromOffset(reveal-width-PADDING-1, 0)
                    end
                end
            end
        end

        task.spawn(Update)

        Box:GetPropertyChangedSignal("Text"):Connect(Update)
        Box:GetPropertyChangedSignal("CursorPosition"):Connect(Update)
        Box.FocusLost:Connect(Update)
        Box.Focused:Connect(Update)

        Blank = Groupbox:AddBlank(9, Textbox.Visible)
        task.delay(0.1, Textbox.UpdateColors, Textbox)
        Textbox:Display()
        Groupbox:Resize()

        Textbox.Default = Textbox.Value

        table.insert(Groupbox.Elements, Textbox)
        Options[Idx] = Textbox

        return Textbox
    end

    function BaseGroupboxFuncs:AddToggle(Idx, Info)
        assert(Info.Text, string.format("AddInput (IDX: %s): Missing `Text` string.", tostring(Idx)))

        local Toggle = {
            Value = Info.Default or false;
            Type = "Toggle";
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            Risky = if typeof(Info.Risky) == "boolean" then Info.Risky else false;
            OriginalText = Info.Text; Text = Info.Text;

            Callback = Info.Callback or function(Value) end;
            Addons = {};
        }

        local IsSwitch = (Info.Style or Library.ToggleStyle) ~= "Checkbox"
        local BoxWidth = IsSwitch and 30 or 16

        local Blank
        local Tooltip
        local Groupbox = self
        local Container = Groupbox.Container

        local ToggleContainer = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, -4, 0, 18);
            Visible = Toggle.Visible;
            ZIndex = 5;
            Parent = Container;
        })

        local ToggleOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 0, 0, 1);
            Size = UDim2.new(0, BoxWidth, 0, 16);
            ZIndex = 5;
            Parent = ToggleContainer;
        })

        Library:AddToRegistry(ToggleOuter, {
            BorderColor3 = "Black";
        })

        local ToggleInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = ToggleOuter;
        })

        Library:AddToRegistry(ToggleInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:ApplyBorder(ToggleInner, ToggleOuter, IsSwitch and "Full" or 0.6)

        local Knob = Library:Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5);
            BackgroundColor3 = Library.SubTextColor;
            BorderSizePixel = 0;
            Position = UDim2.fromScale(0.5, 0.5);
            Size = if IsSwitch then UDim2.fromOffset(10, 10) else UDim2.fromOffset(8, 8);
            ZIndex = 7;
            Parent = ToggleInner;
        })
        Library:AddCorner(Knob, IsSwitch and "Full" or 0.3)
        Library:AddToRegistry(Knob, { BackgroundColor3 = "SubTextColor"; })

        local ToggleLabel = Library:CreateLabel({
            Size = UDim2.new(1, -(BoxWidth + 8), 1, 0);
            Position = UDim2.new(0, BoxWidth + 8, 0, 0);
            TextSize = 14;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 6;
            Parent = ToggleContainer;
            RichText = true;
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 6 * DPIScale);
            FillDirection = Enum.FillDirection.Horizontal;
            HorizontalAlignment = Enum.HorizontalAlignment.Right;
            VerticalAlignment = Enum.VerticalAlignment.Center;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ToggleLabel;
        })

        local ToggleRegion = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(0, 170, 1, 0);
            ZIndex = 8;
            Parent = ToggleOuter;
        })

        Library:OnHighlight(ToggleRegion, ToggleOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                if Toggle.Disabled then
                    return false
                end

                for _, Addon in next, Toggle.Addons do
                    if Library:MouseIsOverFrame(Addon.DisplayFrame) then return false end
                end
                return true
            end
        )

        function Toggle:UpdateColors()
            Toggle:Display()
        end

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, ToggleRegion)
            Tooltip.Disabled = Toggle.Disabled
        end

        function Toggle:Display()
            local On, Disabled = Toggle.Value, Toggle.Disabled

            local Fill = if On then (Disabled and "DisabledAccentColor" or "AccentColor") else "MainColor"
            local Border = if Disabled then "DisabledOutlineColor" elseif On then "AccentColor" else "OutlineColor"
            local KnobColor = if On then (Disabled and "MainColor" or "AccentTextColor") else (Disabled and "DisabledAccentColor" or "SubTextColor")
            local TextColor = if Disabled then "DisabledTextColor" elseif Toggle.Risky then "RiskColor" else "FontColor"

            Library.RegistryMap[ToggleInner].Properties.BackgroundColor3 = Fill
            Library.RegistryMap[ToggleInner].Properties.BorderColor3 = Border
            Library.RegistryMap[Knob].Properties.BackgroundColor3 = KnobColor
            Library.RegistryMap[ToggleLabel].Properties.TextColor3 = TextColor

            ToggleInner.BorderColor3 = Library[Border]
            ToggleLabel.TextColor3 = Library[TextColor]

            Library:Tween(ToggleInner, 0.2, { BackgroundColor3 = Library[Fill] })
            if IsSwitch then
                Library:Tween(Knob, 0.2, {
                    BackgroundColor3 = Library[KnobColor];
                    Position = if On then UDim2.new(1, -8 * DPIScale, 0.5, 0) else UDim2.new(0, 8 * DPIScale, 0.5, 0);
                })
            else
                Knob.BackgroundColor3 = Library[KnobColor]
                Knob.Visible = On
            end
        end

        function Toggle:OnChanged(Func)
            Toggle.Changed = Func

            -- if Toggle.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Toggle.Value);
        end

        function Toggle:SetValue(Bool)
            if Toggle.Disabled then
                return
            end

            Bool = (not not Bool)

            Toggle.Value = Bool
            Toggle:Display()

            for _, Addon in next, Toggle.Addons do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon.Toggled = Bool
                    Addon:Update()
                end
            end

            if not Toggle.Disabled then
                Library:SafeCallback(Toggle.Callback, Toggle.Value)
                Library:SafeCallback(Toggle.Changed, Toggle.Value)
            end

            Library:UpdateDependencyBoxes()
            Library:UpdateDependencyGroupboxes()
        end

        function Toggle:SetVisible(Visibility)
            Toggle.Visible = Visibility

            ToggleContainer.Visible = Toggle.Visible
            if Blank then Blank.Visible = Toggle.Visible end

            Groupbox:Resize()
        end

        function Toggle:SetDisabled(Disabled)
            Toggle.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            Toggle:Display()
        end

        function Toggle:SetText(Text)
            if typeof(Text) == "string" then
                Toggle.Text = Text
                ToggleLabel.Text = Toggle.Text
            end
        end

        ToggleRegion.InputBegan:Connect(function(Input)
            if Toggle.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                for _, Addon in next, Toggle.Addons do
                    if Library:MouseIsOverFrame(Addon.DisplayFrame) then return end
                end

                Toggle:SetValue(not Toggle.Value) -- Why was it not like this from the start?
                Library:AttemptSave()
            end
        end)

        Toggle:Display()
        Blank = Groupbox:AddBlank(Info.BlankSize or 8, Toggle.Visible)
        Groupbox:Resize()

        Toggle.TextLabel = ToggleLabel
        Toggle.Container = Container
        -- Everything added to the box this returns shows only while the toggle is on
        function Toggle:AddDependencyBox()
            local Depbox = Groupbox:AddDependencyBox()
            Depbox:SetupDependencies({ { Toggle, true } })
            return Depbox
        end

        setmetatable(Toggle, BaseAddons)

        Toggle.Default = Toggle.Value

        table.insert(Groupbox.Elements, Toggle)
        Toggles[Idx] = Toggle

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Toggle
    end

    function BaseGroupboxFuncs:AddSlider(Idx, Info)
        assert(Info.Default,    string.format("AddSlider (IDX: %s): Missing default value.", tostring(Idx)))
        assert(Info.Text,       string.format("AddSlider (IDX: %s): Missing slider text.", tostring(Idx)))
        assert(Info.Min,        string.format("AddSlider (IDX: %s): Missing minimum value.", tostring(Idx)))
        assert(Info.Max,        string.format("AddSlider (IDX: %s): Missing maximum value.", tostring(Idx)))
        assert(Info.Rounding,   string.format("AddSlider (IDX: %s): Missing rounding value.", tostring(Idx)))

        local Slider = {
            Value = Info.Default;

            Min = Info.Min;
            Max = Info.Max;
            Rounding = Info.Rounding;
            Type = "Slider";
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            OriginalText = Info.Text; Text = Info.Text;

            Prefix = typeof(Info.Prefix) == "string" and Info.Prefix or "";
            Suffix = typeof(Info.Suffix) == "string" and Info.Suffix or "";

            Callback = Info.Callback or function(Value) end;
        }

        local Blanks = {}
        local SliderRow, SliderText, DisplayLabel, SetDisplayText
        local Groupbox = self
        local Container = Groupbox.Container
        local Tooltip

        if not Info.Compact then
            SliderRow, SliderText, DisplayLabel, SetDisplayText = CreateValueRow(Container, Info.Text, Slider.Visible, true)
            DisplayLabel.ClearTextOnFocus = false

            table.insert(Blanks, Groupbox:AddBlank(2, Slider.Visible))
        end

        local SliderOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, Info.Compact and 20 or 14);
            Visible = Slider.Visible;
            ZIndex = 5;
            Parent = Container;
        })

        Library:AddToRegistry(SliderOuter, {
            BorderColor3 = "Black";
        })

        local SliderInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            AnchorPoint = Vector2.new(0, 0.5);
            Position = UDim2.fromScale(0, 0.5);
            Size = if Info.Compact then UDim2.fromScale(1, 1) else UDim2.new(1, 0, 0, 4);
            ZIndex = 6;
            Parent = SliderOuter;
        })

        Library:AddToRegistry(SliderInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:ApplyBorder(SliderInner, SliderOuter, if Info.Compact then 1 else "Full")

        local Fill = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BackgroundTransparency = Info.Compact and 0.65 or 0; -- the text sits on top of a compact slider
            BorderSizePixel = 0;
            Size = UDim2.new(0, 0, 1, 0);
            ZIndex = 7;
            Parent = SliderInner;
        })
        Library:AddCorner(Fill, if Info.Compact then 1 else "Full")

        Library:AddToRegistry(Fill, {
            BackgroundColor3 = "AccentColor";
        })

        local Knob
        if Info.Compact then
            DisplayLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 1, 0);
                TextSize = 14;
                Text = "";
                ZIndex = 9;
                Parent = SliderInner;
                RichText = true;
            })
            SetDisplayText = function(Text)
                DisplayLabel.Text = Text
            end
        else
            Knob = CreateKnob(SliderInner)

            -- The value is a text box, so an exact number can be typed in
            DisplayLabel.Focused:Connect(function()
                DisplayLabel.Text = tostring(Slider.Value)
            end)

            DisplayLabel.FocusLost:Connect(function()
                local Typed = tonumber(DisplayLabel.Text)
                if Typed then
                    Slider:SetValue(RoundTo(Typed, Slider.Rounding))
                end
                Slider:Display()
                Library:AttemptSave()
            end)
        end

        Library:OnHighlight(SliderOuter, SliderOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                return not Slider.Disabled
            end
        )

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, SliderOuter)
            Tooltip.Disabled = Slider.Disabled
        end

        function Slider:UpdateColors()
            local function Set(Inst, Property, ColorIdx)
                Inst[Property] = Library[ColorIdx]
                Library.RegistryMap[Inst].Properties[Property] = ColorIdx
            end

            Set(DisplayLabel, "TextColor3", if Slider.Disabled then "DisabledTextColor" elseif Info.Compact then "FontColor" else "SubTextColor")
            Set(Fill, "BackgroundColor3", if Slider.Disabled then "DisabledAccentColor" else "AccentColor")

            if SliderText then
                Set(SliderText, "TextColor3", if Slider.Disabled then "DisabledTextColor" else "FontColor")
                Set(Knob, "BackgroundColor3", if Slider.Disabled then "DisabledAccentColor" else "FontColor")
                DisplayLabel.TextEditable = not Slider.Disabled
            end
        end

        function Slider:Display()
            local CustomDisplayText = nil
            if Info.FormatDisplayValue then
                CustomDisplayText = Info.FormatDisplayValue(Slider, Slider.Value)
            end

            if CustomDisplayText then
                SetDisplayText(tostring(CustomDisplayText))
            else
                local FormattedValue = (Slider.Value == 0 or Slider.Value == -0) and "0" or tostring(Slider.Value)
                if Info.Compact then
                    SetDisplayText(string.format("%s: %s%s%s", Slider.Text, Slider.Prefix, FormattedValue, Slider.Suffix))

                elseif Info.HideMax then
                    SetDisplayText(string.format("%s%s%s", Slider.Prefix, FormattedValue, Slider.Suffix))

                else
                    SetDisplayText(string.format("%s%s%s/%s%s%s",
                        Slider.Prefix, FormattedValue, Slider.Suffix,
                        Slider.Prefix, tostring(Slider.Max), Slider.Suffix))
                end
            end

            local X = Library:MapValue(Slider.Value, Slider.Min, Slider.Max, 0, 1)
            Library:Tween(Fill, 0.12, { Size = UDim2.fromScale(X, 1) })
            if Knob then
                Library:Tween(Knob, 0.12, { Position = UDim2.fromScale(X, 0.5) })
            end
        end

        function Slider:OnChanged(Func)
            Slider.Changed = Func

            -- if Slider.Disabled then
            --     return;
            -- end;
            
            -- Library:SafeCallback(Func, Slider.Value);
        end

        function Slider:GetValueFromXScale(X)
            return RoundTo(Library:MapValue(X, 0, 1, Slider.Min, Slider.Max), Slider.Rounding)
        end
        
        function Slider:SetMax(Value)
            assert(Value > Slider.Min, "Max value cannot be less than the current min value.")
            
            Slider.Value = math.clamp(Slider.Value, Slider.Min, Value)
            Slider.Max = Value
            Slider:Display()
        end
        
        function Slider:SetMin(Value)
            assert(Value < Slider.Max, "Min value cannot be greater than the current max value.")

            Slider.Value = math.clamp(Slider.Value, Value, Slider.Max)
            Slider.Min = Value
            Slider:Display()
        end

        function Slider:SetValue(Str)
            if Slider.Disabled then
                return
            end

            local Num = tonumber(Str)

            if (not Num) then
                return
            end

            Num = math.clamp(Num, Slider.Min, Slider.Max)

            Slider.Value = Num
            Slider:Display()

            if not Slider.Disabled then
                Library:SafeCallback(Slider.Callback, Slider.Value)
                Library:SafeCallback(Slider.Changed, Slider.Value)
            end
        end

        function Slider:SetVisible(Visibility)
            Slider.Visible = Visibility

            if SliderRow then SliderRow.Visible = Slider.Visible end
            SliderOuter.Visible = Slider.Visible

            for _, Blank in pairs(Blanks) do
                Blank.Visible = Slider.Visible
            end

            Groupbox:Resize()
        end

        function Slider:SetDisabled(Disabled)
            Slider.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            Slider:UpdateColors()
        end

        function Slider:SetText(Text)
            if typeof(Text) == "string" then
                Slider.Text = Text

                if SliderText then SliderText.Text = Slider.Text end
                Slider:Display()
            end
        end

        function Slider:SetPrefix(Prefix)
            if typeof(Prefix) == "string" then
                Slider.Prefix = Prefix
                Slider:Display()
            end
        end

        function Slider:SetSuffix(Suffix)
            if typeof(Suffix) == "string" then
                Slider.Suffix = Suffix
                Slider:Display()
            end
        end

        SliderOuter.InputBegan:Connect(function(Input)
            if Slider.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                Library:TrackDrag(function()
                    local X = math.clamp((Mouse.X - SliderOuter.AbsolutePosition.X) / SliderOuter.AbsoluteSize.X, 0, 1)
                    local OldValue = Slider.Value

                    Slider.Value = Slider:GetValueFromXScale(X)
                    if Slider.Value ~= OldValue then
                        Slider:Display()
                        Library:SafeCallback(Slider.Callback, Slider.Value)
                        Library:SafeCallback(Slider.Changed, Slider.Value)
                    end
                end)
            end
        end)

        task.delay(0.1, Slider.UpdateColors, Slider)
        Slider:Display()
        table.insert(Blanks, Groupbox:AddBlank(Info.BlankSize or 8, Slider.Visible))
        Groupbox:Resize()

        Slider.Default = Slider.Value

        table.insert(Groupbox.Elements, Slider)
        Options[Idx] = Slider

        return Slider
    end

    -- Two handles, for picking a range. Value is { Min = number, Max = number }.
    function BaseGroupboxFuncs:AddRangeSlider(Idx, Info)
        for _, Key in next, { "Text", "Min", "Max" } do
            assert(Info[Key], string.format("AddRangeSlider (IDX: %s): Missing `%s`.", tostring(Idx), Key))
        end

        local Default = Info.Default or {}

        local Range = {
            Min = Info.Min;
            Max = Info.Max;
            Rounding = Info.Rounding or 0;
            Value = { Min = Default.Min or Default[1] or Info.Min; Max = Default.Max or Default[2] or Info.Max; };

            Prefix = Info.Prefix or "";
            Suffix = Info.Suffix or "";
            Text = Info.Text;
            Type = "RangeSlider";
            Visible = Info.Visible ~= false;
            Disabled = Info.Disabled == true;
            Callback = Info.Callback or function(Value) end;
        }

        local Groupbox = self
        local Container = Groupbox.Container

        local Row, Title, ValueLabel, SetValueText = CreateValueRow(Container, Info.Text, Range.Visible)
        local RowBlank = Groupbox:AddBlank(2, Range.Visible)
        local Outer, Track, Fill = CreateTrack(Container, Range.Visible, 4)
        local MinKnob, MaxKnob = CreateKnob(Track), CreateKnob(Track)

        Library:OnHighlight(Outer, Outer,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                return not Range.Disabled
            end
        )

        if Info.Tooltip or Info.DisabledTooltip then
            Range.TooltipTable = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, Outer)
            Range.TooltipTable.Disabled = Range.Disabled
        end

        function Range:Display()
            local From = Library:MapValue(Range.Value.Min, Range.Min, Range.Max, 0, 1)
            local To = Library:MapValue(Range.Value.Max, Range.Min, Range.Max, 0, 1)

            SetValueText(string.format("%s%s%s - %s%s%s",
                Range.Prefix, tostring(Range.Value.Min), Range.Suffix,
                Range.Prefix, tostring(Range.Value.Max), Range.Suffix))

            Library:Tween(MinKnob, 0.12, { Position = UDim2.fromScale(From, 0.5) })
            Library:Tween(MaxKnob, 0.12, { Position = UDim2.fromScale(To, 0.5) })
            Library:Tween(Fill, 0.12, { Position = UDim2.fromScale(From, 0); Size = UDim2.fromScale(To - From, 1); })
        end

        function Range:UpdateColors()
            local function Set(Inst, Property, ColorIdx)
                Inst[Property] = Library[ColorIdx]
                Library.RegistryMap[Inst].Properties[Property] = ColorIdx
            end

            local Disabled = Range.Disabled
            Set(Title, "TextColor3", Disabled and "DisabledTextColor" or "FontColor")
            Set(ValueLabel, "TextColor3", Disabled and "DisabledTextColor" or "SubTextColor")
            Set(Fill, "BackgroundColor3", Disabled and "DisabledAccentColor" or "AccentColor")
            Set(MinKnob, "BackgroundColor3", Disabled and "DisabledAccentColor" or "FontColor")
            Set(MaxKnob, "BackgroundColor3", Disabled and "DisabledAccentColor" or "FontColor")
        end

        function Range:OnChanged(Func)
            Range.Changed = Func
        end

        -- Accepts { Min = , Max = } or { min, max }
        function Range:SetValue(Value)
            if Range.Disabled or typeof(Value) ~= "table" then
                return
            end

            local From, To = tonumber(Value.Min or Value[1]), tonumber(Value.Max or Value[2])
            if not (From and To) then
                return
            end

            From = math.clamp(From, Range.Min, Range.Max)
            To = math.clamp(To, Range.Min, Range.Max)
            From, To = math.min(From, To), math.max(From, To)

            if From == Range.Value.Min and To == Range.Value.Max then
                return
            end

            Range.Value = { Min = From; Max = To; }
            Range:Display()
            Library:SafeCallback(Range.Callback, Range.Value)
            Library:SafeCallback(Range.Changed, Range.Value)
        end

        function Range:SetDisabled(Disabled)
            Range.Disabled = Disabled

            if Range.TooltipTable then
                Range.TooltipTable.Disabled = Disabled
            end

            Range:UpdateColors()
        end

        function Range:SetText(Text)
            Range.Text = Text
            Title.Text = Text
        end

        Outer.InputBegan:Connect(function(Input)
            if Range.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                local function GetMouseValue()
                    local X = math.clamp((Mouse.X - Outer.AbsolutePosition.X) / Outer.AbsoluteSize.X, 0, 1)
                    return RoundTo(Library:MapValue(X, 0, 1, Range.Min, Range.Max), Range.Rounding)
                end

                -- Drag the closest handle. When both sit on the same spot, take the one that can move there.
                local Start = GetMouseValue()
                local ToMin, ToMax = math.abs(Start - Range.Value.Min), math.abs(Start - Range.Value.Max)
                local DraggingMin = if ToMin == ToMax then Start < Range.Value.Min or Range.Value.Min == Range.Max else ToMin < ToMax

                Library:TrackDrag(function()
                    local Value = GetMouseValue()
                    if DraggingMin then
                        Range:SetValue({ math.min(Value, Range.Value.Max), Range.Value.Max })
                    else
                        Range:SetValue({ Range.Value.Min, math.max(Value, Range.Value.Min) })
                    end
                end)
            end
        end)

        AddSetVisible(Range, Groupbox, { Row, RowBlank, Outer, Groupbox:AddBlank(Info.BlankSize or 8, Range.Visible) })

        Range:UpdateColors()
        Range:Display()
        Groupbox:Resize()

        Range.Default = Range.Value

        table.insert(Groupbox.Elements, Range)
        Options[Idx] = Range

        return Range
    end

    -- A few choices side by side, for when a dropdown is one click too many
    function BaseGroupboxFuncs:AddSegmented(Idx, Info)
        assert(typeof(Info.Values) == "table" and #Info.Values > 0, string.format("AddSegmented (IDX: %s): Missing `Values`.", tostring(Idx)))

        local Segmented = {
            Values = Info.Values;
            Value = if typeof(Info.Default) == "number" then Info.Values[Info.Default] else Info.Default or Info.Values[1];
            Text = Info.Text;
            Type = "Segmented";
            Visible = Info.Visible ~= false;
            Disabled = Info.Disabled == true;
            Callback = Info.Callback or function(Value) end;
        }

        local Groupbox = self
        local Container = Groupbox.Container
        local Frames = {}
        local Labels = {}
        local Title

        if Info.Text then
            Title = Library:CreateLabel({
                Size = UDim2.new(1, -4, 0, 16);
                TextSize = 14;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                Visible = Segmented.Visible;
                ZIndex = 5;
                Parent = Container;
                RichText = true;
            })

            table.insert(Frames, Title)
            table.insert(Frames, Groupbox:AddBlank(4, Segmented.Visible))
        end

        local Outer = Library:Create("Frame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Size = UDim2.new(1, -4, 0, CONTROL_HEIGHT);
            Visible = Segmented.Visible;
            ZIndex = 5;
            Parent = Container;
        })
        table.insert(Frames, Outer)

        local Inner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            Size = UDim2.fromScale(1, 1);
            ZIndex = 6;
            Parent = Outer;
        })
        Library:AddToRegistry(Inner, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
        Library:ApplyBorder(Inner)

        local Width = 1 / #Segmented.Values
        local Pill = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 2, 0, 2);
            Size = UDim2.new(Width, -4, 1, -4);
            ZIndex = 7;
            Parent = Inner;
        })
        Library:AddToRegistry(Pill, { BackgroundColor3 = "AccentColor"; })
        Library:AddCorner(Pill, 0.75)

        if Info.Tooltip or Info.DisabledTooltip then
            Segmented.TooltipTable = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, Outer)
            Segmented.TooltipTable.Disabled = Segmented.Disabled
        end

        function Segmented:Display()
            local PillColor = Segmented.Disabled and "DisabledAccentColor" or "AccentColor"
            Library.RegistryMap[Pill].Properties.BackgroundColor3 = PillColor
            Pill.BackgroundColor3 = Library[PillColor]

            for Index, Label in next, Labels do
                local Selected = Segmented.Values[Index] == Segmented.Value
                local TextColor = if Selected then "AccentTextColor" elseif Segmented.Disabled then "DisabledTextColor" else "SubTextColor"

                Library.RegistryMap[Label].Properties.TextColor3 = TextColor
                Library:Tween(Label, 0.2, { TextColor3 = Library[TextColor] })

                if Selected then
                    Library:Tween(Pill, 0.25, { Position = UDim2.new(Width * (Index - 1), 2 * DPIScale, 0, 2 * DPIScale) })
                end
            end

            if Title then
                local TextColor = Segmented.Disabled and "DisabledTextColor" or "FontColor"
                Library.RegistryMap[Title].Properties.TextColor3 = TextColor
                Title.TextColor3 = Library[TextColor]
            end
        end

        function Segmented:OnChanged(Func)
            Segmented.Changed = Func
        end

        function Segmented:SetValue(Value)
            if Segmented.Disabled or Value == Segmented.Value or not table.find(Segmented.Values, Value) then
                return
            end

            Segmented.Value = Value
            Segmented:Display()
            Library:SafeCallback(Segmented.Callback, Value)
            Library:SafeCallback(Segmented.Changed, Value)
            Library:UpdateDependencyBoxes()
            Library:UpdateDependencyGroupboxes()
        end

        function Segmented:SetDisabled(Disabled)
            Segmented.Disabled = Disabled

            if Segmented.TooltipTable then
                Segmented.TooltipTable.Disabled = Disabled
            end

            Segmented:Display()
        end

        function Segmented:SetText(Text)
            if Title then
                Segmented.Text = Text
                Title.Text = Text
            end
        end

        for Index, Value in next, Segmented.Values do
            local Label = Library:CreateLabel({
                Position = UDim2.fromScale(Width * (Index - 1), 0);
                Size = UDim2.fromScale(Width, 1);
                TextSize = 13;
                Text = tostring(Value);
                TextTruncate = Enum.TextTruncate.AtEnd;
                ZIndex = 8;
                Parent = Inner;
            })
            Labels[Index] = Label

            Label.InputBegan:Connect(function(Input)
                if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                    Segmented:SetValue(Value)
                    Library:AttemptSave()
                end
            end)
        end

        table.insert(Frames, Groupbox:AddBlank(Info.BlankSize or 9, Segmented.Visible))
        AddSetVisible(Segmented, Groupbox, Frames)

        Segmented:Display()
        Groupbox:Resize()

        Segmented.Default = Segmented.Value

        table.insert(Groupbox.Elements, Segmented)
        Options[Idx] = Segmented

        return Segmented
    end

    -- Display only, configs do not save it
    function BaseGroupboxFuncs:AddProgressBar(Idx, Info)
        assert(Info.Text, string.format("AddProgressBar (IDX: %s): Missing `Text`.", tostring(Idx)))

        local Progress = {
            Value = Info.Default or 0;
            Max = Info.Max or 100;
            Suffix = Info.Suffix; -- without one, the bar shows a percentage
            Text = Info.Text;
            Type = "ProgressBar";
            Visible = Info.Visible ~= false;
        }

        local Groupbox = self
        local Container = Groupbox.Container

        local Row, Title, _, SetValueText = CreateValueRow(Container, Info.Text, Progress.Visible)
        local RowBlank = Groupbox:AddBlank(1, Progress.Visible)
        local Outer, _, Fill = CreateTrack(Container, Progress.Visible, 6)

        function Progress:Display()
            local X = math.clamp(Progress.Value / Progress.Max, 0, 1)

            SetValueText(if Progress.Suffix
                then string.format("%s/%s%s", tostring(Progress.Value), tostring(Progress.Max), Progress.Suffix)
                else string.format("%d%%", math.floor(X * 100 + 0.5)))
            Library:Tween(Fill, 0.35, { Size = UDim2.fromScale(X, 1) })
        end

        function Progress:SetValue(Value)
            Progress.Value = math.clamp(Value, 0, Progress.Max)
            Progress:Display()
        end

        function Progress:SetMax(Max)
            assert(Max > 0, "Max must be greater than 0.")

            Progress.Max = Max
            Progress:SetValue(Progress.Value)
        end

        function Progress:SetText(Text)
            Progress.Text = Text
            Title.Text = Text
        end

        AddSetVisible(Progress, Groupbox, { Row, RowBlank, Outer, Groupbox:AddBlank(Info.BlankSize or 7, Progress.Visible) })

        Progress:Display()
        Groupbox:Resize()

        table.insert(Groupbox.Elements, Progress)
        Options[Idx] = Progress

        return Progress
    end

    -- A boxed note: optional icon and title, wrapped text
    function BaseGroupboxFuncs:AddParagraph(Info)
        assert(Info.Text, "AddParagraph: Missing `Text`.")

        local Paragraph = {
            Title = Info.Title;
            Text = Info.Text;
            Type = "Paragraph";
            Visible = Info.Visible ~= false;
        }

        local Groupbox = self
        local Icon = Info.Icon and Library:GetCustomIcon(Info.Icon)
        local TextX = Icon and 34 or 10

        local Outer = Library:Create("Frame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Size = UDim2.new(1, -4, 0, 0);
            Visible = Paragraph.Visible;
            ZIndex = 5;
            Parent = Groupbox.Container;
        })

        local Inner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            Size = UDim2.fromScale(1, 1);
            ZIndex = 6;
            Parent = Outer;
        })
        Library:AddToRegistry(Inner, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
        Library:ApplyBorder(Inner)

        if Icon then
            local IconLabel = Library:Create("ImageLabel", {
                BackgroundTransparency = 1;
                Position = UDim2.fromOffset(10, 10);
                Size = UDim2.fromOffset(16, 16);
                Image = Icon.Url;
                ImageColor3 = Library.AccentColor;
                ImageRectOffset = Icon.ImageRectOffset;
                ImageRectSize = Icon.ImageRectSize;
                ZIndex = 7;
                Parent = Inner;
            })
            Library:AddToRegistry(IconLabel, { ImageColor3 = "AccentColor"; })
        end

        local TitleLabel = Library:CreateLabel({
            Font = Library.FontBold;
            Position = UDim2.fromOffset(TextX, 9);
            Size = UDim2.new(1, -(TextX + 10), 0, 18);
            TextSize = 14;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextTruncate = Enum.TextTruncate.AtEnd;
            RichText = true;
            ZIndex = 7;
            Parent = Inner;
        })

        local TextLabel = Library:CreateLabel({
            Size = UDim2.new(1, -(TextX + 10), 0, 0);
            TextColor3 = Library.SubTextColor;
            TextSize = 14;
            TextWrapped = true;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextYAlignment = Enum.TextYAlignment.Top;
            RichText = true;
            ZIndex = 7;
            Parent = Inner;
        })
        Library.RegistryMap[TextLabel].Properties.TextColor3 = "SubTextColor"

        function Paragraph:Display()
            local Top = (if Paragraph.Title then 29 else 9) * DPIScale
            local Width = Outer.AbsoluteSize.X - (TextX + 10) * DPIScale
            local Y = select(2, Library:GetTextBounds(Paragraph.Text, Library.Font, 14 * DPIScale, math.max(Width, 1)))

            TitleLabel.Text = Paragraph.Title or ""
            TextLabel.Text = Paragraph.Text
            TextLabel.Position = UDim2.fromOffset(TextX * DPIScale, Top)
            TextLabel.Size = UDim2.new(1, -(TextX + 10) * DPIScale, 0, Y)

            local Height = Top + Y + 10 * DPIScale
            if Outer.Size.Y.Offset ~= Height then
                Outer.Size = UDim2.new(1, -4 * DPIScale, 0, Height)
                Groupbox:Resize()
            end
        end

        TextLabel:GetPropertyChangedSignal("Font"):Connect(function()
            Paragraph:Display()
        end)

        function Paragraph:SetTitle(Title)
            Paragraph.Title = Title
            Paragraph:Display()
        end

        function Paragraph:SetText(Text)
            Paragraph.Text = Text
            Paragraph:Display()
        end

        AddSetVisible(Paragraph, Groupbox, { Outer, Groupbox:AddBlank(Info.BlankSize or 9, Paragraph.Visible) })

        -- The text wraps differently once the window is resized
        local LastWidth
        Outer:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            if Outer.AbsoluteSize.X ~= LastWidth then
                LastWidth = Outer.AbsoluteSize.X
                Paragraph:Display()
            end
        end)

        Paragraph:Display()
        Groupbox:Resize()

        table.insert(Groupbox.Elements, Paragraph)

        return Paragraph
    end

    function BaseGroupboxFuncs:AddDropdown(Idx, Info)
        Info.ReturnInstanceInstead = if typeof(Info.ReturnInstanceInstead) == "boolean" then Info.ReturnInstanceInstead else false

        if Info.SpecialType == "Player" then
            Info.ExcludeLocalPlayer = if typeof(Info.ExcludeLocalPlayer) == "boolean" then Info.ExcludeLocalPlayer else false

            Info.Values = GetPlayers(Info.ExcludeLocalPlayer, Info.ReturnInstanceInstead)
            Info.AllowNull = true
        elseif Info.SpecialType == "Team" then
            Info.Values = GetTeams(Info.ReturnInstanceInstead)
            Info.AllowNull = true
        end

        assert(Info.Values, string.format("AddDropdown (IDX: %s): Missing dropdown value list.", tostring(Idx)))
        if not (Info.AllowNull or Info.Default) then
            Info.Default = 1
            warn(string.format("AddDropdown (IDX: %s): Missing default value, selected the first index instead. Pass `AllowNull` as true if this was intentional.", tostring(Idx)))
        end
        
        Info.Searchable = if typeof(Info.Searchable) == "boolean" then Info.Searchable else false
        Info.FormatDisplayValue = if typeof(Info.FormatDisplayValue) == "function" then Info.FormatDisplayValue else nil
        Info.FormatListValue = if typeof(Info.FormatListValue) == "function" then Info.FormatListValue else nil

        if (not Info.Text) then
            Info.Compact = true
        end

        local Dropdown = {
            Values = Info.Values;
            Value = Info.Multi and {};
            DisabledValues = Info.DisabledValues or {};

            Multi = Info.Multi;
            Type = "Dropdown";
            SpecialType = Info.SpecialType; -- can be either "Player" or "Team"
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            Callback = Info.Callback or function(Value) end;
            Changed = Info.Changed or function(Value) end;

            OriginalText = Info.Text; Text = Info.Text;
            ExcludeLocalPlayer = Info.ExcludeLocalPlayer;
            ReturnInstanceInstead = Info.ReturnInstanceInstead;
        }

        local DropdownLabel
        local Blank
        local CompactBlank
        local Tooltip
        local Groupbox = self
        local Container = Groupbox.Container

        local RelativeOffset = 0

        if not Info.Compact then
            DropdownLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 16);
                TextSize = 14;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                                Visible = Dropdown.Visible;
                ZIndex = 5;
                Parent = Container;
                RichText = true;
            })

            CompactBlank = Groupbox:AddBlank(4, Dropdown.Visible)
        end

        for _, Element in next, Container:GetChildren() do
            if not Element:IsA("UIListLayout") then
                RelativeOffset = RelativeOffset + Element.Size.Y.Offset
            end
        end

        local DropdownOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, CONTROL_HEIGHT);
            Visible = Dropdown.Visible;
            ZIndex = 5;
            Parent = Container;
        })

        Library:AddToRegistry(DropdownOuter, {
            BorderColor3 = "Black";
        })

        local DropdownInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DropdownOuter;
        })

        Library:AddToRegistry(DropdownInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 232, 232))
            });
            Rotation = 90;
            Parent = DropdownInner;
        })

        Library:ApplyBorder(DropdownInner, DropdownOuter)

        local DropdownInnerSearch
        if Info.Searchable then
            DropdownInnerSearch = Library:Create("TextBox", {
                BackgroundTransparency = 1;
                Visible = false;

                Position = UDim2.new(0, 8, 0, 0);
                Size = UDim2.new(1, -28, 1, 0);

                Font = Library.Font;
                PlaceholderColor3 = Library.SubTextColor;
                PlaceholderText = "Search...";

                Text = "";
                TextColor3 = Library.FontColor;
                TextSize = 14;
                TextStrokeTransparency = 0;
                TextXAlignment = Enum.TextXAlignment.Left;

                ClearTextOnFocus = false;

                ZIndex = 7;
                Parent = DropdownOuter;
            })

            Library:ApplyTextStroke(DropdownInnerSearch)

            Library:AddToRegistry(DropdownInnerSearch, {
                TextColor3 = "FontColor";
            })
        end

        local DropdownArrow = Library:Create("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5);
            BackgroundTransparency = 1;
            Position = UDim2.new(1, -18, 0.5, 0);
            Size = UDim2.new(0, 10, 0, 10);
            Image = CustomImageManager.GetAsset("DropdownArrow");
            ZIndex = 8;
            Parent = DropdownInner;
        })
        Library:AddToRegistry(DropdownArrow, { ImageColor3 = "FontColor"; })

        local ItemList = Library:CreateLabel({
            Position = UDim2.new(0, 8, 0, 0);
            Size = UDim2.new(1, -28, 1, 0);
            TextSize = 14;
            Text = "--";
            TextXAlignment = Enum.TextXAlignment.Left;
            TextWrapped = false;
            TextTruncate = Enum.TextTruncate.AtEnd;
            RichText = true;
            ZIndex = 7;
            Parent = DropdownInner;
        })

        Library:OnHighlight(DropdownOuter, DropdownOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                return not Dropdown.Disabled
            end
        )

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, DropdownOuter)
            Tooltip.Disabled = Dropdown.Disabled
        end

        local MAX_DROPDOWN_ITEMS = if typeof(Info.MaxVisibleDropdownItems) == "number" then math.clamp(Info.MaxVisibleDropdownItems, 4, 16) else 8

        local ListOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            ZIndex = 20;
            Visible = false;
            Parent = ScreenGui;
        })

        local function RecalculateListPosition()
            ListOuter.Position = UDim2.fromOffset(DropdownOuter.AbsolutePosition.X, DropdownOuter.AbsolutePosition.Y + DropdownOuter.Size.Y.Offset + 5)
        end

        local function RecalculateListSize(YSize)
            local Y = YSize or math.clamp(GetTableSize(Dropdown.Values) * (ITEM_HEIGHT * DPIScale), 0, MAX_DROPDOWN_ITEMS * (ITEM_HEIGHT * DPIScale)) + 6
            OpenList(ListOuter, UDim2.fromOffset(DropdownOuter.AbsoluteSize.X, Y))
        end

        RecalculateListPosition()
        RecalculateListSize()

        DropdownOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(RecalculateListPosition)

        local ListInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListOuter;
        })

        Library:AddToRegistry(ListInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:ApplyBorder(ListInner, ListOuter)

        local Scrolling = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            CanvasSize = UDim2.new(0, 0, 0, 0);
            Position = UDim2.new(0, 0, 0, 3);
            Size = UDim2.new(1, 0, 1, -6);
            ZIndex = 21;
            Parent = ListInner;

            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",

            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Library.AccentColor,
        })

        Library:AddToRegistry(Scrolling, {
            ScrollBarImageColor3 = "AccentColor"
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 0);
            FillDirection = Enum.FillDirection.Vertical;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Scrolling;
        })

        function Dropdown:UpdateColors()
            local TextColor = Dropdown.Disabled and "DisabledTextColor" or "FontColor"

            ItemList.TextColor3 = Library[TextColor]
            Library.RegistryMap[ItemList].Properties.TextColor3 = TextColor

            DropdownArrow.ImageColor3 = Library[TextColor]
            Library.RegistryMap[DropdownArrow].Properties.ImageColor3 = TextColor

            if DropdownLabel then
                DropdownLabel.TextColor3 = Library[TextColor]
                Library.RegistryMap[DropdownLabel].Properties.TextColor3 = TextColor
            end
        end

        function Dropdown:Display()
            local Values = Dropdown.Values
            local Str = ""

            if Info.Multi then
                for Idx, Value in next, Values do
                    if Dropdown.Value[Value] then
                        Str = Str .. tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(Value) or Value) .. ", "
                    end
                end

                Str = Str:sub(1, #Str - 2)
                ItemList.Text = (Str == "" and "--" or Str)
            else
                if not Dropdown.Value then
                    ItemList.Text = "--"
                    return
                end

                ItemList.Text = tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(Dropdown.Value) or Dropdown.Value)
            end
        end

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local T = {}

                for Value, Bool in next, Dropdown.Value do
                    table.insert(T, Value)
                end

                return T
            else
                return Dropdown.Value and 1 or 0
            end
        end

        function Dropdown:BuildDropdownList()
            local Values = Dropdown.Values
            local DisabledValues = Dropdown.DisabledValues
            local Buttons = {}

            for _, Element in next, Scrolling:GetChildren() do
                if not Element:IsA("UIListLayout") then
                    Element:Destroy()
                end
            end

            local Count = 0
            for Idx, Value in next, Values do
                local StringValue = tostring(Info.FormatListValue and Info.FormatListValue(Value) or Value)
                if Info.Searchable and not string.find(string.lower(StringValue), string.lower(DropdownInnerSearch.Text), 1, true) then
                    continue
                end

                local IsDisabled = table.find(DisabledValues, StringValue)
                local Table = {}

                Count = Count + 1

                local Button = Library:Create("TextButton", {
                    AutoButtonColor = false,
                    BackgroundColor3 = Library.MainColor;
                    BorderSizePixel = 0;
                    Size = UDim2.new(1, -8, 0, ITEM_HEIGHT);
                    Text = "";
                    ZIndex = 23;
                    Parent = Scrolling;
                })

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = "MainColor";
                })
                Library:AddCorner(Button, 0.7)

                local ButtonLabel = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, -6, 1, 0);
                    Position = UDim2.new(0, 6, 0, 0);
                    TextSize = 14;
                    Text = Info.FormatDisplayValue and tostring(Info.FormatDisplayValue(StringValue)) or StringValue;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    RichText = true;
                    ZIndex = 25;
                    Parent = Button;
                })

                Library:OnHighlight(Button, Button,
                    { BackgroundColor3 = "OutlineColor" },
                    { BackgroundColor3 = "MainColor" },
                    function()
                        return not IsDisabled
                    end
                )

                local Selected

                if Info.Multi then
                    Selected = Dropdown.Value[Value]
                else
                    Selected = Dropdown.Value == Value
                end

                function Table:UpdateButton()
                    if Info.Multi then
                        Selected = Dropdown.Value[Value]
                    else
                        Selected = Dropdown.Value == Value
                    end

                    ButtonLabel.TextColor3 = Selected and Library.AccentColor or (IsDisabled and Library.DisabledAccentColor or Library.FontColor)
                    Library.RegistryMap[ButtonLabel].Properties.TextColor3 = Selected and "AccentColor" or (IsDisabled and "DisabledAccentColor" or "FontColor")
                end

                if not IsDisabled then
                    Button.MouseButton1Click:Connect(function(Input)
                        local Try = not Selected

                        if Dropdown:GetActiveValues() == 1 and (not Try) and (not Info.AllowNull) then
                        else
                            if Info.Multi then
                                Selected = Try

                                if Selected then
                                    Dropdown.Value[Value] = true
                                else
                                    Dropdown.Value[Value] = nil
                                end
                            else
                                Selected = Try

                                if Selected then
                                    Dropdown.Value = Value
                                else
                                    Dropdown.Value = nil
                                end

                                for _, OtherButton in next, Buttons do
                                    OtherButton:UpdateButton()
                                end
                            end

                            Table:UpdateButton()
                            Dropdown:Display()
                            
                            Library:UpdateDependencyBoxes()
                            Library:UpdateDependencyGroupboxes()
                            Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                            Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

                            Library:AttemptSave()
                        end
                    end)
                end

                Table:UpdateButton()
                Dropdown:Display()

                Buttons[Button] = Table
            end

            Scrolling.CanvasSize = UDim2.fromOffset(0, (Count * (ITEM_HEIGHT * DPIScale)))

            -- Workaround for silly roblox bug - not sure why it happens but sometimes the dropdown list will be empty
            -- ... and for some reason refreshing the Visible property fixes the issue??????? thanks roblox!
            Scrolling.Visible = false
            Scrolling.Visible = true

            local Y = math.clamp(Count * (ITEM_HEIGHT * DPIScale), 0, MAX_DROPDOWN_ITEMS * (ITEM_HEIGHT * DPIScale)) + 6
            RecalculateListSize(Y)
        end

        function Dropdown:SetValues(NewValues)
            if NewValues then
                Dropdown.Values = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddValues(NewValues)
            if typeof(NewValues) == "table" then
                for _, val in pairs(NewValues) do
                    table.insert(Dropdown.Values, val)
                end
            elseif typeof(NewValues) == "string" then
                table.insert(Dropdown.Values, NewValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetDisabledValues(NewValues)
            if NewValues then
                Dropdown.DisabledValues = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddDisabledValues(DisabledValues)
            if typeof(DisabledValues) == "table" then
                for _, val in pairs(DisabledValues) do
                    table.insert(Dropdown.DisabledValues, val)
                end
            elseif typeof(DisabledValues) == "string" then
                table.insert(Dropdown.DisabledValues, DisabledValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetVisible(Visibility)
            Dropdown.Visible = Visibility

            DropdownOuter.Visible = Dropdown.Visible
            if DropdownLabel then DropdownLabel.Visible = Dropdown.Visible end

            if Blank then Blank.Visible = Dropdown.Visible end
            if CompactBlank then CompactBlank.Visible = Dropdown.Visible end

            if not Dropdown.Visible then Dropdown:CloseDropdown() end

            Groupbox:Resize()
        end

        function Dropdown:SetDisabled(Disabled)
            Dropdown.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            if Disabled then
                Dropdown:CloseDropdown()
            end

            Dropdown:Display()
            Dropdown:UpdateColors()
        end

        function Dropdown:OpenDropdown()
            if Dropdown.Disabled then
                return
            end

            if Library.IsMobile then
                Library.CanDrag = false
            end

            if Info.Searchable then
                ItemList.Visible = false
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = true
            end

            Library.OpenedFrames[ListOuter] = true
            Library:Tween(DropdownArrow, 0.25, { Rotation = 180 })

            RecalculateListSize()
        end

        function Dropdown:CloseDropdown()
            if Library.IsMobile then            
                Library.CanDrag = true
            end

            if Info.Searchable then
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = false
                ItemList.Visible = true
            end

            Library.OpenedFrames[ListOuter] = nil
            CloseList(ListOuter)
            Library:Tween(DropdownArrow, 0.25, { Rotation = 0 })
        end

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func

            -- if Dropdown.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Dropdown.Value);
        end

        function Dropdown:SetValue(Value)
            if Dropdown.Multi then
                local Table = {}

                for Val, Active in pairs(Value or {}) do
                    if typeof(Active) ~= "boolean" then
                        Table[Active] = true
                    elseif Active and table.find(Dropdown.Values, Val) then
                        Table[Val] = true
                    end
                end

                Dropdown.Value = Table
            else
                if table.find(Dropdown.Values, Value) then
                    Dropdown.Value = Value
                elseif not Value then
                    Dropdown.Value = nil
                end
            end

            Dropdown:BuildDropdownList()

            if not Dropdown.Disabled then
                Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
            end
        end

        function Dropdown:SetText(Text)
            if typeof(Text) == "string" then
                if Info.Compact then Info.Compact = false end
                Dropdown.Text = Text

                if DropdownLabel then DropdownLabel.Text = Dropdown.Text end
                Dropdown:Display()
            end
        end

        DropdownOuter.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                if Library.OpenedFrames[ListOuter] then
                    Dropdown:CloseDropdown()
                else
                    Dropdown:OpenDropdown()
                end
            end
        end)

        if Info.Searchable then
            DropdownInnerSearch:GetPropertyChangedSignal("Text"):Connect(function()
                Dropdown:BuildDropdownList()
            end)
        end

        InputService.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                local AbsPos, AbsSize = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - DropdownOuter.AbsoluteSize.Y - 6) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    Dropdown:CloseDropdown()
                end
            end
        end)

        Dropdown:BuildDropdownList()
        Dropdown:Display()

        local Defaults = {}

        if typeof(Info.Default) == "string" then
            local DefaultIdx = table.find(Dropdown.Values, Info.Default)
            if DefaultIdx then
                table.insert(Defaults, DefaultIdx)
            end
        elseif typeof(Info.Default) == "table" then
            for _, Value in next, Info.Default do
                local DefaultIdx = table.find(Dropdown.Values, Value)
                if DefaultIdx then
                    table.insert(Defaults, DefaultIdx)
                end
            end
        elseif typeof(Info.Default) == "number" and Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index]
                end

                if (not Info.Multi) then break end
            end

            Dropdown:BuildDropdownList()
            Dropdown:Display()
        end

        task.delay(0.1, Dropdown.UpdateColors, Dropdown)
        Blank = Groupbox:AddBlank(Info.BlankSize or 9, Dropdown.Visible)
        Groupbox:Resize()

        Dropdown.Default = Defaults
        Dropdown.DefaultValues = Dropdown.Values

        table.insert(Groupbox.Elements, Dropdown)
        Options[Idx] = Dropdown

        return Dropdown
    end

    function BaseGroupboxFuncs:AddViewport(Idx, Info)
        local Dragging, Pinching = false, false
        local LastMousePos, LastPinchDist = nil, 0

        local Viewport = {
            Object = if Info.Clone then Info.Object:Clone() else Info.Object,
            Camera = if not Info.Camera then Instance.new("Camera") else Info.Camera,
            Interactive = Info.Interactive,
            AutoFocus = Info.AutoFocus,
            Height = if typeof(Info.Height) == "number" and Info.Height > 0 then Info.Height else 200,
            Visible = Info.Visible,
            Type = "Viewport",
        }

        assert(
            typeof(Viewport.Object) == "Instance" and (Viewport.Object:IsA("BasePart") or Viewport.Object:IsA("Model")),
            "Instance must be a BasePart or Model."
        )

        assert(
            typeof(Viewport.Camera) == "Instance" and Viewport.Camera:IsA("Camera"),
            "Camera must be a valid Camera instance."
        )

        local function GetModelSize(model)
            if model:IsA("BasePart") then
                return model.Size
            end

            return select(2, model:GetBoundingBox())
        end

        local function FocusCamera()
            local ModelSize = GetModelSize(Viewport.Object)
            local MaxExtent = math.max(ModelSize.X, ModelSize.Y, ModelSize.Z)
            local CameraDistance = MaxExtent * 2
            local ModelPosition = Viewport.Object:GetPivot().Position

            Viewport.Camera.CFrame =
                CFrame.new(ModelPosition + Vector3.new(0, MaxExtent / 2, CameraDistance), ModelPosition)
        end

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Viewport.Visible,
            Parent = Container,
        })

        local Box = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderSizePixel = 1,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 6,
            Parent = Holder,
        })
        Library:ApplyBorder(Box)

        Library:AddToRegistry(Box, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local ViewportFrame = Library:Create("ViewportFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Parent = Box,
            CurrentCamera = Viewport.Camera,
            Active = Viewport.Interactive,
            ZIndex = 7
        })

        ViewportFrame.MouseEnter:Connect(function()
            if not Viewport.Interactive then
                return
            end
            
            for _, Side in pairs(Library.Window.Tabs[Library.ActiveTab]:GetSides()) do
                if typeof(Side) == "Instance" then
                    if Side:IsA("ScrollingFrame") then
                        Side.ScrollingEnabled = false
                    end
                end
            end
        end)

        ViewportFrame.MouseLeave:Connect(function()
            if not Viewport.Interactive then
                return
            end

            for _, Side in pairs(Library.Window.Tabs[Library.ActiveTab]:GetSides()) do
                if typeof(Side) == "Instance" then
                    if Side:IsA("ScrollingFrame") then
                        Side.ScrollingEnabled = true
                    end
                end
            end
        end)

        ViewportFrame.InputBegan:Connect(function(input)
            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                Dragging = true
                LastMousePos = input.Position
            elseif input.UserInputType == Enum.UserInputType.Touch and not Pinching then
                Dragging = true
                LastMousePos = input.Position
            end
        end)

        Library:GiveSignal(InputService.InputEnded:Connect(function(input)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                Dragging = false
            elseif input.UserInputType == Enum.UserInputType.Touch then
                Dragging = false
            end
        end))

        Library:GiveSignal(InputService.InputChanged:Connect(function(input)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive or not Dragging or Pinching then
                return
            end

            if
                input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch
            then
                local MouseDelta = input.Position - LastMousePos
                LastMousePos = input.Position

                local Position = Viewport.Object:GetPivot().Position
                local Camera = Viewport.Camera

                local RotationY = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), -MouseDelta.X * 0.01)
                Camera.CFrame = CFrame.new(Position) * RotationY * CFrame.new(-Position) * Camera.CFrame

                local RotationX = CFrame.fromAxisAngle(Camera.CFrame.RightVector, -MouseDelta.Y * 0.01)
                local PitchedCFrame = CFrame.new(Position) * RotationX * CFrame.new(-Position) * Camera.CFrame

                if PitchedCFrame.UpVector.Y > 0.1 then
                    Camera.CFrame = PitchedCFrame
                end
            end
        end))

        ViewportFrame.InputChanged:Connect(function(input)
            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseWheel then
                local ZoomAmount = input.Position.Z * 2
                Viewport.Camera.CFrame += Viewport.Camera.CFrame.LookVector * ZoomAmount
            end
        end)

        Library:GiveSignal(InputService.TouchPinch:Connect(function(touchPositions, scale, velocity, state)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive or not Library:MouseIsOverFrame(ViewportFrame, touchPositions[1]) then
                return
            end

            if state == Enum.UserInputState.Begin then
                Pinching = true
                Dragging = false
                LastPinchDist = (touchPositions[1] - touchPositions[2]).Magnitude
            elseif state == Enum.UserInputState.Change then
                local currentDist = (touchPositions[1] - touchPositions[2]).Magnitude
                local delta = (currentDist - LastPinchDist) * 0.1
                LastPinchDist = currentDist
                Viewport.Camera.CFrame += Viewport.Camera.CFrame.LookVector * delta
            elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
                Pinching = false
            end
        end))

        Viewport.Object.Parent = ViewportFrame
        if Viewport.AutoFocus then
            FocusCamera()
        end

        function Viewport:SetObject(Object: Instance, Clone: boolean?)
            assert(Object, "Object cannot be nil.")

            if Clone then
                Object = Object:Clone()
            end

            if Viewport.Object then
                Viewport.Object:Destroy()
            end

            Viewport.Object = Object
            Viewport.Object.Parent = ViewportFrame

            Groupbox:Resize()
        end

        function Viewport:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")
            Viewport.Height = Height

            Holder.Size = UDim2.new(1, -4, 0, Viewport.Height)
            Groupbox:Resize()
        end

        function Viewport:Focus()
            if not Viewport.Object then
                return
            end

            FocusCamera()
        end

        function Viewport:SetCamera(Camera: Instance)
            assert(
                Camera and typeof(Camera) == "Instance" and Camera:IsA("Camera"),
                "Camera must be a valid Camera instance."
            )

            Viewport.Camera = Camera
            ViewportFrame.CurrentCamera = Camera
        end

        function Viewport:SetInteractive(Interactive: boolean)
            Viewport.Interactive = Interactive
            ViewportFrame.Active = Interactive
        end

        function Viewport:SetVisible(Visible: boolean)
            Viewport.Visible = Visible

            Holder.Visible = Viewport.Visible
            if Blank then Blank.Visible = Viewport.Visible end

            Groupbox:Resize()
        end

        Viewport:SetHeight(Viewport.Height)

        Blank = Groupbox:AddBlank(10, Viewport.Visible)
        Groupbox:Resize()

        Viewport.Holder = Holder
        Viewport.Container = Container

        table.insert(Groupbox.Elements, Viewport)
        Options[Idx] = Viewport

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Viewport
    end

    function BaseGroupboxFuncs:AddImage(Idx, Info)
        local Image = {
            Image = Info.Image,
            Color = Info.Color,
            RectOffset = Info.RectOffset,
            RectSize = Info.RectSize,
            Height = if typeof(Info.Height) == "number" and Info.Height > 0 then Info.Height else 200,
            ScaleType = Info.ScaleType,
            Transparency = Info.Transparency,
            BackgroundTransparency = tonumber(Info.BackgroundTransparency) or 0,

            Visible = Info.Visible,
            Type = "Image",
        }

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Image.Visible,
            Parent = Container,
        })

        local Box = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderSizePixel = 1,
            BackgroundTransparency = Image.BackgroundTransparency,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 6,
            Parent = Holder,
        })
        Library:ApplyBorder(Box)

        Library:AddToRegistry(Box, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local ImageProperties = {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Image = Image.Image,
            ImageTransparency = Image.Transparency,
            ImageColor3 = Image.Color,
            ImageRectOffset = Image.RectOffset,
            ImageRectSize = Image.RectSize,
            ScaleType = Image.ScaleType,
            ZIndex = 7,
            Parent = Box,
        }

        local Icon = Library:GetCustomIcon(ImageProperties.Image)
        assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

        ImageProperties.Image = Icon.Url
        ImageProperties.ImageRectOffset = Icon.ImageRectOffset
        ImageProperties.ImageRectSize = Icon.ImageRectSize

        local ImageLabel = Library:Create("ImageLabel", ImageProperties)

        function Image:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")
            Image.Height = Height

            Holder.Size = UDim2.new(1, -4, 0, Image.Height)
            Groupbox:Resize()
        end

        function Image:SetImage(NewImage: string)
            assert(typeof(NewImage) == "string", "Image must be a string.")

            local Icon = Library:GetCustomIcon(NewImage)
            assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

            NewImage = Icon.Url
            Image.RectOffset = Icon.ImageRectOffset
            Image.RectSize = Icon.ImageRectSize

            ImageLabel.Image = NewImage
            Image.Image = NewImage
        end

        function Image:SetColor(Color: Color3)
            assert(typeof(Color) == "Color3", "Color must be a Color3 value.")

            ImageLabel.ImageColor3 = Color
            Image.Color = Color
        end

        function Image:SetRectOffset(RectOffset: Vector2)
            assert(typeof(RectOffset) == "Vector2", "RectOffset must be a Vector2 value.")

            ImageLabel.ImageRectOffset = RectOffset
            Image.RectOffset = RectOffset
        end

        function Image:SetRectSize(RectSize: Vector2)
            assert(typeof(RectSize) == "Vector2", "RectSize must be a Vector2 value.")

            ImageLabel.ImageRectSize = RectSize
            Image.RectSize = RectSize
        end

        function Image:SetScaleType(ScaleType: Enum.ScaleType)
            assert(
                typeof(ScaleType) == "EnumItem" and ScaleType:IsA("ScaleType"),
                "ScaleType must be a valid Enum.ScaleType."
            )

            ImageLabel.ScaleType = ScaleType
            Image.ScaleType = ScaleType
        end

        function Image:SetTransparency(Transparency: number)
            assert(typeof(Transparency) == "number", "Transparency must be a number between 0 and 1.")
            assert(Transparency >= 0 and Transparency <= 1, "Transparency must be between 0 and 1.")

            ImageLabel.ImageTransparency = Transparency
            Image.Transparency = Transparency
        end

        function Image:SetVisible(Visible: boolean)
            Image.Visible = Visible

            Holder.Visible = Image.Visible
            if Blank then Blank.Visible = Image.Visible end

            Groupbox:Resize()
        end

        Image:SetHeight(Image.Height)

        Blank = Groupbox:AddBlank(10, Image.Visible)
        Groupbox:Resize()

        Image.Holder = Holder
        Image.Container = Container

        table.insert(Groupbox.Elements, Image)
        Options[Idx] = Image

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Image
    end

    function BaseGroupboxFuncs:AddVideo(Idx, Info)
        Info = Library:Validate(Info, Templates.Video)

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local Video = {
            Video = Info.Video,
            Looped = Info.Looped,
            Playing = Info.Playing,
            Volume = Info.Volume,
            Height = Info.Height,
            Visible = Info.Visible,

            Type = "Video",
        }

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Video.Visible,
            Parent = Container,
        })

        local Box = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderSizePixel = 1,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 6,
            Parent = Holder,
        })
        Library:ApplyBorder(Box)

        Library:AddToRegistry(Box, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local VideoFrameInstance = Library:Create("VideoFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Video = Video.Video,
            Looped = Video.Looped,
            Volume = Video.Volume,
            ZIndex = 7,
            Parent = Box,
        })

        VideoFrameInstance.Playing = Video.Playing

        function Video:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")

            Video.Height = Height
            Holder.Size = UDim2.new(1, -4, 0, Height)
            Groupbox:Resize()
        end

        function Video:SetVideo(NewVideo: string)
            assert(typeof(NewVideo) == "string", "Video must be a string.")

            VideoFrameInstance.Video = NewVideo
            Video.Video = NewVideo
        end

        function Video:SetLooped(Looped: boolean)
            assert(typeof(Looped) == "boolean", "Looped must be a boolean.")

            VideoFrameInstance.Looped = Looped
            Video.Looped = Looped
        end

        function Video:SetVolume(Volume: number)
            assert(typeof(Volume) == "number", "Volume must be a number between 0 and 10.")

            VideoFrameInstance.Volume = Volume
            Video.Volume = Volume
        end

        function Video:SetPlaying(Playing: boolean)
            assert(typeof(Playing) == "boolean", "Playing must be a boolean.")

            VideoFrameInstance.Playing = Playing
            Video.Playing = Playing
        end

        function Video:Play()
            VideoFrameInstance.Playing = true
            Video.Playing = true
        end

        function Video:Pause()
            VideoFrameInstance.Playing = false
            Video.Playing = false
        end

        function Video:SetVisible(Visible: boolean)
            Video.Visible = Visible

            Holder.Visible = Video.Visible
            if Blank then Blank.Visible = Video.Visible end

            Groupbox:Resize()
        end

        Video:SetHeight(Video.Height)

        Blank = Groupbox:AddBlank(10, Video.Visible)
        Groupbox:Resize()

        Video.Holder = Holder
        Video.Container = Container
        Video.VideoFrame = VideoFrameInstance

        table.insert(Groupbox.Elements, Video)
        Options[Idx] = Video

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Video
    end

    function BaseGroupboxFuncs:AddUIPassthrough(Idx, Info)
        Info = Library:Validate(Info, Templates.UIPassthrough)

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        assert(Info.Instance, "Instance must be provided.")
        assert(
            typeof(Info.Instance) == "Instance" and Info.Instance:IsA("GuiBase2d"),
            "Instance must inherit from GuiBase2d."
        )
        assert(typeof(Info.Height) == "number" and Info.Height > 0, "Height must be a number greater than 0.")

        local Passthrough = {
            Instance = Info.Instance,
            Height = Info.Height,
            Visible = Info.Visible,

            Type = "UIPassthrough",
        }

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Passthrough.Visible,
            Parent = Container,
        })

        Passthrough.Instance.Parent = Holder
        pcall(function() Passthrough.Instance.ZIndex = 7 end)

        function Passthrough:SetHeight(Height: number)
            assert(typeof(Height) == "number" and Height > 0, "Height must be a number greater than 0.")

            Passthrough.Height = Height
            Holder.Size = UDim2.new(1, -4, 0, Height)
            Groupbox:Resize()
        end

        function Passthrough:SetInstance(Instance: Instance)
            assert(Instance, "Instance must be provided.")
            assert(
                typeof(Instance) == "Instance" and Instance:IsA("GuiBase2d"),
                "Instance must inherit from GuiBase2d."
            )

            if Passthrough.Instance then
                Passthrough.Instance.Parent = nil
            end

            Passthrough.Instance = Instance
            Passthrough.Instance.Parent = Holder
            pcall(function() Passthrough.Instance.ZIndex = 7 end)
        end

        function Passthrough:SetVisible(Visible: boolean)
            Passthrough.Visible = Visible

            Holder.Visible = Passthrough.Visible
            if Blank then Blank.Visible = Passthrough.Visible end

            Groupbox:Resize()
        end

        Passthrough:SetHeight(Passthrough.Height)

        Blank = Groupbox:AddBlank(10, Passthrough.Visible)
        Groupbox:Resize()

        Passthrough.Holder = Holder
        Passthrough.Container = Container

        table.insert(Groupbox.Elements, Passthrough)
        Options[Idx] = Passthrough

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Passthrough
    end

    function BaseGroupboxFuncs:AddDependencyBox()
        local Depbox = {
            Elements = {};
            Dependencies = {};
            TableType = "DepBox";
        }

        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, 0);
            Visible = false;
            Parent = Container;
        })

        local Frame = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0);
            Visible = true;
            Parent = Holder;
        })

        local Layout = Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Frame;
        })

        local Open = false

        function Depbox:Resize()
            SetBoxHeight(Holder, Holder, if Open then GetContentHeight(Frame) else 0, function()
                Holder.Visible = Open
            end)
            Groupbox:Resize()
        end

        Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            Depbox:Resize()
        end)

        function Depbox:Update()
            Open = true

            for _, Dependency in next, Depbox.Dependencies do
                local Elem = Dependency[1]
                local Value = Dependency[2]

                if if Elem.Multi then not table.find(Elem:GetActiveValues(), Value) else Elem.Value ~= Value then
                    Open = false
                    break
                end
            end

            Depbox.Open = Open
            if Open then
                Holder.Visible = true
            end
            Depbox:Resize()
        end

        function Depbox:SetupDependencies(Dependencies)
            for _, Dependency in next, Dependencies do
                assert(typeof(Dependency) == "table", "SetupDependencies: Dependency is not of type `table`.")
                assert(Dependency[1], "SetupDependencies: Dependency is missing element argument.")
                assert(Dependency[2] ~= nil, "SetupDependencies: Dependency is missing value argument.")
            end

            Depbox.Dependencies = Dependencies
            Depbox:Update()
        end

        Depbox.Container = Frame

        setmetatable(Depbox, BaseGroupbox)

        table.insert(Groupbox.Elements, Depbox)
        table.insert(Library.DependencyBoxes, Depbox)

        return Depbox
    end

    function BaseGroupboxFuncs:AddDependencyGroupbox()
        local ParentGroupbox = self
        local Tab = ParentGroupbox.Tab

        local DepGroupbox = {
            Elements = {};
            Dependencies = {};
            TableType = "DepGroupbox";
        }

        local BoxOuter, BoxInner = CreateCard(ParentGroupbox.Side == 1 and Tab.LeftSideFrame or Tab.RightSideFrame)

        local Container = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 12, 0, 12);
            Size = UDim2.new(1, -20, 1, -12);
            ZIndex = 1;
            Parent = BoxInner;
        })

        Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Container;
        })

        local Open = true

        function DepGroupbox:Resize()
            SetBoxHeight(BoxOuter, BoxInner, if Open then 18 * DPIScale + GetContentHeight(Container) else 0, function()
                BoxOuter.Visible = Open
            end)
        end

        function DepGroupbox:Update()
            Open = true

            for _, Dependency in next, DepGroupbox.Dependencies do
                local Elem = Dependency[1]
                local Value = Dependency[2]

                if if Elem.Multi then not table.find(Elem:GetActiveValues(), Value) else Elem.Value ~= Value then
                    Open = false
                    break
                end
            end

            DepGroupbox.Open = Open
            if Open then
                BoxOuter.Visible = true
            end
            DepGroupbox:Resize()
        end

        function DepGroupbox:SetupDependencies(Dependencies)
            for _, Dependency in pairs(Dependencies) do
                assert(typeof(Dependency) == "table", "Dependency should be a table.")
                assert(Dependency[1] ~= nil, "Dependency is missing element.")
                assert(Dependency[2] ~= nil, "Dependency is missing expected value.")
            end

            DepGroupbox.Dependencies = Dependencies
            DepGroupbox:Update()
        end

        DepGroupbox.Container = Container
        setmetatable(DepGroupbox, BaseGroupbox)

        DepGroupbox:Resize()

        table.insert(Tab.DependencyGroupboxes, DepGroupbox)
        table.insert(Library.DependencyGroupboxes, DepGroupbox)
        table.insert(Tab.SearchGroups, DepGroupbox)

        return DepGroupbox
    end

    BaseGroupbox.__index = BaseGroupboxFuncs
    BaseGroupbox.__namecall = function(Table, Key, ...)
        return BaseGroupboxFuncs[Key](...)
    end
end

--// Keybinds UI \\--
do
    local KeybindOuter = Library:Create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5);
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0, 10, 0.5, 0);
        Size = UDim2.new(0, 210, 0, 20);
        Visible = false;
        ZIndex = 100;
        Parent = ScreenGui;
    })

    local KeybindInner = Library:Create("Frame", {
        BackgroundColor3 = Library.CardColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 101;
        Parent = KeybindOuter;
    })

    Library:AddToRegistry(KeybindInner, {
        BackgroundColor3 = "CardColor";
        BorderColor3 = "OutlineColor";
    }, true)
    Library:ApplyBorder(KeybindInner, KeybindOuter)

    local _KeybindLabel = Library:CreateLabel({
        Size = UDim2.new(1, 0, 0, 20);
        Position = UDim2.fromOffset(10, 5),
        Font = Library.FontBold;
        TextSize = 14;
        TextXAlignment = Enum.TextXAlignment.Left,

        Text = "Keybinds";
        ZIndex = 104;
        Parent = KeybindInner;
    })
    local KeybindContainer = Library:Create("Frame", {
        BackgroundTransparency = 1;
        Size = UDim2.new(1, 0, 1, -26);
        Position = UDim2.new(0, 0, 0, 26);
        ZIndex = 1;
        Parent = KeybindInner;
    })

    Library:Create("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = KeybindContainer;
    })

    Library:Create("UIPadding", {
        PaddingLeft = UDim.new(0, 10),
        Parent = KeybindContainer,
    })

    Library.KeybindFrame = KeybindOuter
    Library.KeybindContainer = KeybindContainer
    Library:MakeDraggable(KeybindOuter)
end

--// Watermark \\--
do
    local WatermarkOuter = Library:Create("Frame", {
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0, 100, 0, -25);
        Size = UDim2.new(0, 213, 0, 20);
        ZIndex = 200;
        Visible = false;
        Parent = ScreenGui;
    })

    local WatermarkInner = Library:Create("Frame", {
        BackgroundColor3 = Library.CardColor;
        BorderColor3 = Library.OutlineColor;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 201;
        Parent = WatermarkOuter;
    })

    Library:AddToRegistry(WatermarkInner, {
        BackgroundColor3 = "CardColor";
        BorderColor3 = "OutlineColor";
    })
    Library:ApplyBorder(WatermarkInner, WatermarkOuter)

    local Dot = Library:Create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5);
        BackgroundColor3 = Library.AccentColor;
        BorderSizePixel = 0;
        Position = UDim2.new(0, 10, 0.5, 0);
        Size = UDim2.fromOffset(6, 6);
        ZIndex = 203;
        Parent = WatermarkInner;
    })
    Library:AddCorner(Dot, "Full")
    Library:AddToRegistry(Dot, { BackgroundColor3 = "AccentColor"; })

    local WatermarkLabel = Library:CreateLabel({
        Position = UDim2.new(0, 24, 0, 0);
        Size = UDim2.new(1, -24, 1, 0);
        TextSize = 14;
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 203;
        Parent = WatermarkInner;
    })

    Library.Watermark = WatermarkOuter
    Library.WatermarkText = WatermarkLabel
    Library:MakeDraggable(Library.Watermark)

    function Library:SetWatermarkVisibility(Bool)
        Library.Watermark.Visible = Bool
    end

    function Library:SetWatermark(Text)
        local X = Library:GetTextBounds(Text, Library.Font, 14 * DPIScale)
        Library.Watermark.Size = UDim2.fromOffset(X + 36 * DPIScale, 28 * DPIScale)
        Library:SetWatermarkVisibility(true)

        Library.WatermarkText.Text = Text
    end
end

--// Notifications \\--
do
    Library.LeftNotificationArea = Library:Create("Frame", {
        BackgroundTransparency = 1;
        Position = UDim2.new(0, 12, 0, 40);
        Size = UDim2.new(0, 300, 0, 200);
        ZIndex = 11000;
        Parent = ScreenGui;
    })

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, 8);
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = Library.LeftNotificationArea;
    })


    Library.RightNotificationArea = Library:Create("Frame", {
        AnchorPoint = Vector2.new(1, 0);
        BackgroundTransparency = 1;
        Position = UDim2.new(1, -12, 0, 40);
        Size = UDim2.new(0, 300, 0, 200);
        ZIndex = 11000;
        Parent = ScreenGui;
    })

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, 8);
        FillDirection = Enum.FillDirection.Vertical;
        HorizontalAlignment = Enum.HorizontalAlignment.Right;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = Library.RightNotificationArea;
    })
        
    function Library:SetNotifySide(Side: string)
        Library.NotifySide = Side
    end

    function Library:Notify(...)
        local Data = {}
        local Info = select(1, ...)

        if typeof(Info) == "table" then
            Data.Title = Info.Title and tostring(Info.Title) or ""
            Data.Description = tostring(Info.Description)
            Data.Time = Info.Time or 5
            Data.SoundId = Info.SoundId
            Data.Steps = Info.Steps
            Data.Persist = Info.Persist
            Data.Icon = Info.Icon
            Data.IconColor = Info.IconColor
        else
            Data.Title = ""
            Data.Description = tostring(Info)
            Data.Time = select(2, ...) or 5
            Data.SoundId = select(3, ...)
        end
        Data.Destroyed = false

        local DeletedInstance = false
        local DeleteConnection = nil
        if typeof(Data.Time) == "Instance" then
            DeleteConnection = Data.Time.Destroying:Connect(function()
                DeletedInstance = true
                DeleteConnection:Disconnect()
                DeleteConnection = nil
            end)
        end

        local Side = string.lower(Library.NotifySide)
        local Padding = 12 * DPIScale
        local TextLeft = Padding

        -- Outer holds the place in the list, Card slides in and out of it
        local NotifyOuter = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(0, 290, 0, 0);
            ZIndex = 11000;
            Name = "Notif";
            Parent = Side == "left" and Library.LeftNotificationArea or Library.RightNotificationArea;
        })
        local HiddenPosition = UDim2.new(Side == "left" and -1.2 or 1.2, 0, 0, 0)

        local Card = Library:Create("Frame", {
            BackgroundColor3 = Library.CardColor;
            BorderColor3 = Library.OutlineColor;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 11001;
            Parent = NotifyOuter;
        })
        Card.Position = HiddenPosition

        Library:AddToRegistry(Card, {
            BackgroundColor3 = "CardColor";
            BorderColor3 = "OutlineColor";
        }, true)
        Library:ApplyBorder(Card, nil, 1.3)

        local ParsedIcon = Data.Icon and Library:GetCustomIcon(Data.Icon)
        if ParsedIcon then
            TextLeft = TextLeft + 26 * DPIScale

            local IconLabel = Library:Create("ImageLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(12, 11),
                Size = UDim2.fromOffset(16, 16),
                Image = ParsedIcon.Url,
                ImageColor3 = Data.IconColor or Library.AccentColor,
                ImageRectOffset = ParsedIcon.ImageRectOffset,
                ImageRectSize = ParsedIcon.ImageRectSize,
                ZIndex = 11004,
                Parent = Card,
            })

            if not Data.IconColor then
                Library:AddToRegistry(IconLabel, { ImageColor3 = "AccentColor"; }, true)
            end
        end

        local TitleLabel = Library:CreateLabel({
            Font = Library.FontBold;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextTruncate = Enum.TextTruncate.AtEnd;
            TextSize = 14;
            ZIndex = 11003;
            RichText = true;
            Parent = Card;
        }, true)

        local DescriptionLabel = Library:CreateLabel({
            TextXAlignment = Enum.TextXAlignment.Left;
            TextYAlignment = Enum.TextYAlignment.Top;
            TextSize = 14;
            TextWrapped = true;
            ZIndex = 11003;
            RichText = true;
            Parent = Card;
        }, true)

        -- Time left, or the current step when Steps is set
        local HasBar = Data.Steps ~= nil or (typeof(Data.Time) == "number" and not Data.Persist)
        local BarBack = Library:Create("Frame", {
            AnchorPoint = Vector2.new(0, 1);
            BackgroundColor3 = Library.OutlineColor;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 12, 1, -9);
            Size = UDim2.new(1, -24, 0, 2);
            Visible = HasBar;
            ZIndex = 11003;
            Parent = Card;
        })
        Library:AddToRegistry(BarBack, { BackgroundColor3 = "OutlineColor"; }, true)

        local Bar = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.fromScale(Data.Steps and 0 or 1, 1);
            ZIndex = 11004;
            Parent = BarBack;
        })
        Library:AddToRegistry(Bar, { BackgroundColor3 = "AccentColor"; }, true)

        function Data:Resize()
            local HasTitle = Data.Title ~= ""
            local TextWidth = NotifyOuter.Size.X.Offset - TextLeft - Padding
            local Y = select(2, Library:GetTextBounds(Data.Description, Library.Font, 14 * DPIScale, TextWidth))
            local Top = 10 * DPIScale

            TitleLabel.Visible = HasTitle
            TitleLabel.Text = Data.Title
            TitleLabel.Position = UDim2.fromOffset(TextLeft, Top)
            TitleLabel.Size = UDim2.fromOffset(TextWidth, 18 * DPIScale)
            if HasTitle then
                Top = Top + 20 * DPIScale
            end

            local TextColor = if HasTitle then "SubTextColor" else "FontColor"
            Library.RegistryMap[DescriptionLabel].Properties.TextColor3 = TextColor
            DescriptionLabel.TextColor3 = Library[TextColor]
            DescriptionLabel.Text = Data.Description
            DescriptionLabel.Position = UDim2.fromOffset(TextLeft, Top)
            DescriptionLabel.Size = UDim2.fromOffset(TextWidth, Y)

            NotifyOuter.Size = UDim2.fromOffset(NotifyOuter.Size.X.Offset, Top + Y + (HasBar and 20 or 11) * DPIScale)
        end

        function Data:ChangeTitle(NewText)
            NewText = NewText == nil and "" or tostring(NewText)
            Data.Title = NewText
            Data:Resize()
        end

        function Data:ChangeDescription(NewText)
            if NewText == nil then return end
            NewText = tostring(NewText)
            Data.Description = NewText
            Data:Resize()
        end

        function Data:ChangeStep(Step)
            if Data.Steps then
                Library:Tween(Bar, 0.3, { Size = UDim2.fromScale(math.clamp(Step / Data.Steps, 0, 1), 1) })
            end
        end

        function Data:Destroy()
            Data.Destroyed = true

            if typeof(Data.Time) == "Instance" then
                pcall(Data.Time.Destroy, Data.Time)
            end
            
            if DeleteConnection then
                DeleteConnection:Disconnect()
            end

            Library:Tween(Card, 0.35, { Position = HiddenPosition })
            if Library.AnimationSpeed > 0 then
                task.wait(0.3 / Library.AnimationSpeed)
                Library:Tween(NotifyOuter, 0.25, { Size = UDim2.fromOffset(NotifyOuter.Size.X.Offset, 0) })
                task.wait(0.25 / Library.AnimationSpeed)
            end
            NotifyOuter:Destroy()
        end

        Data:Resize()

        if Data.SoundId then
            Library:Create("Sound", {
                SoundId = "rbxassetid://" .. tostring(Data.SoundId):gsub("rbxassetid://", "");
                Volume = 3;
                PlayOnRemove = true;
                Parent = game:GetService("SoundService");
            }):Destroy()
        end

        Library:Tween(Card, 0.45, { Position = UDim2.new() })
        if HasBar and not Data.Steps then
            TweenService:Create(Bar, TweenInfo.new(Data.Time + 0.4, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) }):Play()
        end

        task.delay(0.4, function()
            if Data.Persist then
                return
            elseif typeof(Data.Time) == "Instance" then
                repeat
                    task.wait()
                until DeletedInstance or Data.Destroyed
            else
                task.wait(Data.Time or 5)
            end

            if not Data.Destroyed then
                Data:Destroy()
            end
        end)

        return Data
    end
end

--// Window \\--
function Library:CreateWindow(...)
    local Arguments = { ... }
    local WindowInfo = Templates.Window

    if typeof(Arguments[1]) == "table" then
        WindowInfo = Library:Validate(Arguments[1], Templates.Window)
    else
        WindowInfo = Library:Validate({
            Title = Arguments[1],
            AutoShow = Arguments[2] or false
        }, Templates.Window)
    end

    local ViewportSize: Vector2 = workspace.CurrentCamera.ViewportSize
    if RunService:IsStudio() and ViewportSize.X <= 5 and ViewportSize.Y <= 5 then
        repeat
            ViewportSize = workspace.CurrentCamera.ViewportSize
            task.wait()
        until ViewportSize.X > 5 and ViewportSize.Y > 5
    end

    if WindowInfo.Size == UDim2.fromOffset(0, 0) then
        WindowInfo.Size = if Library.IsMobile then UDim2.fromOffset(550, math.clamp(ViewportSize.Y - 35, 200, 600)) else UDim2.fromOffset(720, 560)
    end

    Library.NotifySide = WindowInfo.NotifySide
    Library.ShowCustomCursor = WindowInfo.ShowCustomCursor

    if WindowInfo.TabPadding <= 0 then WindowInfo.TabPadding = 1 end
    if WindowInfo.Center then WindowInfo.Position = UDim2.new(0.5, -WindowInfo.Size.X.Offset / 2, 0.5, -WindowInfo.Size.Y.Offset / 2) end

    local Window = {
        Tabs = {};
        TabOrder = {}; -- as added, for search results

        OriginalTitle = WindowInfo.Title; 
        Title = WindowInfo.Title;
    }

    local IsSidebar = WindowInfo.TabStyle == "Sidebar" or (WindowInfo.TabStyle ~= "Top" and WindowInfo.Size.X.Offset >= 640 * DPIScale)
    local HEADER_HEIGHT = 40
    local SIDEBAR_WIDTH = IsSidebar and 150 or 6 -- without a sidebar, only the gap next to the page
    local PAGE_GAP = 6
    local PROFILE_HEIGHT = 48

    local Outer = Library:Create("Frame", {
        AnchorPoint = WindowInfo.AnchorPoint;
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Position = WindowInfo.Position;
        Size = WindowInfo.Size;
        Visible = false;
        ZIndex = 1;
        Parent = ScreenGui;
        Name = "Window";
    })
    LibraryMainOuterFrame = Outer
    Library:MakeDraggable(Outer, HEADER_HEIGHT * DPIScale, true)

    -- The window is a shade lighter than the page inside it. The open tab has the color of the page.
    local Inner = Library:Create("Frame", {
        BackgroundColor3 = Library.CardColor;
        BackgroundTransparency = Library.WindowTransparency;
        BorderColor3 = Library.OutlineColor;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 1;
        Parent = Outer;
    })
    Library.WindowFrame = Inner

    Library:AddToRegistry(Inner, {
        BackgroundColor3 = "CardColor";
        BorderColor3 = "OutlineColor";
    })
    Library:ApplyBorder(Inner, nil, 1.6)
    Library:AddSurfaceGradient(Inner, "CardColor", 0.16, -0.5, 90)

    -- UIShadow is new, clients without it just get no shadow
    pcall(function()
        local Shadow = Instance.new("UIShadow")
        Shadow.BlurRadius = UDim.new(0, 36)
        Shadow.Offset = UDim2.fromOffset(0, 12)
        Shadow.Color = Color3.new(0, 0, 0)
        Shadow.Transparency = 0.5
        Shadow.Parent = Inner
    end)

    local Resizer = WindowInfo.Resizable and Library:MakeResizable(Outer, Library.MinSize)

    local Bar = Library:Create("Frame", {
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Size = UDim2.new(1, 0, 0, HEADER_HEIGHT);
        ZIndex = 1;
        Parent = Inner;
    })

    local TitleX = 16
    local WindowIcon = WindowInfo.Icon ~= "" and Library:GetCustomIcon(WindowInfo.Icon)
    if WindowIcon then
        TitleX = 40

        local IconLabel = Library:Create("ImageLabel", {
            BackgroundTransparency = 1;
            Position = UDim2.fromOffset(16, 12);
            Size = UDim2.fromOffset(16, 16);
            Image = WindowIcon.Url;
            ImageColor3 = Library.AccentColor;
            ImageRectOffset = WindowIcon.ImageRectOffset;
            ImageRectSize = WindowIcon.ImageRectSize;
            ZIndex = 1;
            Parent = Bar;
        })
        Library:AddToRegistry(IconLabel, { ImageColor3 = "AccentColor"; })
    end

    local WindowLabel = Library:CreateLabel({
        Font = Library.FontBold;
        Text = WindowInfo.Title or "";
        TextSize = 15;
        TextTruncate = Enum.TextTruncate.AtEnd;
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 1;
        Parent = Bar;
    })

    local SubtitleLabel = Library:CreateLabel({
        Text = WindowInfo.Subtitle;
        TextColor3 = Library.SubTextColor;
        TextSize = 13;
        TextTruncate = Enum.TextTruncate.AtEnd;
        TextXAlignment = Enum.TextXAlignment.Left;
        Visible = IsSidebar; -- small windows need the room for tabs
        ZIndex = 1;
        Parent = Bar;
    })
    Library.RegistryMap[SubtitleLabel].Properties.TextColor3 = "SubTextColor"

    -- The open page, only with a sidebar
    local PageLabel = Library:CreateLabel({
        TextSize = 15;
        TextTruncate = Enum.TextTruncate.AtEnd;
        TextXAlignment = Enum.TextXAlignment.Left;
        Visible = IsSidebar;
        ZIndex = 1;
        Parent = Bar;
    })

    -- Places from the right edge: close, minimize (or search on small windows)
    local function AddBarButton(Slot, IconName, FallbackText, OnClick)
        local Button = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(1, -(6 + Slot * 28), 0, 7);
            Size = UDim2.fromOffset(26, 26);
            ZIndex = 1;
            Parent = Bar;
        })
        Library:AddToRegistry(Button, { BackgroundColor3 = "MainColor"; })
        Library:AddCorner(Button)

        local Icon = Library:GetCustomIcon(IconName)
        local Glyph, ColorProperty
        if Icon then
            ColorProperty = "ImageColor3"
            Glyph = Library:Create("ImageLabel", {
                AnchorPoint = Vector2.new(0.5, 0.5);
                BackgroundTransparency = 1;
                Position = UDim2.fromScale(0.5, 0.5);
                Size = UDim2.fromOffset(16, 16);
                Image = Icon.Url;
                ImageColor3 = Library.SubTextColor;
                ImageRectOffset = Icon.ImageRectOffset;
                ImageRectSize = Icon.ImageRectSize;
                ZIndex = 1;
                Parent = Button;
            })
            Library:AddToRegistry(Glyph, { ImageColor3 = "SubTextColor"; })
        else
            ColorProperty = "TextColor3"
            Glyph = Library:CreateLabel({
                Size = UDim2.fromScale(1, 1);
                Text = FallbackText;
                TextSize = 13;
                ZIndex = 1;
                Parent = Button;
            })
        end

        local function SetHovering(Hovering)
            local Color = Hovering and "FontColor" or "SubTextColor"
            Library:SetFadeProperty(Button, "BackgroundTransparency", Hovering and 0 or 1)
            Library.RegistryMap[Glyph].Properties[ColorProperty] = Color
            Library:Tween(Glyph, 0.2, { [ColorProperty] = Library[Color] })
        end
        SetHovering(false)

        Button.MouseEnter:Connect(function() SetHovering(true) end)
        Button.MouseLeave:Connect(function() SetHovering(false) end)
        Button.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                if not Library:MouseIsOverOpenedFrame(Input) then
                    OnClick()
                end
            end
        end)
    end

    local SearchBox = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(1, -(12 + 2 * 28 + 170), 0, 7);
        Size = UDim2.fromOffset(170, 26);
        Visible = IsSidebar;
        ZIndex = 1;
        Parent = Bar;
    })
    Library:AddToRegistry(SearchBox, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
    Library:ApplyBorder(SearchBox)

    local SearchIcon = Library:GetCustomIcon("search")
    if SearchIcon then
        local IconLabel = Library:Create("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5);
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 8, 0.5, 0);
            Size = UDim2.fromOffset(14, 14);
            Image = SearchIcon.Url;
            ImageColor3 = Library.SubTextColor;
            ImageRectOffset = SearchIcon.ImageRectOffset;
            ImageRectSize = SearchIcon.ImageRectSize;
            ZIndex = 1;
            Parent = SearchBox;
        })
        Library:AddToRegistry(IconLabel, { ImageColor3 = "SubTextColor"; })
    end

    local SearchInput = Library:Create("TextBox", {
        BackgroundTransparency = 1;
        ClearTextOnFocus = false;
        ClipsDescendants = true;
        Font = Library.Font;
        PlaceholderColor3 = Library.SubTextColor;
        PlaceholderText = "Search";
        Position = UDim2.fromOffset(SearchIcon and 28 or 10, 0);
        Size = UDim2.new(1, -(SearchIcon and 36 or 18), 1, 0);
        Text = "";
        TextColor3 = Library.FontColor;
        TextSize = 14;
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 1;
        Parent = SearchBox;
    })
    Library:ApplyTextStroke(SearchInput)
    Library:AddToRegistry(SearchInput, { TextColor3 = "FontColor"; PlaceholderColor3 = "SubTextColor"; })

    local SearchList = Library:Create("Frame", {
        Active = true;
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        ClipsDescendants = true;
        Visible = false;
        ZIndex = 20;
        Parent = ScreenGui;
    })
    Library:AddToRegistry(SearchList, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
    Library:ApplyBorder(SearchList)

    -- Tabs reach a little under the page, so the open one runs into it
    local Overlap = 10
    local TabArea = Library:Create("ScrollingFrame", {
        ScrollingDirection = IsSidebar and Enum.ScrollingDirection.Y or Enum.ScrollingDirection.X;
        CanvasSize = UDim2.new(0, 0, 0, 0);
        AutomaticCanvasSize = IsSidebar and Enum.AutomaticSize.Y or Enum.AutomaticSize.X;
        ScrollBarThickness = 0;
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Position = UDim2.new(0, PAGE_GAP, 0, HEADER_HEIGHT);
        Size = UDim2.new(0, SIDEBAR_WIDTH - PAGE_GAP + Overlap, 1, -(HEADER_HEIGHT + PROFILE_HEIGHT + PAGE_GAP));
        ZIndex = 1;
        Parent = Inner;
    })

    -- One block for all tabs, it glides to the open one
    local TabBlock = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BackgroundTransparency = Library.WindowTransparency;
        BorderSizePixel = 0;
        Visible = false;
        ZIndex = 1;
        Parent = TabArea;
    })
    Library:AddToRegistry(TabBlock, { BackgroundColor3 = "BackgroundColor"; })
    Library:AddCorner(TabBlock)

    local TabList = Library:Create("Frame", {
        AutomaticSize = IsSidebar and Enum.AutomaticSize.Y or Enum.AutomaticSize.X;
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Size = IsSidebar and UDim2.new(0, SIDEBAR_WIDTH - PAGE_GAP, 0, 0) or UDim2.new(0, 0, 0, HEADER_HEIGHT);
        ZIndex = 1;
        Parent = TabArea;
    })

    local TabListLayout = Library:Create("UIListLayout", {
        Padding = UDim.new(0, math.max(WindowInfo.TabPadding, 1) * DPIScale);
        FillDirection = IsSidebar and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = TabList;
    })

    local function MoveTabBlock(TabButton)
        local Position, Size = TabButton.AbsolutePosition - TabList.AbsolutePosition, TabButton.AbsoluteSize
        if Size.X <= 0 or Size.Y <= 0 then
            return -- not laid out yet
        end

        local Goal = if IsSidebar then {
            Position = UDim2.fromOffset(0, math.round(Position.Y));
            Size = UDim2.fromOffset(math.round(Size.X) + Overlap * DPIScale, math.round(Size.Y));
        } else {
            Position = UDim2.fromOffset(math.round(Position.X), 8 * DPIScale);
            Size = UDim2.fromOffset(math.round(Size.X), HEADER_HEIGHT * DPIScale);
        }

        Library:Tween(TabBlock, 0.35, Goal, if TabBlock.Visible then nil else Goal)
        TabBlock.Visible = true
    end

    -- Sidebar: picture, name and status in the bottom left. Without one: only the picture, on the right of the top bar.
    local ProfileFrame = Library:Create("Frame", {
        AnchorPoint = if IsSidebar then Vector2.new(0, 1) else Vector2.new(1, 0);
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Position = if IsSidebar then UDim2.new(0, PAGE_GAP, 1, -PAGE_GAP) else UDim2.new(1, -(PAGE_GAP + 2 * 28), 0, 0);
        Size = if IsSidebar then UDim2.fromOffset(SIDEBAR_WIDTH - PAGE_GAP, PROFILE_HEIGHT) else UDim2.fromOffset(36, HEADER_HEIGHT);
        ZIndex = 1;
        Parent = Inner;
    })

    local ProfileImage = Library:Create("ImageLabel", {
        AnchorPoint = Vector2.new(0, 0.5);
        BackgroundColor3 = Library.MainColor;
        BorderSizePixel = 0;
        Position = UDim2.new(0, IsSidebar and 10 or 6, 0.5, 0);
        Size = if IsSidebar then UDim2.fromOffset(30, 30) else UDim2.fromOffset(24, 24);
        ZIndex = 1;
        Parent = ProfileFrame;
    })
    Library:Create("UICorner", { CornerRadius = UDim.new(1, 0); Parent = ProfileImage; })
    Library:AddToRegistry(ProfileImage, { BackgroundColor3 = "MainColor"; })

    local ProfileName = Library:CreateLabel({
        Position = UDim2.fromOffset(50, 8);
        Size = UDim2.new(1, -56, 0, 16);
        TextSize = 14;
        TextTruncate = Enum.TextTruncate.AtEnd;
        TextXAlignment = Enum.TextXAlignment.Left;
        Visible = IsSidebar;
        ZIndex = 1;
        Parent = ProfileFrame;
    })
    local ProfileStatus = Library:CreateLabel({
        Position = UDim2.fromOffset(50, 24);
        Size = UDim2.new(1, -56, 0, 14);
        TextColor3 = Library.SubTextColor;
        TextSize = 12;
        TextTruncate = Enum.TextTruncate.AtEnd;
        TextXAlignment = Enum.TextXAlignment.Left;
        Visible = IsSidebar;
        ZIndex = 1;
        Parent = ProfileFrame;
    })
    Library.RegistryMap[ProfileStatus].Properties.TextColor3 = "SubTextColor"

    -- Info: { Name, Status, Image, Callback }, all optional. What is left out comes from the Roblox account.
    -- Image is an asset id or an https link to a PNG. false hides the profile.
    function Window:SetProfile(Info)
        Window.Profile = Info
        ProfileFrame.Visible = Info ~= false and not Window.Minimized

        if Info then
            local Headshot = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", LocalPlayer.UserId)
            local Image = Info.Image and tostring(Info.Image) or Headshot

            ProfileName.Text = Info.Name or LocalPlayer.DisplayName
            ProfileStatus.Text = Info.Status or ("@" .. LocalPlayer.Name)

            if tonumber(Image) then
                Image = "rbxassetid://" .. Image
            end

            if Image:match("^https://") then
                ProfileImage.Image = Headshot
                task.spawn(function()
                    local Asset = Library:DownloadImage(Image)
                    if Asset and Window.Profile == Info then
                        ProfileImage.Image = Asset
                    end
                end)
            else
                ProfileImage.Image = Image
            end
        end

        Window:LayoutTitle()
    end

    ProfileFrame.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            if Window.Profile and Window.Profile.Callback and not Library:MouseIsOverOpenedFrame(Input) then
                Library:SafeCallback(Window.Profile.Callback)
            end
        end
    end)

    function Window:LayoutTitle()
        local TextSize = 15 * DPIScale
        local Left = TitleX * DPIScale
        local RightWidth = (Window.Profile ~= false and 100 or 66) * DPIScale

        -- A long title is cut off, so there is always room for what comes after it
        local Max = WindowInfo.Size.X.Offset * (if IsSidebar then 0.4 else 0.3) - Left
        local Width = math.min(Library:GetTextBounds(WindowLabel.Text, Library.FontBold, TextSize) + 2, Max)
        local SubWidth = if WindowInfo.Subtitle ~= "" then Library:GetTextBounds(WindowInfo.Subtitle, Library.Font, 13 * DPIScale) + 2 else 0
        SubWidth = math.clamp(SubWidth, 0, math.max(Max - Width - 8 * DPIScale, 0))

        WindowLabel.Position = UDim2.fromOffset(Left, 0)
        WindowLabel.Size = UDim2.new(0, Width, 1, 0)
        SubtitleLabel.Position = UDim2.fromOffset(Left + Width + 8 * DPIScale, 0)
        SubtitleLabel.Size = UDim2.new(0, SubWidth, 1, 0)

        if IsSidebar then
            local PageX = math.max((SIDEBAR_WIDTH + 8) * DPIScale, Left + Width + (if SubWidth > 0 then SubWidth + 8 * DPIScale else 0) + 20 * DPIScale)
            Library:StopTween(PageLabel, "Position")
            PageLabel.Position = UDim2.fromOffset(PageX, 0)
            PageLabel.Size = UDim2.new(1, -(PageX + 250 * DPIScale), 1, 0)
            return
        end

        local Right = Left + Width + 16 * DPIScale
        TabArea.Position = UDim2.fromOffset(Right, 0)
        TabArea.Size = UDim2.new(1, -(Right + RightWidth), 0, (HEADER_HEIGHT + Overlap) * DPIScale)
        SearchBox.Position = UDim2.fromOffset(Right, 7 * DPIScale)
        SearchBox.Size = UDim2.new(1, -(Right + RightWidth), 0, 26 * DPIScale)
    end
    Window:SetProfile(if WindowInfo.Profile == nil then {} else WindowInfo.Profile)

    -- The page
    local TabContainer = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BackgroundTransparency = Library.WindowTransparency;
        BorderSizePixel = 0;
        ClipsDescendants = true; -- pages slide in
        Position = UDim2.new(0, SIDEBAR_WIDTH, 0, HEADER_HEIGHT);
        Size = UDim2.new(1, -(SIDEBAR_WIDTH + PAGE_GAP), 1, -(HEADER_HEIGHT + PAGE_GAP));
        ZIndex = 2;
        Parent = Inner;
    })
    Library:AddToRegistry(TabContainer, { BackgroundColor3 = "BackgroundColor"; })
    Library:AddCorner(TabContainer)
    -- Starts at the side with the tabs, so the open tab always has the color it runs into
    Library:AddSurfaceGradient(TabContainer, "BackgroundColor", 0, 0.09, if IsSidebar then 0 else 90)
    Library.WindowFrames = { Inner, TabBlock, TabContainer }

    local InnerVideoBackground = Library:Create("VideoFrame", {
        BackgroundColor3 = Library.MainColor;
        BorderMode = Enum.BorderMode.Inset;
        BorderSizePixel = 0;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 2;
        Visible = false;
        Volume = 0;
        Looped = true;
        Parent = TabContainer;
    })
    Library.InnerVideoBackground = InnerVideoBackground

    local BackgroundImage = Library:Create("ImageLabel", {
        Image = "";
        Position = UDim2.fromScale(0, 0);
        Size = UDim2.fromScale(1, 1);
        ScaleType = Enum.ScaleType.Stretch;
        ZIndex = 2;
        BackgroundTransparency = 1;
        ImageTransparency = 0.75;
        Parent = TabContainer;
        Visible = false;
    })

    --// Search \\--
    local SearchResults = {}

    local function CloseSearch()
        SearchInput:ReleaseFocus()
        SearchInput.Text = ""
        SearchBox.Visible = IsSidebar
        TabArea.Visible = IsSidebar or not SearchBox.Visible
    end

    -- Everything with a text that is not hidden by a dependency
    local function FindElements(Query, Group, Tab, Page, Results)
        if Group.Open == false then
            return
        end

        for _, Element in next, Group.Elements do
            if Element.TableType == "DepBox" then
                FindElements(Query, Element, Tab, Page or Group, Results)
                continue
            end

            local Text = Element.Title or Element.Text or (Element.TextLabel and Element.TextLabel.Text)
            if Element.Visible == false or typeof(Text) ~= "string" or Text == "" then
                continue
            end

            local PlainText = Text:gsub("<[^<>]->", "")
            if string.find(string.lower(PlainText), Query, 1, true) then
                table.insert(Results, { Name = PlainText; Text = Text; Group = Group; Page = Page or Group; Tab = Tab; })
            end
        end
    end

    local function OpenResult(Result)
        CloseSearch()
        Result.Tab:ShowTab()

        if Result.Page.Collapsed then
            Result.Page:SetCollapsed(false)
        elseif Result.Page.TableType == "TabboxTab" then
            Result.Page:Show()
        end

        local Label
        for _, Descendant in next, Result.Group.Container:GetDescendants() do
            -- Compact widgets show "Text: value"
            if Descendant:IsA("TextLabel") and (Descendant.Text == Result.Text or string.find(Descendant.Text, Result.Text .. ":", 1, true) == 1) then
                Label = Descendant
                break
            end
        end
        if not Label then
            return
        end

        task.wait(0.05) -- the page needs a frame to get its layout
        local Side = Label:FindFirstAncestorWhichIsA("ScrollingFrame")
        if not Side then
            return
        end

        local Y = Label.AbsolutePosition.Y - Side.AbsolutePosition.Y + Side.CanvasPosition.Y - Side.AbsoluteSize.Y / 3
        local MaxY = math.max(Side.CanvasSize.Y.Offset - Side.AbsoluteSize.Y, 0)
        Library:Tween(Side, 0.4, { CanvasPosition = Vector2.new(0, math.clamp(Y, 0, MaxY)) })

        -- Shows in the accent color for a moment
        Library:StopTween(Label, "TextColor3")
        Label.TextColor3 = Library.AccentColor
        task.wait(0.9)
        if Label.Parent and Library.RegistryMap[Label] then
            Library:Tween(Label, 0.5, { TextColor3 = Library[Library.RegistryMap[Label].Properties.TextColor3] })
        end
    end

    local function UpdateSearch()
        SearchResults = {}
        for _, Child in next, SearchList:GetChildren() do
            if Child.Name == "Result" then
                Child:Destroy()
            end
        end

        local Query = string.lower(Trim(SearchInput.Text))
        if Query == "" then
            Library.OpenedFrames[SearchList] = nil
            CloseList(SearchList)
            return
        end

        for _, Tab in next, Window.TabOrder do
            for _, Group in next, Tab.SearchGroups do
                FindElements(Query, Group, Tab, nil, SearchResults)
            end
        end

        local RowHeight, Count = 28 * DPIScale, math.clamp(#SearchResults, 1, 7)
        for Idx = 1, Count do
            local Result = SearchResults[Idx]

            local Row = Library:Create("Frame", {
                Active = true;
                BackgroundColor3 = Library.MainColor;
                BorderSizePixel = 0;
                Name = "Result";
                Position = UDim2.fromOffset(3, 3 + (Idx - 1) * 28);
                Size = UDim2.new(1, -6, 0, 28);
                ZIndex = 21;
                Parent = SearchList;
            })
            Library:AddToRegistry(Row, { BackgroundColor3 = "MainColor"; })
            Library:AddCorner(Row, 0.7)

            local TabWidth = if Result then math.min(Library:GetTextBounds(Result.Tab.Name, Library.Font, 12 * DPIScale) / DPIScale + 2, 90) else 0
            Library:CreateLabel({
                Position = UDim2.fromOffset(8, 0);
                Size = UDim2.new(1, -(24 + TabWidth), 1, 0);
                Text = if Result then Result.Name else "Nothing found";
                TextSize = 14;
                TextTruncate = Enum.TextTruncate.AtEnd;
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 22;
                Parent = Row;
            })
            if not Result then
                continue
            end

            local TabLabel = Library:CreateLabel({
                Position = UDim2.new(1, -(8 + TabWidth), 0, 0);
                Size = UDim2.new(0, TabWidth, 1, 0);
                Text = Result.Tab.Name;
                TextColor3 = Library.SubTextColor;
                TextSize = 12;
                TextTruncate = Enum.TextTruncate.AtEnd;
                TextXAlignment = Enum.TextXAlignment.Right;
                ZIndex = 22;
                Parent = Row;
            })
            Library.RegistryMap[TabLabel].Properties.TextColor3 = "SubTextColor"

            Row.MouseEnter:Connect(function()
                Library:Tween(Row, 0.15, { BackgroundColor3 = Library:GetBetterColor(Library.MainColor, 8) })
            end)
            Row.MouseLeave:Connect(function()
                Library:Tween(Row, 0.15, { BackgroundColor3 = Library.MainColor })
            end)
            Row.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                    task.defer(OpenResult, Result) -- the list must still block what is under it for this click
                end
            end)
        end

        -- On small windows the box can be narrower than its results
        local Width = math.max(SearchBox.AbsoluteSize.X, 220 * DPIScale)
        SearchList.Position = UDim2.fromOffset(
            SearchBox.AbsolutePosition.X + SearchBox.AbsoluteSize.X - Width,
            SearchBox.AbsolutePosition.Y + SearchBox.AbsoluteSize.Y + 5 * DPIScale
        )
        Library.OpenedFrames[SearchList] = true
        OpenList(SearchList, UDim2.fromOffset(Width, Count * RowHeight + 6 * DPIScale))
    end

    SearchInput:GetPropertyChangedSignal("Text"):Connect(UpdateSearch)
    SearchInput.FocusLost:Connect(function(EnterPressed)
        if EnterPressed and SearchResults[1] then
            OpenResult(SearchResults[1])
        end
    end)
    SearchBox:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
        if Library.OpenedFrames[SearchList] then
            SearchList.Position = UDim2.fromOffset(
                SearchBox.AbsolutePosition.X + SearchBox.AbsoluteSize.X - SearchList.Size.X.Offset,
                SearchBox.AbsolutePosition.Y + SearchBox.AbsoluteSize.Y + 5 * DPIScale
            )
        end
    end)
    Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            local IsOpen = SearchList.Visible or (not IsSidebar and SearchBox.Visible)
            if IsOpen and not Library:MouseIsOverFrame(SearchBox, Input) and not Library:MouseIsOverFrame(SearchList, Input) then
                CloseSearch()
            end
        end
    end))

    --// Window buttons \\--
    local RestoreSize

    -- Rolls the window up into its top bar. Only with a sidebar.
    function Window:SetMinimized(Minimized: boolean)
        if not IsSidebar or Minimized == (Window.Minimized == true) then
            return
        end
        Window.Minimized = Minimized

        -- Still set when the window is on its way back to it
        RestoreSize = RestoreSize or Outer.Size

        ProfileFrame.Visible = not Minimized and Window.Profile ~= false
        if Resizer then
            Resizer.Visible = not Minimized
        end
        if not Minimized then
            TabArea.Visible, TabContainer.Visible = true, true
        end
        Library:Tween(Outer, 0.35, { Size = if Minimized then UDim2.new(RestoreSize.X.Scale, RestoreSize.X.Offset, 0, HEADER_HEIGHT * DPIScale) else RestoreSize })

        local function Finish()
            if Window.Minimized ~= Minimized then
                return
            end

            if Minimized then
                TabArea.Visible, TabContainer.Visible = false, false
            else
                RestoreSize = nil
            end
        end
        if Library.AnimationSpeed > 0 then
            task.delay(0.5 / Library.AnimationSpeed, Finish)
        else
            Finish()
        end
    end

    local ShownHint = false
    AddBarButton(1, "x", "X", function()
        if not ShownHint and not Library.IsMobile then
            ShownHint = true
            local Keybind = Library.ToggleKeybind
            Library:Notify("Press " .. (if typeof(Keybind) == "table" and Keybind.Value then tostring(Keybind.Value) else "RightShift") .. " to open the menu again.", 5)
        end
        Library:Toggle(false)
    end)
    if IsSidebar then
        AddBarButton(2, "minus", "-", function()
            Window:SetMinimized(not Window.Minimized)
        end)
    else
        AddBarButton(2, "search", "Find", function()
            task.defer(function() -- after this click is over, or it counts as a click outside
                TabArea.Visible, SearchBox.Visible = false, true
                SearchInput:CaptureFocus()
            end)
        end)
    end

    function Window:SetSubtitle(Subtitle)
        WindowInfo.Subtitle = tostring(Subtitle)
        SubtitleLabel.Text = WindowInfo.Subtitle
        Window:LayoutTitle()
    end

    function Window:SetWindowTitle(Title)
        if typeof(Title) == "string" then
            Window.Title = Title
            WindowLabel.Text = Window.Title
            Window:LayoutTitle()
        end
    end

    function Window:SetBackgroundImage(NewImage)
        if tonumber(NewImage) then
            NewImage = "rbxassetid://" .. NewImage
        end

        assert(typeof(NewImage) == "string", "Image must be a string.")

        local Icon = Library:GetCustomIcon(NewImage)
        if not Icon then
            BackgroundImage.Visible = false
            return
        end
        
        assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

        BackgroundImage.Image = Icon.Url
        BackgroundImage.ImageRectOffset = Icon.ImageRectOffset
        BackgroundImage.ImageRectSize = Icon.ImageRectSize

        BackgroundImage.Visible = true
    end

    function Window:AddDialog(Idx, Info)
        assert(Info.Title, "AddDialog: Missing `Title` string.")
        assert(Info.Description, "AddDialog: Missing `Description` string.")
        Window:SetMinimized(false)

        local DialogFrame
        local DialogOverlay
        local DialogContainer
        local ButtonsHolder
        local FooterButtonsList = {}

        DialogOverlay = Library:Create("TextButton", {
            AutoButtonColor = false,
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            Active = false,
            ZIndex = 9000,
            Visible = true,
            Parent = LibraryMainOuterFrame,
        })
        Library:Tween(DialogOverlay, 0.25, { BackgroundTransparency = 0.5 })

        DialogFrame = Library:Create("TextButton", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Color3.new(0, 0, 0),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(300, 0),
            ZIndex = 9001,
            Visible = true,
            Parent = DialogOverlay,
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = "",
            AutoButtonColor = false,
        })

        local DialogInner = Library:Create("Frame", {
            BackgroundColor3 = Library.CardColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 9002,
            Parent = DialogFrame,
        })

        Library:AddToRegistry(DialogFrame, {
            BackgroundColor3 = "BackgroundColor",
        })

        Library:AddToRegistry(DialogInner, {
            BackgroundColor3 = "CardColor",
            BorderColor3 = "OutlineColor",
        })
        Library:AddCorner(DialogOverlay, 1.6)
        Library:ApplyBorder(DialogInner, DialogFrame, 1.4)

        local InnerContainer = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 9003,
            Parent = DialogInner,
        })
        local DialogScale = Library:Create("UIScale", {
            Scale = 0.9,
            Parent = DialogFrame,
        })
        Library:Tween(DialogScale, 0.3, { Scale = 1 })

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 10),
            PaddingLeft = UDim.new(0, 15),
            PaddingRight = UDim.new(0, 15),
            PaddingTop = UDim.new(0, 15),
            Parent = InnerContainer,
        })
        local _InnerListLayout = Library:Create("UIListLayout", {
            Padding = UDim.new(0, 10),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = InnerContainer,
        })

        local HeaderContainer = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            ZIndex = 9003,
            Parent = InnerContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = HeaderContainer,
        })
        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 5),
            Parent = HeaderContainer,
        })

        local TitleRow = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 20),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            ZIndex = 9003,
            Parent = HeaderContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 6),
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = TitleRow,
        })

        local TitleLabel = Library:CreateLabel({
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = Info.Title or "Dialog",
            Font = Library.FontBold,
            TextSize = 18,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 9003,
            Parent = TitleRow,
            RichText = true,
        })
        if Info.TitleColor then
            TitleLabel.TextColor3 = Info.TitleColor
        else
            Library:AddToRegistry(TitleLabel, { TextColor3 = "FontColor" })
        end

        local DescriptionLabel = Library:CreateLabel({
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = Info.Description or "Description",
            TextSize = 14,
            TextTransparency = Info.DescriptionColor and 0 or 0.2,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            ZIndex = 9003,
            LayoutOrder = 2,
            Parent = HeaderContainer,
            RichText = true,
        })
        if Info.DescriptionColor then
            DescriptionLabel.TextColor3 = Info.DescriptionColor
        else
            Library:AddToRegistry(DescriptionLabel, { TextColor3 = "FontColor" })
        end

        DialogContainer = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 4,
            Visible = false,
            ZIndex = 9003,
            Parent = InnerContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 1),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = DialogContainer,
        })
        
        local _Sep2 = Library:Create("Frame", {
            BackgroundColor3 = Library.OutlineColor,
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 1),
            LayoutOrder = 5,
            ZIndex = 9003,
            Parent = InnerContainer,
        })
        Library:AddToRegistry(_Sep2, {
            BackgroundColor3 = "OutlineColor",
        })

        ButtonsHolder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 6,
            ZIndex = 9002,
            Parent = InnerContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 8),
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Wraps = true,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = ButtonsHolder,
        })
        Library:Create("UIPadding", {
            PaddingTop = UDim.new(0, 0),
            Parent = ButtonsHolder,
        })

        local Dialog = {
            Elements = {},
            Container = DialogContainer,
        }

        function Dialog:Resize()
            local MaxWidth = LibraryMainOuterFrame.AbsoluteSize.X * 0.75
            local MinWidth = 400 * DPIScale

            local TotalButtonWidth = 0
            local ButtonCount = 0
            local HasButtons = false

            for _, BtnWrap in pairs(FooterButtonsList) do
                HasButtons = true
                ButtonCount = ButtonCount + 1
                TotalButtonWidth = TotalButtonWidth + BtnWrap.Container.Size.X.Offset
            end

            local TargetWidth = MinWidth
            if HasButtons then
                local RequiredWidth = TotalButtonWidth + ((ButtonCount - 1) * 8 * DPIScale) + (30 * DPIScale)
                TargetWidth = math.max(MinWidth, math.min(RequiredWidth, MaxWidth))
            end

            local DescY = select(2, Library:GetTextBounds(DescriptionLabel.Text, Library.Font, 14 * DPIScale, TargetWidth - (30 * DPIScale)))
            DescriptionLabel.Size = UDim2.new(1, 0, 0, DescY)

            local HasElements = false
            for _, v in pairs(DialogContainer:GetChildren()) do
                if not v:IsA("UIListLayout") and not v:IsA("UIPadding") then
                    HasElements = true
                    break
                end
            end

            if HasElements then
                for _, v in pairs(DialogContainer:GetDescendants()) do
                    if not v:IsA("GuiObject") then continue end
                    if v:GetAttribute("ZIndexApplied") then continue end
                    
                    v:SetAttribute("ZIndexApplied", true)
                    v.ZIndex = v.ZIndex + 9003
                end
            end

            DialogContainer.Visible = HasElements

            ButtonsHolder.Visible = HasButtons
            _Sep2.Visible = HasButtons

            DialogFrame.Size = UDim2.fromOffset(TargetWidth, 0)
        end

        function Dialog:SetTitle(Title)
            TitleLabel.Text = Title
            Dialog:Resize()
        end

        function Dialog:SetDescription(Description)
            DescriptionLabel.Text = Description
            Dialog:Resize()
        end

        function Dialog:Dismiss()
            Library:Tween(DialogScale, 0.15, { Scale = 0.95 })
            Library:Tween(DialogOverlay, 0.15, { BackgroundTransparency = 1 })
            
            task.delay(0.15, function()
                DialogOverlay:Destroy()
            end)

            if Library.Dialogues then Library.Dialogues[Idx] = nil end
            Library.ActiveDialog = nil
        end

        DialogOverlay.MouseButton1Click:Connect(function()
            if Info.OutsideClickDismiss then
                Dialog:Dismiss()
            end
        end)

        function Dialog:RemoveFooterButton(ButtonIdx)
            if FooterButtonsList[ButtonIdx] then
                FooterButtonsList[ButtonIdx].Container:Destroy()
                FooterButtonsList[ButtonIdx] = nil
            end
        end

        function Dialog:SetButtonDisabled(ButtonIdx, Disabled)
            if FooterButtonsList[ButtonIdx] and type(FooterButtonsList[ButtonIdx].SetDisabled) == "function" then
                FooterButtonsList[ButtonIdx]:SetDisabled(Disabled)
            end
        end

        function Dialog:SetButtonOrder(ButtonIdx, Order)
            if FooterButtonsList[ButtonIdx] and FooterButtonsList[ButtonIdx].Container then
                FooterButtonsList[ButtonIdx].Container.LayoutOrder = Order
            end
        end

        function Dialog:AddFooterButton(ButtonIdx, ButtonInfo)
            Dialog:RemoveFooterButton(ButtonIdx)

            local WaitTime = ButtonInfo.WaitTime or 0
            local Variant = ButtonInfo.Variant or "Primary"

            local BtnInnerColor = Library.MainColor
            local BtnBorderColor = Library.OutlineColor
            local DestructiveColor = Color3.fromRGB(220, 38, 38)

            if Variant == "Primary" then
                BtnBorderColor = Library.AccentColor
            elseif Variant == "Secondary" then
                BtnInnerColor = Library.BackgroundColor
                BtnBorderColor = Library.OutlineColor
            elseif Variant == "Destructive" then
                BtnBorderColor = DestructiveColor
            elseif Variant == "Ghost" then
                BtnBorderColor = Library.MainColor
            end

            local LabelX = select(1, Library:GetTextBounds(ButtonInfo.Title or ButtonIdx, Library.Font, 14 * DPIScale))
            local BtnW = LabelX + (28 * DPIScale)
            local BtnH = CONTROL_HEIGHT * DPIScale

            local ButtonContainer = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderColor3 = Color3.new(0, 0, 0),
                Size = UDim2.fromOffset(BtnW / DPIScale, BtnH / DPIScale),
                LayoutOrder = ButtonInfo.Order or 0,
                ZIndex = 9003,
                Parent = ButtonsHolder,
            })
            Library:AddToRegistry(ButtonContainer, { BorderColor3 = "Black" })

            local TextBtn = Library:Create("TextButton", {
                BackgroundColor3 = BtnInnerColor,
                BorderColor3 = BtnBorderColor,
                BorderMode = Enum.BorderMode.Inset,
                BackgroundTransparency = WaitTime > 0 and 0.5 or 0,
                Size = UDim2.new(1, 0, 1, 0),
                Text = "",
                AutoButtonColor = false,
                ZIndex = 9004,
                Parent = ButtonContainer,
            })

            if Variant == "Primary" then
                Library:AddToRegistry(TextBtn, { BackgroundColor3 = "MainColor", BorderColor3 = "AccentColor" })
            elseif Variant == "Secondary" then
                Library:AddToRegistry(TextBtn, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })
            elseif Variant == "Ghost" then
                Library:AddToRegistry(TextBtn, { BackgroundColor3 = "MainColor", BorderColor3 = "MainColor" })
            end

            Library:Create("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 232, 232)),
                }),
                Rotation = 90,
                Parent = TextBtn,
            })

            Library:ApplyBorder(TextBtn, ButtonContainer)

            local HighlightBorderColor = Variant == "Destructive" and DestructiveColor or Library.AccentColor
            ButtonContainer.MouseEnter:Connect(function()
                ButtonContainer.BorderColor3 = HighlightBorderColor
            end)
            ButtonContainer.MouseLeave:Connect(function()
                ButtonContainer.BorderColor3 = Color3.new(0, 0, 0)
            end)

            local TextColor = Library.FontColor
            if Variant == "Destructive" then
                TextColor = Color3.new(1, 1, 1)
            end

            local BtnLabel = Library:CreateLabel({
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = ButtonInfo.Title or ButtonIdx,
                TextColor3 = TextColor,
                TextTransparency = WaitTime > 0 and 0.5 or 0,
                TextSize = 14 * DPIScale,
                ZIndex = 9005,
                Parent = TextBtn,
            })

            if Variant ~= "Destructive" then
                Library:AddToRegistry(BtnLabel, { TextColor3 = "FontColor" })
            end

            local ProgressBar
            if WaitTime > 0 then
                ProgressBar = Library:Create("Frame", {
                    BackgroundColor3 = Library.AccentColor,
                    BorderSizePixel = 0,
                    Position = UDim2.new(0, 0, 1, -2),
                    Size = UDim2.new(0, 0, 0, 2),
                    ZIndex = 2,
                    Parent = TextBtn,
                })
                Library:AddToRegistry(ProgressBar, { BackgroundColor3 = "AccentColor" })
            end

            local IsActive = WaitTime <= 0

            local ButtonWrap = {
                Container = ButtonContainer,
                SetDisabled = function(self, Disabled)
                    IsActive = not Disabled
                    if Disabled then
                        Library:Tween(TextBtn, 0.2, { BackgroundTransparency = 0.5 })
                        Library:Tween(BtnLabel, 0.2, { TextTransparency = 0.5 })
                    else
                        Library:Tween(TextBtn, 0.2, { BackgroundTransparency = 0 })
                        Library:Tween(BtnLabel, 0.2, { TextTransparency = 0 })
                    end
                end
            }

            TextBtn.MouseButton1Click:Connect(function()
                if not IsActive then return end

                if ButtonInfo.Callback then
                    ButtonInfo.Callback(Dialog)
                end

                if Info.AutoDismiss ~= false then
                    Dialog:Dismiss()
                end
            end)

            if WaitTime > 0 then
                TweenService:Create(ProgressBar, TweenInfo.new(WaitTime, Enum.EasingStyle.Linear), {
                    Size = UDim2.new(1, 0, 0, 2)
                }):Play()
                
                task.delay(WaitTime, function()
                    ButtonWrap:SetDisabled(false)

                    if ProgressBar then
                        TweenService:Create(ProgressBar, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                            BackgroundTransparency = 1
                        }):Play()
                    end
                end)
            end

            FooterButtonsList[ButtonIdx] = ButtonWrap
        end

        if Info.FooterButtons then
            for BIdx, BInfo in pairs(Info.FooterButtons) do
                if type(BIdx) == "number" and BInfo.Id then BIdx = BInfo.Id end
                Dialog:AddFooterButton(BIdx, BInfo)
            end
        end

        setmetatable(Dialog, BaseGroupbox)

        Library.Dialogues[Idx] = Dialog
        Library.ActiveDialog = Dialog

        Dialog:Resize()

        return Dialog
    end

    function Window:AddTab(Name, Icon)
        local Tab = {
            Groupboxes = {};
            Tabboxes = {};
            DependencyGroupboxes = {};
            SearchGroups = {}; -- every box with elements
            WarningBox = {
                Bottom = false,
                IsNormal = false,
                LockSize = false,
                Visible = false,
                Title = "WARNING",
                Text = ""
            };
            OriginalName = Name; 
            Name = Name;
            TableType = "Tab";
        }

        local TabIcon = Icon and Library:GetCustomIcon(Icon)
        local Edge = if IsSidebar then 12 elseif TabIcon then 8 else 14
        local TextX = if TabIcon then Edge + (if IsSidebar then 26 else 21) else Edge

        local function GetTabButtonSize()
            if IsSidebar then
                return UDim2.new(1, 0, 0, 30 * DPIScale)
            end

            local Width = Library:GetTextBounds(Tab.Name, Library.Font, 15 * DPIScale)
            return UDim2.new(0, Width + (TextX + Edge) * DPIScale, 1, 0)
        end

        local TabButton = Library:Create("Frame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            ZIndex = 1;
            Parent = TabList;
        })
        TabButton.Size = GetTabButtonSize()
        Tab.Button = TabButton

        local TabButtonLabel = Library:CreateLabel({
            Position = UDim2.new(0, TextX, 0, 0);
            Size = UDim2.new(1, -(TextX + (IsSidebar and 8 or 0)), 1, 0);
            Text = Tab.Name;
            TextSize = 15;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextTruncate = Enum.TextTruncate.AtEnd;
            ZIndex = 1;
            Parent = TabButton;
        })

        local TabButtonIcon
        if TabIcon then
            TabButtonIcon = Library:Create("ImageLabel", {
                AnchorPoint = Vector2.new(0, 0.5);
                BackgroundTransparency = 1;
                Position = UDim2.new(0, Edge, 0.5, 0);
                Size = UDim2.fromOffset(16, 16);
                Image = TabIcon.Url;
                ImageColor3 = Library.SubTextColor;
                ImageRectOffset = TabIcon.ImageRectOffset;
                ImageRectSize = TabIcon.ImageRectSize;
                ZIndex = 1;
                Parent = TabButton;
            })
            Library:AddToRegistry(TabButtonIcon, { ImageColor3 = "SubTextColor"; })
        end

        local Active, Hovering = false, false

        local function UpdateButton()
            local Color = if Active then "AccentColor" elseif Hovering then "FontColor" else "SubTextColor"

            Library.RegistryMap[TabButtonLabel].Properties.TextColor3 = Color
            Library:Tween(TabButtonLabel, 0.25, { TextColor3 = Library[Color] })
            if TabButtonIcon then
                Library.RegistryMap[TabButtonIcon].Properties.ImageColor3 = Color
                Library:Tween(TabButtonIcon, 0.25, { ImageColor3 = Library[Color] })
            end
        end

        UpdateButton()

        local function SetActive(NewActive)
            Active = NewActive
            UpdateButton()

            if Active then
                MoveTabBlock(TabButton)
            end
        end

        TabButton.MouseEnter:Connect(function()
            Hovering = not Library.ActiveDialog
            UpdateButton()
        end)
        TabButton.MouseLeave:Connect(function()
            Hovering = false
            UpdateButton()
        end)

        -- Buttons get their place a frame after they are made, and move when tabs are renamed or reordered
        for _, Property in next, { "AbsolutePosition", "AbsoluteSize" } do
            TabButton:GetPropertyChangedSignal(Property):Connect(function()
                if Active then
                    MoveTabBlock(TabButton)
                end
            end)
        end

        local TabFrame = Library:Create("Frame", {
            Name = "TabFrame",
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            Visible = false;
            ZIndex = 2;
            Parent = TabContainer;
        })

        local TopBarLabelStroke
        local TopBarHighlight
        local TopBar, TopBarInner, TopBarLabel, TopBarTextLabel, TopBarScrollingFrame
do
            TopBar = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.fromRGB(248, 51, 51);
                BorderMode = Enum.BorderMode.Inset;
                Position = UDim2.new(0, 7, 0, 7);
                Size = UDim2.new(1, -13, 0, 0);
                ZIndex = 2;
                Parent = TabFrame;
                Visible = false;
            })

            TopBarInner = Library:Create("Frame", {
                BackgroundColor3 = Color3.fromRGB(46, 20, 22);
                BorderColor3 = Color3.fromRGB(120, 42, 44);
                -- BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = TopBar;
            })

            Library:ApplyBorder(TopBarInner)
            TopBar.BackgroundTransparency = 1
            TopBar.BorderSizePixel = 0

            TopBarHighlight = Library:Create("Frame", {
                BackgroundColor3 = Color3.fromRGB(255, 75, 75);
                BorderSizePixel = 0;
                Position = UDim2.new(0, 8, 0, 8);
                Size = UDim2.new(0, 3, 1, -16);
                ZIndex = 5;
                Parent = TopBarInner;
            })

            TopBarScrollingFrame = Library:Create("ScrollingFrame", {
                BackgroundTransparency = 1;
                BorderSizePixel = 0;
                Position = UDim2.new(0, 14, 0, 2);
                Size = UDim2.new(1, -20, 1, -4);
                CanvasSize = UDim2.new(0, 0, 0, 0);
                AutomaticCanvasSize = Enum.AutomaticSize.Y;
                ScrollBarThickness = 3;
                ZIndex = 5;
                Parent = TopBarInner;
            })

            TopBarLabel = Library:Create("TextLabel", {
                BackgroundTransparency = 1;
                Font = Library.FontBold;
                RichText = true;

                Size = UDim2.new(1, 0, 0, 18);
                Position = UDim2.new(0, 4, 0, 2);
                TextSize = 14;
                Text = "Text";
                TextXAlignment = Enum.TextXAlignment.Left;
                TextColor3 = Color3.fromRGB(255, 120, 120);
                ZIndex = 5;
                Parent = TopBarScrollingFrame;
            })

            TopBarLabelStroke = Library:ApplyTextStroke(TopBarLabel)
            TopBarLabelStroke.Color = Color3.fromRGB(174, 3, 3)

            TopBarTextLabel = Library:CreateLabel({
                RichText = true;
                Position = UDim2.new(0, 4, 0, 20);
                Size = UDim2.new(1, 0, 0, 14);
                TextSize = 14;
                Text = "Text";
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Top;
                ZIndex = 5;
                Parent = TopBarScrollingFrame;
            })
            
            Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 0, 5);
                Visible = true;
                ZIndex = 1;
                Parent = TopBarInner;
            })
        end
        
        local LeftSide = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 7, 0, 7);
            Size = UDim2.new(0.5, -10, 1, -14);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = "";
            TopImage = "";
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        })

        local RightSide = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0.5, 5, 0, 7);
            Size = UDim2.new(0.5, -10, 1, -14);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = "";
            TopImage = "";
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        })

        Tab.LeftSideFrame = LeftSide
        Tab.RightSideFrame = RightSide

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = LeftSide;
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = RightSide;
        })

        if Library.IsMobile then
            local SidesValues = {
                ["Left"] = tick(),
                ["Right"] = tick(),
            }

            LeftSide:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                Library.CanDrag = false

                local ChangeTick = tick()
                SidesValues.Left = ChangeTick
                task.wait(0.15)

                if SidesValues.Left == ChangeTick then
                    Library.CanDrag = true
                end
            end)

            RightSide:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                Library.CanDrag = false

                local ChangeTick = tick()
                SidesValues.Right = ChangeTick
                task.wait(0.15)
                
                if SidesValues.Right == ChangeTick then
                    Library.CanDrag = true
                end
            end)
        end

        for _, Side in next, { LeftSide, RightSide } do
            Side:WaitForChild("UIListLayout"):GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                Side.CanvasSize = UDim2.fromOffset(0, Side.UIListLayout.AbsoluteContentSize.Y)
            end)
        end

        function Tab:Resize()
            if TopBar.Visible == true then
                local MaximumSize = math.floor(TabFrame.AbsoluteSize.Y / 3.25)
                local Size = 32 + select(2, Library:GetTextBounds(TopBarTextLabel.Text, Library.Font, 14 * DPIScale, Vector2.new(TopBarTextLabel.AbsoluteSize.X, math.huge)))

                if Tab.WarningBox.LockSize == true and Size >= MaximumSize then 
                    Size = MaximumSize
                end

                if Tab.WarningBox.Bottom == true then
                    TopBar.Position = UDim2.new(0, 7, 1, -(Size + 7))
                else
                    TopBar.Position = UDim2.new(0, 7, 0, 7)
                end

                TopBar.Size = UDim2.new(1, -13, 0, Size)
                Size = Size + 10
                
                if TopBar.Position.Y.Offset > 0 then
                    LeftSide.Position = UDim2.new(0, 7, 0, 7 + Size)
                    LeftSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
            
                    RightSide.Position = UDim2.new(0.5, 5, 0, 7 + Size)
                    RightSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
                else
                    LeftSide.Position = UDim2.new(0, 7, 0, 7)
                    LeftSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
            
                    RightSide.Position = UDim2.new(0.5, 5, 0, 7)
                    RightSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
                end
            else
                LeftSide.Position = UDim2.new(0, 7, 0, 7)
                LeftSide.Size = UDim2.new(0.5, -10, 1, -14)
        
                RightSide.Position = UDim2.new(0.5, 5, 0, 7)
                RightSide.Size = UDim2.new(0.5, -10, 1, -14)
            end
        end

        function Tab:UpdateWarningBox(Info)
            if typeof(Info.Bottom) == "boolean"     then Tab.WarningBox.Bottom      = Info.Bottom end
            if typeof(Info.IsNormal) == "boolean"   then Tab.WarningBox.IsNormal      = Info.IsNormal end
            if typeof(Info.LockSize) == "boolean"   then Tab.WarningBox.LockSize    = Info.LockSize end
            if typeof(Info.Visible) == "boolean"    then Tab.WarningBox.Visible     = Info.Visible end
            if typeof(Info.Title) == "string"       then Tab.WarningBox.Title       = Info.Title end
            if typeof(Info.Text) == "string"        then Tab.WarningBox.Text        = Info.Text end

            TopBar.Visible = Tab.WarningBox.Visible
            TopBarLabel.Text = Tab.WarningBox.Title
            TopBarTextLabel.Text = Tab.WarningBox.Text
            if TopBar.Visible then Tab:Resize()
end

            TopBarInner.BorderColor3 = Tab.WarningBox.IsNormal == true and Library.OutlineColor or Color3.fromRGB(120, 42, 44)
            TopBarInner.BackgroundColor3 = Tab.WarningBox.IsNormal == true and Library.CardColor or Color3.fromRGB(46, 20, 22)
            TopBarHighlight.BackgroundColor3 = Tab.WarningBox.IsNormal == true and Library.AccentColor or Color3.fromRGB(255, 75, 75)
             
            TopBarLabel.TextColor3 = Tab.WarningBox.IsNormal == true and Library.FontColor or Color3.fromRGB(255, 120, 120)
            TopBarLabelStroke.Color = Tab.WarningBox.IsNormal == true and Library.Black or Color3.fromRGB(174, 3, 3)

            if not Library.RegistryMap[TopBarInner] then Library:AddToRegistry(TopBarInner, {}) end
            if not Library.RegistryMap[TopBarHighlight] then Library:AddToRegistry(TopBarHighlight, {}) end
            if not Library.RegistryMap[TopBarLabel] then Library:AddToRegistry(TopBarLabel, {}) end
            if not Library.RegistryMap[TopBarLabelStroke] then Library:AddToRegistry(TopBarLabelStroke, {}) end

            Library.RegistryMap[TopBarInner].Properties.BorderColor3 = Tab.WarningBox.IsNormal == true and "OutlineColor" or nil
            Library.RegistryMap[TopBarInner].Properties.BackgroundColor3 = Tab.WarningBox.IsNormal == true and "CardColor" or nil
            Library.RegistryMap[TopBarHighlight].Properties.BackgroundColor3 = Tab.WarningBox.IsNormal == true and "AccentColor" or nil

            Library.RegistryMap[TopBarLabel].Properties.TextColor3 = Tab.WarningBox.IsNormal == true and "FontColor" or nil
            Library.RegistryMap[TopBarLabelStroke].Properties.Color = Tab.WarningBox.IsNormal == true and "Black" or nil
        end

        function Tab:ShowTab()
            -- The page comes in from the side its tab is on
            local Last = Window.Tabs[Library.ActiveTab]
            local Offset = 0
            if Last and Last ~= Tab then
                local Difference = TabButton.AbsolutePosition - Last.Button.AbsolutePosition
                Offset = math.sign(IsSidebar and Difference.Y or Difference.X) * 24 * DPIScale
            end

            Library.ActiveTab = Name
            Window:SetMinimized(false)
            if PageLabel.Text ~= Tab.Name then
                PageLabel.Text = Tab.Name
                Window:LayoutTitle()
                Library:Tween(PageLabel, 0.4, { Position = PageLabel.Position }, { Position = PageLabel.Position + UDim2.fromOffset(0, math.sign(Offset) * 10) })
            end
            for _, OtherTab in next, Window.Tabs do
                if OtherTab ~= Tab then
                    OtherTab:HideTab()
                end
            end

            SetActive(true)
            TabFrame.Visible = true
            if Offset ~= 0 then
                Library:Tween(TabFrame, 0.4, { Position = UDim2.new() }, {
                    Position = if IsSidebar then UDim2.fromOffset(0, Offset) else UDim2.fromOffset(Offset, 0);
                })
            end

            Tab:Resize()
        end
        Tab.Show = Tab.ShowTab

        function Tab:HideTab()
            SetActive(false)
            TabFrame.Visible = false
        end
        Tab.Hide = Tab.HideTab

        function Tab:SetLayoutOrder(Position)
            TabButton.LayoutOrder = Position
            TabListLayout:ApplyLayout()
        end

        function Tab:GetSides()
            return { ["Left"] = LeftSide, ["Right"] = RightSide }
        end

        function Tab:SetName(Name)
            if typeof(Name) == "string" then
                Tab.Name = Name

                TabButton.Size = GetTabButtonSize()
                TabButtonLabel.Text = Tab.Name
                if Active then
                    PageLabel.Text = Tab.Name
                end
            end
        end

        function Tab:AddGroupbox(Info)
            local Groupbox = {
                Elements = {};
                Side = Info.Side;
                Tab = Tab;
                TableType = "Groupbox";
                Collapsed = false;
            }

            local BoxOuter, BoxInner = CreateCard(Info.Side == 1 and LeftSide or RightSide)

            local Header = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 0, 36);
                ZIndex = 5;
                Parent = BoxInner;
            })

            local Icon = Info.Icon and Library:GetCustomIcon(Info.Icon)
            if Icon then
                local IconLabel = Library:Create("ImageLabel", {
                    AnchorPoint = Vector2.new(0, 0.5);
                    BackgroundTransparency = 1;
                    Position = UDim2.new(0, 12, 0.5, 0);
                    Size = UDim2.fromOffset(14, 14);
                    Image = Icon.Url;
                    ImageColor3 = Library.AccentColor;
                    ImageRectOffset = Icon.ImageRectOffset;
                    ImageRectSize = Icon.ImageRectSize;
                    ZIndex = 5;
                    Parent = Header;
                })
                Library:AddToRegistry(IconLabel, { ImageColor3 = "AccentColor"; })
            end

            Library:CreateLabel({
                Size = UDim2.new(1, Icon and -56 or -36, 1, 0);
                Position = UDim2.new(0, Icon and 32 or 12, 0, 0);
                Font = Library.FontBold;
                TextSize = 14;
                Text = Info.Name;
                TextXAlignment = Enum.TextXAlignment.Left;
                TextTruncate = Enum.TextTruncate.AtEnd;
                ZIndex = 5;
                Parent = Header;
            })

            local Arrow = Library:Create("ImageLabel", {
                AnchorPoint = Vector2.new(0, 0.5);
                BackgroundTransparency = 1;
                Position = UDim2.new(1, -22, 0.5, 0);
                Size = UDim2.fromOffset(9, 9);
                Image = CustomImageManager.GetAsset("DropdownArrow");
                ImageColor3 = Library.SubTextColor;
                ZIndex = 5;
                Parent = Header;
            })
            Library:AddToRegistry(Arrow, { ImageColor3 = "SubTextColor"; })

            local Container = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 12, 0, 36);
                Size = UDim2.new(1, -20, 1, -36);
                ZIndex = 1;
                Parent = BoxInner;
            })

            Library:Create("UIListLayout", {
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = Container;
            })

            function Groupbox:Resize()
                local Height = 38 * DPIScale + (if Groupbox.Collapsed then 0 else GetContentHeight(Container) + 6 * DPIScale)
                SetBoxHeight(BoxOuter, BoxInner, Height, function()
                    Container.Visible = not Groupbox.Collapsed
                end)
            end

            function Groupbox:SetCollapsed(Collapsed: boolean)
                Groupbox.Collapsed = Collapsed
                if not Collapsed then
                    Container.Visible = true
                end

                Library:Tween(Arrow, 0.35, { Rotation = Collapsed and -90 or 0 })
                Groupbox:Resize()
            end

            Header.InputBegan:Connect(function(Input)
                if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                    Groupbox:SetCollapsed(not Groupbox.Collapsed)
                end
            end)

            Groupbox.Container = Container
            setmetatable(Groupbox, BaseGroupbox)

            Groupbox:AddBlank(1)
            Groupbox:Resize()

            Tab.Groupboxes[Info.Name] = Groupbox
            table.insert(Tab.SearchGroups, Groupbox)

            return Groupbox
        end

        function Tab:AddLeftGroupbox(Name, Icon)
            return Tab:AddGroupbox({ Side = 1; Name = Name; Icon = Icon; })
        end

        function Tab:AddRightGroupbox(Name, Icon)
            return Tab:AddGroupbox({ Side = 2; Name = Name; Icon = Icon; })
        end

        function Tab:AddTabbox(Info)
            local Tabbox = {
                Tabs = {};
            }

            local BoxOuter, BoxInner = CreateCard(Info.Side == 1 and LeftSide or RightSide)

            local TabboxButtons = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 8, 0, 8);
                Size = UDim2.new(1, -16, 0, 26);
                ZIndex = 5;
                Parent = BoxInner;
            })

            Library:Create("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Left;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TabboxButtons;
            })

            function Tabbox:AddTab(Name)
                local SearchGroups = Tab.SearchGroups
                local Tab = {
                    Elements = {};
                    Container = nil;
                    TableType = "TabboxTab";
                }

                local Button = Library:Create("Frame", {
                    BackgroundColor3 = Library.BackgroundColor;
                    BorderSizePixel = 0;
                    Size = UDim2.new(0.5, 0, 1, 0);
                    ZIndex = 6;
                    Parent = TabboxButtons;
                })
                Library:AddCorner(Button)

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = "BackgroundColor";
                })

                local ButtonLabel = Library:CreateLabel({
                    Size = UDim2.new(1, 0, 1, 0);
                    TextSize = 14;
                    Text = Name;
                    TextXAlignment = Enum.TextXAlignment.Center;
                    ZIndex = 7;
                    Parent = Button;
                    RichText = true;
                })

                local function SetActive(Active)
                    local TextColor = Active and "FontColor" or "SubTextColor"

                    Library:SetFadeProperty(Button, "BackgroundTransparency", Active and 0 or 1)
                    Library.RegistryMap[ButtonLabel].Properties.TextColor3 = TextColor
                    Library:Tween(ButtonLabel, 0.2, { TextColor3 = Library[TextColor] })
                end
                SetActive(false)

                local Container = Library:Create("Frame", {
                    BackgroundTransparency = 1;
                    Position = UDim2.new(0, 12, 0, 42);
                    Size = UDim2.new(1, -20, 1, -42);
                    ZIndex = 1;
                    Visible = false;
                    Parent = BoxInner;
                })

                Library:Create("UIListLayout", {
                    FillDirection = Enum.FillDirection.Vertical;
                    SortOrder = Enum.SortOrder.LayoutOrder;
                    Parent = Container;
                })

                function Tab:Show()
                    for _, Tab in next, Tabbox.Tabs do
                        Tab:Hide()
                    end

                    Container.Visible = true
                    SetActive(true)

                    Tab:Resize()
                end

                function Tab:Hide()
                    Container.Visible = false
                    SetActive(false)
                end

                function Tab:Resize()
                    local TabCount = 0

                    for _, Tab in next, Tabbox.Tabs do
                        TabCount = TabCount + 1
                    end

                    for _, Button in next, TabboxButtons:GetChildren() do
                        if not Button:IsA("UIListLayout") then
                            Button.Size = UDim2.new(1 / TabCount, 0, 1, 0)
                        end
                    end

                    if (not Container.Visible) then
                        return
                    end

                    SetBoxHeight(BoxOuter, BoxInner, 48 * DPIScale + GetContentHeight(Container))
                end

                Button.InputBegan:Connect(function(Input)
                    if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                        Tab:Show()
                        Tab:Resize()
                    end
                end)

                Tab.Container = Container
                Tabbox.Tabs[Name] = Tab
                table.insert(SearchGroups, Tab)

                setmetatable(Tab, BaseGroupbox)

                Tab:AddBlank(3)
                Tab:Resize()

                -- Show first tab (number is 2 cus of the UIListLayout that also sits in that instance)
                if #TabboxButtons:GetChildren() == 2 then
                    Tab:Show()
                end

                return Tab
            end

            Tab.Tabboxes[Info.Name or ""] = Tabbox

            return Tabbox
        end

        function Tab:AddLeftTabbox(Name)
            return Tab:AddTabbox({ Name = Name, Side = 1; })
        end

        function Tab:AddRightTabbox(Name)
            return Tab:AddTabbox({ Name = Name, Side = 2; })
        end

        TabButton.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                Tab:ShowTab()
            end
        end)

        TopBar:GetPropertyChangedSignal("Visible"):Connect(function()
            Tab:Resize()
        end)

        -- This was the first tab added, so we show it by default.
        Library.TotalTabs = Library.TotalTabs + 1
        if Library.TotalTabs == 1 then
            Tab:ShowTab()
        end

        Window.Tabs[Name] = Tab
        table.insert(Window.TabOrder, Tab)
        return Tab
    end

    local Toggled = false
    local Fading = false
    
    function Window:Toggle(Toggling)
        if typeof(Toggling) == "boolean" and Toggling == Toggled then return end
        if Fading then return end

        local FadeTime = if Library.AnimationSpeed > 0 then WindowInfo.MenuFadeTime else 0
        Fading = true
        Toggled = (not Toggled)

        Library.Toggled = Toggled
        if WindowInfo.UnlockMouseWhileOpen then
            ModalElement.Modal = Library.Toggled
        end

        if Toggled then
            -- A bit scuffed, but if we're going from not toggled -> toggled we want to show the frame immediately so that the fade is visible.
            Outer.Visible = true
            Library:Tween(Inner, 0.4, { Position = UDim2.new() }, { Position = UDim2.fromOffset(0, 16 * DPIScale) })

            if DrawingLib.drawing_replaced ~= true and IsBadDrawingLib ~= true then
                IsBadDrawingLib = not (pcall(function()
                    local Cursor = DrawingLib.new("Triangle")
                    Cursor.Thickness = 1
                    Cursor.Filled = true
                    Cursor.Visible = Library.ShowCustomCursor

                    local CursorOutline = DrawingLib.new("Triangle")
                    CursorOutline.Thickness = 1
                    CursorOutline.Filled = false
                    CursorOutline.Color = Color3.new(0, 0, 0)
                    CursorOutline.Visible = Library.ShowCustomCursor
                    
                    local OldMouseIconState = InputService.MouseIconEnabled
                    local ShowCursorBinding = Library.ShowCursorBinding
                    pcall(function() RunService:UnbindFromRenderStep(ShowCursorBinding) end)
                    RunService:BindToRenderStep(ShowCursorBinding, Enum.RenderPriority.Camera.Value - 1, function()
                        InputService.MouseIconEnabled = not Library.ShowCustomCursor
                        local mPos = InputService:GetMouseLocation()
                        local X, Y = mPos.X, mPos.Y
                        Cursor.Color = Library.AccentColor
                        Cursor.PointA = Vector2.new(X, Y)
                        Cursor.PointB = Vector2.new(X + 16, Y + 6)
                        Cursor.PointC = Vector2.new(X + 6, Y + 16)
                        Cursor.Visible = Library.ShowCustomCursor
                        CursorOutline.PointA = Cursor.PointA
                        CursorOutline.PointB = Cursor.PointB
                        CursorOutline.PointC = Cursor.PointC
                        CursorOutline.Visible = Library.ShowCustomCursor

                        if not Toggled or (not ScreenGui or not ScreenGui.Parent) then
                            InputService.MouseIconEnabled = OldMouseIconState
                            if Cursor then Cursor:Destroy() end
                            if CursorOutline then CursorOutline:Destroy() end
                            RunService:UnbindFromRenderStep(ShowCursorBinding)
                        end
                    end)
                end))
            end
        end

        if not Toggled then
            CloseSearch()
            Library:Tween(Inner, 0.3, { Position = UDim2.fromOffset(0, 10 * DPIScale) })
        end

        for _, Option in Options do
            task.spawn(function()
                if Option.Type == "Dropdown" then
                    Option:CloseDropdown()

                elseif Option.Type == "KeyPicker" then
                    Option:SetModePickerVisibility(false)

                elseif Option.Type == "ColorPicker" then
                    Option.ContextMenu:Hide()
                    Option:Hide()
                end
            end)
        end

        for _, Desc in next, Outer:GetDescendants() do
            local Properties = {}

            if Desc:IsA("ImageLabel") then
                table.insert(Properties, "ImageTransparency")
                table.insert(Properties, "BackgroundTransparency")

            elseif Desc:IsA("TextLabel") or Desc:IsA("TextBox") then
                table.insert(Properties, "TextTransparency")

            elseif Desc:IsA("Frame") or Desc:IsA("ScrollingFrame") then
                table.insert(Properties, "BackgroundTransparency")
                
            elseif Desc:IsA("UIStroke") then
                table.insert(Properties, "Transparency")
            end

            local Cache = TransparencyCache[Desc]

            if (not Cache) then
                Cache = {}
                TransparencyCache[Desc] = Cache
            end

            for _, Prop in next, Properties do
                -- Closing: remember how things look now, they may have changed since the menu opened
                if not Cache[Prop] or not Toggled then
                    Cache[Prop] = Desc[Prop]
                end

                if Cache[Prop] == 1 then
                    continue
                end

                TweenService:Create(Desc, TweenInfo.new(FadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { [Prop] = Toggled and Cache[Prop] or 1 }):Play()
            end
        end

        task.wait(FadeTime)
        Outer.Visible = Toggled
        Fading = false
    end

    function Library:Toggle(Toggling)
        return Window:Toggle(Toggling)
    end

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input, Processed) -- :sob:
        if Library.Unloaded then
            return
        end
        
        if typeof(Library.ToggleKeybind) == "table" and Library.ToggleKeybind.Type == "KeyPicker" then
            if Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode.Name == Library.ToggleKeybind.Value then
                task.spawn(Library.Toggle)
            end

        elseif Input.KeyCode == Enum.KeyCode.RightControl or (Input.KeyCode == Enum.KeyCode.RightShift and (not Processed)) then
            task.spawn(Library.Toggle)
        end
    end))

    if Library.IsMobile then
        local ToggleUIOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0.008, 0, 0.018, 0);
            Size = UDim2.new(0, 77, 0, 30);
            ZIndex = 200;
            Visible = true;
            Parent = ScreenGui;
        })
    
        local ToggleUIInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 201;
            Parent = ToggleUIOuter;
        })
    
        Library:AddToRegistry(ToggleUIInner, {
            BorderColor3 = "OutlineColor";
        })
        Library:ApplyBorder(ToggleUIInner, ToggleUIOuter)
    
        local ToggleUIInnerFrame = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Position = UDim2.new(0, 1, 0, 1);
            Size = UDim2.new(1, -2, 1, -2);
            ZIndex = 202;
            Parent = ToggleUIInner;
        })
        Library:AddCorner(ToggleUIInnerFrame)
    
        local ToggleUIGradient = Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
            Rotation = -90;
            Parent = ToggleUIInnerFrame;
        })
    
        Library:AddToRegistry(ToggleUIGradient, {
            Color = function()
                return ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                    ColorSequenceKeypoint.new(1, Library.MainColor),
                })
            end
        })
    
        local ToggleUIButton = Library:Create("TextButton", {
            Size = UDim2.fromScale(1, 1);
            BackgroundTransparency = 1;
            Font = Library.Font;
            Text = "Toggle UI";
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextXAlignment = Enum.TextXAlignment.Center;
            ZIndex = 203;
            Parent = ToggleUIInnerFrame;
        })
    
        Library:MakeDraggableUsingParent(ToggleUIButton, ToggleUIOuter)

        ToggleUIButton.MouseButton1Down:Connect(function()
            Library:Toggle()
        end)

        -- Lock
        local LockUIOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0.008, 0, 0.075, 0);
            Size = UDim2.new(0, 77, 0, 30);
            ZIndex = 200;
            Visible = true;
            Parent = ScreenGui;
        })
    
        local LockUIInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 201;
            Parent = LockUIOuter;
        })
    
        Library:AddToRegistry(LockUIInner, {
            BorderColor3 = "OutlineColor";
        })
        Library:ApplyBorder(LockUIInner, LockUIOuter)
    
        local LockUIInnerFrame = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Position = UDim2.new(0, 1, 0, 1);
            Size = UDim2.new(1, -2, 1, -2);
            ZIndex = 202;
            Parent = LockUIInner;
        })
        Library:AddCorner(LockUIInnerFrame)
    
        local LockUIGradient = Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
            Rotation = -90;
            Parent = LockUIInnerFrame;
        })
    
        Library:AddToRegistry(LockUIGradient, {
            Color = function()
                return ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                    ColorSequenceKeypoint.new(1, Library.MainColor),
                })
            end
        })
    
        local LockUIButton = Library:Create("TextButton", {
            Size = UDim2.fromScale(1, 1);
            BackgroundTransparency = 1;
            Font = Library.Font;
            Text = "Lock UI";
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextXAlignment = Enum.TextXAlignment.Center;
            ZIndex = 203;
            Parent = LockUIInnerFrame;
        })
    
        Library:MakeDraggableUsingParent(LockUIButton, LockUIOuter)
        
        LockUIButton.MouseButton1Down:Connect(function()
            Library.CantDragForced = not Library.CantDragForced
            LockUIButton.Text = Library.CantDragForced and "Unlock UI" or "Lock UI"
        end)
    end

    Window:SetBackgroundImage(WindowInfo.BackgroundImage or "")
    if WindowInfo.AutoShow then task.spawn(Library.Toggle) end

    Window.Holder = Outer
    Library.Window = Window

    return Window
end

local function OnPlayerChange()
    if Library.Unloaded then
        return
    end

    local PlayerList, ExcludedPlayerList = GetPlayers(false, true), GetPlayers(true, true)
    local StringPlayerList, StringExcludedPlayerList = GetPlayers(false, false), GetPlayers(true, false)

    for _, Value in next, Options do
        if Value.SetValues and Value.Type == "Dropdown" and Value.SpecialType == "Player" then
            Value:SetValues(
                if Value.ReturnInstanceInstead then
                    (if Value.ExcludeLocalPlayer then ExcludedPlayerList else PlayerList)
                else
                    (if Value.ExcludeLocalPlayer then StringExcludedPlayerList else StringPlayerList)
            )
        end
    end
end

local function OnTeamChange()
    if Library.Unloaded then
        return
    end
    
    local TeamList = GetTeams(false)
    local StringTeamList = GetTeams(true)

    for _, Value in next, Options do
        if Value.SetValues and Value.Type == "Dropdown" and Value.SpecialType == "Team" then
            Value:SetValues(if Value.ReturnInstanceInstead then TeamList else StringTeamList)
        end
    end
end

Library:GiveSignal(Players.PlayerAdded:Connect(OnPlayerChange))
Library:GiveSignal(Players.PlayerRemoving:Connect(OnPlayerChange))

Library:GiveSignal(Teams.ChildAdded:Connect(OnTeamChange))
Library:GiveSignal(Teams.ChildRemoved:Connect(OnTeamChange))

--// Rainbow Handler \\--
local RainbowStep = 0
local Hue = 0

Library:GiveSignal(RunService.RenderStepped:Connect(function(Delta)
    if Library.Unloaded then
        return
    end

    RainbowStep = RainbowStep + Delta
    if RainbowStep >= (1 / 60) then
        RainbowStep = 0

        Hue = Hue + (1 / 400)

        if Hue > 1 then
            Hue = 0
        end

        Library.CurrentRainbowHue = Hue
        Library.CurrentRainbowColor = Color3.fromHSV(Hue, 0.8, 1)
    end
end))

----
getgenv().Linoria = Library
if getgenv().skip_getgenv_linoria ~= true then getgenv().Library = Library end
return Library
end

__modules["ThemeManager"] = function()
local cloneref = (cloneref or clonereference or function(instance: any)
    return instance
end)
local clonefunction = (clonefunction or copyfunction or function(func) 
    return func 
end)

local httprequest = request or http_request or (http and http.request)
local getassetfunc = getcustomasset

local HttpService: HttpService = cloneref(game:GetService("HttpService"))
local isfolder, isfile, listfiles = isfolder, isfile, listfiles;

local assert = function(condition, errorMessage) 
    if (not condition) then
        error(if errorMessage then errorMessage else "assert failed", 3)
    end
end

if typeof(clonefunction) == "function" then
    -- Fix is_____ functions for shitsploits, those functions should never error, only return a boolean.

    local
        isfolder_copy,
        isfile_copy,
        listfiles_copy = clonefunction(isfolder), clonefunction(isfile), clonefunction(listfiles)

    local isfolder_success, isfolder_error = pcall(function()
        return isfolder_copy("test" .. tostring(math.random(1000000, 9999999)))
    end)

    if isfolder_success == false or typeof(isfolder_error) ~= "boolean" then
        isfolder = function(folder)
            local success, data = pcall(isfolder_copy, folder)
            return (if success then data else false)
        end

        isfile = function(file)
            local success, data = pcall(isfile_copy, file)
            return (if success then data else false)
        end

        listfiles = function(folder)
            local success, data = pcall(listfiles_copy, folder)
            return (if success then data else {})
        end
    end
end

local ThemeManager = {} do
	local ThemeFields = { "FontColor", "MainColor", "AccentColor", "BackgroundColor", "OutlineColor", "VideoLink" }
	ThemeManager.Folder = "LinoriaLibSettings"
	-- if not isfolder(ThemeManager.Folder) then makefolder(ThemeManager.Folder) end

	ThemeManager.Library = nil
	ThemeManager.BuiltInThemes = {
		['Default']       = { 1, { FontColor = "f2f2f2", MainColor = "2e2e2e", AccentColor = "d6b47a", BackgroundColor = "131313", OutlineColor = "3c3c3c" } },
		['Graphite']      = { 1.5, { FontColor = "f0f0f3", MainColor = "202126", AccentColor = "d6b47a", BackgroundColor = "0f1013", OutlineColor = "2d2f36" } },
		['Glacier']       = { 2, { FontColor = "eef3f8", MainColor = "1f2730", AccentColor = "7cc4e8", BackgroundColor = "0e1318", OutlineColor = "2c3743" } },
		['Emerald']       = { 3, { FontColor = "eef4f0", MainColor = "1d2723", AccentColor = "4fc48d", BackgroundColor = "0d1311", OutlineColor = "2a3831" } },
		['Rosewood']      = { 4, { FontColor = "f6eeee", MainColor = "2a1f22", AccentColor = "e07a86", BackgroundColor = "140e10", OutlineColor = "3b2c30" } },
		['Mono']          = { 5, { FontColor = "f2f2f2", MainColor = "222222", AccentColor = "ededed", BackgroundColor = "0f0f0f", OutlineColor = "333333" } },
		['Paper']         = { 6, { FontColor = "1d1e22", MainColor = "ffffff", AccentColor = "2f5fd0", BackgroundColor = "eceae5", OutlineColor = "cfccc4" } },
		['Linoria']       = { 7, { FontColor = "ffffff", MainColor = "1c1c1c", AccentColor = "0055ff", BackgroundColor = "141414", OutlineColor = "323232" } },
		['BBot']          = { 8, { FontColor = "ffffff", MainColor = "1e1e1e", AccentColor = "7e48a3", BackgroundColor = "232323", OutlineColor = "141414" } },
		['Fatality']      = { 9, { FontColor = "ffffff", MainColor = "1e1842", AccentColor = "c50754", BackgroundColor = "191335", OutlineColor = "3c355d" } },
		['Jester']        = { 10, { FontColor = "ffffff", MainColor = "242424", AccentColor = "db4467", BackgroundColor = "1c1c1c", OutlineColor = "373737" } },
		['Mint']          = { 11, { FontColor = "ffffff", MainColor = "242424", AccentColor = "3db488", BackgroundColor = "1c1c1c", OutlineColor = "373737" } },
		['Tokyo Night']   = { 12, { FontColor = "ffffff", MainColor = "191925", AccentColor = "6759b3", BackgroundColor = "16161f", OutlineColor = "323232" } },
		['Ubuntu']        = { 13, { FontColor = "ffffff", MainColor = "3e3e3e", AccentColor = "e2581e", BackgroundColor = "323232", OutlineColor = "191919" } },
		['Quartz']        = { 14, { FontColor = "ffffff", MainColor = "232330", AccentColor = "426e87", BackgroundColor = "1d1b26", OutlineColor = "27232f" } },
	}

	-- Fonts offered in the menu, with the bold version used for titles
	ThemeManager.Fonts = {
		['Builder Sans']     = { Enum.Font.BuilderSansMedium, Enum.Font.BuilderSansBold },
		['Arimo']            = { Enum.Font.Arimo, Enum.Font.ArimoBold },
		['Gotham']           = { Enum.Font.GothamMedium, Enum.Font.GothamBold },
		['Source Sans']      = { Enum.Font.SourceSans, Enum.Font.SourceSansBold },
		['Roboto']           = { Enum.Font.Roboto, Enum.Font.Roboto },
		['Roboto Condensed'] = { Enum.Font.RobotoCondensed, Enum.Font.RobotoCondensed },
		['Roboto Mono']      = { Enum.Font.RobotoMono, Enum.Font.RobotoMono },
		['Code']             = { Enum.Font.Code, Enum.Font.Code },
		['Ubuntu']           = { Enum.Font.Ubuntu, Enum.Font.Ubuntu },
		['Nunito']           = { Enum.Font.Nunito, Enum.Font.Nunito },
		['Titillium Web']    = { Enum.Font.TitilliumWeb, Enum.Font.TitilliumWeb },
		['Highway']          = { Enum.Font.Highway, Enum.Font.Highway },
		['Oswald']           = { Enum.Font.Oswald, Enum.Font.Oswald },
		['Josefin Sans']     = { Enum.Font.JosefinSans, Enum.Font.JosefinSans },
		['Jura']             = { Enum.Font.Jura, Enum.Font.Jura },
		['Michroma']         = { Enum.Font.Michroma, Enum.Font.Michroma },
		['Sarpanch']         = { Enum.Font.Sarpanch, Enum.Font.Sarpanch },
		['Sci-Fi']           = { Enum.Font.SciFi, Enum.Font.SciFi },
		['Denk One']         = { Enum.Font.DenkOne, Enum.Font.DenkOne },
		['Fredoka One']      = { Enum.Font.FredokaOne, Enum.Font.FredokaOne },
		['Merriweather']     = { Enum.Font.Merriweather, Enum.Font.Merriweather },
		['Garamond']         = { Enum.Font.Garamond, Enum.Font.Garamond },
		['Bodoni']           = { Enum.Font.Bodoni, Enum.Font.Bodoni },
		['Special Elite']    = { Enum.Font.SpecialElite, Enum.Font.SpecialElite },
		['Patrick Hand']     = { Enum.Font.PatrickHand, Enum.Font.PatrickHand },
		['Kalam']            = { Enum.Font.Kalam, Enum.Font.Kalam },
	}
	local AppearanceFields = { "ThemeManager_Font", "ThemeManager_CornerRadius", "ThemeManager_Gradient", "ThemeManager_Transparency", "ThemeManager_Animations", "ThemeManager_TextOutline" }

	function ThemeManager:GetAppearanceOption(field)
		return self.Library.Options[field] or self.Library.Toggles[field]
	end

	function ApplyBackgroundVideo(videoLink)
		if
			typeof(videoLink) ~= "string" or
			not (getassetfunc and writefile and readfile and isfile) or
			not (ThemeManager.Library and ThemeManager.Library.InnerVideoBackground)
		then return; end;

		--// Variables \\--
		local videoInstance = ThemeManager.Library.InnerVideoBackground;
		local extension = videoLink:match(".*/(.-)?") or videoLink:match(".*/(.-)$"); extension = tostring(extension);
		local filename = string.sub(extension, 0, -6);
		local _, domain = videoLink:match("^(https?://)([^/]+)"); domain = tostring(domain); -- _ is protocol

		--// Check URL \\--
		if videoLink == "" then
			videoInstance:Pause();
			videoInstance.Video = "";
			videoInstance.Visible = false;
			return
		end
		if #extension > 5 and string.sub(extension, -5) ~= ".webm" then return; end;

		--// Fetch Video Data \\--
		local videoFile = ThemeManager.Folder .. "/themes/" .. string.gsub(domain .. filename, 0, 249) .. ".webm";
		if not isfile(videoFile) then
			local success, requestRes = pcall(httprequest, { Url = videoLink, Method = 'GET' })
			if not (success and typeof(requestRes) == "table" and typeof(requestRes.Body) == "string") then return; end;

			writefile(videoFile, requestRes.Body)
		end

		--// Play Video \\--
		videoInstance.Video = getassetfunc(videoFile);
		videoInstance.Visible = true;
		videoInstance:Play();
	end

	function ThemeManager:SetLibrary(library)
		self.Library = library
	end

	--// Folders \\--
	function ThemeManager:GetPaths()
	    local paths = {}

		local parts = self.Folder:split('/')
		for idx = 1, #parts do
			paths[#paths + 1] = table.concat(parts, '/', 1, idx)
		end

		paths[#paths + 1] = self.Folder .. '/themes'
		
		return paths
	end

	function ThemeManager:BuildFolderTree()
		local paths = self:GetPaths()

		for i = 1, #paths do
			local str = paths[i]
			if isfolder(str) then continue end
			makefolder(str)
		end
	end

	function ThemeManager:CheckFolderTree()
		if isfolder(self.Folder) then return end
		self:BuildFolderTree()

		task.wait(0.1)
	end

	function ThemeManager:SetFolder(folder)
		self.Folder = folder;
		self:BuildFolderTree()
	end
	
	--// Apply, Update theme \\--
	function ThemeManager:ApplyTheme(theme)
		local customThemeData = self:GetCustomTheme(theme)
		local data = customThemeData or self.BuiltInThemes[theme]

		if not data then return end

		-- custom themes are just regular dictionaries instead of an array with { index, dictionary }
		if self.Library.InnerVideoBackground ~= nil then
			self.Library.InnerVideoBackground.Visible = false
		end
		
		local scheme = data[2]
		for idx, col in next, customThemeData or scheme do
			if idx == "Appearance" then
				for field, value in next, col do
					local option = table.find(AppearanceFields, field) and self:GetAppearanceOption(field)
					if option then
						option:SetValue(value)
					end
				end
			elseif idx == "VideoLink" then
				self.Library[idx] = col
				
				if self.Library.Options[idx] then
					self.Library.Options[idx]:SetValue(col)
				end
				
				ApplyBackgroundVideo(col)
			else
				self.Library[idx] = Color3.fromHex(col)
				
				if self.Library.Options[idx] then
					self.Library.Options[idx]:SetValueRGB(Color3.fromHex(col))
				end
			end
		end

		self:ThemeUpdate()
	end

	function ThemeManager:ThemeUpdate()
		-- This allows us to force apply themes without loading the themes tab :)
		if self.Library.InnerVideoBackground ~= nil then
			self.Library.InnerVideoBackground.Visible = false
		end

		for i, field in next, ThemeFields do
			if self.Library.Options and self.Library.Options[field] then
				self.Library[field] = self.Library.Options[field].Value

				if field == "VideoLink" then
					ApplyBackgroundVideo(self.Library.Options[field].Value)
				end
			end
		end

		self.Library:UpdateColorsUsingRegistry()
	end

	--// Get, Load, Save, Delete, Refresh \\--
	function ThemeManager:GetCustomTheme(file)
		local path = self.Folder .. '/themes/' .. file .. '.json'
		if not isfile(path) then
			return nil
		end

		local data = readfile(path)
		local success, decoded = pcall(HttpService.JSONDecode, HttpService, data)
		
		if not success then
			return nil
		end

		return decoded
	end

	function ThemeManager:LoadDefault()
		local theme = 'Default'
		local content = isfile(self.Folder .. '/themes/default.txt') and readfile(self.Folder .. '/themes/default.txt')

		local isDefault = true
		if content then
			if self.BuiltInThemes[content] then
				theme = content
			elseif self:GetCustomTheme(content) then
				theme = content
				isDefault = false;
			end
		elseif self.BuiltInThemes[self.DefaultTheme] then
			theme = self.DefaultTheme
		end

		if isDefault then
			self.Library.Options.ThemeManager_ThemeList:SetValue(theme)
		else
			self:ApplyTheme(theme)
		end
	end

	function ThemeManager:SaveDefault(theme)
		writefile(self.Folder .. '/themes/default.txt', theme)
	end

	function ThemeManager:SaveCustomTheme(file)
		if file:gsub(' ', '') == '' then
			self.Library:Notify('Invalid file name for theme (empty)', 3)
			return
		end

		local theme = {}
		for _, field in next, ThemeFields do
			if field == "VideoLink" then
				theme[field] = self.Library.Options[field].Value
			else
				theme[field] = self.Library.Options[field].Value:ToHex()
			end
		end

		theme.Appearance = {}
		for _, field in next, AppearanceFields do
			local option = self:GetAppearanceOption(field)
			theme.Appearance[field] = option and option.Value
		end

		writefile(self.Folder .. '/themes/' .. file .. '.json', HttpService:JSONEncode(theme))
	end

	function ThemeManager:Delete(name)
		if (not name) then
			return false, 'no config file is selected'
		end

		local file = self.Folder .. '/themes/' .. name .. '.json'
		if not isfile(file) then return false, 'invalid file' end

		local success = pcall(delfile, file)
		if not success then return false, 'delete file error' end
		
		return true
	end
	
	function ThemeManager:ReloadCustomThemes()
		local list = listfiles(self.Folder .. '/themes')

		local out = {}
		for i = 1, #list do
			local file = list[i]
			if file:sub(-5) == '.json' then
				-- i hate this but it has to be done ...

				local pos = file:find('.json', 1, true)
				local start = pos

				local char = file:sub(pos, pos)
				while char ~= '/' and char ~= '\\' and char ~= '' do
					pos = pos - 1
					char = file:sub(pos, pos)
				end

				if char == '/' or char == '\\' then
					table.insert(out, file:sub(pos + 1, start - 1))
				end
			end
		end

		return out
	end

	--// GUI \\--
	function ThemeManager:CreateThemeManager(groupbox)
		groupbox:AddLabel('Background color'):AddColorPicker('BackgroundColor', { Default = self.Library.BackgroundColor, Transparency = false });
		groupbox:AddLabel('Main color')	:AddColorPicker('MainColor', { Default = self.Library.MainColor, Transparency = false });
		groupbox:AddLabel('Accent color'):AddColorPicker('AccentColor', { Default = self.Library.AccentColor, Transparency = false });
		groupbox:AddLabel('Outline color'):AddColorPicker('OutlineColor', { Default = self.Library.OutlineColor, Transparency = false });
		groupbox:AddLabel('Font color')	:AddColorPicker('FontColor', { Default = self.Library.FontColor, Transparency = false });
		groupbox:AddInput('VideoLink', { Text = '.webm Video Background (Link)', Default = self.Library.VideoLink });
		
		groupbox:AddDivider('Appearance')

		local FontsArray = {}
		local CurrentFont
		for Name, Fonts in next, self.Fonts do
			table.insert(FontsArray, Name)
			if Fonts[1] == self.Library.Font then CurrentFont = Name end
		end
		table.sort(FontsArray)

		groupbox:AddDropdown('ThemeManager_Font', { Text = 'Font', Searchable = true, Values = FontsArray, Default = CurrentFont, AllowNull = true, Callback = function(value)
			local fonts = self.Fonts[value]
			if fonts then self.Library:SetFont(fonts[1], fonts[2]) end
		end })
		groupbox:AddSlider('ThemeManager_CornerRadius', { Text = 'Corner radius', Default = self.Library.CornerRadius, Min = 0, Max = 12, Rounding = 0, HideMax = true, Suffix = 'px', Callback = function(value)
			self.Library:SetCornerRadius(value)
		end })
		groupbox:AddSlider('ThemeManager_Gradient', { Text = 'Gradient', Default = math.floor(self.Library.Gradient * 100), Min = 0, Max = 100, Rounding = 0, HideMax = true, Suffix = '%', Callback = function(value)
			self.Library:SetGradient(value / 100)
		end })
		groupbox:AddSlider('ThemeManager_Transparency', { Text = 'Window transparency', Default = math.floor(self.Library.WindowTransparency * 100), Min = 0, Max = 80, Rounding = 0, HideMax = true, Suffix = '%', Callback = function(value)
			self.Library:SetWindowTransparency(value / 100)
		end })
		groupbox:AddToggle('ThemeManager_Animations', { Text = 'Animations', Default = self.Library.AnimationSpeed > 0, Callback = function(value)
			self.Library:SetAnimationSpeed(value and 1 or 0)
		end })
		groupbox:AddToggle('ThemeManager_TextOutline', { Text = 'Text outline', Default = self.Library.TextOutline, Callback = function(value)
			self.Library:SetTextOutline(value)
		end })

		local ThemesArray = {}
		for Name, Theme in next, self.BuiltInThemes do
			table.insert(ThemesArray, Name)
		end

		table.sort(ThemesArray, function(a, b) return self.BuiltInThemes[a][1] < self.BuiltInThemes[b][1] end)

		groupbox:AddDivider('Themes')

		groupbox:AddDropdown('ThemeManager_ThemeList', { Text = 'Theme list', Values = ThemesArray, Default = 1 })
		groupbox:AddButton('Set as default', function()
			self:SaveDefault(self.Library.Options.ThemeManager_ThemeList.Value)
			self.Library:Notify(string.format('Set default theme to %q', self.Library.Options.ThemeManager_ThemeList.Value))
		end)

		self.Library.Options.ThemeManager_ThemeList:OnChanged(function()
			self:ApplyTheme(self.Library.Options.ThemeManager_ThemeList.Value)
		end)

		groupbox:AddDivider()

		groupbox:AddInput('ThemeManager_CustomThemeName', { Text = 'Custom theme name' })
		groupbox:AddButton('Create theme', function() 
			local name = self.Library.Options.ThemeManager_CustomThemeName.Value
			if name:gsub(" ", "") == "" then
                self.Library:Notify("Invalid theme name (empty)", 2)
                return
            end

            self:SaveCustomTheme(name)

            self.Library:Notify(string.format("Created theme %q", name))
			self.Library.Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
			self.Library.Options.ThemeManager_CustomThemeList:SetValue(nil)
		end)

		groupbox:AddDivider()

		groupbox:AddDropdown('ThemeManager_CustomThemeList', { Text = 'Custom themes', Values = self:ReloadCustomThemes(), AllowNull = true, Default = 1 })
		groupbox:AddButton('Load theme', function()
			local name = self.Library.Options.ThemeManager_CustomThemeList.Value

			self:ApplyTheme(name)
			self.Library:Notify(string.format('Loaded theme %q', name))
		end)
		groupbox:AddButton('Overwrite theme', function()
			local name = self.Library.Options.ThemeManager_CustomThemeList.Value

			self:SaveCustomTheme(name)
			self.Library:Notify(string.format('Overwrote config %q', name))
		end)
		groupbox:AddButton('Delete theme', function()
			local name = self.Library.Options.ThemeManager_CustomThemeList.Value

			local success, err = self:Delete(name)
			if not success then
				self.Library:Notify('Failed to delete theme: ' .. err)
				return
			end

			self.Library:Notify(string.format('Deleted theme %q', name))
			self.Library.Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
			self.Library.Options.ThemeManager_CustomThemeList:SetValue(nil)
		end)
		groupbox:AddButton('Refresh list', function()
			self.Library.Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
			self.Library.Options.ThemeManager_CustomThemeList:SetValue(nil)
		end)
		groupbox:AddButton('Set as default', function()
			if self.Library.Options.ThemeManager_CustomThemeList.Value ~= nil and self.Library.Options.ThemeManager_CustomThemeList.Value ~= '' then
				self:SaveDefault(self.Library.Options.ThemeManager_CustomThemeList.Value)
				self.Library:Notify(string.format('Set default theme to %q', self.Library.Options.ThemeManager_CustomThemeList.Value))
			end
		end)
		groupbox:AddButton('Reset default', function()
			local success = pcall(delfile, self.Folder .. '/themes/default.txt')
			if not success then 
				self.Library:Notify('Failed to reset default: delete file error')
				return
			end
				
			self.Library:Notify('Set default theme to nothing')
			self.Library.Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
			self.Library.Options.ThemeManager_CustomThemeList:SetValue(nil)
		end)

		self:LoadDefault()

		local function UpdateTheme() self:ThemeUpdate() end
		self.Library.Options.BackgroundColor:OnChanged(UpdateTheme)
		self.Library.Options.MainColor:OnChanged(UpdateTheme)
		self.Library.Options.AccentColor:OnChanged(UpdateTheme)
		self.Library.Options.OutlineColor:OnChanged(UpdateTheme)
		self.Library.Options.FontColor:OnChanged(UpdateTheme)
	end

	function ThemeManager:CreateGroupBox(tab)
		assert(self.Library, 'ThemeManager:CreateGroupBox -> Must set ThemeManager.Library first!')
		return tab:AddLeftGroupbox('Themes')
	end

	function ThemeManager:ApplyToTab(tab)
		assert(self.Library, 'ThemeManager:ApplyToTab -> Must set ThemeManager.Library first!')
		local groupbox = self:CreateGroupBox(tab)
		self:CreateThemeManager(groupbox)
	end

	function ThemeManager:ApplyToGroupbox(groupbox)
		assert(self.Library, 'ThemeManager:ApplyToGroupbox -> Must set ThemeManager.Library first!')
		self:CreateThemeManager(groupbox)
	end

	ThemeManager:BuildFolderTree()
end

getgenv().LinoriaThemeManager = ThemeManager
return ThemeManager
end

__modules["Signal"] = function()
--!strict
-- Minimal signal: Connect / Fire / Destroy. Elements expose a `_changed` Signal
-- so widgets can repaint and configs can observe value changes.

local Signal = {}
Signal.__index = Signal

export type Connection = { Disconnect: (Connection) -> () }

function Signal.new()
	return setmetatable({ _handlers = {} }, Signal)
end

function Signal:Connect(fn: (...any) -> ())
	local handler = { fn = fn }
	table.insert(self._handlers, handler)
	return {
		Disconnect = function()
			for i, h in ipairs(self._handlers) do
				if h == handler then
					table.remove(self._handlers, i)
					break
				end
			end
		end,
	}
end

function Signal:Once(fn: (...any) -> ())
	local connection
	connection = self:Connect(function(...)
		connection.Disconnect()
		fn(...)
	end)
	return connection
end

function Signal:Fire(...)
	-- iterate a copy so a handler may disconnect during fire
	local snapshot = table.clone(self._handlers)
	for _, h in ipairs(snapshot) do
		task.spawn(h.fn, ...)
	end
end

function Signal:Destroy()
	self._handlers = {}
end

return Signal
end

__modules["Images"] = function()
--!nonstrict
-- Pictures from the web in an ImageLabel. Roblox can't show a web URL, so the
-- picture is downloaded with the executor's request function, saved to
-- rev.hook/cache/ and shown with getcustomasset. Cached by name, on disk and
-- in memory. Needs request + writefile + getcustomasset; otherwise nothing.
--
--   Images.get(url, name)            -> asset id or nil (yields)
--   Images.apply(imageLabel, url, name)  sets .Image when it arrives
--   Images.songCover(title, artist)  -> asset id or nil: the album cover from
--                                       the iTunes search (no key needed)

local HttpService = game:GetService("HttpService")

local Images = {}
Images.DIR = "rev.hook/cache"

local memory = {}
-- asset id -> the web address it came from (the desktop overlay shows covers by URL)
Images.urlOf = {}
local pending = {}

local function httpFn()
	return request or http_request or (syn and syn.request) or (http and http.request)
end

function Images.available(): boolean
	return httpFn() ~= nil
		and type(writefile) == "function"
		and type(isfile) == "function"
		and type(getcustomasset) == "function"
end

local function ensureDir()
	if type(isfolder) == "function" and type(makefolder) == "function" then
		if not isfolder("rev.hook") then
			makefolder("rev.hook")
		end
		if not isfolder(Images.DIR) then
			makefolder(Images.DIR)
		end
	end
end

local function fetch(url: string)
	local ok, res = pcall(httpFn(), { Url = url, Method = "GET", Headers = { ["User-Agent"] = "rev.hook (Roblox)" } })
	if ok and type(res) == "table" and (res.StatusCode == 200 or res.Success == true) and type(res.Body) == "string" then
		return res.Body
	end
	return nil
end

-- name: a file name without folders, e.g. "avatar_123.png"
function Images.get(url: string?, name: string): string?
	if type(url) ~= "string" or url == "" or not Images.available() then
		return nil
	end
	name = string.gsub(name, "[^%w%._%-]", "_")
	if memory[name] then
		Images.urlOf[memory[name]] = url
		return memory[name]
	end
	-- someone is already downloading this one: wait for them
	if pending[name] then
		local t = os.clock()
		while pending[name] and os.clock() - t < 15 do
			task.wait(0.1)
		end
		return memory[name]
	end
	pending[name] = true
	local path = Images.DIR .. "/" .. name
	local id
	pcall(function()
		if not isfile(path) then
			local body = fetch(url)
			if not body or #body < 64 then
				return
			end
			ensureDir()
			writefile(path, body)
		end
		local ok, asset = pcall(getcustomasset, path)
		if ok and type(asset) == "string" then
			id = asset
		end
	end)
	memory[name] = id
	pending[name] = nil
	if id then
		Images.urlOf[id] = url
	end
	return id
end

function Images.apply(label: ImageLabel, url: string?, name: string)
	task.spawn(function()
		local id = Images.get(url, name)
		if id and label.Parent then
			label.Image = id
		end
	end)
end

-- small stable hash for file names
local function hash(s: string): string
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 4294967296
	end
	return string.format("%08x", h)
end
Images.hash = hash

local covers = {}
function Images.songCover(title: string, artist: string?): string?
	if not Images.available() or not title or title == "" then
		return nil
	end
	local key = string.lower(title .. "|" .. (artist or ""))
	if covers[key] ~= nil then
		return covers[key] or nil
	end
	covers[key] = false
	local term = HttpService:UrlEncode(((artist and artist ~= "") and (artist .. " ") or "") .. title)
	local body = fetch("https://itunes.apple.com/search?media=music&entity=song&limit=5&term=" .. term)
	if not body then
		return nil
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, body)
	if not ok or type(data) ~= "table" or type(data.results) ~= "table" then
		return nil
	end
	-- prefer a result whose artist matches
	local pick
	local want = string.lower(artist or "")
	for _, r in ipairs(data.results) do
		if type(r.artworkUrl100) == "string" then
			pick = pick or r
			if want ~= "" and string.find(string.lower(tostring(r.artistName or "")), want, 1, true) then
				pick = r
				break
			end
		end
	end
	if not pick then
		return nil
	end
	local url = string.gsub(pick.artworkUrl100, "100x100bb", "600x600bb")
	local id = Images.get(url, "cover_" .. hash(key) .. ".jpg")
	covers[key] = id or false
	return id
end

return Images
end

__modules["Config"] = function()
--!nonstrict
-- Per-game config profiles on the executor filesystem (writefile/readfile).
-- Decided in the plan:
--   * per-game only:   rev.hook/configs/<PlaceId>/<name>.cfg   (JSON inside)
--   * values keyed by flag, applied in SORTED flag order (never hash order —
--     a Dotframe bug), unknown flags skipped with a warning, never fatal
--   * one optional autoload profile per game: rev.hook/configs/<PlaceId>/autoload.txt
-- Appearance is global and lives elsewhere (later milestone), never in a profile.

local HttpService = game:GetService("HttpService")

local Config = {}
Config.ROOT = "rev.hook"
Config.EXT = ".cfg"

local function available(): boolean
	return type(writefile) == "function"
		and type(readfile) == "function"
		and type(isfile) == "function"
		and type(isfolder) == "function"
		and type(makefolder) == "function"
end
Config.available = available

local function ensureFolder(path: string)
	local acc = ""
	for part in string.gmatch(path, "[^/]+") do
		acc = acc == "" and part or (acc .. "/" .. part)
		if not isfolder(acc) then
			makefolder(acc)
		end
	end
end

-- Profile names: letters, digits, space, - and _ ; max 40 chars.
local function sanitize(name): string?
	local clean = (tostring(name or ""):gsub("[^%w%-_ ]", ""))
	clean = (clean:gsub("^%s+", ""):gsub("%s+$", ""))
	clean = clean:sub(1, 40)
	return clean ~= "" and clean or nil
end
Config.sanitize = sanitize

function Config.folder(): string
	return Config.ROOT .. "/configs/" .. tostring(game.PlaceId)
end

local function pathFor(name: string): string
	return Config.folder() .. "/" .. name .. Config.EXT
end

-- Element value <-> JSON. Color3 isn't JSON, so it's stored as hex.
local function encode(element)
	if element.Type == "ColorPicker" then
		return {
			color = element.Value:ToHex(),
			transparency = element.Transparency,
		}
	end
	return element.Value
end

local function decode(element, raw)
	if element.Type == "ColorPicker" then
		if type(raw) == "table" and type(raw.color) == "string" then
			local ok, color = pcall(Color3.fromHex, raw.color)
			return ok and color or nil, tonumber(raw.transparency)
		end
		return nil
	end
	return raw
end

-- Every flagged value right now, as the table a profile file holds.
function Config.snapshot(revo, name: string)
	local values = {}
	for flag, element in pairs(revo.Flags) do
		if element.Value ~= nil then
			values[flag] = encode(element)
		end
	end
	return {
		name = name,
		placeId = game.PlaceId,
		savedAt = os.time(),
		version = revo.Version,
		values = values,
	}
end

-- Apply a profile table (sorted flag order). Returns applied, skipped.
function Config.apply(revo, data, label: string?): (number, number)
	local flags = {}
	for flag in pairs(data.values) do
		table.insert(flags, flag)
	end
	table.sort(flags)

	local applied, skipped = 0, 0
	for _, flag in ipairs(flags) do
		local element = revo.Flags[flag]
		if element and type(element.Set) == "function" then
			local value, transparency = decode(element, data.values[flag])
			if value ~= nil and pcall(element.Set, element, value, false, transparency) then
				applied += 1
			else
				skipped += 1
			end
		else
			skipped += 1
			warn(("[rev.hook] config '%s': unknown flag '%s' skipped"):format(tostring(label or data.name), tostring(flag)))
		end
	end
	return applied, skipped
end

function Config.save(revo, name): (boolean, string?)
	if not available() then
		return false, "This executor has no file functions."
	end
	local clean = sanitize(name)
	if not clean then
		return false, "Invalid config name."
	end
	local data = Config.snapshot(revo, clean)
	local ok, err = pcall(function()
		ensureFolder(Config.folder())
		writefile(pathFor(clean), HttpService:JSONEncode(data))
	end)
	if not ok then
		return false, tostring(err)
	end
	return true, clean
end

-- Returns ok, appliedCount | errorMessage, skippedCount
function Config.load(revo, name): (boolean, any, number?)
	if not available() then
		return false, "This executor has no file functions."
	end
	local clean = sanitize(name)
	if not clean or not isfile(pathFor(clean)) then
		return false, "Config not found."
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(readfile(pathFor(clean)))
	end)
	if not ok or type(data) ~= "table" or type(data.values) ~= "table" then
		return false, "Config file is corrupted."
	end
	local applied, skipped = Config.apply(revo, data, clean)
	return true, applied, skipped
end

function Config.list(): { string }
	local names = {}
	if not available() or type(listfiles) ~= "function" or not isfolder(Config.folder()) then
		return names
	end
	for _, file in ipairs(listfiles(Config.folder())) do
		local base = tostring(file):gsub("\\", "/"):match("([^/]+)$")
		if base and base:sub(-#Config.EXT) == Config.EXT then
			table.insert(names, base:sub(1, -#Config.EXT - 1))
		end
	end
	table.sort(names)
	return names
end

function Config.delete(name): boolean
	local clean = sanitize(name)
	if not available() or type(delfile) ~= "function" or not clean or not isfile(pathFor(clean)) then
		return false
	end
	delfile(pathFor(clean))
	if Config.getAutoload() == clean then
		Config.setAutoload(nil)
	end
	return true
end

-- Rename a profile (keeps autoload pointing at it). Needs delfile.
function Config.rename(oldName, newName): (boolean, string?)
	local from, to = sanitize(oldName), sanitize(newName)
	if not available() or type(delfile) ~= "function" then
		return false, "This executor can't rename files."
	end
	if not from or not isfile(pathFor(from)) then
		return false, "Config not found."
	end
	if not to then
		return false, "Invalid new name."
	end
	if from == to then
		return true, to
	end
	if isfile(pathFor(to)) then
		return false, "A config named '" .. to .. "' already exists."
	end
	local ok, err = pcall(function()
		local data = HttpService:JSONDecode(readfile(pathFor(from)))
		data.name = to
		writefile(pathFor(to), HttpService:JSONEncode(data))
		delfile(pathFor(from))
	end)
	if not ok then
		return false, tostring(err)
	end
	if Config.getAutoload() == from then
		Config.setAutoload(to)
	end
	return true, to
end

-- The profile loaded or saved most recently this session (for the Configs tab).
Config.current = nil :: string?

-- Settings count + save time of a profile, without applying it.
function Config.info(name): { count: number, savedAt: number? }?
	local clean = sanitize(name)
	if not available() or not clean or not isfile(pathFor(clean)) then
		return nil
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(readfile(pathFor(clean)))
	end)
	if not ok or type(data) ~= "table" or type(data.values) ~= "table" then
		return nil
	end
	local n = 0
	for _ in pairs(data.values) do
		n += 1
	end
	return { count = n, savedAt = tonumber(data.savedAt) }
end

local function autoloadPath(): string
	return Config.folder() .. "/autoload.txt"
end

function Config.getAutoload(): string?
	if not available() or not isfile(autoloadPath()) then
		return nil
	end
	return sanitize(readfile(autoloadPath()))
end

-- Pass nil to clear the autoload profile for this game.
function Config.setAutoload(name): boolean
	if not available() then
		return false
	end
	if name == nil then
		if isfile(autoloadPath()) and type(delfile) == "function" then
			delfile(autoloadPath())
		end
		return true
	end
	local clean = sanitize(name)
	if not clean or not isfile(pathFor(clean)) then
		return false
	end
	ensureFolder(Config.folder())
	writefile(autoloadPath(), clean)
	return true
end


-- Profile controls built from standard elements (Dropdown, Button, Input,
-- Label): the FPS Configs tab, and the desktop overlay's Configs page for the
-- Main style (whose in-game Configs tab is custom-drawn). Returns refresh().
function Config.profileControls(tab, revo)
	tab:CreateSection("Profiles", 1)
	local picker
	local function names()
		local list = Config.list()
		table.sort(list)
		return list
	end
	picker = tab:CreateDropdown({ Name = "Profile", Options = names(), CurrentOption = Config.current or Config.getAutoload() })
	local auto = tab:CreateLabel("")
	local function refresh()
		picker:Refresh(names())
		local a = Config.getAutoload()
		auto:Set(a and ("Autoload: " .. a) or "Autoload: none")
	end
	tab:CreateButton({
		Name = "Load",
		Callback = function()
			if picker.Value[1] then
				revo:LoadConfiguration(picker.Value[1])
			end
		end,
	})
	tab:CreateButton({
		Name = "Overwrite",
		Callback = function()
			if picker.Value[1] then
				revo:SaveConfiguration(picker.Value[1])
				refresh()
			end
		end,
	})
	tab:CreateButton({
		Name = "Set as autoload",
		Callback = function()
			Config.setAutoload(picker.Value[1])
			refresh()
		end,
	})
	tab:CreateButton({
		Name = "Delete",
		Callback = function()
			if picker.Value[1] and revo:DeleteConfiguration(picker.Value[1]) then
				picker:Set({}, true)
				refresh()
			end
		end,
	})
	tab:CreateSection("New", 2)
	local nameBox = tab:CreateInput({ Name = "Name", PlaceholderText = "config name" })
	tab:CreateButton({
		Name = "Save current",
		Callback = function()
			local ok = revo:SaveConfiguration(nameBox.Value ~= "" and nameBox.Value or (Config.current or "default"))
			if ok then
				nameBox:Set("", true)
				refresh()
			end
		end,
	})
	tab:CreateParagraph({ Title = "Per game", Content = "Profiles save to " .. Config.folder() .. "/" })
	return refresh
end

return Config
end

__modules["Notify"] = function()
-- Notifications in the shape rev.hook scripts send them.

local Library = require("Library")

local ICONS = { home = "house", more = "ellipsis", previous = "skip-back", next = "skip-forward", sliders = "sliders-horizontal", check = "circle-check", crosshairs = "crosshair", ["person-running"] = "footprints" }

local Notify = {}

-- rev.hook icon names -> Lucide names
function Notify.icon(name)
	return ICONS[name] or name
end

function Notify.show(options)
	Library:Notify({
		Title = options.Title,
		Description = options.Content or "",
		Icon = Notify.icon(options.Icon),
		Time = options.Duration or 4,
	})
end

return Notify
end

__modules["Live"] = function()
--!nonstrict
-- rev.hook's line to the server while it runs (revoContext.live):
--   * a heartbeat every 45s, so staff see you in /active and the
--     "Active users" channel
--   * announcements sent with /notify pop up as notifications
--   * cloud configs: profiles saved to your Discord account, per game, so
--     they follow you to another PC
-- Does nothing outside the loader (no live key) or without an HTTP function.

local HttpService = game:GetService("HttpService")

local Notify = require("Notify")
local Config = require("Config")

local Live = {}
Live.api = nil
Live.key = nil
local started = false

local function httpFn()
	return request or http_request or (syn and syn.request) or (http and http.request)
end

local function call(method: string, route: string, body)
	local fn = httpFn()
	if not fn or not Live.api or not Live.key then
		return 0, nil
	end
	local ok, res = pcall(fn, {
		Url = Live.api .. route,
		Method = method,
		Headers = { ["Content-Type"] = "application/json", ["X-Live-Key"] = Live.key },
		Body = body and HttpService:JSONEncode(body) or nil,
	})
	if not ok or type(res) ~= "table" then
		return 0, nil
	end
	local data
	pcall(function()
		data = HttpService:JSONDecode(res.Body)
	end)
	return res.StatusCode or 0, data
end

function Live.available(): boolean
	return Live.key ~= nil and httpFn() ~= nil
end

function Live.start(ctx)
	if started or type(ctx) ~= "table" or type(ctx.live) ~= "string" or type(ctx.api) ~= "string" then
		return
	end
	started = true
	Live.api, Live.key = ctx.api, ctx.live
	task.spawn(function()
		while true do
			local status, data = call("POST", "/live", { key = Live.key })
			if status == 401 then
				break -- key expired; the next loader run gets a new one
			end
			if status == 200 and type(data) == "table" and type(data.notices) == "table" then
				for _, n in ipairs(data.notices) do
					Notify.show({
						Title = tostring(n.title or "rev.hook"),
						Content = tostring(n.body or ""),
						Icon = "bell",
						Duration = 12,
					})
				end
			end
			task.wait(45)
		end
	end)
end

--------------------------------------------------------------------------------
-- cloud configs
--------------------------------------------------------------------------------

local function route(name: string): string
	return "/cloud/configs/" .. HttpService:UrlEncode(name)
end

local function err(status, data, fallback)
	if type(data) == "table" and type(data.message) == "string" then
		return data.message
	end
	if status == 0 then
		return "Couldn't reach the rev.hook server."
	end
	return fallback
end

-- ok, { { name, updated_at, size } } | message
function Live.cloudList()
	if not Live.available() then
		return false, "Cloud configs need the rev.hook loader."
	end
	local status, data = call("GET", "/cloud/configs")
	if status == 200 and type(data) == "table" and type(data.configs) == "table" then
		return true, data.configs
	end
	return false, err(status, data, "Couldn't list cloud configs.")
end

function Live.cloudSave(revo, name: string)
	local clean = Config.sanitize(name)
	if not clean then
		return false, "Invalid config name."
	end
	if not Live.available() then
		return false, "Cloud configs need the rev.hook loader."
	end
	local status, data = call("PUT", route(clean), { data = HttpService:JSONEncode(Config.snapshot(revo, clean)) })
	if status == 200 then
		return true, clean
	end
	return false, err(status, data, "Couldn't save to the cloud.")
end

-- ok, applied | message, skipped
function Live.cloudLoad(revo, name: string)
	if not Live.available() then
		return false, "Cloud configs need the rev.hook loader."
	end
	local status, data = call("GET", route(name))
	if status ~= 200 or type(data) ~= "table" or type(data.data) ~= "string" then
		return false, err(status, data, "Couldn't load that cloud config.")
	end
	local ok, profile = pcall(HttpService.JSONDecode, HttpService, data.data)
	if not ok or type(profile) ~= "table" or type(profile.values) ~= "table" then
		return false, "That cloud config is corrupted."
	end
	local applied, skipped = Config.apply(revo, profile, name)
	return true, applied, skipped
end

function Live.cloudDelete(name: string)
	if not Live.available() then
		return false, "Cloud configs need the rev.hook loader."
	end
	local status, data = call("DELETE", route(name))
	return status == 200, err(status, data, "Couldn't delete it.")
end

--------------------------------------------------------------------------------
-- the "Cloud" section of a Configs tab (both window styles)
--------------------------------------------------------------------------------

function Live.section(tab, revo, column: number?)
	tab:CreateSection("Cloud · saved to your Discord", column)
	if not Live.available() then
		tab:CreateLabel("Cloud configs need the rev.hook loader.")
		return
	end
	local status = tab:CreateLabel("Loading…")
	local picker = tab:CreateDropdown({ Name = "Cloud profile", Options = {}, CurrentOption = {} })
	local nameBox = tab:CreateInput({ Name = "Name", PlaceholderText = "profile name" })
	local function toast(ok, title, text)
		Notify.show({ Title = title, Content = text, Icon = ok and "check" or "info", Duration = ok and 3 or 5 })
	end
	local function refresh()
		task.spawn(function()
			local ok, list = Live.cloudList()
			if not ok then
				status:Set(list)
				return
			end
			local names = {}
			for _, c in ipairs(list) do
				table.insert(names, c.name)
			end
			picker:Refresh(names)
			status:Set(#names == 0 and "No cloud profiles for this game yet." or (#names .. " cloud profile" .. (#names == 1 and "" or "s") .. " for this game"))
		end)
	end
	tab:CreateButton({
		Name = "Upload current settings",
		Callback = function()
			local name = nameBox.Value ~= "" and nameBox.Value or (picker.Value[1] or Config.current or "default")
			task.spawn(function()
				local ok, msg = Live.cloudSave(revo, name)
				toast(ok, ok and "Saved to the cloud" or "Not saved", ok and ("\"" .. msg .. "\" is on your account now.") or msg)
				if ok then
					nameBox:Set("", true)
					refresh()
				end
			end)
		end,
	})
	tab:CreateButton({
		Name = "Load from the cloud",
		Callback = function()
			local name = picker.Value[1]
			if not name then
				return toast(false, "Pick a profile", "Choose a cloud profile first.")
			end
			task.spawn(function()
				local ok, applied, skipped = Live.cloudLoad(revo, name)
				if ok then
					toast(true, "Cloud profile loaded", applied .. " settings applied" .. ((skipped or 0) > 0 and (", " .. skipped .. " skipped") or ""))
				else
					toast(false, "Not loaded", applied)
				end
			end)
		end,
	})
	tab:CreateButton({
		Name = "Delete from the cloud",
		Callback = function()
			local name = picker.Value[1]
			if not name then
				return
			end
			task.spawn(function()
				local ok = Live.cloudDelete(name)
				toast(ok, ok and "Deleted" or "Not deleted", ok and ("\"" .. name .. "\" was removed from your account.") or "Try again.")
				picker:Set({}, true)
				refresh()
			end)
		end,
	})
	refresh()
	return refresh
end

return Live
end

__modules["Music"] = function()
--!nonstrict
-- Now playing, the same way DotFrame does it:
--   "pc"     the rev.hook helper (a small PowerShell program on your PC) reads
--            what Windows is playing (Spotify, YouTube in a browser, most
--            apps) into rev.hook/Helper/nowplaying.json; play/pause/skip/seek
--            go back through command.txt.
--   "songs"  Roblox audio ids you add with Music.setTracks / revo:SetPlaylist,
--            played in-game. Used when the helper isn't running.
-- The helper is downloaded from your rev.hook server (revoContext.api) by
-- Music.install(); it's also what opens the Discord verify page for the loader.

local HttpService = game:GetService("HttpService")
local SoundService = game:GetService("SoundService")

local Signal = require("Signal")
local Images = require("Images")

local Music = {}
Music.DIR = "rev.hook/Helper"
Music.FILE = Music.DIR .. "/nowplaying.json"
Music.CMD = Music.DIR .. "/command.txt"
Music.BAT = "@echo off\r\ntitle rev.hook helper\r\npowershell.exe -NoProfile -ExecutionPolicy Bypass -File \"%~dp0revhook-helper.ps1\"\r\npause\r\n"

Music.changed = Signal.new() -- fired when the track, cover, source or play state changes
Music.state = {
	source = nil, -- "pc" | "songs" | nil
	title = "",
	artist = "",
	playing = false,
	position = 0,
	duration = 0,
	cover = nil, -- an image you can put on an ImageLabel, or nil
	color = nil, -- the cover's main colour (Color3), from the helper
	app = "", -- "Spotify", "Chrome", ...
	volume = -1, -- 0..1, or -1 when unknown
	shuffle = false,
	repeatMode = "None", -- "None" | "Track" | "List"
	at = os.clock(), -- when position was read
}
Music.helperRunning = false

local started = false
local tracks = {}
local trackIndex = 0
local sound: Sound? = nil
local commandId = 0
local lastKey = ""
local lastLocal = -10 -- os.clock() of the last local play/pause/seek/etc.

local function fs(): boolean
	return type(readfile) == "function" and type(isfile) == "function" and type(writefile) == "function"
end

-- covers found online (iTunes search) for songs that came without one
Music.onlineCovers = true
local online = {}
local function onlineCover(title: string?, artist: string?): string?
	if not Music.onlineCovers or not title or title == "" then
		return nil
	end
	local key = string.lower(title .. "|" .. (artist or ""))
	if online[key] == nil then
		online[key] = false
		task.spawn(function()
			local id = Images.songCover(title, artist)
			online[key] = id or false
			local s = Music.state
			if id and s.title == title and s.cover == nil then
				s.cover = id
				Music.changed:Fire(s)
			end
		end)
	end
	return online[key] or nil
end

local function set(patch)
	local s = Music.state
	for k, v in pairs(patch) do
		s[k] = v
	end
	-- cover = nil in a patch means "no cover", which pairs() skips
	if patch.source ~= nil and patch.cover == nil and patch.title ~= nil then
		s.cover = nil
	end
	if patch.source ~= nil and patch.color == nil and patch.title ~= nil then
		s.color = nil
	end
	s.at = os.clock()
	local key = table.concat({
		tostring(s.source),
		tostring(s.title),
		tostring(s.artist),
		tostring(s.playing),
		tostring(s.cover),
		tostring(s.color),
		tostring(s.shuffle),
		tostring(s.repeatMode),
		tostring(math.floor((s.volume or -1) * 50)),
	}, "|")
	if key ~= lastKey then
		lastKey = key
		Music.changed:Fire(s)
	end
end

-- Seconds into the song, estimated between reads.
function Music.position(): number
	local s = Music.state
	local p = s.position + (s.playing and (os.clock() - s.at) or 0)
	if s.duration > 0 then
		p = math.min(p, s.duration)
	end
	return math.max(p, 0)
end

--------------------------------------------------------------------------------
-- PC helper
--------------------------------------------------------------------------------

local coverCache = {}
local coverFiles = {} -- asset id -> file it was made from

-- the file behind a helper cover (for the desktop overlay), or nil
function Music.coverPath(assetId: string?): string?
	return assetId and coverFiles[assetId] or nil
end
local function coverImage(name: string): string?
	if name == "" or type(getcustomasset) ~= "function" then
		return nil
	end
	if coverCache[name] then
		return coverCache[name]
	end
	local ok, id = pcall(getcustomasset, Music.DIR .. "/" .. name)
	if ok and type(id) == "string" then
		coverCache[name] = id
		coverFiles[id] = Music.DIR .. "/" .. name
		return id
	end
	return nil
end

local function readHelper()
	if not fs() then
		return nil
	end
	local ok, data = pcall(function()
		if not isfile(Music.FILE) then
			return nil
		end
		return HttpService:JSONDecode(readfile(Music.FILE))
	end)
	if not ok or type(data) ~= "table" then
		return nil
	end
	-- the helper rewrites the file every 0.4s; older than 6s means it stopped
	local written = tonumber(data.written) or 0
	local age = os.time() - written / 1000
	if age > 6 or age < -60 then
		return nil
	end
	return data
end

-- Is the helper running right now? (The loader uses this too.)
function Music.helperAlive(): boolean
	return readHelper() ~= nil
end

local function send(action: string, value: string?)
	if not fs() then
		return false
	end
	commandId += 1
	lastLocal = os.clock()
	local line = tostring(os.time()) .. "-" .. commandId .. " " .. action .. (value and (" " .. value) or "")
	return pcall(writefile, Music.CMD, line)
end

-- Ask the helper to open a page (only works for your rev.hook server's pages).
function Music.open(url: string): boolean
	if not Music.helperAlive() then
		return false
	end
	return send("open", url) == true
end

-- "Spotify.exe" / "Chrome" / "308046B0AF4A39CB" (Edge) -> a short name
local APPS = {
	spotify = "Spotify",
	chrome = "Chrome",
	msedge = "Edge",
	["308046b0af4a39cb"] = "Firefox",
	firefox = "Firefox",
	opera = "Opera",
	brave = "Brave",
	applemusic = "Apple Music",
	zunemusic = "Media Player",
	soundcloud = "SoundCloud",
	deezer = "Deezer",
	tidal = "Tidal",
	vlc = "VLC",
	foobar = "foobar2000",
	itunes = "iTunes",
	youtube = "YouTube",
}
local function appName(id: string): string
	local low = string.lower(id)
	for key, name in pairs(APPS) do
		if string.find(low, key, 1, true) then
			return name
		end
	end
	local base = string.match(id, "([%w%s]+)%.exe$") or string.match(id, "!(%w+)$") or ""
	return base
end

local function hexColor(h): Color3?
	if type(h) ~= "string" or not string.match(h, "^%x%x%x%x%x%x$") then
		return nil
	end
	local ok, c = pcall(Color3.fromHex, h)
	if not ok then
		return nil
	end
	-- lift very dark covers so the tint stays visible on a dark card
	local hue, sat, val = c:ToHSV()
	return Color3.fromHSV(hue, math.min(sat, 0.85), math.max(val, 0.55))
end

--------------------------------------------------------------------------------
-- in-game songs
--------------------------------------------------------------------------------

local function playTrack(i: number)
	if #tracks == 0 then
		return
	end
	trackIndex = ((i - 1) % #tracks) + 1
	local t = tracks[trackIndex]
	if not sound then
		local s = Instance.new("Sound")
		s.Name = "rev_music"
		s.Volume = 0.5
		s.Parent = SoundService
		s.Ended:Connect(function()
			playTrack(trackIndex + 1)
		end)
		sound = s
	end
	local s = sound :: Sound
	s.SoundId = "rbxassetid://" .. tostring(t.Id)
	s.TimePosition = 0
	s:Play()
	local title = t.Name or "Track " .. trackIndex
	set({ source = "songs", title = title, artist = t.Artist or "", app = "In game", playing = true, position = 0, duration = 0, cover = t.Cover or (t.Name and onlineCover(t.Name, t.Artist)) or nil, volume = s.Volume })
	task.delay(1, function()
		if sound == s and s.TimeLength > 0 then
			Music.state.duration = s.TimeLength
		end
	end)
end

-- { { Id = 1234, Name = "Song", Artist = "Artist" }, ... }
function Music.setTracks(list)
	tracks = type(list) == "table" and list or {}
	trackIndex = 0
end

--------------------------------------------------------------------------------
-- controls (whichever source is active)
--------------------------------------------------------------------------------

function Music.toggle()
	local s = Music.state
	if s.source == "pc" then
		send("playpause")
		set({ playing = not s.playing, position = Music.position() })
	elseif sound and s.source == "songs" then
		if sound.IsPlaying then
			sound:Pause()
		else
			sound:Resume()
		end
		set({ playing = sound.IsPlaying, position = sound.TimePosition })
	elseif #tracks > 0 then
		playTrack(1)
	end
end

function Music.next()
	if Music.state.source == "pc" then
		send("next")
	elseif #tracks > 0 then
		if Music.state.shuffle and #tracks > 1 then
			local pick = trackIndex
			while pick == trackIndex do
				pick = math.random(1, #tracks)
			end
			playTrack(pick)
		else
			playTrack(trackIndex + 1)
		end
	end
end

-- 0..1. With the helper this is the Windows volume.
function Music.setVolume(v: number)
	v = math.clamp(v, 0, 1)
	if Music.state.source == "pc" then
		send("volume", string.format("%.3f", v))
	elseif sound then
		sound.Volume = v
	end
	set({ volume = v })
end

function Music.toggleShuffle()
	local on = not Music.state.shuffle
	if Music.state.source == "pc" then
		send("shuffle", on and "on" or "off")
	end
	set({ shuffle = on })
end

-- None -> List -> Track -> None
function Music.cycleRepeat()
	local nextMode = ({ None = "List", List = "Track", Track = "None" })[Music.state.repeatMode] or "None"
	if Music.state.source == "pc" then
		send("repeat", nextMode)
	elseif sound then
		sound.Looped = nextMode == "Track"
	end
	set({ repeatMode = nextMode })
end

function Music.previous()
	if Music.state.source == "pc" then
		send("previous")
	elseif #tracks > 0 then
		playTrack(trackIndex - 1)
	end
end

function Music.seek(seconds: number)
	local s = Music.state
	if s.source == "pc" then
		send("seek", string.format("%.2f", seconds))
	elseif sound then
		sound.TimePosition = seconds
	end
	set({ position = seconds })
end

--------------------------------------------------------------------------------
-- polling
--------------------------------------------------------------------------------

function Music.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			local data = readHelper()
			Music.helperRunning = data ~= nil
			if data and data.title ~= "" and (data.status == "Playing" or data.status == "Paused") then
				-- the helper only reports changes ~0.4s late; don't snap back
				-- right after a seek or a local play/pause
				local fresh = os.clock() - lastLocal > 1.2
				set({
					source = "pc",
					title = tostring(data.title),
					artist = tostring(data.artist or ""),
					app = appName(tostring(data.app or "")),
					playing = if fresh then data.status == "Playing" else Music.state.playing,
					position = if fresh then (tonumber(data.position) or 0) else Music.position(),
					duration = tonumber(data.duration) or 0,
					cover = coverImage(tostring(data.cover or "")) or onlineCover(tostring(data.title), tostring(data.artist or "")),
					color = hexColor(data.color),
					volume = if fresh then (tonumber(data.volume) or -1) else Music.state.volume,
					shuffle = if fresh then data.shuffle == true else Music.state.shuffle,
					repeatMode = if fresh then tostring(data["repeat"] or "None") else Music.state.repeatMode,
				})
			elseif sound and sound.SoundId ~= "" then
				set({
					source = "songs",
					playing = sound.IsPlaying,
					position = sound.TimePosition,
					duration = sound.TimeLength,
				})
			elseif Music.state.source ~= nil then
				Music.state.source = nil
				Music.state.cover = nil
				Music.state.color = nil
				set({ title = "", artist = "", playing = false, position = 0, duration = 0 })
			end
			task.wait(0.5)
		end
	end)
end

--------------------------------------------------------------------------------
-- install the helper
--------------------------------------------------------------------------------

-- Downloads the helper from your rev.hook server into workspace/rev.hook/Helper.
-- Returns ok, message. Some executors refuse .bat/.ps1 files: then they're
-- saved with .txt added and the message says to rename them.
function Music.install(api: string?): (boolean, string)
	if not fs() then
		return false, "Your executor has no file functions."
	end
	if type(api) ~= "string" or api == "" then
		return false, "No rev.hook server address (run rev.hook through the loader)."
	end
	local ok, source = pcall(function()
		return game:HttpGet(api .. "/helper.ps1")
	end)
	if not ok or type(source) ~= "string" or not string.find(source, "rev.hook helper", 1, true) then
		return false, "Couldn't download the helper from the rev.hook server."
	end
	pcall(function()
		if type(makefolder) == "function" then
			if not isfolder("rev.hook") then
				makefolder("rev.hook")
			end
			if not isfolder(Music.DIR) then
				makefolder(Music.DIR)
			end
		end
	end)
	local renamed = false
	local function put(name, content)
		if pcall(writefile, Music.DIR .. "/" .. name, content) then
			return true
		end
		renamed = true
		return pcall(writefile, Music.DIR .. "/" .. name .. ".txt", content)
	end
	local crlf = string.gsub(source, "\r?\n", "\r\n")
	if not (put("revhook-helper.ps1", crlf) and put("Start-revhook-helper.bat", Music.BAT)) then
		return false, "Couldn't write the helper files."
	end
	if renamed then
		return true,
			"Saved to workspace/rev.hook/Helper with .txt added (your executor blocks .bat/.ps1). Remove the .txt from both names, then run Start-revhook-helper.bat."
	end
	return true, "Saved. Open your executor's workspace > rev.hook > Helper and double-click Start-revhook-helper.bat. Keep its window open."
end

return Music
end

__modules["init"] = function()
-- Lindora with the rev.hook API, so game scripts written for revo.lua run on it
-- unchanged. Two additions for scripts that want them:
--   DependsOn = "flag"   on any element: it slides open while that toggle is on
--   Transparency = 0     on a color picker: adds the transparency bar, Callback(color, transparency)
-- revo.Library is the Lindora library itself, and element.Raw its own element.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")

local Library = require("Library")
local Signal = require("Signal")
local Config = require("Config")
local Live = require("Live")
local Music = require("Music")
local Notify = require("Notify")

local MENU_KEY_FILE = "rev.hook/lindora/menu-key.txt"

local revo = { Version = "0.10.2", Flags = {}, Library = Library, Music = Music, Live = Live }

local count = 0
local function newId()
	count += 1
	return "revo_" .. count
end

local function validKey(name)
	if table.find({ "MB1", "MB2", "MB3" }, name) then
		return name
	end
	local ok, key = pcall(function()
		return (Enum.KeyCode :: any)[name]
	end)
	return ok and key and name or "None"
end

--------------------------------------------------------------------------------
-- Tab
--------------------------------------------------------------------------------

local Tab = {}
Tab.__index = Tab

function Tab:CreateSection(name, column)
	column = column or self._column or (self._heights[1] <= self._heights[2] and 1 or 2)
	self._heights[column] += 2
	self._side = column
	self._box = self.Raw:AddGroupbox({ Name = name, Side = column })
	return { Set = function() end }
end

function Tab:EndSection()
	self._box = nil
end

-- The box the next element goes in
function Tab:_place(options, weight)
	if not self._box then
		self:CreateSection(self.Name)
	end
	self._heights[self._side] += weight or 1

	local parent = options and options.DependsOn and revo.Flags[options.DependsOn]
	if not parent then
		return self._box
	end
	-- the last box is reused so neighbours share it, and the order on the page stays
	local last = self._depbox
	if not (last and last.parent == parent and last.box == self._box and last.at == #self._box.Elements) then
		local inner = self._box:AddDependencyBox()
		inner:SetupDependencies({ { parent.Raw, true } })
		last = { parent = parent, box = self._box, inner = inner, at = #self._box.Elements }
		self._depbox = last
	end
	return last.inner
end

-- `apply(value, ...)` puts a value in the Lindora element, `read()` gets it back
function Tab:_element(kind, options, apply, read)
	local el = {
		Type = kind,
		Name = options.Name or kind,
		Flag = options.Flag,
		Callback = options.Callback,
		_changed = Signal.new(),
	}
	local muted = false
	local function sync(silent)
		el.Value = read()
		el.CurrentValue = el.Value
		if kind == "Dropdown" then
			el.CurrentOption = el.Value
		elseif kind == "Keybind" then
			el.CurrentKeybind = el.Value
		elseif kind == "ColorPicker" then
			el.Color, el.Transparency = el.Value, el.Raw.Transparency
		end
		el._changed:Fire(el.Value)
		if not silent and el.Callback and kind ~= "Keybind" then
			task.spawn(el.Callback, el.Value, el.Transparency)
		end
	end
	function el:Set(value, silent, ...)
		muted = true
		local ok, err = pcall(apply, value, ...)
		muted = false
		if not ok then
			error(err, 2)
		end
		sync(silent)
	end
	-- the person changed it in the menu
	function el._input()
		if not muted and el.Raw then
			sync(false)
		end
	end
	if options.Flag then
		revo.Flags[options.Flag] = el
	end
	return el
end

function Tab:CreateToggle(options)
	options = options or {}
	local el
	el = self:_element("Toggle", options, function(value)
		el.Raw:SetValue(value == true)
	end, function()
		return el.Raw.Value
	end)
	el.Raw = self:_place(options):AddToggle(newId(), { Text = el.Name, Default = options.CurrentValue == true, Callback = el._input })
	el.Value, el.CurrentValue = el.Raw.Value, el.Raw.Value
	if options.Keybind then
		el.Raw:AddKeyPicker(newId(), {
			Text = el.Name,
			Default = validKey(options.Keybind),
			Mode = options.Hold and "Hold" or "Toggle",
			SyncToggleState = true,
		})
	end
	self._window:_toggleAdded(el)
	return el
end

function Tab:CreateSlider(options)
	options = options or {}
	local range = options.Range or { 0, 100 }
	local step = options.Increment or 1
	local places = 0
	while places < 6 and math.abs(step * 10 ^ places - math.round(step * 10 ^ places)) > 1e-6 do
		places += 1
	end
	local function snap(value)
		value = math.clamp(tonumber(value) or range[1], range[1], range[2])
		value = range[1] + math.round((value - range[1]) / step) * step
		return tonumber(string.format("%." .. places .. "f", math.clamp(value, range[1], range[2])))
	end
	local suffix = string.gsub(options.Suffix or "", "^%s+", "")

	local el
	el = self:_element("Slider", options, function(value)
		el.Raw:SetValue(value)
	end, function()
		return el.Raw.Value
	end)
	local raw = self:_place(options, 1.4):AddSlider(newId(), {
		Text = el.Name,
		Default = snap(options.CurrentValue),
		Min = range[1],
		Max = range[2],
		Rounding = places,
		HideMax = true,
		Suffix = if string.match(suffix, "^%a%a") then " " .. suffix else suffix,
		Callback = el._input,
	})
	-- Lindora rounds to decimals, rev.hook sliders to steps such as 5 or 0.05
	local fromX, setValue = raw.GetValueFromXScale, raw.SetValue
	function raw:GetValueFromXScale(x)
		return snap(fromX(self, x))
	end
	function raw:SetValue(value)
		setValue(self, snap(value))
	end
	el.Raw = raw
	el.Value, el.CurrentValue = raw.Value, raw.Value
	return el
end

function Tab:CreateButton(options)
	options = options or {}
	local raw = self:_place(options):AddButton({
		Text = options.Name or "Button",
		Func = function()
			if options.Callback then
				task.spawn(options.Callback)
			end
		end,
	})
	return {
		Type = "Button",
		Raw = raw,
		Set = function(_, text)
			raw:SetText(text)
		end,
	}
end

function Tab:CreateLabel(text)
	local raw = self:_place():AddLabel(tostring(text or ""), true)
	return {
		Type = "Label",
		Raw = raw,
		Set = function(_, value)
			raw:SetText(tostring(value))
		end,
	}
end

function Tab:CreateParagraph(options)
	options = options or {}
	local raw = self:_place(options, 2):AddParagraph({ Title = options.Title or "", Text = options.Content or "" })
	return {
		Type = "Paragraph",
		Raw = raw,
		Set = function(_, new)
			if new.Title then
				raw:SetTitle(new.Title)
			end
			if new.Content then
				raw:SetText(new.Content)
			end
		end,
	}
end

function Tab:CreateDivider()
	self:_place(nil, 0.3):AddDivider()
	return { Set = function() end }
end

function Tab:CreateInput(options)
	options = options or {}
	local el
	el = self:_element("Input", options, function(value)
		el.Raw:SetValue(tostring(value or ""))
	end, function()
		return el.Raw.Value
	end)
	el.Raw = self:_place(options, 1.4):AddInput(newId(), {
		Text = el.Name,
		Default = options.CurrentValue or "",
		Placeholder = options.PlaceholderText or "",
		Finished = true,
		ClearTextOnFocus = false,
		Callback = function()
			el._input()
			if options.RemoveTextAfterFocusLost and el.Raw and el.Raw.Value ~= "" then
				el:Set("", true)
			end
		end,
	})
	el.Value, el.CurrentValue = el.Raw.Value, el.Raw.Value
	return el
end

function Tab:CreateDropdown(options)
	options = options or {}
	local multi = options.MultipleOptions == true
	local function toList(value)
		return if type(value) == "table" then value elseif value == nil then {} else { value }
	end

	local el
	-- a list, in the order of the options, as rev.hook scripts expect
	local function read()
		local value = el.Raw.Value
		if not multi then
			return toList(value)
		end
		local list = {}
		for _, option in el.Raw.Values do
			if value[option] then
				table.insert(list, option)
			end
		end
		return list
	end
	el = self:_element("Dropdown", options, function(value)
		local list = toList(value)
		el.Raw:SetValue(if multi then list else list[1])
	end, read)
	local default = toList(options.CurrentOption)
	el.Options = options.Options or {}
	el.Multi = multi
	el.Raw = self:_place(options, 1.6):AddDropdown(newId(), {
		Text = el.Name,
		Values = el.Options,
		Default = default,
		Multi = multi,
		AllowNull = multi or #default == 0,
		Searchable = #el.Options > 10,
		Callback = el._input,
	})
	function el:Refresh(list)
		self.Options = list or {}
		self.Raw:SetValues(self.Options)
	end
	el.Value = read()
	el.CurrentValue, el.CurrentOption = el.Value, el.Value
	return el
end

function Tab:CreateKeybind(options)
	options = options or {}
	local hold = options.HoldToInteract == true
	local mode = hold and "Hold" or "Press"
	local id = newId()
	local el
	el = self:_element("Keybind", options, function(value)
		-- it waits a frame before it returns
		task.spawn(el.Raw.SetValue, el.Raw, { validKey(value), mode, {} }, true)
	end, function()
		return el.Raw.Value
	end)
	el.Hold = hold
	self:_place(options):AddLabel(el.Name):AddKeyPicker(id, {
		Text = el.Name,
		Default = validKey(options.CurrentKeybind),
		Mode = mode,
		Modes = { mode },
		ChangedCallback = el._input,
		Callback = function()
			if not hold and el.Callback then
				task.spawn(el.Callback)
			end
		end,
	})
	el.Raw = Library.Options[id]
	el.Value, el.CurrentValue, el.CurrentKeybind = el.Raw.Value, el.Raw.Value, el.Raw.Value
	if hold then
		-- Lindora only shows a held key, scripts want to hear about both ends
		local held = false
		local function check()
			local now = el.Raw:GetState()
			if now ~= held then
				held = now
				if el.Callback then
					task.spawn(el.Callback, held)
				end
			end
		end
		Library:GiveSignal(UserInputService.InputBegan:Connect(check))
		Library:GiveSignal(UserInputService.InputEnded:Connect(check))
	end
	return el
end

function Tab:CreateColorPicker(options)
	options = options or {}
	local id = newId()
	local el
	el = self:_element("ColorPicker", options, function(value, transparency)
		assert(typeof(value) == "Color3", "Set expects a Color3")
		el.Raw:SetValueRGB(value, transparency or el.Raw.Transparency)
	end, function()
		return el.Raw.Value
	end)
	self:_place(options):AddLabel(el.Name):AddColorPicker(id, {
		Title = el.Name,
		Default = options.Color or Color3.new(1, 1, 1),
		Transparency = options.Transparency or false,
		Callback = el._input,
	})
	el.Raw = Library.Options[id]
	el.Value, el.CurrentValue, el.Color = el.Raw.Value, el.Raw.Value, el.Raw.Value
	el.Transparency = el.Raw.Transparency
	return el
end

function Tab:CreateColumns()
	return { 1, 2 }
end

function Tab:Into(column, fn)
	local before = self._column
	self._column, self._box = column, nil
	local ok, err = pcall(fn)
	self._column, self._box = before, nil
	if not ok then
		error(err, 2)
	end
end

function Tab:SetTitle(title)
	self.Raw:SetName(title)
end
function Tab:Select()
	self.Raw:ShowTab()
end
-- Lindora has no place for these
function Tab:SetBadge() end
function Tab:SetSubtitle() end
function Tab:AddHeaderButton()
	return { Set = function() end }
end

--------------------------------------------------------------------------------
-- Window
--------------------------------------------------------------------------------

local Window = {}
Window.__index = Window

function Window:CreateTab(name, icon)
	return setmetatable({
		Name = name,
		Raw = self.Raw:AddTab(name, icon and Notify.icon(icon)),
		_window = self,
		_heights = { 0, 0 },
	}, Tab)
end

-- Quick toggles on the Home tab are copies of the real ones
function Window:_toggleAdded(el)
	local home = self._home
	if not home or not el.Flag or home.copying then
		return
	end
	if if home.flags then not table.find(home.flags, el.Flag) else home.count >= 6 then
		return
	end
	home.count += 1
	home.copying = true
	if not home.section then
		home.section = home.tab:CreateSection("Quick toggles", 2)
	end
	local copy = home.tab:CreateToggle({
		Name = el.Name,
		CurrentValue = el.Value,
		Callback = function(value)
			if el.Value ~= value then
				el:Set(value)
			end
		end,
	})
	home.copying = false
	el._changed:Connect(function(value)
		if copy.Value ~= value then
			copy:Set(value, true)
		end
	end)
end

-- The FPS style never had a Home tab
function Window:CreateHomeTab(options)
	if self.Style == "FPS" then
		return nil
	end
	local tab = self:CreateTab("Home", "home")
	tab:CreateSection("Session", 1)
	local label = tab:CreateLabel("")
	self._home = { tab = tab, flags = options and options.QuickToggles, count = 0 }

	local started, frames = os.clock(), 0
	Library:GiveSignal(RunService.RenderStepped:Connect(function()
		frames += 1
	end))
	task.spawn(function()
		while not Library.Unloaded do
			local ok, ping = pcall(function()
				return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) .. " ms"
			end)
			local s = math.floor(os.clock() - started)
			label:Set(string.format(
				"FPS: %d\nPing: %s\nPlayers: %d\nTime: %d:%02d:%02d",
				frames, ok and ping or "?", #Players:GetPlayers(), s // 3600, s // 60 % 60, s % 60
			))
			frames = 0
			task.wait(1)
		end
	end)
	return tab
end

function Window:CreateMusicTab()
	Music.start()
	local tab = self:CreateTab("Music", "music")
	tab:CreateSection("Now playing", 1)
	local cover = tab._box:AddImage(newId(), { Image = "rbxasset://textures/ui/GuiImagePlaceholder.png", Height = 180, Visible = false, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit })
	local song = tab:CreateParagraph({ Title = "Nothing playing" })
	local function clock(s)
		return string.format("%d:%02d", s // 60, s % 60)
	end
	local seek = tab._box:AddSlider(newId(), {
		Text = "Position",
		Default = 0,
		Min = 0,
		Max = 1,
		Rounding = 0,
		FormatDisplayValue = function(slider, value)
			return clock(value) .. " / " .. clock(slider.Max)
		end,
		Callback = function(value)
			Music.seek(value)
		end,
	})
	local play = tab:CreateButton({ Name = "Play / pause", Callback = Music.toggle })
	tab._box:AddButton({ Text = "Previous", Func = Music.previous }):AddButton({ Text = "Next", Func = Music.next })
	local volume = tab:CreateSlider({ Name = "Volume", CurrentValue = 50, Suffix = "%", Callback = function(value)
		Music.setVolume(value / 100)
	end })

	tab:CreateSection("PC helper", 2)
	tab:CreateParagraph({
		Title = "Your PC's music",
		Content = "The helper shows and controls what Windows is playing. It also opens the Discord verify page by itself when the loader needs it.",
	})
	local status = tab:CreateLabel("")
	tab:CreateButton({
		Name = "Install the PC helper",
		Callback = function()
			local ok, message = revo:InstallHelper()
			Notify.show({ Title = ok and "Helper saved" or "Helper not installed", Content = message, Icon = "info", Duration = 9 })
		end,
	})

	local function paint(s)
		song:Set({ Title = s.source and s.title or "Nothing playing", Content = s.source and s.artist or "Play something, or run the PC helper." })
		play:Set(s.playing and "Pause" or "Play")
		if s.cover then
			cover:SetImage(s.cover)
		end
		cover:SetVisible(s.cover ~= nil)
	end
	Music.changed:Connect(function(s)
		if not Library.Unloaded then
			paint(s)
		end
	end)
	paint(Music.state)
	task.spawn(function()
		while not Library.Unloaded do
			if Library.CanDrag then -- not while a slider is held
				local s = Music.state
				seek.Max = math.max(math.floor(s.duration), 1)
				seek.Value = math.clamp(math.floor(Music.position()), 0, seek.Max)
				seek:Display()
				if s.volume >= 0 then
					volume:Set(s.volume * 100, true)
				end
			end
			status:Set(Music.helperRunning and "Helper: running" or "Helper: not running")
			task.wait(1)
		end
	end)
	return tab
end

function Window:CreateConfigTab(name)
	local tab = self:CreateTab(name or "Configs", "folder")
	if not Config.available() then
		tab:CreateLabel("This executor can't save files.")
		return tab
	end
	Config.profileControls(tab, revo)()
	Live.section(tab, revo, 2)
	return tab
end

function Window:CreateAppearanceTab(name)
	local tab = self:CreateTab(name or "Settings", "settings")
	tab:CreateSection("Menu", 1)
	local id = newId()
	tab._box:AddLabel("Menu key"):AddKeyPicker(id, {
		Text = "Menu key",
		Default = Library.ToggleKeybind.Value,
		NoUI = true,
		ChangedCallback = function()
			pcall(writefile, MENU_KEY_FILE, Library.Options[id].Value)
		end,
	})
	Library.ToggleKeybind = Library.Options[id]
	tab:CreateToggle({ Name = "Keybind list", CurrentValue = Library.KeybindFrame.Visible, Callback = function(value)
		Library.KeybindFrame.Visible = value
	end })
	tab:CreateToggle({ Name = "Custom cursor", CurrentValue = Library.ShowCustomCursor, Callback = function(value)
		Library.ShowCustomCursor = value
	end })
	if Config.available() then
		local ThemeManager = require("ThemeManager")
		ThemeManager:SetLibrary(Library)
		ThemeManager:SetFolder("rev.hook/lindora")
		ThemeManager:ApplyToGroupbox(tab.Raw:AddRightGroupbox("Themes"))
	end
	return tab
end

function Window:Toggle()
	Library:Toggle()
end
function Window:SetMinimized(on)
	self.Raw:SetMinimized(on)
end
function Window:SetOpacity(opacity)
	Library:SetWindowTransparency(1 - opacity)
end
function Window:SetKeybind(key)
	Library.ToggleKeybind = { Type = "KeyPicker", Value = validKey(if typeof(key) == "EnumItem" then key.Name else key) }
end
function Window:Destroy()
	Library:Unload()
end
-- Only revo.lua has these
function Window:CreateTabGroup() end
function Window:SetWidget() end
function Window:EditWidgets() end
function Window:OpenPalette() end
function Window:SetScale() end
function Window:SetBlur() end

--------------------------------------------------------------------------------
-- revo
--------------------------------------------------------------------------------

function revo:CreateWindow(settings)
	settings = settings or {}
	local context = settings.Context or revoContext or {} -- the backend puts revoContext above the library
	self.Context = context
	local window = setmetatable({ Style = settings.Style or "Main", Context = context, Settings = settings }, Window)

	window:SetKeybind(settings.Keybind or settings.ToggleKey or (window.Style == "FPS" and "Insert" or "RightShift"))
	pcall(function()
		local saved = isfile(MENU_KEY_FILE) and validKey(readfile(MENU_KEY_FILE))
		if saved and saved ~= "None" then
			window:SetKeybind(saved)
		end
	end)

	window.Raw = Library:CreateWindow({
		Title = settings.Name or "rev.hook",
		Subtitle = context.game,
		Center = true,
		AutoShow = true,
		NotifySide = "Right",
	})
	if context.discord then
		window.Raw:SetProfile({
			Name = context.discord,
			Status = context.tier and (string.upper(string.sub(context.tier, 1, 1)) .. string.sub(context.tier, 2)),
			Image = context.avatar,
		})
	end
	Live.start(context)
	return window
end

function revo:Notify(options)
	Notify.show(options)
end

function revo:SaveConfiguration(name)
	local ok, result = Config.save(self, name)
	if ok then
		Config.current = result
		Notify.show({ Title = "Config saved", Content = result, Icon = "file", Duration = 3 })
	end
	return ok, result
end

-- Without a name: this game's autoload profile
function revo:LoadConfiguration(name)
	local target = name or Config.getAutoload()
	if not target then
		return false
	end
	local ok, applied, skipped = Config.load(self, target)
	if ok then
		Config.current = target
		local note = skipped and skipped > 0 and (" (" .. skipped .. " skipped)") or ""
		Notify.show({ Title = "Config loaded", Content = target .. " · " .. tostring(applied) .. " settings applied" .. note, Icon = "check", Duration = 3 })
	else
		Notify.show({ Title = "Config not loaded", Content = tostring(applied), Icon = "info", Duration = 4 })
	end
	return ok
end

function revo:ListConfigurations()
	return Config.list()
end
function revo:DeleteConfiguration(name)
	return Config.delete(name)
end
function revo:RenameConfiguration(old, new)
	return Config.rename(old, new)
end
function revo:SetAutoloadConfiguration(name)
	return Config.setAutoload(name)
end
function revo:GetAutoloadConfiguration()
	return Config.getAutoload()
end

function revo:SetPlaylist(tracks)
	Music.setTracks(tracks)
	Music.start()
end
function revo:InstallHelper(api)
	return Music.install(api or (self.Context and self.Context.api))
end
function revo:SetReducedMotion(on)
	Library:SetAnimationSpeed(on and 0 or 1)
end
-- Only revo.lua has the on-screen stat and target log widgets
function revo:SetStat() end
function revo:LogTarget() end

return revo
end

return require("init")
