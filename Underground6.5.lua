
-- UNDERGROUND V6.5
-- Roblox Studio | LocalScript
-- StarterPlayer > StarterPlayerScripts

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

-- SETTINGS
local DURATION = 2
local COOLDOWN = 3
local SPEED = 50
local DEPTH = 5
local RISE_TIME = 1.5
local DOWN_TIME = 0.45
local UI_UPDATE = 0.02

local busy = false

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "UndergroundV65"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Name = "UndergroundButton"
button.Size = UDim2.fromOffset(125, 45)
button.Position = UDim2.new(0.68, 0, 0.70, 0)
button.BackgroundColor3 = Color3.fromRGB(15, 35, 65)
button.TextColor3 = Color3.new(1, 1, 1)
button.TextScaled = true
button.Text = "UNDERGROUND"
button.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = button

-- GENANGAN AIR
local function makePuddle(position)
    local puddle = Instance.new("Part")
    puddle.Name = "UndergroundTrail"
    puddle.Shape = Enum.PartType.Cylinder
    puddle.Size = Vector3.new(0.12, 3, 3)
    puddle.CFrame = CFrame.new(position)
        * CFrame.Angles(0, 0, math.rad(90))
    puddle.Anchored = true
    puddle.CanCollide = false
    puddle.Material = Enum.Material.Neon
    puddle.Color = Color3.fromRGB(0, 170, 255)
    puddle.Transparency = 0.3
    puddle.Parent = workspace

    TweenService:Create(
        puddle,
        TweenInfo.new(1.2),
        {
            Transparency = 1,
            Size = Vector3.new(0.05, 4, 4)
        }
    ):Play()

    task.delay(1.3, function()
        puddle:Destroy()
    end)
end

-- RESTORE CHARACTER
local function restoreCharacter(
    root,
    humanoid,
    collisionStates,
    oldSpeed,
    oldJumpPower,
    oldAutoRotate,
    oldCameraOffset
)
    if not root or not root.Parent then return end

    for part, oldCollision in pairs(collisionStates) do
        if part.Parent then
            part.CanCollide = oldCollision
        end
    end

    root.Anchored = false
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero

    if humanoid and humanoid.Parent then
        humanoid.PlatformStand = false
        humanoid.Sit = false
        humanoid.AutoRotate = oldAutoRotate
        humanoid.WalkSpeed = oldSpeed
        humanoid.JumpPower = oldJumpPower
        humanoid.CameraOffset = oldCameraOffset

        humanoid:ChangeState(
            Enum.HumanoidStateType.GettingUp
        )
    end
end

