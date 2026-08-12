--========================================================
-- MR. MEESEEKS TOOL
-- FULL MULTI-MEESEEKS VERSION
-- MOBILE + PC
--
-- FEATURES:
--   UNLIMITED MEESEEKS
--   MULTIPLE MEESEEKS AT ONCE
--   SPAWN ONE / MANY
--   STAND
--   WALK
--   FOLLOW
--   POINT
--   WALL
--   CLIMBABLE WALL
--   TOOL RESTORES AFTER DEATH
--   MEESEEKS SURVIVE PLAYER DEATH
--========================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer

--========================================================
-- SETTINGS
--========================================================

local TOOL_NAME = "Mr. Meeseeks"

local BLUE = Color3.fromRGB(45,150,255)
local BLUE_DARK = Color3.fromRGB(20,90,180)
local BLUE_LIGHT = Color3.fromRGB(100,200,255)

local HAIR = Color3.fromRGB(190,85,35)

local BLACK = Color3.fromRGB(12,12,15)
local WHITE = Color3.fromRGB(245,245,245)

local WALK_SPEED = 7

local MAX_WALL_WIDTH = 30
local MAX_WALL_HEIGHT = 30

local WALL_SPACING_X = 2.0
local WALL_SPACING_Y = 3.05

local WALL_DISTANCE = 6

local CLIMB_SPEED = 8
local CLIMB_DISTANCE = 4.5

--========================================================
-- STATE
--========================================================

local Tool = nil
local MainButton = nil

-- Последний созданный Мисикс
local CurrentMeeseeks = nil
local CurrentHumanoid = nil

-- ВСЕ МИСИКСЫ
local AllMeeseeks = {}

local WallFolder = nil
local WallModels = {}

local Mode = "STAND"

local Climbing = false
local ClimbDirection = 0

local WalkConnection = nil
local PointConnection = nil
local FollowConnection = nil
local ClimbConnection = nil

local TargetPoint = nil

local GUI = nil
local Panel = nil
local ModeText = nil

local WidthBox = nil
local HeightBox = nil

local WallWidth = 6
local WallHeight = 8

--========================================================
-- HELPERS
--========================================================

local function getCharacter()

	local character = Player.Character

	if not character then
		return nil
	end

	return character
end

local function getRoot()

	local character = getCharacter()

	if not character then
		return nil
	end

	return character:FindFirstChild("HumanoidRootPart")
end

local function makePart(parent, name, size, color, cf, shape)

	local p = Instance.new("Part")

	p.Name = name
	p.Size = size
	p.Color = color
	p.CFrame = cf

	p.Material = Enum.Material.SmoothPlastic

	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth

	p.CanCollide = true
	p.CanTouch = true
	p.CanQuery = true

	if shape then
		p.Shape = shape
	end

	p.Parent = parent

	return p
end

local function weld(a,b)

	local w = Instance.new("WeldConstraint")

	w.Part0 = a
	w.Part1 = b

	w.Parent = a

	return w
end

--========================================================
-- FACE
--========================================================

local function createEye(model, head, offset)

	local eye = makePart(
		model,
		"Eye",
		Vector3.new(0.38,0.48,0.18),
		WHITE,
		head.CFrame * CFrame.new(offset.X,offset.Y,-0.88),
		Enum.PartType.Ball
	)

	eye.CanCollide = false
	eye.Massless = true

	weld(head,eye)

	local pupil = makePart(
		model,
		"Pupil",
		Vector3.new(0.14,0.22,0.08),
		BLACK,
		eye.CFrame * CFrame.new(0,0,-0.10),
		Enum.PartType.Ball
	)

	pupil.CanCollide = false
	pupil.Massless = true

	weld(eye,pupil)

end

--========================================================
-- HAIR
--========================================================

local function createHair(model,head)

	local cap = makePart(
		model,
		"OrangeHair",
		Vector3.new(2.25,0.85,2.25),
		HAIR,
		head.CFrame * CFrame.new(0,0.65,0),
		Enum.PartType.Ball
	)

	cap.CanCollide = false
	cap.Massless = true

	weld(head,cap)

	for i = 1,10 do

		local angle = math.pi * 2 / 10 * i

		local x = math.cos(angle) * 0.95
		local z = math.sin(angle) * 0.95

		local spike = makePart(
			model,
			"HairSpike",
			Vector3.new(0.52,0.78,0.52),
			HAIR,
			head.CFrame *
			CFrame.new(x,0.55,z) *
			CFrame.Angles(
				math.rad(math.random(-20,20)),
				0,
				math.rad(math.random(-20,20))
			),
			Enum.PartType.Ball
		)

		spike.CanCollide = false
		spike.Massless = true

		weld(head,spike)

	end
end

--========================================================
-- REGISTER MEESEEKS
--========================================================

