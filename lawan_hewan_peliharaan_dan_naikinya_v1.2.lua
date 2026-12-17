local Players = game:GetService("Players")
local VIM = game:GetService("VirtualInputManager")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- GUI menu (paling depan)
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TpMenu"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 999
screenGui.IgnoreGuiInset = true
screenGui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.Size = UDim2.new(0, 200, 0, 290)
frame.Position = UDim2.new(0, 20, 0.5, -145)
frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
frame.Active = true
frame.Draggable = true
frame.Visible = false
frame.ZIndex = 1000
frame.Parent = screenGui

local openBtn = Instance.new("TextButton")
openBtn.Name = "OpenButton"
openBtn.Size = UDim2.new(0, 120, 0, 30)
openBtn.Position = UDim2.new(0, 20, 0.5, -15)
openBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
openBtn.TextColor3 = Color3.new(1, 1, 1)
openBtn.Font = Enum.Font.GothamBold
openBtn.TextSize = 14
openBtn.Text = "Menu"
openBtn.ZIndex = 1000
openBtn.Parent = screenGui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 30)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Text = "Menu Teleport"
title.ZIndex = 1001
title.Parent = frame

-- Tombol tutup (X) di pojok kanan atas panel
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseButton"
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -30, 0, 0)
closeBtn.BackgroundColor3 = Color3.fromRGB(170, 40, 40)
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.Text = "X"
closeBtn.ZIndex = 1001
closeBtn.Parent = frame

-- GUI target klik (Auto clicker), bisa digeser
local clickGui = Instance.new("ScreenGui")
clickGui.Name = "ClickTargetGui"
clickGui.ResetOnSpawn = false
clickGui.DisplayOrder = 998
clickGui.IgnoreGuiInset = true
clickGui.Parent = playerGui

local clickTarget = Instance.new("Frame")
clickTarget.Name = "ClickTarget"
clickTarget.Size = UDim2.new(0, 50, 0, 50)
clickTarget.Position = UDim2.new(0.5, -25, 0.5, -25)
clickTarget.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
clickTarget.BackgroundTransparency = 0.6
clickTarget.BorderSizePixel = 2
clickTarget.BorderColor3 = Color3.fromRGB(255, 0, 0)
clickTarget.Active = true
clickTarget.Draggable = true
clickTarget.Visible = false
clickTarget.ZIndex = 999
clickTarget.Parent = clickGui

-- Fungsi bantu teleport
local function getModelFromLabel(label)
	local current = label.Parent
	while current and current ~= workspace do
		if current:IsA("Model") or current:IsA("BasePart") then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function getPosition(obj)
	if obj:IsA("BasePart") then
		return obj.Position
	elseif obj:IsA("Model") then
		return obj:GetPivot().Position
	end
	return nil
end

-- Mencari item terdekat (dipakai "Tp to common")
local function findNearest(targetText)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end

	local best, bestDist = nil, math.huge
	for _, obj in ipairs(workspace:GetDescendants()) do
		if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and string.lower(obj.Text) == string.lower(targetText) then
			local model = getModelFromLabel(obj)
			if model then
				local pos = getPosition(model)
				if pos then
					local dist = (pos - root.Position).Magnitude
					if dist < bestDist then
						best, bestDist = model, dist
					end
				end
			end
		end
	end
	return best
end

local function teleportTo(targetText)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local target = findNearest(targetText)
	if root and target then
		local pos = getPosition(target)
		root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	end
end

-- ===== Tp to 10 (dengan cek pemain & tombol Skip) =====
-- Jika ada pemain lain dalam radius ini dari item "10", item itu dianggap terisi
-- dan script mencari item "10" lain.
local OCCUPIED_RADIUS = 6

local skipped10 = {} -- item "10" yang di-skip (diabaikan sementara)
local current10 = nil -- item "10" yang sedang dituju

-- Kumpulkan semua model unik yang punya label "10"
local function collectItems(targetText)
	local seen, list = {}, {}
	local lowerTarget = string.lower(targetText)
	for _, obj in ipairs(workspace:GetDescendants()) do
		if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and string.lower(obj.Text) == lowerTarget then
			local model = getModelFromLabel(obj)
			if model and not seen[model] then
				seen[model] = true
				local pos = getPosition(model)
				if pos then
					table.insert(list, { model = model, pos = pos })
				end
			end
		end
	end
	return list
end

-- Cek apakah ada pemain lain (bukan diri sendiri) dalam radius dari posisi item
local function isOccupied(pos)
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			local char = other.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp and (hrp.Position - pos).Magnitude <= OCCUPIED_RADIUS then
				return true
			end
		end
	end
	return false
end

-- isSkip = true : item sekarang ditandai di-skip, lalu pindah ke item "10" lain
-- isSkip = false: dipakai loop toggle, tetap di item sekarang selama masih kosong
-- Item masih ada dan tidak ada pemain di dekatnya
local function stillFree(model)
	if not model or not model.Parent then return false end
	local pos = getPosition(model)
	return pos ~= nil and not isOccupied(pos)
end

