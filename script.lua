-- FIX LAG BLOX KID (LocalScript / Client - Full Fixed + NoFog + AlwaysDay)
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local KEY_REQUIRED = "baolasvegas"
local player = Players.LocalPlayer
local terrain = workspace:FindFirstChildOfClass("Terrain")
local GRAY_MAP = Color3.fromRGB(120, 120, 120)
local GRAY_CHAR = Color3.fromRGB(190, 190, 190)

local level = 0
local token = 0
local saved = {}
local savedTerrain = {}

local function set(inst, prop, value)
	pcall(function()
		local current = inst[prop]
		local s = saved[inst]
		if current == value and not s then return end
		if not s then
			s = {}
			saved[inst] = s
		end
		if s[prop] == nil then
			s[prop] = current
		end
		inst[prop] = value
	end)
end

local function original(inst, prop)
	local s = saved[inst]
	if s and s[prop] ~= nil then return s[prop] end
	local ok, val = pcall(function() return inst[prop] end)
	return ok and val or nil
end

local function isCharacter(o)
	local m = o:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then return true end
		m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model") or nil
	end
	return false
end

local fx = Instance.new("Folder")
fx.Name = "FL_Local"
fx.Parent = workspace

local hidden90, culled, proxies = {}, {}, {}
local boxCount = 0
local SHADES = { 100, 120, 140 }

local function refresh(o)
	if not o or not o.Parent then return end
	local far = culled[o]
	pcall(function()
		o.LocalTransparencyModifier = (far or hidden90[o]) and 1 or 0
	end)
	local box = proxies[o]
	if box then
		box.LocalTransparencyModifier = far and 1 or 0
	end
end

local function makeBox(o)
	if boxCount >= 2500 or proxies[o] or not o.Anchored or not o.CanCollide then return end
	local isRound = o:IsA("Part") and (o.Shape == Enum.PartType.Ball or o.Shape == Enum.PartType.Cylinder)
	if not (isRound or o:IsA("MeshPart") or o:IsA("PartOperation")) then return end
	local size = o.Size
	if o.Transparency >= 0.5 or math.max(size.X, size.Y, size.Z) > 40 then return end

	local box = Instance.new("Part")
	box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch = true, false, false, false
	box.CastShadow = false
	box.Material = Enum.Material.SmoothPlastic
	local v = SHADES[math.floor(math.abs(o.Position.X + o.Position.Z)) % 3 + 1]
	box.Color = Color3.fromRGB(v, v, v)
	box.Size, box.CFrame = size, o.CFrame
	box.Parent = fx
	proxies[o], hidden90[o] = box, true
	boxCount += 1
	refresh(o)
end

local function removeBox(o)
	local box = proxies[o]
	if box then
		box:Destroy()
		proxies[o] = nil
		boxCount = math.max(0, boxCount - 1)
	end
end

local function clearBoxes()
	for o in pairs(proxies) do removeBox(o) end
	for o in pairs(hidden90) do
		hidden90[o] = nil
		refresh(o)
	end
end

local function optimizePart(o)
	set(o, "CastShadow", false)
	set(o, "Reflectance", 0)
	if level < 80 then return end
	local material = original(o, "Material")
	local glowing = material == Enum.Material.Neon or material == Enum.Material.ForceField
	if level < 90 then
		if not glowing then set(o, "Material", Enum.Material.SmoothPlastic) end
		return
	end
	local char = isCharacter(o)
	set(o, "Material", Enum.Material.SmoothPlastic)
	set(o, "MaterialVariant", "")
	set(o, "Color", char and GRAY_CHAR or GRAY_MAP)
	if o:IsA("MeshPart") then set(o, "TextureID", "") end
	if o:IsA("PartOperation") then set(o, "UsePartColor", true) end
	if glowing and not o.CanCollide and not char then
		hidden90[o] = true
		refresh(o)
	elseif not char then
		makeBox(o)
	end
end