-- ACTIVATE SKILL
local function activate()
    if busy then return end

    local character = player.Character
    if not character then return end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")

    if not humanoid or not root or humanoid.Health <= 0 then
        return
    end

    busy = true
    button.Active = false

    local oldSpeed = humanoid.WalkSpeed
    local oldJumpPower = humanoid.JumpPower
    local oldAutoRotate = humanoid.AutoRotate
    local oldCameraOffset = humanoid.CameraOffset

    -- DETEKSI TANAH
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character}

    local result = workspace:Raycast(
        root.Position,
        Vector3.new(0, -100, 0),
        params
    )

    local groundY = result and result.Position.Y
        or root.Position.Y - 3

    local standOffset = humanoid.HipHeight + root.Size.Y / 2

    if humanoid.RigType == Enum.HumanoidRigType.R6 then
        standOffset += 1
    end

    local standY = groundY + standOffset

    -- SIMPAN COLLISION DAN AKTIFKAN NOCLIP
    local collisionStates = {}

    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            collisionStates[part] = part.CanCollide
            part.CanCollide = false
        end
    end

    humanoid.AutoRotate = false
    humanoid.WalkSpeed = 0
    humanoid.JumpPower = 0

    -- MASUK TANAH
    root.Anchored = true

    local downTween = TweenService:Create(
        root,
        TweenInfo.new(
            DOWN_TIME,
            Enum.EasingStyle.Quad,
            Enum.EasingDirection.In
        ),
        {
            CFrame = CFrame.new(
                root.Position.X,
                groundY - DEPTH,
                root.Position.Z
            )
        }
    )

    downTween:Play()
    downTween.Completed:Wait()

    if not root.Parent or humanoid.Health <= 0 then
        restoreCharacter(
            root, humanoid, collisionStates,
            oldSpeed, oldJumpPower,
            oldAutoRotate, oldCameraOffset
        )

        busy = false
        button.Active = true
        button.Text = "UNDERGROUND"
        return
    end

    -- KAMERA
    local camera = workspace.CurrentCamera
    camera.CameraType = Enum.CameraType.Custom
    camera.CameraSubject = humanoid
    humanoid.CameraOffset = Vector3.new(0, 12, 0)

    -- SKILL 2 DETIK
    local startTime = os.clock()
    local uiTimer = 0
    local puddleTimer = 0

    button.Text = "UNDERGROUND 2.0"

    while os.clock() - startTime < DURATION
        and root.Parent
        and humanoid.Health > 0 do

        local dt = RunService.Heartbeat:Wait()

        -- GERAK BAWAH TANAH
        local direction = humanoid.MoveDirection

        if direction.Magnitude > 0 then
            local movement = Vector3.new(
                direction.X,
                0,
                direction.Z
            ).Unit * SPEED * dt

            root.CFrame += movement
        end

        -- GENANGAN AIR
        puddleTimer += dt

        if puddleTimer >= 0.15 then
            puddleTimer = 0

            makePuddle(Vector3.new(
                root.Position.X,
                groundY + 0.06,
                root.Position.Z
            ))
        end

        -- COUNTDOWN RESPONSIF
        uiTimer += dt

        if uiTimer >= UI_UPDATE then
            uiTimer = 0

            local remaining = math.max(
                0,
                DURATION - (os.clock() - startTime)
            )

            button.Text = "UNDERGROUND "
                .. string.format("%.1f", remaining)
        end
    end

    if not root.Parent or humanoid.Health <= 0 then
        button.Text = "UNDERGROUND"
        button.Active = true
        busy = false
        return
    end

    -- PLATFORM NAIK
    local platform = Instance.new("Part")
    platform.Name = "RisePlatform"
    platform.Size = Vector3.new(5, 0.5, 5)
    platform.Anchored = true
    platform.CanCollide = false
    platform.Material = Enum.Material.Neon
    platform.Color = Color3.fromRGB(0, 170, 255)

    platform.CFrame = CFrame.new(
        root.Position.X,
        root.Position.Y - 3,
        root.Position.Z
    )

    platform.Parent = workspace

    -- ANIMASI NAIK
    local riseInfo = TweenInfo.new(
        RISE_TIME,
        Enum.EasingStyle.Quint,
        Enum.EasingDirection.Out
    )

    local rootTween = TweenService:Create(
        root,
        riseInfo,
        {
            CFrame = CFrame.new(
                root.Position.X,
                standY,
                root.Position.Z
            )
        }
    )

    local platformTween = TweenService:Create(
        platform,
        riseInfo,
        {
            CFrame = CFrame.new(
                root.Position.X,
                standY - 3,
                root.Position.Z
            )
        }
    )

    rootTween:Play()
    platformTween:Play()
    rootTween.Completed:Wait()

    platform:Destroy()

    -- NOCLIP MATI SETELAH NAIK
    restoreCharacter(
        root, humanoid, collisionStates,
        oldSpeed, oldJumpPower,
        oldAutoRotate, oldCameraOffset
    )

    -- COOLDOWN 3 DETIK
    local cdEnd = os.clock() + COOLDOWN

    while os.clock() < cdEnd do
        local remaining = math.max(
            0,
            cdEnd - os.clock()
        )

        button.Text = "CD "
            .. string.format("%.1f", remaining)

        task.wait(UI_UPDATE)
    end

    button.Text = "UNDERGROUND"
    button.Active = true
    busy = false
end

button.Activated:Connect(activate)