local function registerMeeseeks(model, humanoid)

	table.insert(AllMeeseeks,{
		Model = model,
		Humanoid = humanoid
	})

	CurrentMeeseeks = model
	CurrentHumanoid = humanoid

	-- Удаляем запись только если этот Мисикс реально исчез
	model.AncestryChanged:Connect(function(_, parent)

		if parent ~= nil then
			return
		end

		for i,data in ipairs(AllMeeseeks) do

			if data.Model == model then

				table.remove(AllMeeseeks,i)
				break

			end

		end

		if CurrentMeeseeks == model then

			CurrentMeeseeks = nil
			CurrentHumanoid = nil

			-- Берём последнего оставшегося
			if #AllMeeseeks > 0 then

				local last =
					AllMeeseeks[#AllMeeseeks]

				if last.Model
					and last.Model.Parent
				then

					CurrentMeeseeks =
						last.Model

					CurrentHumanoid =
						last.Humanoid

				end
			end
		end

	end)

	if humanoid then

		humanoid.Died:Connect(function()

			for i,data in ipairs(AllMeeseeks) do

				if data.Model == model then

					table.remove(AllMeeseeks,i)
					break

				end

			end

		end)

	end

	return model,humanoid
end

--========================================================
-- CREATE MEESEEKS
--========================================================

local function createMeeseeks(position, anchored, parent)

	local model = Instance.new("Model")

	model.Name = "Mr_Meeseeks"

	model.Parent = parent or workspace

	-- ROOT
	local root = makePart(
		model,
		"HumanoidRootPart",
		Vector3.new(1.35,2.3,0.95),
		BLUE,
		CFrame.new(position)
	)

	root.Transparency = 1
	root.Anchored = anchored

	model.PrimaryPart = root

	-- HUMANOID
	local humanoid = Instance.new("Humanoid")

	humanoid.Name = "MeeseeksHumanoid"

	humanoid.WalkSpeed = WALK_SPEED
	humanoid.JumpPower = 0
	humanoid.AutoRotate = true

	humanoid.DisplayDistanceType =
		Enum.HumanoidDisplayDistanceType.None

	humanoid.Parent = model

	-- TORSO
	local torso = makePart(
		model,
		"Torso",
		Vector3.new(1.55,2.05,1),
		BLUE,
		root.CFrame * CFrame.new(0,0.15,0)
	)

	torso.Massless = true
	torso.Anchored = anchored

	weld(root,torso)

	-- HEAD
	local head = makePart(
		model,
		"Head",
		Vector3.new(2.1,2.1,2.1),
		BLUE,
		root.CFrame * CFrame.new(0,1.75,0),
		Enum.PartType.Ball
	)

	head.Massless = true
	head.Anchored = anchored

	weld(root,head)

	-- FACE
	createEye(
		model,
		head,
		Vector3.new(-0.46,0.15,0)
	)

	createEye(
		model,
		head,
		Vector3.new(0.46,0.15,0)
	)

	local mouth = makePart(
		model,
		"Mouth",
		Vector3.new(0.85,0.17,0.12),
		BLACK,
		head.CFrame * CFrame.new(0,-0.48,-0.88)
	)

	mouth.CanCollide = false
	mouth.Massless = true

	weld(head,mouth)

	-- HAIR
	createHair(model,head)

	-- LEFT ARM
	local leftArm = makePart(
		model,
		"LeftArm",
		Vector3.new(0.52,1.8,0.52),
		BLUE,
		root.CFrame *
		CFrame.new(-1,0.1,0) *
		CFrame.Angles(
			0,
			0,
			math.rad(-8)
		),
		Enum.PartType.Ball
	)

	leftArm.Massless = true
	leftArm.Anchored = anchored

	weld(root,leftArm)

	-- RIGHT ARM
	local rightArm = makePart(
		model,
		"RightArm",
		Vector3.new(0.52,1.8,0.52),
		BLUE,
		root.CFrame *
		CFrame.new(1,0.1,0) *
		CFrame.Angles(
			0,
			0,
			math.rad(8)
		),
		Enum.PartType.Ball
	)

	rightArm.Massless = true
	rightArm.Anchored = anchored

	weld(root,rightArm)

	-- LEFT HAND
	local leftHand = makePart(
		model,
		"LeftHand",
		Vector3.new(0.62,0.62,0.62),
		BLUE,
		root.CFrame *
		CFrame.new(-1,-0.8,0),
		Enum.PartType.Ball
	)

	leftHand.Massless = true
	leftHand.Anchored = anchored

	weld(root,leftHand)

	-- RIGHT HAND
	local rightHand = makePart(
		model,
		"RightHand",
		Vector3.new(0.62,0.62,0.62),
		BLUE,
		root.CFrame *
		CFrame.new(1,-0.8,0),
		Enum.PartType.Ball
	)

	rightHand.Massless = true
	rightHand.Anchored = anchored

	weld(root,rightHand)

	-- LEFT LEG
	local leftLeg = makePart(
		model,
		"LeftLeg",
		Vector3.new(0.62,1.55,0.62),
		BLUE,
		root.CFrame *
		CFrame.new(-0.45,-1.55,0),
		Enum.PartType.Ball
	)

	leftLeg.Massless = true
	leftLeg.Anchored = anchored

	weld(root,leftLeg)

	-- RIGHT LEG
	local rightLeg = makePart(
		model,
		"RightLeg",
		Vector3.new(0.62,1.55,0.62),
		BLUE,
		root.CFrame *
		CFrame.new(0.45,-1.55,0),
		Enum.PartType.Ball
	)

	rightLeg.Massless = true
	rightLeg.Anchored = anchored

	weld(root,rightLeg)

	-- HIGHLIGHT
	local highlight = Instance.new("Highlight")

	highlight.FillColor = BLUE
	highlight.FillTransparency = 0.55

	highlight.OutlineColor = BLUE_LIGHT
	highlight.OutlineTransparency = 0.2

	highlight.Parent = model

	return model,humanoid
end

--========================================================
-- CLEANUP CONNECTIONS
--========================================================

local function disconnect(connection)

	if connection then

		if typeof(connection) == "RBXScriptConnection" then

			connection:Disconnect()

		elseif type(connection) == "table"
			and connection.Disconnect
		then

			connection:Disconnect()

		end

	end

	return nil
end

local function stopAllMovement()

	WalkConnection =
		disconnect(WalkConnection)

	PointConnection =
		disconnect(PointConnection)

	FollowConnection =
		disconnect(FollowConnection)

end

--========================================================
-- REMOVE CURRENT MEESEEKS
--========================================================

local function destroySingle()

	stopAllMovement()

	if CurrentMeeseeks then

		local target =
			CurrentMeeseeks

		for i,data in ipairs(AllMeeseeks) do

			if data.Model == target then

				table.remove(AllMeeseeks,i)
				break

			end

		end

		if target.Parent then
			target:Destroy()
		end

	end

	CurrentMeeseeks = nil
	CurrentHumanoid = nil
	TargetPoint = nil

	-- Выбираем предыдущего
	if #AllMeeseeks > 0 then

		local last =
			AllMeeseeks[#AllMeeseeks]

		if last.Model
			and last.Model.Parent
		then

			CurrentMeeseeks =
				last.Model

			CurrentHumanoid =
				last.Humanoid

		end
	end
end

--========================================================
-- REMOVE ALL
--========================================================

local function destroyAllMeeseeks()

	stopAllMovement()

	for _,data in ipairs(AllMeeseeks) do

		if data.Model
			and data.Model.Parent
		then

			data.Model:Destroy()

		end

	end

	table.clear(AllMeeseeks)

	CurrentMeeseeks = nil
	CurrentHumanoid = nil
	TargetPoint = nil

end

--========================================================
-- DESTROY WALL
--========================================================

local function destroyWall()

	Climbing = false
	ClimbDirection = 0

	if WallFolder then
		WallFolder:Destroy()
	end

	WallFolder = nil
	WallModels = {}

end

--========================================================
-- GROUND
--========================================================

local function getGroundPosition(origin)

	local params = RaycastParams.new()

	params.FilterType =
		Enum.RaycastFilterType.Exclude

	local ignore = {}

	if Player.Character then
		table.insert(
			ignore,
			Player.Character
		)
	end

	if WallFolder then
		table.insert(
			ignore,
			WallFolder
		)
	end

	params.FilterDescendantsInstances =
		ignore

	local result =
		workspace:Raycast(
			origin +
			Vector3.new(0,30,0),

			Vector3.new(0,-100,0),

			params
		)

	if result then
		return result.Position
	end

	return origin
end

--========================================================
-- SPAWN ONE
--========================================================

local function spawnAnotherMeeseeks()

	local root = getRoot()

	if not root then
		return
	end

	local angle =
		math.random() *
		math.pi *
		2

	local distance =
		math.random(5,9)

	local position =
		root.Position +
		Vector3.new(
			math.cos(angle) * distance,
			0,
			math.sin(angle) * distance
		)

	local ground =
		getGroundPosition(position)

	local model,humanoid =
		createMeeseeks(
			ground +
			Vector3.new(0,1.55,0),
			false,
			workspace
		)

	registerMeeseeks(
		model,
		humanoid
	)

end

--========================================================
-- SPAWN MANY
--========================================================

local function spawnManyMeeseeks(amount)

	amount =
		math.clamp(
			math.floor(
				tonumber(amount) or 1
			),
			1,
			1000
		)

	for i = 1,amount do

		spawnAnotherMeeseeks()

		task.wait(0.03)

	end
end

--========================================================
-- CREATE WALL
--========================================================

local function createWall(width,height)

	destroyWall()

	local root = getRoot()

	if not root then
		return
	end

	width =
		math.clamp(
			math.floor(
				tonumber(width) or WallWidth
			),
			1,
			MAX_WALL_WIDTH
		)

	height =
		math.clamp(
			math.floor(
				tonumber(height) or WallHeight
			),
			1,
			MAX_WALL_HEIGHT
		)

	WallWidth = width
	WallHeight = height

	WallFolder =
		Instance.new("Folder")

	WallFolder.Name =
		"MeeseeksWall"

	WallFolder.Parent =
		workspace

	local forward =
		root.CFrame.LookVector

	local right =
		root.CFrame.RightVector

	local groundOrigin =
		root.Position +
		forward * WALL_DISTANCE

	local ground =
		getGroundPosition(
			groundOrigin
		)

	local firstY =
		ground.Y + 1.55

	local horizontalCenter =
		ground

	for row = 1,height do

		for column = 1,width do

			local x =
				(
					column -
					(width + 1) / 2
				) *
				WALL_SPACING_X

			local y =
				(row - 1) *
				WALL_SPACING_Y

			local position =
				horizontalCenter +
				right * x +
				Vector3.new(
					0,
					firstY -
					ground.Y +
					y,
					0
				)

			local model =
				createMeeseeks(
					position,
					true,
					WallFolder
				)

			table.insert(
				WallModels,
				model
			)

		end
	end

	-- WALL BASE
	local floor =
		Instance.new("Part")

	floor.Name =
		"WallBase"

	floor.Size =
		Vector3.new(
			width *
			WALL_SPACING_X +
			2,
			0.25,
			2
		)

	floor.Transparency = 1

	floor.Anchored = true

	floor.CanCollide = true

	floor.CFrame =
		CFrame.lookAt(
			ground +
			Vector3.new(0,0.1,0),

			ground + forward
		)

	floor.Parent =
		WallFolder

end

--========================================================
-- CREATE STANDING
--========================================================

local function createStandingMeeseeks()

	local root = getRoot()

	if not root then
		return
	end

	local position =
		root.Position +
		root.CFrame.LookVector *
		6

	local ground =
		getGroundPosition(
			position
		)

	local model,humanoid =
		createMeeseeks(
			ground +
			Vector3.new(0,1.55,0),
			false,
			workspace
		)

	registerMeeseeks(
		model,
		humanoid
	)

end

--========================================================
-- WALK
--========================================================

local function startWalking()

	if not CurrentHumanoid then
		return
	end

	local nextMove = 0
	local target = nil

	WalkConnection =
		RunService.Heartbeat:Connect(
			function()

				if Mode ~= "WALK" then
					return
				end

				if not CurrentMeeseeks then
					return
				end

				if not CurrentMeeseeks.PrimaryPart then
					return
				end

				if os.clock() < nextMove then
					return
				end

				if target then

					local distance =
						(
							CurrentMeeseeks.PrimaryPart.Position -
							target
						).Magnitude

					if distance > 2.5 then
						return
					end

				end

				local origin =
					CurrentMeeseeks.PrimaryPart.Position

				local angle =
					math.random() *
					math.pi *
					2

				local distance =
					math.random(7,20)

				target =
					origin +
					Vector3.new(
						math.cos(angle) *
						distance,

						0,

						math.sin(angle) *
						distance
					)

				CurrentHumanoid:MoveTo(
					target
				)

				nextMove =
					os.clock() +
					math.random(1,3)

			end
		)

end

--========================================================
-- FOLLOW
--========================================================

local function startFollow()

	if not CurrentHumanoid then
		return
	end

	FollowConnection =
		RunService.Heartbeat:Connect(
			function()

				if Mode ~= "COMMAND" then
					return
				end

				if not CurrentMeeseeks then
					return
				end

				local root =
					getRoot()

				if not root then
					return
				end

				local target =
					root.Position -
					root.CFrame.LookVector *
					4

				CurrentHumanoid:MoveTo(
					target
				)

			end
		)

end

--========================================================
-- POINT
--========================================================

local function setTargetFromScreen()

	if Mode ~= "POINT" then
		return
	end

	local camera =
		workspace.CurrentCamera

	if not camera then
		return
	end

	local viewport =
		camera.ViewportSize

	local ray =
		camera:ViewportPointToRay(
			viewport.X / 2,
			viewport.Y / 2
		)

	local params =
		RaycastParams.new()

	params.FilterType =
		Enum.RaycastFilterType.Exclude

	params.FilterDescendantsInstances = {
		Player.Character,
		CurrentMeeseeks
	}

	local result =
		workspace:Raycast(
			ray.Origin,
			ray.Direction * 500,
			params
		)

	if result then

		TargetPoint =
			result.Position

		if CurrentHumanoid then

			CurrentHumanoid:MoveTo(
				TargetPoint
			)

		end

	end
end

local function startPointMode()

	if not CurrentHumanoid then
		return
	end

	local mouse =
		Player:GetMouse()

	local clickConnection

	clickConnection =
		mouse.Button1Down:Connect(
			function()

				if Mode ~= "POINT" then
					return
				end

				if not CurrentHumanoid then
					return
				end

				if mouse.Hit then

					TargetPoint =
						mouse.Hit.Position

					CurrentHumanoid:MoveTo(
						TargetPoint
					)

				end

			end
		)

	PointConnection = {

		Disconnect = function()

			if clickConnection then
				clickConnection:Disconnect()
			end

		end

	}

end

--========================================================
-- CLIMB
--========================================================

local function startClimbing()

	if Mode ~= "WALL" then
		return
	end

	if not WallFolder then
		return
	end

	local character =
		Player.Character

	if not character then
		return
	end

	local humanoid =
		character:FindFirstChildOfClass(
			"Humanoid"
		)

	local root =
		character:FindFirstChild(
			"HumanoidRootPart"
		)

	if not humanoid or not root then
		return
	end

	local nearest = nil
	local nearestDistance =
		math.huge

	for _,model in ipairs(WallModels) do

		if model
			and model.PrimaryPart
		then

			local d =
				(
					root.Position -
					model.PrimaryPart.Position
				).Magnitude

			if d < nearestDistance then

				nearestDistance = d
				nearest = model

			end
		end
	end

	if not nearest then
		return
	end

	if nearestDistance >
		CLIMB_DISTANCE
	then
		return
	end

	Climbing = true

	humanoid.AutoRotate = false

	local wallPos =
		nearest.PrimaryPart.Position

	local wallFlat =
		Vector3.new(
			wallPos.X,
			root.Position.Y,
			wallPos.Z
		)

	local direction =
		wallFlat -
		root.Position

	if direction.Magnitude > 0.1 then

		direction =
			direction.Unit

		root.CFrame =
			CFrame.lookAt(
				wallFlat -
				direction * 1.8,
				wallFlat
			)

	end
end

local function stopClimbing()

	Climbing = false
	ClimbDirection = 0

	local character =
		Player.Character

	if not character then
		return
	end

	local humanoid =
		character:FindFirstChildOfClass(
			"Humanoid"
		)

	if humanoid then
		humanoid.AutoRotate = true
	end

end

--========================================================
-- CLIMB UPDATE
--========================================================

ClimbConnection =
	RunService.RenderStepped:Connect(
		function(dt)

			if not Climbing then
				return
			end

			if Mode ~= "WALL" then

				stopClimbing()

				return
			end

			local root =
				getRoot()

			if not root then
				return
			end

			local nearest = nil
			local nearestDistance =
				math.huge

			for _,model in ipairs(WallModels) do

				if model
					and model.PrimaryPart
				then

					local d =
						(
							root.Position -
							model.PrimaryPart.Position
						).Magnitude

					if d < nearestDistance then

						nearestDistance = d
						nearest = model

					end

				end
			end

			if not nearest then

				stopClimbing()

				return
			end

			if nearestDistance >
				CLIMB_DISTANCE + 2
			then

				stopClimbing()

				return
			end

			if ClimbDirection ~= 0 then

				root.CFrame =
					root.CFrame +
					Vector3.new(
						0,
						ClimbDirection *
						CLIMB_SPEED *
						dt,
						0
					)

			end

			local wallPos =
				nearest.PrimaryPart.Position

			local flat =
				Vector3.new(
					wallPos.X,
					root.Position.Y,
					wallPos.Z
				)

			if
				(flat - root.Position).Magnitude
				> 0.1
			then

				root.CFrame =
					CFrame.lookAt(
						root.Position,
						flat
					)

			end

		end
	)

--========================================================
-- MODE TEXT
--========================================================

local function updateModeText()

	if not ModeText then
		return
	end

	if Mode == "STAND" then

		ModeText.Text =
			"РЕЖИМ: СТОИТ"

	elseif Mode == "WALK" then

		ModeText.Text =
			"РЕЖИМ: ХОДИТ"

	elseif Mode == "COMMAND" then

		ModeText.Text =
			"РЕЖИМ: КОМАНДА"

	elseif Mode == "POINT" then

		ModeText.Text =
			"РЕЖИМ: ТОЧКА"

	elseif Mode == "WALL" then

		ModeText.Text =
			"РЕЖИМ: СТЕНА"

	end

end

--========================================================
-- SET MODE
--========================================================

local function setMode(newMode)

	stopAllMovement()
	stopClimbing()

	if newMode ~= "WALL" then

		TargetPoint = nil

	else

		TargetPoint = nil

	end

	Mode = newMode

	--====================================================
	-- STAND
	--====================================================

	if newMode == "STAND" then

		-- Если Мисиксов нет, создаём первого
		if #AllMeeseeks == 0 then

			createStandingMeeseeks()

		end

	--====================================================
	-- WALK
	--====================================================

	elseif newMode == "WALK" then

		if not CurrentMeeseeks
			or not CurrentMeeseeks.Parent
		then

			createStandingMeeseeks()

		end

		if CurrentHumanoid then
			startWalking()
		end

	--====================================================
	-- POINT
	--====================================================

	elseif newMode == "POINT" then

		if not CurrentMeeseeks
			or not CurrentMeeseeks.Parent
		then

			createStandingMeeseeks()

		end

		if CurrentHumanoid then
			startPointMode()
		end

	--====================================================
	-- WALL
	--====================================================

	elseif newMode == "WALL" then

		createWall(
			WallWidth,
			WallHeight
		)

	end

	updateModeText()

end

--========================================================
-- COMMAND PARSER
--========================================================

local function executeCommand(text)

	text =
		string.lower(
			tostring(text or "")
		)

	text =
		text:gsub("^%s+","")
		:gsub("%s+$","")

	if text == "" then
		return
	end

	--====================================================
	-- CREATE MANY
	--====================================================

	local amount =
		text:match(
			"создай%s+(%d+)"
		)

	if not amount then

		amount =
			text:match(
				"ещ[её]%s+(%d+)"
			)

	end

	if not amount then

		amount =
			text:match(
				"spawn%s+(%d+)"
			)

	end

	if amount then

		spawnManyMeeseeks(
			tonumber(amount)
		)

		return
	end

	--====================================================
	-- CREATE ONE
	--====================================================

	if text == "создай"
		or text == "еще"
		or text == "ещё"
		or text == "мисикс"
		or text == "мне еще"
		or text == "мне ещё"
		or text == "another"
		or text == "spawn"
	then

		spawnAnotherMeeseeks()

		return
	end

	--====================================================
	-- REMOVE ALL
	--====================================================

	if text == "убрать всех"
		or text == "удались все"
		or text == "исчезните все"
		or text == "remove all"
		or text == "clear"
	then

		destroyAllMeeseeks()

		return
	end

	--====================================================
	-- REMOVE CURRENT
	--====================================================

	if text == "убрать"
		or text == "исчезни"
		or text == "удались"
		or text == "remove"
	then

		destroySingle()

		return
	end

	--====================================================
	-- STAND
	--====================================================

	if text == "стой"
		or text == "стоп"
		or text == "stop"
	then

		setMode("STAND")

		return
	end

	--====================================================
	-- WALK
	--====================================================

	if text == "ходи"
		or text == "гуляй"
		or text == "walk"
	then

		setMode("WALK")

		return
	end

	--====================================================
	-- FOLLOW
	--====================================================

	if text == "ко мне"
		or text == "иди ко мне"
		or text == "следуй"
		or text == "следуй за мной"
		or text == "follow"
	then

		local root =
			getRoot()

		if not root then
			return
		end

		local position =
			root.Position +
			root.CFrame.LookVector *
			5

		local ground =
			getGroundPosition(
				position
			)

		local model,humanoid =
			createMeeseeks(
				ground +
				Vector3.new(0,1.55,0),
				false,
				workspace
			)

		registerMeeseeks(
			model,
			humanoid
		)

		Mode = "COMMAND"

		startFollow()

		updateModeText()

		return
	end

	--====================================================
	-- WALL
	--====================================================

	if text == "стена"
		or text == "создай стену"
		or text == "wall"
	then

		setMode("WALL")

		return
	end

	--====================================================
	-- FORWARD
	--====================================================

	if text == "иди вперед"
		or text == "вперед"
	then

		local root =
			getRoot()

		if not root then
			return
		end

		local pos =
			root.Position +
			root.CFrame.LookVector *
			6

		local ground =
			getGroundPosition(pos)

		local model,humanoid =
			createMeeseeks(
				ground +
				Vector3.new(0,1.55,0),
				false,
				workspace
			)

		registerMeeseeks(
			model,
			humanoid
		)

		Mode = "COMMAND"

		TargetPoint =
			ground

		humanoid:MoveTo(
			ground
		)

		updateModeText()

		return
	end

end

--========================================================
-- CREATE TOOL
--========================================================

local function createTool()

	local backpack =
		Player:WaitForChild("Backpack")

	-- Если старый Tool существует,
	-- используем его.
	local existing =
		backpack:FindFirstChild(
			TOOL_NAME
		)

	if existing then

		Tool = existing

		return existing

	end

	local character =
		Player.Character

	if character then

		local existingCharacter =
			character:FindFirstChild(
				TOOL_NAME
			)

		if existingCharacter then

			Tool =
				existingCharacter

			return existingCharacter

		end

	end

	local tool =
		Instance.new("Tool")

	tool.Name =
		TOOL_NAME

	tool.RequiresHandle =
		true

	tool.CanBeDropped =
		false

	tool.ToolTip =
		"Mr. Meeseeks"

	tool.Parent =
		backpack

	Tool = tool

	--====================================================
	-- HANDLE
	--====================================================

	local handle =
		Instance.new("Part")

	handle.Name =
		"Handle"

	handle.Size =
		Vector3.new(
			1.5,
			1.5,
			1.5
		)

	handle.Color =
		BLACK

	handle.Material =
		Enum.Material.SmoothPlastic

	handle.CanCollide =
		false

	handle.CanTouch =
		false

	handle.CanQuery =
		false

	handle.TopSurface =
		Enum.SurfaceType.Smooth

	handle.BottomSurface =
		Enum.SurfaceType.Smooth

	handle.Parent =
		tool

	local mesh =
		Instance.new("SpecialMesh")

	mesh.MeshType =
		Enum.MeshType.Brick

	mesh.Scale =
		Vector3.new(
			0.88,
			0.88,
			0.88
		)

	mesh.Parent =
		handle

	--====================================================
	-- BUTTON
	--====================================================

	local button =
		Instance.new("Part")

	button.Name =
		"RoundButton"

	button.Shape =
		Enum.PartType.Cylinder

	button.Size =
		Vector3.new(
			0.25,
			0.72,
			0.72
		)

	button.Color =
		Color3.fromRGB(
			35,
			35,
			40
		)

	button.Material =
		Enum.Material.SmoothPlastic

	button.CanCollide =
		false

	button.CanTouch =
		false

	button.CanQuery =
		false

	button.Massless =
		true

	button.CFrame =
		handle.CFrame *
		CFrame.new(
			0,
			0.76,
			0
		) *
		CFrame.Angles(
			0,
			0,
			math.rad(90)
		)

	button.Parent =
		tool

	weld(handle,button)

	MainButton =
		button

	--====================================================
	-- BUTTON LIGHT
	--====================================================

	local light =
		Instance.new("Part")

	light.Name =
		"ButtonLight"

	light.Shape =
		Enum.PartType.Cylinder

	light.Size =
		Vector3.new(
			0.30,
			0.42,
			0.42
		)

	light.Color =
		BLUE

	light.Material =
		Enum.Material.Neon

	light.CanCollide =
		false

	light.CanTouch =
		false

	light.CanQuery =
		false

	light.Massless =
		true

	light.CFrame =
		handle.CFrame *
		CFrame.new(
			0,
			0.92,
			0
		) *
		CFrame.Angles(
			0,
			0,
			math.rad(90)
		)

	light.Parent =
		tool

	weld(handle,light)

	--====================================================
	-- ACTIVATION
	--====================================================

	tool.Activated:Connect(function()

		if Mode == "STAND" then

			setMode("WALK")

		elseif Mode == "WALK" then

			setMode("STAND")

		elseif Mode == "WALL" then

			setMode("STAND")

		else

			setMode("STAND")

		end

	end)

	return tool
end

--========================================================
-- GUI
--========================================================

local function createGUI()

	local playerGui =
		Player:WaitForChild(
			"PlayerGui"
		)

	local old =
		playerGui:FindFirstChild(
			"MeeseeksGUI"
		)

	if old then
		old:Destroy()
	end

	local gui =
		Instance.new("ScreenGui")

	gui.Name =
		"MeeseeksGUI"

	gui.ResetOnSpawn =
		false

	gui.Parent =
		playerGui

	GUI =
		gui

	--====================================================
	-- PANEL
	--====================================================

	local panel =
		Instance.new("Frame")

	panel.Name =
		"Panel"

	panel.Size =
		UDim2.new(
			0,
			300,
			0,
			440
		)

	panel.Position =
		UDim2.new(
			1,
			-320,
			1,
			-460
		)

	panel.BackgroundColor3 =
		Color3.fromRGB(
			14,
			14,
			18
		)

	panel.BackgroundTransparency =
		0.04

	panel.Visible =
		false

	panel.Parent =
		gui

	Panel =
		panel

	local corner =
		Instance.new("UICorner")

	corner.CornerRadius =
		UDim.new(
			0,
			18
		)

	corner.Parent =
		panel

	local stroke =
		Instance.new("UIStroke")

	stroke.Color =
		BLUE

	stroke.Thickness =
		2

	stroke.Parent =
		panel

	--====================================================
	-- TITLE
	--====================================================

	local title =
		Instance.new("TextLabel")

	title.Size =
		UDim2.new(
			1,
			0,
			0,
			38
		)

	title.BackgroundTransparency =
		1

	title.Text =
		"MR. MEESEEKS"

	title.TextColor3 =
		WHITE

	title.TextSize =
		19

	title.Font =
		Enum.Font.GothamBold

	title.Parent =
		panel

	--====================================================
	-- COUNT
	--====================================================

	local countText =
		Instance.new("TextLabel")

	countText.Name =
		"Count"

	countText.Size =
		UDim2.new(
			1,
			0,
			0,
			22
		)

	countText.Position =
		UDim2.new(
			0,
			0,
			0,
			20
		)

	countText.BackgroundTransparency =
		1

	countText.Text =
		"МИСИКСОВ: 0"

	countText.TextColor3 =
		BLUE_LIGHT

	countText.TextSize =
		11

	countText.Font =
		Enum.Font.GothamBold

	countText.Parent =
		panel

	--====================================================
	-- MODE
	--====================================================

	ModeText =
		Instance.new("TextLabel")

	ModeText.Size =
		UDim2.new(
			1,
			0,
			0,
			28
		)

	ModeText.Position =
		UDim2.new(
			0,
			0,
			0,
			43
		)

	ModeText.BackgroundTransparency =
		1

	ModeText.Text =
		"РЕЖИМ: СТОИТ"

	ModeText.TextColor3 =
		BLUE

	ModeText.TextSize =
		14

	ModeText.Font =
		Enum.Font.GothamBold

	ModeText.Parent =
		panel

	--====================================================
	-- COUNT UPDATE
	--====================================================

	task.spawn(function()

		while gui.Parent do

			if countText then

				countText.Text =
					"МИСИКСОВ: " ..
					tostring(#AllMeeseeks)

			end

			task.wait(0.25)

		end

	end)

	--====================================================
	-- BUTTON
	--====================================================

	local function makeButton(
		text,
		x,
		y,
		w,
		h
	)

		local b =
			Instance.new("TextButton")

		b.Size =
			UDim2.new(
				0,
				w,
				0,
				h
			)

		b.Position =
			UDim2.new(
				0,
				x,
				0,
				y
			)

		b.BackgroundColor3 =
			Color3.fromRGB(
				35,
				35,
				42
			)

		b.Text =
			text

		b.TextColor3 =
			WHITE

		b.TextSize =
			13

		b.Font =
			Enum.Font.GothamBold

		b.Parent =
			panel

		local c =
			Instance.new("UICorner")

		c.CornerRadius =
			UDim.new(
				0,
				11
			)

		c.Parent =
			b

		return b
	end

	--====================================================
	-- MODE BUTTONS
	--====================================================

	local stand =
		makeButton(
			"СТОИТ",
			10,
			76,
			88,
			40
		)

	local walk =
		makeButton(
			"ХОДИТ",
			106,
			76,
			88,
			40
		)

	local point =
		makeButton(
			"ТОЧКА",
			202,
			76,
			88,
			40
		)

	local wall =
		makeButton(
			"СТЕНА",
			10,
			124,
			280,
			40
		)

	--====================================================
	-- SPAWN BUTTON
	--====================================================

	local spawnButton =
		makeButton(
			"ЕЩЁ МИСИКС",
			10,
			172,
			135,
			40
		)

	local removeButton =
		makeButton(
			"УБРАТЬ ПОСЛЕДНЕГО",
			155,
			172,
			135,
			40
		)

	local removeAllButton =
		makeButton(
			"УБРАТЬ ВСЕХ",
			10,
			220,
			280,
			40
		)

	--====================================================
	-- WIDTH
	--====================================================

	local widthLabel =
		Instance.new("TextLabel")

	widthLabel.Size =
		UDim2.new(
			0,
			120,
			0,
			25
		)

	widthLabel.Position =
		UDim2.new(
			0,
			10,
			0,
			268
		)

	widthLabel.BackgroundTransparency =
		1

	widthLabel.Text =
		"ШИРИНА"

	widthLabel.TextColor3 =
		WHITE

	widthLabel.TextSize =
		13

	widthLabel.Font =
		Enum.Font.GothamBold

	widthLabel.Parent =
		panel

	WidthBox =
		Instance.new("TextBox")

	WidthBox.Size =
		UDim2.new(
			0,
			120,
			0,
			38
		)

	WidthBox.Position =
		UDim2.new(
			0,
			10,
			0,
			293
		)

	WidthBox.BackgroundColor3 =
		Color3.fromRGB(
			30,
			30,
			36
		)

	WidthBox.Text =
		tostring(WallWidth)

	WidthBox.PlaceholderText =
		"ширина"

	WidthBox.TextColor3 =
		WHITE

	WidthBox.TextSize =
		14

	WidthBox.Font =
		Enum.Font.Gotham

	WidthBox.ClearTextOnFocus =
		false

	WidthBox.Parent =
		panel

	local wc =
		Instance.new("UICorner")

	wc.CornerRadius =
		UDim.new(
			0,
			10
		)

	wc.Parent =
		WidthBox

	--====================================================
	-- HEIGHT
	--====================================================

	local heightLabel =
		Instance.new("TextLabel")

	heightLabel.Size =
		UDim2.new(
			0,
			120,
			0,
			25
		)

	heightLabel.Position =
		UDim2.new(
			0,
			165,
			0,
			268
		)

	heightLabel.BackgroundTransparency =
		1

	heightLabel.Text =
		"ВЫСОТА"

	heightLabel.TextColor3 =
		WHITE

	heightLabel.TextSize =
		13

	heightLabel.Font =
		Enum.Font.GothamBold

	heightLabel.Parent =
		panel

	HeightBox =
		Instance.new("TextBox")

	HeightBox.Size =
		UDim2.new(
			0,
			125,
			0,
			38
		)

	HeightBox.Position =
		UDim2.new(
			0,
			165,
			0,
			293
		)

	HeightBox.BackgroundColor3 =
		Color3.fromRGB(
			30,
			30,
			36
		)

	HeightBox.Text =
		tostring(WallHeight)

	HeightBox.PlaceholderText =
		"высота"

	HeightBox.TextColor3 =
		WHITE

	HeightBox.TextSize =
		14

	HeightBox.Font =
		Enum.Font.Gotham

	HeightBox.ClearTextOnFocus =
		false

	HeightBox.Parent =
		panel

	local hc =
		Instance.new("UICorner")

	hc.CornerRadius =
		UDim.new(
			0,
			10
		)

	hc.Parent =
		HeightBox

	--====================================================
	-- CREATE WALL
	--====================================================

	local createWallButton =
		makeButton(
			"СОЗДАТЬ СТЕНУ",
			10,
			341,
			280,
			42
		)

	--====================================================
	-- COMMAND
	--====================================================

	local commandBox =
		Instance.new("TextBox")

	commandBox.Size =
		UDim2.new(
			0,
			180,
			0,
			42
		)

	commandBox.Position =
		UDim2.new(
			0,
			10,
			0,
			393
		)

	commandBox.BackgroundColor3 =
		Color3.fromRGB(
			30,
			30,
			36
		)

	commandBox.Text =
		""

	commandBox.PlaceholderText =
		"создай / создай 10"

	commandBox.TextColor3 =
		WHITE

	commandBox.PlaceholderColor3 =
		Color3.fromRGB(
			150,
			150,
			155
		)

	commandBox.TextSize =
		12

	commandBox.Font =
		Enum.Font.Gotham

	commandBox.ClearTextOnFocus =
		false

	commandBox.Parent =
		panel

	local commandCorner =
		Instance.new("UICorner")

	commandCorner.CornerRadius =
		UDim.new(
			0,
			10
		)

	commandCorner.Parent =
		commandBox

	local commandButton =
		makeButton(
			"ВЫПОЛНИТЬ",
			200,
			393,
			90,
			42
		)

	--====================================================
	-- EVENTS
	--====================================================

	stand.Activated:Connect(function()

		setMode("STAND")

	end)

	walk.Activated:Connect(function()

		setMode("WALK")

	end)

	point.Activated:Connect(function()

		setMode("POINT")

	end)

	wall.Activated:Connect(function()

		setMode("WALL")

	end)

	spawnButton.Activated:Connect(function()

		spawnAnotherMeeseeks()

	end)

	removeButton.Activated:Connect(function()

		destroySingle()

	end)

	removeAllButton.Activated:Connect(function()

		destroyAllMeeseeks()

	end)

	createWallButton.Activated:Connect(function()

		local w =
			math.clamp(
				math.floor(
					tonumber(
						WidthBox.Text
					)
					or WallWidth
				),
				1,
				MAX_WALL_WIDTH
			)

		local h =
			math.clamp(
				math.floor(
					tonumber(
						HeightBox.Text
					)
					or WallHeight
				),
				1,
				MAX_WALL_HEIGHT
			)

		WallWidth = w
		WallHeight = h

		WidthBox.Text =
			tostring(w)

		HeightBox.Text =
			tostring(h)

		setMode("WALL")

	end)

	commandButton.Activated:Connect(function()

		executeCommand(
			commandBox.Text
		)

	end)

	commandBox.FocusLost:Connect(
		function(enterPressed)

			if enterPressed then

				executeCommand(
					commandBox.Text
				)

			end

		end
	)

	--====================================================
	-- EQUIP
	--====================================================

	Tool.Equipped:Connect(function()

		if Panel then
			Panel.Visible = true
		end

	end)

	Tool.Unequipped:Connect(function()

		if Panel then
			Panel.Visible = false
		end

	end)

	return gui
end

--========================================================
-- MOBILE CONTROLS
--========================================================

local function createMobileControls()

	if not GUI then
		return
	end

	local old =
		GUI:FindFirstChild(
			"MobileClimbControls"
		)

	if old then
		old:Destroy()
	end

	local mobile =
		Instance.new("Frame")

	mobile.Name =
		"MobileClimbControls"

	mobile.Size =
		UDim2.new(
			0,
			70,
			0,
			150
		)

	mobile.Position =
		UDim2.new(
			0,
			15,
			1,
			-190
		)

	mobile.BackgroundTransparency =
		1

	mobile.Parent =
		GUI

	local function makeCircle(
		text,
		y
	)

		local b =
			Instance.new(
				"TextButton"
			)

		b.Size =
			UDim2.new(
				0,
				60,
				0,
				60
			)

		b.Position =
			UDim2.new(
				0,
				0,
				0,
				y
			)

		b.BackgroundColor3 =
			Color3.fromRGB(
				20,
				25,
				30
			)

		b.BackgroundTransparency =
			0.08

		b.Text =
			text

		b.TextColor3 =
			WHITE

		b.TextSize =
			25

		b.Font =
			Enum.Font.GothamBold

		b.Parent =
			mobile

		local c =
			Instance.new("UICorner")

		c.CornerRadius =
			UDim.new(
				1,
				0
			)

		c.Parent =
			b

		local s =
			Instance.new("UIStroke")

		s.Color =
			BLUE

		s.Thickness =
			2

		s.Parent =
			b

		return b
	end

	local up =
		makeCircle(
			"▲",
			0
		)

	local down =
		makeCircle(
			"▼",
			70
		)

	up.InputBegan:Connect(
		function(input)

			if input.UserInputType ==
				Enum.UserInputType.Touch
			then

				ClimbDirection = 1

				startClimbing()

			end

		end
	)

	up.InputEnded:Connect(
		function(input)

			if input.UserInputType ==
				Enum.UserInputType.Touch
			then

				ClimbDirection = 0

			end

		end
	)

	down.InputBegan:Connect(
		function(input)

			if input.UserInputType ==
				Enum.UserInputType.Touch
			then

				ClimbDirection = -1

				startClimbing()

			end

		end
	)

	down.InputEnded:Connect(
		function(input)

			if input.UserInputType ==
				Enum.UserInputType.Touch
			then

				ClimbDirection = 0

			end

		end
	)

	--====================================================
	-- MOBILE POINT
	--====================================================

	local pointTap =
		Instance.new(
			"TextButton"
		)

	pointTap.Size =
		UDim2.new(
			0,
			120,
			0,
			45
		)

	pointTap.Position =
		UDim2.new(
			0,
			75,
			1,
			-120
		)

	pointTap.BackgroundColor3 =
		Color3.fromRGB(
			20,
			25,
			30
		)

	pointTap.Text =
		"УКАЗАТЬ ТОЧКУ"

	pointTap.TextColor3 =
		WHITE

	pointTap.TextSize =
		12

	pointTap.Font =
		Enum.Font.GothamBold

	pointTap.Parent =
		GUI

	local pc =
		Instance.new("UICorner")

	pc.CornerRadius =
		UDim.new(
			0,
			12
		)

	pc.Parent =
		pointTap

	local ps =
		Instance.new("UIStroke")

	ps.Color =
		BLUE

	ps.Thickness =
		2

	ps.Parent =
		pointTap

	pointTap.Activated:Connect(
		function()

			setTargetFromScreen()

		end
	)

end

--========================================================
-- KEYBOARD
--========================================================

UserInputService.InputBegan:Connect(
	function(input,gpe)

		if gpe then
			return
		end

		if Mode ~= "WALL" then
			return
		end

		if input.KeyCode ==
			Enum.KeyCode.Space
		then

			ClimbDirection = 1

			startClimbing()

		elseif input.KeyCode ==
			Enum.KeyCode.LeftControl
			or input.KeyCode ==
			Enum.KeyCode.C
		then

			ClimbDirection = -1

			startClimbing()

		end

	end
)

UserInputService.InputEnded:Connect(
	function(input,gpe)

		if gpe then
			return
		end

		if input.KeyCode ==
			Enum.KeyCode.Space
			or input.KeyCode ==
			Enum.KeyCode.LeftControl
			or input.KeyCode ==
			Enum.KeyCode.C
		then

			ClimbDirection = 0

		end

	end
)

--========================================================
-- TOOL RESTORE
--========================================================

local function restoreTool()

	task.wait(1)

	local backpack =
		Player:FindFirstChild(
			"Backpack"
		)

	if not backpack then
		return
	end

	-- Если Tool всё ещё существует,
	-- просто возвращаем его.
	if Tool
		and Tool.Parent
	then

		Tool.Parent =
			backpack

		return

	end

	-- Если Roblox уничтожил старый Tool,
	-- создаём новый.
	Tool = nil

	Tool =
		createTool()

	-- GUI нужно привязать к новому Tool
	createGUI()
	createMobileControls()

	-- Новый Tool лежит в Backpack,
	-- а существующие Мисиксы остаются.
end

--========================================================
-- START
--========================================================

task.wait(1)

Tool =
	createTool()

createGUI()

createMobileControls()

setMode("STAND")

--========================================================
-- RESPAWN
--========================================================

Player.CharacterAdded:Connect(
	function(character)

		-- НЕ УДАЛЯЕМ МИСИКСОВ
		-- НЕ УДАЛЯЕМ СТЕНУ

		stopAllMovement()
		stopClimbing()

		task.wait(1)

		restoreTool()

	end
)

--========================================================
-- EXTRA SAFETY
--========================================================

task.spawn(function()

	while true do

		task.wait(2)

		local backpack =
			Player:FindFirstChild(
				"Backpack"
			)

		if backpack then

			local character =
				Player.Character

			local toolInBackpack =
				backpack:FindFirstChild(
					TOOL_NAME
				)

			local toolInCharacter =
				character
				and character:FindFirstChild(
					TOOL_NAME
				)

			-- Если Tool почему-то исчез,
			-- восстанавливаем его.
			if not toolInBackpack
				and not toolInCharacter
			then

				Tool = nil

				Tool =
					createTool()

				-- Пересоздаём GUI,
				-- если его тоже почему-то уничтожили.
				if not GUI
					or not GUI.Parent
				then

					createGUI()
					createMobileControls()

				end

			end

		end

	end

end)

--========================================================
-- END
--========================================================