local function optimize(o)
	if level == 0 or not o or o:IsDescendantOf(fx) or o.Name:sub(1, 3) == "FL_" then return end
	if o:IsA("BasePart") then
		if not o:IsA("Terrain") then optimizePart(o) end
	elseif o:IsA("ParticleEmitter") then
		if level == 70 then
			local baseRate = original(o, "Rate")
			if type(baseRate) == "number" then
				set(o, "Rate", baseRate * 0.15)
			end
		else
			set(o, "Enabled", false)
		end
		pcall(function() set(o, "Lifetime", NumberRange.new(0)) end)
	elseif o:IsA("Trail") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles")
		or o:IsA("PostEffect") or o:IsA("Clouds") then
		set(o, "Enabled", false)
	elseif o:IsA("Atmosphere") then
		set(o, "Density", 0)
		set(o, "Haze", 0)
		set(o, "Glare", 0)
	elseif o:IsA("Light") then
		set(o, "Shadows", false)
		if level >= 80 then set(o, "Enabled", false) end
	elseif level >= 80 and (o:IsA("Beam") or o:IsA("Highlight")) then
		set(o, "Enabled", false)
	elseif level >= 80 and o:IsA("Explosion") then
		set(o, "Visible", false)
	elseif level >= 80 and o:IsA("SurfaceAppearance") then
		set(o, "Parent", nil)
	elseif level >= 90 then
		if o:IsA("Decal") then set(o, "Transparency", 1)
		elseif o:IsA("SpecialMesh") then set(o, "TextureId", "")
		elseif o:IsA("Shirt") then set(o, "ShirtTemplate", "")
		elseif o:IsA("Pants") then set(o, "PantsTemplate", "")
		elseif o:IsA("ShirtGraphic") then set(o, "Graphic", "")
		elseif o:IsA("SurfaceGui") then set(o, "Enabled", false)
		elseif o:IsA("ForceField") then set(o, "Visible", false)
		elseif o:IsA("Sky") then
			set(o, "CelestialBodiesShown", false)
			set(o, "StarCount", 0)
		end
	end
end

local function applyEnvironment()
	set(Lighting, "GlobalShadows", false)
	set(Lighting, "EnvironmentSpecularScale", 0)
	if level >= 80 then
		set(Lighting, "EnvironmentDiffuseScale", 0)
		set(Lighting, "Ambient", Color3.fromRGB(150, 150, 150))
		set(Lighting, "OutdoorAmbient", Color3.fromRGB(150, 150, 150))
	end
	if level >= 90 then
		set(Lighting, "ColorShift_Top", Color3.new(0, 0, 0))
		set(Lighting, "ColorShift_Bottom", Color3.new(0, 0, 0))
	end
	if terrain then
		set(terrain, "WaterWaveSize", 0)
		set(terrain, "WaterWaveSpeed", 0)
		set(terrain, "WaterReflectance", 0)
		if level >= 90 then
			set(terrain, "WaterColor", GRAY_MAP)
			set(terrain, "WaterTransparency", 0)
		end
	end
	for _, o in ipairs(Lighting:GetChildren()) do
		optimize(o)
	end
end

local function grayTerrain()
	if not terrain then return end
	for _, mat in ipairs(Enum.Material:GetEnumItems()) do
		pcall(function()
			local color = terrain:GetMaterialColor(mat)
			if savedTerrain[mat] == nil then savedTerrain[mat] = color end
			terrain:SetMaterialColor(mat, GRAY_MAP)
		end)
	end
end
local function batch(list, mine, fn)
	local start = os.clock()
	for _, item in ipairs(list) do
		if token ~= mine then return false end
		fn(item)
		if os.clock() - start > 0.004 then
			task.wait()
			start = os.clock()
		end
	end
	return true
end

local function restoreOne(inst)
	local props = saved[inst]
	if not props then return end
	for prop, value in pairs(props) do
		pcall(function() inst[prop] = value end)
	end
	saved[inst] = nil
end

local function apply(newLevel, status)
	token += 1
	local mine = token
	level = 0
	clearBoxes()
	status.Text = "Đang xử lý..."
	task.spawn(function()
		local list = {}
		for inst in pairs(saved) do table.insert(list, inst) end
		if not batch(list, mine, restoreOne) then return end
		if terrain then
			for mat, color in pairs(savedTerrain) do
				pcall(function() terrain:SetMaterialColor(mat, color) end)
			end
			table.clear(savedTerrain)
		end
		level = newLevel
		if newLevel == 0 then
			status.Text = "Đã khôi phục"
			return
		end
		applyEnvironment()
		if newLevel >= 90 then grayTerrain() end
		if not batch(workspace:GetDescendants(), mine, optimize) then return end
		if not batch(Lighting:GetDescendants(), mine, optimize) then return end
		status.Text = "Đang bật: Fix " .. tostring(newLevel) .. "%"
	end)