local function teleport10(isSkip)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end

	if isSkip then
		-- Tombol Skip: tandai item sekarang, lalu harus pindah ke item lain
		if current10 then
			skipped10[current10] = true
		end
	elseif stillFree(current10) then
		-- Mode loop: tetap di item sekarang selama masih kosong (tidak bolak-balik)
		return
	end

	local origin = root.Position
	local items = collectItems("10")
	table.sort(items, function(a, b)
		return (a.pos - origin).Magnitude < (b.pos - origin).Magnitude
	end)

	local best, bestPos = nil, nil

	-- Prioritas 1: item terdekat yang kosong, belum di-skip, dan bukan item sekarang
	for _, it in ipairs(items) do
		if not skipped10[it.model] and it.model ~= current10 and not isOccupied(it.pos) then
			best, bestPos = it.model, it.pos
			break
		end
	end

	-- Prioritas 2: semua item lain sudah di-skip, pakai item kosong lain (boleh yang pernah di-skip)
	if not best then
		for _, it in ipairs(items) do
			if it.model ~= current10 and not isOccupied(it.pos) then
				best, bestPos = it.model, it.pos
				break
			end
		end
	end

	-- Prioritas 3: tidak ada item lain sama sekali -> tetap di item sekarang (kalau masih kosong)
	if not best then
		if stillFree(current10) then
			root.CFrame = CFrame.new(getPosition(current10) + Vector3.new(0, 3, 0))
		end
		return
	end

	current10 = best
	root.CFrame = CFrame.new(bestPos + Vector3.new(0, 3, 0))
end

-- Fungsi Auto E
local function pressE()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end

	if fireproximityprompt then
		for _, prompt in ipairs(workspace:GetDescendants()) do
			if prompt:IsA("ProximityPrompt") and prompt.Enabled then
				local parent = prompt.Parent
				local pos
				if parent:IsA("BasePart") then
					pos = parent.Position
				elseif parent:IsA("Attachment") then
					pos = parent.WorldPosition
				end
				if pos and (pos - root.Position).Magnitude <= prompt.MaxActivationDistance then
					fireproximityprompt(prompt)
				end
			end
		end
	else
		pcall(function()
			VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game)
			task.wait(0.05)
			VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game)
		end)
	end
end

-- Fungsi Auto clicker
local function clickAtTarget()
	local pos = clickTarget.AbsolutePosition + clickTarget.AbsoluteSize / 2
	pcall(function()
		VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
		task.wait(0.05)
		VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
	end)
end

-- Membuat satu toggle + loop
local function createFeature(labelText, yPos, interval, action, onChange)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 180, 0, 36)
	btn.Position = UDim2.new(0.5, -90, 0, yPos)
	btn.BackgroundColor3 = Color3.fromRGB(170, 40, 40)
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 14
	btn.Text = labelText .. ": OFF"
	btn.ZIndex = 1001
	btn.Parent = frame

	local on = false
	local looping = false

	btn.MouseButton1Click:Connect(function()
		on = not on

		if on then
			btn.Text = labelText .. ": ON"
			btn.BackgroundColor3 = Color3.fromRGB(40, 170, 60)
		else
			btn.Text = labelText .. ": OFF"
			btn.BackgroundColor3 = Color3.fromRGB(170, 40, 40)
		end

		if onChange then onChange(on) end

		if on and not looping then
			looping = true
			task.spawn(function()
				while on do
					action()
					task.wait(interval)
				end
				looping = false
			end)
		end
	end)
end

-- Toggle
createFeature("Tp to common", 40, 0.2, function()
	teleportTo("common")
end)

createFeature("Tp to 10", 90, 0.2, function()
	teleport10(false)
end, function(isOn)
	-- Saat dimatikan, reset daftar skip (item terakhir tetap diingat)
	if not isOn then
		skipped10 = {}
	end
end)

-- Tombol Skip: tandai item "10" sekarang, lalu pindah ke item "10" lain
local skipBtn = Instance.new("TextButton")
skipBtn.Name = "SkipButton"
skipBtn.Size = UDim2.new(0, 180, 0, 36)
skipBtn.Position = UDim2.new(0.5, -90, 0, 240)
skipBtn.BackgroundColor3 = Color3.fromRGB(60, 90, 170)
skipBtn.TextColor3 = Color3.new(1, 1, 1)
skipBtn.Font = Enum.Font.GothamBold
skipBtn.TextSize = 14
skipBtn.Text = "Skip (Tp 10)"
skipBtn.ZIndex = 1001
skipBtn.Parent = frame

skipBtn.MouseButton1Click:Connect(function()
	teleport10(true)
end)

createFeature("Auto E", 140, 0.5, function()
	pressE()
end)

createFeature("Auto clicker", 190, 1, function()
	clickAtTarget()
end, function(isOn)
	clickTarget.Visible = isOn
end)

-- Buka/tutup menu
openBtn.MouseButton1Click:Connect(function()
	frame.Visible = not frame.Visible
end)

closeBtn.MouseButton1Click:Connect(function()
	frame.Visible = false
end)
