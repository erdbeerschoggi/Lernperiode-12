local wall = script.Parent
local REQUIRED = 50   

local prompt = Instance.new("ProximityPrompt")
prompt.ActionText = "Durchgehen"
prompt.ObjectText = "Fussball-Bereich (ab " .. REQUIRED .. " CHF)"
prompt.HoldDuration = 0.5
prompt.MaxActivationDistance = 10
prompt.RequiresLineOfSight = false
prompt.Parent = wall

local function getThinAxis()
	local size = wall.Size
	if size.X <= size.Y and size.X <= size.Z then
		return wall.CFrame.RightVector, size.X
	elseif size.Z <= size.Y then
		return wall.CFrame.LookVector, size.Z
	else
		return wall.CFrame.UpVector, size.Y
	end
end

prompt.Triggered:Connect(function(player)
	local stats = player:FindFirstChild("leaderstats")
	local cash = stats and stats:FindFirstChild("Cash")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not cash or not root then return end

	if cash.Value < REQUIRED then
		prompt.ActionText = "Zu wenig CHF!"
		task.delay(2, function()
			prompt.ActionText = "Durchgehen"
		end)
		return
	end

	local axis, thickness = getThinAxis()
	local side = (root.Position - wall.Position):Dot(axis) >= 0 and 1 or -1


	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character, wall }
	params.FilterType = Enum.RaycastFilterType.Exclude

	for _, extra in ipairs({ 5, 8, 12 }) do
		local target = wall.Position - axis * side * (thickness / 2 + extra)
		local origin = Vector3.new(target.X, root.Position.Y + 3, target.Z)
		local hit = workspace:Raycast(origin, Vector3.new(0, -30, 0), params)
		if hit then
			root.CFrame = CFrame.new(target.X, hit.Position.Y + 3, target.Z)
			return
		end
	end

	prompt.ActionText = "Kein Platz dahinter!"
	task.delay(2, function()
		prompt.ActionText = "Durchgehen"
	end)
end)