end

local queue, head = {}, 1
local function onAdded(o)
	if level == 0 then return end
	if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") then
		optimize(o)
	else
		table.insert(queue, o)
	end
end
workspace.DescendantAdded:Connect(onAdded)
Lighting.DescendantAdded:Connect(onAdded)

RunService.Heartbeat:Connect(function()
	if head > #queue then return end
	local start = os.clock()
	while head <= #queue and os.clock() - start < 0.002 do
		local o = queue[head]
		queue[head] = nil
		head += 1
		if o and o.Parent then optimize(o) end
		if head > #queue then
			table.clear(queue)
			head = 1
		end
	end
end)

task.spawn(function()
	while task.wait(3) do
		if level > 0 then applyEnvironment() end
	end
end)

task.spawn(function()
	while task.wait(30) do
		for inst, props in pairs(saved) do
			local parent = inst.Parent or (props and props.Parent)
			if not (parent and parent:IsDescendantOf(game))
				and inst ~= Lighting and not inst:IsA("Atmosphere") and not inst:IsA("Sky") then
				saved[inst] = nil
			end
		end
	end
end)

-- Buff FPS (culling)
local buff, buffToken = false, 0
local list, known, index = {}, {}, 1

local function track(o)
	if o:IsA("BasePart") and not o:IsA("Terrain") and not known[o] and not o:IsDescendantOf(fx) then
		known[o] = true
		table.insert(list, o)
	end
end

local function check(o, camPos)
	local hide = o:FindFirstAncestorWhichIsA("Accessory") and true or false
	if not hide then
		local s = o.Size
		hide = math.max(s.X, s.Y, s.Z) < 60 and (o.Position - camPos).Magnitude > 300 and not isCharacter(o)
	end
	local value = hide or nil
	if culled[o] ~= value then
		culled[o] = value
		refresh(o)
	end
end

local function setBuff(on)
	if on == buff then return end
	buff = on
	buffToken += 1
	local mine = buffToken
	if on then
		task.spawn(function()
			local start = os.clock()
			for _, o in ipairs(workspace:GetDescendants()) do
				if buffToken ~= mine then return end
				track(o)
				if os.clock() - start > 0.004 then
					task.wait()
					start = os.clock()
				end
			end
		end)
	else
		for o in pairs(culled) do
			culled[o] = nil
			refresh(o)
		end
		table.clear(list)
		table.clear(known)
		index = 1
	end
end

workspace.DescendantAdded:Connect(function(o)
	if buff then track(o) end
end)

