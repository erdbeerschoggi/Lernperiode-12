
local Players = game:GetService("Players")

local DataStoreService = game:GetService("DataStoreService")
local cashStore = DataStoreService:GetDataStore("GuessYourPlayer_Cash_v1")

local cashLoaded = {}
local savingCash = {}

local shopEvent = require(script.Parent.Remotes).Shop


local SHOP_ITEMS = {
	["Default"] = {Name = "standard", Price = 0},
	["Item 1"] = {Name = "red", Price = 100, Color = Color3.fromRGB(255, 80, 80)},
	["Item 2"] = {Name = "blue", Price = 250, Color = Color3.fromRGB(80, 150, 255)},
	["Item 3"] = {Name = "green", Price = 150, Color = Color3.fromRGB(65, 195, 110)},
	["Item 4"] = {Name = "purple", Price = 350, Color = Color3.fromRGB(165, 90, 225)},
	["Item 5"] = {Name = "gold", Price = 500, Color = Color3.fromRGB(245, 195, 55)},
}


local originalChairColors = setmetatable({}, {__mode = "k"})
local initializedPlayers = {}
local lastShopRequest = {}

local function saveCash(player)
	while savingCash[player] do
		task.wait(0.1)
	end

	if not cashLoaded[player] then return end

	local stats = player:FindFirstChild("leaderstats")
	local cash = stats and stats:FindFirstChild("Cash")
	if not cash then return end

	savingCash[player] = true

	local amount = cash.Value
	local key = "Cash_" .. player.UserId
	local success, err

	for attempt = 1, 3 do
		success, err = pcall(function()
			cashStore:UpdateAsync(key, function()
				return amount
			end)
		end)

		if success then break end
		if attempt < 3 then task.wait(attempt) end
	end

	savingCash[player] = nil

	if success then
		print("[Cash] Saved:", player.Name, amount)
	else
		warn("[Cash] Save failed:", player.Name, err)
	end
end
 

local function applyChairSkin(player, chairModel)
	if not chairModel or not chairModel.Name:match("^Chair") then return end
	local equipped = player and player:FindFirstChild("EquippedChair")
	local item = equipped and SHOP_ITEMS[equipped.Value]
	local inventory = player and player:FindFirstChild("Inventory")
	local owned = equipped and (equipped.Value == "Default"
		or (inventory and inventory:FindFirstChild(equipped.Value)))
	local color = owned and item and item.Color

	for _, part in ipairs(chairModel:GetDescendants()) do
		if part:IsA("BasePart") and not part:GetAttribute("KeepShopColor") then
			if originalChairColors[part] == nil then
				originalChairColors[part] = part.Color
			end
			part.Color = color or originalChairColors[part]
		end
	end
end

local function updateSeatedChair(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if seat and seat:IsA("Seat") then
		applyChairSkin(player, seat.Parent)
	end
end


local ShopService = {}
ShopService.applyChairSkin = applyChairSkin


function ShopService.start()
	local function setupShopPlayer(player)
		if initializedPlayers[player] then return end
		initializedPlayers[player] = true

		local leaderstats = player:FindFirstChild("leaderstats")
		if not leaderstats then
			leaderstats = Instance.new("Folder")
			leaderstats.Name = "leaderstats"
			leaderstats.Parent = player
		end

		local key = "Cash_" .. player.UserId
		local success, savedCash

		for attempt = 1, 4 do
			success, savedCash = pcall(function()
				return cashStore:GetAsync(key)
			end)

			if success then break end
			if attempt < 4 then task.wait(attempt) end
		end

		if player.Parent ~= Players then return end

		if not success
			or (savedCash ~= nil and (
				typeof(savedCash) ~= "number"
					or savedCash < 0
					or savedCash ~= savedCash
				)) then

			warn("[Cash] Loading failed:", player.Name)
			player:Kick("Your balance could not be loaded. Please rejoin.")
			return
		end

		local cash = leaderstats:FindFirstChild("Cash")
		if not cash then
			cash = Instance.new("IntValue")
			cash.Name = "Cash"
			cash.Value = savedCash and math.floor(savedCash) or 0
			cash.Parent = leaderstats
		else
			cash.Value = savedCash and math.floor(savedCash) or 0
		end

		cashLoaded[player] = true
		print("[Cash] Loaded:", player.Name, cash.Value)

		if not player:FindFirstChild("Inventory") then
			local inventory = Instance.new("Folder")
			inventory.Name = "Inventory"
			inventory.Parent = player
		end

		local equipped = player:FindFirstChild("EquippedChair")
		if not equipped then
			equipped = Instance.new("StringValue")
			equipped.Name = "EquippedChair"
			equipped.Value = "Default"
			equipped.Parent = player
		end

		equipped.Changed:Connect(function()
			updateSeatedChair(player)
		end)

		updateSeatedChair(player)
	end

	Players.PlayerAdded:Connect(setupShopPlayer)

	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(setupShopPlayer, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		saveCash(player)

		initializedPlayers[player] = nil
		lastShopRequest[player] = nil
		cashLoaded[player] = nil
	end)
	

	-- Geld alle 2 Minuten automatisch speichern
	task.spawn(function()
		while task.wait(120) do
			for _, player in ipairs(Players:GetPlayers()) do
				task.spawn(saveCash, player)
			end
		end
	end)

	-- Geld speichern, wenn der Server herunterfährt
	game:BindToClose(function()
		local remaining = 0

		for _, player in ipairs(Players:GetPlayers()) do
			remaining += 1

			task.spawn(function()
				saveCash(player)
				remaining -= 1
			end)
		end

		local deadline = os.clock() + 25

		while remaining > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)




	shopEvent.OnServerEvent:Connect(function(player, action, itemName)
		if action ~= "BUY" or typeof(itemName) ~= "string" then return end
		if not cashLoaded[player] then
			shopEvent:FireClient(player, "ERROR", "Your balance is still loading.")
			return
		end
		local item = SHOP_ITEMS[itemName]
		if not item then return end
		local now = os.clock()
		if lastShopRequest[player] and now - lastShopRequest[player] < 0.2 then return end
		lastShopRequest[player] = now

		local stats = player:FindFirstChild("leaderstats")
		local cash = stats and stats:FindFirstChild("Cash")
		local inventory = player:FindFirstChild("Inventory")
		local equipped = player:FindFirstChild("EquippedChair")
		if not cash or not inventory or not equipped then return end

		if itemName == "Default" or inventory:FindFirstChild(itemName) then
			equipped.Value = itemName
			updateSeatedChair(player)
			shopEvent:FireClient(player, "OK", item.Name .. " selected.")
			return
		end
		if cash.Value < item.Price then
			shopEvent:FireClient(player, "ERROR", "You need " .. (item.Price - cash.Value) .. " more CHF.")
			return
		end

		cash.Value = cash.Value - item.Price
		local ownedItem = Instance.new("StringValue")
		ownedItem.Name = itemName
		ownedItem.Value = itemName
		ownedItem.Parent = inventory
		equipped.Value = itemName
		updateSeatedChair(player)
		shopEvent:FireClient(player, "OK", item.Name .. " purchased and selected.")
	end)
end

return ShopService