RunService.Heartbeat:Connect(function()
	local cam = workspace.CurrentCamera
	if not (buff and cam) then return end
	local start, done = os.clock(), 0
	while #list > 0 and done < #list and os.clock() - start < 0.0015 do
		if index > #list then index = 1 end
		local o = list[index]
		if o and o:IsDescendantOf(workspace) then
			check(o, cam.CFrame.Position)
			index += 1
		else
			if o then known[o], culled[o] = nil, nil end
			list[index] = list[#list]
			list[#list] = nil
		end
		done += 1
	end
end)

task.spawn(function()
	while task.wait(1) do
		for o, box in pairs(proxies) do
			if not o:IsDescendantOf(workspace) then
				removeBox(o)
				hidden90[o] = nil
			else
				box.CFrame = o.CFrame
				box.Transparency = o.Transparency >= 0.5 and 1 or 0
			end
		end
	end
end)

-- Bầu trời + Xóa sương mù + Trời sáng (chống nháy)
local rgb = Color3.fromRGB
local THEMES = {
	dark = {
		name = "Trời tối đen", clock = 0, stars = 0,
		fog = rgb(5, 5, 8), fogStart = 40, fogEnd = 550,
		ambient = rgb(35, 35, 45), air = rgb(20, 20, 30), decay = rgb(10, 10, 18),
		tint = rgb(180, 180, 200), contrast = 0.15, bodies = {},
	},
	sunset = {
		name = "Hoàng hôn", clock = 17.7, stars = 120,
		fog = rgb(225, 110, 65), fogStart = 60, fogEnd = 850,
		ambient = rgb(140, 85, 70), air = rgb(255, 140, 80), decay = rgb(120, 45, 70),
		tint = rgb(255, 210, 185), contrast = 0.12,
		bodies = {
			{ Vector3.new(-180, 130, -480), 110, rgb(255, 115, 45), 0.25 },
		},
	},
	blood = {
		name = "Trăng máu", clock = 0, stars = 900,
		fog = rgb(95, 10, 15), fogStart = 35, fogEnd = 520,
		ambient = rgb(110, 18, 22), air = rgb(190, 20, 25), decay = rgb(55, 0, 5),
		tint = rgb(255, 120, 120), contrast = 0.28,
		bodies = {
			{ Vector3.new(-160, 190, -460), 125, rgb(235, 28, 32), 0 },
			{ Vector3.new(-160, 190, -460), 175, rgb(140, 10, 15), 0.72 },
			{ Vector3.new(0, 260, 0), 950, rgb(115, 12, 18), 0.78 },
		},
	},
	space = {
		name = "Vũ trụ", clock = 0, stars = 5000,
		fog = rgb(12, 8, 34), fogStart = 70, fogEnd = 1100,
		ambient = rgb(55, 45, 110), air = rgb(75, 45, 165), decay = rgb(20, 12, 55),
		tint = rgb(210, 195, 255), contrast = 0.22,
		bodies = {
			{ Vector3.new(220, 195, -440), 115, rgb(135, 80, 255), 0.15 },
			{ Vector3.new(-280, 230, -320), 85, rgb(65, 195, 255), 0.2 },
			{ Vector3.new(40, 250, 420), 140, rgb(255, 95, 195), 0.65 },
		},
	},
}

local themeKey, theme, baseClock, baseFog, cloudsWere
local noFogEnabled, alwaysDayEnabled = false, false
local removed, mine, bodies = {}, {}, {}
local themeToken = 0

local skyCC = Lighting:FindFirstChild("FL_SkyCC") or Instance.new("ColorCorrectionEffect")
skyCC.Name = "FL_SkyCC"
skyCC.Enabled = false
skyCC.Parent = Lighting

local function clearThemeFX()
	for _, o in ipairs(mine) do
		pcall(function() o:Destroy() end)
	end
	table.clear(mine)
	table.clear(bodies)
end

local function applyFogClearNow()
	Lighting.FogStart = 1e6
	Lighting.FogEnd = 1e6
	for _, obj in ipairs(Lighting:GetDescendants()) do
		if obj:IsA("Atmosphere") and obj.Name:sub(1, 3) ~= "FL_" then
			obj.Density = 0
			obj.Haze = 0
			obj.Glare = 0
		end
	end
end

local function updateSky()
	for _, o in ipairs(Lighting:GetChildren()) do
		if o.Name:sub(1, 3) ~= "FL_"
			and ((o:IsA("Atmosphere") and (theme or level >= 90 or noFogEnabled)) or (o:IsA("Sky") and theme)) then
			removed[o] = true
			o.Parent = nil
		end
	end
	for o in pairs(removed) do
		if not theme and not noFogEnabled and (o:IsA("Sky") or level < 90) then
			removed[o] = nil
			o.Parent = Lighting
		end
	end

	if theme then
		baseClock = baseClock or Lighting.ClockTime
		Lighting.ClockTime = alwaysDayEnabled and 14 or theme.clock
		Lighting.Ambient = theme.ambient
		Lighting.OutdoorAmbient = theme.ambient
		skyCC.TintColor = theme.tint
		skyCC.Contrast = theme.contrast
		skyCC.Enabled = true
		if noFogEnabled then
			applyFogClearNow()
		else
			Lighting.FogStart = theme.fogStart
			Lighting.FogEnd = theme.fogEnd
			Lighting.FogColor = theme.fog
		end
	else
		if baseClock and not alwaysDayEnabled then
			Lighting.ClockTime, baseClock = baseClock, nil
		end
		skyCC.Enabled = false
		if alwaysDayEnabled then
			Lighting.ClockTime = 14
		end
		if noFogEnabled then
			applyFogClearNow()
		elseif level >= 90 then
			baseFog = baseFog or { Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor }
			Lighting.FogStart, Lighting.FogEnd = 80, 900
			Lighting.FogColor = rgb(170, 170, 175)
		elseif baseFog then
			Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor = table.unpack(baseFog)
			baseFog = nil
		end
	end
	local clouds = terrain and terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		if theme or noFogEnabled then
			if cloudsWere == nil then cloudsWere = clouds.Enabled end
			clouds.Enabled = false
		elseif cloudsWere ~= nil then
			clouds.Enabled = cloudsWere and level == 0
			cloudsWere = nil
		end
	end
end

local function setTheme(key)
	themeToken += 1
	clearThemeFX()
	themeKey = key
	theme = key and THEMES[key] or nil
	if theme then
		local sky = Instance.new("Sky")
		sky.Name = "FL_Sky"
		sky.StarCount = theme.stars
		sky.CelestialBodiesShown = false
		sky.SunAngularSize = 0
		sky.MoonAngularSize = 0
		sky.Parent = Lighting
		table.insert(mine, sky)

		if theme.air and not noFogEnabled then
			local air = Instance.new("Atmosphere")
			air.Name = "FL_Air"
			air.Color = theme.air
			air.Decay = theme.decay or theme.air
			air.Density = 0.36
			air.Haze = 2.4
			air.Glare = 0.35
			air.Parent = Lighting
			table.insert(mine, air)
		end

		for _, data in ipairs(theme.bodies or {}) do
			local ball = Instance.new("Part")
			ball.Name = "FL_SkyBody"
			ball.Shape = Enum.PartType.Ball
			ball.Size = Vector3.one * data[2]
			ball.Color = data[3]
			ball.Material = Enum.Material.Neon
			ball.Transparency = data[4] or 0
			ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch = true, false, false, false
			ball.CastShadow = false
			ball.Parent = fx
			table.insert(mine, ball)
			table.insert(bodies, { ball, data[1] })
		end
	end
	updateSky()
end

-- 1 loop duy nhất: bám sky bodies mượt + đồng bộ nhẹ (không tạo loop chồng)
local skySyncAcc = 0
RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if cam and #bodies > 0 then
		local pos = cam.CFrame.Position
		for _, b in ipairs(bodies) do
			b[1].CFrame = CFrame.new(pos + b[2])
		end
	end
	skySyncAcc += dt
	if skySyncAcc < 0.75 then return end
	skySyncAcc = 0
	if alwaysDayEnabled and (Lighting.ClockTime < 6 or Lighting.ClockTime > 18) then
		Lighting.ClockTime = 14
	end
	if noFogEnabled and Lighting.FogEnd < 5e5 then
		applyFogClearNow()
	end
	if theme then
		updateSky()
	end
end)

-- ESP
local espEnabled = false
local espGuis = {}

local function clearEspForPlayer(plr)
	local g = espGuis[plr]
	if g then
		g:Destroy()
		espGuis[plr] = nil
	end
end

local function ensureEspForPlayer(plr)
	if not espEnabled or plr == player then return end
	local char = plr.Character
	local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart"))
	if not root then return end
	clearEspForPlayer(plr)

	local bb = Instance.new("BillboardGui")
	bb.Name = "FL_ESP"
	bb.Adornee = root
	bb.Size = UDim2.fromOffset(140, 46)
	bb.StudsOffset = Vector3.new(0, 2.2, 0)
	bb.AlwaysOnTop = true
	bb.Parent = fx

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, 0, 0, 18)
	nameLbl.Position = UDim2.fromOffset(0, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = plr.DisplayName
	nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLbl.TextStrokeTransparency = 0.2
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 13
	nameLbl.Parent = bb

	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(12, 12)
	dot.Position = UDim2.new(0.5, -6, 0, 24)
	dot.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
	dot.BorderSizePixel = 0
	dot.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = dot

	espGuis[plr] = bb
end

local function setEsp(on)
	espEnabled = on
	if not on then
		for plr in pairs(espGuis) do
			clearEspForPlayer(plr)
		end
		return
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		ensureEspForPlayer(plr)
	end
end

Players.PlayerAdded:Connect(function(plr)
	plr.CharacterAdded:Connect(function()
		if espEnabled then
			task.wait(0.2)
			ensureEspForPlayer(plr)
		end
	end)
end)
Players.PlayerRemoving:Connect(clearEspForPlayer)
for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= player then
		plr.CharacterAdded:Connect(function()
			if espEnabled then
				task.wait(0.2)
				ensureEspForPlayer(plr)
			end
		end)
	end
end

-- UI
local playerGui = player:WaitForChild("PlayerGui")
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function round(o, r)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, o)
	return o
end
local function applyRedBlackTheme(frame, radius, thickness)
	round(frame, radius)
	make("UIGradient", {
		Rotation = 135,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(12, 10, 12)),
			ColorSequenceKeypoint.new(0.55, rgb(32, 8, 12)),
			ColorSequenceKeypoint.new(1, rgb(95, 14, 22)),
		}),
	}, frame)
	make("UIStroke", {
		Thickness = thickness or 2,
		Color = rgb(225, 40, 52),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, frame)
end

local gui = make("ScreenGui", {
	Name = "FixLagBloxKid",
	ResetOnSpawn = false,
	DisplayOrder = 100,
}, playerGui)

local isUnlocked = false
local keyFrame = make("Frame", {
	Size = UDim2.fromOffset(280, 160),
	Position = UDim2.new(0.5, -140, 0.5, -80),
	BackgroundColor3 = rgb(18, 10, 12),
	ClipsDescendants = true,
}, gui)
applyRedBlackTheme(keyFrame, 12, 2)

make("Frame", { Size = UDim2.new(1, 0, 0, 3), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = rgb(255, 50, 60), BorderSizePixel = 0 }, keyFrame)
make("TextLabel", { Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 10), BackgroundTransparency = 1, Text = "NHẬP KEY - FIX LAG BLOX KID", TextColor3 = rgb(255, 225, 225), Font = Enum.Font.GothamBlack, TextSize = 14 }, keyFrame)

local keyBox = make("TextBox", {
	Size = UDim2.new(1, -24, 0, 36), Position = UDim2.fromOffset(12, 46),
	BackgroundColor3 = rgb(26, 14, 16), Text = "", PlaceholderText = "Nhập key...",
	PlaceholderColor3 = rgb(175, 120, 125), TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold, TextSize = 14, ClearTextOnFocus = false,
}, keyFrame)
round(keyBox, 8)
make("UIStroke", { Thickness = 1, Color = rgb(160, 35, 45), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, keyBox)

local keyMsg = make("TextLabel", {
	Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 86),
	BackgroundTransparency = 1, Text = "", TextColor3 = rgb(255, 95, 95),
	Font = Enum.Font.Gotham, TextSize = 12,
}, keyFrame)

local keyBtn = make("TextButton", {
	Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 110),
	BackgroundColor3 = rgb(195, 32, 44), Text = "Xác nhận",
	TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13,
}, keyFrame)
round(keyBtn, 8)

local logo = make("TextButton", {
	Size = UDim2.fromOffset(58, 58), Position = UDim2.new(0, 12, 0.35, 0),
	BackgroundColor3 = Color3.fromRGB(25, 25, 30), Text = "--\nFPS",
	TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBlack, TextSize = 17, Visible = false,
}, gui)
round(logo, 29)
local stroke = make("UIStroke", { Thickness = 3, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, logo)

local frames, last = 0, os.clock()
RunService.RenderStepped:Connect(function()
	frames += 1
	local now = os.clock()
	if now - last >= 0.5 then
		local fps = math.floor(frames / (now - last) + 0.5)
		logo.Text = tostring(fps) .. "\nFPS"
		stroke.Color = fps >= 50 and Color3.fromRGB(60, 220, 90)
			or fps >= 30 and Color3.fromRGB(255, 200, 40)
			or Color3.fromRGB(255, 70, 70)
		frames, last = 0, now
	end
end)

local menu = make("Frame", {
	Size = UDim2.fromOffset(264, 392),
	BackgroundColor3 = rgb(18, 10, 12),
	Visible = false,
	ClipsDescendants = true,
}, gui)
applyRedBlackTheme(menu, 14, 2)

local header = make("Frame", { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = rgb(150, 20, 30), BorderSizePixel = 0 }, menu)
make("UIGradient", {
	Rotation = 0,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(185, 24, 36)),
		ColorSequenceKeypoint.new(1, rgb(70, 10, 16)),
	}),
}, header)
make("TextLabel", { Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, Text = "FIX LAG BLOX KID", TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.45, Font = Enum.Font.GothamBlack, TextSize = 15 }, header)

local status = make("TextLabel", {
	Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 360),
	BackgroundTransparency = 1, Text = "Chưa bật", TextColor3 = rgb(255, 200, 200),
	Font = Enum.Font.GothamBold, TextSize = 13,
}, menu)

local count = 0
local function button(text, action, accent)
	local b = make("TextButton", {
		Size = UDim2.fromOffset(121, 36),
		Position = UDim2.fromOffset(8 + (count % 2) * 127, 42 + math.floor(count / 2) * 40),
		Text = text,
		BackgroundColor3 = accent and rgb(145, 24, 34) or rgb(34, 18, 22),
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
	}, menu)
	count += 1
	round(b, 8)
	make("UIStroke", { Thickness = 1, Color = accent and rgb(255, 75, 85) or rgb(165, 36, 46), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	b.Activated:Connect(function() action(b) end)
	return b
end

button("Fix 70%", function() apply(70, status) end)
button("Fix 80%", function() apply(80, status) end)
button("Fix 90%", function() apply(90, status) end)

local buffButton
buffButton = button("Buff FPS: TẮT", function(b)
	setBuff(not buff)
	b.Text = buff and "Buff FPS: BẬT" or "Buff FPS: TẮT"
end)

for _, key in ipairs({ "dark", "sunset", "blood", "space" }) do
	button(THEMES[key].name, function()
		alwaysDayEnabled = false
		setTheme(key)
	end)
end
button("Trời gốc", function() setTheme(nil) end)

local fogButton
fogButton = button("Xóa sương: TẮT", function(b)
	noFogEnabled = not noFogEnabled
	b.Text = noFogEnabled and "Xóa sương: BẬT" or "Xóa sương: TẮT"
	updateSky()
end)

local dayButton
dayButton = button("Trời sáng: TẮT", function(b)
	alwaysDayEnabled = not alwaysDayEnabled
	b.Text = alwaysDayEnabled and "Trời sáng: BẬT" or "Trời sáng: TẮT"
	if alwaysDayEnabled then
		Lighting.ClockTime = 14
	end
	updateSky()
end)
local espButton
espButton = button("ESP: TẮT", function(b)
	setEsp(not espEnabled)
	b.Text = espEnabled and "ESP: BẬT" or "ESP: TẮT"
end)

button("Khôi phục", function()
	setBuff(false)
	buffButton.Text = "Buff FPS: TẮT"
	setEsp(false)
	espButton.Text = "ESP: TẮT"
	noFogEnabled = false
	fogButton.Text = "Xóa sương: TẮT"
	alwaysDayEnabled = false
	dayButton.Text = "Trời sáng: TẮT"
	apply(0, status)
	setTheme(nil)
end, true)

keyBtn.Activated:Connect(function()
	if keyBox.Text == KEY_REQUIRED then
		isUnlocked = true
		keyFrame.Visible = false
		logo.Visible = true
	else
		keyMsg.Text = "Sai key! Thử lại."
	end
end)

local dragInput, moved, startInput, startPos
local function placeMenu()
	local screen = gui.AbsoluteSize
	local p = logo.AbsolutePosition - gui.AbsolutePosition
	local x = p.X + 66
	if x + 264 > screen.X then x = p.X - 272 end
	local y = math.clamp(p.Y, 0, math.max(0, screen.Y - 392))
	menu.Position = UDim2.fromOffset(x, y)
end

logo.InputBegan:Connect(function(input)
	if not isUnlocked then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragInput, moved = input, false
		startInput, startPos = input.Position, logo.Position
	end
end)

UIS.InputChanged:Connect(function(input)
	if not dragInput then return end
	local same = input == dragInput
		or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
	if not same then return end
	local d = input.Position - startInput
	if d.Magnitude > 8 then moved = true end
	if moved then
		logo.Position = startPos + UDim2.fromOffset(d.X, d.Y)
		placeMenu()
	end
end)

UIS.InputEnded:Connect(function(input)
	if dragInput and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
		dragInput = nil
		if not moved then
			placeMenu()
			menu.Visible = not menu.Visible
		end
	end
end)
