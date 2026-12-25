--[[
    ZENITH CLIENT  |  LocalScript -> StarterPlayer > StarterPlayerScripts
    ClickGUI style dropdown menu.

    RightShift         open / close menu (changeable in Settings > GUI)
    Left click module  toggle it (Action modules run, Settings-tab entries expand)
    Right click module drop down its settings + keybind
    Drag panel header  move panel      |  Right click header: collapse panel
    Search bar         Ctrl+F or click it. Enter toggles the top result
]]

local Players         = game:GetService("Players")
local RunService      = game:GetService("RunService")
local UIS             = game:GetService("UserInputService")
local TweenService    = game:GetService("TweenService")
local Lighting        = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local Stats           = game:GetService("Stats")
local TextService     = game:GetService("TextService")
local GuiService      = game:GetService("GuiService")

local LP     = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse  = LP:GetMouse()
local PG     = LP:WaitForChild("PlayerGui")

do
-- the gui can now live in PlayerGui, gethui(), or CoreGui depending on what the executor offers,
-- so a re-run of the script has to check all three or it'll leave the old one running alongside the new one
local hosts = { PG }
do local ok, h = pcall(function() return gethui and gethui() end); if ok and h then hosts[#hosts + 1] = h end end
do local ok, h = pcall(function() return game:GetService("CoreGui") end); if ok and h then hosts[#hosts + 1] = h end end
for _, host in ipairs(hosts) do
	local ok, oldGui = pcall(function() return host:FindFirstChild("ZenithClient") end)
	if ok and oldGui then pcall(function() oldGui:Destroy() end) end
end
end
do
local oldBlur = Lighting:FindFirstChild("ZenithBlur"); if oldBlur then oldBlur:Destroy() end
end
pcall(function() RunService:UnbindFromRenderStep("ZenithRender") end)

local CLIENT, VERSION = "ZENITH", "v3.0"
local FONT, FONT_B = Enum.Font.GothamMedium, Enum.Font.GothamBold

----------------------------------------------------------------------
-- helpers
----------------------------------------------------------------------
local Conns = {}
local function Conn(sig, fn) local c = sig:Connect(fn); table.insert(Conns, c); return c end
local function Safe(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then warn("[Zenith] " .. tostring(err)) end
end
local function Hum() local c = LP.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function Root() local c = LP.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function Typing() return UIS:GetFocusedTextBox() ~= nil end
local function Down(k) return UIS:IsKeyDown(k) and not Typing() end
local function RayParams()
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { LP.Character }
	return p
end
local function New(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	if parent then i.Parent = parent end
	return i
end
local function Fmt(v) return string.format("%g", v) end
local function B255(x) return math.floor(x * 255 + 0.5) end
local function Rgb(c) return string.format("rgb(%d,%d,%d)", B255(c.R), B255(c.G), B255(c.B)) end

----------------------------------------------------------------------
-- theme + painters (anything that depends on accent / state)
----------------------------------------------------------------------
local Themes = {
	Purple = Color3.fromRGB(160, 90, 255), Blue = Color3.fromRGB(70, 130, 255),
	Cyan = Color3.fromRGB(0, 200, 215),    Green = Color3.fromRGB(70, 215, 110),
	Red = Color3.fromRGB(255, 70, 80),     Orange = Color3.fromRGB(255, 150, 50),
	Pink = Color3.fromRGB(255, 100, 200),  Rainbow = Color3.new(1, 1, 1),
	Teal = Color3.fromRGB(0, 180, 170),    Lime = Color3.fromRGB(170, 230, 50),
	Yellow = Color3.fromRGB(250, 220, 60), Magenta = Color3.fromRGB(230, 50, 200),
	Indigo = Color3.fromRGB(90, 80, 230),  Coral = Color3.fromRGB(255, 115, 95),
	Sky = Color3.fromRGB(110, 190, 255),   Snow = Color3.fromRGB(235, 235, 245),
}
-- animated themes: the accent drifts through these colors. one "Theme Speed" slider drives all of them
local function RGBs(...) local t = {} for _, c in ipairs({ ... }) do t[#t + 1] = Color3.fromRGB(c[1], c[2], c[3]) end return t end
Themes.G = {
	Astral = RGBs({150, 85, 255}, {70, 125, 255}, {0, 205, 235}, {55, 235, 170}),
	Ocean = RGBs({0, 119, 255}, {0, 198, 255}, {0, 255, 208}),
	Sunset = RGBs({255, 94, 98}, {255, 153, 102}, {255, 209, 102}, {240, 101, 149}),
	Ember = RGBs({255, 61, 0}, {255, 143, 0}, {255, 213, 79}),
	Forest = RGBs({27, 158, 90}, {123, 216, 143}, {46, 196, 182}),
	Sakura = RGBs({255, 158, 199}, {255, 200, 221}, {199, 125, 255}),
	Ice = RGBs({160, 233, 255}, {111, 177, 255}, {224, 247, 255}),
	Toxic = RGBs({182, 255, 0}, {0, 230, 118}, {57, 255, 20}),
	Vaporwave = RGBs({255, 113, 206}, {185, 103, 255}, {1, 205, 254}, {5, 255, 161}),
	Galaxy = RGBs({125, 70, 210}, {117, 151, 222}, {196, 113, 237}, {18, 194, 233}),
	Gold = RGBs({249, 212, 35}, {255, 154, 0}, {255, 241, 168}),
	Mint = RGBs({127, 255, 212}, {62, 224, 176}, {184, 255, 233}),
	Crimson = RGBs({200, 20, 40}, {255, 23, 68}, {255, 97, 111}),
	Lavender = RGBs({179, 157, 219}, {149, 117, 205}, {225, 190, 231}),
	Neon = RGBs({255, 0, 255}, {0, 255, 255}),
	Candy = RGBs({255, 154, 158}, {250, 208, 196}, {161, 140, 209}),
	Twilight = RGBs({106, 130, 251}, {252, 92, 125}),
	Peach = RGBs({255, 184, 140}, {255, 126, 95}),
	Mojito = RGBs({29, 151, 108}, {147, 249, 185}),
	Monochrome = RGBs({255, 255, 255}, {150, 150, 160}, {90, 90, 100}),
}
Themes.Speed = 0.2
local ThemeOrder = { "Purple", "Blue", "Cyan", "Green", "Red", "Orange", "Pink", "Teal", "Lime", "Yellow", "Magenta", "Indigo", "Coral", "Sky", "Snow" }
do
	local gs = {}
	for n, st in pairs(Themes.G) do Themes[n] = st[1]; gs[#gs + 1] = n end
	table.sort(gs)
	table.remove(gs, table.find(gs, "Astral"))
	table.insert(ThemeOrder, "Astral")
	for _, n in ipairs(gs) do table.insert(ThemeOrder, n) end
	table.insert(ThemeOrder, "Rainbow")
end
local ThemeName = "Purple"

local function Accent(offset)
	if ThemeName == "Rainbow" then
		return Color3.fromHSV((tick() * Themes.Speed * 1.25 + (offset or 0)) % 1, 0.65, 1)
	end
	local stops = Themes.G[ThemeName]
	if stops then
		local n = #stops
		local t = ((tick() * Themes.Speed * 0.5 + (offset or 0) * 0.5) % 1) * n
		local i = math.floor(t)
		local f = t - i
		return stops[i % n + 1]:Lerp(stops[(i + 1) % n + 1], f * f * (3 - 2 * f))
	end
	return Themes[ThemeName]
end

local Painters = {}
local function AddPainter(inst, fn, mod)
	fn()
	table.insert(Painters, { inst = inst, fn = fn, mod = mod })
end
local function Repaint(mod)
	for i = #Painters, 1, -1 do
		local p = Painters[i]
		if not p.inst.Parent then table.remove(Painters, i)
		elseif mod == nil or p.mod == mod then p.fn() end
	end
end
local function Reg(inst, prop, offset)
	AddPainter(inst, function() inst[prop] = Accent(offset) end)
end

local C_HEAD, C_ROW, C_ROWHOV, C_SET = Color3.fromRGB(16, 16, 22), Color3.fromRGB(24, 24, 32), Color3.fromRGB(38, 38, 50), Color3.fromRGB(15, 15, 20)
local C_DIM, C_LIGHT, WHITE = Color3.fromRGB(135, 135, 150), Color3.fromRGB(200, 200, 212), Color3.new(1, 1, 1)

----------------------------------------------------------------------
-- module system
----------------------------------------------------------------------
local Categories = { "Combat", "Movement", "Player", "Render", "Utility", "Settings" }
local CatDesc = {
	Combat = "Aim helpers, hitbox tools and targeting for your own game.",
	Movement = "Modules that change how you move around the world.",
	Player = "Modules that change or protect your own character.",
	Render = "Modules that change what you see on your screen.",
	Utility = "Teleports, tools and quality-of-life modules.",
	Settings = "Configure Zenith itself: theme, menu, array list and more.",
}
local Modules, ByCat = {}, {}
for _, c in ipairs(Categories) do ByCat[c] = {} end
local ui = {}

-- everything Zenith saves lives in workspace/Zenith (created on run)
ui.Dir = "Zenith"
function ui.EnsureDir()
	pcall(function()
		if type(isfolder) == "function" and type(makefolder) == "function" then
			if not isfolder(ui.Dir) then makefolder(ui.Dir) end
			if not isfolder(ui.Dir .. "/Scripts") then makefolder(ui.Dir .. "/Scripts") end
		end
	end)
end
ui.EnsureDir()
-- reads the first of these files that exists (current name first, then the names the old versions used inside the folder)
function ui.FindFile(names)
	if type(isfile) ~= "function" then return nil end
	for _, n in ipairs(names) do
		local ok, e = pcall(isfile, n)
		if ok and e then return n end
	end
end
function ui.WriteFile(path, data)
	ui.EnsureDir()
	return pcall(writefile, path, data)
end

-- the per-frame version of Repaint for animated themes. Anything inside the menu is only repainted while the menu is
-- open (it repaints everything as soon as the menu opens again), so a closed menu costs almost nothing.
function ui.RepaintLive()
	local open = ui.MenuOpen
	for i = #Painters, 1, -1 do
		local p = Painters[i]
		if not p.inst.Parent then
			table.remove(Painters, i)
		else
			if p.menu == nil then p.menu = ui.MenuFrame ~= nil and p.inst:IsDescendantOf(ui.MenuFrame) end
			if open or not p.menu then p.fn() end
		end
	end
end

----------------------------------------------------------------------
-- Zenith logo, drawn from polygons at runtime (no image upload needed)
----------------------------------------------------------------------
-- polygons are flat {x1, y1, x2, y2, ...} in the original 1254px artwork; each one is filled one
-- pixel row at a time so it stays crisp at any size
ui.LogoShapes = {
	Mark = {
		{ 734, 672, 534, 387, 282, 731, 340, 729, 533, 473, 704, 714 },
		{ 721, 719, 724, 731, 753, 731, 814, 654, 874, 731, 926, 731, 815, 588 },
	},
	Dots = { { 647.5, 488, 12 }, { 679.5, 534.5, 8.5 } },
	Letters = {
		{ 387, 785, 387, 791, 409, 791, 387, 818, 387, 823, 419, 823, 419, 818, 397, 818, 418, 790, 418, 785 },
		{ 475, 785, 475, 823, 503, 823, 503, 818, 481, 818, 481, 807, 500, 807, 500, 801, 481, 801, 481, 791, 503, 791, 503, 785 },
		{ 559, 785, 559, 823, 565, 823, 565, 798, 589, 823, 594, 823, 594, 785, 588, 785, 588, 811, 564, 785 },
		{ 651, 785, 651, 823, 657, 823, 657, 785 },
		{ 711, 785, 711, 791, 722, 791, 722, 823, 728, 823, 728, 791, 740, 791, 740, 785 },
		{ 793, 785, 793, 823, 799, 823, 799, 807, 820, 807, 820, 823, 826, 823, 826, 785, 820, 785, 820, 801, 799, 801, 799, 785 },
	},
}
-- height = pixel height of the logo. opts.text draws the ZENITH wordmark underneath, opts.color is the
-- shape color (the theme accent by default, so the whole logo follows your theme)
function ui.DrawLogo(parent, height, opts)
	opts = opts or {}
	local OX, OY, FW, MH, FH = 282, 386, 644, 346, 437
	local s = height / (opts.text and FH or MH)
	local fixed = opts.color
	local root = New("Frame", { Name = "ZenithLogo", Size = UDim2.fromOffset(math.floor(FW * s + 0.5), math.floor(height + 0.5)), BackgroundTransparency = 1, BorderSizePixel = 0 }, parent)
	local function fill(poly, off)
		local parts = {}
		local n = #poly / 2
		local ymin, ymax = math.huge, -math.huge
		for i = 2, #poly, 2 do ymin = math.min(ymin, poly[i]); ymax = math.max(ymax, poly[i]) end
		local SUB = 4
		for r = math.floor((ymin - OY) * s), math.ceil((ymax - OY) * s) - 1 do
			local cov, lo, hi = {}, math.huge, -math.huge
			for k = 0, SUB - 1 do
				local sy = OY + (r + (k + 0.5) / SUB) / s
				local xs = {}
				for i = 1, n do
					local j = i % n + 1
					local ax, ay, bx, by = poly[2 * i - 1], poly[2 * i], poly[2 * j - 1], poly[2 * j]
					if (ay <= sy and sy < by) or (by <= sy and sy < ay) then
						table.insert(xs, ax + (sy - ay) / (by - ay) * (bx - ax))
					end
				end
				table.sort(xs)
				for q = 1, #xs - 1, 2 do
					local pa, pb = (xs[q] - OX) * s, (xs[q + 1] - OX) * s
					local c0, c1 = math.floor(pa), math.floor(pb)
					lo, hi = math.min(lo, c0), math.max(hi, c1)
					if c0 == c1 then
						cov[c0] = (cov[c0] or 0) + (pb - pa) / SUB
					else
						cov[c0] = (cov[c0] or 0) + (c0 + 1 - pa) / SUB
						for c = c0 + 1, c1 - 1 do cov[c] = (cov[c] or 0) + 1 / SUB end
						cov[c1] = (cov[c1] or 0) + (pb - c1) / SUB
					end
				end
			end
			local c = lo
			while c <= hi do
				local v = cov[c] or 0
				if v >= 0.98 then
					local start = c
					while c + 1 <= hi and (cov[c + 1] or 0) >= 0.98 do c += 1 end
					table.insert(parts, New("Frame", { Position = UDim2.fromOffset(start, r), Size = UDim2.fromOffset(c - start + 1, 1), BackgroundColor3 = fixed or WHITE, BorderSizePixel = 0 }, root))
				elseif v > 0.04 then
					table.insert(parts, New("Frame", { Position = UDim2.fromOffset(c, r), Size = UDim2.fromOffset(1, 1), BackgroundColor3 = fixed or WHITE, BackgroundTransparency = 1 - math.min(v, 1), BorderSizePixel = 0 }, root))
				end
				c += 1
			end
		end
		-- the whole logo follows the theme; one painter per shape keeps it cheap
		if not fixed then
			AddPainter(root, function()
				local c = Accent(off)
				for _, f in ipairs(parts) do f.BackgroundColor3 = c end
			end)
		end
	end
	-- first choice: paint the logo once into a high resolution image with smooth edges
	local function cover(k)
		local sr = s * k
		local TW, TH = math.ceil(FW * sr), math.ceil(height * k)
		local A = table.create(TW * TH, 0)
		local SUB = 4
		local function addPoly(poly)
			local n = #poly / 2
			local ymin, ymax = math.huge, -math.huge
			for i = 2, #poly, 2 do ymin = math.min(ymin, poly[i]); ymax = math.max(ymax, poly[i]) end
			for r = math.max(0, math.floor((ymin - OY) * sr)), math.min(TH - 1, math.ceil((ymax - OY) * sr) - 1) do
				for q = 0, SUB - 1 do
					local sy = OY + (r + (q + 0.5) / SUB) / sr
					local xs = {}
					for i = 1, n do
						local j = i % n + 1
						local ax, ay, bx, by = poly[2 * i - 1], poly[2 * i], poly[2 * j - 1], poly[2 * j]
						if (ay <= sy and sy < by) or (by <= sy and sy < ay) then table.insert(xs, ax + (sy - ay) / (by - ay) * (bx - ax)) end
					end
					table.sort(xs)
					for t = 1, #xs - 1, 2 do
						local pa, pb = (xs[t] - OX) * sr, (xs[t + 1] - OX) * sr
						local c0, c1 = math.max(0, math.floor(pa)), math.min(TW - 1, math.floor(pb))
						for c = c0, c1 do
							local cover = math.min(pb, c + 1) - math.max(pa, c)
							if cover > 0 then local idx = r * TW + c + 1; A[idx] = math.min(1, A[idx] + cover / SUB) end
						end
					end
				end
			end
		end
		for _, poly in ipairs(ui.LogoShapes.Mark) do addPoly(poly) end
		if opts.text then for _, poly in ipairs(ui.LogoShapes.Letters) do addPoly(poly) end end
		for _, d in ipairs(ui.LogoShapes.Dots) do
			local cx, cy, rad = (d[1] - OX) * sr, (d[2] - OY) * sr, math.max(d[3] * sr, 1)
			for r = math.max(0, math.floor(cy - rad - 1)), math.min(TH - 1, math.ceil(cy + rad + 1)) do
				for c = math.max(0, math.floor(cx - rad - 1)), math.min(TW - 1, math.ceil(cx + rad + 1)) do
					local hit = 0
					for qy = 0, 3 do for qx = 0, 3 do
						local dx, dy = c + (qx + 0.5) / 4 - cx, r + (qy + 0.5) / 4 - cy
						if dx * dx + dy * dy <= rad * rad then hit += 1 end
					end end
					if hit > 0 then local idx = r * TW + c + 1; A[idx] = math.min(1, A[idx] + hit / 16) end
				end
			end
		end
		return A, TW, TH
	end
	local okImg = pcall(function()
		local A, TW, TH = cover(height <= 48 and 2 or math.clamp(math.floor(900 / math.max(FW * s, height)), 1, 5))
		local buf = buffer.create(TW * TH * 4)
		for i = 1, TW * TH do
			local o = (i - 1) * 4
			buffer.writeu8(buf, o, 255); buffer.writeu8(buf, o + 1, 255); buffer.writeu8(buf, o + 2, 255)
			buffer.writeu8(buf, o + 3, math.floor(A[i] * 255 + 0.5))
		end
		local ei = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(TW, TH) })
		ei:WritePixelsBuffer(Vector2.zero, Vector2.new(TW, TH), buf)
		local img = New("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ImageColor3 = fixed or WHITE }, root)
		img.ImageContent = Content.fromObject(ei)
		if not fixed then AddPainter(img, function() img.ImageColor3 = Accent(0) end) end
	end)
	if okImg then return root end
	if height <= 64 then
		-- small logos: one pixel of exact coverage per frame, so edges are smooth at the size they are shown at
		local A, TW, TH = cover(1)
		local frames = ui.PixelFrames(root, A, TW, TH)
		if fixed then for _, f in ipairs(frames) do f.BackgroundColor3 = fixed end
		else AddPainter(root, function() local c = Accent(0); for _, f in ipairs(frames) do f.BackgroundColor3 = c end end) end
		return root
	end
	for i, p in ipairs(ui.LogoShapes.Mark) do fill(p, 0) end
	for i, d in ipairs(ui.LogoShapes.Dots) do
		local size = math.max(2, d[3] * 2 * s)
		local dot = New("Frame", { Position = UDim2.fromOffset((d[1] - OX) * s - size / 2, (d[2] - OY) * s - size / 2), Size = UDim2.fromOffset(size, size), BorderSizePixel = 0 }, root)
		New("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		AddPainter(dot, function() dot.BackgroundColor3 = fixed or Accent(0) end)
	end
	if opts.text then for i, p in ipairs(ui.LogoShapes.Letters) do fill(p, 0) end end
	return root
end

-- brief fade-in logo when the client loads
function ui.Splash(onDone)
	local cg = New("CanvasGroup", { Name = "Splash", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(460, 330), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 50 }, ui.Gui)
	local logo = ui.DrawLogo(cg, 250, { text = true })
	logo.AnchorPoint = Vector2.new(0.5, 0.5)
	logo.Position = UDim2.new(0.5, 0, 0.5, -8)
	New("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(300, 18), BackgroundTransparency = 1, Font = FONT, TextSize = 13, TextColor3 = C_DIM, Text = "ZENITH CLIENT  " .. VERSION }, cg)
	-- everything else stays hidden (shrunk to nothing) until the logo shoots outward into it
	pcall(ui.Layout, true)
	ui.Splashing = true
	local targets = {}
	for _, f in ipairs({ ui.TopRight, ui.Gui:FindFirstChild("WatermarkHolder") or false, ui.Gui:FindFirstChild("Info") or false, ui.Gui:FindFirstChild("ZenithTabGui") or false }) do
		if f then
			targets[#targets + 1] = { f = f, pos = f.Position, us = New("UIScale", { Name = "ZSplash", Scale = 0.001 }, f) }
		end
	end
	local lus = New("UIScale", { Scale = 1 }, cg)
	ui.Gui.Enabled = true
	TweenService:Create(cg, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }):Play()
	task.delay(2, function()
		local vp = ui.Gui.AbsoluteSize
		ui.Splashing = false
		pcall(ui.Layout, true)
		ui.Splashing = true
		for _, t in ipairs(targets) do t.pos = t.f.Position end
		if cg.Parent then
			TweenService:Create(lus, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.5 }):Play()
			local t2 = TweenService:Create(cg, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 1 })
			t2:Play()
			t2.Completed:Connect(function() cg:Destroy() end)
		end
		for i, t in ipairs(targets) do
			task.delay((i - 1) * 0.1, function()
				local f = t.f
				if not f.Parent then return end
				f.Position = UDim2.fromOffset(vp.X / 2, vp.Y * 0.45)
				local info = TweenInfo.new(0.8, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				TweenService:Create(t.us, info, { Scale = 1 }):Play()
				local tw = TweenService:Create(f, info, { Position = t.pos })
				tw.Completed:Connect(function() f.Position = t.pos; t.us:Destroy() end)
				tw:Play()
			end)
		end
		task.delay(#targets * 0.1 + 1, function() ui.Splashing = false; if onDone then onDone() end end)
	end)
end

-- the game's own values, saved before anything here can change them; modules go back to these when turned off
ui.Def = { FOV = Camera.FieldOfView, Gravity = workspace.Gravity, MaxZoom = LP.CameraMaxZoomDistance, MinZoom = LP.CameraMinZoomDistance }
function ui.CaptureHumanoid(h)
	ui.Def.WalkSpeed, ui.Def.JumpPower, ui.Def.UseJumpPower = h.WalkSpeed, h.JumpPower, h.UseJumpPower
	ui.Def.HipHeight, ui.Def.AutoRotate = h.HipHeight, h.AutoRotate
end
do
	local h0 = Hum()
	if h0 then ui.CaptureHumanoid(h0) end
	Conn(LP.CharacterAdded, function(c)
		local h = c:WaitForChild("Humanoid", 5)
		if h then ui.CaptureHumanoid(h) end
	end)
end

-- ---- mobile support -------------------------------------------------
-- ui.Phone: a touch device without a keyboard (layout gets bigger touch targets and scrolling panels)
ui.Phone = UIS.TouchEnabled and not UIS.KeyboardEnabled
-- the movement stick, as x = right and y = forward (-1 to 1), for flying and freecam
function ui.Controls()
	if ui._ctl == nil then
		local ok, c = pcall(function()
			return require(LP:WaitForChild("PlayerScripts", 3):WaitForChild("PlayerModule", 3)):GetControls()
		end)
		ui._ctl = ok and c or false
	end
	return ui._ctl
end
function ui.MoveVec()
	if not UIS.TouchEnabled then return Vector2.zero end
	local c = ui.Controls()
	if c then
		local ok, v = pcall(function() return c:GetMoveVector() end)
		if ok and v then return Vector2.new(v.X, -v.Z) end
	end
	local h = Hum()
	if h and h.MoveDirection.Magnitude > 0 then
		local cf = Camera.CFrame
		local fwd = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		if fwd.Magnitude > 0 then return Vector2.new(h.MoveDirection:Dot(cf.RightVector), h.MoveDirection:Dot(fwd.Unit)) end
	end
	return Vector2.zero
end
-- round hold-to-use button on the right edge of the screen; slot 0 is the lowest. Returns { held, btn }
function ui.TouchBtn(text, slot)
	local st = { held = false }
	local b = New("TextButton", { Name = "ZenithTouch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 38 - slot * 76), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = C_HEAD, BackgroundTransparency = 0.15, Text = text, Font = FONT_B, TextSize = 13, TextColor3 = WHITE, AutoButtonColor = false, ZIndex = 30 }, ui.Gui)
	New("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	local stroke = New("UIStroke", { Thickness = 2 }, b)
	AddPainter(stroke, function() stroke.Color = Accent() end)
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then st.held = true end
	end)
	b.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then st.held = false end
	end)
	st.btn = b
	return st
end
function ui.DropTouch(st) if st and st.btn then st.btn:Destroy() end end
-- Left Ctrl on keyboard, or the DOWN button on a phone
function ui.Opt(name) local g = ui.GuiMod; return g == nil or g.Values[name] ~= false end
function ui.Lower(m) return (ui.Opt("Ctrl To Lower") and Down(Enum.KeyCode.LeftControl)) or (m._tDn ~= nil and m._tDn.held) end

local function Module(def)
	def.Enabled, def.Values, def._conns = false, {}, {}
	def.BindMode = "Toggle"
	for _, s in ipairs(def.Settings or {}) do
		if s.Type == "Mode" then
			local o = type(s.Options) == "function" and s.Options() or s.Options
			def.Values[s.Name] = s.Default or o[1]
		else
			def.Values[s.Name] = s.Default
		end
	end
	table.insert(Modules, def)
	table.insert(ByCat[def.Category], def)
	return def
end
local function Hook(m, sig, fn) table.insert(m._conns, sig:Connect(fn)) end

ui.Settle = { Fly = true, Jetpack = true, HappyModFlight = true, Speed = true, Spider = true, Swim = true }
local function SetEnabled(m, state, silent)
	if m.Action or m.Passive or m.Enabled == state then return end
	m.Enabled = state
	if state then
		if m.OnEnable then Safe(m.OnEnable, m) end
	else
		for _, c in ipairs(m._conns) do c:Disconnect() end
		table.clear(m._conns)
		if m.OnDisable then Safe(m.OnDisable, m) end
		if ui.Settle[m.Name] then
			local r = Root()
			if r then
				local v = r.AssemblyLinearVelocity
				r.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 20), 0)
			end
		end
	end
	if ui.OnToggle then ui.OnToggle(m, silent) end
end
local function ToggleModule(m)
	if m.Action then Safe(m.Action, m) elseif not m.Passive then SetEnabled(m, not m.Enabled) end
end

local function PlayerNames()
	local t = {}
	for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then table.insert(t, p.Name) end end
	if #t == 0 then t[1] = "<none>" end
	return t
end
local function Target(m)
	local p = Players:FindFirstChild(m.Values.Target or "")
	if p and p ~= LP then return p end
	for _, o in ipairs(Players:GetPlayers()) do if o ~= LP then return o end end
end

local function Slider(name, min, max, step, default, desc) return { Name = name, Type = "Slider", Min = min, Max = max, Step = step, Default = default, Desc = desc } end
local function Toggle(name, default, desc) return { Name = name, Type = "Toggle", Default = default, Desc = desc } end
function ui.Key(name, default, desc) return { Name = name, Type = "Key", Default = default, Desc = desc } end
function ui.Header(name) return { Name = name, Type = "Header" } end
local function Mode(name, options, default, desc, suffix) return { Name = name, Type = "Mode", Options = options, Default = default, Desc = desc, Suffix = suffix } end
local function ColorSet(name, default, desc) return { Name = name, Type = "Color", Default = default, Desc = desc } end
local function Button(name, desc, fn) return { Name = name, Type = "Button", Desc = desc, Fn = fn } end
local ColorModes = { "Accent", "Team", "Rainbow", "White", "Red" }

local D_COLOR = "Color used: your accent color, the player's team color, rainbow, white or red."
local D_TEAM = "Ignores players who are on your own team."
local D_DIST = "Players farther away than this (in studs) are ignored."
local D_TARGET = "Which player to use. Left-click for the next player, right-click for the previous one."

----------------------------------------------------------------------
-- CUSTOM MODULES: your own modules, written in the executor's Modules page. The API reads like
-- Rayfield's. Each one is a file in Zenith/Modules and is loaded every time Zenith starts.
----------------------------------------------------------------------
ui.CM = { files = {} } -- files[fileName] = { defs = {...} }
do
local CM = ui.CM
CM.Dir = ui.Dir .. "/Modules"

local function key(s) return (tostring(s):lower():gsub("[%s_%-]", "")) end
CM.Key = key

local function report(name, what, err)
	warn("[Zenith] custom module '" .. name .. "' " .. what .. ": " .. tostring(err))
	if ui.Notify and ui.Gui then pcall(ui.Notify, name .. " " .. what .. " error (see Output): " .. tostring(err), false) end
end
-- user code runs on its own thread so it can wait, and an error never takes Zenith down
local function run(name, what, fn, ...)
	if type(fn) ~= "function" then return end
	task.spawn(function(...)
		local ok, err = pcall(fn, ...)
		if not ok then report(name, what, err) end
	end, ...)
end

-- turns what a script declared into a real Zenith module
local function build(b, fileName)
	local def = { Name = b.Name, Category = b.Category, Desc = b.Desc, Settings = b.settings, Custom = true, File = fileName }
	def.OnChanged = function(d, name)
		local cb = b.callbacks[name]
		if cb then run(d.Name, "setting", cb, d.Values[name]) end
	end
	if b.Type == "Action" then
		def.Action = function(d) run(d.Name, "action", b.Callback) end
	else
		def.OnEnable = function(d)
			for _, k in ipairs(b.keybinds) do
				Hook(d, game:GetService("UserInputService").InputBegan, function(input, gp)
					if not gp and input.KeyCode.Name == d.Values[k.name] then run(d.Name, "keybind", k.fn) end
				end)
			end
			if type(b.OnRender) == "function" then
				d.OnRender = function(_, dt)
					local ok, err = pcall(b.OnRender, dt)
					if not ok then d.OnRender = nil; report(d.Name, "OnRender", err) end
				end
			end
			if type(b.OnTick) == "function" then
				d.OnTick = function(_, dt)
					local ok, err = pcall(b.OnTick, dt)
					if not ok then d.OnTick = nil; report(d.Name, "OnTick", err) end
				end
			end
			run(d.Name, "OnEnable", b.OnEnable)
		end
		def.OnDisable = function(d)
			for _, inst in ipairs(b.owned) do pcall(function() inst:Destroy() end) end
			table.clear(b.owned)
			run(d.Name, "OnDisable", b.OnDisable)
		end
	end
	return def
end

-- the object a script gets back from Zenith:CreateModule
local function newModule(opts)
	assert(type(opts) == "table", "CreateModule needs a table, like { Name = \"My Module\" }")
	local name = tostring(opts.Name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	assert(key(name) ~= "", "give the module a Name")
	local category = tostring(opts.Category or "Custom"):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, 16)
	if category == "" then category = "Custom" end
	assert(key(category) ~= "settings" and key(category) ~= "hub", "that category name is taken")
	local kind = tostring(opts.Type or "Toggle")
	assert(kind == "Toggle" or kind == "Hold" or kind == "Action", "Type must be \"Toggle\", \"Hold\" or \"Action\"")
	local bind = opts.Keybind
	if type(bind) == "string" and bind ~= "" then
		local ok, k = pcall(function() return Enum.KeyCode[bind] end)
		assert(ok, "unknown Keybind: " .. bind)
		bind = k
	elseif bind == "" then bind = nil end

	local b = {
		Name = name, Category = category, Desc = tostring(opts.Description or "A custom module."), Type = kind, Bind = bind,
		OnEnable = opts.OnEnable, OnDisable = opts.OnDisable, OnTick = opts.OnTick, OnRender = opts.OnRender, Callback = opts.Callback,
		settings = {}, callbacks = {}, keybinds = {}, owned = {},
	}
	local function add(s, cb)
		assert(type(s.Name) == "string" and s.Name ~= "", "every control needs a Name")
		for _, o in ipairs(b.settings) do assert(o.Name ~= s.Name, "two controls are named " .. s.Name) end
		b.settings[#b.settings + 1] = s
		if cb then b.callbacks[s.Name] = cb end
	end
	local function opt(o) assert(type(o) == "table", "controls take a table, like { Name = \"Speed\" }") return o end
	function b:CreateSlider(o)
		opt(o)
		local r = o.Range or { 0, 100 }
		add(Slider(o.Name, r[1], r[2], o.Increment or 1, o.CurrentValue or r[1], o.Description), o.Callback)
		return self
	end
	function b:CreateToggle(o)
		opt(o); add(Toggle(o.Name, o.CurrentValue == true, o.Description), o.Callback) return self
	end
	function b:CreateDropdown(o)
		opt(o)
		assert(o.Options, o.Name .. ": a dropdown needs Options")
		local first = o.CurrentOption
		add(Mode(o.Name, o.Options, first, o.Description), o.Callback)
		return self
	end
	function b:CreateColorPicker(o)
		opt(o); add(ColorSet(o.Name, o.Color or Color3.new(1, 1, 1), o.Description), o.Callback) return self
	end
	function b:CreateInput(o)
		opt(o)
		add({ Name = o.Name, Type = "Text", Default = o.CurrentValue or "", Placeholder = o.PlaceholderText, Desc = o.Description }, o.Callback)
		return self
	end
	function b:CreateKeybind(o)
		opt(o)
		add(ui.Key(o.Name, o.CurrentKeybind or "E", o.Description))
		if o.Callback then b.keybinds[#b.keybinds + 1] = { name = o.Name, fn = o.Callback } end
		return self
	end
	function b:CreateButton(o)
		opt(o)
		add(Button(o.Name, o.Description, function() run(name, "button", o.Callback) end))
		return self
	end
	function b:CreateSection(text) b.settings[#b.settings + 1] = ui.Header(tostring(text)) return self end

	-- live state
	function b:Get(n)
		if self.def then return self.def.Values[n] end
		for _, s in ipairs(b.settings) do if s.Name == n then return s.Default end end
	end
	function b:Set(n, v)
		local d = self.def
		if not d then return end
		d.Values[n] = v
		d:OnChanged(n)
		Safe(Repaint, d)
	end
	function b:IsEnabled() return self.def ~= nil and self.def.Enabled end
	function b:Enable() if self.def then SetEnabled(self.def, true) end end
	function b:Disable() if self.def then SetEnabled(self.def, false) end end
	-- connections are dropped and added instances destroyed when the module turns off
	function b:Connect(signal, fn)
		assert(self.def, "call Connect from inside OnEnable")
		Hook(self.def, signal, fn)
	end
	function b:Add(inst) b.owned[#b.owned + 1] = inst return inst end
	return b
end

-- the Zenith global every custom module sees
local function api(pending)
	local Z = {}
	Z.Players, Z.LocalPlayer = Players, LP
	Z.RunService, Z.UserInputService = game:GetService("RunService"), game:GetService("UserInputService")
	Z.TweenService, Z.Workspace = game:GetService("TweenService"), workspace
	function Z:CreateModule(o) local b = newModule(o) pending[#pending + 1] = b return b end
	function Z:GetCharacter() return LP.Character end
	function Z:GetRoot() return Root() end
	function Z:GetHumanoid() return Hum() end
	function Z:GetCamera() return workspace.CurrentCamera end
	function Z:Notify(text, good) if ui.Notify then ui.Notify(tostring(text), good ~= false) end end
	function Z:IsKeyDown(k) return Z.UserInputService:IsKeyDown(type(k) == "string" and Enum.KeyCode[k] or k) and not Typing() end
	function Z:FindPlayers(q) return ui.FindPlayers and ui.FindPlayers(q) or {} end
	function Z:SetModule(n, on) local m = ui.FindModule and ui.FindModule(n) if m then SetEnabled(m, on) end return m ~= nil end
	return Z
end

-- compiles and runs one script, without touching anything yet. returns the declared modules
function CM.Compile(src, label)
	if type(loadstring) ~= "function" then return nil, "this executor has no loadstring" end
	-- on the same line as the first line of the script, so error line numbers stay right
	local fn, err = loadstring("local Zenith = ...; " .. src, "=" .. label)
	if not fn then return nil, tostring(err) end
	local pending = {}
	local co = coroutine.create(fn)
	local ok, e = coroutine.resume(co, api(pending))
	if not ok then return nil, tostring(e) end
	if coroutine.status(co) ~= "dead" then return nil, "the top of the script can't wait; put waiting code inside OnEnable" end
	if #pending == 0 then return nil, "the script never called Zenith:CreateModule" end
	return pending
end

-- names must not clash with anything already there (except what this same file had before)
function CM.Check(pending, fileName)
	local seen = {}
	for _, b in ipairs(pending) do
		local k = key(b.Name)
		if seen[k] then return "two modules are named " .. b.Name end
		seen[k] = true
		for _, m in ipairs(Modules) do
			if key(m.Name) == k and m.File ~= fileName then return "there is already a module named " .. m.Name end
		end
	end
end

function CM.Register(pending, fileName)
	local defs = {}
	for _, b in ipairs(pending) do
		if not ByCat[b.Category] then
			-- reuse an existing category whatever the capitals
			for _, c in ipairs(Categories) do if key(c) == key(b.Category) then b.Category = c end end
		end
		if not ByCat[b.Category] then
			Categories[#Categories + 1] = b.Category
			CatDesc[b.Category] = "Your own modules."
			ByCat[b.Category] = {}
		end
		local def = build(b, fileName)
		Module(def)
		if b.Type == "Hold" then def.BindMode = "Hold" end
		def.Bind = b.Bind
		b.def = def
		defs[#defs + 1] = def
	end
	CM.files[fileName] = { defs = defs }
	return defs
end

function CM.List()
	local out = {}
	if type(listfiles) ~= "function" then return out end
	pcall(function()
		for _, f in ipairs(listfiles(CM.Dir)) do
			local nm = tostring(f):match("([^/\\]+)%.lua$")
			if nm then out[#out + 1] = nm end
		end
	end)
	table.sort(out, function(a, b) return a:lower() < b:lower() end)
	return out
end
function CM.Path(fileName) return CM.Dir .. "/" .. fileName .. ".lua" end

-- at startup, before the saved config is applied, so settings and on/off states come back
function CM.LoadAll()
	if not ui.CanFS then return end
	for _, nm in ipairs(CM.List()) do
		local ok, src = pcall(readfile, CM.Path(nm))
		if ok and type(src) == "string" then
			local pending, err = CM.Compile(src, nm)
			if pending then err = CM.Check(pending, nm) end
			if pending and not err then
				local good, e = pcall(CM.Register, pending, nm)
				if not good then report(nm, "load", e) end
			else
				report(nm, "load", err)
			end
		end
	end
end
end

----------------------------------------------------------------------
-- MOVEMENT
----------------------------------------------------------------------
Module{ Name = "Speed", Category = "Movement", Desc = "Run faster than normal. Pick WalkSpeed for the simplest option, or CFrame / Velocity to push your character along manually.",
	Settings = {
		Mode("Mode", { "WalkSpeed", "CFrame", "Velocity" }, "WalkSpeed", "How speed is applied. WalkSpeed edits your walk speed; CFrame and Velocity move you manually, which works in games that keep resetting WalkSpeed.", true),
		Slider("Speed", 16, 250, 1, 40, "Target speed in studs per second. Roblox's default is 16."),
	},
	OnEnable = function(m) local h = Hum(); m._orig = h and h.WalkSpeed or 16 end,
	OnDisable = function(m)
		local h = Hum()
		if h then
			h.WalkSpeed = ui.Def.WalkSpeed or m._orig or 16
			-- CFrame/Velocity mode drives the character by hand, which can leave the humanoid's own
			-- locomotion state out of sync with where it thinks it is; nudge it so movement doesn't
			-- need a full character reset to start responding again
			if m._manual then pcall(function() h:ChangeState(Enum.HumanoidStateType.GettingUp) end) end
		end
		m._manual = nil
	end,
	OnTick = function(m, dt)
		local h, r = Hum(), Root(); if not h or not r then return end
		local mode, sp = m.Values.Mode, m.Values.Speed
		if mode == "WalkSpeed" then
			if m._manual then m._manual = nil end
			h.WalkSpeed = sp; return
		end
		-- let our own code drive 100% of the movement here - if WalkSpeed stayed nonzero, the humanoid's
		-- own locomotion would ALSO be trying to move the root part at the same time, and the two fighting
		-- over the root part's position every frame is what was desyncing movement until a character reset
		m._manual = true
		h.WalkSpeed = 0
		local md = h.MoveDirection
		if md.Magnitude > 0 then
			if mode == "CFrame" then
				r.CFrame = r.CFrame + md * sp * dt
			else
				local v = r.AssemblyLinearVelocity
				r.AssemblyLinearVelocity = Vector3.new(md.X * sp, v.Y, md.Z * sp)
			end
		end
	end }

do
local function FlyClear(m)
	for _, k in ipairs({ "_lv", "_ao", "_att" }) do
		if m[k] then m[k]:Destroy(); m[k] = nil end
	end
end
local function FlyBuild(m, r)
	FlyClear(m)
	m._yaw = m._yaw or 0
	m._att = New("Attachment", { Name = "ZenithFly" }, r)
	m._lv = New("LinearVelocity", { Attachment0 = m._att, RelativeTo = Enum.ActuatorRelativeTo.World, VelocityConstraintMode = Enum.VelocityConstraintMode.Vector, MaxForce = math.huge, VectorVelocity = Vector3.zero }, r)
	m._ao = New("AlignOrientation", { Attachment0 = m._att, Mode = Enum.OrientationAlignmentMode.OneAttachment, RigidityEnabled = false, MaxTorque = math.huge, Responsiveness = 25, CFrame = CFrame.fromOrientation(0, m._yaw, 0) }, r)
end

Module{ Name = "Fly", Category = "Movement", Desc = "Fly around with WASD, Space to go up and Shift or Ctrl to go down. On mobile use the stick and the UP and DOWN buttons.",
	Settings = {
		Mode("Mode", { "Velocity", "CFrame" }, "Velocity", "Velocity flies with physics and feels smoother. CFrame moves you directly.", true),
		Slider("Speed", 5, 400, 1, 70, "Horizontal flight speed."),
		Slider("Vertical", 5, 250, 1, 55, "Up and down speed."),
		Slider("Smoothing", 1, 30, 1, 10, "How quickly you speed up and slow down. Higher is snappier."),
		Toggle("Face Camera", true, "Turns your character to face where the camera looks."),
		Toggle("Pitch", true, "Also tilts your character up and down with the camera, so looking down points you down."),
	},
	OnEnable = function(m)
		local r, h = Root(), Hum()
		if r then
			local l = r.CFrame.LookVector
			m._yaw = math.atan2(-l.X, -l.Z)
			m._vel = r.AssemblyLinearVelocity
			FlyBuild(m, r)
		end
		if h then h.PlatformStand = true end
		if UIS.TouchEnabled then m._tUp, m._tDn = ui.TouchBtn("UP", 1), ui.TouchBtn("DOWN", 0) end
	end,
	OnDisable = function(m)
		ui.DropTouch(m._tUp); ui.DropTouch(m._tDn); m._tUp, m._tDn = nil, nil
		FlyClear(m)
		local h, r = Hum(), Root()
		if h then h.PlatformStand = false end
		if r then
			r.AssemblyLinearVelocity = Vector3.zero; r.AssemblyAngularVelocity = Vector3.zero
			r.CFrame = CFrame.new(r.Position) * CFrame.fromOrientation(0, m._yaw or 0, 0)
		end
		m._rot, m._aimY = nil, nil
	end,
	OnTick = function(m, dt)
		local h, r = Hum(), Root(); if not h or not r then return end
		h.PlatformStand = true
		if not m._lv or m._lv.Parent ~= r then
			m._vel = Vector3.zero
			FlyBuild(m, r)
		end
		local V = m.Values
		local cf, dir, vert = Camera.CFrame, Vector3.zero, 0
		if Down(Enum.KeyCode.W) then dir += cf.LookVector end
		if Down(Enum.KeyCode.S) then dir -= cf.LookVector end
		if Down(Enum.KeyCode.D) then dir += cf.RightVector end
		if Down(Enum.KeyCode.A) then dir -= cf.RightVector end
		if Down(Enum.KeyCode.Space) then vert += 1 end
		if (ui.Opt("Shift To Descend") and Down(Enum.KeyCode.LeftShift)) or (ui.Opt("Ctrl To Lower") and Down(Enum.KeyCode.LeftControl)) then vert -= 1 end
		local mv = ui.MoveVec()
		dir += cf.RightVector * mv.X + cf.LookVector * mv.Y
		if m._tUp and m._tUp.held then vert += 1 end
		if m._tDn and m._tDn.held then vert -= 1 end

		-- ease toward the wanted velocity instead of snapping to it
		local target = (dir.Magnitude > 0 and dir.Unit * V.Speed or Vector3.zero) + Vector3.new(0, vert * V.Vertical, 0)
		m._vel = m._vel:Lerp(target, 1 - math.exp(-V.Smoothing * dt))

		-- keep upright, face the camera (or the way you move)
		local flat = V["Face Camera"] and Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z) or Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude > 0.05 then m._yaw = math.atan2(-flat.X, -flat.Z) end
		local aim = V["Face Camera"] and cf.LookVector or dir
		if aim.Magnitude > 0.05 then m._aimY = aim.Unit.Y end
		local goal = CFrame.fromOrientation(V.Pitch and math.asin(math.clamp(m._aimY or 0, -0.97, 0.97)) or 0, m._yaw, 0)
		m._rot = m._rot and m._rot:Lerp(goal, 1 - math.exp(-14 * dt)) or goal
		local rot = m._rot

		if V.Mode == "CFrame" then
			m._ao.Enabled = false
			m._lv.VectorVelocity = Vector3.zero
			r.AssemblyAngularVelocity = Vector3.zero
			r.CFrame = CFrame.new(r.Position + m._vel * dt) * rot
		else
			m._ao.Enabled = true
			m._ao.CFrame = rot
			m._lv.VectorVelocity = m._vel
		end
	end }
end

local CAS = game:GetService("ContextActionService")
do
local function VFlyClear(m)
	for _, k in ipairs({ "_lv", "_ao", "_att" }) do
		if m[k] then m[k]:Destroy(); m[k] = nil end
	end
	m._root, m._seat = nil, nil
	CAS:UnbindAction("ZenithVFlySink")
end
local function VFlyBuild(m, root, seat)
	VFlyClear(m)
	m._root, m._seat = root, seat
	-- steer by the seat's orientation, whatever way the vehicle's main part happens to face
	m._rel = root.CFrame.Rotation:Inverse() * seat.CFrame.Rotation
	local l = seat.CFrame.LookVector
	m._yaw = math.atan2(-l.X, -l.Z)
	m._vel = root.AssemblyLinearVelocity
	m._att = New("Attachment", { Name = "ZenithVFly" }, root)
	m._lv = New("LinearVelocity", { Attachment0 = m._att, RelativeTo = Enum.ActuatorRelativeTo.World, VelocityConstraintMode = Enum.VelocityConstraintMode.Vector, MaxForce = math.huge, VectorVelocity = Vector3.zero }, root)
	m._ao = New("AlignOrientation", { Attachment0 = m._att, Mode = Enum.OrientationAlignmentMode.OneAttachment, RigidityEnabled = false, MaxTorque = math.huge, Responsiveness = 20, CFrame = CFrame.fromOrientation(0, m._yaw, 0) * m._rel:Inverse() }, root)
	-- Space is our "up" key here, so stop it from also making you jump out of the seat
	CAS:BindActionAtPriority("ZenithVFlySink", function() return Enum.ContextActionResult.Sink end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Space)
end

Module{ Name = "VehicleFly", Category = "Movement", Desc = "Fly the seat or vehicle you are sitting in with WASD, Space to go up and Shift or Ctrl to go down. On mobile use the stick and the UP and DOWN buttons.",
	Settings = {
		Slider("Speed", 5, 500, 1, 90, "Horizontal flight speed."),
		Slider("Vertical", 5, 300, 1, 60, "Up and down speed."),
		Slider("Smoothing", 1, 30, 1, 8, "How quickly you speed up and slow down. Higher is snappier."),
		Toggle("Face Camera", true, "Turns the vehicle to face where the camera looks."),
	},
	OnEnable = function(m)
		local h = Hum()
		if not (h and h.SeatPart) then ui.Notify("Sit in a seat or vehicle to use VehicleFly", false) end
		if UIS.TouchEnabled then m._tUp, m._tDn = ui.TouchBtn("UP", 1), ui.TouchBtn("DOWN", 0) end
	end,
	OnDisable = function(m)
		ui.DropTouch(m._tUp); ui.DropTouch(m._tDn); m._tUp, m._tDn = nil, nil
		local root = m._root
		VFlyClear(m)
		if root then root.AssemblyLinearVelocity = Vector3.zero; root.AssemblyAngularVelocity = Vector3.zero end
	end,
	OnTick = function(m, dt)
		local h = Hum(); if not h then return end
		local seat = h.SeatPart
		local root = seat and seat.AssemblyRootPart
		if not root or root.Anchored then
			if m._root then VFlyClear(m) end
			return
		end
		if m._root ~= root or m._seat ~= seat or not m._lv or m._lv.Parent ~= root then
			VFlyBuild(m, root, seat)
		end
		local V = m.Values
		local cf, dir, vert = Camera.CFrame, Vector3.zero, 0
		if Down(Enum.KeyCode.W) then dir += cf.LookVector end
		if Down(Enum.KeyCode.S) then dir -= cf.LookVector end
		if Down(Enum.KeyCode.D) then dir += cf.RightVector end
		if Down(Enum.KeyCode.A) then dir -= cf.RightVector end
		if Down(Enum.KeyCode.Space) then vert += 1 end
		if (ui.Opt("Shift To Descend") and Down(Enum.KeyCode.LeftShift)) or (ui.Opt("Ctrl To Lower") and Down(Enum.KeyCode.LeftControl)) then vert -= 1 end
		local mv = ui.MoveVec()
		dir += cf.RightVector * mv.X + cf.LookVector * mv.Y
		if m._tUp and m._tUp.held then vert += 1 end
		if m._tDn and m._tDn.held then vert -= 1 end

		local target = (dir.Magnitude > 0 and dir.Unit * V.Speed or Vector3.zero) + Vector3.new(0, vert * V.Vertical, 0)
		m._vel = m._vel:Lerp(target, 1 - math.exp(-V.Smoothing * dt))

		local flat = V["Face Camera"] and Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z) or Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude > 0.05 then m._yaw = math.atan2(-flat.X, -flat.Z) end
		m._ao.CFrame = CFrame.fromOrientation(0, m._yaw, 0) * m._rel:Inverse()
		m._lv.VectorVelocity = m._vel
	end }
end

-- Vehicle Modifier: change how whatever you're sitting in drives. A vehicle is every physics part
-- joined to your seat; several methods are offered because games build vehicles differently.
do
local function parts(root)
	local seen, queue, roots, got = { [root] = true }, { root }, { root }, { [root] = true }
	local i = 1
	while queue[i] and i <= 600 do
		local ok, joints = pcall(function() return queue[i]:GetJoints() end)
		for _, j in ipairs(ok and joints or {}) do
			local a, b
			if j:IsA("Constraint") then
				a, b = j.Attachment0 and j.Attachment0.Parent, j.Attachment1 and j.Attachment1.Parent
			else
				pcall(function() a, b = j.Part0, j.Part1 end)
			end
			for _, p in pairs({ a, b }) do
				if not seen[p] and p:IsA("BasePart") and not p.Anchored then
					local model = p:FindFirstAncestorOfClass("Model")
					if not (model and model:FindFirstChildOfClass("Humanoid")) then
						seen[p] = true
						queue[#queue + 1] = p
						local ar = p.AssemblyRootPart
						if ar and not got[ar] and not ar.Anchored then got[ar] = true; roots[#roots + 1] = ar end
					end
				end
			end
		end
		i += 1
	end
	return roots
end
-- VehicleSeat numbers are changed for the Seat method and always put back
local function restoreSeat(m)
	local s = m._seatWas
	if s and s.seat.Parent then
		pcall(function() s.seat.MaxSpeed, s.seat.Torque, s.seat.TurnSpeed = s.speed, s.torque, s.turn end)
	end
	m._seatWas = nil
end

Module{ Name = "Vehicle Modifier", Category = "Movement", Desc = "Changes how any vehicle you sit in drives: top speed, acceleration, steering, no falling, staying upright, brake, boost and jump. If one method does nothing in a game, try another.",
	Settings = {
		Mode("Method", { "Auto", "Velocity", "CFrame", "Seat Stats" }, "Auto", "Auto uses Velocity and also raises the seat's own numbers. Velocity pushes the vehicle with physics. CFrame moves it directly, for vehicles that ignore physics. Seat Stats only edits a VehicleSeat.", true),
		Slider("Top Speed", 10, 600, 5, 120, "How fast it goes holding W."),
		Slider("Acceleration", 1, 30, 1, 6, "How quickly it reaches that speed."),
		Slider("Turn Speed", 1, 10, 0.5, 2.5, "How fast it steers with A and D."),
		Slider("Torque", 1, 100, 1, 10, "Seat Stats and Auto only: multiplies the seat's torque."),
		Toggle("No Fall", false, "Holds the vehicle up so it can drive off ledges and across gaps. Q lowers it, E raises it."),
		Toggle("Stay Upright", true, "Stops the vehicle from rolling over."),
		Toggle("Grip", true, "Cuts sideways sliding."),
		Slider("Boost", 1, 5, 0.25, 2, "Speed multiplier while the boost key is held."),
		Slider("Jump Power", 20, 300, 5, 80, "Upward push from the jump key."),
		ui.Key("Boost Key", "LeftShift", "Hold for more speed."),
		ui.Key("Brake Key", "X", "Hold to stop dead."),
		ui.Key("Jump Key", "V", "Hops the vehicle."),
	},
	OnEnable = function(m)
		local h = Hum()
		if not (h and h.SeatPart) then ui.Notify("Vehicle Modifier starts working when you sit in something", true) end
		Hook(m, UIS.InputBegan, function(i, gp)
			if gp or Typing() or i.KeyCode.Name ~= m.Values["Jump Key"] then return end
			local s = Hum() and Hum().SeatPart
			local root = s and s.AssemblyRootPart
			if not root or root.Anchored then return end
			for _, p in ipairs(parts(root)) do
				p.AssemblyLinearVelocity += Vector3.new(0, m.Values["Jump Power"], 0)
			end
			m._air = os.clock() + 1.2
		end)
	end,
	OnDisable = function(m)
		restoreSeat(m)
		m._seat, m._parts, m._y = nil, nil, nil
	end,
	OnTick = function(m, dt)
		local h = Hum(); if not h then return end
		local seat = h.SeatPart
		local root = seat and seat.AssemblyRootPart
		if not root or root.Anchored then
			if m._seat then restoreSeat(m); m._seat, m._parts, m._y = nil, nil, nil end
			return
		end
		if m._seat ~= seat then
			restoreSeat(m)
			m._seat, m._parts, m._y = seat, parts(root), nil
		end
		local V, method = m.Values, m.Values.Method
		local function held(name)
			local ok, k = pcall(function() return Enum.KeyCode[V[name]] end)
			return ok and Down(k)
		end
		local boost = held("Boost Key") and V.Boost or 1
		local top = V["Top Speed"] * boost

		if (method == "Auto" or method == "Seat Stats") and seat:IsA("VehicleSeat") then
			if not m._seatWas then m._seatWas = { seat = seat, speed = seat.MaxSpeed, torque = seat.Torque, turn = seat.TurnSpeed } end
			pcall(function()
				seat.MaxSpeed = top
				seat.Torque = m._seatWas.torque * V.Torque
				seat.TurnSpeed = m._seatWas.turn * math.max(1, V["Turn Speed"] / 2.5)
			end)
		elseif m._seatWas then
			restoreSeat(m)
		end
		if method == "Seat Stats" then
			if not seat:IsA("VehicleSeat") and not m._warned then m._warned = true; ui.Notify("That seat has no stats to edit; try Velocity or CFrame", false) end
		end

		local drive, steer = 0, 0
		if not Typing() then
			if Down(Enum.KeyCode.W) then drive += 1 end
			if Down(Enum.KeyCode.S) then drive -= 1 end
			if Down(Enum.KeyCode.D) then steer -= 1 end
			if Down(Enum.KeyCode.A) then steer += 1 end
		end
		local mv = ui.MoveVec()
		if drive == 0 and math.abs(mv.Y) > 0.2 then drive = math.sign(mv.Y) end
		if steer == 0 and math.abs(mv.X) > 0.2 then steer = -math.sign(mv.X) end

		local flat = Vector3.new(seat.CFrame.LookVector.X, 0, seat.CFrame.LookVector.Z)
		if flat.Magnitude < 0.05 then return end
		local fwd = flat.Unit
		local right = fwd:Cross(Vector3.yAxis)
		local vel = root.AssemblyLinearVelocity
		local forward, side = vel:Dot(fwd), vel:Dot(right)
		if held("Brake Key") then
			forward, side, drive = 0, 0, 0
		elseif drive ~= 0 then
			forward += (drive * top - forward) * (1 - math.exp(-V.Acceleration / 4 * dt))
		end
		if V.Grip then side *= math.exp(-8 * dt) end

		-- height: No Fall keeps a level that Q and E move
		local rise = vel.Y
		if V["No Fall"] and os.clock() > (m._air or 0) then
			m._y = m._y or root.Position.Y
			if Down(Enum.KeyCode.E) and not Typing() then m._y += 30 * dt end
			if Down(Enum.KeyCode.Q) and not Typing() then m._y -= 30 * dt end
			rise = math.clamp((m._y - root.Position.Y) * 6, -40, 40)
		else
			m._y = nil
		end

		local turn = steer * V["Turn Speed"]
		-- reversing steers the other way, like a car
		if forward < -1 then turn = -turn end

		if method == "CFrame" then
			if drive == 0 and steer == 0 and not held("Brake Key") and not V["No Fall"] then return end
			local pivot = root.Position
			local yaw = (math.abs(forward) > 1 or steer ~= 0) and turn * dt or 0
			local shift = fwd * forward * dt + Vector3.new(0, V["No Fall"] and rise * dt or 0, 0)
			local delta = CFrame.new(pivot + shift) * CFrame.Angles(0, yaw, 0) * CFrame.new(-pivot)
			for _, p in ipairs(m._parts) do
				if p.Parent then
					p.CFrame = delta * p.CFrame
					p.AssemblyLinearVelocity = fwd * forward + Vector3.new(0, V["No Fall"] and 0 or vel.Y, 0)
				end
			end
		elseif method ~= "Seat Stats" then
			-- only take over while there's something to do, so the vehicle still behaves on its own
			local act = drive ~= 0 or held("Brake Key") or V["No Fall"] or (V.Grip and math.abs(side) > 1)
			if act then
				local want = fwd * forward + right * side + Vector3.new(0, rise, 0)
				local change = want - vel
				for _, p in ipairs(m._parts) do
					if p.Parent then p.AssemblyLinearVelocity += change end
				end
			end
			if steer ~= 0 and math.abs(forward) > 1 then
				local a = root.AssemblyAngularVelocity
				root.AssemblyAngularVelocity = Vector3.new(a.X, turn, a.Z)
			end
		end
		if V["Stay Upright"] then
			local up = root.CFrame.UpVector
			local a = root.AssemblyAngularVelocity
			local fix = up:Cross(Vector3.yAxis) * 6
			-- only the roll and pitch are corrected; yaw stays yours
			if up.Y < 0.94 then root.AssemblyAngularVelocity = Vector3.new(fix.X, a.Y, fix.Z) end
		end
	end }
end

function ui.StandUp()
	local h = Hum()
	if not h then return end
	h.Sit = false
	pcall(function() h:ChangeState(Enum.HumanoidStateType.Jumping) end)
end

Module{ Name = "Sit", Category = "Player", Desc = "Sits your character down wherever you are and keeps you sitting. Turn it off (or use unsit) to stand up.",
	Settings = { Toggle("Jump To Stand", true, "Pressing jump turns Sit off and stands you up.") },
	OnEnable = function(m)
		local h = Hum()
		if h then h.Sit = true end
		Hook(m, UIS.JumpRequest, function()
			if m.Values["Jump To Stand"] then SetEnabled(m, false) end
		end)
	end,
	OnDisable = function() ui.StandUp() end,
	OnTick = function()
		local h = Hum()
		if h and not h.Sit and h.Health > 0 then h.Sit = true end
	end }

-- AirWalk and Jesus put an invisible floor under your feet (only on your client), so you stand on it
-- and the normal idle / walking animations play instead of the falling one.
ui.Plats = {}
function ui.MakePlatform(name)
	return New("Part", { Name = name, Anchored = true, CanCollide = true, CanTouch = false, Transparency = 1, Size = Vector3.new(22, 1, 22), TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, workspace)
end
function ui.DropPlatform(key)
	local p = ui.Plats[key]
	if p then p:Destroy(); ui.Plats[key] = nil end
end
-- height of the bottom of your feet
function ui.FeetY(r, h)
	local legs = h.RigType == Enum.HumanoidRigType.R6 and 2 or h.HipHeight
	return r.Position.Y - legs - r.Size.Y / 2
end

Module{ Name = "AirWalk", Category = "Movement", Desc = "Lets you walk on thin air without falling, with your normal walking animations. Jump to climb higher, hold Left Ctrl (or the LOWER button on mobile) to lower the floor.",
	Settings = {
		Toggle("Jump Raises Floor", true, "When you jump, the invisible floor lifts to where your jump ends so you climb instead of dropping back down."),
		Slider("Lower Speed", 5, 80, 1, 25, "How fast the floor drops while you hold Left Ctrl."),
	},
	OnEnable = function(m)
		local r, h = Root(), Hum()
		if r and h then
			m._level, m._char = ui.FeetY(r, h), LP.Character
			local v = r.AssemblyLinearVelocity
			r.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
		end
		if UIS.TouchEnabled then m._tDn = ui.TouchBtn("LOWER", 0) end
	end,
	OnDisable = function(m) ui.DropTouch(m._tDn); m._tDn = nil; ui.DropPlatform("Air") end,
	OnTick = function(m, dt)
		local r, h = Root(), Hum(); if not r or not h then return end
		local feet = ui.FeetY(r, h)
		if m._char ~= LP.Character or not m._level then
			m._level, m._char = feet, LP.Character
		end
		local V = m.Values
		local vel = r.AssemblyLinearVelocity
		if ui.Lower(m) then
			m._level -= V["Lower Speed"] * dt
		elseif V["Jump Raises Floor"] and feet > m._level + 0.6 and vel.Y <= 1 then
			-- you jumped and stopped rising: the floor moves up under your feet, so you land on it
			m._level = feet - 0.05
		end
		-- pushed or teleported far below the floor: start over from where you are
		if feet < m._level - 3 and not ui.Lower(m) then m._level = feet end
		local plat = ui.Plats.Air
		if not plat or not plat.Parent then plat = ui.MakePlatform("ZenithAirWalk"); ui.Plats.Air = plat end
		-- lead the platform slightly in the direction you move so fast movement never outruns it
		local lead = Vector3.new(vel.X, 0, vel.Z) * math.min(dt, 0.1) * 3
		plat.CFrame = CFrame.new(r.Position.X + lead.X, m._level - plat.Size.Y / 2, r.Position.Z + lead.Z)
	end }

Module{ Name = "Jesus", Category = "Movement", Desc = "Lets you walk on top of water. Hold Left Ctrl to sink.",
	Settings = { Slider("Swim Up Speed", 5, 60, 1, 20, "How fast you rise to the surface if you are already in the water.") },
	OnEnable = function(m) if UIS.TouchEnabled then m._tDn = ui.TouchBtn("SINK", 0) end end,
	OnDisable = function(m) ui.DropTouch(m._tDn); m._tDn = nil; ui.DropPlatform("Jesus") end,
	OnTick = function(m)
		local r, h = Root(), Hum(); if not r or not h then return end
		local sinking = ui.Lower(m)
		local plat = ui.Plats.Jesus
		local params = RayParams()
		params.IgnoreWater = false
		local skip = { LP.Character }
		if ui.Plats.Air then table.insert(skip, ui.Plats.Air) end
		if plat then table.insert(skip, plat) end
		params.FilterDescendantsInstances = skip
		local hit = workspace:Raycast(r.Position + Vector3.new(0, 4, 0), Vector3.new(0, -60, 0), params)
		if hit and hit.Material == Enum.Material.Water and not sinking then
			if not plat or not plat.Parent then plat = ui.MakePlatform("ZenithJesus"); ui.Plats.Jesus = plat end
			plat.CanCollide = true
			plat.CFrame = CFrame.new(r.Position.X, hit.Position.Y - plat.Size.Y / 2, r.Position.Z)
		elseif plat then
			plat.CanCollide = false
		end
		-- already swimming: float up until the surface floor can catch you
		if not sinking and h:GetState() == Enum.HumanoidStateType.Swimming then
			local v = r.AssemblyLinearVelocity
			r.AssemblyLinearVelocity = Vector3.new(v.X, m.Values["Swim Up Speed"], v.Z)
		end
	end }

-- air swimming: a clean 3D swim vector from your movement keys/stick and camera, plus a check for real water
function ui.SwimDir(h)
	local md = h.MoveDirection
	if md.Magnitude < 0.05 then return Vector3.zero end
	local cf = Camera.CFrame
	local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	local f = flat.Magnitude > 0 and md:Dot(flat.Unit) or 0
	local d = cf.LookVector * f + cf.RightVector * md:Dot(cf.RightVector)
	return d.Magnitude > 0.01 and d.Unit or Vector3.zero
end
function ui.InWater(r)
	local now = os.clock()
	if now - (ui._wT or 0) < 0.25 then return ui._wV end
	ui._wT = now
	local ok, res = pcall(function()
		local p = r.Position
		local reg = Region3.new(p - Vector3.new(3, 3, 3), p + Vector3.new(3, 3, 3)):ExpandToGrid(4)
		for _, a in ipairs((workspace.Terrain:ReadVoxels(reg, 4))) do
			for _, b in ipairs(a) do for _, c in ipairs(b) do if c == Enum.Material.Water then return true end end end
		end
		return false
	end)
	ui._wV = ok and res or false
	return ui._wV
end
-- plays the swim (or swim idle) animation that matches what you are doing and turns you to face where you swim
function ui.SwimPose(m, h, r, tgt)
	local st = m._sw
	if not st then st = {}; m._sw = st end
	local an = h:FindFirstChildOfClass("Animator")
	local moving = tgt.Magnitude > 1
	local c = LP.Character
	if an and st.char ~= c then
		st.char = c
		local sc = c and c:FindFirstChild("Animate")
		local function load(folder, fallback)
			local f = sc and sc:FindFirstChild(folder)
			local a = f and f:FindFirstChildWhichIsA("Animation")
			local anim = Instance.new("Animation")
			anim.AnimationId = a and a.AnimationId or fallback
			local ok, t = pcall(function() return an:LoadAnimation(anim) end)
			if ok and t then t.Priority = Enum.AnimationPriority.Action; t.Looped = true; return t end
		end
		st.move, st.idle = load("swim", "rbxassetid://913384386"), load("swimidle", "rbxassetid://913389285")
	end
	local want, other = st.idle, st.move
	if moving then want, other = st.move, st.idle end
	if other and other.IsPlaying then other:Stop(0.2) end
	if want and not want.IsPlaying then want:Play(0.2) end
	h.AutoRotate = false
	local now = os.clock()
	local dt = math.min(now - (st.t or now), 0.1)
	st.t = now
	local dirv = (m._v and m._v.Magnitude > 2) and m._v or tgt
	local flat = Vector3.new(dirv.X, 0, dirv.Z)
	if flat.Magnitude > 0.5 then st.head = flat.Unit
	elseif not st.head then local lv = r.CFrame.LookVector; st.head = Vector3.new(lv.X, 0, lv.Z).Unit end
	local goal
	if moving and dirv.Magnitude > 0.5 then
		-- lie flat in the direction of travel: head leads, chest faces down
		local d = dirv.Unit
		local look
		if math.abs(d.Y) > 0.995 then look = st.head * (d.Y > 0 and 1 or -1)
		else look = (Vector3.new(0, -1, 0) - d * (-d.Y)).Unit end
		local back = -look
		goal = CFrame.fromMatrix(Vector3.zero, d:Cross(back), d, back)
	else
		goal = CFrame.Angles(0, math.atan2(-st.head.X, -st.head.Z), 0)
	end
	st.cf = st.cf and st.cf:Lerp(goal, 1 - math.exp(-dt * 9)) or r.CFrame.Rotation
	r.CFrame = CFrame.new(r.Position) * st.cf
	r.AssemblyAngularVelocity = Vector3.zero
end
function ui.SwimPoseOff(m)
	local st = m._sw
	if not st then return end
	m._sw = nil
	if st.move then pcall(function() st.move:Stop(0.1) end) end
	if st.idle then pcall(function() st.idle:Stop(0.1) end) end
	local h = Hum()
	if h then h.AutoRotate = ui.Def.AutoRotate ~= false end
end
Module{ Name = "Swim", Category = "Movement", Desc = "Lets you swim through the air as if it were water. Space swims up, Left Ctrl swims down. With Assist Only it just fixes swimming in the air when a game or another script already has you in the swim state.",
	Settings = {
		Slider("Speed", 8, 100, 1, 28, "How fast you swim in any direction."),
		Toggle("Assist Only", false, "Does not force swimming or remove gravity. It only takes over, and swims you properly, while you are already swimming in the air."),
	},
	OnEnable = function(m)
		m._t, m._v = nil, nil
		if not m.Values["Assist Only"] then workspace.Gravity = 0 end
		if UIS.TouchEnabled then m._tUp, m._tDn = ui.TouchBtn("UP", 1), ui.TouchBtn("DOWN", 0) end
	end,
	OnDisable = function(m)
		ui.SwimPoseOff(m)
		ui.DropTouch(m._tUp); ui.DropTouch(m._tDn); m._tUp, m._tDn = nil, nil
		workspace.Gravity = ui.Def.Gravity or 196.2
		local r, h = Root(), Hum()
		if r then r.AssemblyLinearVelocity = Vector3.zero; r.AssemblyAngularVelocity = Vector3.zero end
		if h and not m.Values["Assist Only"] then h:ChangeState(Enum.HumanoidStateType.GettingUp) end
	end,
	OnTick = function(m)
		local r, h = Root(), Hum(); if not r or not h then return end
		local V = m.Values
		local now = os.clock()
		local dt = math.min(now - (m._t or now), 0.1)
		m._t = now
		if V["Assist Only"] then
			workspace.Gravity = ui.Def.Gravity or 196.2
			if h:GetState() ~= Enum.HumanoidStateType.Swimming or ui.InWater(r) then
				if m._sw then ui.SwimPoseOff(m) end
				m._v = nil
				return
			end
		else
			workspace.Gravity = 0
			h:SetStateEnabled(Enum.HumanoidStateType.Swimming, true)
			h:ChangeState(Enum.HumanoidStateType.Swimming)
		end
		local speed = V.Speed
		local tgt = ui.SwimDir(h) * speed
		if Down(Enum.KeyCode.Space) or (m._tUp and m._tUp.held) or (V["Assist Only"] and h.Jump) then tgt += Vector3.new(0, speed, 0)
		elseif ui.Lower(m) then tgt -= Vector3.new(0, speed, 0) end
		if tgt.Magnitude > speed then tgt = tgt.Unit * speed end
		-- moved by CFrame, so nothing is left in your velocity when you stop or turn the module off
		m._v = (m._v or Vector3.zero):Lerp(tgt, 0.35)
		r.CFrame += m._v * dt
		r.AssemblyLinearVelocity = Vector3.zero
		ui.SwimPose(m, h, r, tgt)
	end }

Module{ Name = "Jetpack", Category = "Movement", Desc = "Gives you a jetpack. Lift pushes you straight up, Steer flies you wherever your camera points.",
	Settings = {
		Mode("Mode", { "Lift", "Steer" }, "Lift", "Lift pushes you straight up while it is on. Steer flies you in the direction your camera is facing."),
		Mode("Method", { "Velocity", "CFrame" }, "Velocity", "Velocity pushes you with physics. CFrame moves you directly, which some games react to less."),
		Slider("Power", 5, 150, 1, 40, "How fast the jetpack moves you in studs per second."),
	},
	OnTick = function(m, dt)
		local r = Root(); if not r then return end
		local V = m.Values
		local v = r.AssemblyLinearVelocity
		if V.Method == "CFrame" then
			local dir = V.Mode == "Lift" and Vector3.new(0, 1, 0) or Camera.CFrame.LookVector
			r.CFrame += dir * V.Power * (dt or 0.016)
			r.AssemblyLinearVelocity = Vector3.zero
		elseif V.Mode == "Lift" then
			r.AssemblyLinearVelocity = Vector3.new(v.X, V.Power, v.Z)
		else
			r.AssemblyLinearVelocity = Camera.CFrame.LookVector * V.Power
		end
	end }

Module{ Name = "Noclip", Category = "Movement", Desc = "Turns off collision on your character so you can walk through walls and objects. Floors still hold you up.",
	OnEnable = function(m)
		Hook(m, RunService.Stepped, function()
			local c = LP.Character
			if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
		end)
	end }

Module{ Name = "InfiniteJump", Category = "Movement", Desc = "Lets you jump again while already in mid-air, as many times as you want.",
	Settings = {
		Mode("Mode", { "State", "Velocity" }, "State", "State re-triggers the humanoid jump. Velocity sets your upward speed directly using the Power setting."),
		Slider("Power", 30, 150, 1, 55, "Upward speed of each air jump. Only used by Velocity mode."),
	},
	OnEnable = function(m)
		Hook(m, UIS.JumpRequest, function()
			local h, r = Hum(), Root(); if not h or not r then return end
			if m.Values.Mode == "State" then h:ChangeState(Enum.HumanoidStateType.Jumping)
			else local v = r.AssemblyLinearVelocity; r.AssemblyLinearVelocity = Vector3.new(v.X, m.Values.Power, v.Z) end
		end)
	end }

Module{ Name = "HighJump", Category = "Movement", Desc = "Raises your jump power so every jump goes higher.",
	Settings = { Slider("Power", 50, 400, 1, 120, "Jump power. Roblox's default is 50.") },
	OnEnable = function(m) local h = Hum(); if h then m._u, m._p = h.UseJumpPower, h.JumpPower end end,
	OnDisable = function(m) local h = Hum(); if h then if ui.Def.UseJumpPower ~= nil then h.UseJumpPower = ui.Def.UseJumpPower else h.UseJumpPower = m._u ~= false end; h.JumpPower = ui.Def.JumpPower or m._p or 50 end end,
	OnTick = function(m) local h = Hum(); if h then h.UseJumpPower = true; h.JumpPower = m.Values.Power end end }

Module{ Name = "Bhop", Category = "Movement", Desc = "Hops automatically while you move and keeps your speed up in the air.",
	Settings = { Slider("Boost", 0, 40, 1, 6, "Extra air speed on top of your walk speed.") },
	OnTick = function(m)
		local h, r = Hum(), Root(); if not h or not r then return end
		if h.Sit or h.PlatformStand then return end
		local md = h.MoveDirection
		if md.Magnitude == 0 then return end
		if h.FloorMaterial ~= Enum.Material.Air then
			-- the default controls reset Humanoid.Jump every frame, so ask for the jump state directly
			if h:GetState() ~= Enum.HumanoidStateType.Jumping then
				h:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		else
			local v = r.AssemblyLinearVelocity
			local s = h.WalkSpeed + m.Values.Boost
			r.AssemblyLinearVelocity = Vector3.new(md.X * s, v.Y, md.Z * s)
		end
	end }

Module{ Name = "Glide", Category = "Movement", Desc = "Caps how fast you fall so you drift down slowly instead of dropping.",
	Settings = { Slider("Fall Speed", 1, 60, 1, 8, "Maximum downward speed in studs per second. Lower means a slower fall.") },
	OnTick = function(m)
		local h, r = Hum(), Root(); if not h or not r then return end
		local v = r.AssemblyLinearVelocity
		if h.FloorMaterial == Enum.Material.Air and v.Y < -m.Values["Fall Speed"] then
			r.AssemblyLinearVelocity = Vector3.new(v.X, -m.Values["Fall Speed"], v.Z)
		end
	end }

Module{ Name = "Spider", Category = "Movement", Desc = "Climb up walls by walking into them.",
	Settings = { Slider("Speed", 5, 80, 1, 28, "How fast you climb, in studs per second.") },
	OnTick = function(m)
		local h, r = Hum(), Root(); if not h or not r then return end
		if h.MoveDirection.Magnitude == 0 then return end
		if workspace:Raycast(r.Position, r.CFrame.LookVector * 2.5, RayParams()) then
			local v = r.AssemblyLinearVelocity
			r.AssemblyLinearVelocity = Vector3.new(v.X, m.Values.Speed, v.Z)
		end
	end }

-- FreeClimb: grab any wall by walking or jumping into it. A LinearVelocity carries you along the wall (so gravity and the
-- wall's collision never fight your movement), an AlignOrientation turns you to face it, and the wall is re-scanned every
-- frame with the wall normal smoothed, so angled walls, curves and corners work without snapping.
ui.FC = {}
function ui.FC.Wall(rp, from, dir, len)
	local hit = workspace:Raycast(from, dir * len, rp)
	if not hit then return nil end
	local inst = hit.Instance
	if not inst.CanCollide or inst:IsA("TrussPart") then return nil end
	local mdl = inst:FindFirstAncestorOfClass("Model")
	if mdl and mdl:FindFirstChildOfClass("Humanoid") then return nil end
	if math.abs(hit.Normal.Y) > 0.7 then return nil end
	return hit
end
function ui.FC.Clear(m)
	for _, k in ipairs({ "_lv", "_ao", "_att" }) do
		if m[k] then m[k]:Destroy(); m[k] = nil end
	end
end
function ui.FC.Build(m, r, n)
	ui.FC.Clear(m)
	m._att = New("Attachment", { Name = "ZenithClimb" }, r)
	m._lv = New("LinearVelocity", { Attachment0 = m._att, RelativeTo = Enum.ActuatorRelativeTo.World, VelocityConstraintMode = Enum.VelocityConstraintMode.Vector, MaxForce = math.huge, VectorVelocity = Vector3.zero }, r)
	m._ao = New("AlignOrientation", { Attachment0 = m._att, Mode = Enum.OrientationAlignmentMode.OneAttachment, RigidityEnabled = false, MaxTorque = math.huge, Responsiveness = 30, CFrame = CFrame.lookAt(Vector3.zero, -n) }, r)
end
function ui.FC.Stop(m, vel, cool)
	m._c = nil
	ui.FC.Clear(m)
	local h, r = Hum(), Root()
	if h then
		h.AutoRotate = ui.Def.AutoRotate ~= false
		pcall(function()
			h:SetStateEnabled(Enum.HumanoidStateType.Freefall, true)
			h:SetStateEnabled(Enum.HumanoidStateType.Running, true)
			h:ChangeState(Enum.HumanoidStateType.Freefall)
		end)
	end
	if r then
		r.AssemblyLinearVelocity = vel or Vector3.zero
		r.AssemblyAngularVelocity = Vector3.zero
	end
	m._cool = os.clock() + (cool or 0.5)
end
Module{ Name = "FreeClimb", Category = "Movement", Desc = "Climb any wall like a ladder. Walk or jump into a wall to grab it, then W and S go up and down, A and D go sideways, and you can mix them for diagonals. Jump to push off, touch the ground to let go, and climbing over the top steps you onto the ledge.",
	Settings = {
		Mode("Grab", { "Walk Into", "Jump Into" }, "Walk Into", "Walk Into grabs any wall you walk into. Jump Into only grabs while you are in the air, so walking along walls never catches you.", true),
		Slider("Speed", 5, 80, 1, 24, "How fast you climb, in studs per second."),
		Toggle("Top Out", true, "Climbing up past the edge of a wall steps you over the ledge instead of stopping at the top."),
		Toggle("Face Wall", true, "Turns your character to face the wall while you climb."),
	},
	OnEnable = function(m)
		m._c, m._cool, m._jump = nil, 0, false
		Hook(m, UIS.JumpRequest, function() m._jump = true end)
	end,
	OnDisable = function(m)
		if m._c then ui.FC.Stop(m, nil, 0) else ui.FC.Clear(m) end
	end,
	OnTick = function(m, dt)
		local h, r = Hum(), Root()
		if not h or not r or h.Health <= 0 or h.Sit then
			if m._c then ui.FC.Stop(m) end
			return
		end
		local V, now, c = m.Values, os.clock(), m._c
		local rp = RayParams()

		-- not climbing: look for a wall to grab
		if not c then
			m._jump = false
			if now < m._cool then return end
			local md = h.MoveDirection
			if md.Magnitude < 0.1 then return end
			if V.Grab == "Jump Into" and h.FloorMaterial ~= Enum.Material.Air then return end
			local flat = Vector3.new(md.X, 0, md.Z)
			if flat.Magnitude < 0.1 then return end
			flat = flat.Unit
			local hit
			for _, dy in ipairs({ 0, 1.8, -1.2 }) do
				local ht = ui.FC.Wall(rp, r.Position + Vector3.new(0, dy, 0), flat, 3)
				if ht and flat:Dot(-ht.Normal) > 0.35 then hit = ht break end
			end
			if not hit then return end
			local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z).Unit
			m._c = { n = n, t0 = now }
			ui.FC.Build(m, r, n)
			m._ao.Enabled = V["Face Wall"]
			if V["Face Wall"] then h.AutoRotate = false end
			pcall(function()
				h:SetStateEnabled(Enum.HumanoidStateType.Freefall, false)
				h:SetStateEnabled(Enum.HumanoidStateType.Running, false)
				h:ChangeState(Enum.HumanoidStateType.Climbing)
			end)
			return
		end

		-- the character was replaced (respawn): drop everything
		if not m._lv or m._lv.Parent ~= r then ui.FC.Stop(m, nil, 0.3) return end

		local n = c.n
		local up = Vector3.yAxis
		local right = (-n):Cross(up)
		right = right.Magnitude > 0.01 and right.Unit or Vector3.xAxis

		-- jumping lets go and pushes you off the wall
		local jumped = m._jump or h.Jump or Down(Enum.KeyCode.Space)
		m._jump = false
		if jumped and now - c.t0 > 0.25 then
			ui.FC.Stop(m, n * 20 + Vector3.new(0, h.JumpPower * 0.8, 0), 0.5)
			return
		end

		local mv = ui.MoveVec()
		local x = (Down(Enum.KeyCode.D) and 1 or 0) - (Down(Enum.KeyCode.A) and 1 or 0) + mv.X
		local y = (Down(Enum.KeyCode.W) and 1 or 0) - (Down(Enum.KeyCode.S) and 1 or 0) + mv.Y
		local inp = Vector3.new(x, y, 0)
		if inp.Magnitude > 1 then inp = inp.Unit end
		local pos = r.Position
		local speed = V.Speed

		-- top phase: climb straight up until the feet are above the ledge, then step onto it
		if c.top then
			local over = -n
			local dn = workspace:Raycast(pos + over * 1.6, Vector3.new(0, -8, 0), rp)
			if (dn and dn.Normal.Y > 0.5 and pos.Y - dn.Position.Y >= 2.8) or now - c.top > 1.2 then
				ui.FC.Stop(m, over * 10, 0.8)
				return
			end
			m._lv.VectorVelocity = over * 5 + Vector3.new(0, math.max(speed, 12), 0)
			return
		end

		-- touching the ground while not climbing up ends it
		if now - c.t0 > 0.3 and inp.Y <= 0.1 then
			local feet = h.HipHeight + r.Size.Y / 2 + 0.6
			if workspace:Raycast(pos, Vector3.new(0, -feet, 0), rp) then
				ui.FC.Stop(m, Vector3.zero, 0.4)
				return
			end
		end

		-- find the wall we are on: straight ahead first, then around inside and outside corners
		local hit = ui.FC.Wall(rp, pos + n * 0.4, -n, 3.2)
		if not hit and math.abs(inp.X) > 0.1 then
			local sx = inp.X > 0 and 1 or -1
			hit = ui.FC.Wall(rp, pos, right * sx, 2.4)
			if not hit then hit = ui.FC.Wall(rp, pos + right * sx * 2.6 - n * 2.4, -right * sx, 3.4) end
		end
		if not hit then
			c.miss = c.miss or now
			if now - c.miss > 0.35 then ui.FC.Stop(m, Vector3.zero, 0.4) return end
			m._lv.VectorVelocity = Vector3.zero
			return
		end
		c.miss = nil

		-- smooth the wall normal so curved walls and corners turn you gradually instead of snapping
		local hn = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
		if hn.Magnitude > 0.01 then
			local nn = n:Lerp(hn.Unit, math.min(1, dt * 12))
			if nn.Magnitude > 0.01 then n = nn.Unit; c.n = n end
		end
		right = (-n):Cross(up)
		right = right.Magnitude > 0.01 and right.Unit or Vector3.xAxis

		-- reached the top: nothing at head height any more while you are going up, so step up and over the ledge
		if V["Top Out"] and inp.Y > 0.1 then
			local head = ui.FC.Wall(rp, pos + Vector3.new(0, 2.6, 0) + n * 0.4, -n, 3.2)
			if not head then
				c.top = now
				return
			end
		end

		-- carry you along the wall, and keep a fixed distance from it so you never sink in or drift off
		local dist = (pos - hit.Position):Dot(n)
		local stick = math.clamp((dist - 1.15) * 12, -8, 8)
		m._lv.VectorVelocity = (right * inp.X + up * inp.Y) * speed + (-n) * stick
		if V["Face Wall"] then m._ao.CFrame = CFrame.lookAt(Vector3.zero, -n) end
		if h:GetState() ~= Enum.HumanoidStateType.Climbing then pcall(function() h:ChangeState(Enum.HumanoidStateType.Climbing) end) end
	end }

Module{ Name = "Gravity", Category = "Movement", Desc = "Changes gravity for your own physics. Low values make you float, high values slam you down.",
	Settings = { Slider("Gravity", 0, 400, 1, 40, "Gravity in studs per second squared. Roblox's default is 196.2.") },
	OnEnable = function(m) m._orig = workspace.Gravity end,
	OnDisable = function(m) workspace.Gravity = ui.Def.Gravity or m._orig or 196.2 end,
	OnTick = function(m) workspace.Gravity = m.Values.Gravity end }

Module{ Name = "Dash", Category = "Movement", Desc = "Launches you forward in the direction the camera is facing. Bind it to a key for an instant dash.",
	Settings = { Slider("Power", 30, 300, 1, 100, "Dash speed in studs per second.") },
	Action = function(m)
		local r = Root(); if not r then return end
		local l = Camera.CFrame.LookVector
		local flat = Vector3.new(l.X, 0, l.Z)
		if flat.Magnitude < 0.01 then return end
		r.AssemblyLinearVelocity = flat.Unit * m.Values.Power + Vector3.new(0, 20, 0)
	end }

----------------------------------------------------------------------
-- PLAYER
----------------------------------------------------------------------
Module{ Name = "Spinbot", Category = "Player", Desc = "Spins your character around quickly.",
	Settings = { Slider("Speed", 1, 60, 1, 20, "Degrees turned every frame at 60 FPS. Higher spins faster.") },
	OnEnable = function() local h = Hum(); if h then h.AutoRotate = false end end,
	OnDisable = function() local h = Hum(); if h then h.AutoRotate = ui.Def.AutoRotate ~= false end end,
	OnTick = function(m, dt)
		local r = Root(); if r then r.CFrame = r.CFrame * CFrame.Angles(0, math.rad(m.Values.Speed) * dt * 60, 0) end
	end }

Module{ Name = "HipHeight", Category = "Player", Desc = "Hovers your character above the ground by raising its hip height.",
	Settings = { Slider("Height", 0, 40, 0.5, 6, "How high you float above the ground, in studs.") },
	OnEnable = function(m) local h = Hum(); m._orig = h and h.HipHeight or 2 end,
	OnDisable = function(m) local h = Hum(); if h then h.HipHeight = ui.Def.HipHeight or m._orig end end,
	OnTick = function(m) local h = Hum(); if h then h.HipHeight = m.Values.Height end end }

Module{ Name = "AntiSit", Category = "Player", Desc = "Stops you from sitting in seats and vehicles.",
	OnTick = function()
		local h = Hum(); if not h then return end
		h:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
		if h.Sit then h.Sit = false end
	end,
	OnDisable = function()
		local h = Hum(); if h then h:SetStateEnabled(Enum.HumanoidStateType.Seated, true) end
	end }

Module{ Name = "NoFall", Category = "Player", Desc = "Stops fall damage. Keeps your fall speed low the whole way down, softens the landing, and cancels the landing hit itself.",
	Settings = {
		Mode("Method", { "Soft Land", "Both", "Clamp Speed", "Velocity Mask" }, "Soft Land", "Velocity Mask makes your speed read as zero to the game while its scripts run, and gives you back your real speed before anything is drawn or simulated. Velocity based fall damage then sees nothing. It pushes nobody. WARNING: it only protects you while NoFall is on, so turning it off mid-fall can kill you. It switches itself off while Fling is on. Soft Land lets you fall normally and only eases your speed down as the ground gets close. Clamp Speed never lets you fall faster than Max Fall Speed. Both does both."),
		Toggle("Only In Air", false, "Velocity Mask only. Applies the mask only while you are falling and for a moment after landing, instead of all the time."),
		Slider("Max Fall Speed", 10, 150, 1, 100, "The fastest you can fall while Clamp Speed is on. Lower it if a game's fall damage still gets you."),
		Slider("Threshold", 20, 120, 1, 45, "Fall speed where Soft Land starts cancelling your speed near the ground."),
		Toggle("Landing Reset", true, "The moment the game says you landed, your fall speed is pushed toward zero, without breaking the Spike Limit."),
		Toggle("No Ragdoll", true, "Stops the humanoid from tripping or ragdolling after a hard landing."),
		Toggle("Spike Guard", true, "Fall-damage scripts look for speed that changes too fast, up or down. With this on, your speed is never allowed to change by more than the Spike Limit in one frame. Bigger changes, like stopping on landing, are spread over a few frames."),
		Slider("Spike Limit", 20, 250, 5, 40, "The most your speed may change in a single frame. Lower is safer against strict games, but slows how fast you can stop."),
	},
	OnEnable = function(m)
		m._hum, m._out, m._masked, m._until = nil, nil, false, 0
		local function flingOn()
			if not m._fl then for _, x in ipairs(Modules) do if x.Name == "Fling" then m._fl = x break end end end
			return m._fl and m._fl.Enabled
		end
		local function active()
			if m.Values.Method ~= "Velocity Mask" or flingOn() then return false end
			if not m.Values["Only In Air"] then return true end
			local h, r = Hum(), Root()
			if h and r and (h:GetState() == Enum.HumanoidStateType.Freefall or r.AssemblyLinearVelocity.Y < -15) then m._until = os.clock() + 0.6 end
			return os.clock() < m._until
		end
		-- the same timing Fling uses, but the value the game sees is zero, so there is nothing to push anyone with.
		-- The real speed is back before the next physics step. If another module set a new speed in the meantime,
		-- that one is left alone.
		local function restore()
			local r = Root()
			if r and m._masked then
				if r.AssemblyLinearVelocity.Magnitude < 1e-4 then r.AssemblyLinearVelocity = m._mv end
				m._masked = false
			end
		end
		Hook(m, RunService.Heartbeat, function()
			local r = Root()
			if not r or not active() then return end
			m._mv = r.AssemblyLinearVelocity
			if m._mv.Magnitude < 1e-4 then return end
			r.AssemblyLinearVelocity = Vector3.zero
			m._masked = true
		end)
		Hook(m, RunService.RenderStepped, restore)
		Hook(m, RunService.Stepped, restore)
	end,
	OnDisable = function(m)
		local r0 = Root()
		if r0 and m._masked and m._mv and r0.AssemblyLinearVelocity.Magnitude < 1e-4 then r0.AssemblyLinearVelocity = m._mv end
		m._masked = false
		local h = Hum()
		if h then h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true) end
		m._hum = nil
	end,
	OnTick = function(m, dt)
		local r, h = Root(), Hum(); if not r or not h then return end
		local V = m.Values
		if V.Method == "Velocity Mask" or (m._fl and m._fl.Enabled) then m._out = nil return end
		if m._hum ~= h then
			-- a new character: set it up once
			m._hum = h
			m._out = nil
			if V["No Ragdoll"] then h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end
			Hook(m, h.StateChanged, function(old, new)
				if V["Landing Reset"] and (new == Enum.HumanoidStateType.Landed or (old == Enum.HumanoidStateType.Freefall and new == Enum.HumanoidStateType.Running)) then
					local rr = Root()
					if rr then
						local v = rr.AssemblyLinearVelocity
						-- toward zero, but never faster than the spike limit allows
						if v.Y < 0 then rr.AssemblyLinearVelocity = Vector3.new(v.X, math.min(0, v.Y + V["Spike Limit"]), v.Z) end
					end
				end
			end)
		end
		local v = r.AssemblyLinearVelocity
		local want = v
		local mode = V.Method
		if (mode == "Both" or mode == "Clamp Speed") and v.Y < -V["Max Fall Speed"] then
			want = Vector3.new(v.X, -V["Max Fall Speed"], v.Z)
		end
		if mode == "Both" or mode == "Soft Land" then
			-- the faster you fall, the earlier braking has to start, because the slowdown is spread over several frames
			-- the fall is left alone until the ground is close, then your speed is eased down in proportion to how far
			-- off the ground is, so it looks like a normal landing
			local reach = -v.Y / 3 + 6
			if v.Y < -V.Threshold then
				local hit = workspace:Raycast(r.Position, Vector3.new(0, -reach, 0), RayParams())
				if hit then
					local cap = -math.max(5, (hit.Distance - 3) * 3)
					if cap > want.Y then want = Vector3.new(want.X, cap, want.Z) end
				end
			end
		end
		-- fall damage scripts watch for speed that changes too fast, in either direction, so no frame is allowed to
		-- change your speed by more than the limit; bigger changes are spread over the next frames
		local last = m._out
		if last and V["Spike Guard"] then
			local lim = V["Spike Limit"] * math.max((dt or 0) * 60, 1)
			local d = want - last
			if d.Magnitude > lim then want = last + d.Unit * lim end
		end
		if want ~= v then r.AssemblyLinearVelocity = want end
		m._out = want
	end }

Module{ Name = "AntiVoid", Category = "Player", Desc = "If you fall below the void height, teleports you back to the last solid ground you stood on.",
	Settings = { Slider("Height", -450, 100, 10, -100, "Y-height that counts as the void. Set it below the lowest ground of your map.") },
	OnEnable = function(m) m._safe = nil end,
	OnTick = function(m)
		local h, r = Hum(), Root(); if not h or not r then return end
		if h.FloorMaterial ~= Enum.Material.Air and r.Position.Y > m.Values.Height + 10 then m._safe = r.CFrame end
		if r.Position.Y < m.Values.Height and m._safe then
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = m._safe + Vector3.new(0, 4, 0)
		end
	end }

-- Pausing what the server sees. Anchor: your root part is anchored on your own screen only (anchored parts are not sent
-- to the server) and you are moved by CFrame instead. Bandwidth / Sender Rate throttle the connection itself.
ui.DS = {}
function ui.DS.Start(m)
	local r = Root()
	if r then m._ds = { vy = 0 }; r.Anchored = true end
end
function ui.DS.Step(m, dt)
	local r, h, st = Root(), Hum(), m._ds
	if not r or not h or not st then return end
	local md, pos = h.MoveDirection, r.Position
	local hip = h.HipHeight + r.Size.Y / 2
	local hit = workspace:Raycast(pos, Vector3.new(0, -(hip + 1.5 + math.max(0, -st.vy) * dt), 0), RayParams())
	local y
	if hit and st.vy <= 0 then
		if h.Jump or Down(Enum.KeyCode.Space) then st.vy = h.JumpPower; y = pos.Y + st.vy * dt
		else st.vy = 0; y = hit.Position.Y + hip end
	else
		st.vy -= workspace.Gravity * dt
		y = pos.Y + st.vy * dt
	end
	local np = Vector3.new(pos.X + md.X * h.WalkSpeed * dt, y, pos.Z + md.Z * h.WalkSpeed * dt)
	local flat = Vector3.new(md.X, 0, md.Z)
	r.CFrame = flat.Magnitude > 0.1 and CFrame.lookAt(np, np + flat) or (CFrame.new(np) * r.CFrame.Rotation)
	r.AssemblyLinearVelocity = Vector3.zero
	r.AssemblyAngularVelocity = Vector3.zero
end
function ui.DS.Stop(m)
	m._ds = nil
	local r = Root()
	if r then r.Anchored = false; r.AssemblyLinearVelocity = Vector3.zero end
end
function ui.DS.Ghost(m)
	local ch = LP.Character
	if not ch then return end
	local arch = ch.Archivable
	ch.Archivable = true
	local copy = ch:Clone()
	ch.Archivable = arch
	if not copy then return end
	copy.Name = "ZenithGhost"
	for _, d in ipairs(copy:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			d.Transparency = d.Name == "HumanoidRootPart" and 1 or math.max(d.Transparency, 0.6)
		elseif d:IsA("BaseScript") or d:IsA("Humanoid") or d:IsA("Decal") or d:IsA("Highlight") or d:IsA("BillboardGui") then
			d:Destroy()
		end
	end
	m._mark = copy
end
function ui.DS.ShowGhost(m, on)
	local g = m._mark
	if not g then return end
	if on and LP.Character then g:PivotTo(LP.Character:GetPivot()); g.Parent = workspace else g.Parent = nil end
end
function ui.NetHold(m, on)
	local meth = m.Values.Method
	local useA, useB, useS = meth == "Anchor" or meth == "Auto", meth == "Bandwidth" or meth == "Auto", meth == "Sender Rate" or meth == "Auto"
	if on then
		if useA then ui.DS.Start(m) end
		if useB then pcall(function() game:GetService("NetworkClient"):SetOutgoingKBPSLimit(1) end) end
		if useS and type(setfflag) == "function" then pcall(setfflag, "DFIntS2PhysicsSenderRate", "1"); m._ff = true end
		m._holding = true
	else
		m._holding = false
		if m._ds then ui.DS.Stop(m) end
		pcall(function() game:GetService("NetworkClient"):SetOutgoingKBPSLimit(100000) end)
		if m._ff and type(setfflag) == "function" then pcall(setfflag, "DFIntS2PhysicsSenderRate", "15"); m._ff = nil end
	end
end
function ui.NetStep(m, dt)
	if not m._holding then return end
	local meth = m.Values.Method
	if m._ds then ui.DS.Step(m, dt) end
	if meth == "Bandwidth" or meth == "Auto" then pcall(function() game:GetService("NetworkClient"):SetOutgoingKBPSLimit(1) end) end
end

Module{ Name = "Blink", Category = "Player", Desc = "Pauses what the server sees of you. You move freely on your screen, but other players keep seeing you where you started. Turn it off and everything catches up at once.",
	Settings = {
		Mode("Method", { "Anchor", "Auto", "Bandwidth", "Sender Rate" }, "Anchor", "Anchor freezes you on the server by anchoring your root part on your screen only, and moves you directly instead of with physics, so walls won't stop you. Bandwidth and Sender Rate throttle your connection. Auto uses all three. Anchor works in the most games.", true),
		Toggle("Ghost Clone", true, "Leaves a see-through copy of your body where the server thinks you are. It disappears when Blink turns off."),
	},
	OnEnable = function(m)
		if m.Values["Ghost Clone"] then ui.DS.Ghost(m); ui.DS.ShowGhost(m, true) end
		ui.NetHold(m, true)
	end,
	OnTick = function(m, dt) ui.NetStep(m, dt) end,
	OnDisable = function(m)
		ui.NetHold(m, false)
		if m._mark then m._mark:Destroy(); m._mark = nil end
	end }

-- Fling: for a brief window after a touch, your body is given an enormous velocity, but that velocity is
-- zeroed again every single frame before your own movement is updated or anything is drawn - so the only
-- place the huge number is ever read from is Roblox's own contact solver, resolving the collision with
-- whoever touched you. You never see or feel it, on foot, jumping, or otherwise, because it never survives
-- long enough to move you.
-- Heartbeat: give your root a huge velocity, which is what gets sent to everyone else.
-- Before your own physics runs again, put the real velocity back. You never move from it; anyone
-- you're touching sees a very fast body hit them.
Module{ Name = "Fling", Category = "Player", Desc = "While it is on, walking into someone flings them. You move and jump normally. It only works in games where players can collide with each other.",
	Settings = {
		Slider("Power", 1000, 100000, 1000, 10000, "How hard people are launched."),
		Slider("Range", 4, 20, 1, 9, "It only does anything while someone is this close to you."),
	},
	OnEnable = function(m)
		local real, part, nudge = nil, nil, 0.1
		local function restore()
			if real and part and part.Parent then part.AssemblyLinearVelocity = real end
			real = nil
		end
		m._restore = restore
		Hook(m, RunService.Heartbeat, function()
			local r = Root()
			if not r or r.Anchored or real or (ui.PL and ui.PL.flinging) then return end
			local near = false
			for _, p in ipairs(Players:GetPlayers()) do
				local tr = p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if tr and (tr.Position - r.Position).Magnitude <= m.Values.Range then near = true break end
			end
			if not near then return end
			part, real = r, r.AssemblyLinearVelocity
			local power = m.Values.Power
			nudge = -nudge
			r.AssemblyLinearVelocity = real * power + Vector3.new(0, power + nudge, 0)
		end)
		-- RenderStepped is the normal place; Stepped is the safety net for frames that don't render
		Hook(m, RunService.RenderStepped, restore)
		Hook(m, RunService.Stepped, restore)
	end,
	OnDisable = function(m)
		if m._restore then m._restore(); m._restore = nil end
	end }

Module{ Name = "AntiFling", Category = "Player", Desc = "Stops other players from flinging you: their bodies stop colliding with yours, and any sudden launch or spin is cancelled.",
	Settings = {
		Toggle("Ignore Players", true, "Turns off collision with every other player's body on your screen. This is what stops most flings. You also walk through players."),
		Toggle("Restore Position", true, "If you do get launched, you are put back where you were a moment ago."),
		Toggle("Heavy Body", false, "Makes your own body much denser so small hits barely move you."),
		Slider("Threshold", 50, 1000, 10, 250, "Speed (studs per second) above which your movement counts as a fling. Raise it if it interferes with Fly or Dash."),
	},
	OnEnable = function(m)
		m._safe, m._saveT, m._hv = nil, 0, 0
		-- every other player's body parts are listed once and kept up to date, so nothing is searched each frame
		m._parts = {}
		local function watch(p, c)
			local list = {}
			m._parts[p] = list
			for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then list[#list + 1] = d end end
			Hook(m, c.DescendantAdded, function(d) if d:IsA("BasePart") then list[#list + 1] = d end end)
		end
		local function track(p)
			if p == LP then return end
			if p.Character then watch(p, p.Character) end
			Hook(m, p.CharacterAdded, function(c) watch(p, c) end)
		end
		for _, p in ipairs(Players:GetPlayers()) do track(p) end
		Hook(m, Players.PlayerAdded, track)
		Hook(m, Players.PlayerRemoving, function(p) m._parts[p] = nil end)
		-- before physics each frame: other players can no longer push you
		Hook(m, RunService.Stepped, function()
			if not m.Values["Ignore Players"] then return end
			for _, list in pairs(m._parts) do
				for i = #list, 1, -1 do
					local part = list[i]
					if part.Parent == nil then table.remove(list, i)
					elseif part.CanCollide then part.CanCollide = false end
				end
			end
		end)
		-- after physics: undo anything that still got through
		Hook(m, RunService.Heartbeat, function()
			local r = Root(); if not r then return end
			if ui.PL and ui.PL.flinging then return end -- that speed is your own fling
			local V = m.Values
			local now = tick()
			local lin, ang = r.AssemblyLinearVelocity, r.AssemblyAngularVelocity
			if lin.Magnitude > V.Threshold or ang.Magnitude > 50 then
				r.AssemblyLinearVelocity = Vector3.zero
				r.AssemblyAngularVelocity = Vector3.zero
				if V["Restore Position"] and m._safe then r.CFrame = m._safe end
			elseif now - m._saveT > 0.1 then
				m._safe, m._saveT = r.CFrame, now
			end
			-- density is only reapplied once a second (it also covers a fresh respawn)
			if V["Heavy Body"] and now - m._hv > 1 then
				m._hv = now
				local c = LP.Character
				if c then
					for _, part in ipairs(c:GetChildren()) do
						if part:IsA("BasePart") then part.CustomPhysicalProperties = PhysicalProperties.new(100, 0.3, 0, 1, 1) end
					end
				end
			end
		end)
	end,
	OnDisable = function(m)
		m._parts = nil
		local c = LP.Character
		if c then
			for _, part in ipairs(c:GetChildren()) do
				if part:IsA("BasePart") then part.CustomPhysicalProperties = nil end
			end
		end
	end }

Module{ Name = "RespawnHere", Category = "Player", Desc = "After you die, you respawn at the spot where you died instead of the spawn point.",
	OnEnable = function(m)
		Hook(m, RunService.Heartbeat, function()
			local r, h = Root(), Hum()
			if r and h and h.Health > 0 then m._last = r.CFrame end
		end)
		Hook(m, LP.CharacterAdded, function(c)
			local pos = m._last; if not pos then return end
			local r = c:WaitForChild("HumanoidRootPart", 5)
			if r then task.wait(0.15); r.CFrame = pos end
		end)
	end }

Module{ Name = "Reset", Category = "Player", Desc = "Kills your character so you respawn right away.",
	Action = function()
		local h, c = Hum(), LP.Character
		if h then h.Health = 0 end
		if c then c:BreakJoints() end
	end }

----------------------------------------------------------------------
-- RENDER (all local, only you see these)
----------------------------------------------------------------------
-- team detection: Roblox teams first, then the usual custom setups (attributes, leaderstats/value objects, team folders)
local TeamNames = { "Team", "TeamName", "team", "teamName", "TeamColor", "Side", "Faction", "Squad", "Alliance" }
function ui.TeamKey(p)
	if p.Team then return "T:" .. p.Team.Name end
	local ch = p.Character
	for _, o in ipairs({ p, ch }) do
		for _, n in ipairs(TeamNames) do
			local v = o:GetAttribute(n)
			if v ~= nil then return "A:" .. tostring(v) end
		end
	end
	for _, o in ipairs({ p, p:FindFirstChild("leaderstats"), ch, p:FindFirstChild("PlayerData"), p:FindFirstChild("Data") }) do
		for _, n in ipairs(TeamNames) do
			local v = o:FindFirstChild(n)
			if v and v:IsA("ValueBase") then return "V:" .. tostring(v.Value) end
		end
	end
	local par = ch and ch.Parent
	if par and par ~= workspace and par:IsA("Folder") and not table.find({ "Players", "Characters", "Live", "Alive", "Entities", "Living" }, par.Name) then return "F:" .. par.Name end
	return nil
end
function ui.SameTeam(p)
	local ok, r = pcall(function()
		local a = ui.TeamKey(LP)
		return a ~= nil and a == ui.TeamKey(p)
	end)
	return ok and r
end
function ui.TeamColor(p)
	if p.Team then return p.TeamColor.Color end
	local k = ui.TeamKey(p)
	if not k then return WHITE end
	local h = 0
	for i = 1, #k do h = (h * 31 + k:byte(i)) % 997 end
	return Color3.fromHSV(h / 997, 0.7, 1)
end
local function ColorFor(p, mode, off)
	if mode == "Team" then return ui.TeamColor(p)
	elseif mode == "Rainbow" then return Color3.fromHSV((tick() * Themes.Speed * 1.2 + (off or 0)) % 1, 0.7, 1)
	elseif mode == "White" then return WHITE
	elseif mode == "Red" then return Color3.fromRGB(255, 60, 60) end
	return Accent()
end
local function Pass(m, p, root)
	if m.Values["Team Check"] and ui.SameTeam(p) then return false end
	local mr = Root()
	if mr and root and (root.Position - mr.Position).Magnitude > m.Values["Max Distance"] then return false end
	return true
end

local ESP = Module{ Name = "ESP", Category = "Render", Desc = "Draws a 2D box around every player, with an optional health bar.",
	Settings = {
		Mode("Color", ColorModes, "Accent", D_COLOR),
		Toggle("Health Bar", true, "Shows a health bar on the left side of each box."),
		Toggle("Team Check", false, D_TEAM),
		Slider("Max Distance", 100, 5000, 50, 2000, D_DIST),
	} }
local Names = Module{ Name = "NameTags", Category = "Render", Desc = "Shows each player's name above them, with optional distance and health.",
	Settings = {
		Mode("Color", ColorModes, "White", D_COLOR),
		Toggle("Show Distance", true, "Adds how far away the player is, in studs."),
		Toggle("Show Health", true, "Adds the player's current health."),
		Toggle("Team Check", false, D_TEAM),
		Slider("Max Distance", 100, 5000, 50, 2000, D_DIST),
	} }
local Tracers = Module{ Name = "Tracers", Category = "Render", Desc = "Draws a line from your screen to every player so you can always tell where they are.",
	Settings = {
		Mode("Origin", { "Bottom", "Center", "Mouse" }, "Bottom", "Where the lines start: bottom of the screen, center of the screen, or your mouse.", true),
		Slider("Thickness", 1, 5, 0.5, 1.5, "Line thickness in pixels."),
		Mode("Color", ColorModes, "Accent", D_COLOR),
		Toggle("Team Check", false, D_TEAM),
		Slider("Max Distance", 100, 5000, 50, 3000, D_DIST),
	} }

-- Through Walls chams: a copy of each player is drawn in a full-screen viewport that uses the same camera
ui.Ghost = { items = {} }
function ui.GhostClear()
	local G = ui.Ghost
	for p, it in pairs(G.items) do it.model:Destroy(); G.items[p] = nil end
	if G.vf then G.vf:Destroy(); G.vf, G.cam = nil, nil end
end
function ui.GhostUpdate(m)
	local G = ui.Ghost
	if not G.vf then
		G.vf = New("ViewportFrame", { Name = "ZenithGhost", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Ambient = Color3.new(1, 1, 1), LightColor = Color3.new(1, 1, 1) }, ui.Gui)
		G.cam = New("Camera", {}, G.vf)
		G.vf.CurrentCamera = G.cam
	end
	G.cam.CFrame, G.cam.FieldOfView = Camera.CFrame, Camera.FieldOfView
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			local ch = p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local it = G.items[p]
			if ch and root and Pass(m, p, root) then
				if not it or it.char ~= ch or not it.model.Parent then
					if it then it.model:Destroy(); G.items[p] = nil end
					local arch = ch.Archivable
					ch.Archivable = true
					local copy = ch:Clone()
					ch.Archivable = arch
					if copy then
						local origs, clones, pairsList = ch:GetDescendants(), copy:GetDescendants(), {}
						for i, o in ipairs(origs) do
							local c = clones[i]
							if c and o:IsA("BasePart") and c:IsA("BasePart") then
								c.Anchored, c.CanCollide = true, false
								table.insert(pairsList, { o, c })
							end
						end
						for _, d in ipairs(clones) do
							if d:IsA("BaseScript") or d:IsA("Humanoid") then d:Destroy() end
						end
						copy.Parent = G.vf
						it = { char = ch, model = copy, parts = pairsList }
						G.items[p] = it
					end
				end
				if it then
					for _, pr in ipairs(it.parts) do
						if pr[1].Parent then pr[2].CFrame = pr[1].CFrame end
					end
				end
			elseif it then
				it.model:Destroy(); G.items[p] = nil
			end
		end
	end
end

local ChamObjs = {}
do
local function ClearChams() for _, h in pairs(ChamObjs) do h:Destroy() end table.clear(ChamObjs) end
-- TabGUI: the classic hacked-client side menu. Up/Down move, Right or Enter goes deeper or switches a module,
-- Left or Backspace goes back. Mouse and touch work too. It takes over the arrow keys while it is on.
Module{ Name = "TabGUI", Category = "Render", Desc = "A small menu under the Roblox buttons you can drive with the arrow keys or clicks, to switch modules and change settings without opening the full menu.",
	OnEnable = function(m)
		m._lvl, m._ci, m._mi, m._si = 1, 1, 1, 1
		local W, H = 124, 22
		local root = New("Frame", { Name = "ZenithTabGui", Position = UDim2.fromOffset(12, 64), Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, ZIndex = 2 }, ui.Gui)
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, root)
		m._root = root
		local rows = {}
		local function curMods() return ByCat[Categories[m._ci]] or {} end
		local function curSets()
			local mod = curMods()[m._mi]
			local list = {}
			for _, st in ipairs(mod and mod.Settings or {}) do if st.Type ~= "Header" then list[#list + 1] = st end end
			return list
		end
		local function valText(mod, st)
			local v = mod.Values[st.Name]
			if st.Type == "Toggle" then return v and "on" or "off" end
			if st.Type == "Slider" then return tostring(math.floor(v * 100 + 0.5) / 100) end
			if st.Type == "Mode" or st.Type == "Key" then return tostring(v) end
			if st.Type == "Button" then return "run" end
			return ""
		end
		local function column(order, padRows, width)
			local holder = New("Frame", { Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = order }, root)
			New("UIPadding", { PaddingTop = UDim.new(0, padRows * H) }, holder)
			local col = New("Frame", { Size = UDim2.fromOffset(width, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C_HEAD, BackgroundTransparency = 0.12, BorderSizePixel = 0 }, holder)
			New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, col)
			return col
		end
		local function row(col, level, i, text)
			local b = New("TextButton", { Size = UDim2.new(1, 0, 0, H), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = i }, col)
			local bar = New("Frame", { Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0, Visible = false }, b)
			local l = New("TextLabel", { Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -60, 1, 0), BackgroundTransparency = 1, Text = text, Font = FONT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, b)
			local r = New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.fromOffset(54, H), BackgroundTransparency = 1, Text = "", Font = FONT, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C_DIM }, b)
			local rec = { b = b, bar = bar, l = l, r = r, col = level, i = i }
			table.insert(rows, rec)
			return rec
		end
		local function adjust(mod, st, dir)
			local v = mod.Values[st.Name]
			if st.Type == "Button" then Safe(st.Fn, mod) return end
			if st.Type == "Toggle" then mod.Values[st.Name] = not v
			elseif st.Type == "Slider" then
				-- Enter steps the slider up and wraps back to the start at the top
				local hi, nv = ui.MaxOf(st), v + dir * st.Step
				if nv > hi + 1e-6 then nv = st.Min elseif nv < st.Min then nv = hi end
				mod.Values[st.Name] = tonumber(string.format("%.4f", nv))
			elseif st.Type == "Mode" then
				local o = type(st.Options) == "function" and st.Options() or st.Options
				local idx = table.find(o, v) or 0
				mod.Values[st.Name] = o[((idx - 1 + dir) % #o) + 1]
			else return end
			if mod.OnChanged then Safe(mod.OnChanged, mod, st.Name) end
			ui.RebuildList(); ui.RefreshSliders(); Repaint()
		end
		function m._color()
			local acc = Accent()
			for _, rec in ipairs(rows) do
				local sel = (rec.col == 1 and rec.i == m._ci) or (rec.col == 2 and rec.i == m._mi) or (rec.col == 3 and rec.i == m._si)
				local active = rec.col == m._lvl
				rec.b.BackgroundTransparency = sel and 0.15 or 1
				local modOn = rec.col == 2 and not rec.st and rec.mod and rec.mod.Enabled and not rec.mod.Action and not rec.mod.Passive
				rec.b.BackgroundColor3 = acc:Lerp(Color3.new(0, 0, 0), modOn and (active and 0.12 or 0.4) or (active and 0.6 or 0.82))
				rec.bar.Visible = sel and active
				rec.bar.BackgroundColor3 = acc
				local on = rec.mod and rec.mod.Enabled and not rec.mod.Action and not rec.mod.Passive
				rec.l.TextColor3 = (sel and active) and WHITE or (on and acc or C_LIGHT)
				rec.l.Font = (sel and modOn) and FONT_B or FONT
				if rec.st then rec.r.Text = valText(rec.mod, rec.st) end
			end
		end
		function m._build()
			for _, c in ipairs(root:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
			rows = {}
			local c1 = column(1, 0, W)
			for i, cat in ipairs(Categories) do
				local rec = row(c1, 1, i, cat)
				rec.b.MouseButton1Click:Connect(function() m._ci, m._mi, m._lvl = i, 1, 2; m._build() end)
			end
			if m._lvl >= 2 then
				local mods = curMods()
				local c2 = column(2, m._ci - 1, W + 8)
				for i, mod in ipairs(mods) do
					local rec = row(c2, 2, i, mod.Name)
					rec.mod = mod
					rec.b.MouseButton1Click:Connect(function() m._mi, m._lvl = i, 2; if mod.Passive then m._lvl, m._si = 3, 1 else ToggleModule(mod) end m._build() end)
					if mod.Settings and #mod.Settings > 0 then
						rec.r.Text = ">"
						local a = New("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(26, H), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, rec.b)
						a.MouseButton1Click:Connect(function() m._mi, m._lvl, m._si = i, 3, 1; m._build() end)
					end
				end
			end
			if m._lvl >= 3 then
				local mod = curMods()[m._mi]
				if mod then
					local c3 = column(3, (m._ci - 1) + (m._mi - 1), W + 64)
					for i, st in ipairs(mod.Settings or {}) do
						local rec = row(c3, 3, i, st.Name)
						rec.mod, rec.st = mod, st
						rec.b.MouseButton1Click:Connect(function() m._si, m._lvl = i, 3; adjust(mod, st, 1); m._build() end)
						rec.b.MouseButton2Click:Connect(function() m._si, m._lvl = i, 3; adjust(mod, st, -1); m._build() end)
					end
				end
			end
			m._color()
		end
		local function wrap(v, n) return n > 0 and ((v - 1) % n) + 1 or 1 end
		function m._key(key)
			local K = Enum.KeyCode
			local mods = curMods()
			if m._lvl == 1 then
				if key == K.Up then m._ci = wrap(m._ci - 1, #Categories); m._mi = 1
				elseif key == K.Down then m._ci = wrap(m._ci + 1, #Categories); m._mi = 1
				elseif key == K.Right or key == K.Return then if #mods > 0 then m._lvl = 2 end end
			elseif m._lvl == 2 then
				local mod = mods[m._mi]
				if key == K.Up then m._mi = wrap(m._mi - 1, #mods)
				elseif key == K.Down then m._mi = wrap(m._mi + 1, #mods)
				elseif key == K.Left or key == K.Backspace then m._lvl = 1
				elseif key == K.Return and mod then if mod.Passive then m._lvl, m._si = 3, 1 else ToggleModule(mod) end
				elseif key == K.Right and mod then
					if mod.Settings and #mod.Settings > 0 then m._lvl, m._si = 3, 1 elseif not mod.Passive then ToggleModule(mod) end
				end
			else
				local mod, sets = mods[m._mi], curSets()
				local st = sets[m._si]
				if key == K.Up then m._si = wrap(m._si - 1, #sets)
				elseif key == K.Down then m._si = wrap(m._si + 1, #sets)
				elseif key == K.Backspace or key == K.Left then m._lvl = 2
				elseif key == K.Return and st then adjust(mod, st, 1)
				end
			end
			m._build()
		end
		AddPainter(root, function() if m._color then m._color() end end)
		m._build()
		-- the arrow keys belong to this menu while it is on
		game:GetService("ContextActionService"):BindActionAtPriority("ZenithTabGui", function(_, state, input)
			if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
			if state == Enum.UserInputState.Begin then m._key(input.KeyCode) end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value + 10, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Return, Enum.KeyCode.Backspace)
	end,
	OnDisable = function(m)
		pcall(function() game:GetService("ContextActionService"):UnbindAction("ZenithTabGui") end)
		if m._root then m._root:Destroy(); m._root = nil end
		m._build, m._color, m._key = nil, nil, nil
	end }

Module{ Name = "Chams", Category = "Render", Desc = "Highlights players with a glowing fill and outline that shows through walls.",
	Settings = {
		Mode("Style", { "Highlight", "Through Walls" }, "Highlight", "Highlight fills players with color. Through Walls redraws each player's real character on top of everything, so you see them as they look instead of a colored shape."),
		Mode("Color", ColorModes, "Accent", D_COLOR),
		Slider("Fill", 0, 1, 0.05, 0.6, "How strong the colored fill is. 0 shows only the outline."),
		Toggle("Outline", true, "Draws a solid outline around each player."),
		Toggle("Visible Only", false, "Only highlights parts of players that are not hidden behind walls."),
		Toggle("Team Check", false, D_TEAM),
		Slider("Max Distance", 100, 5000, 50, 3000, D_DIST),
	},
	OnDisable = function() ClearChams(); ui.GhostClear() end,
	OnRender = function(m)
		if m.Values.Style == "Through Walls" then
			ClearChams()
			ui.GhostUpdate(m)
			return
		end
		ui.GhostClear()
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP then
				local ch = p.Character
				local root = ch and ch:FindFirstChild("HumanoidRootPart")
				local h = ChamObjs[p]
				if ch and root and Pass(m, p, root) then
					if not h or h.Parent ~= ch then
						if h then h:Destroy() end
						h = New("Highlight", {}, ch); ChamObjs[p] = h
					end
					local c = ColorFor(p, m.Values.Color)
					h.FillColor, h.OutlineColor = c, c
					h.FillTransparency = 1 - m.Values.Fill
					h.OutlineTransparency = m.Values.Outline and 0 or 1
					h.DepthMode = m.Values["Visible Only"] and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
				elseif h then h:Destroy(); ChamObjs[p] = nil end
			end
		end
	end }
end

-- Xray: every world part turns see-through; the original transparency is remembered so it can be put back
ui.Xray = {}
function ui.XrayApply(level)
	for part, orig in pairs(ui.Xray) do
		if part.Parent then part.Transparency = math.max(orig, level) else ui.Xray[part] = nil end
	end
end
do
local function XrayTake(d, level)
	if d:IsA("BasePart") and d.ClassName ~= "Terrain" and not d:FindFirstAncestorOfClass("Model") then
		ui.Xray[d] = d.Transparency
		d.Transparency = math.max(d.Transparency, level)
	elseif d:IsA("BasePart") and d.ClassName ~= "Terrain" then
		local mdl = d:FindFirstAncestorOfClass("Model")
		-- skip anything that belongs to a character
		if not (mdl and mdl:FindFirstChildOfClass("Humanoid")) then
			ui.Xray[d] = d.Transparency
			d.Transparency = math.max(d.Transparency, level)
		end
	end
end
Module{ Name = "Xray", Category = "Render", Desc = "Makes the world see-through so you can see what is behind walls.",
	Settings = { Slider("Transparency", 0.1, 0.95, 0.05, 0.6, "How see-through everything becomes. Parts that were already more see-through stay as they are.") },
	OnChanged = function(m) ui.XrayApply(m.Values.Transparency) end,
	OnEnable = function(m)
		local level = m.Values.Transparency
		task.spawn(function()
			local n = 0
			for _, d in ipairs(workspace:GetDescendants()) do
				if not m.Enabled then return end
				XrayTake(d, m.Values.Transparency)
				n += 1
				if n % 400 == 0 then task.wait() end
			end
		end)
		Hook(m, workspace.DescendantAdded, function(d) XrayTake(d, m.Values.Transparency) end)
	end,
	OnDisable = function(m)
		for part, orig in pairs(ui.Xray) do
			if part.Parent then part.Transparency = orig end
		end
		ui.Xray = {}
	end }
end

do
local LightOrig = {}
Module{ Name = "Fullbright", Category = "Render", Desc = "Makes everything fully lit and removes shadows so dark areas are easy to see.",
	OnEnable = function()
		LightOrig = { Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient }
	end,
	OnDisable = function()
		if #LightOrig > 0 then
			Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient = table.unpack(LightOrig)
		end
	end,
	OnTick = function()
		Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows = 2, 14, false
		Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190), Color3.fromRGB(190, 190, 190)
	end }
end

Module{ Name = "NoFog", Category = "Render", Desc = "Removes fog and atmospheric haze for a clear view into the distance.",
	OnEnable = function(m)
		m._fog = { Lighting.FogStart, Lighting.FogEnd }
		local a = Lighting:FindFirstChildOfClass("Atmosphere")
		m._atm = a and { a.Density, a.Haze }
	end,
	OnDisable = function(m)
		Lighting.FogStart, Lighting.FogEnd = m._fog[1], m._fog[2]
		local a = Lighting:FindFirstChildOfClass("Atmosphere")
		if a and m._atm then a.Density, a.Haze = m._atm[1], m._atm[2] end
	end,
	OnTick = function()
		Lighting.FogStart, Lighting.FogEnd = 1e8, 1e9
		local a = Lighting:FindFirstChildOfClass("Atmosphere"); if a then a.Density = 0; a.Haze = 0 end
	end }

Module{ Name = "TimeChanger", Category = "Render", Desc = "Locks the time of day on your screen, no matter what the server does.",
	Settings = { Slider("Time", 0, 24, 0.25, 12, "Hour of the day from 0 to 24. 12 is noon, 0 and 24 are midnight.") },
	OnEnable = function(m) m._orig = Lighting.ClockTime end,
	OnDisable = function(m) Lighting.ClockTime = m._orig end,
	OnTick = function(m) Lighting.ClockTime = m.Values.Time end }

local Zoom
do
local FOVm = Module{ Name = "FOV", Category = "Render", Desc = "Changes your camera's field of view. Higher values show more of the world.",
	Settings = { Slider("FOV", 30, 120, 1, 90, "Field of view in degrees. Roblox's default is 70.") },
	OnDisable = function() Camera.FieldOfView = ui.Def.FOV end,
	OnRender = function(m)
		if Zoom and Zoom._active then return end
		Camera.FieldOfView = m.Values.FOV
	end }

Zoom = Module{ Name = "Zoom", Category = "Render", Desc = "Hold a key (or the ZOOM button on mobile) to zoom the camera in smoothly, release it to zoom back out.",
	Settings = {
		ui.Key("Key", "C", "The key you hold to zoom."),
		Slider("Zoom FOV", 10, 60, 1, 20, "Field of view while zoomed. Lower numbers zoom in more."),
	},
	OnEnable = function(m) if UIS.TouchEnabled then m._tz = ui.TouchBtn("ZOOM", 3) end end,
	OnDisable = function(m)
		ui.DropTouch(m._tz); m._tz = nil
		m._active = false; Camera.FieldOfView = FOVm.Enabled and FOVm.Values.FOV or ui.Def.FOV
	end,
	OnRender = function(m, dt)
		local zooming = Down(Enum.KeyCode[m.Values.Key]) or (m._tz ~= nil and m._tz.held)
		local base = FOVm.Enabled and FOVm.Values.FOV or ui.Def.FOV
		if zooming then m._active = true end
		if not m._active then return end
		local target = zooming and m.Values["Zoom FOV"] or base
		Camera.FieldOfView += (target - Camera.FieldOfView) * math.min(1, dt * 12)
		if not zooming and math.abs(Camera.FieldOfView - base) < 0.2 then Camera.FieldOfView = base; m._active = false end
	end }
end

do
local CrossFrames
Module{ Name = "Crosshair", Category = "Render", Desc = "Draws a custom crosshair in the center of your screen.",
	Settings = {
		Slider("Length", 2, 30, 1, 8, "Length of each crosshair line in pixels."),
		Slider("Gap", 0, 20, 1, 4, "Empty space in the middle of the crosshair in pixels."),
		Slider("Thickness", 1, 6, 1, 2, "Thickness of the lines in pixels."),
		Toggle("Center Dot", false, "Adds a small dot in the exact center."),
	},
	OnEnable = function()
		local holder = New("Frame", { Name = "Crosshair", BackgroundTransparency = 1, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new() }, ui.Gui)
		CrossFrames = { Holder = holder }
		for _, n in ipairs({ "Up", "Down", "Left", "Right", "Dot" }) do
			CrossFrames[n] = New("Frame", { BorderSizePixel = 0 }, holder)
		end
	end,
	OnDisable = function() if CrossFrames then CrossFrames.Holder:Destroy(); CrossFrames = nil end end,
	OnRender = function(m)
		if not CrossFrames then return end
		local L, g, t = m.Values.Length, m.Values.Gap, m.Values.Thickness
		local F, c = CrossFrames, Accent()
		F.Up.AnchorPoint, F.Up.Position, F.Up.Size = Vector2.new(0.5, 1), UDim2.fromOffset(0, -g), UDim2.fromOffset(t, L)
		F.Down.AnchorPoint, F.Down.Position, F.Down.Size = Vector2.new(0.5, 0), UDim2.fromOffset(0, g), UDim2.fromOffset(t, L)
		F.Left.AnchorPoint, F.Left.Position, F.Left.Size = Vector2.new(1, 0.5), UDim2.fromOffset(-g, 0), UDim2.fromOffset(L, t)
		F.Right.AnchorPoint, F.Right.Position, F.Right.Size = Vector2.new(0, 0.5), UDim2.fromOffset(g, 0), UDim2.fromOffset(L, t)
		F.Dot.AnchorPoint, F.Dot.Size, F.Dot.Visible = Vector2.new(0.5, 0.5), UDim2.fromOffset(t, t), m.Values["Center Dot"]
		for _, n in ipairs({ "Up", "Down", "Left", "Right", "Dot" }) do F[n].BackgroundColor3 = c end
	end }
end

local fpsAvg = 60
-- ping only changes a few times a second, so it is read twice a second instead of every frame
local pingAt, pingVal = 0, 0
local function GetPing()
	local now = os.clock()
	if now - pingAt < 0.5 then return pingVal end
	pingAt = now
	local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	pingVal = ok and math.floor(v) or 0
	return pingVal
end
local HUDm
HUDm = Module{ Name = "HUD", Category = "Render", Desc = "Shows the Zenith title above the array list and FPS, ping and coordinates in the bottom left.",
	Settings = {
		ui.Header("Title"),
		Toggle("Watermark", true, "Shows the Zenith title above the array list."),
		ui.Header("Info Box"),
		Mode("Info Position", { "Bottom Left", "Bottom Right", "Top Left", "Top Right" }, "Bottom Left", "Which corner the FPS, ping and coordinates box sits in."),
		Toggle("FPS", true, "Shows your frames per second in the bottom left."),
		Toggle("Ping", true, "Shows your ping in the bottom left."),
		Toggle("Coords", true, "Shows your X, Y and Z position in the bottom left."),
		Toggle("Speed", true, "Shows how fast your character is moving, in studs per second."),
		Toggle("Real Speed", true, "Shows your real speed from how far you actually moved each frame, so teleports and CFrame movement count too."),
		Slider("Text Size", 11, 24, 1, 14, "Size of the bottom left text."),
		ui.Header("Colors"),
		Toggle("Theme Accent", true, "Uses your theme color for the title and info bar. Picking a Watermark Color turns this off."),
		ColorSet("Watermark Color", Color3.fromRGB(160, 90, 255), "Color of the title and info bar. Only used when Theme Accent is off."),
		ColorSet("Text Color", Color3.new(1, 1, 1), "Color of the FPS, ping and coordinates text."),
		ColorSet("Background Color", Color3.new(0, 0, 0), "Color of the boxes behind the HUD text."),
		Slider("Background Opacity", 0, 1, 0.05, 0.55, "How solid the boxes behind the text are."),
	},
	OnChanged = function(m, name)
		if name == "Watermark Color" and m.Values["Theme Accent"] then
			m.Values["Theme Accent"] = false
			Repaint()
		end
	end,
	OnEnable = function(m)
		-- title: sits at the top of the same right-aligned column as the array list
		m._wmHolder = New("Frame", { Name = "WatermarkHolder", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1 }, ui.Gui)
		local wm = New("Frame", { Name = "Watermark", Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, LayoutOrder = 0 }, m._wmHolder)
		local wmLabel = New("TextLabel", { Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Font = FONT_B, TextSize = 20, RichText = true, Text = "" }, wm)
		local wmLogo = ui.DrawLogo(wm, 18)
		wmLogo.Position = UDim2.fromOffset(7, 5)
		New("UIPadding", { PaddingLeft = UDim.new(0, wmLogo.Size.X.Offset + 13), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 5) }, wmLabel)
		local wmLine = New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0 }, wm)
		-- clicking the title opens / closes the menu
		local wmBtn = New("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 5 }, wm)
		wmBtn.MouseButton1Click:Connect(function() if ui.SetMenu then ui.SetMenu(not ui.MenuOpen) end end)
		ui.AddHover(wmBtn, function() return ui.HoverText(CLIENT, "Click to open or close the menu.") end, wmBtn)

		-- info box: bottom left
		local info = New("Frame", { Name = "Info", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, ui.Gui)
		local bar = New("Frame", { Size = UDim2.new(0, 2, 1, 0), BorderSizePixel = 0 }, info)
		local label = New("TextLabel", { Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Font = FONT, TextSize = 14, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, info)
		New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, label)
		m._wm, m._wmLabel, m._wmLine, m._info, m._bar, m._label = wm, wmLabel, wmLine, info, bar, label
	end,
	OnDisable = function(m)
		if m._wmHolder then m._wmHolder:Destroy(); m._wmHolder = nil end
		if m._wm then m._wm:Destroy() end
		if m._info then m._info:Destroy() end
		m._wm, m._wmLabel, m._wmLine, m._info, m._bar, m._label = nil, nil, nil, nil, nil, nil
	end,
	OnRender = function(m, dt)
		if not m._info then return end
		local V = m.Values
		fpsAvg += (1 / math.max(dt, 1e-4) - fpsAvg) * 0.05
		-- the text is rebuilt 20 times a second instead of every frame; everything below uses the time since the last rebuild
		m._acc = (m._acc or 0) + dt
		if m._acc < 0.05 then return end
		dt, m._acc = m._acc, 0
		local main = V["Theme Accent"] and Accent() or V["Watermark Color"]
		local bg, tr = V["Background Color"], 1 - V["Background Opacity"]

		m._wm.Visible = V.Watermark
		m._wm.BackgroundColor3, m._wm.BackgroundTransparency = bg, tr
		m._wmLine.BackgroundColor3 = main
		m._wmLabel.Text = ("<font color=\"%s\">%s</font> <font color=\"rgb(150,150,165)\" size=\"14\">%s</font>"):format(Rgb(main), CLIENT, VERSION)

		local lines = {}
		if V.FPS then table.insert(lines, "FPS  " .. math.floor(fpsAvg)) end
		if V.Ping then table.insert(lines, "Ping " .. GetPing() .. "ms") end
		if V.Speed then
			local r = Root()
			if r then
				m._spd = (m._spd or 0) + (r.AssemblyLinearVelocity.Magnitude - (m._spd or 0)) * math.min(1, dt * 12)
				table.insert(lines, ("Speed %.1f"):format(m._spd))
			end
		end
		if V["Real Speed"] then
			local r = Root()
			if r then
				local pos = r.Position
				if m._lp and dt > 0 then
					local raw = (pos - m._lp).Magnitude / dt
					m._rs = (m._rs or 0) + (raw - (m._rs or 0)) * math.min(1, dt * 10)
				end
				m._lp = pos
				table.insert(lines, ("Real Speed %.1f"):format(m._rs or 0))
			end
		else
			m._lp = nil
		end
		if V.Coords then
			local r = Root()
			if r then
				local p = r.Position
				table.insert(lines, ("XYZ  %d, %d, %d"):format(math.floor(p.X), math.floor(p.Y), math.floor(p.Z)))
			end
		end
		m._info.Visible = #lines > 0
		m._info.BackgroundColor3, m._info.BackgroundTransparency = bg, tr
		m._bar.BackgroundColor3 = main
		m._label.TextSize = V["Text Size"]
		m._label.TextColor3 = V["Text Color"]
		m._label.Text = table.concat(lines, "\n")
	end }

-- a transparent pad laid over a HUD element: while the menu is open you can drag the element anywhere
function ui.DragPad(frame, title, onSave)
	local pad = New("TextButton", { Name = "ZenithDragPad", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 20 }, frame)
	pad.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then ui.BeginDrag(frame, i, onSave) end
	end)
	ui.AddHover(pad, function() return ui.HoverText(title, "Drag to move it while the menu is open.") end, pad)
	return pad
end

Module{ Name = "Keystrokes", Category = "Render", Desc = "Shows WASD, the mouse buttons and the space bar on screen, lighting up as you press them, with a clicks-per-second counter. Drag it where you want it while the menu is open.",
	Settings = {
		Slider("Size", 24, 64, 1, 34, "Size of each key in pixels."),
		Slider("Opacity", 0.1, 1, 0.05, 0.55, "How solid the keys are when not pressed."),
		Toggle("Show Mouse", true, "Shows the left and right mouse buttons."),
		Toggle("Show CPS", true, "Shows clicks per second on the mouse buttons."),
		Toggle("Show Space", true, "Shows the space bar."),
	},
	OnChanged = function(m, name) if m._build and name ~= "Show CPS" then m._build() end end,
	OnEnable = function(m)
		m._clicks = { {}, {} }
		local vp = Camera.ViewportSize
		if vp.X < 400 then vp = Vector2.new(1280, 720) end
		local holder = New("Frame", { Name = "ZenithKeystrokes", Position = m._pos or UDim2.fromOffset(16, math.floor(vp.Y * 0.5)), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 2 }, ui.Gui)
		m._holder = holder
		m._pad = ui.DragPad(holder, "Keystrokes", function() m._pos = holder.Position end)
		Hook(m, UIS.InputBegan, function(i)
			if ui.MenuOpen then return end
			local idx = (i.UserInputType == Enum.UserInputType.MouseButton1 and 1) or (i.UserInputType == Enum.UserInputType.MouseButton2 and 2) or nil
			if idx then local l = m._clicks[idx]; l[#l + 1] = os.clock() end
		end)
		function m._build()
			for _, k in ipairs(m._keys or {}) do k.f:Destroy() end
			local keys = {}
			m._keys = keys
			local V = m.Values
			local u, g = V.Size, 4
			local function key(id, code, x, y, w, h, text, ts)
				local f = New("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1 - V.Opacity, BorderSizePixel = 0 }, holder)
				New("UICorner", { CornerRadius = UDim.new(0, 5) }, f)
				local l = New("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT_B, TextSize = ts or math.max(10, math.floor(u * 0.42)), TextColor3 = WHITE, Text = text }, f)
				keys[#keys + 1] = { f = f, l = l, id = id, code = code, text = text, state = false }
			end
			local totalW = u * 3 + g * 2
			key("W", Enum.KeyCode.W, u + g, 0, u, u, "W")
			key("A", Enum.KeyCode.A, 0, u + g, u, u, "A")
			key("S", Enum.KeyCode.S, u + g, u + g, u, u, "S")
			key("D", Enum.KeyCode.D, 2 * (u + g), u + g, u, u, "D")
			local y = 2 * (u + g)
			if V["Show Mouse"] then
				local w = math.floor((totalW - g) / 2)
				local ts = math.max(9, math.floor(u * 0.32))
				key("M1", Enum.UserInputType.MouseButton1, 0, y, w, u, "LMB", ts)
				key("M2", Enum.UserInputType.MouseButton2, w + g, y, totalW - w - g, u, "RMB", ts)
				y += u + g
			end
			if V["Show Space"] then
				local h = math.floor(u * 0.6)
				key("Space", Enum.KeyCode.Space, 0, y, totalW, h, "SPACE", math.max(9, math.floor(u * 0.3)))
				y += h + g
			end
			holder.Size = UDim2.fromOffset(totalW, y - g)
		end
		m._build()
	end,
	OnDisable = function(m)
		if m._holder then m._holder:Destroy() end
		m._holder, m._pad, m._keys, m._build = nil, nil, nil, nil
	end,
	OnRender = function(m)
		if not m._holder then return end
		m._pad.Visible = ui.MenuOpen == true
		local V, now = m.Values, os.clock()
		for _, k in ipairs(m._keys) do
			local down
			if k.id == "M1" or k.id == "M2" then down = UIS:IsMouseButtonPressed(k.code) else down = UIS:IsKeyDown(k.code) end
			if down then
				k.f.BackgroundColor3, k.f.BackgroundTransparency = Accent(), 0.1
				k.state = true
			elseif k.state then
				k.f.BackgroundColor3, k.f.BackgroundTransparency = Color3.new(0, 0, 0), 1 - V.Opacity
				k.state = false
			end
			if k.id == "M1" or k.id == "M2" then
				local list = m._clicks[k.id == "M1" and 1 or 2]
				while list[1] and now - list[1] > 1 do table.remove(list, 1) end
				local txt = V["Show CPS"] and (k.text .. "\n" .. #list) or k.text
				if k.l.Text ~= txt then k.l.Text = txt end
			end
		end
	end }

Module{ Name = "Minimap", Category = "Render", Desc = "A small radar showing nearby players as dots, with you in the center. Drag it where you want it while the menu is open.",
	Settings = {
		Slider("Size", 100, 320, 5, 160, "Width and height of the minimap in pixels."),
		Slider("Range", 30, 1000, 10, 150, "How many studs from you reach the edge of the map."),
		Mode("Shape", { "Circle", "Square" }, "Circle", "The outline of the map."),
		Toggle("Rotate With Camera", true, "The top of the map is whatever way your camera looks. Turn it off to keep north at the top."),
		Mode("Color", ColorModes, "Accent", D_COLOR),
		Slider("Dot Size", 4, 14, 1, 7, "Size of each player dot in pixels."),
		Slider("Opacity", 0, 1, 0.05, 0.4, "How solid the map's background is."),
		Toggle("Edge Dots", true, "Players beyond the range are shown on the edge of the map instead of disappearing."),
		Toggle("Team Check", false, D_TEAM),
	},
	OnChanged = function(m, name)
		if m._make and (name == "Size" or name == "Shape" or name == "Opacity") then m._make() end
	end,
	OnEnable = function(m)
		function m._make()
			if m._map then m._map:Destroy() end
			m._dots = {}
			local V = m.Values
			local S = V.Size
			local pos = m._pos
			if not pos then
				local vp = Camera.ViewportSize
				if vp.X < 400 then vp = Vector2.new(1280, 720) end
				pos = UDim2.fromOffset(vp.X - S - 14, math.floor(vp.Y * 0.4))
			end
			local map = New("Frame", { Name = "ZenithMinimap", Position = pos, Size = UDim2.fromOffset(S, S), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1 - V.Opacity, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2 }, ui.Gui)
			New("UICorner", { CornerRadius = V.Shape == "Circle" and UDim.new(0.5, 0) or UDim.new(0, 6) }, map)
			local stroke = New("UIStroke", { Thickness = 1.5, Transparency = 0.3 }, map)
			Reg(stroke, "Color")
			-- faint guides: a ring at half range and a cross through the middle
			local ring = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0 }, map)
			New("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
			New("UIStroke", { Thickness = 1, Color = Color3.fromRGB(90, 90, 108), Transparency = 0.6 }, ring)
			New("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = Color3.fromRGB(90, 90, 108), BackgroundTransparency = 0.75, BorderSizePixel = 0 }, map)
			New("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(90, 90, 108), BackgroundTransparency = 0.75, BorderSizePixel = 0 }, map)
			m._north = New("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, Font = FONT_B, TextSize = 13, TextColor3 = C_LIGHT, Text = "N", ZIndex = 3 }, map)
			local me = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(7, 7), BorderSizePixel = 0, ZIndex = 4 }, map)
			New("UICorner", { CornerRadius = UDim.new(1, 0) }, me)
			Reg(me, "BackgroundColor3")
			m._head = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(2, 11), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 4 }, map)
			m._map = map
			m._pad = ui.DragPad(map, "Minimap", function() m._pos = map.Position end)
		end
		m._make()
	end,
	OnDisable = function(m)
		if m._map then m._map:Destroy() end
		m._map, m._pad, m._dots, m._north, m._head, m._make = nil, nil, nil, nil, nil, nil
	end,
	OnRender = function(m)
		local map = m._map
		local me = Root()
		if not map or not me then return end
		m._pad.Visible = ui.MenuOpen == true
		local V = m.Values
		local S, R = V.Size, V.Range
		local half = S / 2
		local square = V.Shape == "Square"
		local rotate = V["Rotate With Camera"]
		local cf = Camera.CFrame
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
		local rt = Vector3.new(-look.Z, 0, look.X)
		-- map x / y (screen axes, y down) for a world offset
		local function project(rel)
			if rotate then return rel:Dot(rt), -rel:Dot(look) end
			return rel.X, rel.Z
		end
		local dsz = V["Dot Size"]
		local reach = half - dsz / 2 - 2
		local used = {}
		local mp = me.Position
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and not (V["Team Check"] and ui.SameTeam(p)) then
				local ch = p.Character
				local root = ch and ch:FindFirstChild("HumanoidRootPart")
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					local px, py = project(root.Position - mp)
					local far = (square and math.max(math.abs(px), math.abs(py)) or math.sqrt(px * px + py * py))
					local show = far <= R
					if not show and V["Edge Dots"] and far > 0 then
						px, py = px * R / far, py * R / far
						show = true
					end
					if show then
						local dot = m._dots[p]
						if not dot or not dot.Parent then
							dot = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 3 }, map)
							New("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
							m._dots[p] = dot
						end
						dot.Size = UDim2.fromOffset(dsz, dsz)
						dot.Position = UDim2.fromOffset(half + px / R * reach, half + py / R * reach)
						dot.BackgroundColor3 = ColorFor(p, V.Color)
						dot.Visible = true
						used[p] = true
					end
				end
			end
		end
		for p, dot in pairs(m._dots) do
			if not used[p] then
				if p.Parent then dot.Visible = false else dot:Destroy(); m._dots[p] = nil end
			end
		end
		-- the line out of your dot shows which way you face (always up when the map rotates with the camera)
		local ang = rotate and 0 or math.atan2(look.X, -look.Z)
		m._head.Position = UDim2.fromOffset(half + math.sin(ang) * 6, half - math.cos(ang) * 6)
		m._head.Rotation = math.deg(ang)
		-- north marker rides the edge of the map
		local nx, ny = 0, -1
		if rotate then nx, ny = project(Vector3.new(0, 0, -1)) end
		if square then
			local mx = math.max(math.abs(nx), math.abs(ny))
			if mx > 0 then nx, ny = nx / mx, ny / mx end
		end
		m._north.Position = UDim2.fromOffset(half + nx * (half - 9), half + ny * (half - 9))
	end }

Module{ Name = "CamDistance", Category = "Render", Desc = "Removes the limit on how far you can zoom the camera in and out.",
	Settings = {
		Slider("Max Zoom", 20, 2000, 10, 500, "Farthest the camera can zoom out, in studs."),
		Slider("Min Zoom", 0, 20, 0.5, 0.5, "Closest the camera can zoom in. 0 allows first person."),
	},
	OnEnable = function(m) m._o = { LP.CameraMaxZoomDistance, LP.CameraMinZoomDistance } end,
	OnDisable = function(m) LP.CameraMaxZoomDistance, LP.CameraMinZoomDistance = ui.Def.MaxZoom or m._o[1], ui.Def.MinZoom or m._o[2] end,
	OnTick = function(m) LP.CameraMaxZoomDistance, LP.CameraMinZoomDistance = m.Values["Max Zoom"], m.Values["Min Zoom"] end }

Module{ Name = "Freecam", Category = "Render", Desc = "Detaches the camera so you can fly around and look without moving your character. WASD to move, Q and E for down and up, hold right mouse to look, Shift to go faster. On mobile use the stick, the UP and DOWN buttons and drag the screen to look.",
	Settings = {
		Slider("Speed", 5, 300, 1, 50, "How fast the camera flies. Hold Shift for 3x."),
		Toggle("Freeze Character", true, "Anchors your character in place while the camera is detached. Applies when you enable Freecam."),
	},
	OnEnable = function(m)
		local x, y = Camera.CFrame:ToOrientation()
		m._pitch, m._yaw, m._pos = x, y, Camera.CFrame.Position
		Camera.CameraType = Enum.CameraType.Scriptable
		local r = Root()
		m._anch = nil
		if r and m.Values["Freeze Character"] then m._anch = r.Anchored; r.Anchored = true end

		if UIS.TouchEnabled then
			m._tUp, m._tDn = ui.TouchBtn("UP", 1), ui.TouchBtn("DOWN", 0)
			-- drag any free spot on the screen to look around
			Hook(m, UIS.InputChanged, function(i, gp)
				if i.UserInputType == Enum.UserInputType.Touch and not gp and not ui.MenuOpen then
					m._yaw -= i.Delta.X * math.rad(0.3)
					m._pitch = math.clamp(m._pitch - i.Delta.Y * math.rad(0.3), -1.5, 1.5)
				end
			end)
		end
	end,
	OnDisable = function(m)
		ui.DropTouch(m._tUp); ui.DropTouch(m._tDn); m._tUp, m._tDn = nil, nil
		Camera.CameraType = Enum.CameraType.Custom
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		local r, h = Root(), Hum()
		if r and m._anch ~= nil then r.Anchored = m._anch end
		if h then Camera.CameraSubject = h end
	end,
	OnRender = function(m, dt)
		-- hold right mouse to look: the cursor is pinned in place and its movement turns the camera
		if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) and not ui.MenuOpen and not Typing() then
			UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			local d = UIS:GetMouseDelta()
			m._yaw -= d.X * math.rad(0.3)
			m._pitch = math.clamp(m._pitch - d.Y * math.rad(0.3), -1.5, 1.5)
			m._looking = true
		elseif m._looking then
			m._looking = false
			UIS.MouseBehavior = Enum.MouseBehavior.Default
		end
		local rot = CFrame.fromOrientation(m._pitch, m._yaw, 0)
		local dir = Vector3.zero
		if Down(Enum.KeyCode.W) then dir += rot.LookVector end
		if Down(Enum.KeyCode.S) then dir -= rot.LookVector end
		if Down(Enum.KeyCode.D) then dir += rot.RightVector end
		if Down(Enum.KeyCode.A) then dir -= rot.RightVector end
		if Down(Enum.KeyCode.E) then dir += Vector3.yAxis end
		if Down(Enum.KeyCode.Q) then dir -= Vector3.yAxis end
		local mv = ui.MoveVec()
		dir += rot.RightVector * mv.X + rot.LookVector * mv.Y
		if m._tUp and m._tUp.held then dir += Vector3.yAxis end
		if m._tDn and m._tDn.held then dir -= Vector3.yAxis end
		local sp = m.Values.Speed * (Down(Enum.KeyCode.LeftShift) and 3 or 1)
		if dir.Magnitude > 0 then m._pos += dir.Unit * sp * dt end
		Camera.CameraType = Enum.CameraType.Scriptable
		Camera.CFrame = CFrame.new(m._pos) * rot
	end }

----------------------------------------------------------------------
-- COMBAT (everything here only changes your own client)
----------------------------------------------------------------------
local FOVc
local AimState = { active = 0, locked = 0 }

-- where you are aiming on screen: the screen center while the mouse is locked, otherwise your cursor
local function CenterMode(follow)
	return follow == "Center" or (follow ~= "Mouse" and UIS.MouseBehavior == Enum.MouseBehavior.LockCenter)
end

-- where you are aiming on screen, in raw screen space. While the mouse is locked this is the engine's own
-- crosshair position, otherwise it is your cursor. "Center" forces the middle of the viewport.
local function AimPoint(follow)
	if follow == "Center" or ui.Phone then return Camera.ViewportSize / 2 end
	return UIS:GetMouseLocation()
end

-- center of the FOV circle: same as AimPoint, plus the optional Offset Y nudge (drawing and targeting only)
local function FovCenter()
	local f = FOVc.Values.Follow
	local c = AimPoint(f)
	if CenterMode(f) then c += Vector2.new(0, FOVc.Values["Offset Y"]) end
	return c
end

local function Held(mode)
	if mode == "Always" then return true end
	if UIS.TouchEnabled then
		-- no right mouse button on a phone: a shared AIM button stands in for it
		if not ui.AimBtn then ui.AimBtn = ui.TouchBtn("AIM", 4) end
		ui.AimBtn.btn.Visible = true
		if ui.AimBtn.held then return true end
	end
	local b = mode == "Hold Left Mouse" and Enum.UserInputType.MouseButton1 or Enum.UserInputType.MouseButton2
	return UIS:IsMouseButtonPressed(b)
end

local function AimSettings(list)
	table.insert(list, Mode("Aim Part", { "Head", "Torso" }, "Head", "Which part of the player to aim at."))
	table.insert(list, Mode("Priority", { "Crosshair", "Distance" }, "Crosshair", "Crosshair picks the player closest to where you aim. Distance picks the nearest player."))
	table.insert(list, Toggle("Use FOV", true, "Only targets players inside the FOV Circle. Turn it off to target anyone on screen."))
	table.insert(list, Toggle("Visible Check", true, "Ignores players hidden behind walls."))
	table.insert(list, Toggle("Team Check", true, D_TEAM))
	table.insert(list, Slider("Max Distance", 50, 2000, 50, 500, D_DIST))
	table.insert(list, Slider("Prediction", 0, 0.5, 0.01, 0, "Aims ahead of moving players by this many seconds."))
	return list
end

-- best player for an aim module right now, or nil. prefer = last target (kept a little longer so it doesn't flicker)
local function FindTarget(m, prefer)
	local V = m.Values
	local origin = Camera.CFrame.Position
	local center = FovCenter()
	local radius = FOVc.Values.Radius
	local best, bestScore
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and not (V["Team Check"] and ui.SameTeam(p)) then
			local ch = p.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local part = ch and (V["Aim Part"] == "Head" and ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart"))
			if hum and part and hum.Health > 0 then
				local dist = (part.Position - origin).Magnitude
				if dist <= V["Max Distance"] then
					local v = Camera:WorldToViewportPoint(part.Position)
					if v.Z > 0 then
						local sd = (Vector2.new(v.X, v.Y) - center).Magnitude
						if not V["Use FOV"] or sd <= radius then
							local clear = true
							if V["Visible Check"] then
								local rp = RayParams()
								rp.FilterDescendantsInstances = { LP.Character, ch }
								clear = workspace:Raycast(origin, part.Position - origin, rp) == nil
							end
							if clear then
								local score = V.Priority == "Distance" and dist or sd
								if p == prefer then score *= 0.6 end
								if not bestScore or score < bestScore then
									best, bestScore = { player = p, part = part }, score
								end
							end
						end
					end
				end
			end
		end
	end
	return best
end

local function TargetPos(t, pred)
	return t.part.Position + t.part.AssemblyLinearVelocity * pred
end

-- turns the camera toward pos by a fraction (alpha) of the remaining angle, capped at maxStep radians
local function AimCamera(pos, alpha, maxStep)
	local camCF = Camera.CFrame
	local from = camCF.Position
	local want = pos - from
	if want.Magnitude < 0.01 then return end
	want = want.Unit
	local c = AimPoint(FOVc.Values.Follow)
	local cur = Camera:ViewportPointToRay(c.X, c.Y).Direction
	local ang = math.acos(math.clamp(cur:Dot(want), -1, 1))
	if ang < 0.0005 then return end
	local axis = cur:Cross(want)
	if axis.Magnitude < 1e-6 then return end
	local step = ang * alpha
	if maxStep then step = math.min(step, maxStep) end
	Camera.CFrame = CFrame.new(from) * CFrame.fromAxisAngle(axis.Unit, step) * camCF.Rotation
end

-- hitbox visualizer -------------------------------------------------
do
local VizObjs = {}
local function VizClear() for _, a in pairs(VizObjs) do a:Destroy() end table.clear(VizObjs) end
Module{ Name = "Hitbox Visualizer", Category = "Combat", Desc = "Draws a box around each player's real hitbox so you can see how big it is.",
	Settings = {
		Mode("Parts", { "Root", "Head", "Both", "Full Body" }, "Root", "Which parts of each player get a box."),
		Mode("Color", ColorModes, "Red", D_COLOR),
		Slider("Transparency", 0, 1, 0.05, 0.6, "How see-through the boxes are."),
		Toggle("Through Walls", true, "Shows the boxes even when the player is behind something."),
		Toggle("Team Check", false, D_TEAM),
		Slider("Max Distance", 100, 5000, 50, 1000, D_DIST),
	},
	OnDisable = VizClear,
	OnRender = function(m)
		local V, wanted = m.Values, {}
		for _, p in ipairs(Players:GetPlayers()) do
			local ch = p ~= LP and p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root and Pass(m, p, root) then
				local list, mode = {}, V.Parts
				if mode == "Root" or mode == "Both" then table.insert(list, root) end
				if mode == "Head" or mode == "Both" then
					local h = ch:FindFirstChild("Head")
					if h then table.insert(list, h) end
				end
				if mode == "Full Body" then
					for _, o in ipairs(ch:GetChildren()) do if o:IsA("BasePart") then table.insert(list, o) end end
				end
				local col = ColorFor(p, V.Color)
				for _, part in ipairs(list) do
					wanted[part] = true
					local a = VizObjs[part]
					if not a or a.Parent ~= part then
						if a then a:Destroy() end
						a = New("BoxHandleAdornment", { Name = "ZenithHitbox", Adornee = part }, part)
						VizObjs[part] = a
					end
					a.Size, a.Color3, a.Transparency = part.Size, col, V.Transparency
					a.AlwaysOnTop, a.ZIndex = V["Through Walls"], 1
				end
			end
		end
		for part, a in pairs(VizObjs) do
			if not wanted[part] then a:Destroy(); VizObjs[part] = nil end
		end
	end }
end

-- hitbox expander ---------------------------------------------------
do
local HB = {}
local function HBRestorePart(part)
	local o = HB[part]
	if o and part.Parent then
		part.Size, part.Transparency, part.CanCollide, part.Massless = o.Size, o.Transparency, o.CanCollide, o.Massless
	end
	HB[part] = nil
end
local function HBRestoreAll() for part in pairs(HB) do HBRestorePart(part) end end
Module{ Name = "Hitbox Expander", Category = "Combat", Desc = "Makes other players' hitboxes bigger on your client so they are easier to hit. The bigger box is not drawn; use Hitbox Visualizer to see it. In Head mode the head itself grows, so Root is the invisible option.",
	Settings = {
		Mode("Part", { "Root", "Head" }, "Root", "Which part of each player gets enlarged."),
		Slider("Size", 2, 40, 0.5, 8, "Width, height and depth of the enlarged hitbox in studs."),
		Toggle("Team Check", true, D_TEAM),
	},
	OnDisable = function(m) m._part = nil; HBRestoreAll() end,
	OnTick = function(m)
		local V, wanted = m.Values, {}
		if m._part ~= V.Part then HBRestoreAll(); m._part = V.Part end
		for _, p in ipairs(Players:GetPlayers()) do
			local ch = p ~= LP and p.Character
			if ch and not (V["Team Check"] and ui.SameTeam(p)) then
				local hum = ch:FindFirstChildOfClass("Humanoid")
				local part = ch:FindFirstChild(V.Part == "Head" and "Head" or "HumanoidRootPart")
				if part and hum and hum.Health > 0 then
					wanted[part] = true
					if not HB[part] then
						HB[part] = { Size = part.Size, Transparency = part.Transparency, CanCollide = part.CanCollide, Massless = part.Massless }
					end
					part.Size = Vector3.new(V.Size, V.Size, V.Size)
					part.CanCollide = false
					part.Massless = true
				end
			end
		end
		for part in pairs(HB) do
			if not wanted[part] then HBRestorePart(part) end
		end
	end }
end

-- fov circle --------------------------------------------------------
FOVc = Module{ Name = "FOV Circle", Category = "Combat", Desc = "Draws a circle on screen. Aim Assist and Aimbot only target players inside it.",
	Settings = {
		Slider("Radius", 20, 600, 5, 140, "Size of the circle in pixels. The aim modules use this as their targeting area."),
		Mode("Follow", { "Auto", "Center", "Mouse" }, "Auto", "Auto sits on your cursor, or the screen center while your mouse is locked."),
		Slider("Offset Y", -150, 150, 1, 0, "Moves the circle up or down in pixels if it does not line up with your crosshair. Only used when the circle sits on the screen center."),
		Slider("Thickness", 1, 6, 0.5, 1.5, "Line thickness in pixels."),
		Mode("Color", { "Accent", "White", "Red" }, "Accent", "Color of the circle."),
		Toggle("Filled", false, "Tints the inside of the circle."),
		Toggle("Highlight On Target", true, "Turns the circle red while an aim module has a target."),
		Toggle("Only When Aiming", false, "Hides the circle until an aim module is actually active."),
	},
	OnEnable = function(m)
		m._circle = New("Frame", { Name = "FOVCircle", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2 }, ui.Gui)
		New("UICorner", { CornerRadius = UDim.new(0.5, 0) }, m._circle)
		m._stroke = New("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, m._circle)
	end,
	OnDisable = function(m)
		if m._circle then m._circle:Destroy() end
		m._circle, m._stroke = nil, nil
	end,
	OnRender = function(m)
		local c, V = m._circle, m.Values
		if not c then return end
		c.Visible = not V["Only When Aiming"] or tick() - AimState.active < 0.15
		local center, r = FovCenter(), V.Radius
		c.Position = UDim2.fromOffset(center.X, center.Y)
		c.Size = UDim2.fromOffset(r * 2, r * 2)
		c.BackgroundTransparency = V.Filled and 0.88 or 1
		local col
		if V["Highlight On Target"] and tick() - AimState.locked < 0.15 then col = Color3.fromRGB(255, 70, 80)
		elseif V.Color == "White" then col = WHITE
		elseif V.Color == "Red" then col = Color3.fromRGB(255, 60, 60)
		else col = Accent() end
		c.BackgroundColor3, m._stroke.Color, m._stroke.Thickness = col, col, V.Thickness
	end }

-- aim assist --------------------------------------------------------
Module{ Name = "Aim Assist", Category = "Combat", Desc = "Gently pulls your camera toward players near your aim. You can still overpower it with your mouse.",
	Settings = AimSettings({
		Mode("Activate", { "Always", "Hold Right Mouse", "Hold Left Mouse" }, "Always", "When the pull is active."),
		Slider("Pull Speed", 5, 240, 5, 45, "Most degrees per second the camera is pulled. Lower is subtler."),
	}),
	OnDisable = function(m) m._cur = nil end,
	OnRender = function(m, dt)
		if ui.MenuOpen or Typing() or not Held(m.Values.Activate) then m._cur = nil return end
		AimState.active = tick()
		local t = FindTarget(m, m._cur)
		m._cur = t and t.player
		if not t then return end
		AimState.locked = tick()
		AimCamera(TargetPos(t, m.Values.Prediction), 1, math.rad(m.Values["Pull Speed"]) * dt)
	end }

-- aimbot ------------------------------------------------------------
Module{ Name = "Aimbot", Category = "Combat", Desc = "Locks your camera onto the nearest player.",
	Settings = AimSettings({
		Mode("Activate", { "Always", "Hold Right Mouse", "Hold Left Mouse" }, "Hold Right Mouse", "When the lock is active."),
		Slider("Smoothness", 0, 20, 1, 3, "How slowly the camera turns onto the target. 0 snaps instantly."),
	}),
	OnDisable = function(m) m._cur = nil end,
	OnRender = function(m, dt)
		if ui.MenuOpen or Typing() or not Held(m.Values.Activate) then m._cur = nil return end
		AimState.active = tick()
		local t = FindTarget(m, m._cur)
		m._cur = t and t.player
		if not t then return end
		AimState.locked = tick()
		local sm = m.Values.Smoothness
		AimCamera(TargetPos(t, m.Values.Prediction), sm == 0 and 1 or 1 - math.exp(-(30 / sm) * dt))
	end }

-- triggerbot --------------------------------------------------------
-- simulated left click: used by the Autoclicker and the Triggerbot
function ui.Click()
	if ui.MenuOpen then return end
	local touchOnly = UIS.TouchEnabled and not UIS.MouseEnabled
	local ch = LP.Character
	local tool = ch and ch:FindFirstChildOfClass("Tool")
	-- on a phone a held tool is used directly, since there is no cursor to click with
	if touchOnly and tool then tool:Activate() return end
	if ui.VIM == nil then
		local ok, v = pcall(function() return game:GetService("VirtualInputManager") end)
		ui.VIM = ok and v or false
	end
	local pos = touchOnly and Camera.ViewportSize / 2 or UIS:GetMouseLocation()
	if ui.VIM then
		local ok = pcall(function()
			ui.VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
			ui.VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
		end)
		if ok then return end
	end
	if type(mouse1click) == "function" then pcall(mouse1click) return end
	if tool then tool:Activate() end
end

Module{ Name = "Autoclicker", Category = "Combat", Desc = "Clicks left mouse button over and over while you hold right click. On mobile, hold the on-screen CLICK button.",
	Settings = {
		Slider("CPS", 1, 30, 1, 10, "Clicks per second."),
		Mode("Activate", { "Hold Right Click", "Always" }, "Hold Right Click", "Hold Right Click clicks only while you hold the right mouse button or the mobile button. Always clicks the whole time it is on."),
		Toggle("Mobile Button", true, "Shows a CLICK button on touch devices. Hold it to autoclick."),
	},
	OnEnable = function(m)
		m._acc = 0
		if UIS.TouchEnabled and m.Values["Mobile Button"] then m._tc = ui.TouchBtn("CLICK", 2) end
	end,
	OnDisable = function(m)
		ui.DropTouch(m._tc); m._tc = nil
	end,
	OnTick = function(m, dt)
		local V = m.Values
		local active = V.Activate == "Always" or (m._tc ~= nil and m._tc.held) or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		if not active or ui.MenuOpen or Typing() then m._acc = 0 return end
		m._acc += dt * V.CPS
		local n = 0
		while m._acc >= 1 and n < 5 do
			ui.Click()
			m._acc -= 1
			n += 1
		end
		if m._acc > 5 then m._acc = 0 end
	end }

Module{ Name = "Triggerbot", Category = "Combat", Desc = "Automatically uses your tool or clicks while your aim is over a player.",
	Settings = {
		Mode("Action", { "Use Tool", "Left Click" }, "Use Tool", "Use Tool activates your equipped tool. Left Click simulates a left mouse click, so it works without a tool."),
		Slider("Delay", 0, 500, 10, 60, "Milliseconds your aim must stay on a player before it fires."),
		Slider("Cooldown", 50, 1000, 10, 150, "Minimum milliseconds between tool uses. Only used by Use Tool."),
		Slider("Click CPS", 1, 30, 1, 10, "Clicks per second while aiming at a player. Only used by Left Click."),
		Slider("Max Distance", 20, 2000, 10, 300, D_DIST),
		Toggle("Team Check", true, D_TEAM),
	},
	OnDisable = function(m) m._since = nil end,
	OnTick = function(m)
		local V = m.Values
		local ch = LP.Character
		local tool = ch and ch:FindFirstChildOfClass("Tool")
		local clicking = V.Action == "Left Click"
		if ui.MenuOpen or Typing() or (not clicking and not tool) then m._since = nil return end
		local c = AimPoint("Auto")
		local ray = Camera:ViewportPointToRay(c.X, c.Y)
		local hit = workspace:Raycast(ray.Origin, ray.Direction * V["Max Distance"], RayParams())
		local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
		local p = model and Players:GetPlayerFromCharacter(model)
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if p and p ~= LP and hum and hum.Health > 0 and not (V["Team Check"] and ui.SameTeam(p)) then
			m._since = m._since or tick()
			local gap = clicking and 1000 / V["Click CPS"] or V.Cooldown
			if (tick() - m._since) * 1000 >= V.Delay and (tick() - (m._last or 0)) * 1000 >= gap then
				m._last = tick()
				if clicking then ui.Click() else tool:Activate() end
			end
		else
			m._since = nil
		end
	end }

----------------------------------------------------------------------
-- UTILITY
----------------------------------------------------------------------
do
Module{ Name = "ClickTP", Category = "Utility", Desc = "Teleports you to wherever you click in the world.",
	Settings = { Mode("Mode", { "Ctrl+Click", "Click" }, "Ctrl+Click", "Ctrl+Click needs Left Ctrl held while clicking. Click teleports on every single click.") },
	OnEnable = function(m)
		Hook(m, UIS.InputBegan, function(i, gp)
			if gp or ui.MenuOpen or i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			if m.Values.Mode == "Ctrl+Click" and not UIS:IsKeyDown(Enum.KeyCode.LeftControl) then return end
			local r = Root(); if r then r.CFrame = CFrame.new(Mouse.Hit.Position + Vector3.new(0, 3, 0)) end
		end)
	end }

Module{ Name = "TP To Player", Category = "Utility", Desc = "Teleports you right next to the selected player.",
	Settings = { Mode("Target", PlayerNames, nil, D_TARGET) },
	Action = function(m)
		local p = Target(m)
		local tr, r = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart"), Root()
		if tr and r then r.CFrame = tr.CFrame * CFrame.new(0, 0, 3); ui.Notify("Teleported to " .. p.Name, true)
		else ui.Notify("No valid target", false) end
	end }

Module{ Name = "Follow", Category = "Utility", Desc = "Makes your character walk toward the selected player and keep following them.",
	Settings = {
		Mode("Target", PlayerNames, nil, D_TARGET),
		Slider("Distance", 3, 40, 1, 6, "How close to get before you stop walking, in studs."),
	},
	OnDisable = function() local h, r = Hum(), Root(); if h and r then h:MoveTo(r.Position) end end,
	OnTick = function(m)
		local p = Target(m)
		local tr = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local h, r = Hum(), Root()
		if tr and h and r and (tr.Position - r.Position).Magnitude > m.Values.Distance then h:MoveTo(tr.Position) end
	end }

Module{ Name = "Spectate", Category = "Utility", Desc = "Watch the game through another player's camera. Disable it to return to yourself.",
	Settings = { Mode("Target", PlayerNames, nil, D_TARGET) },
	OnDisable = function() local h = Hum(); if h then Camera.CameraSubject = h end end,
	OnRender = function(m)
		local p = Target(m)
		local h = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if h then Camera.CameraSubject = h end
	end }

-- Waypoints: 10 slots per game, kept in their own file (not part of any config). Each game has its own set.
ui.WP = { file = ui.Dir .. "/Waypoints.json", names = { ui.Dir .. "/Waypoints.json", ui.Dir .. "/ZenithWaypoints.json" } }
function ui.WP.Key() return tostring(game.GameId ~= 0 and game.GameId or game.PlaceId) end
function ui.WP.Read()
	if not ui.CanFS then return {} end
	local ok, d = pcall(function() return game:GetService("HttpService"):JSONDecode(readfile(ui.FindFile(ui.WP.names) or ui.WP.file)) end)
	return (ok and type(d) == "table") and d or {}
end
function ui.WP.Slots()
	if ui.CanFS == nil then return {} end -- files are not set up yet while modules are still being defined
	if not ui.WP.cache then ui.WP.cache = ui.WP.Read()[ui.WP.Key()] or {} end
	return ui.WP.cache
end
function ui.WP.Write()
	if not ui.CanFS then ui.Notify("Waypoints need an executor with file functions to be saved", false) return end
	local all = ui.WP.Read()
	all[ui.WP.Key()] = ui.WP.cache
	ui.WriteFile(ui.WP.file, game:GetService("HttpService"):JSONEncode(all))
end
function ui.WP.Label(i)
	local w = ui.WP.Slots()[tostring(i)]
	return i .. ": " .. (w and w.name or "empty")
end
function ui.WP.Labels()
	local t = {}
	for i = 1, 10 do t[i] = ui.WP.Label(i) end
	return t
end
function ui.WP.Sel(m)
	return tonumber(tostring(m.Values.Slot):match("^(%d+)")) or 1
end
function ui.WP.Refresh(m)
	m.Values.Slot = ui.WP.Label(ui.WP.Sel(m))
	Repaint(m)
end
----------------------------------------------------------------------
-- Chat Commands: type ;fly / ;unfly (or /e ;fly to keep it out of chat). Every module in the client gets a command
-- automatically, so nothing here is hand-picked: ;<module> turns it on, ;un<module> turns it off, ;toggle <module>
-- flips it, ;<module> <number> sets its first slider, ;set <module> <setting> <value> sets anything.
----------------------------------------------------------------------
local function CmdKey(s) return (tostring(s):lower():gsub("[^%w]", "")) end

-- find a module from what was typed: exact name first, then a prefix that only one module has
-- short names people actually type (vfly for VehicleFly and so on)
ui.Alias = {
	vfly = "vehiclefly", vehfly = "vehiclefly", carfly = "vehiclefly", cfly = "vehiclefly", flyvehicle = "vehiclefly",
	ij = "infinitejump", infjump = "infinitejump", multijump = "infinitejump", hj = "highjump", superjump = "highjump",
	nc = "noclip", clip = "noclip", ghost = "noclip", walkthrough = "noclip", sp = "speed", speedhack = "speed", sh = "speed", run = "speed",
	esp = "chams", wallhack = "chams", wh = "chams", fb = "fullbright", bright = "fullbright", light = "fullbright",
	hb = "hitboxexpander", hitbox = "hitboxexpander", jesus = "jesus", waterwalk = "jesus", aw = "airwalk", fc = "freecam",
	spin = "spinbot", tk = "telekinesis", tkinesis = "telekinesis", hop = "serverhop", shop = "serverhop", ctp = "clicktp", clicktele = "clicktp",
	autoclick = "autoclicker", clicker = "autoclicker", tbot = "triggerbot", aim = "aimbot", assist = "aimassist", lag = "fakelag",
	vel = "velocity", vmod = "vehiclemodifier", vehiclemod = "vehiclemodifier", mag = "partmagnet", blast = "partblast", fps = "fpsunlocker", unlockfps = "fpsunlocker",
	perf = "highperformancemode", lowgfx = "highperformancemode", keys = "keystrokes", map = "minimap", zoom = "camdistance",
	time = "timechanger", wp = "waypoints", lookup = "playerlookup", games = "gameteleporter", gamelist = "gameteleporter",
	explorer = "zenithexplorer", spy = "remotespy", rspy = "remotespy", remotes = "remotespy", exec = "zenithexecutor", executor = "zenithexecutor",
	macro = "macros", afk = "antiafk", spawn = "tptospawn", tpspawn = "tptospawn", tpplayer = "tptoplayer", tpto = "tptoplayer",
	antivoid = "antivoid", float = "airwalk", glide = "glide", climb = "freeclimb", wallclimb = "spider", walljump = "spider",
	slide = "dash", bunny = "bhop", bunnyhop = "bhop", jet = "jetpack", antipartfling = "antipartfling", panic = "panic",
}
-- find a module from what was typed: an alias, the exact name, a prefix only one module has, then letters in order
function ui.FindModule(q)
	q = CmdKey(q)
	if q == "" then return nil end
	local al = ui.Alias[q]
	for _, m in ipairs(Modules) do
		if CmdKey(m.Name) == q then return m end
	end
	if al then
		for _, m in ipairs(Modules) do if CmdKey(m.Name) == al then return m end end
	end
	local pre
	for _, m in ipairs(Modules) do
		local k = CmdKey(m.Name)
		if k:sub(1, #q) == q then
			if pre == nil then pre = m else pre = false end
		end
	end
	if pre then return pre end
	if pre == nil and #q >= 3 then
		-- "vfly" is v, f, l, y in order inside "vehiclefly"; only used when exactly one module fits
		local found
		for _, m in ipairs(Modules) do
			local k = CmdKey(m.Name)
			if k:sub(1, 1) == q:sub(1, 1) then
				local pos, ok = 1, true
				for c in q:gmatch(".") do
					local at = k:find(c, pos, true)
					if not at then ok = false break end
					pos = at + 1
				end
				if ok then
					if found == nil then found = m else found = false break end
				end
			end
		end
		if found then return found end
		-- a word from the middle of a name (spawn finds TP To Spawn)
		local mid
		for _, m in ipairs(Modules) do
			if CmdKey(m.Name):find(q, 1, true) then
				if mid == nil then mid = m else mid = false break end
			end
		end
		if mid then return mid end
	end
	return nil
end

ui.CmdHooks = {}
-- PLAYER SELECTORS. ui.FindPlayers("...") returns every player the text means.
--   me  all  others  random  random3  nearest  farthest  friends  nonfriends  team  enemies  alive  dead
--   %teamname, part of a name or display name, several joined with +, and !something to leave people out
ui.Friend = {}
function ui.IsFriend(p)
	if ui.Friend[p.UserId] == nil then
		local ok, yes = pcall(LP.IsFriendsWith, LP, p.UserId)
		if not ok then return false end
		ui.Friend[p.UserId] = yes == true
	end
	return ui.Friend[p.UserId]
end
local function selectOne(q)
	local all = Players:GetPlayers()
	local others = {}
	for _, p in ipairs(all) do if p ~= LP then others[#others + 1] = p end end
	local function where(fn)
		local out = {}
		for _, p in ipairs(others) do if fn(p) then out[#out + 1] = p end end
		return out
	end
	local function alive(p)
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		return h ~= nil and h.Health > 0
	end
	local function byDistance(far)
		local r, list = Root(), {}
		if not r then return {} end
		for _, p in ipairs(others) do
			local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if tr then list[#list + 1] = { p, (tr.Position - r.Position).Magnitude } end
		end
		table.sort(list, function(a, b) if far then return a[2] > b[2] end return a[2] < b[2] end)
		return list[1] and { list[1][1] } or {}
	end

	if q == "me" or q == "self" then return { LP } end
	if q == "all" or q == "everyone" then return all end
	if q == "others" then return others end
	local count = q:match("^random(%d*)$")
	if count then
		local pool, out = table.clone(others), {}
		for _ = 1, math.min(tonumber(count) or 1, #pool) do out[#out + 1] = table.remove(pool, math.random(1, #pool)) end
		return out
	end
	if q == "nearest" or q == "closest" then return byDistance(false) end
	if q == "farthest" or q == "furthest" then return byDistance(true) end
	if q == "friends" then return where(ui.IsFriend) end
	if q == "nonfriends" then return where(function(p) return not ui.IsFriend(p) end) end
	if q == "team" then return where(function(p) return LP.Team ~= nil and p.Team == LP.Team end) end
	if q == "enemies" or q == "nonteam" then return where(function(p) return LP.Team == nil or p.Team ~= LP.Team end) end
	if q == "alive" then return where(alive) end
	if q == "dead" then return where(function(p) return not alive(p) end) end
	if q:sub(1, 1) == "%" then
		local t = q:sub(2)
		if t == "" then return {} end
		return where(function(p) return p.Team ~= nil and p.Team.Name:lower():sub(1, #t) == t end)
	end

	-- a name: exact, then the start, then anywhere inside
	local squash = q:gsub("[%s_%-]", "")
	local start, inside
	for _, p in ipairs(all) do
		local n, d = p.Name:lower(), p.DisplayName:lower()
		if n == q or d == q then return { p } end
		if p ~= LP then
			if not start and (n:sub(1, #q) == q or d:sub(1, #q) == q) then start = p end
			if not inside and (n:find(q, 1, true) or d:find(q, 1, true) or (squash ~= "" and (n:gsub("[%s_%-]", ""):find(squash, 1, true) or d:gsub("[%s_%-]", ""):find(squash, 1, true)))) then inside = p end
		end
	end
	local hit = start or inside
	return hit and { hit } or {}
end
function ui.FindPlayers(q)
	q = tostring(q or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	local out, seen, without, anyAdd = {}, {}, {}, false
	for piece in q:gmatch("[^%+]+") do
		local leave = piece:sub(1, 1) == "!"
		piece = piece:gsub("^!", ""):gsub("^@", "")
		if piece ~= "" then
			if leave then
				for _, p in ipairs(selectOne(piece)) do without[p] = true end
			else
				anyAdd = true
				for _, p in ipairs(selectOne(piece)) do
					if not seen[p] then seen[p] = true; out[#out + 1] = p end
				end
			end
		end
	end
	-- "!bob" on its own means everyone else but bob
	if not anyAdd and next(without) then out = selectOne("others") end
	local kept = {}
	for _, p in ipairs(out) do if not without[p] then kept[#kept + 1] = p end end
	return kept
end
function ui.FindPlayer(q) return ui.FindPlayers(q)[1] end

-- sets one setting of one module from text. Returns ok, message
function ui.SetSetting(m, sname, raw)
	local st
	for _, s in ipairs(m.Settings or {}) do
		if s.Type ~= "Header" and s.Name and CmdKey(s.Name) == CmdKey(sname) then st = s break end
	end
	if not st then return false, m.Name .. " has no setting called " .. tostring(sname) end
	raw = tostring(raw or "")
	local v
	if st.Type == "Slider" then
		v = tonumber(raw)
		if not v then return false, st.Name .. " needs a number" end
		local hi = math.max(st.Max, (ui.HighMax and ui.HighMax[m.Name .. "." .. st.Name]) or st.Max)
		v = math.clamp(v, st.Min, hi)
		if st.Step and st.Step > 0 then v = math.floor(v / st.Step + 0.5) * st.Step end
		v = math.floor(v * 10000 + 0.5) / 10000
	elseif st.Type == "Toggle" then
		local r = raw:lower()
		if r == "on" or r == "true" or r == "1" or r == "yes" then v = true
		elseif r == "off" or r == "false" or r == "0" or r == "no" then v = false
		else return false, st.Name .. ": use on or off" end
	elseif st.Type == "Mode" then
		local o = type(st.Options) == "function" and st.Options() or st.Options
		for _, opt in ipairs(o) do
			if CmdKey(opt) == CmdKey(raw) then v = opt break end
		end
		if v == nil then return false, st.Name .. " options: " .. table.concat(o, ", ") end
	elseif st.Type == "Text" then
		v = raw
	else
		return false, st.Name .. " can't be set from chat"
	end
	m.Values[st.Name] = v
	if m.OnChanged then Safe(m.OnChanged, m, st.Name) end
	Safe(Repaint, m)
	return true, m.Name .. " " .. st.Name .. " = " .. tostring(v)
end

ui.Cmds = {}
local Cmds = ui.Cmds
local function Say(text, good) ui.Notify(text, good) end
local function Cmd(names, usage, desc, fn)
	local c = { usage = usage, desc = desc, fn = fn }
	for n in names:gmatch("%S+") do Cmds[n] = c end
	c.name = names:match("%S+")
end

Cmd("goto to tp", "goto <player>", "Teleports you to a player.", function(a)
	local p = ui.FindPlayer(a[1])
	if not p then return Say("No player matches '" .. tostring(a[1]) .. "'", false) end
	local r, tr = Root(), p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if r and tr then
		r.CFrame = tr.CFrame * CFrame.new(0, 0, 3)
		Say("Teleported to " .. p.DisplayName)
	end
end)
-- stops every way of watching someone else (the Spectate module and Player Lookup both re-apply
-- their target each frame, so just resetting the camera isn't enough)
function ui.StopViewing()
	local sm = ui.FindModule("spectate")
	if sm then SetEnabled(sm, false) end
	local PL = ui.PL
	if PL then
		PL.spectating = nil
		if PL.win and PL.sel and PL.acts and PL.acts.Parent then Safe(PL.Actions, PL.sel) end
	end
	local h = Hum()
	if h then Camera.CameraSubject = h end
end
function ui.ViewPlayer(q)
	if not q then return Say("Usage: view <player>  (view me or unview to stop)", false) end
	local p = q:lower() == "off" and LP or ui.FindPlayer(q)
	if not p then return Say("No player matches '" .. q .. "'", false) end
	ui.StopViewing()
	if p == LP then return Say("Camera back on you") end
	local sm = ui.FindModule("spectate")
	if not sm then return end
	sm.Values.Target = p.Name
	Safe(Repaint, sm)
	SetEnabled(sm, true)
	Say("Viewing " .. p.DisplayName)
end
ui.CmdHooks.view = function(words) ui.ViewPlayer(words[1]) return true end
ui.CmdHooks.spec = ui.CmdHooks.view
ui.CmdHooks.spectate = ui.CmdHooks.view
Cmd("view spec", "view <player>", "Watches a player through the camera.", function(a) ui.ViewPlayer(a[1]) end)
Cmd("unview unspec unspectate", "unview", "Puts the camera back on your character.", function()
	ui.StopViewing()
	Say("Camera reset")
end)
Cmd("unfollow", "unfollow", "Stops following.", function()
	local fm = ui.FindModule("follow")
	if fm then SetEnabled(fm, false) end
	local PL = ui.PL
	if PL then
		PL.following = nil
		if PL.win and PL.sel and PL.acts and PL.acts.Parent then Safe(PL.Actions, PL.sel) end
	end
	local h, r = Hum(), Root()
	if h and r then h:MoveTo(r.Position) end
	Say("Stopped following")
end)
Cmd("unfling", "unfling", "Stops all flinging.", function()
	local fm = ui.FindModule("fling")
	if fm then SetEnabled(fm, false) end
	local PL = ui.PL
	if PL then
		PL.stickyFling = nil
		PL.abort = true
		PL.queueRun = (PL.queueRun or 0) + 1
		if PL.win and PL.sel and PL.acts and PL.acts.Parent then Safe(PL.Actions, PL.sel) end
	end
	Say("Stopped flinging")
end)
do
-- remembers what a value was before a command first changed it, so the un- form can put it back
ui.Before = {}
local function Keep(key, value) if ui.Before[key] == nil then ui.Before[key] = value end end
local function Unset(names, usage, key, label, apply)
	Cmd(names, usage, "Puts your " .. label .. " back.", function()
		local v = ui.Before[key]
		if v == nil then return Say(label .. " hasn't been changed", false) end
		if pcall(apply, v) then ui.Before[key] = nil; Say(label .. " back to " .. tostring(v)) end
	end)
end
Unset("unws unwalkspeed", "unws", "ws", "WalkSpeed", function(v) Hum().WalkSpeed = v end)
Unset("unjp unjumppower", "unjp", "jp", "JumpPower", function(v) Hum().JumpPower = v end)
Unset("unhh unhipheight", "unhipheight", "hh", "HipHeight", function(v) Hum().HipHeight = v end)
Unset("unfov", "unfov", "fov", "FOV", function(v) Camera.FieldOfView = v end)
Cmd("ws walkspeed", "ws <number>", "Sets your WalkSpeed.", function(a)
	local h, n = Hum(), tonumber(a[1])
	if h and n then Keep("ws", h.WalkSpeed); h.WalkSpeed = n; Say("WalkSpeed " .. n) else Say("Usage: ws <number>", false) end
end)
Cmd("jp jumppower", "jp <number>", "Sets your JumpPower.", function(a)
	local h, n = Hum(), tonumber(a[1])
	if h and n then Keep("jp", h.JumpPower); h.UseJumpPower = true; h.JumpPower = n; Say("JumpPower " .. n) else Say("Usage: jp <number>", false) end
end)
Cmd("hipheight hh", "hipheight <number>", "Sets your HipHeight.", function(a)
	local h, n = Hum(), tonumber(a[1])
	if h and n then Keep("hh", h.HipHeight); h.HipHeight = n; Say("HipHeight " .. n) else Say("Usage: hipheight <number>", false) end
end)
Cmd("fov", "fov <number>", "Sets your field of view.", function(a)
	local n = tonumber(a[1])
	if n then Keep("fov", Camera.FieldOfView); Camera.FieldOfView = math.clamp(n, 1, 120); Say("FOV " .. Camera.FieldOfView) else Say("Usage: fov <number>", false) end
end)
end
Cmd("unsit stand", "unsit", "Stands you up, out of a seat too.", function()
	local sm = ui.FindModule("sit")
	if sm then SetEnabled(sm, false) end
	ui.StandUp()
end)
Cmd("reset die", "reset", "Resets your character.", function() local h = Hum() if h then h.Health = 0 end end)
Cmd("refresh re", "refresh", "Respawns you and puts you back where you were.", function()
	local r, h = Root(), Hum()
	if not (r and h) then return end
	local cf = r.CFrame
	h.Health = 0
	task.spawn(function()
		local c = LP.CharacterAdded:Wait()
		local nr = c:WaitForChild("HumanoidRootPart", 5)
		if nr then task.wait(0.15); nr.CFrame = cf end
	end)
end)
Cmd("rejoin rj", "rejoin", "Rejoins this server.", function()
	Say("Rejoining...")
	local TP = game:GetService("TeleportService")
	if #Players:GetPlayers() <= 1 then LP:Kick("\nRejoining...") task.wait() TP:Teleport(game.PlaceId, LP)
	else TP:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end
end)
Cmd("toggle t", "toggle <module>", "Flips a module on or off.", function(a)
	local m = ui.FindModule(a[1])
	if not m then return Say("No module matches '" .. tostring(a[1]) .. "'", false) end
	if m.Passive then return Say(m.Name .. " has no on/off", false) end
	ToggleModule(m)
end)
Cmd("set", "set <module> <setting> <value>", "Changes any setting of any module.", function(a)
	local m = ui.FindModule(a[1])
	if not m then return Say("No module matches '" .. tostring(a[1]) .. "'", false) end
	if #a < 3 then return Say("Usage: set <module> <setting> <value>", false) end
	local value = a[#a]
	local sname = table.concat(a, " ", 2, #a - 1)
	local ok, msg = ui.SetSetting(m, sname, value)
	Say(msg, ok)
end)
Cmd("modules mods", "modules", "Lists every module you can use as a command.", function()
	local names = {}
	for _, m in ipairs(Modules) do names[#names + 1] = CmdKey(m.Name) end
	Say("Modules: " .. table.concat(names, ", "))
end)
Cmd("cmds help commands", "cmds", "Lists the built-in commands.", function(a, m)
	local names, seen = {}, {}
	for _, c in pairs(Cmds) do
		if not seen[c] then seen[c] = true; names[#names + 1] = c.usage end
	end
	table.sort(names)
	local pf = m and m.Values.Prefix or ";"
	Say("Commands (" .. pf .. "):\n" .. table.concat(names, "\n") .. "\n\nEvery module works as " .. pf .. "name and " .. pf .. "unname, e.g. " .. pf .. "fly, " .. pf .. "unfly, " .. pf .. "speed 40, " .. pf .. "fling bob. Try " .. pf .. "modules."
		.. "\nChain with commas: " .. pf .. "fly, speed 40, wait 2, unfly."
		.. "\nPlayers: me all others random nearest farthest friends nonfriends team enemies alive dead %teamname. Join with + and leave out with !")
end)
Cmd("prefix", "prefix <character>", "Changes the command prefix.", function(a, m)
	local p = tostring(a[1] or ""):sub(1, 3)
	if p == "" or p:match("%w") then return Say("Pick a symbol, like ; or !", false) end
	m.Values.Prefix = p
	Safe(Repaint, m)
	Say("Prefix is now " .. p)
end)

-- runs one single command. Returns true when it was one
function ui.RunOne(text, m)
	local pf = m.Values.Prefix
	if type(pf) ~= "string" or pf == "" then pf = ";" end
	text = tostring(text or ""):gsub("^%s+", "")
	if text:lower():sub(1, 3) == "/e " then text = (text:sub(4):gsub("^%s+", "")) end
	if text:sub(1, #pf) ~= pf then return false end
	local words = {}
	for w in text:sub(#pf + 1):gmatch("%S+") do words[#words + 1] = w end
	local cmd = table.remove(words, 1)
	if not cmd then return false end
	cmd = cmd:lower()
	local key = CmdKey(cmd)

	-- commands that act on a named player ahead of the plain module (like ;fling bob)
	local hook = ui.CmdHooks[key]
	if hook and #words > 0 and hook(words, m) then return true end

	-- a module with exactly this name wins, then the built-in commands, then un<module> and name prefixes
	local mod = ui.FindModule(cmd)
	local exact = mod and CmdKey(mod.Name) == key
	if not exact then
		local c = Cmds[cmd]
		if c then Safe(c.fn, words, m) return true end
		if key:sub(1, 2) == "un" and #key > 2 then
			local um = ui.FindModule(key:sub(3))
			if um then
				if um.Passive then Say(um.Name .. " has no on/off", false)
				elseif um.Action then Say(um.Name .. " is a one-shot module, use the plain command", false)
				else SetEnabled(um, false) end
				return true
			end
		end
	end
	if not mod then
		if cmd:match("^%a+$") then Say("Unknown command '" .. cmd .. "'. Try " .. pf .. "cmds", false) end
		return true
	end

	if #words >= 2 then
		local ok, msg = ui.SetSetting(mod, table.concat(words, " ", 1, #words - 1), words[#words])
		if not ok then Say(msg, false) return true end
	elseif #words == 1 then
		local w = words[1]
		local n = tonumber(w)
		if n then
			local first
			for _, s in ipairs(mod.Settings or {}) do if s.Type == "Slider" then first = s break end end
			if first then ui.SetSetting(mod, first.Name, w) end
		else
			-- ";fling bob": a module with a Target setting takes a player name
			local hasTarget = false
			for _, s in ipairs(mod.Settings or {}) do if s.Name == "Target" then hasTarget = true end end
			local p = hasTarget and ui.FindPlayer(w)
			if p then
				mod.Values.Target = p.Name
				if mod.OnChanged then Safe(mod.OnChanged, mod, "Target") end
				Safe(Repaint, mod)
			end
		end
	end
	if mod.Passive then
		Say(mod.Name .. " has no on/off. Use " .. pf .. "set " .. CmdKey(mod.Name) .. " <setting> <value>", false)
	elseif mod.Action then
		ToggleModule(mod)
	elseif not mod.Enabled then
		SetEnabled(mod, true)
	end
	return true
end

-- splits "fly, speed 40, wait 2, unfly" on commas. \, keeps a comma as text
function ui.SplitChain(text)
	local parts, buf, i = {}, {}, 1
	local function flush()
		local seg = table.concat(buf):gsub("^%s+", ""):gsub("%s+$", "")
		if seg ~= "" then parts[#parts + 1] = seg end
		table.clear(buf)
	end
	while i <= #text do
		local c = text:sub(i, i)
		if c == "\\" and text:sub(i + 1, i + 1) == "," then buf[#buf + 1] = ","; i += 1
		elseif c == "," then flush()
		else buf[#buf + 1] = c end
		i += 1
	end
	flush()
	return parts
end

-- runs one chat line, which may be several commands separated by commas
function ui.RunCommand(text, m)
	local pf = m.Values.Prefix
	if type(pf) ~= "string" or pf == "" then pf = ";" end
	text = tostring(text or ""):gsub("^%s+", "")
	if text:lower():sub(1, 3) == "/e " then text = (text:sub(4):gsub("^%s+", "")) end
	if text:sub(1, #pf) ~= pf then return false end
	local body = text:sub(#pf + 1)
	-- the prefix character can itself be a comma, in which case there's no chaining
	local parts = pf == "," and { body } or ui.SplitChain(body)
	for k, seg in ipairs(parts) do
		if seg:sub(1, #pf) == pf then parts[k] = seg:sub(#pf + 1) end
	end
	if #parts <= 1 then return ui.RunOne(pf .. (parts[1] or ""), m) end
	task.spawn(function()
		for _, seg in ipairs(parts) do
			local secs = seg:lower():match("^wait%s+([%d%.]+)$")
			if secs then task.wait(math.min(tonumber(secs) or 0, 600))
			elseif seg:lower() == "wait" then task.wait(1)
			else Safe(ui.RunOne, pf .. seg, m) end
		end
	end)
	return true
end

-- a prefix symbol doubles as a keybind for the command bar below: whichever physical key types
-- that symbol (ignoring shift, since there's no separate KeyCode for a shifted character) opens it
local AdminBarKey = {
	[";"] = Enum.KeyCode.Semicolon, ["!"] = Enum.KeyCode.One, ["."] = Enum.KeyCode.Period,
	[":"] = Enum.KeyCode.Semicolon, ["-"] = Enum.KeyCode.Minus, ["$"] = Enum.KeyCode.Four,
	["?"] = Enum.KeyCode.Slash, [","] = Enum.KeyCode.Comma, ["'"] = Enum.KeyCode.Quote,
}
Module{ Name = "AdminCommands", Category = "Utility", Desc = "Control the client without typing in chat. Hit the prefix key (whatever Prefix is set to) and a thin command bar drops into the middle of the screen - type a command and press Enter. Fly turns Fly on, unfly turns it off, every module works this way, plus extras like goto, view, ws, set and cmds. Commands typed into real chat still work too, and /e keeps those out of chat (/e ;fly).",
	Settings = {
		Mode("Prefix", { ";", "!", ".", ":", "-", "$", "?", ",", "'" }, ";", "What a command starts with, and which key pops open the command bar. Click to choose."),
	},
	OnEnable = function(m)
		local function pf()
			local p = m.Values.Prefix
			if type(p) ~= "string" or p == "" then p = ";" end
			return p
		end

		-- a thin, Kohl's-Admin-style command line across the middle of the screen, instead of
		-- needing to open the real chat to type a command
		local bar = New("Frame", { Name = "AdminBar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -120, 0, 38), BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0, Visible = false, ZIndex = 120 }, ui.Gui)
		m._bar = bar
		New("UICorner", { CornerRadius = UDim.new(0, 8) }, bar)
		local barStroke = New("UIStroke", { Thickness = 1.5, Transparency = 0.25 }, bar)
		AddPainter(barStroke, function() barStroke.Color = Accent(0.15) end, m)
		-- the prefix lives in the textbox itself (typed in automatically when the bar opens), not as
		-- a separate label next to it - no reason to show it twice
		local box = New("TextBox", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -26, 1, 0), BackgroundTransparency = 1, ClearTextOnFocus = false, Font = FONT, TextSize = 18, TextColor3 = WHITE, PlaceholderText = "command...", PlaceholderColor3 = C_DIM, Text = "", TextXAlignment = Enum.TextXAlignment.Left }, bar)

		-- suggestions only - these just show what matches, clicking one fills it in, but nothing
		-- here is ever inserted by typing or by pressing Tab/Enter on its own
		local suggList = New("Frame", { Name = "Suggestions", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0, Visible = false, ZIndex = 119 }, bar)
		New("UICorner", { CornerRadius = UDim.new(0, 8) }, suggList)
		do local s = New("UIStroke", { Thickness = 1.5, Transparency = 0.3 }, suggList); Reg(s, "Color") end
		New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, suggList)
		New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, suggList)

		local SUGG_N = 6
		local function addSuggRow(order, text)
			local row = New("TextButton", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = order }, suggList)
			New("TextLabel", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -20, 1, 0), BackgroundTransparency = 1, Font = FONT, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = text }, row)
			row.MouseEnter:Connect(function() row.BackgroundTransparency = 0.85; row.BackgroundColor3 = C_ROWHOV end)
			row.MouseLeave:Connect(function() row.BackgroundTransparency = 1 end)
			row.MouseButton1Click:Connect(function()
				-- keep the earlier commands of a chain, replace only the one being typed
				local head = box.Text:match("^(.*,%s*)") or pf()
				box.Text = head .. text .. " "
				box.CursorPosition = #box.Text + 1
				box:CaptureFocus()
			end)
		end
		local function refreshSuggestions()
			for _, c in ipairs(suggList:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
			local seg = box.Text:match(",%s*([^,]*)$")
			if not seg then
				seg = box.Text
				if seg:sub(1, #pf()) == pf() then seg = seg:sub(#pf() + 1) end
			end
			local q = CmdKey(seg)
			if q == "" or seg:find("%s") then suggList.Visible = false return end
			local n, seen = 0, {}
			for _, mm in ipairs(Modules) do
				if n >= SUGG_N then break end
				local k = CmdKey(mm.Name)
				if k:sub(1, #q) == q and not seen[k] then
					seen[k] = true; n += 1; addSuggRow(n, mm.Name)
				end
			end
			if n < SUGG_N then
				local csen = {}
				for key, c in pairs(ui.Cmds) do
					if n >= SUGG_N then break end
					if not csen[c] and key:sub(1, #q) == q then
						csen[c] = true; n += 1; addSuggRow(n, c.usage)
					end
				end
			end
			suggList.Visible = n > 0
		end
		box:GetPropertyChangedSignal("Text"):Connect(refreshSuggestions)

		local function closeBar()
			bar.Visible = false
			suggList.Visible = false
			if box:IsFocused() then box:ReleaseFocus() end
		end
		local function openBar()
			if bar.Visible then return end
			box.Text = pf()
			bar.Visible = true
			ui.Pop(bar)
			task.defer(function()
				if not bar.Visible then return end
				box:CaptureFocus()
				box.CursorPosition = #box.Text + 1
			end)
		end
		box.FocusLost:Connect(function(enterPressed)
			local text = box.Text
			closeBar()
			-- the prefix is already part of the text here (it's typed into the box, not added back on
			-- top of it), so just run exactly what's shown and don't tack another one on
			if enterPressed and text:gsub("%s+", "") ~= "" and text ~= pf() then ui.RunCommand(text, m) end
		end)
		Hook(m, UIS.InputBegan, function(input, gp)
			if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			if bar.Visible then
				if input.KeyCode == Enum.KeyCode.Escape then closeBar() end
				return
			end
			if gp or Typing() then return end
			if input.KeyCode == AdminBarKey[pf()] then openBar() end
		end)

		-- real chat still works exactly as before, for anyone who prefers typing there (or is on mobile)
		local lastText, lastAt = "", 0
		local function handle(text)
			text = tostring(text or "")
			-- the same line can arrive from more than one chat system, run it once
			if text == lastText and os.clock() - lastAt < 0.6 then return end
			lastText, lastAt = text, os.clock()
			ui.RunCommand(text, m)
		end
		Hook(m, LP.Chatted, handle)
		local TCS = game:GetService("TextChatService")
		pcall(function()
			Hook(m, TCS.SendingMessage, function(msg) handle(msg.Text) end)
		end)
		pcall(function()
			Hook(m, TCS.MessageReceived, function(msg)
				local src = msg.TextSource
				if src and src.UserId == LP.UserId then handle(msg.Text) end
			end)
		end)
		-- "/e ;fly" never reaches chat as a message under the new chat, it goes to the /e command instead
		pcall(function()
			local holder = TCS:FindFirstChild("TextChatCommands")
			if holder then
				for _, c in ipairs(holder:GetChildren()) do
					if c:IsA("TextChatCommand") and (c.PrimaryAlias == "/e" or c.SecondaryAlias == "/e" or c.PrimaryAlias == "/emote" or c.SecondaryAlias == "/emote") then
						Hook(m, c.Triggered, function(src, text)
							if src == nil or src.UserId == LP.UserId then handle(text) end
						end)
					end
				end
			end
		end)
		Say("Admin commands on. Press " .. pf() .. " for the command bar, or type " .. pf() .. "cmds in chat", true)
	end,
	OnDisable = function(m)
		if m._bar then m._bar:Destroy(); m._bar = nil end
	end,
}


----------------------------------------------------------------------
-- Zenith Executor: a small code editor window. Line numbers, Studio-style Luau colors, auto-closing brackets and quotes,
-- auto "end", autocomplete that reads the live game (workspace.Lobby. lists the real parts), Run / Clear / Save / Load.
-- A tab on the left edge of the screen opens and closes it.
----------------------------------------------------------------------
ui.Ed = {}
do
	local Ed = ui.Ed
	local DIR = "Zenith/Scripts"
	local function list(tbl, s) for w in s:gmatch("%S+") do tbl[w] = true end end
	Ed.Control, Ed.Decl, Ed.Const, Ed.Funcs, Ed.Objs = {}, {}, {}, {}, {}
	list(Ed.Control, "if then else elseif end for while do repeat until return break continue in")
	list(Ed.Decl, "local function and or not")
	list(Ed.Const, "true false nil")
	list(Ed.Funcs, "print warn error assert pcall xpcall select pairs ipairs next tostring tonumber type typeof setmetatable getmetatable rawget rawset rawequal rawlen unpack require loadstring spawn delay wait tick time newproxy getfenv setfenv")
	list(Ed.Objs, "game workspace script Instance Vector3 Vector2 CFrame Color3 UDim2 UDim Enum Random TweenInfo Ray Rect Region3 BrickColor NumberRange NumberSequence ColorSequence RaycastParams OverlapParams table string math os coroutine bit32 utf8 buffer debug task shared _G _VERSION")

	-- Roblox Studio's dark theme colors
	Ed.COL = { Text = "CCCCCC", Comment = "666666", Str = "ADF195", Num = "FFC600", Kw = "F86D7C", Builtin = "84D6F7", Func = "FDFBAC", Prop = "61A1F1", Const = "FFC600" }

	local Pairs = { ["("] = ")", ["["] = "]", ["{"] = "}", ['"'] = '"', ["'"] = "'" }
	local Closers = { [")"] = true, ["]"] = true, ["}"] = true, ['"'] = true, ["'"] = true }
	Ed.Pairs, Ed.Closers = Pairs, Closers
	local EscMap = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }
	local function Esc(s) return (s:gsub("[&<>\"']", EscMap)) end
	local function Span(buf, col, s) buf[#buf + 1] = '<font color="#' .. col .. '">' .. Esc(s) .. "</font>" end

	function Ed.Highlight(src)
		local COL = Ed.COL
		local buf, i, n = {}, 1, #src
		local prevWord, prevSym = "", ""
		while i <= n do
			local c = src:sub(i, i)
			if c == "-" and src:sub(i + 1, i + 1) == "-" then
				local eq = src:match("^%-%-%[(=*)%[", i)
				local e
				if eq then
					local _, e2 = src:find("]" .. eq .. "]", i, true)
					e = e2 or n
				else
					e = (src:find("\n", i, true) or (n + 1)) - 1
				end
				Span(buf, COL.Comment, src:sub(i, e)); i = e + 1
			elseif c == '"' or c == "'" then
				local j = i + 1
				while j <= n do
					local d = src:sub(j, j)
					if d == "\\" then j += 2
					elseif d == c or d == "\n" then break
					else j += 1 end
				end
				local e
				if j <= n and src:sub(j, j) == c then e = j else e = math.min(j - 1, n) end
				Span(buf, COL.Str, src:sub(i, e)); i = e + 1
			elseif c == "[" and src:match("^%[=*%[", i) then
				local eq = src:match("^%[(=*)%[", i)
				local _, e2 = src:find("]" .. eq .. "]", i, true)
				local e = e2 or n
				Span(buf, COL.Str, src:sub(i, e)); i = e + 1
			elseif c:match("%d") or (c == "." and src:sub(i + 1, i + 1):match("%d")) then
				local num = src:match("^0[xX]%x+", i) or src:match("^%d*%.?%d+[eE][%+%-]?%d+", i) or src:match("^%d*%.?%d*", i)
				if not num or num == "" then num = c end
				Span(buf, COL.Num, num); i += #num; prevSym = ""
			elseif c:match("[%a_]") then
				local w = src:match("^[%a_][%w_]*", i)
				local col
				if prevSym == "." or prevSym == ":" then
					col = Ed.Objs[prevWord] and COL.Builtin or COL.Prop
				elseif Ed.Control[w] or Ed.Decl[w] or w == "self" then col = COL.Kw
				elseif Ed.Const[w] then col = COL.Const
				elseif prevWord == "function" then col = COL.Func
				elseif Ed.Funcs[w] or Ed.Objs[w] then col = COL.Builtin end
				if col then Span(buf, col, w) else buf[#buf + 1] = w end
				prevWord, prevSym = w, ""
				i += #w
			elseif c:match("%s") then
				local ws = src:match("^%s+", i)
				buf[#buf + 1] = ws; i += #ws
			elseif c == "." and src:sub(i + 1, i + 1) == "." then
				local dots = src:match("^%.+", i)
				buf[#buf + 1] = dots; i += #dots; prevSym = ""
			else
				buf[#buf + 1] = Esc(c)
				prevSym = c
				i += 1
			end
		end
		return table.concat(buf)
	end

	-- code with strings and comments blanked out, for counting and scanning
	local function Strip(s)
		s = s:gsub("%-%-%[(=*)%[.-%]%1%]", " ")
		s = s:gsub("%[(=*)%[.-%]%1%]", '""')
		s = s:gsub("%-%-[^\n]*", " ")
		s = s:gsub('"[^"\n]*"', '""')
		s = s:gsub("'[^'\n]*'", "''")
		return s
	end
	Ed.Strip = Strip
	-- how many blocks (function, if, do, repeat) in the text are still waiting for their end
	function Ed.Unclosed(src)
		src = Strip(src)
		local n = 0
		for w in src:gmatch("[%a_][%w_]*") do
			if w == "function" or w == "if" or w == "do" or w == "repeat" then n += 1
			elseif w == "end" or w == "until" then n -= 1 end
		end
		return n
	end
	-- what the line you just finished opens: "end" / "until " need a closer, "" only indents
	function Ed.Opens(t)
		if t:find("%f[%w_]function%f[%W]") and t:sub(-1) == ")" then return "end" end
		if t:match("^elseif%f[%W]") and t:match("%f[%w_]then$") then return "" end
		if t:match("%f[%w_]then$") or t:match("%f[%w_]do$") then return "end" end
		if t:match("%f[%w_]repeat$") then return "until " end
		if t:match("%f[%w_]else$") then return "" end
		return nil
	end

	----------------------------------------------------------------------------------------------------------------
	-- autocomplete knowledge. Names of children come from the live game; what an object CAN have (properties,
	-- methods, events) comes from this table, because Luau can't list those at runtime
	----------------------------------------------------------------------------------------------------------------
	Ed.DB = {}
	local function C(name, super, P, M, E) Ed.DB[name] = { super = super, P = P or "", M = M or "", E = E or "" } end
	local TP = "Text TextColor3 TextSize Font FontFace TextScaled TextWrapped RichText TextXAlignment TextYAlignment TextTransparency TextStrokeColor3 TextStrokeTransparency TextBounds TextFits LineHeight MaxVisibleGraphemes TextTruncate ContentText"
	local IP = "Image ImageColor3 ImageTransparency ScaleType ImageRectOffset ImageRectSize ResampleMode TileSize SliceCenter"
	C("Instance", nil, "Name Parent ClassName Archivable",
		"Clone Destroy ClearAllChildren FindFirstChild FindFirstChildOfClass FindFirstChildWhichIsA FindFirstAncestor FindFirstAncestorOfClass FindFirstAncestorWhichIsA GetChildren GetDescendants GetFullName GetAttribute GetAttributes SetAttribute GetAttributeChangedSignal GetPropertyChangedSignal IsA IsAncestorOf IsDescendantOf WaitForChild",
		"Changed ChildAdded ChildRemoved DescendantAdded DescendantRemoving AncestryChanged AttributeChanged Destroying")
	C("DataModel", "Instance", "PlaceId GameId JobId CreatorId CreatorType PlaceVersion", "GetService FindService IsLoaded BindToClose GetObjects", "Loaded Close")
	C("PVInstance", "Instance", nil, "GetPivot PivotTo")
	C("Model", "PVInstance", "PrimaryPart WorldPivot LevelOfDetail ModelStreamingMode", "GetBoundingBox GetExtentsSize MoveTo TranslateBy SetPrimaryPartCFrame BreakJoints MakeJoints ScaleTo GetScale")
	C("BasePart", "PVInstance", "Position CFrame Size Orientation Rotation Anchored CanCollide CanTouch CanQuery Massless Transparency Color Material Reflectance BrickColor Locked CastShadow AssemblyLinearVelocity AssemblyAngularVelocity AssemblyMass AssemblyRootPart Velocity RotVelocity Mass CustomPhysicalProperties CollisionGroup PivotOffset",
		"GetMass GetTouchingParts GetConnectedParts GetNetworkOwner SetNetworkOwner CanSetNetworkOwnership ApplyImpulse ApplyAngularImpulse ApplyImpulseAtPosition GetRootPart BreakJoints GetJoints IsGrounded Resize SubtractAsync UnionAsync IntersectAsync GetVelocityAtPosition",
		"Touched TouchEnded")
	C("Part", "BasePart", "Shape")
	C("MeshPart", "BasePart", "MeshId TextureID")
	C("Seat", "BasePart", "Occupant Disabled")
	C("VehicleSeat", "BasePart", "Occupant Disabled Throttle Steer MaxSpeed Torque TurnSpeed")
	C("Humanoid", "Instance", "Health MaxHealth WalkSpeed JumpPower JumpHeight UseJumpPower HipHeight Sit Jump PlatformStand AutoRotate MoveDirection FloorMaterial RigType DisplayName DisplayDistanceType RootPart SeatPart WalkToPoint WalkToPart",
		"TakeDamage ChangeState GetState SetStateEnabled GetStateEnabled MoveTo Move EquipTool UnequipTools AddAccessory GetAccessories LoadAnimation ApplyDescription GetPlayingAnimationTracks BuildRigFromAttachments RemoveAccessories",
		"Died HealthChanged Jumping Running Seated StateChanged FreeFalling Climbing Swimming MoveToFinished Touched")
	C("Player", "Instance", "Name DisplayName UserId Character Team TeamColor Neutral AccountAge CameraMode CharacterAppearanceId FollowUserId MembershipType",
		"GetMouse LoadCharacter Kick GetRankInGroup GetRoleInGroup IsInGroup IsFriendsWith Move RequestStreamAroundAsync DistanceFromCharacter ClearCharacterAppearance",
		"CharacterAdded CharacterRemoving CharacterAppearanceLoaded Chatted Idled")
	C("Players", "Instance", "LocalPlayer MaxPlayers RespawnTime CharacterAutoLoads PreferredPlayers",
		"GetPlayers GetPlayerFromCharacter GetPlayerByUserId GetUserIdFromNameAsync GetNameFromUserIdAsync GetHumanoidDescriptionFromUserId GetCharacterAppearanceInfoAsync",
		"PlayerAdded PlayerRemoving PlayerMembershipChanged")
	C("Workspace", "Model", "CurrentCamera Gravity FallenPartsDestroyHeight Terrain StreamingEnabled DistributedGameTime AllowThirdPartySales Retargeting",
		"Raycast Spherecast Blockcast GetPartBoundsInBox GetPartBoundsInRadius GetPartsInPart ArePartsTouchingOthers BulkMoveTo GetServerTimeNow")
	C("Camera", "Instance", "CFrame Focus CameraSubject CameraType FieldOfView ViewportSize NearPlaneZ DiagonalFieldOfView HeadLocked",
		"WorldToScreenPoint WorldToViewportPoint ViewportPointToRay ScreenPointToRay GetPartsObscuringTarget GetRenderCFrame Interpolate", "InterpolationFinished")
	C("Tool", "Instance", "Handle Grip GripPos GripForward GripRight GripUp CanBeDropped RequiresHandle Enabled ToolTip ManualActivationOnly", "Activate Deactivate", "Activated Deactivated Equipped Unequipped")
	C("Accessory", "Instance", "AccessoryType AttachmentPoint Handle")
	C("Sound", "Instance", "SoundId Volume Playing Looped TimePosition TimeLength PlaybackSpeed IsPlaying IsLoaded RollOffMaxDistance RollOffMinDistance SoundGroup", "Play Stop Pause Resume", "Played Ended Paused Stopped Loaded Resumed DidLoop")
	C("Animator", "Instance", nil, "LoadAnimation GetPlayingAnimationTracks", "AnimationPlayed")
	C("AnimationTrack", "Instance", "IsPlaying Length Speed TimePosition Looped Priority WeightCurrent WeightTarget Animation", "Play Stop AdjustSpeed AdjustWeight GetMarkerReachedSignal GetTimeOfKeyframe", "Stopped Ended KeyframeReached DidLoop")
	C("Animation", "Instance", "AnimationId")
	C("ValueBase", "Instance", "Value")
	C("RemoteEvent", "Instance", nil, "FireServer FireClient FireAllClients", "OnServerEvent OnClientEvent")
	C("RemoteFunction", "Instance", "OnClientInvoke OnServerInvoke", "InvokeServer InvokeClient")
	C("BindableEvent", "Instance", nil, "Fire", "Event")
	C("BindableFunction", "Instance", "OnInvoke", "Invoke")
	C("Lighting", "Instance", "Brightness ClockTime TimeOfDay Ambient OutdoorAmbient FogColor FogEnd FogStart GlobalShadows Technology ExposureCompensation ColorShift_Top ColorShift_Bottom GeographicLatitude", "GetMinutesAfterMidnight SetMinutesAfterMidnight GetMoonDirection GetSunDirection")
	C("ProximityPrompt", "Instance", "ActionText ObjectText HoldDuration MaxActivationDistance KeyboardKeyCode GamepadKeyCode Enabled RequiresLineOfSight ClickablePrompt Exclusivity", "InputHoldBegin InputHoldEnd", "Triggered TriggerEnded PromptShown PromptHidden PromptButtonHoldBegan PromptButtonHoldEnded")
	C("ClickDetector", "Instance", "MaxActivationDistance CursorIcon", nil, "MouseClick MouseHoverEnter MouseHoverLeave RightMouseClick")
	C("Attachment", "Instance", "Position CFrame WorldPosition WorldCFrame Axis SecondaryAxis Orientation WorldOrientation Visible")
	C("JointInstance", "Instance", "Part0 Part1 C0 C1 Enabled")
	C("Weld", "JointInstance")
	C("Motor6D", "JointInstance", "Transform CurrentAngle DesiredAngle MaxVelocity")
	C("WeldConstraint", "Instance", "Part0 Part1 Enabled")
	C("Highlight", "Instance", "FillColor OutlineColor FillTransparency OutlineTransparency DepthMode Adornee Enabled")
	C("Light", "Instance", "Brightness Color Range Enabled Shadows")
	C("ParticleEmitter", "Instance", "Rate Lifetime Speed Color Enabled Texture Size Transparency Rotation RotSpeed SpreadAngle Acceleration LightEmission", "Emit Clear")
	C("Decal", "Instance", "Texture Color3 Transparency Face")
	C("BillboardGui", "Instance", "Adornee Size StudsOffset AlwaysOnTop MaxDistance Enabled LightInfluence ExtentsOffset")
	C("LayerCollector", "Instance", "Enabled ResetOnSpawn DisplayOrder ZIndexBehavior")
	C("ScreenGui", "LayerCollector", "IgnoreGuiInset ScreenInsets")
	C("GuiObject", "Instance", "Position Size AnchorPoint BackgroundColor3 BackgroundTransparency BorderSizePixel BorderColor3 Visible ZIndex LayoutOrder Rotation ClipsDescendants Active AbsolutePosition AbsoluteSize AbsoluteRotation AutomaticSize SizeConstraint Selectable",
		"TweenPosition TweenSize TweenSizeAndPosition",
		"MouseEnter MouseLeave MouseMoved MouseWheelForward MouseWheelBackward InputBegan InputEnded InputChanged TouchTap TouchLongPress TouchPan TouchPinch TouchSwipe SelectionGained SelectionLost")
	C("GuiButton", "GuiObject", "AutoButtonColor Modal Style", nil, "MouseButton1Click MouseButton1Down MouseButton1Up MouseButton2Click MouseButton2Down MouseButton2Up Activated")
	C("TextLabel", "GuiObject", TP)
	C("TextButton", "GuiButton", TP)
	C("TextBox", "GuiObject", TP .. " PlaceholderText PlaceholderColor3 ClearTextOnFocus MultiLine CursorPosition SelectionStart ShowNativeInput TextEditable", "CaptureFocus ReleaseFocus IsFocused", "FocusLost Focused ReturnPressedFromOnScreenKeyboard")
	C("ImageLabel", "GuiObject", IP)
	C("ImageButton", "GuiButton", IP .. " HoverImage PressedImage")
	C("ScrollingFrame", "GuiObject", "CanvasSize CanvasPosition ScrollBarThickness ScrollingDirection AutomaticCanvasSize ScrollBarImageColor3 ScrollBarImageTransparency ElasticBehavior VerticalScrollBarPosition ScrollingEnabled")
	C("UICorner", "Instance", "CornerRadius")
	C("UIStroke", "Instance", "Color Thickness Transparency ApplyStrokeMode LineJoinMode Enabled")
	C("UIListLayout", "Instance", "Padding FillDirection HorizontalAlignment VerticalAlignment SortOrder AbsoluteContentSize Wraps")
	C("UIGridLayout", "Instance", "CellSize CellPadding FillDirection HorizontalAlignment VerticalAlignment SortOrder AbsoluteContentSize")
	C("UIPadding", "Instance", "PaddingTop PaddingBottom PaddingLeft PaddingRight")
	C("UIGradient", "Instance", "Color Rotation Transparency Offset Enabled")
	C("UIScale", "Instance", "Scale")
	C("Tween", "Instance", "PlaybackState Instance TweenInfo", "Play Pause Cancel", "Completed")
	C("Mouse", "Instance", "Hit Target X Y UnitRay Origin ViewSizeX ViewSizeY TargetFilter Icon", nil, "Button1Down Button1Up Button2Down Button2Up Move Idle WheelForward WheelBackward KeyDown KeyUp")
	C("InputObject", "Instance", "KeyCode UserInputType UserInputState Position Delta", "IsModifierKeyDown")
	C("UserInputService", "Instance", "MouseBehavior MouseEnabled KeyboardEnabled TouchEnabled GamepadEnabled MouseDeltaSensitivity MouseIconEnabled ModalEnabled",
		"IsKeyDown IsMouseButtonPressed GetMouseLocation GetMouseDelta GetKeysPressed GetFocusedTextBox GetLastInputType GetGamepadState GetConnectedGamepads GetStringForKeyCode",
		"InputBegan InputEnded InputChanged JumpRequest TextBoxFocused TextBoxFocusReleased WindowFocused WindowFocusReleased LastInputTypeChanged TouchTap TouchStarted TouchEnded TouchMoved")
	C("RunService", "Instance", nil, "IsClient IsServer IsStudio IsRunning BindToRenderStep UnbindFromRenderStep", "Heartbeat RenderStepped Stepped PreRender PostSimulation PreSimulation PreAnimation")
	C("TweenService", "Instance", nil, "Create GetValue")
	C("HttpService", "Instance", "HttpEnabled", "JSONEncode JSONDecode GenerateGUID UrlEncode RequestAsync GetAsync PostAsync")
	C("TeleportService", "Instance", nil, "Teleport TeleportAsync TeleportToPlaceInstance TeleportToSpawnByName GetLocalPlayerTeleportData", "TeleportInitFailed LocalPlayerArrivedFromTeleport")
	C("ContextActionService", "Instance", nil, "BindAction UnbindAction BindActionAtPriority UnbindAllActions GetAllBoundActionInfo")
	C("CollectionService", "Instance", nil, "GetTagged AddTag RemoveTag HasTag GetTags GetInstanceAddedSignal GetInstanceRemovedSignal")
	C("MarketplaceService", "Instance", nil, "PromptPurchase PromptGamePassPurchase UserOwnsGamePassAsync GetProductInfo PromptProductPurchase", "PromptPurchaseFinished")
	C("StarterGui", "Instance", "ShowDevelopmentGui", "SetCore SetCoreGuiEnabled GetCore GetCoreGuiEnabled")
	C("Debris", "Instance", "MaxItems", "AddItem")
	C("SoundService", "Instance", "AmbientReverb DistanceFactor DopplerScale RolloffScale RespectFilteringEnabled", "PlayLocalSound")
	C("Teams", "Instance", nil, "GetTeams")
	C("Team", "Instance", "TeamColor AutoAssignable", "GetPlayers", "PlayerAdded PlayerRemoved")
	C("TextChatService", "Instance", "ChatVersion", nil, "SendingMessage MessageReceived OnIncomingMessage")
	C("Terrain", "BasePart", "WaterColor WaterReflectance WaterTransparency WaterWaveSize WaterWaveSpeed", "FillBall FillBlock FillCylinder FillWedge Clear ReadVoxels WriteVoxels")
	C("Folder", "Instance")
	for _, v in ipairs({ "StringValue", "IntValue", "NumberValue", "BoolValue", "ObjectValue", "CFrameValue", "Vector3Value", "Color3Value", "BrickColorValue" }) do C(v, "ValueBase") end
	Ed.DB.ValueBase.E = "Changed"

	-- types of the things properties and methods hand back, for stand-in objects we can't read live
	Ed.PropTypes = { Parent = "Instance", Character = "Model", LocalPlayer = "Player", PrimaryPart = "BasePart", CurrentCamera = "Camera", Humanoid = "Humanoid", Handle = "BasePart" }
	Ed.Returns = { GetMouse = "Mouse", Connect = "RBXScriptConnection", Once = "RBXScriptConnection", LoadAnimation = "AnimationTrack", Create = "Tween", Raycast = "RaycastResult", GetPivot = "CFrame", GetService = nil }
	-- what the first argument of an event's callback is
	Ed.EvArgs = { Touched = "BasePart", TouchEnded = "BasePart", PlayerAdded = "Player", PlayerRemoving = "Player", InputBegan = "InputObject", InputEnded = "InputObject", InputChanged = "InputObject", CharacterAdded = "Model", CharacterRemoving = "Model", ChildAdded = "Instance", ChildRemoved = "Instance", DescendantAdded = "Instance", DescendantRemoving = "Instance", Triggered = "Player", MouseClick = "Player" }

	-- value types (what typeof() says): properties then methods
	Ed.Val = {
		Vector3 = { P = "X Y Z Magnitude Unit", M = "Dot Cross Lerp Angle Max Min Abs Ceil Floor Sign FuzzyEq" },
		Vector2 = { P = "X Y Magnitude Unit", M = "Dot Cross Lerp Max Min Abs Ceil Floor Sign FuzzyEq Angle" },
		CFrame = { P = "Position X Y Z LookVector RightVector UpVector Rotation XVector YVector ZVector", M = "Inverse Lerp ToWorldSpace ToObjectSpace PointToWorldSpace PointToObjectSpace VectorToWorldSpace VectorToObjectSpace ToEulerAnglesXYZ ToEulerAnglesYXZ ToOrientation GetComponents Orthonormalize FuzzyEq" },
		Color3 = { P = "R G B", M = "ToHSV ToHex Lerp" },
		UDim2 = { P = "X Y Width Height", M = "Lerp" },
		UDim = { P = "Scale Offset", M = "" },
		Ray = { P = "Origin Direction Unit", M = "ClosestPoint Distance" },
		RaycastResult = { P = "Instance Position Normal Material Distance", M = "" },
		Random = { P = "", M = "NextNumber NextInteger NextUnitVector Shuffle Clone" },
		TweenInfo = { P = "Time EasingStyle EasingDirection RepeatCount Reverses DelayTime", M = "" },
		BrickColor = { P = "Name Number Color r g b", M = "" },
		NumberRange = { P = "Min Max", M = "" },
		Rect = { P = "Min Max Width Height", M = "" },
		EnumItem = { P = "Name Value EnumType", M = "" },
		RBXScriptSignal = { P = "", M = "Connect Once Wait", always = true },
		RBXScriptConnection = { P = "Connected", M = "Disconnect", always = true },
	}
	-- what the constructor tables hold (F = functions, P = plain values)
	Ed.Ctor = {
		Vector3 = { F = "new fromNormalId fromAxis", P = "zero one xAxis yAxis zAxis" },
		Vector2 = { F = "new", P = "zero one xAxis yAxis" },
		CFrame = { F = "new Angles lookAt lookAlong fromEulerAnglesXYZ fromEulerAnglesYXZ fromOrientation fromAxisAngle fromMatrix", P = "identity" },
		Color3 = { F = "new fromRGB fromHSV fromHex", P = "" },
		UDim2 = { F = "new fromOffset fromScale", P = "" },
		UDim = { F = "new", P = "" },
		Instance = { F = "new", P = "" },
		TweenInfo = { F = "new", P = "" },
		BrickColor = { F = "new random palette Red Blue Green White Black Yellow Gray", P = "" },
		Random = { F = "new", P = "" },
		Ray = { F = "new", P = "" },
		Rect = { F = "new", P = "" },
		NumberRange = { F = "new", P = "" },
		NumberSequence = { F = "new", P = "" },
		ColorSequence = { F = "new", P = "" },
	}
	Ed.Services = "Players Workspace Lighting ReplicatedStorage ReplicatedFirst ServerStorage ServerScriptService StarterGui StarterPack StarterPlayer Teams SoundService Chat TextChatService TweenService RunService UserInputService ContextActionService HttpService TeleportService MarketplaceService CollectionService Debris PhysicsService PathfindingService GuiService CoreGui VirtualUser VirtualInputManager Stats GroupService BadgeService LocalizationService MaterialService TextService ProximityPromptService Selection"
	Ed.ClassNames = "Part WedgePart MeshPart SpawnLocation Seat Model Folder Humanoid Tool Script LocalScript ModuleScript RemoteEvent RemoteFunction BindableEvent BindableFunction StringValue IntValue NumberValue BoolValue ObjectValue CFrameValue Vector3Value Color3Value Frame TextLabel TextButton TextBox ImageLabel ImageButton ScrollingFrame ScreenGui BillboardGui SurfaceGui UICorner UIStroke UIListLayout UIGridLayout UIPadding UIGradient UIScale UIAspectRatioConstraint Sound Attachment Weld WeldConstraint Motor6D BodyVelocity BodyGyro BodyPosition LinearVelocity AlignPosition AlignOrientation Highlight PointLight SpotLight SurfaceLight ParticleEmitter Beam Trail Decal Texture Fire Smoke Sparkles Explosion ClickDetector ProximityPrompt Animation Camera Accessory Shirt Pants Configuration ForceField"

	-- things you can type by name in a script: the globals, with what they are
	local G = {
		game = game, workspace = workspace, Enum = Enum, math = math, string = string, table = table, os = os, task = task, coroutine = coroutine,
		utf8 = utf8, bit32 = bit32, debug = debug, Vector3 = Vector3, Vector2 = Vector2, CFrame = CFrame, Color3 = Color3, UDim2 = UDim2, UDim = UDim,
		Instance = Instance, TweenInfo = TweenInfo, BrickColor = BrickColor, Random = Random, Ray = Ray, Rect = Rect, NumberRange = NumberRange,
		ColorSequence = ColorSequence, NumberSequence = NumberSequence,
	}
	local SAFE = { GetService = true, FindFirstChild = true, WaitForChild = true, FindFirstChildOfClass = true, FindFirstChildWhichIsA = true, FindFirstAncestor = true, FindFirstAncestorOfClass = true, FindFirstAncestorWhichIsA = true }

	-- splits "workspace.Lobby:FindFirstChild("Part1")" into steps. Works backwards from the end of the text
	function Ed.ParseChain(s)
		local segs = {}
		local i = #s
		while i > 0 do
			local c = s:sub(i, i)
			if c == ")" then
				local depth, j = 0, i
				while j > 0 do
					local d = s:sub(j, j)
					if d == ")" then depth += 1
					elseif d == "(" then depth -= 1; if depth == 0 then break end end
					j -= 1
				end
				if j == 0 then return nil end
				local nm = s:sub(1, j - 1):match("([%a_][%w_]*)$")
				if not nm then return nil end
				table.insert(segs, 1, { k = "call", n = nm, a = s:sub(j + 1, i - 1) })
				i = j - 1 - #nm
			elseif c == "]" then
				local j = s:sub(1, i):match(".*()%[")
				if not j then return nil end
				local inner = s:sub(j + 1, i - 1)
				local lit = inner:match('^%s*"(.-)"%s*$') or inner:match("^%s*'(.-)'%s*$")
				table.insert(segs, 1, { k = "idx", n = lit })
				i = j - 1
			elseif c:match("[%w_]") then
				local nm = s:sub(1, i):match("([%a_][%w_]*)$")
				if not nm then return nil end
				table.insert(segs, 1, { k = "name", n = nm })
				i -= #nm
			else
				break
			end
			local p = s:sub(i, i)
			if (p == "." and s:sub(i - 1, i - 1) ~= ".") or p == ":" then i -= 1 else break end
		end
		return segs
	end

	function Ed.Global(n)
		local v = G[n]
		if v == nil then return nil end
		return { live = v, gname = n }
	end

	-- the type of a variable: its last "local x = <expression>", a loop variable, or an event callback parameter
	function Ed.LocalVar(name, src, depth)
		if not name:match("^[%a_][%w_]*$") then return nil end
		local expr
		for line in src:gmatch("[^\n]+") do
			local e = line:match("^%s*local%s+" .. name .. "%s*=%s*(.-)%s*;?%s*$")
			if e then expr = e end
		end
		if expr then
			expr = expr:gsub("%s*%-%-.*$", "")
			local cls = expr:match('^Instance%.new%(%s*["\'](%w+)["\']')
			if cls then return { stub = cls } end
			local segs = Ed.ParseChain(expr)
			if segs and #segs > 0 then
				local r = Ed.Resolve(segs, src, depth + 1)
				if r then return r end
			end
		end
		for line in src:gmatch("[^\n]+") do
			local inner = line:match("for%s+[%a_][%w_]*%s*,%s*" .. name .. "%s+in%s+i?pairs%((.*)%)%s*do")
			if inner then
				if inner:find(":%s*GetPlayers%(%)") then return { stub = "Player" } end
				if inner:find(":%s*GetChildren%(%)") or inner:find(":%s*GetDescendants%(%)") then return { stub = "Instance" } end
			end
		end
		local found
		for chain, params in src:gmatch("([%w_%.]+)%s*:%s*Connect%(%s*function%s*%(([^%)]*)%)") do
			local first = params:match("^%s*([%a_][%w_]*)")
			if first == name then
				local ev = chain:match("([%a_][%w_]*)$")
				if ev and Ed.EvArgs[ev] then found = { stub = Ed.EvArgs[ev] } end
			end
		end
		return found
	end

	function Ed.Step(cur, seg)
		if seg.k == "call" then
			local v, n = cur.live, seg.n
			if typeof(v) == "Instance" and SAFE[n] then
				local arg = seg.a:match('^%s*"(.-)"') or seg.a:match("^%s*'(.-)'")
				if not arg then return nil end
				local ok, r = pcall(function()
					if n == "GetService" then return v:GetService(arg)
					elseif n == "FindFirstChildOfClass" then return v:FindFirstChildOfClass(arg)
					elseif n == "FindFirstChildWhichIsA" then return v:FindFirstChildWhichIsA(arg)
					elseif n == "FindFirstAncestor" then return v:FindFirstAncestor(arg)
					elseif n == "FindFirstAncestorOfClass" then return v:FindFirstAncestorOfClass(arg)
					elseif n == "FindFirstAncestorWhichIsA" then return v:FindFirstAncestorWhichIsA(arg)
					else return v:FindFirstChild(arg) end
				end)
				if ok and r ~= nil then return { live = r } end
				return nil
			end
			if n == "Clone" then return cur end
			local rt = Ed.Returns[n]
			if rt then return { stub = rt } end
			return nil
		end
		local n = seg.n
		if not n then return nil end
		if cur.live ~= nil then
			local ok, r = pcall(function() return cur.live[n] end)
			if ok and r ~= nil and typeof(r) ~= "function" then return { live = r } end
			return nil
		end
		if cur.stub and Ed.PropTypes[n] then return { stub = Ed.PropTypes[n] } end
		return nil
	end

	function Ed.Resolve(segs, src, depth)
		depth = depth or 0
		if depth > 4 or not segs or #segs == 0 then return nil end
		local first = segs[1]
		if first.k ~= "name" then return nil end
		local cur = Ed.LocalVar(first.n, src, depth) or Ed.Global(first.n)
		for i = 2, #segs do
			if cur == nil then return nil end
			cur = Ed.Step(cur, segs[i])
		end
		return cur
	end

	-- everything that can follow "." or ":" on this object
	function Ed.Members(res, sep)
		local items = {}
		local function add(s, kind, call, bracket) items[#items + 1] = { s = s, kind = kind, call = call, bracket = bracket } end
		local function addList(str, kind, call) for w in str:gmatch("%S+") do add(w, kind, call) end end
		local seen = {}
		local function dbAdd(name)
			local c = Ed.DB[name]
			if not c or seen[name] then return end
			seen[name] = true
			if sep == "." then addList(c.P, "prop"); addList(c.E, "event") else addList(c.M, "method", true) end
		end
		local function valAdd(name)
			local vt = Ed.Val[name]
			if not vt then return end
			if vt.always then addList(vt.M, "method", true); addList(vt.P, "prop")
			elseif sep == "." then addList(vt.P, "prop") else addList(vt.M, "method", true) end
		end
		if res.stub then
			local nm = res.stub
			while nm do dbAdd(nm); nm = Ed.DB[nm] and Ed.DB[nm].super end
			valAdd(res.stub)
			return items
		end
		local v = res.live
		if res.gname and Ed.Ctor[res.gname] then
			local ct = Ed.Ctor[res.gname]
			addList(ct.F, "method", true)
			addList(ct.P, "prop")
		end
		local t = typeof(v)
		if t == "Instance" then
			if sep == "." then
				pcall(function()
					local kids = v:GetChildren()
					for i = 1, math.min(#kids, 500) do
						local nm = kids[i].Name
						local plain = nm:match("^[%a_][%w_]*$") and not Ed.Control[nm] and not Ed.Decl[nm] and not Ed.Const[nm]
						add(nm, "child", false, not plain)
					end
				end)
			end
			for cname in pairs(Ed.DB) do
				local ok, is = pcall(function() return v:IsA(cname) end)
				if ok and is then dbAdd(cname) end
			end
		elseif t == "table" then
			local n = 0
			for k, val in pairs(v) do
				if type(k) == "string" then
					local isFn = typeof(val) == "function"
					add(k, isFn and "method" or "prop", isFn)
					n += 1
					if n > 300 then break end
				end
			end
		elseif t == "Enums" then
			pcall(function()
				for _, e in ipairs(v:GetEnums()) do add((tostring(e):gsub("^Enum%.", "")), "enum") end
			end)
		elseif t == "Enum" then
			pcall(function()
				for _, e in ipairs(v:GetEnumItems()) do add(e.Name, "enum") end
			end)
		elseif t == "string" then
			for k, val in pairs(string) do if type(k) == "string" then add(k, "method", true) end end
		else
			valAdd(t)
		end
		return items
	end

	-- every name declared in the script so far
	function Ed.Locals(src)
		local out, seen = {}, {}
		local function add(n, kind, call)
			if n and n ~= "" and not seen[n] and not Ed.Control[n] and not Ed.Decl[n] and not Ed.Const[n] then
				seen[n] = true
				out[#out + 1] = { s = n, kind = kind, call = call }
			end
		end
		local s = Strip(src)
		for n in s:gmatch("local%s+function%s+([%a_][%w_]*)") do add(n, "func", true) end
		for n in s:gmatch("function%s+([%a_][%w_]*)%s*%(") do add(n, "func", true) end
		for n in s:gmatch("local%s+([%a_][%w_]*)") do add(n, "local") end
		for n in s:gmatch("local%s+[%a_][%w_]*%s*,%s*([%a_][%w_]*)") do add(n, "local") end
		for params in s:gmatch("function%s*[%w_%.:]*%(([^%)]*)%)") do
			for p in params:gmatch("[%a_][%w_]*") do add(p, "local") end
		end
		for a, b in s:gmatch("for%s+([%a_][%w_]*)%s*,%s*([%a_][%w_]*)%s+in") do add(a, "local"); add(b, "local") end
		for a in s:gmatch("for%s+([%a_][%w_]*)%s*=") do add(a, "local") end
		return out
	end

	local KINDRANK = { ["local"] = 0, func = 0, child = 1, prop = 2, enum = 2, event = 3, method = 4, global = 5, class = 5, keyword = 6 }
	-- Returns { items, ws (where the replaced word starts), word, sep, str } or nil
	function Ed.Complete(text, cur)
		if cur < 1 then return nil end
		local before = text:sub(1, cur - 1)
		local line = before:match("[^\n]*$")
		local inStr, qChar, qStart = false, nil, nil
		local i = 1
		while i <= #line do
			local c = line:sub(i, i)
			if inStr then
				if c == "\\" then i += 1 elseif c == qChar then inStr = false end
			elseif c == '"' or c == "'" then
				inStr, qChar, qStart = true, c, i
			elseif c == "-" and line:sub(i + 1, i + 1) == "-" then
				return nil
			end
			i += 1
		end
		local lineStart = #before - #line
		local items, word, ws, sep, isStr = {}, "", cur, nil, false
		if inStr then
			isStr = true
			ws = lineStart + qStart + 1
			word = before:sub(ws)
			local pre = before:sub(1, lineStart + qStart - 1)
			if pre:match("Instance%.new%(%s*$") then
				for w in Ed.ClassNames:gmatch("%S+") do items[#items + 1] = { s = w, kind = "class" } end
			else
				local meth = pre:match(":%s*([%a_][%w_]*)%s*%(%s*$")
				if meth == "GetService" then
					for w in Ed.Services:gmatch("%S+") do items[#items + 1] = { s = w, kind = "class" } end
				elseif meth == "FindFirstChildOfClass" or meth == "FindFirstChildWhichIsA" then
					for w in Ed.ClassNames:gmatch("%S+") do items[#items + 1] = { s = w, kind = "class" } end
				elseif meth == "FindFirstChild" or meth == "WaitForChild" then
					local objStr = (pre:gsub("%s*:%s*[%a_][%w_]*%s*%(%s*$", ""))
					local res = Ed.Resolve(Ed.ParseChain(objStr), before)
					if res and typeof(res.live) == "Instance" then
						pcall(function()
							local kids = res.live:GetChildren()
							for k = 1, math.min(#kids, 500) do items[#items + 1] = { s = kids[k].Name, kind = "child" } end
						end)
					end
				end
			end
		else
			word = before:match("[%a_][%w_]*$") or ""
			ws = cur - #word
			local pre = before:sub(1, #before - #word)
			sep = pre:match("([%.:])$")
			if sep and pre:sub(-2) == ".." then sep = nil end
			if sep then
				local segs = Ed.ParseChain(pre:sub(1, -2))
				if not segs or #segs == 0 then return nil end
				local res = Ed.Resolve(segs, before)
				if not res then return nil end
				items = Ed.Members(res, sep)
			else
				if #word < 1 then return nil end
				for _, l in ipairs(Ed.Locals(before)) do if l.s ~= word then items[#items + 1] = l end end
				for w in pairs(Ed.Funcs) do items[#items + 1] = { s = w, kind = "global", call = true } end
				for w in pairs(Ed.Objs) do items[#items + 1] = { s = w, kind = "global" } end
				for w in pairs(Ed.Control) do items[#items + 1] = { s = w, kind = "keyword" } end
				for w in pairs(Ed.Decl) do items[#items + 1] = { s = w, kind = "keyword", call = (w == "function") } end
				for w in pairs(Ed.Const) do items[#items + 1] = { s = w, kind = "keyword" } end
				items[#items + 1] = { s = "self", kind = "keyword" }
				-- loadstring with the HttpGet boilerplate already written, cursor between the quotes
				local snip = 'loadstring(game:HttpGet(""))()'
				items[#items + 1] = { s = "loadstring(http)", kind = "func", snip = snip, snipCur = #'loadstring(game:HttpGet("' + 1 }
			end
		end
		local lw = word:lower()
		local out, seen = {}, {}
		for _, it in ipairs(items) do
			local ls = it.s:lower()
			local tier
			if lw == "" or it.s:sub(1, #word) == word then tier = 1
			elseif ls:sub(1, #lw) == lw then tier = 2
			elseif #lw >= 2 and ls:find(lw, 1, true) then tier = 3 end
			if tier and not seen[it.s] then
				seen[it.s] = true
				it.t, it.l = tier, ls
				out[#out + 1] = it
			end
		end
		table.sort(out, function(a, b)
			if a.t ~= b.t then return a.t < b.t end
			local ka, kb = KINDRANK[a.kind] or 9, KINDRANK[b.kind] or 9
			if ka ~= kb then return ka < kb end
			return a.l < b.l
		end)
		for k = #out, 61, -1 do out[k] = nil end
		return { items = out, ws = ws, word = word, sep = sep, str = isStr }
	end

	function Ed.Clean(n)
		n = tostring(n or ""):gsub("\\", "/"):gsub("^%s+", ""):gsub("%s+$", "")
		n = n:gsub("[^%w _%-%./]", ""):gsub("%.%.+", ".")
		if n == "" then n = "script" end
		local e = n:match("%.(%w+)$")
		e = e and e:lower()
		if e ~= "txt" and e ~= "lua" and e ~= "luau" then n = n .. ".lua" end
		if not n:find("/", 1, true) then n = DIR .. "/" .. n end
		return n
	end
	function Ed.EnsureDirs(path)
		local acc = ""
		for seg in path:gmatch("([^/]+)/") do
			acc = acc == "" and seg or (acc .. "/" .. seg)
			if not isfolder(acc) then makefolder(acc) end
		end
	end
	Ed.DIR = DIR
	Ed.TextService = game:GetService("TextService")
end

Module{ Name = "Zenith Executor", Category = "Utility", Desc = "A script executor window: tabbed editor with Studio colors, autocomplete that reads your game, snippets, a console, a ScriptBlox browser and a settings page. Use the little tab on the left of your screen to open and close it.",
	Settings = {
		Slider("Text Size", 10, 24, 1, 14, "Size of the code."),
		Mode("Font", { "Code", "RobotoMono", "Inconsolata" }, "Code", "Font used in the editor."),
		Toggle("Line Numbers", true, "Shows the line number column."),
		Toggle("Line Highlight", true, "Highlights the line your cursor is on."),
		Toggle("Syntax Colors", true, "Colors keywords, strings, numbers and comments like Roblox Studio."),
		Toggle("Auto Pairs", true, "Closes brackets and quotes for you, and adds end after function, if, for and while lines."),
		Toggle("Autocomplete", true, "Suggests names while you type. Tab or Enter picks the highlighted one, Up and Down or the mouse choose another."),
		Slider("Suggestions", 4, 12, 1, 8, "How many suggestions are shown at once."),
		Mode("Accent", { "Theme", "Blue", "Purple", "Green", "Red", "Orange", "Pink", "White" }, "Theme", "Color of the header and highlights. Theme follows your Zenith theme."),
		Toggle("Capture Output", true, "Shows everything the game and your scripts print in the console page."),
		Slider("Console Lines", 50, 500, 50, 200, "How many console lines are kept."),
	},
	OnChanged = function(m, name) if m._restyle then m._restyle(name) end end,
	OnEnable = function(m)
		local Ed, V = ui.Ed, m.Values
		local Closers = Ed.Closers
		local TweenService, HttpService, LogService = game:GetService("TweenService"), game:GetService("HttpService"), game:GetService("LogService")
		local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
		-- same palette as the rest of Zenith (C_HEAD / C_ROW / C_ROWHOV) so every window looks like one product
		local K = {
			bg = rgb(18, 18, 25), side = rgb(13, 13, 19), main = rgb(18, 18, 25), edit = rgb(15, 15, 20), gut = rgb(16, 16, 22), cur = rgb(28, 28, 40),
			btn = rgb(24, 24, 32), btnHi = rgb(38, 38, 50), line = rgb(38, 38, 50), tab = rgb(46, 46, 60), dim = rgb(135, 135, 150), text = rgb(204, 204, 204),
			num = rgb(95, 95, 112), panel = rgb(22, 22, 30), pick = rgb(38, 38, 50), good = rgb(110, 210, 130), warn = rgb(255, 190, 80), bad = rgb(255, 105, 105),
		}
		local ACC = { Blue = rgb(52, 132, 255), Purple = rgb(138, 92, 246), Green = rgb(60, 200, 120), Red = rgb(235, 70, 80), Orange = rgb(255, 150, 50), Pink = rgb(240, 100, 180), White = rgb(235, 235, 240) }
		local function accentColor()
			local a = V.Accent
			if a ~= "Theme" and ACC[a] then return ACC[a] end
			return Accent()
		end
		local function lighten(c) return c:Lerp(WHITE, 0.18) end
		local codeFont = Enum.Font[V.Font] or Enum.Font.Code
		local accents = {}
		local function acc(inst, prop) accents[#accents + 1] = { inst, prop }; inst[prop] = accentColor(); return inst end
		local function paintAccents()
			local c = accentColor()
			for _, a in ipairs(accents) do if a[1].Parent then a[1][a[2]] = c end end
		end

		local W, H = 840, 480
		local vp = Camera.ViewportSize
		if vp.X < 400 then vp = Vector2.new(1280, 720) end
		W, H = math.min(W, vp.X - 40), math.min(H, vp.Y - 40)
		local HEAD, SBW, PANW = 38, 58, 180
		local CX = SBW + 14
		local CW = W - CX - 12
		local CONT_Y = HEAD + 54
		local CH = H - CONT_Y - 12
		local TOP = 26
		local EW = CW - PANW - 8
		local EDH = CH - TOP - 46

		local function hov(b, base, hi)
			b.MouseEnter:Connect(function() TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = hi }):Play() end)
			b.MouseLeave:Connect(function() TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = base }):Play() end)
		end
		local function button(parent, text, x, y, w, h, cb, primary)
			local b = New("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = K.btn, BorderSizePixel = 0, AutoButtonColor = false, Text = text, Font = FONT_B, TextSize = 12, TextColor3 = WHITE }, parent)
			New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
			New("UIStroke", { Color = K.line, Thickness = 1 }, b)
			if primary then
				b.BackgroundColor3 = accentColor()
				AddPainter(b, function() b.BackgroundColor3 = accentColor() end)
			else
				hov(b, K.btn, K.btnHi)
			end
			b.MouseButton1Click:Connect(cb)
			return b
		end

		local win = New("Frame", { Name = "ZenithExecutor", Position = m._pos or UDim2.fromOffset(math.floor((vp.X - W) / 2), math.floor((vp.Y - H) / 2)), Size = UDim2.fromOffset(W, H), BackgroundColor3 = K.main, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 10 }, ui.Gui)
		New("UICorner", { CornerRadius = UDim.new(0, 10) }, win)
		local wstroke = New("UIStroke", { Thickness = 1.5, Transparency = 0.35 }, win)
		AddPainter(wstroke, function() wstroke.Color = accentColor() end)
		m._win = win

		-- header: same bar as Player Lookup and the other windows. Drag it to move the window
		local head = New("Frame", { Size = UDim2.new(1, 0, 0, HEAD), BackgroundColor3 = K.side, BorderSizePixel = 0, ZIndex = 2 }, win)
		New("UICorner", { CornerRadius = UDim.new(0, 10) }, head)
		New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = K.side, BorderSizePixel = 0, ZIndex = 2 }, head)
		local logo = ui.DrawLogo(head, 20)
		logo.AnchorPoint = Vector2.new(0, 0.5)
		logo.Position = UDim2.new(0, 14, 0.5, -1)
		logo.ZIndex = 3
		local logoW = logo.Size.X.Offset
		New("TextLabel", { Position = UDim2.fromOffset(14 + logoW + 8, 0), Size = UDim2.new(0, 200, 1, 0), BackgroundTransparency = 1, Text = "ZENITH", Font = FONT_B, TextSize = 15, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, head)
		New("TextLabel", { Position = UDim2.fromOffset(14 + logoW + 8 + 68, 0), Size = UDim2.new(0, 200, 1, 0), BackgroundTransparency = 1, Text = "Executor", Font = FONT, TextSize = 14, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, head)
		local hline = New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0, ZIndex = 4 }, head)
		ui.StyleLine(hline, 0, head)
		local dragZone = New("Frame", { Size = UDim2.new(1, -50, 0, HEAD + 50), BackgroundTransparency = 1, ZIndex = 4 }, win)
		dragZone.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				ui.BeginDrag(win, i, function() m._pos = win.Position end)
			end
		end)
		local function ctl(text, xo)
			return New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xo, 0, HEAD / 2), Size = UDim2.fromOffset(26, 22), BackgroundTransparency = 1, Text = text, Font = FONT_B, TextSize = 14, TextColor3 = WHITE, ZIndex = 5 }, win)
		end
		local closeB = ctl("X", -8)
		closeB.TextColor3 = C_LIGHT

		-- sidebar
		local side = New("Frame", { Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(0, SBW, 1, -HEAD), BackgroundColor3 = K.side, BorderSizePixel = 0 }, win)
		local title = New("TextLabel", { Position = UDim2.fromOffset(CX, HEAD + 6), Size = UDim2.fromOffset(260, 44), BackgroundTransparency = 1, Text = "Execution", Font = Enum.Font.SourceSansLight, TextSize = 34, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, win)
		local statL = New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, HEAD + 18), Size = UDim2.new(1, -(CX + 270) - 14, 0, 22), BackgroundTransparency = 1, Text = "Ready", Font = FONT, TextSize = 12, TextColor3 = K.dim, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd }, win)
		local function Status(text, good)
			statL.Text = text
			statL.TextColor3 = good == false and K.bad or K.dim
		end

		-- side tab (opens and closes the window)
		local tab = New("TextButton", { Name = "ZenithExecutorTab", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(18, 70), BackgroundColor3 = K.side, BorderSizePixel = 0, Text = "<", Font = FONT_B, TextSize = 14, TextColor3 = WHITE, ZIndex = 11, AutoButtonColor = true }, ui.Gui)
		New("UICorner", { CornerRadius = UDim.new(0, 6) }, tab)
		acc(New("Frame", { Size = UDim2.new(0, 2, 1, 0), BorderSizePixel = 0 }, tab), "BackgroundColor3")
		m._tab = tab
		local function setOpen(open)
			win.Visible = open
			if open then ui.Pop(win) end
			tab.Text = open and "<" or ">"
		end
		tab.MouseButton1Click:Connect(function() setOpen(not win.Visible) end)
		closeB.MouseButton1Click:Connect(function() setOpen(false) end)

		-- one container per page, all the same size
		local pages = {}
		for _, k in ipairs({ "exec", "console", "hub", "snip", "mods", "set" }) do
			pages[k] = New("Frame", { Name = k, Position = UDim2.fromOffset(CX, CONT_Y), Size = UDim2.fromOffset(CW, CH), BackgroundTransparency = 1, Visible = false }, win)
		end
		local setPage

		-- ================================================================================================
		-- console
		-- ================================================================================================
		local pgC = pages.console
		m._log = m._log or {}
		local filters = { out = true, warn = true, err = true }
		local logScroll = New("ScrollingFrame", { Size = UDim2.fromOffset(CW, CH - 84), BackgroundColor3 = K.edit, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = K.tab, CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y }, pgC)
		New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, logScroll)
		New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingRight = UDim.new(0, 8) }, logScroll)
		local KIND = { out = K.text, info = rgb(120, 170, 255), warn = K.warn, err = K.bad }
		local logId = 0
		local function addLineGui(e)
			e.gui = New("TextLabel", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = e.text, Font = Enum.Font.Code, TextSize = 12, TextColor3 = KIND[e.kind] or K.text, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = e.id, Visible = filters[e.kind == "info" and "out" or e.kind] ~= false }, logScroll)
		end
		local function log(text, kind)
			logId += 1
			local e = { id = logId, text = os.date("%H:%M:%S") .. "  " .. tostring(text):sub(1, 1500), kind = kind or "out" }
			m._log[#m._log + 1] = e
			local cap = V["Console Lines"] or 200
			while #m._log > cap do
				local old = table.remove(m._log, 1)
				if old.gui then old.gui:Destroy() end
			end
			addLineGui(e)
			task.defer(function() if logScroll.Parent then logScroll.CanvasPosition = Vector2.new(0, 1e6) end end)
		end
		local function kindOf(t)
			if t == Enum.MessageType.MessageWarning then return "warn" end
			if t == Enum.MessageType.MessageError then return "err" end
			if t == Enum.MessageType.MessageInfo then return "info" end
			return "out"
		end
		if #m._log == 0 then
			pcall(function()
				local hist = LogService:GetLogHistory()
				for i = math.max(1, #hist - 40), #hist do log(hist[i].message, kindOf(hist[i].messageType)) end
			end)
		else
			for _, e in ipairs(m._log) do addLineGui(e) end
		end
		Hook(m, LogService.MessageOut, function(msg, typ)
			if V["Capture Output"] then log(msg, kindOf(typ)) end
		end)

		local function cmdBox()
			local b = New("TextBox", { Position = UDim2.fromOffset(0, CH - 76), Size = UDim2.fromOffset(CW, 30), BackgroundColor3 = K.edit, BorderSizePixel = 0, ClearTextOnFocus = false, Font = Enum.Font.Code, TextSize = 13, TextColor3 = WHITE, PlaceholderText = "Run a line of Lua here and press Enter", PlaceholderColor3 = K.dim, Text = "", TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true }, pgC)
			New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
			New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, b)
			return b
		end
		local cmd = cmdBox()
		local runSource
		cmd.FocusLost:Connect(function(enter)
			if not enter or cmd.Text:match("^%s*$") then return end
			local src = cmd.Text
			cmd.Text = ""
			log("> " .. src, "info")
			runSource(src, "command")
			cmd:CaptureFocus()
		end)
		button(pgC, "Clear", 0, CH - 38, 90, 32, function()
			for _, e in ipairs(m._log) do if e.gui then e.gui:Destroy() end end
			table.clear(m._log)
		end)
		button(pgC, "Copy", 98, CH - 38, 90, 32, function()
			if type(setclipboard) ~= "function" then return Status("This executor has no setclipboard", false) end
			local out = {}
			for _, e in ipairs(m._log) do out[#out + 1] = e.text end
			setclipboard(table.concat(out, "\n"))
			Status("Copied the console")
		end)
		local function filterBtn(label, key, x)
			local b
			local function paint() b.BackgroundColor3 = filters[key] and K.tab or K.btn end
			b = button(pgC, label, x, CH - 38, 90, 32, function()
				filters[key] = not filters[key]
				paint()
				for _, e in ipairs(m._log) do
					if e.gui then e.gui.Visible = filters[e.kind == "info" and "out" or e.kind] ~= false end
				end
			end)
			paint()
		end
		filterBtn("Output", "out", CW - 3 * 98 + 8)
		filterBtn("Warnings", "warn", CW - 2 * 98 + 8)
		filterBtn("Errors", "err", CW - 98 + 8)

		-- ================================================================================================
		-- editor (execution page)
		-- ================================================================================================
		local pgE = pages.exec
		local function gw() return V["Line Numbers"] and 46 or 0 end
		local tabHolder = New("Frame", { Size = UDim2.fromOffset(EW, 22), BackgroundTransparency = 1 }, pgE)
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tabHolder)
		local edit = New("Frame", { Position = UDim2.fromOffset(0, TOP), Size = UDim2.fromOffset(EW, EDH), BackgroundColor3 = K.edit, BorderSizePixel = 0, ClipsDescendants = true }, pgE)
		New("UICorner", { CornerRadius = UDim.new(0, 6) }, edit)
		local gutter = New("Frame", { Size = UDim2.new(0, 46, 1, 0), BackgroundColor3 = K.gut, BorderSizePixel = 0, ClipsDescendants = true }, edit)
		local gutLbl = New("TextLabel", { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, -10, 0, 20), BackgroundTransparency = 1, Font = codeFont, TextSize = 14, TextColor3 = K.num, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, Text = "1" }, gutter)
		local scroll = New("ScrollingFrame", { Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -46, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = K.tab, CanvasSize = UDim2.fromOffset(0, 0), ScrollingDirection = Enum.ScrollingDirection.XY, ElasticBehavior = Enum.ElasticBehavior.Never }, edit)
		local curLine = New("Frame", { Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(100, 16), BackgroundColor3 = K.cur, BorderSizePixel = 0, ZIndex = 0 }, scroll)
		local box = New("TextBox", { Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(100, 100), BackgroundTransparency = 1, MultiLine = true, ClearTextOnFocus = false, TextWrapped = false, Font = codeFont, TextSize = 14, TextColor3 = K.text, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", ZIndex = 1 }, scroll)
		-- the colored copy of the text is drawn on top of the real box
		local hl = New("TextLabel", { Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(100, 100), BackgroundTransparency = 1, RichText = true, TextWrapped = false, Font = codeFont, TextSize = 14, TextColor3 = K.text, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", ZIndex = 2, Active = false }, scroll)

		-- size of one character, so the cursor and the suggestion list can be placed
		local charW, lineH = 8, 16
		local function measure()
			local ts = V["Text Size"]
			local one = Ed.TextService:GetTextSize("AAAAAAAAAA", ts, codeFont, Vector2.new(100000, 100000))
			local two = Ed.TextService:GetTextSize("A\nA", ts, codeFont, Vector2.new(100000, 100000))
			charW, lineH = one.X / 10, two.Y / 2
			if charW < 3 or lineH < 4 then charW, lineH = ts * 0.55, ts + 2 end
		end

		local busy, prevText, lastCursor = false, "", 1
		local ROWH = 22
		local function rowsMax() return math.clamp(math.floor(V.Suggestions or 8), 3, 14) end
		local KCOL = { ["local"] = rgb(204, 204, 204), func = rgb(253, 251, 172), child = rgb(150, 220, 150), prop = rgb(97, 161, 241), event = rgb(255, 198, 0), method = rgb(190, 140, 240), enum = rgb(255, 198, 0), global = rgb(132, 214, 247), class = rgb(132, 214, 247), keyword = rgb(248, 109, 124) }
		local KLET = { ["local"] = "v", func = "f", child = "o", prop = "p", event = "e", method = "m", enum = "n", global = "g", class = "c", keyword = "k" }
		local popup = New("Frame", { Visible = false, Size = UDim2.fromOffset(220, 20), BackgroundColor3 = K.main, BorderSizePixel = 0, ZIndex = 5 }, edit)
		New("UICorner", { CornerRadius = UDim.new(0, 6) }, popup)
		New("UIStroke", { Color = K.line, Thickness = 1 }, popup)
		New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, popup)
		local sugg, sel, top, suggKey, quietAt, lastRes, navAt = {}, 1, 1, "", 0, nil, 0
		local rows = {}
		local NORMC = K.main

		local queueRefresh
		local function setText(text, cursor)
			busy = true
			box.Text = text
			box.CursorPosition = math.clamp(cursor, 1, #text + 1)
			prevText = text
			lastCursor = math.clamp(cursor, 1, #text + 1)
			busy = false
			if queueRefresh then queueRefresh() end
		end
		local function hidePopup() popup.Visible = false; sugg = {}; suggKey = ""; lastRes = nil end

		local function cursorLC()
			local cur = box.CursorPosition
			if cur < 1 then return nil end
			local before = box.Text:sub(1, cur - 1)
			local _, nl = before:gsub("\n", "")
			local lastNL = before:match(".*()\n") or 0
			return nl, #before - lastNL
		end

		local function placeLine()
			local l = cursorLC()
			if l then curLine.Position = UDim2.fromOffset(0, 2 + l * lineH) end
			curLine.Size = UDim2.fromOffset(box.Size.X.Offset, lineH)
			curLine.Visible = V["Line Highlight"] ~= false
		end

		local function fit()
			local tb = box.TextBounds
			local vw, vh = scroll.AbsoluteSize.X, scroll.AbsoluteSize.Y
			local w, h = math.max(tb.X + 40, vw - 14), math.max(tb.Y + 30, vh - 4)
			box.Size = UDim2.fromOffset(w, h)
			hl.Size = box.Size
			scroll.CanvasSize = UDim2.fromOffset(w + 8, h + 4)
			placeLine()
		end

		local function reveal()
			local l, c = cursorLC()
			if not l then return end
			local x, y = c * charW + 4, l * lineH + 2
			local pos = scroll.CanvasPosition
			local vw, vh = scroll.AbsoluteSize.X, scroll.AbsoluteSize.Y
			local nx, ny = pos.X, pos.Y
			if y < ny then ny = y elseif y + lineH + 10 > ny + vh then ny = y + lineH + 10 - vh end
			if x < nx then nx = math.max(0, x - 24) elseif x + 36 > nx + vw then nx = x + 36 - vw end
			if nx ~= pos.X or ny ~= pos.Y then scroll.CanvasPosition = Vector2.new(math.max(0, nx), math.max(0, ny)) end
		end

		local function accept(it)
			local res = lastRes
			if not res or not it then return hidePopup() end
			local text, cur = box.Text, box.CursorPosition
			local startIdx, ins, newCur = res.ws, it.s, nil
			if it.snip then
				ins = it.snip
				newCur = startIdx + it.snipCur - 1
			elseif it.bracket and res.sep == "." then
				startIdx = res.ws - 1
				ins = '["' .. it.s:gsub('"', '\\"') .. '"]'
			elseif it.call and not res.str and text:sub(cur, cur) ~= "(" then
				ins = it.s .. "()"
				newCur = startIdx + #it.s + 1   -- between the parentheses
			end
			newCur = newCur or (startIdx + #ins)
			quietAt = os.clock()
			setText(text:sub(1, startIdx - 1) .. ins .. text:sub(cur), newCur)
			hidePopup()
		end

		local function paintRows()
			local sc = accentColor():Lerp(K.main, 0.45)
			for r, row in ipairs(rows) do
				row.b.BackgroundColor3 = (top + r - 1 == sel) and sc or NORMC
			end
		end
		local function drawPopup()
			for _, row in ipairs(rows) do row.b:Destroy() end
			rows = {}
			local n = math.min(rowsMax(), #sugg - top + 1)
			local longest = 12
			for k = top, top + n - 1 do longest = math.max(longest, #sugg[k].s) end
			local width = math.clamp(longest * charW + 56, 210, 400)
			for r = 1, n do
				local idx = top + r - 1
				local it = sugg[idx]
				local b = New("TextButton", { Size = UDim2.new(1, 0, 0, ROWH), BackgroundColor3 = NORMC, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = r, ZIndex = 6 }, popup)
				New("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.fromOffset(16, ROWH), BackgroundTransparency = 1, Text = KLET[it.kind] or "?", Font = FONT_B, TextSize = 12, TextColor3 = KCOL[it.kind] or WHITE, ZIndex = 7 }, b)
				New("TextLabel", { Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -32, 1, 0), BackgroundTransparency = 1, Text = it.s, Font = Enum.Font.Code, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 }, b)
				b.MouseMoved:Connect(function() sel = idx; paintRows() end)
				b.MouseButton1Down:Connect(function()
					accept(it)
					task.defer(function() box:CaptureFocus() end)
				end)
				rows[r] = { b = b }
			end
			popup.Size = UDim2.fromOffset(width, n * ROWH)
			paintRows()
		end

		local function updatePopup()
			if os.clock() - navAt < 0.15 then return end
			-- a Tab or Enter was just typed: leave the list alone so the key can pick from it
			local cur = box.CursorPosition
			local lastCh = cur > 1 and box.Text:sub(cur - 1, cur - 1) or ""
			if lastCh == "\t" or lastCh == "\n" then return end
			if not V.Autocomplete or not box:IsFocused() or os.clock() - quietAt < 0.2 then return hidePopup() end
			local ok, res = pcall(Ed.Complete, box.Text, cur)
			if not ok or not res or #res.items == 0 then return hidePopup() end
			if #res.items == 1 and res.items[1].s == res.word then return hidePopup() end
			local names = {}
			for k = 1, math.min(#res.items, 12) do names[k] = res.items[k].s end
			local key = table.concat(names, ",") .. "#" .. #res.items .. "@" .. res.ws
			lastRes = res
			if key ~= suggKey then sugg, sel, top, suggKey = res.items, 1, 1, key else sugg = res.items end
			-- put the list under the cursor
			local l, c = cursorLC()
			local lines = select(2, box.Text:gsub("\n", "")) + 1
			local lh = lineH
			if lines > 1 and box.TextBounds.Y > 0 then
				local measured = box.TextBounds.Y / lines
				if measured > lineH * 0.8 and measured < lineH * 1.5 then lh = measured end
			end
			drawPopup()
			local cp = scroll.CanvasPosition
			local x = gw() + 4 + (c - #res.word) * charW - cp.X
			local y = 2 + (l + 1) * lh - cp.Y + 2
			local h, w = popup.Size.Y.Offset, popup.Size.X.Offset
			if y + h > EDH then y = 2 + l * lh - cp.Y - h - 2 end
			x = math.clamp(x, 0, math.max(0, EW - w - 6))
			popup.Position = UDim2.fromOffset(math.floor(x), math.floor(math.max(0, y)))
			popup.Visible = true
		end

		local refreshQueued = false
		local function refresh()
			local src = box.Text
			local colored = false
			if V["Syntax Colors"] and #src < 60000 then
				local ok, rich = pcall(Ed.Highlight, src)
				if ok then hl.Text = rich; colored = true end
			end
			hl.Visible = colored
			local _, nl = src:gsub("\n", "")
			local lines = nl + 1
			local nums = table.create(lines)
			for i = 1, lines do nums[i] = i end
			gutLbl.Text = table.concat(nums, "\n")
			gutLbl.Size = UDim2.new(1, -10, 0, lines * lineH + 4)
			fit()
			local c0 = box.CursorPosition
			if c0 >= 1 then lastCursor = c0 end
			reveal()
			updatePopup()
		end
		queueRefresh = function()
			if #box.Text < 4000 then return refresh() end
			if refreshQueued then return end
			refreshQueued = true
			task.delay(0.08, function() refreshQueued = false; if box.Parent then refresh() end end)
		end

		-- ---- typing helpers --------------------------------------------------------------------------------------
		local function typed(new, cur, ch)
			local nxt, prv = new:sub(cur, cur), new:sub(cur - 2, cur - 2)
			if ch == "\t" then
				local base = new:sub(1, cur - 2) .. new:sub(cur)
				-- Tab picks the highlighted suggestion; with no list open it still tries to complete the word
				if popup.Visible and sugg[sel] then
					setText(base, cur - 1)
					accept(sugg[sel])
					return true
				end
				if V.Autocomplete then
					local ok, res = pcall(Ed.Complete, base, cur - 1)
					if ok and res and #res.items > 0 and not (#res.items == 1 and res.items[1].s == res.word) then
						setText(base, cur - 1)
						lastRes = res
						accept(res.items[1])
						return true
					end
				end
				setText(new:sub(1, cur - 2) .. "    " .. new:sub(cur), cur + 3)
				return true
			end
			if ch == "\n" then
				if popup.Visible and sugg[sel] then
					setText(new:sub(1, cur - 2) .. new:sub(cur), cur - 1)
					accept(sugg[sel])
					return true
				end
				local before = new:sub(1, cur - 2)
				local lineStart = before:match(".*\n()") or 1
				local linePre = before:sub(lineStart)
				local indent = linePre:match("^ *")
				local trimmed = (linePre:gsub("%s+$", ""))
				local restEnd = new:find("\n", cur, true)
				local rest = new:sub(cur, (restEnd or (#new + 1)) - 1)
				local after = new:sub(restEnd or (#new + 1))
				local last = trimmed:sub(-1)
				local add = V["Auto Pairs"] and Ed.Opens(trimmed) or nil
				local deeper = add ~= nil or last == "{" or last == "(" or last == "["
				local inner = indent .. (deeper and "    " or "")
				if add == "end" or add == "until " then
					if Ed.Unclosed(new:sub(1, cur - 2) .. new:sub(cur)) > 0 then
						-- close any parenthesis the line left open: Connect(function() gets "end)", not just "end"
						local sp = Ed.Strip(trimmed)
						local _, o = sp:gsub("%(", "")
						local _, c2 = sp:gsub("%)", "")
						local have = #(rest:match("^%)*") or "")
						local extra = string.rep(")", math.max(0, o - c2 - have))
						local text = new:sub(1, cur - 1) .. inner .. "\n" .. indent .. add .. extra .. rest .. after
						setText(text, cur + #inner)
						return true
					end
				end
				local closer = ({ ["{"] = "}", ["("] = ")", ["["] = "]" })[last]
				if V["Auto Pairs"] and closer and rest:sub(1, 1) == closer then
					setText(new:sub(1, cur - 1) .. inner .. "\n" .. indent .. new:sub(cur), cur + #inner)
				else
					setText(new:sub(1, cur - 1) .. inner .. new:sub(cur), cur + #inner)
				end
				return true
			end
			if not V["Auto Pairs"] then return false end
			if Closers[ch] and nxt == ch then
				-- typing a closer over the one that is already there
				setText(new:sub(1, cur - 1) .. new:sub(cur + 1), cur)
				return true
			end
			local close = Ed.Pairs[ch]
			if close then
				if (ch == '"' or ch == "'") and (prv:match("[%w_]") or nxt:match("[%w_]")) then return false end
				if close ~= ch and not (nxt == "" or nxt:match("[%s%)%]}%,;\"']")) then return false end
				setText(new:sub(1, cur - 1) .. close .. new:sub(cur), cur)
				return true
			end
			return false
		end

		local function edit1()
			local new, cur = box.Text, box.CursorPosition
			local prev = prevText
			if cur < 1 then return false end
			local dl = #new - #prev
			if dl == 1 then
				if new:sub(1, cur - 2) .. new:sub(cur) ~= prev then return false end
				return typed(new, cur, new:sub(cur - 1, cur - 1))
			elseif dl == -1 and V["Auto Pairs"] then
				-- backspace on an opener that has its closer right behind it removes both
				local del, nx = prev:sub(cur, cur), new:sub(cur, cur)
				if Ed.Pairs[del] and Ed.Pairs[del] == nx and prev:sub(1, cur - 1) .. prev:sub(cur + 1) == new then
					setText(new:sub(1, cur - 1) .. new:sub(cur + 1), cur)
					return true
				end
			end
			return false
		end

		box:GetPropertyChangedSignal("Text"):Connect(function()
			if busy then return end
			local new = box.Text
			if new ~= prevText then
				if new:find("\r", 1, true) then setText((new:gsub("\r", "")), box.CursorPosition) end
				if not edit1() then prevText = box.Text end
			end
			queueRefresh()
		end)
		box:GetPropertyChangedSignal("TextBounds"):Connect(fit)
		box:GetPropertyChangedSignal("CursorPosition"):Connect(function()
			if busy or box.CursorPosition < 1 then return end
			lastCursor = box.CursorPosition
			reveal()
			placeLine()
			updatePopup()
		end)
		box.FocusLost:Connect(function() task.delay(0.15, function() if not box:IsFocused() then hidePopup() end end) end)
		scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			gutLbl.Position = UDim2.fromOffset(0, 2 - scroll.CanvasPosition.Y)
			if popup.Visible then updatePopup() end
		end)

		-- ---- script tabs -----------------------------------------------------------------------------------------
		local tabs = m._tabs
		local TABFILE = ui.Dir .. "/ExecutorTabs.json"
		if not tabs and ui.CanFS then
			-- bring back whatever was open last time, saved or not
			pcall(function()
				if not isfile(TABFILE) then return end
				local d = HttpService:JSONDecode(readfile(TABFILE))
				if type(d.mod) == "string" then m._modDoc = d.mod end
				if type(d.modFile) == "string" then m._modFile = d.modFile end
				local kept = {}
				for _, t in ipairs(d.tabs) do
					if type(t.name) == "string" and type(t.text) == "string" and #kept < 8 then
						kept[#kept + 1] = { name = t.name, text = t.text, path = type(t.path) == "string" and t.path or nil }
					end
				end
				if #kept > 0 then
					tabs = kept
					m._tabs, m._cur, m._count = kept, math.clamp(tonumber(d.cur) or 1, 1, #kept), tonumber(d.count) or #kept
				end
			end)
		end
		if not tabs then
			tabs = { { name = "Script", text = "-- Zenith Executor\n\nprint(\"Hello from Zenith\")\n" } }
			m._tabs, m._cur, m._count = tabs, 1, 1
		end
		local cur = m._cur or 1
		local renderTabs
		local inMods = false -- the editor is showing the custom module document
		local function persist()
			if inMods then m._modDoc = box.Text else tabs[cur].text = box.Text end
			if not ui.CanFS then return end
			pcall(function() ui.WriteFile(TABFILE, HttpService:JSONEncode({ tabs = tabs, cur = cur, count = m._count, mod = m._modDoc, modFile = m._modFile })) end)
		end
		local function loadTab(i)
			cur, m._cur = i, i
			setText(tabs[i].text, 1)
			scroll.CanvasPosition = Vector2.zero
			hidePopup()
			renderTabs()
			persist()
		end
		local function switchTab(i)
			if i == cur or not tabs[i] then return end
			tabs[cur].text = box.Text
			loadTab(i)
		end
		local function addTab(name, text, path)
			tabs[cur].text = box.Text
			m._count = (m._count or #tabs) + 1
			tabs[#tabs + 1] = { name = name or ("Script " .. m._count), text = text or "", path = path }
			loadTab(#tabs)
		end
		local function closeTab(i)
			if #tabs <= 1 then return end
			tabs[cur].text = box.Text
			table.remove(tabs, i)
			if cur > i or cur > #tabs then cur = math.max(1, cur - 1) end
			loadTab(cur)
		end
		renderTabs = function()
			for _, c in ipairs(tabHolder:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
			for i, t in ipairs(tabs) do
				local active = i == cur
				local nameW = math.clamp(#t.name * 7 + 20, 56, 140)
				local b = New("TextButton", { Size = UDim2.fromOffset(nameW + (#tabs > 1 and 18 or 0), 22), BackgroundColor3 = active and K.tab or K.btn, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = i }, tabHolder)
				New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
				if active then acc(New("Frame", { Position = UDim2.new(0, 6, 1, -2), Size = UDim2.new(1, -12, 0, 2), BorderSizePixel = 0 }, b), "BackgroundColor3") end
				New("TextLabel", { Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -(#tabs > 1 and 28 or 12), 1, 0), BackgroundTransparency = 1, Text = t.name, Font = FONT, TextSize = 12, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, b)
				b.MouseButton1Click:Connect(function() switchTab(i) end)
				if #tabs > 1 then
					local x = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -3, 0.5, 0), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, Text = "x", Font = FONT_B, TextSize = 12, TextColor3 = K.dim }, b)
					x.MouseButton1Click:Connect(function() closeTab(i) end)
				end
			end
			if #tabs < 8 then
				local p = New("TextButton", { Size = UDim2.fromOffset(24, 22), BackgroundColor3 = K.btn, BorderSizePixel = 0, AutoButtonColor = false, Text = "+", Font = FONT_B, TextSize = 14, TextColor3 = WHITE, LayoutOrder = #tabs + 1 }, tabHolder)
				New("UICorner", { CornerRadius = UDim.new(0, 6) }, p)
				hov(p, K.btn, K.btnHi)
				p.MouseButton1Click:Connect(function() addTab() end)
			end
		end

		-- ---- running ---------------------------------------------------------------------------------------------
		runSource = function(src, label)
			if src:match("^%s*$") then return Status("Nothing to run", false) end
			if type(loadstring) ~= "function" then
				log("This executor has no loadstring, so scripts can't be run here", "err")
				return Status("This executor has no loadstring", false)
			end
			local fn, err = loadstring(src)
			if not fn then
				log("Compile error in " .. label .. ": " .. tostring(err), "err")
				return Status("Error: " .. tostring(err), false)
			end
			Status("Running " .. label .. "...")
			log("Running " .. label .. "...", "info")
			task.spawn(function()
				local t0 = os.clock()
				local ok, e = pcall(fn)
				if ok then Status(("Finished %s in %.1f ms"):format(label, (os.clock() - t0) * 1000))
				else
					log("Runtime error in " .. label .. ": " .. tostring(e), "err")
					Status("Runtime error: " .. tostring(e), false)
				end
			end)
		end
		function m._run() persist(); runSource(box.Text, "script") end
		box.FocusLost:Connect(persist)

		-- ---- saved scripts list (right of the editor) -------------------------------------------------------------
		local panel = New("ScrollingFrame", { Position = UDim2.fromOffset(EW + 8, TOP), Size = UDim2.fromOffset(PANW, EDH), BackgroundColor3 = K.panel, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = K.tab, CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y }, pgE)
		New("UICorner", { CornerRadius = UDim.new(0, 6) }, panel)
		New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, panel)
		New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, panel)
		local selPath, selName
		local fillPanel
		local function collect()
			local files, seen = {}, {}
			if type(listfiles) ~= "function" then return files end
			pcall(function()
				for _, f in ipairs(listfiles(Ed.DIR)) do
					local nm = tostring(f):match("([^/\\]+)$")
					local e = (nm and nm:match("%.(%w+)$") or ""):lower()
					if nm and (e == "txt" or e == "lua" or e == "luau") and not seen[nm] then
						seen[nm] = true
						files[#files + 1] = { name = nm, path = tostring(f) }
					end
				end
			end)
			table.sort(files, function(a, b) return a.name:lower() < b.name:lower() end)
			return files
		end
		-- a safe file name, without the extension
		local function cleanName(n)
			n = tostring(n or ""):gsub("%.[Ll][Uu][Aa][Uu]?$", ""):gsub("%.[Tt][Xx][Tt]$", "")
			n = n:gsub("[/\\]", " "):gsub("[^%w _%-]", ""):gsub("%s+", " "):gsub("^ ", ""):sub(1, 40):gsub(" $", "")
			return n ~= "" and n or "script"
		end
		-- writes a new file without ever replacing a different one: "name", "name 2", "name 3"...
		local function saveNew(dir, name, data)
			if type(writefile) ~= "function" or type(isfile) ~= "function" or type(makefolder) ~= "function" or type(isfolder) ~= "function" then
				return nil, "This executor can't write files"
			end
			name = cleanName(name)
			local final, path, n = name, dir .. "/" .. name .. ".lua", 1
			local ok, err = pcall(function()
				Ed.EnsureDirs(path)
				while isfile(path) and readfile(path) ~= data do
					n += 1
					final = name .. " " .. n
					path = dir .. "/" .. final .. ".lua"
				end
				writefile(path, data)
			end)
			if not ok then return nil, "Save failed: " .. tostring(err) end
			return path, final
		end
		local prompt
		local function askName(heading, default, done)
			if prompt then prompt:Destroy() end
			local f = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(300, 112), BackgroundColor3 = K.main, BorderSizePixel = 0, ZIndex = 40, Active = true }, win)
			prompt = f
			New("UICorner", { CornerRadius = UDim.new(0, 8) }, f)
			acc(New("UIStroke", { Thickness = 1 }, f), "Color")
			New("TextLabel", { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 22), BackgroundTransparency = 1, Text = heading, Font = FONT_B, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41 }, f)
			local tb = New("TextBox", { Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 30), BackgroundColor3 = K.edit, BorderSizePixel = 0, ClearTextOnFocus = false, Font = FONT, TextSize = 13, TextColor3 = WHITE, Text = default or "", PlaceholderText = "Name", PlaceholderColor3 = K.dim, ZIndex = 41 }, f)
			New("UICorner", { CornerRadius = UDim.new(0, 6) }, tb)
			local function finish(ok)
				if prompt ~= f then return end
				local text = tb.Text
				prompt = nil
				f:Destroy()
				if ok then done(text) end
			end
			local a = button(f, "Save", 12, 72, 134, 30, function() finish(true) end, true)
			local b = button(f, "Cancel", 154, 72, 134, 30, function() finish(false) end)
			a.ZIndex, b.ZIndex = 41, 41
			tb.FocusLost:Connect(function(enter) if enter then finish(true) end end)
			tb:CaptureFocus()
		end
		local function renameFile(f)
			askName("Rename script", cleanName(f.name), function(text)
				if cleanName(text) == cleanName(f.name) then return end
				local ok, data = pcall(readfile, f.path)
				if not ok or type(data) ~= "string" then return Status("Could not read " .. f.name, false) end
				local path, final = saveNew(Ed.DIR, text, data)
				if not path then return Status(final, false) end
				if type(delfile) == "function" then pcall(delfile, f.path) end
				for _, t in ipairs(tabs) do if t.path == f.path then t.path, t.name = path, final end end
				if selPath == f.path then selPath, selName = path, final .. ".lua" end
				renderTabs(); fillPanel(); persist()
				Status(type(delfile) == "function" and ("Renamed to " .. final) or ("Saved a copy as " .. final .. " (this executor can't delete files)"))
			end)
		end
		local function openFile(p, label)
			if type(readfile) ~= "function" then return Status("This executor can't read files", false) end
			-- already open: just go to that tab
			for i, t in ipairs(tabs) do
				if t.path == p then switchTab(i) return Status("Switched to " .. label) end
			end
			local ok, data = pcall(readfile, p)
			if not ok or type(data) ~= "string" then return Status("Could not read " .. label, false) end
			data = data:gsub("\r", "")
			if tabs[cur].text:match("^%s*$") and box.Text:match("^%s*$") then
				tabs[cur].name, tabs[cur].path = label, p
				setText(data, 1)
				renderTabs()
			else
				addTab(label, data, p)
			end
			Status("Opened " .. p)
		end
		local menu
		local function closeMenu() if menu then menu:Destroy() menu = nil end end
		local function openMenu(f, x, y)
			closeMenu()
			local opts = {
				{ "Load", function() openFile(f.path, f.name) end },
				{ "Execute", function()
					local ok, data = pcall(readfile, f.path)
					if ok and type(data) == "string" then runSource(data, f.name) else Status("Could not read " .. f.name, false) end
				end },
				{ "Rename", function() renameFile(f) end },
				{ "Delete", function()
					if type(delfile) ~= "function" then return Status("This executor has no delfile", false) end
					local ok = pcall(delfile, f.path)
					if ok then
						if selPath == f.path then selPath, selName = nil, nil end
						for _, t in ipairs(tabs) do if t.path == f.path then t.path = nil end end
						Status("Deleted " .. f.name)
						fillPanel()
					else
						Status("Could not delete " .. f.name, false)
					end
				end },
			}
			local wp = win.AbsolutePosition
			menu = New("Frame", { Position = UDim2.fromOffset(x - wp.X, y - wp.Y), Size = UDim2.fromOffset(120, #opts * 26 + 6), BackgroundColor3 = K.main, BorderSizePixel = 0, ZIndex = 30 }, win)
			New("UICorner", { CornerRadius = UDim.new(0, 6) }, menu)
			New("UIStroke", { Color = K.tab, Thickness = 1 }, menu)
			for i, o in ipairs(opts) do
				local b = New("TextButton", { Position = UDim2.fromOffset(3, 3 + (i - 1) * 26), Size = UDim2.new(1, -6, 0, 24), BackgroundColor3 = K.main, BorderSizePixel = 0, AutoButtonColor = false, Text = "  " .. o[1], Font = FONT, TextSize = 13, TextColor3 = o[1] == "Delete" and K.bad or WHITE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 31 }, menu)
				New("UICorner", { CornerRadius = UDim.new(0, 3) }, b)
				hov(b, K.main, K.btn)
				b.MouseButton1Click:Connect(function() closeMenu(); o[2]() end)
			end
		end
		Hook(m, UIS.InputBegan, function(i, gpe)
			if menu and i.UserInputType == Enum.UserInputType.MouseButton1 then
				task.defer(function()
					-- let a click on a menu item go through first
					RunService.RenderStepped:Wait()
					closeMenu()
				end)
			end
		end)
		fillPanel = function()
			closeMenu()
			for _, c in ipairs(panel:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
			New("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "SAVED SCRIPTS", Font = FONT_B, TextSize = 11, TextColor3 = K.dim, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 0 }, panel)
			local files = collect()
			if #files == 0 then
				New("TextLabel", { Size = UDim2.new(1, -4, 0, 60), BackgroundTransparency = 1, Text = "Nothing saved yet. Save puts scripts in Zenith/Scripts, and so does Save in the Script Hub.", Font = FONT, TextSize = 12, TextColor3 = K.dim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 1 }, panel)
			end
			for i, f in ipairs(files) do
				local picked = selPath == f.path
				local b = New("TextButton", { Size = UDim2.new(1, -2, 0, 24), BackgroundColor3 = picked and K.pick or K.panel, BorderSizePixel = 0, AutoButtonColor = false, Text = "  " .. f.name, Font = FONT, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = i }, panel)
				New("UICorner", { CornerRadius = UDim.new(0, 3) }, b)
				if not picked then hov(b, K.panel, K.btn) end
				b.MouseButton2Click:Connect(function()
					selPath, selName = f.path, f.name
					local mp = ui.MousePos()
					openMenu(f, mp.X, mp.Y)
				end)
				b.MouseButton1Click:Connect(function()
					if selPath == f.path then openFile(f.path, f.name) else selPath, selName = f.path, f.name; fillPanel() end
				end)
			end
		end

		-- ---- arrows in the suggestion list / Escape --------------------------------------------------------------
		Hook(m, UIS.InputBegan, function(i)
			if not box:IsFocused() then return end
			if i.KeyCode == Enum.KeyCode.Escape then hidePopup() return end
			if popup.Visible and #sugg > 0 and (i.KeyCode == Enum.KeyCode.Up or i.KeyCode == Enum.KeyCode.Down) then
				local keep = box.CursorPosition
				navAt = os.clock()
				if i.KeyCode == Enum.KeyCode.Down then sel = sel % #sugg + 1 else sel = (sel - 2) % #sugg + 1 end
				local rm = rowsMax()
				if sel < top then top = sel elseif sel > top + rm - 1 then top = sel - rm + 1 end
				drawPopup()
				-- the arrow key also moved the caret; put it back
				task.spawn(function()
					RunService.RenderStepped:Wait()
					if box:IsFocused() then
						busy = true
						box.CursorPosition = keep
						busy = false
					end
				end)
			end
		end)

		-- ---- bottom buttons --------------------------------------------------------------------------------------
		local GAP, BY = 6, CH - 34
		local BW = math.min(92, math.floor((EW - 5 * GAP) / 6))
		local function bx(i) return (i - 1) * (BW + GAP) end
		button(pgE, "Execute", bx(1), BY, BW, 32, function() m._run() end, true)
		button(pgE, "Clear", bx(2), BY, BW, 32, function() setText("", 1); Status("Cleared"); box:CaptureFocus() end)
		button(pgE, "Open File", bx(3), BY, BW, 32, function()
			if selPath then openFile(selPath, selName) else Status("Click a script in the list first", false) end
		end)
		button(pgE, "Execute File", bx(4), BY, BW, 32, function()
			if not selPath then return Status("Click a script in the list first", false) end
			if type(readfile) ~= "function" then return Status("This executor can't read files", false) end
			local ok, data = pcall(readfile, selPath)
			if ok and type(data) == "string" then runSource(data, selName) else Status("Could not read " .. selName, false) end
		end)
		local function saveAs()
			local t = tabs[cur]
			askName("Save script as", cleanName(t.name), function(name)
				local path, final = saveNew(Ed.DIR, name, box.Text)
				if not path then return Status(final, false) end
				t.path, t.name = path, final
				selPath, selName = path, final .. ".lua"
				renderTabs(); fillPanel(); persist()
				Status("Saved to " .. path)
			end)
		end
		button(pgE, "Save", bx(5), BY, BW, 32, function()
			local t = tabs[cur]
			if not t.path then return saveAs() end
			if type(writefile) ~= "function" then return Status("This executor can't write files", false) end
			local ok, err = pcall(function() Ed.EnsureDirs(t.path) writefile(t.path, box.Text) end)
			if ok then persist(); fillPanel(); Status("Saved to " .. t.path) else Status("Save failed: " .. tostring(err), false) end
		end)
		button(pgE, "Save As", bx(6), BY, BW, 32, saveAs)
		button(pgE, "Copy Script", EW + 8, BY, PANW, 32, function()
			if type(setclipboard) == "function" then
				setclipboard(box.Text)
				Status("Copied the script to your clipboard")
			else
				Status("This executor has no setclipboard", false)
			end
		end)

		-- ================================================================================================
		-- ScriptBlox hub
		-- ================================================================================================
		local pgH = pages.hub
		local BASE = "https://scriptblox.com/api/script/"
		local hubPage, hubTotal, hubQuery, hubBusy = 1, 1, "", false
		local hubSearch = New("TextBox", { Size = UDim2.fromOffset(300, 30), BackgroundColor3 = K.edit, BorderSizePixel = 0, ClearTextOnFocus = false, Font = FONT, TextSize = 13, TextColor3 = WHITE, PlaceholderText = "Search ScriptBlox (a game or script name)", PlaceholderColor3 = K.dim, Text = "", TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true }, pgH)
		New("UICorner", { CornerRadius = UDim.new(0, 6) }, hubSearch)
		New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, hubSearch)
		local hubList = New("ScrollingFrame", { Position = UDim2.fromOffset(0, 40), Size = UDim2.fromOffset(CW, CH - 40 - 30), BackgroundColor3 = K.edit, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = K.tab, CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y }, pgH)
		New("UICorner", { CornerRadius = UDim.new(0, 6) }, hubList)
		New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, hubList)
		New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, hubList)
		local hubStat = New("TextLabel", { Position = UDim2.fromOffset(0, CH - 24), Size = UDim2.fromOffset(CW, 22), BackgroundTransparency = 1, Text = "", Font = FONT, TextSize = 12, TextColor3 = K.dim, TextXAlignment = Enum.TextXAlignment.Left }, pgH)
		local function hubStatus(text, good)
			hubStat.Text = text
			hubStat.TextColor3 = good == false and K.bad or K.dim
		end

		local function getJson(url)
			local tries = {}
			local req = request or http_request or (syn and syn.request) or (fluxus and fluxus.request)
			if type(req) == "function" then
				tries[#tries + 1] = function()
					local res = req({ Url = url, Method = "GET", Headers = { ["Accept"] = "application/json", ["User-Agent"] = "Mozilla/5.0" } })
					return type(res) == "table" and (res.Body or res.body) or nil
				end
			end
			tries[#tries + 1] = function() return game:HttpGet(url) end
			local lastErr = "no way to make web requests"
			for _, t in ipairs(tries) do
				local ok, body = pcall(t)
				if ok and type(body) == "string" then
					local okJ, data = pcall(function() return HttpService:JSONDecode(body) end)
					if okJ and type(data) == "table" then return data end
					lastErr = "unreadable reply"
				elseif not ok then
					lastErr = tostring(body)
				end
			end
			return nil, lastErr
		end
		-- the list usually carries the script text; if not, ask for the single script
		local function sourceOf(s)
			if type(s.script) == "string" and #s.script > 0 then return s.script end
			if s.slug then
				local data = getJson(BASE .. HttpService:UrlEncode(s.slug))
				local sc = data and data.script
				if type(sc) == "table" and type(sc.script) == "string" then return sc.script end
				if data and data.result and type(data.result.script) == "table" and type(data.result.script.script) == "string" then return data.result.script.script end
			end
			return nil
		end
		local function withSource(s, fn)
			Status("Getting " .. tostring(s.title) .. "...")
			task.spawn(function()
				local src = sourceOf(s)
				if src then fn(src) else Status("ScriptBlox didn't return the script text for that one", false) end
			end)
		end

		local function hubCard(s, order)
			local f = New("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = K.panel, BorderSizePixel = 0, LayoutOrder = order }, hubList)
			New("UICorner", { CornerRadius = UDim.new(0, 6) }, f)
			New("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -326, 0, 20), BackgroundTransparency = 1, Text = tostring(s.title or "Untitled"), Font = FONT_B, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, f)
			local tags = {}
			if s.isUniversal then tags[#tags + 1] = '<font color="#8fd0ff">UNIVERSAL</font>' end
			if s.verified then tags[#tags + 1] = '<font color="#6ed282">VERIFIED</font>' end
			if s.key then tags[#tags + 1] = '<font color="#ffbe50">KEY</font>' end
			if s.isPatched then tags[#tags + 1] = '<font color="#ff6969">PATCHED</font>' end
			local gname = s.game and s.game.name or "Unknown game"
			New("TextLabel", { Position = UDim2.fromOffset(10, 28), Size = UDim2.new(1, -326, 0, 18), BackgroundTransparency = 1, RichText = true, Text = (tostring(gname):gsub("[<>&]", "")) .. "  -  " .. tostring(s.views or 0) .. " views" .. (#tags > 0 and ("   " .. table.concat(tags, "  ")) or ""), Font = FONT, TextSize = 11, TextColor3 = K.dim, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, f)
			local function mini(text, xo, cb, primary)
				local b = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xo, 0.5, 0), Size = UDim2.fromOffset(70, 28), BackgroundColor3 = K.btn, BorderSizePixel = 0, AutoButtonColor = false, Text = text, Font = FONT_B, TextSize = 12, TextColor3 = WHITE }, f)
				New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
				if primary then acc(b, "BackgroundColor3") else hov(b, K.btn, K.btnHi) end
				b.MouseButton1Click:Connect(cb)
			end
			mini("Save", -8 - 228, function()
				withSource(s, function(src)
					local path, final = saveNew(Ed.DIR, tostring(s.title or "script"), src)
					if not path then return Status(final, false) end
					Status("Saved '" .. final .. "' - it's in your saved scripts on the Execution page")
				end)
			end)
			mini("Run", -8 - 152, function() withSource(s, function(src) runSource(src, tostring(s.title)) end) end, true)
			mini("Edit", -8 - 76, function()
				withSource(s, function(src)
					addTab(tostring(s.title):sub(1, 18), src)
					setPage("exec")
					Status("Opened " .. tostring(s.title))
				end)
			end)
			mini("Copy", -8, function()
				withSource(s, function(src)
					if type(setclipboard) == "function" then setclipboard(src); Status("Copied " .. tostring(s.title)) else Status("This executor has no setclipboard", false) end
				end)
			end)
		end

		local function hubLoad()
			if hubBusy then return end
			hubBusy = true
			hubStatus("Loading...")
			task.spawn(function()
				local url
				if hubQuery ~= "" then
					url = BASE .. "search?q=" .. HttpService:UrlEncode(hubQuery) .. "&page=" .. hubPage .. "&max=20&mode=free"
				else
					url = BASE .. "fetch?page=" .. hubPage .. "&max=20&mode=free"
				end
				local data, err = getJson(url)
				hubBusy = false
				if not hubList.Parent then return end
				if not data then return hubStatus("Could not reach ScriptBlox (" .. tostring(err) .. ")", false) end
				if not data.result then return hubStatus(tostring(data.message or "ScriptBlox sent back something unexpected"), false) end
				hubTotal = data.result.totalPages or 1
				for _, c in ipairs(hubList:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
				local list = data.result.scripts or {}
				for i, s in ipairs(list) do hubCard(s, i) end
				hubList.CanvasPosition = Vector2.zero
				hubStatus((#list == 0 and "No results. " or "") .. "Page " .. hubPage .. " of " .. hubTotal, #list > 0)
			end)
		end
		local function hubGo(q, pg)
			hubQuery, hubPage = q, math.max(1, pg)
			hubLoad()
		end
		button(pgH, "Search", 308, 0, 80, 30, function() hubGo(hubSearch.Text, 1) end, true)
		button(pgH, "Latest", 396, 0, 80, 30, function() hubSearch.Text = ""; hubGo("", 1) end)
		hubSearch.FocusLost:Connect(function(enter) if enter then hubGo(hubSearch.Text, 1) end end)
		button(pgH, "Prev", CW - 170, 0, 80, 30, function() if hubPage > 1 then hubGo(hubQuery, hubPage - 1) end end)
		button(pgH, "Next", CW - 80, 0, 80, 30, function() if hubPage < hubTotal then hubGo(hubQuery, hubPage + 1) end end)
		local hubLoaded = false

		-- ================================================================================================
		-- snippets: small pieces of code to drop into the editor. $ marks where the cursor ends up
		-- ================================================================================================
		local fillSnips, fillMods
		do
			local pgN = pages.snip
			local SNIPDIR = ui.Dir .. "/Snippets"
			local SNIPS = {
				{ "loadstring(http)", 'loadstring(game:HttpGet("$"))()' },
				{ "Connect function", 'game.Players.PlayerAdded:Connect(function(plr)\n    $\nend)' },
				{ "task.spawn", 'task.spawn(function()\n    $\nend)' },
				{ "while true", 'while true do\n    $\n    task.wait()\nend' },
				{ "for in pairs", 'for i, v in pairs($) do\n    \nend' },
				{ "for in ipairs", 'for i, v in ipairs($) do\n    \nend' },
				{ "pcall", 'local ok, err = pcall(function()\n    $\nend)' },
				{ "GetService", 'local svc = game:GetService("$")' },
				{ "RenderStepped", 'game:GetService("RunService").RenderStepped:Connect(function(dt)\n    $\nend)' },
				{ "InputBegan", 'game:GetService("UserInputService").InputBegan:Connect(function(input, gp)\n    if gp then return end\n    $\nend)' },
				{ "Touched", '$.Touched:Connect(function(hit)\n    \nend)' },
				{ "Teleport to", 'game.Players.LocalPlayer.Character:PivotTo(CFrame.new($))' },
				{ "Print my position", 'local root = game.Players.LocalPlayer.Character.HumanoidRootPart\nprint(root.Position)$' },
				{ "Copy my position", 'setclipboard(tostring(game.Players.LocalPlayer.Character.HumanoidRootPart.Position))$' },
				{ "List players", 'for _, p in ipairs(game.Players:GetPlayers()) do\n    print(p.Name, p.DisplayName, p.UserId)$\nend' },
				{ "List all remotes", 'for _, d in ipairs(game:GetDescendants()) do\n    if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then\n        print(d.ClassName, d:GetFullName())\n    end\nend$' },
				{ "Find by name", 'for _, d in ipairs(workspace:GetDescendants()) do\n    if d.Name:lower():find("$") then\n        print(d:GetFullName())\n    end\nend' },
				{ "Fire all prompts", 'for _, d in ipairs(workspace:GetDescendants()) do\n    if d:IsA("ProximityPrompt") then\n        fireproximityprompt(d)\n    end\nend$' },
				{ "Click all detectors", 'for _, d in ipairs(workspace:GetDescendants()) do\n    if d:IsA("ClickDetector") then\n        fireclickdetector(d)\n    end\nend$' },
				{ "Get all tools", 'local me = game.Players.LocalPlayer\nfor _, t in ipairs(workspace:GetDescendants()) do\n    if t:IsA("Tool") and t:FindFirstChild("Handle") then\n        firetouchinterest(me.Character.HumanoidRootPart, t.Handle, 0)\n        firetouchinterest(me.Character.HumanoidRootPart, t.Handle, 1)\n    end\nend$' },
				{ "Equip all tools", 'local me = game.Players.LocalPlayer\nfor _, t in ipairs(me.Backpack:GetChildren()) do\n    t.Parent = me.Character\nend$' },
				{ "Remote fire", 'game:GetService("ReplicatedStorage").$:FireServer()' },
				{ "Remote invoke", 'local result = game:GetService("ReplicatedStorage").$:InvokeServer()\nprint(result)' },
				{ "Highlight part", 'local h = Instance.new("Highlight")\nh.Adornee = $\nh.Parent = workspace.CurrentCamera' },
				{ "Loop with stop key", 'local running = true\ngame:GetService("UserInputService").InputBegan:Connect(function(i, gp)\n    if not gp and i.KeyCode == Enum.KeyCode.End then running = false end\nend)\nwhile running do\n    $\n    task.wait()\nend' },
				{ "Tween to", 'local root = game.Players.LocalPlayer.Character.HumanoidRootPart\ngame:GetService("TweenService"):Create(root, TweenInfo.new(2), { CFrame = CFrame.new($) }):Play()' },
				{ "Respawn here", 'local me = game.Players.LocalPlayer\nlocal cf = me.Character.HumanoidRootPart.CFrame\nme.Character.Humanoid.Health = 0\nme.CharacterAdded:Wait():WaitForChild("HumanoidRootPart").CFrame = cf$' },
				{ "Sound by id", 'local s = Instance.new("Sound", game:GetService("SoundService"))\ns.SoundId = "rbxassetid://$"\ns:Play()' },
			}
			local LW = 180
			local list = New("ScrollingFrame", { Size = UDim2.fromOffset(LW, CH), BackgroundColor3 = K.panel, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = K.tab, CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y }, pgN)
			New("UICorner", { CornerRadius = UDim.new(0, 6) }, list)
			New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, list)
			New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 4) }, list)
			local view = New("ScrollingFrame", { Position = UDim2.fromOffset(LW + 8, 0), Size = UDim2.fromOffset(CW - LW - 8, CH - 40), BackgroundColor3 = K.edit, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = K.tab, CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.XY }, pgN)
			New("UICorner", { CornerRadius = UDim.new(0, 6) }, view)
			New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingTop = UDim.new(0, 8) }, view)
			local code = New("TextLabel", { Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 14, TextColor3 = K.text, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, view)
			local picked

			local function mine()
				local out = {}
				if type(listfiles) ~= "function" then return out end
				pcall(function()
					for _, f in ipairs(listfiles(SNIPDIR)) do
						local path = tostring(f)
						local nm = path:match("([^/\\]+)%.lua$")
						if nm then out[#out + 1] = { nm, readfile(path), path = path } end
					end
				end)
				table.sort(out, function(a, b) return a[1]:lower() < b[1]:lower() end)
				return out
			end
			-- what actually gets typed: built-in ones drop the $ marker, yours are left exactly as saved
			local function textOf(sn)
				if sn.path then return sn[2], nil end
				local at = sn[2]:find("$", 1, true)
				return (sn[2]:gsub("%$", "", 1)), at
			end

			fillSnips = function()
				for _, c in ipairs(list:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
				local order = 0
				local function header(text)
					order += 1
					New("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = text, Font = FONT_B, TextSize = 11, TextColor3 = K.dim, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order }, list)
				end
				local function row(sn)
					order += 1
					local on = picked and picked[1] == sn[1] and picked.path == sn.path
					if on then picked = sn; code.Text = textOf(sn) end
					local b = New("TextButton", { Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = on and K.pick or K.panel, BorderSizePixel = 0, AutoButtonColor = false, Text = "  " .. sn[1], Font = FONT, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = order }, list)
					New("UICorner", { CornerRadius = UDim.new(0, 3) }, b)
					if not on then hov(b, K.panel, K.btn) end
					b.MouseButton1Click:Connect(function() picked = sn; code.Text = textOf(sn); fillSnips() end)
				end
				local own = mine()
				if #own > 0 then
					header("YOURS")
					for _, sn in ipairs(own) do row(sn) end
				end
				header("BUILT IN")
				for _, sn in ipairs(SNIPS) do row(sn) end
				if not picked then picked = SNIPS[1]; fillSnips() end
			end

			local BW2 = math.min(104, math.floor((CW - LW - 8 - 4 * 6) / 5))
			local function sx(i) return LW + 8 + (i - 1) * (BW2 + 6) end
			button(pgN, "Insert", sx(1), CH - 32, BW2, 32, function()
				if not picked then return end
				local text, at = textOf(picked)
				local here = math.clamp(lastCursor, 1, #box.Text + 1)
				local body = box.Text
				setPage("exec")
				setText(body:sub(1, here - 1) .. text .. body:sub(here), here + (at and at - 1 or #text))
				box:CaptureFocus()
				persist()
			end, true)
			button(pgN, "Run", sx(2), CH - 32, BW2, 32, function()
				if not picked then return end
				runSource((textOf(picked)), picked[1])
			end)
			button(pgN, "Copy", sx(3), CH - 32, BW2, 32, function()
				if not picked then return end
				if type(setclipboard) ~= "function" then return Status("This executor has no setclipboard", false) end
				setclipboard((textOf(picked)))
				Status("Copied " .. picked[1])
			end)
			button(pgN, "New", sx(4), CH - 32, BW2, 32, function()
				if box.Text:match("^%s*$") then return Status("Write something in the editor first, then press New to keep it as a snippet", false) end
				askName("Save the editor as a snippet", cleanName(tabs[cur].name), function(name)
					local path, final = saveNew(SNIPDIR, name, box.Text)
					if not path then return Status(final, false) end
					picked = { final, box.Text, path = path }
					fillSnips()
					Status("Added snippet " .. final)
				end)
			end)
			button(pgN, "Delete", sx(5), CH - 32, BW2, 32, function()
				if not picked or not picked.path then return Status("Built-in snippets can't be deleted", false) end
				if type(delfile) ~= "function" then return Status("This executor has no delfile", false) end
				if not pcall(delfile, picked.path) then return Status("Could not delete " .. picked[1], false) end
				Status("Deleted " .. picked[1])
				picked = nil
				fillSnips()
			end)
		end

		-- ================================================================================================
		-- custom modules page: its own document in the same editor, templates, and what's installed
		-- ================================================================================================
		do
			local pgM = pages.mods
			local CM = ui.CM
			local TEMPLATES = {
				{ "Toggle module", [==[-- A module that is on or off. Press Install and it appears in the menu.
local M = Zenith:CreateModule({
    Name = "Super Jump",
    Category = "Movement",   -- an existing tab, or any new name to make one
    Description = "Jumps much higher.",
    Type = "Toggle",         -- "Toggle", "Hold" or "Action"
    Keybind = "G",           -- optional
})

M:CreateSlider({ Name = "Power", Range = { 50, 300 }, Increment = 5, CurrentValue = 120 })

local old
M.OnEnable = function()
    local hum = Zenith:GetHumanoid()
    if hum then old = hum.JumpPower end
end

-- runs every frame while the module is on
M.OnTick = function()
    local hum = Zenith:GetHumanoid()
    if hum then
        hum.UseJumpPower = true
        hum.JumpPower = M:Get("Power")
    end
end

M.OnDisable = function()
    local hum = Zenith:GetHumanoid()
    if hum and old then hum.JumpPower = old end
end
]==] },
				{ "Hold key", [==[-- Only on while the key is held down.
local M = Zenith:CreateModule({
    Name = "Hover",
    Category = "My Modules",
    Description = "Hold the key to hang in the air.",
    Type = "Hold",
    Keybind = "V",
})

M.OnTick = function()
    local root = Zenith:GetRoot()
    if root then
        local v = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
    end
end
]==] },
				{ "Action button", [==[-- Runs once each time you click it or press its key.
local M = Zenith:CreateModule({
    Name = "Hop Forward",
    Category = "My Modules",
    Description = "Moves you forward.",
    Type = "Action",
    Keybind = "H",
    Callback = function()
        local root = Zenith:GetRoot()
        if root then
            root.CFrame += root.CFrame.LookVector * 15
        end
    end,
})
]==] },
				{ "All controls", [==[-- Every control the menu can show.
local M = Zenith:CreateModule({ Name = "Control Demo", Category = "My Modules", Type = "Toggle" })

M:CreateSection("Numbers and switches")
M:CreateSlider({ Name = "Amount", Range = { 0, 10 }, Increment = 1, CurrentValue = 3,
    Callback = function(v) print("Amount is now", v) end })
M:CreateToggle({ Name = "Loud", CurrentValue = false })
M:CreateDropdown({ Name = "Style", Options = { "One", "Two", "Three" }, CurrentOption = "One" })
M:CreateColorPicker({ Name = "Color", Color = Color3.fromRGB(120, 90, 255) })
M:CreateInput({ Name = "Message", PlaceholderText = "type here", CurrentValue = "hi" })
M:CreateKeybind({ Name = "Say Key", CurrentKeybind = "J",
    Callback = function() Zenith:Notify(M:Get("Message")) end })
M:CreateButton({ Name = "Say it now",
    Callback = function() Zenith:Notify(M:Get("Message")) end })

M.OnEnable = function()
    -- connections made here are removed by themselves when the module turns off
    M:Connect(Zenith.Players.PlayerAdded, function(p)
        if M:Get("Loud") then Zenith:Notify(p.DisplayName .. " joined") end
    end)
end
]==] },
				{ "Player loop", [==[-- Does something with a chosen player. Selectors work: all, others, friends, nearest...
local M = Zenith:CreateModule({ Name = "Face Player", Category = "Player", Description = "Turns you toward a player." })

M:CreateInput({ Name = "Who", CurrentValue = "nearest" })

M.OnTick = function()
    local root = Zenith:GetRoot()
    local target = Zenith:FindPlayers(M:Get("Who"))[1]
    local tr = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if root and tr then
        root.CFrame = CFrame.new(root.Position, Vector3.new(tr.Position.X, root.Position.Y, tr.Position.Z))
    end
end
]==] },
			}
			m._modDoc = m._modDoc or TEMPLATES[1][2]

			ui.WLabel(pgM, "Write a module, press Install. It is saved and loads every time Zenith starts.", 0, 3, EW, 16, 12, K.dim)
			local side = New("ScrollingFrame", { Position = UDim2.fromOffset(EW + 8, TOP), Size = UDim2.fromOffset(PANW, EDH), BackgroundColor3 = K.panel, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = K.tab, CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y }, pgM)
			New("UICorner", { CornerRadius = UDim.new(0, 6) }, side)
			New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, side)
			New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, side)

			local function open(text, file)
				m._modFile = file
				setText(text, 1)
				scroll.CanvasPosition = Vector2.zero
				m._modDoc = text
				persist()
				fillMods()
			end
			local armed -- the module waiting for a second click on x
			fillMods = function()
				for _, c in ipairs(side:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
				local order = 0
				local function header(text)
					order += 1
					New("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = text, Font = FONT_B, TextSize = 11, TextColor3 = K.dim, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order }, side)
				end
				local function item(text, on, cb, w)
					order += 1
					local b = New("TextButton", { Size = UDim2.new(1, -(w or 2), 0, 24), BackgroundColor3 = on and K.pick or K.panel, BorderSizePixel = 0, AutoButtonColor = false, Text = "  " .. text, Font = FONT, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = order }, side)
					New("UICorner", { CornerRadius = UDim.new(0, 3) }, b)
					if not on then hov(b, K.panel, K.btn) end
					b.MouseButton1Click:Connect(cb)
					return b
				end
				header("INSTALLED")
				local files = CM.List()
				-- ones that couldn't be saved still show while this session lasts
				for nm in pairs(CM.files) do if not table.find(files, nm) then files[#files + 1] = nm end end
				if #files == 0 then
					order += 1
					New("TextLabel", { Size = UDim2.new(1, -4, 0, 34), BackgroundTransparency = 1, Text = "Nothing yet. Pick a template below.", Font = FONT, TextSize = 12, TextColor3 = K.dim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order }, side)
				end
				for _, nm in ipairs(files) do
					local label = CM.files[nm] and nm or (nm .. " (error)")
					local row = item(label, m._modFile == nm, function()
						local ok, src = pcall(readfile, CM.Path(nm))
						if ok and type(src) == "string" then open((src:gsub("\r", "")), nm) Status("Editing " .. nm)
						else Status("Could not read " .. nm, false) end
					end)
					local x = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(armed == nm and 46 or 20, 20), BackgroundColor3 = K.btn, BorderSizePixel = 0, AutoButtonColor = false, Text = armed == nm and "sure?" or "x", Font = FONT_B, TextSize = 11, TextColor3 = K.bad }, row)
					New("UICorner", { CornerRadius = UDim.new(0, 4) }, x)
					x.MouseButton1Click:Connect(function()
						if armed ~= nm then armed = nm fillMods() return end
						armed = nil
						CM.Unload(nm, true)
						if m._modFile == nm then m._modFile = nil end
						Status("Removed " .. nm)
						fillMods()
					end)
				end
				header("TEMPLATES")
				for _, t in ipairs(TEMPLATES) do
					item(t[1], false, function() open(t[2], nil) Status("Loaded the " .. t[1] .. " template") end)
				end
			end

			local BW3, BY3 = 110, CH - 34
			button(pgM, "Install", 0, BY3, BW3, 32, function()
				local src = box.Text
				m._modDoc = src
				local ok, msg, file = CM.Install(src, m._modFile)
				if ok then m._modFile = file end
				Status(msg, ok)
				log((ok and "" or "Module not installed: ") .. msg, ok and "info" or "err")
				persist()
				fillMods()
			end, true)
			button(pgM, "Install as new", BW3 + 8, BY3, BW3, 32, function()
				local ok, msg, file = CM.Install(box.Text)
				if ok then m._modFile = file end
				Status(msg, ok)
				persist()
				fillMods()
			end)
			button(pgM, "Clear", (BW3 + 8) * 2, BY3, BW3, 32, function() open("", nil) Status("Cleared") end)
			button(pgM, "Copy", (BW3 + 8) * 3, BY3, BW3, 32, function()
				if type(setclipboard) == "function" then setclipboard(box.Text) Status("Copied")
				else Status("This executor has no setclipboard", false) end
			end)
		end

		-- ================================================================================================
		-- settings page
		-- ================================================================================================
		local pgS = pages.set
		local setScroll = New("ScrollingFrame", { Size = UDim2.fromOffset(CW, CH), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = K.tab, CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y }, pgS)
		New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, setScroll)
		New("UIPadding", { PaddingRight = UDim.new(0, 10) }, setScroll)
		local SECTIONS = {
			{ "EDITOR", { "Text Size", "Font", "Line Numbers", "Line Highlight", "Syntax Colors" } },
			{ "TYPING", { "Auto Pairs", "Autocomplete", "Suggestions" } },
			{ "APPEARANCE", { "Accent" } },
			{ "CONSOLE", { "Capture Output", "Console Lines" } },
		}
		local specs = {}
		for _, s in ipairs(m.Settings) do specs[s.Name] = s end
		local buildSettings
		local function changed(name)
			if m._restyle then m._restyle(name) end
			buildSettings()
		end
		local function stepBtn(parent, text, xo, cb)
			local b = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xo, 0.5, 0), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = K.btn, BorderSizePixel = 0, AutoButtonColor = false, Text = text, Font = FONT_B, TextSize = 15, TextColor3 = WHITE }, parent)
			New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
			hov(b, K.btn, K.btnHi)
			b.MouseButton1Click:Connect(cb)
		end
		buildSettings = function()
			for _, c in ipairs(setScroll:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
			local order = 0
			for _, sec in ipairs(SECTIONS) do
				order += 1
				New("TextLabel", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = sec[1], Font = FONT_B, TextSize = 11, TextColor3 = K.dim, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, LayoutOrder = order }, setScroll)
				for _, name in ipairs(sec[2]) do
					local s = specs[name]
					if s then
						order += 1
						local row = New("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = K.panel, BorderSizePixel = 0, LayoutOrder = order }, setScroll)
						New("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
						New("TextLabel", { Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -240, 0, 18), BackgroundTransparency = 1, Text = name, Font = FONT_B, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, row)
						New("TextLabel", { Position = UDim2.fromOffset(12, 23), Size = UDim2.new(1, -240, 0, 16), BackgroundTransparency = 1, Text = s.Desc or "", Font = FONT, TextSize = 11, TextColor3 = K.dim, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, row)
						if s.Type == "Toggle" then
							local on = V[name] == true
							local pill = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(44, 22), BackgroundColor3 = on and accentColor() or K.btn, BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, row)
							New("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
							New("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, on and 24 or 3, 0.5, 0), Size = UDim2.fromOffset(17, 17), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, pill)
							local knob = pill:FindFirstChildOfClass("Frame")
							New("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
							pill.MouseButton1Click:Connect(function() V[name] = not V[name]; changed(name) end)
						elseif s.Type == "Mode" then
							local b = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(120, 26), BackgroundColor3 = K.btn, BorderSizePixel = 0, AutoButtonColor = false, Text = tostring(V[name]), Font = FONT_B, TextSize = 12, TextColor3 = WHITE }, row)
							New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
							hov(b, K.btn, K.btnHi)
							b.MouseButton1Click:Connect(function()
								local o = type(s.Options) == "function" and s.Options() or s.Options
								local idx = table.find(o, V[name]) or 0
								V[name] = o[idx % #o + 1]
								changed(name)
							end)
						elseif s.Type == "Slider" then
							New("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -46, 0.5, 0), Size = UDim2.fromOffset(60, 22), BackgroundTransparency = 1, Text = tostring(V[name]), Font = FONT_B, TextSize = 13, TextColor3 = WHITE }, row)
							local step = s.Step or 1
							stepBtn(row, "+", -12, function() V[name] = math.min(s.Max, V[name] + step); changed(name) end)
							stepBtn(row, "-", -108, function() V[name] = math.max(s.Min, V[name] - step); changed(name) end)
						end
					end
				end
			end
			order += 1
			local reset = button(setScroll, "Reset to defaults", 0, 0, 160, 30, function()
				for _, s in pairs(specs) do V[s.Name] = s.Default end
				changed("Text Size")
			end)
			reset.LayoutOrder = order
			reset.Size = UDim2.new(0, 160, 0, 32)
		end

		-- ================================================================================================
		-- sidebar and page switching
		-- ================================================================================================
		local TITLES = { exec = "Execution", console = "Output", hub = "Script Hub", snip = "Snippets", mods = "Custom Modules", set = "Settings" }
		local sideBtns = {}
		setPage = function(p)
			-- move the editor to the page that's opening, and swap which document it shows
			if (p == "mods") ~= inMods and (p == "mods" or p == "exec" or inMods) then
				hidePopup()
				persist()
				inMods = p == "mods"
				edit.Parent = inMods and pages.mods or pages.exec
				setText(inMods and m._modDoc or tabs[cur].text, 1)
				scroll.CanvasPosition = Vector2.zero
			end
			for k, f in pairs(pages) do f.Visible = k == p end
			title.Text = TITLES[p]
			for k, s in pairs(sideBtns) do
				s.btn.BackgroundColor3 = (k == p) and K.main or K.side
				s.bar.Visible = k == p
			end
			if p == "exec" then fillPanel()
			elseif p == "snip" then fillSnips()
			elseif p == "mods" then fillMods()
			elseif p == "set" then buildSettings()
			elseif p == "hub" and not hubLoaded then hubLoaded = true; hubGo("", 1)
			elseif p == "console" then task.defer(function() logScroll.CanvasPosition = Vector2.new(0, 1e6) end) end
			m._page = p
		end
		local IC = rgb(215, 215, 220)
		-- icons are drawn from straight lines so they stay sharp at any size
		local function seg(c, x1, y1, x2, y2, th)
			local dx, dy = x2 - x1, y2 - y1
			local len = math.sqrt(dx * dx + dy * dy)
			New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2), Size = UDim2.fromOffset(len + th * 0.6, th), Rotation = math.deg(math.atan2(dy, dx)), BackgroundColor3 = IC, BorderSizePixel = 0 }, c)
		end
		-- points are on a 24 x 24 grid; the icon frame is 30 x 30
		local K24 = 30 / 24
		local function poly(c, pts, closed, th)
			local n = #pts / 2
			for i = 1, (closed and n or n - 1) do
				local j = i % n + 1
				seg(c, pts[2 * i - 1] * K24, pts[2 * i] * K24, pts[2 * j - 1] * K24, pts[2 * j] * K24, th or 2)
			end
		end
		local function bar(c, x, y, w, h)
			New("Frame", { Position = UDim2.fromOffset(x * K24, y * K24), Size = UDim2.fromOffset(w * K24, h * K24), BackgroundColor3 = IC, BorderSizePixel = 0 }, c)
		end
		local SBH = math.min(60, math.floor((H - HEAD) / 6))
		local function sideBtn(key, idx, draw)
			local b = New("TextButton", { Position = UDim2.fromOffset(0, (idx - 1) * SBH), Size = UDim2.new(1, 0, 0, SBH - 1), BackgroundColor3 = K.side, BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, side)
			New("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = K.line, BorderSizePixel = 0 }, b)
			local barF = acc(New("Frame", { Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0, Visible = false }, b), "BackgroundColor3")
			local c = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.52, 0.5), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1 }, b)
			draw(c)
			b.MouseButton1Click:Connect(function() setPage(key) end)
			b.MouseEnter:Connect(function() if m._page ~= key then b.BackgroundColor3 = K.btn end end)
			b.MouseLeave:Connect(function() b.BackgroundColor3 = (m._page == key) and K.main or K.side end)
			sideBtns[key] = { btn = b, bar = barF }
		end
		-- order from the top: Execution, Script Hub, Snippets, Modules, Output, Settings
		sideBtn("exec", 1, function(c)   -- paper plane
			poly(c, { 22, 2, 15, 22, 11, 13, 2, 9 }, true)
			seg(c, 22 * K24, 2 * K24, 11 * K24, 13 * K24, 2)
		end)
		sideBtn("hub", 2, function(c)    -- folder
			poly(c, { 2, 6, 2, 19, 4, 21, 20, 21, 22, 19, 22, 9, 20, 7, 11, 7, 9, 4, 4, 4, 2, 6 }, false)
			seg(c, 2 * K24, 10 * K24, 22 * K24, 10 * K24, 2)
		end)
		sideBtn("snip", 3, function(c)    -- scissors
			poly(c, { 4, 4, 8, 4, 8, 8, 4, 8 }, true)
			poly(c, { 4, 16, 8, 16, 8, 20, 4, 20 }, true)
			seg(c, 8 * K24, 8 * K24, 21 * K24, 19 * K24, 2)
			seg(c, 8 * K24, 16 * K24, 21 * K24, 5 * K24, 2)
		end)
		sideBtn("mods", 4, function(c)    -- blocks with a plus
			poly(c, { 3, 3, 10, 3, 10, 10, 3, 10 }, true)
			poly(c, { 3, 14, 10, 14, 10, 21, 3, 21 }, true)
			poly(c, { 14, 14, 21, 14, 21, 21, 14, 21 }, true)
			seg(c, 17.5 * K24, 3 * K24, 17.5 * K24, 11 * K24, 2)
			seg(c, 13.5 * K24, 7 * K24, 21.5 * K24, 7 * K24, 2)
		end)
		sideBtn("console", 5, function(c) -- </>
			poly(c, { 16, 18, 22, 12, 16, 6 }, false)
			poly(c, { 8, 6, 2, 12, 8, 18 }, false)
			seg(c, 14 * K24, 4 * K24, 10 * K24, 20 * K24, 2)
		end)
		sideBtn("set", 6, function(c)    -- sliders
			for k = 0, 2 do
				bar(c, 2, 5 + k * 7 - 1, 20, 2)
				local kx = ({ 15, 6, 12 })[k + 1]
				bar(c, kx, 5 + k * 7 - 3, 3, 6)
			end
		end)

		function m._restyle(name)
			codeFont = Enum.Font[V.Font] or Enum.Font.Code
			local ts = V["Text Size"]
			box.TextSize, hl.TextSize, gutLbl.TextSize = ts, ts, ts
			box.Font, hl.Font, gutLbl.Font = codeFont, codeFont, codeFont
			measure()
			local g = gw()
			gutter.Visible = g > 0
			scroll.Position = UDim2.fromOffset(g, 0)
			scroll.Size = UDim2.new(1, -g, 1, 0)
			paintAccents()
			if name == "Autocomplete" and not V.Autocomplete then hidePopup() end
			if name == "Console Lines" then
				while #m._log > (V["Console Lines"] or 200) do
					local old = table.remove(m._log, 1)
					if old.gui then old.gui:Destroy() end
				end
			end
			queueRefresh()
		end

		measure()
		renderTabs()
		setText(tabs[cur].text, #tabs[cur].text + 1)
		m._restyle("init")
		setPage(m._page or "exec")
		setOpen(true)
		m._getText = persist
	end,
	OnDisable = function(m)
		if m._getText then m._getText() end
		m._getText, m._run, m._restyle = nil, nil, nil
		if m._win then m._win:Destroy() m._win = nil end
		if m._tab then m._tab:Destroy() m._tab = nil end
	end,
}

----------------------------------------------------------------------
-- shared window pieces for Zenith Explorer, Remote Spy and Macros (same look as Player Lookup)
----------------------------------------------------------------------
function ui.NewWindow(name, title, W, H, onClose, noDrag)
	local vp = Camera.ViewportSize
	if vp.X < 400 then vp = Vector2.new(1280, 720) end
	W, H = math.min(W, vp.X - 20), math.min(H, vp.Y - 30)
	local win = New("Frame", { Name = name, Size = UDim2.fromOffset(W, H), Position = UDim2.fromOffset(math.floor((vp.X - W) / 2), math.floor((vp.Y - H) / 2)), BackgroundColor3 = Color3.fromRGB(18, 18, 25), BorderSizePixel = 0, ZIndex = 60, ClipsDescendants = true }, ui.Gui)
	New("UICorner", { CornerRadius = UDim.new(0, 10) }, win)
	local stroke = New("UIStroke", { Thickness = 1.5, Transparency = 0.35 }, win)
	AddPainter(stroke, function() stroke.Color = Accent(0.2) end)
	local bar = New("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 10) }, bar)
	New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0 }, bar)
	New("TextLabel", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.6, 0, 1, 0), BackgroundTransparency = 1, Text = title, Font = FONT_B, TextSize = 16, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, bar)
	local x = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = "X", Font = FONT_B, TextSize = 14, TextColor3 = C_LIGHT }, bar)
	x.MouseButton1Click:Connect(onClose)
	if not noDrag then
		bar.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then ui.BeginDrag(win, i) end
		end)
	end
	local line = New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0 }, bar)
	ui.StyleLine(line, 0, bar)
	ui.Pop(win)
	return win, W, H
end

function ui.WBtn(parent, text, x, y, w, h, cb)
	local b = New("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C_ROW, BorderSizePixel = 0, AutoButtonColor = false, Text = text, Font = FONT_B, TextSize = 12, TextColor3 = WHITE }, parent)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	b.MouseEnter:Connect(function() b.BackgroundColor3 = C_ROWHOV end)
	b.MouseLeave:Connect(function() b.BackgroundColor3 = C_ROW end)
	b.MouseButton1Click:Connect(cb)
	return b
end

function ui.WBox(parent, x, y, w, h, placeholder)
	local b = New("TextBox", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C_HEAD, BorderSizePixel = 0, ClearTextOnFocus = false, Font = FONT, TextSize = 13, TextColor3 = WHITE, PlaceholderText = placeholder or "", PlaceholderColor3 = C_DIM, Text = "", TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true }, parent)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
	return b
end

function ui.WLabel(parent, text, x, y, w, h, size, color, font)
	return New("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = text, Font = font or FONT, TextSize = size or 12, TextColor3 = color or C_LIGHT, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, parent)
end

-- path of an instance as code you can paste: game.Workspace.Folder["Part 1"]
ui.KEYW = {}
for w in ("and break do else elseif end false for function if in local nil not or repeat return then true until while continue"):gmatch("%S+") do ui.KEYW[w] = true end
function ui.PathOf(inst)
	local parts, cur = {}, inst
	while cur and cur ~= game do
		parts[#parts + 1] = cur
		cur = cur.Parent
	end
	if cur ~= game then return "nil -- " .. tostring(inst.Name) end
	local s = "game"
	for i = #parts, 1, -1 do
		local o = parts[i]
		local nm = o.Name
		if i == #parts then
			s = s .. ':GetService("' .. o.ClassName .. '")'
			if o.ClassName ~= nm then s = "game:FindFirstChild(\"" .. nm .. "\")" end
		elseif nm:match("^[%a_][%w_]*$") and not ui.KEYW[nm] then s = s .. "." .. nm
		else s = s .. '["' .. nm:gsub('\\', '\\\\'):gsub('"', '\\"') .. '"]' end
	end
	return s
end

-- turns a value into code text (used by Remote Spy and the Explorer)
function ui.Ser(v, depth, seen)
	depth, seen = depth or 0, seen or {}
	local t = typeof(v)
	if t == "string" then return string.format("%q", v)
	elseif t == "number" then
		if v ~= v then return "0/0" elseif v == math.huge then return "math.huge" elseif v == -math.huge then return "-math.huge" end
		return tostring(v)
	elseif t == "boolean" or t == "nil" then return tostring(v)
	elseif t == "Instance" then return ui.PathOf(v)
	elseif t == "Vector3" then return ("Vector3.new(%s, %s, %s)"):format(v.X, v.Y, v.Z)
	elseif t == "Vector2" then return ("Vector2.new(%s, %s)"):format(v.X, v.Y)
	elseif t == "CFrame" then return "CFrame.new(" .. table.concat({ v:GetComponents() }, ", ") .. ")"
	elseif t == "Color3" then return ("Color3.fromRGB(%d, %d, %d)"):format(math.floor(v.R * 255 + 0.5), math.floor(v.G * 255 + 0.5), math.floor(v.B * 255 + 0.5))
	elseif t == "UDim2" then return ("UDim2.new(%s, %s, %s, %s)"):format(v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset)
	elseif t == "UDim" then return ("UDim.new(%s, %s)"):format(v.Scale, v.Offset)
	elseif t == "EnumItem" then return tostring(v)
	elseif t == "BrickColor" then return ('BrickColor.new("%s")'):format(v.Name)
	elseif t == "table" then
		if seen[v] or depth > 4 then return "{}" end
		seen[v] = true
		local out, n = {}, 0
		for k, val in pairs(v) do
			n += 1
			if n > 40 then out[#out + 1] = "-- ..."; break end
			local key
			if type(k) == "number" and k == #out + 1 and n == k then key = ""
			elseif type(k) == "string" and k:match("^[%a_][%w_]*$") and not ui.KEYW[k] then key = k .. " = "
			else key = "[" .. ui.Ser(k, depth + 1, seen) .. "] = " end
			out[#out + 1] = key .. ui.Ser(val, depth + 1, seen)
		end
		seen[v] = nil
		return "{" .. table.concat(out, ", ") .. "}"
	end
	return "nil --[[" .. t .. "]]"
end

----------------------------------------------------------------------
-- Zenith Explorer: docks to the right edge like Dex. Tree fills most of the panel, properties below.
----------------------------------------------------------------------
ui.EX = { expanded = {}, propCache = {} }
function ui.EX.Destroy()
	local EX = ui.EX
	ui.RightReserve = 0
	pcall(ui.Layout, true)
	if EX.win then EX.win:Destroy(); EX.win = nil end
	if EX.tab then EX.tab:Destroy(); EX.tab = nil end
	for _, c in ipairs(EX.conns or {}) do c:Disconnect() end
	EX.conns, EX.sel = nil, nil
	if EX.hl then EX.hl:Destroy(); EX.hl = nil end
	if EX.menu then EX.menu:Destroy(); EX.menu = nil end
	if EX.viewer then EX.viewer:Destroy(); EX.viewer = nil end
end

-- outlines the selected thing in the 3D world, through walls
function ui.EX.Highlight(inst)
	local EX = ui.EX
	if EX.hl then EX.hl:Destroy(); EX.hl = nil end
	if not inst or inst == workspace or not inst.Parent then return end
	if not (inst:IsA("BasePart") or inst:IsA("Model")) or not inst:IsDescendantOf(workspace) then return end
	pcall(function()
		local h = Instance.new("Highlight")
		h.Name = "ZenithSelection"
		h.FillColor, h.OutlineColor = Accent(0), WHITE
		h.FillTransparency = 0.6
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.Adornee = inst
		h.Parent = workspace.CurrentCamera
		EX.hl = h
	end)
end

-- read a script's source: decompiled when the executor can, shown in pages so huge scripts still fit
function ui.EX.ViewScript(inst, say)
	local EX = ui.EX
	local src
	if inst:IsA("LuaSourceContainer") then
		if type(decompile) == "function" then
			local ok, out = pcall(decompile, inst)
			if ok and type(out) == "string" and out ~= "" then src = out end
		end
		if not src then
			local ok, out = pcall(function() return inst.Source end)
			if ok and type(out) == "string" and out ~= "" then src = out end
		end
	end
	if not src then
		say(inst:IsA("LuaSourceContainer") and "Can't read it: the executor has no working decompile, or the script runs on the server" or "That isn't a script", false)
		return
	end
	if EX.viewer then EX.viewer:Destroy(); EX.viewer = nil end
	local win, W, H = ui.NewWindow("ZenithScriptView", inst.Name, 620, 440, function()
		if EX.viewer then EX.viewer:Destroy(); EX.viewer = nil end
	end)
	EX.viewer = win
	-- split on line breaks into pages Roblox can actually draw
	local pages, buf, len = {}, {}, 0
	for line in (src .. "\n"):gmatch("([^\n]*)\n") do
		if len + #line > 9000 and #buf > 0 then pages[#pages + 1] = table.concat(buf, "\n"); buf, len = {}, 0 end
		buf[#buf + 1] = line:sub(1, 9000)
		len += #line + 1
	end
	if #buf > 0 then pages[#pages + 1] = table.concat(buf, "\n") end
	local sf = New("ScrollingFrame", { Position = UDim2.fromOffset(10, 46), Size = UDim2.fromOffset(W - 20, H - 86), BackgroundColor3 = C_SET, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.XY }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, sf)
	local text = New("TextBox", { Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, ClearTextOnFocus = false, TextEditable = false, MultiLine = true, Font = Enum.Font.Code, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, sf)
	New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 6) }, text)
	local at = 1
	local label = ui.WLabel(win, "", 10, H - 32, 150, 24, 12)
	local function show(i)
		at = math.clamp(i, 1, math.max(1, #pages))
		text.Text = pages[at] or ""
		sf.CanvasPosition = Vector2.zero
		label.Text = "Page " .. at .. " of " .. math.max(1, #pages)
	end
	ui.WBtn(win, "Prev", W - 278, H - 32, 60, 24, function() show(at - 1) end)
	ui.WBtn(win, "Next", W - 212, H - 32, 60, 24, function() show(at + 1) end)
	ui.WBtn(win, "Copy All", W - 146, H - 32, 136, 24, function()
		if type(setclipboard) == "function" then setclipboard(src); label.Text = "Copied" else label.Text = "No setclipboard" end
	end)
	show(1)
end
function ui.EX.Build()
	local EX = ui.EX
	if EX.win then return end
	EX.conns = {}
	local DOCK_W = 320
	local vp = Camera.ViewportSize
	if vp.X < 400 then vp = Vector2.new(1280, 720) end
	local MARGIN = 10
	local H = vp.Y - MARGIN * 2

	-- same window chrome as every other Zenith window, just docked to the right edge instead of centered,
	-- and not draggable, so it actually stays stuck to the side
	local win, W = ui.NewWindow("ZenithExplorer", "Zenith Explorer", DOCK_W, H, function()
		if EX.mod then SetEnabled(EX.mod, false) else ui.EX.Destroy() end
	end, true)
	win.AnchorPoint = Vector2.new(1, 0)
	win.Position = UDim2.new(1, 0, 0, MARGIN)
	win.Size = UDim2.fromOffset(DOCK_W, H)
	EX.win = win
	H = win.Size.Y.Offset

	local function updateReserve()
		ui.RightReserve = win.Visible and DOCK_W + 8 or 0
		pcall(ui.Layout, true)
	end

	-- a slim tab on the screen edge, vertically centered, to collapse the panel without turning the module off
	local tab = New("TextButton", { Name = "ZenithExplorerTab", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(18, 48), BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0, Text = ">", Font = FONT_B, TextSize = 13, TextColor3 = WHITE, ZIndex = 55 }, ui.Gui)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, tab)
	EX.tab = tab
	local collapsed = false
	local function setCollapsed(c)
		collapsed = c
		win.Visible = not c
		tab.Text = c and "<" or ">"
		updateReserve()
	end
	tab.MouseButton1Click:Connect(function() setCollapsed(not collapsed) end)

	local HEAD = 38
	-- the tree gets most of the panel, like Dex; properties sit in a smaller strip underneath
	local TREE_H = math.floor((H - HEAD) * 0.6)
	local flat, dirty, search = {}, true, ""
	local list, render, refreshProps, selectInst
	local RH = 20

	-- ---- search + tree ----
	local box = ui.WBox(win, 10, HEAD + 8, W - 126, 26, "Search by name or class")
	ui.WBtn(win, "Go", W - 110, HEAD + 8, 34, 26, function() search = box.Text; dirty = true end)
	local picking, pickBtn = false, nil
	local rowMenu
	pickBtn = ui.WBtn(win, "Pick", W - 70, HEAD + 8, 60, 26, function()
		picking = not picking
		pickBtn.Text = picking and "Click..." or "Pick"
	end)
	list = New("ScrollingFrame", { Position = UDim2.fromOffset(10, HEAD + 40), Size = UDim2.fromOffset(W - 20, TREE_H), BackgroundColor3 = C_SET, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.Never }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, list)

	-- one letter, one color, in a fixed-width chip - small and consistent, the way Dex's class icons read at a glance
	local BADGE = 16
	local function badge(inst)
		local function is(c) return inst:IsA(c) end
		if inst.ClassName == "Workspace" then return "W", Color3.fromRGB(120, 200, 120) end
		if is("Model") then return "M", Color3.fromRGB(170, 140, 255) end
		if is("MeshPart") or is("BasePart") then return "P", Color3.fromRGB(100, 170, 255) end
		if is("Folder") then return "F", Color3.fromRGB(240, 200, 90) end
		if is("LocalScript") then return "L", Color3.fromRGB(130, 220, 230) end
		if is("ModuleScript") then return "M", Color3.fromRGB(150, 200, 255) end
		if is("LuaSourceContainer") then return "S", Color3.fromRGB(110, 220, 220) end
		if is("RemoteEvent") or inst.ClassName == "UnreliableRemoteEvent" then return "E", Color3.fromRGB(255, 130, 130) end
		if is("RemoteFunction") then return "R", Color3.fromRGB(255, 160, 130) end
		if is("BindableEvent") or is("BindableFunction") then return "B", Color3.fromRGB(255, 180, 150) end
		if is("GuiObject") or is("LayerCollector") then return "U", Color3.fromRGB(255, 160, 100) end
		if is("Humanoid") then return "H", Color3.fromRGB(255, 120, 190) end
		if is("ValueBase") then return "V", Color3.fromRGB(190, 190, 120) end
		if is("Sound") then return "A", Color3.fromRGB(150, 220, 150) end
		if is("Light") then return "G", Color3.fromRGB(255, 230, 150) end
		if is("Constraint") or is("JointInstance") then return "J", Color3.fromRGB(180, 160, 255) end
		if inst.Parent == game then return "*", Color3.fromRGB(180, 180, 200) end
		return "o", C_DIM
	end

	local function flatten()
		table.clear(flat)
		local q = search:lower()
		if q ~= "" then
			local ok, all = pcall(function() return game:GetDescendants() end)
			if ok then
				for _, d in ipairs(all) do
					local okN, hit = pcall(function() return d.Name:lower():find(q, 1, true) or d.ClassName:lower():find(q, 1, true) end)
					if okN and hit then
						flat[#flat + 1] = { inst = d, depth = 0 }
						if #flat >= 500 then break end
					end
				end
			end
		else
			local function walk(inst, depth)
				flat[#flat + 1] = { inst = inst, depth = depth }
				if EX.expanded[inst] then
					local ok, kids = pcall(inst.GetChildren, inst)
					if ok then for _, k in ipairs(kids) do walk(k, depth + 1) end end
				end
			end
			for _, s in ipairs(game:GetChildren()) do walk(s, 0) end
		end
		list.CanvasSize = UDim2.fromOffset(0, #flat * RH + 4)
	end

	-- only about 30 rows exist; they are re-pointed at whatever is on screen
	local pool = {}
	local function makeRow(n)
		local b = New("TextButton", { Size = UDim2.new(1, -4, 0, RH), BackgroundColor3 = C_ROWHOV, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, list)
		local arrow = New("TextLabel", { Size = UDim2.fromOffset(12, RH), BackgroundTransparency = 1, Font = FONT, TextSize = 9, TextColor3 = C_DIM }, b)
		local chip = New("Frame", { Size = UDim2.fromOffset(BADGE, BADGE - 2), BackgroundColor3 = C_ROW, BorderSizePixel = 0 }, b)
		New("UICorner", { CornerRadius = UDim.new(0, 4) }, chip)
		local bd = New("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT_B, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center }, chip)
		local nm = New("TextLabel", { Size = UDim2.new(1, -60, 1, 0), BackgroundTransparency = 1, Font = FONT, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, b)
		local row = { b = b, arrow = arrow, chip = chip, bd = bd, nm = nm }
		b.MouseButton1Click:Connect(function()
			local node = row.node
			if not node then return end
			local mx = ui.MousePos().X - b.AbsolutePosition.X
			local ax = 4 + node.depth * 12
			if mx >= ax - 2 and mx <= ax + 14 and node.has then
				EX.expanded[node.inst] = not EX.expanded[node.inst] or nil
				dirty = true
			else
				selectInst(node.inst)
				if os.clock() - (row.lastClick or 0) < 0.35 and node.has then EX.expanded[node.inst] = not EX.expanded[node.inst] or nil; dirty = true end
				row.lastClick = os.clock()
			end
		end)
		b.MouseButton2Click:Connect(function()
			if row.node then selectInst(row.node.inst); rowMenu(row.node.inst) end
		end)
		b.TouchLongPress:Connect(function(_, state)
			if state == Enum.UserInputState.Begin and row.node then selectInst(row.node.inst); rowMenu(row.node.inst) end
		end)
		pool[n] = row
		return row
	end
	render = function()
		local top = list.CanvasPosition.Y
		local first = math.floor(top / RH) + 1
		local need = math.ceil(list.AbsoluteSize.Y / RH) + 2
		for n = 1, need do
			local row = pool[n] or makeRow(n)
			local node = flat[first + n - 1]
			row.node = node
			if node then
				local inst = node.inst
				local okK, kids = pcall(inst.GetChildren, inst)
				node.has = okK and #kids > 0
				row.b.Visible = true
				row.b.Position = UDim2.fromOffset(0, (first + n - 2) * RH + 2)
				local ax = 4 + node.depth * 12
				row.arrow.Position = UDim2.fromOffset(ax, 0)
				row.arrow.Text = node.has and (EX.expanded[inst] and "\226\150\188" or "\226\150\182") or ""
				local ch, col = badge(inst)
				row.chip.Position = UDim2.fromOffset(ax + 13, 1)
				row.bd.Text, row.bd.TextColor3 = ch, WHITE
				row.chip.BackgroundColor3 = col:Lerp(Color3.new(0, 0, 0), 0.35)
				row.nm.Position = UDim2.fromOffset(ax + 13 + BADGE + 6, 0)
				row.nm.Size = UDim2.new(1, -(ax + 19 + BADGE), 1, 0)
				local okN, name = pcall(function() return inst.Name end)
				row.nm.Text = okN and name or "?"
				row.b.BackgroundTransparency = (EX.sel == inst) and 0.2 or 1
				row.b.BackgroundColor3 = (EX.sel == inst) and Accent(0):Lerp(Color3.new(0, 0, 0), 0.45) or C_ROWHOV
			else
				row.b.Visible = false
			end
		end
		for n = need + 1, #pool do pool[n].b.Visible = false end
	end
	table.insert(EX.conns, list:GetPropertyChangedSignal("CanvasPosition"):Connect(render))
	table.insert(EX.conns, list:GetPropertyChangedSignal("AbsoluteSize"):Connect(render))

	-- typing only queues a search after you pause for a moment, and a live search doesn't get
	-- knocked into a full game-wide rescan every time something in the game is made or destroyed
	local searchTok = 0
	box:GetPropertyChangedSignal("Text"):Connect(function()
		searchTok += 1
		local tk = searchTok
		task.delay(0.28, function()
			if tk == searchTok and box.Parent then search = box.Text; dirty = true end
		end)
	end)
	local lastScan = 0
	local function markDirty() if search == "" then dirty = true end end
	table.insert(EX.conns, game.DescendantAdded:Connect(markDirty))
	table.insert(EX.conns, game.DescendantRemoving:Connect(markDirty))

	-- ---- properties (and remote firing) ----
	local PY = HEAD + 48 + TREE_H
	local PH = H - PY - 8
	local selName = ui.WLabel(win, "Nothing selected", 10, PY, W - 20, 18, 14, WHITE, FONT_B)
	local selInfo = ui.WLabel(win, "Pick something in the tree", 10, PY + 18, W - 20, 13, 11, C_DIM)

	-- a slim strip of small actions, the way Dex's own toolbar reads, instead of a tall button grid
	local ACTY = PY + 32
	local function tinyBtn(label, i, cb)
		local aw = math.floor((W - 20 - 3 * 4) / 4)
		local b = New("TextButton", { Position = UDim2.fromOffset(10 + (i - 1) * (aw + 4), ACTY), Size = UDim2.fromOffset(aw, 20), BackgroundColor3 = C_ROW, BorderSizePixel = 0, AutoButtonColor = false, Text = label, Font = FONT, TextSize = 11, TextColor3 = WHITE }, win)
		New("UICorner", { CornerRadius = UDim.new(0, 4) }, b)
		b.MouseEnter:Connect(function() b.BackgroundColor3 = C_ROWHOV end)
		b.MouseLeave:Connect(function() b.BackgroundColor3 = C_ROW end)
		b.MouseButton1Click:Connect(cb)
		return b
	end
	local status = ui.WLabel(win, "", 10, ACTY + 24, W - 20, 14, 11, C_DIM)
	local function say(t, good) status.Text = t; status.TextColor3 = good == false and Color3.fromRGB(255, 105, 105) or C_DIM end
	local function need() if EX.sel then return EX.sel end say("Pick something first", false) end
	tinyBtn("Copy Path", 1, function()
		local s = need(); if not s then return end
		if setclipboard then setclipboard(ui.PathOf(s)); say("Copied the path", true) else say("This executor has no setclipboard", false) end
	end)
	tinyBtn("Clone", 2, function()
		local s = need(); if not s then return end
		local ok, c = pcall(function() local c = s:Clone(); c.Parent = s.Parent; return c end)
		say(ok and c and "Cloned" or "Could not clone that", ok and c ~= nil); dirty = true
	end)
	tinyBtn("Delete", 3, function()
		local s = need(); if not s then return end
		local ok = pcall(function() s:Destroy() end)
		if ok then EX.sel = nil; refreshProps() end
		say(ok and "Deleted" or "Could not delete that", ok); dirty = true
	end)
	tinyBtn("Teleport", 4, function()
		local s = need(); if not s then return end
		local r = Root()
		local okT = pcall(function()
			local cf = s:IsA("BasePart") and s.CFrame or (s:IsA("Model") and s:GetPivot())
			if not cf or not r then error("no") end
			r.CFrame = cf + Vector3.new(0, 4, 0)
		end)
		say(okT and "Teleported" or "That has no position to go to", okT)
	end)

	local PROPY = ACTY + 48
	local props = New("ScrollingFrame", { Position = UDim2.fromOffset(10, PROPY), Size = UDim2.fromOffset(W - 20, math.max(40, PY + PH - PROPY)), BackgroundColor3 = C_SET, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, props)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, props)

	local function fmt(v)
		local t = typeof(v)
		if t == "string" then return v
		elseif t == "number" then return tostring(math.floor(v * 1000 + 0.5) / 1000)
		elseif t == "Color3" then return ("%d, %d, %d"):format(math.floor(v.R * 255 + 0.5), math.floor(v.G * 255 + 0.5), math.floor(v.B * 255 + 0.5))
		elseif t == "Vector3" then return ("%.3f, %.3f, %.3f"):format(v.X, v.Y, v.Z)
		elseif t == "Vector2" then return ("%.3f, %.3f"):format(v.X, v.Y)
		elseif t == "Instance" then return v:GetFullName()
		elseif t == "CFrame" then local p = v.Position; return ("%.2f, %.2f, %.2f (cframe)"):format(p.X, p.Y, p.Z)
		elseif t == "UDim2" then return ("{%g, %g}, {%g, %g}"):format(v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset)
		end
		return tostring(v)
	end
	local function parse(cur, text)
		local t = typeof(cur)
		local nums = {}
		for n in text:gmatch("-?%d+%.?%d*e?-?%d*") do nums[#nums + 1] = tonumber(n) end
		if t == "string" then return text
		elseif t == "number" then return tonumber(text)
		elseif t == "boolean" then local l = text:lower(); return l == "true" or l == "1" or l == "yes"
		elseif t == "Vector3" and #nums >= 3 then return Vector3.new(nums[1], nums[2], nums[3])
		elseif t == "Vector2" and #nums >= 2 then return Vector2.new(nums[1], nums[2])
		elseif t == "Color3" and #nums >= 3 then return Color3.fromRGB(nums[1], nums[2], nums[3])
		elseif t == "UDim2" and #nums >= 4 then return UDim2.new(nums[1], nums[2], nums[3], nums[4])
		elseif t == "UDim" and #nums >= 2 then return UDim.new(nums[1], nums[2])
		elseif t == "CFrame" and #nums >= 3 then return CFrame.new(nums[1], nums[2], nums[3])
		elseif t == "BrickColor" then return BrickColor.new(text)
		elseif t == "EnumItem" then
			for _, it in ipairs(cur.EnumType:GetEnumItems()) do
				if it.Name:lower() == text:lower() then return it end
			end
		end
		return nil
	end
	local function propNames(inst)
		local cls = inst.ClassName
		if EX.propCache[cls] then return EX.propCache[cls] end
		local seen, out = {}, {}
		for cname, c in pairs(ui.Ed.DB) do
			local ok, isa = pcall(inst.IsA, inst, cname)
			if ok and isa then
				for w in c.P:gmatch("%S+") do if not seen[w] then seen[w] = true; out[#out + 1] = w end end
			end
		end
		table.sort(out)
		EX.propCache[cls] = out
		return out
	end

	-- turns "1, 2, true, hi there, nil" into real Lua values for firing a remote.
	-- returns args, n: n is the real argument count, since a "nil" argument leaves a hole a plain #args can't see
	local function parseArgs(text)
		if text:match("^%s*$") then return {}, 0 end
		local args, n = {}, 0
		local buf, depth, instr = {}, 0, nil
		local function flush()
			local t = table.concat(buf):gsub("^%s+", ""):gsub("%s+$", "")
			table.clear(buf)
			n += 1
			if t == "" then return end
			local q = t:sub(1, 1)
			if (q == '"' or q == "'") and #t >= 2 and t:sub(-1) == q then args[n] = t:sub(2, -2) return end
			local l = t:lower()
			if l == "nil" then args[n] = nil
			elseif l == "true" then args[n] = true
			elseif l == "false" then args[n] = false
			elseif l == "me" then args[n] = LP
			elseif tonumber(t) then args[n] = tonumber(t)
			elseif t:match("^Vector3%.new%(") then
				local a, b, c = t:match("%(([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%)")
				args[n] = a and Vector3.new(tonumber(a), tonumber(b), tonumber(c)) or t
			else
				args[n] = ui.FindPlayer(t) or t
			end
		end
		for i = 1, #text do
			local c = text:sub(i, i)
			if instr then
				buf[#buf + 1] = c
				if c == instr then instr = nil end
			elseif c == '"' or c == "'" then instr = c; buf[#buf + 1] = c
			elseif c == "(" then depth += 1; buf[#buf + 1] = c
			elseif c == ")" then depth -= 1; buf[#buf + 1] = c
			elseif c == "," and depth == 0 then flush()
			else buf[#buf + 1] = c end
		end
		flush()
		return args, n
	end

	local valueLabels = {}
	refreshProps = function()
		ui.EX.Highlight(EX.sel)
		for _, c in ipairs(props:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
		table.clear(valueLabels)
		local inst = EX.sel
		if not inst or not inst.Parent and inst ~= game then
			selName.Text, selInfo.Text = "Nothing selected", "Pick something in the tree"
			return
		end
		selName.Text = inst.Name
		selInfo.Text = inst.ClassName .. "  -  " .. #inst:GetChildren() .. " children"
		local order = 0
		local function header(text)
			order += 1
			New("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "  " .. text, Font = FONT_B, TextSize = 11, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order }, props)
		end
		local function row(name, getVal, setVal)
			local okV, v = pcall(getVal)
			if not okV then return end
			order += 1
			local f = New("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = order }, props)
			New("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0.42, -8, 1, 0), BackgroundTransparency = 1, Text = name, Font = FONT, TextSize = 12, TextColor3 = C_LIGHT, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, f)
			local vb = New("TextButton", { Position = UDim2.fromScale(0.42, 0), Size = UDim2.new(0.58, -6, 1, 0), BackgroundTransparency = 1, AutoButtonColor = false, Text = fmt(v), Font = FONT, TextSize = 12, TextColor3 = typeof(v) == "boolean" and (v and Color3.fromRGB(110, 210, 130) or Color3.fromRGB(255, 120, 120)) or WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, f)
			New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(26, 26, 34), BorderSizePixel = 0 }, f)
			valueLabels[#valueLabels + 1] = { lbl = vb, get = getVal, editing = false }
			local rec = valueLabels[#valueLabels]
			vb.MouseButton1Click:Connect(function()
				if not setVal then return end
				local cur = getVal()
				if typeof(cur) == "boolean" then
					local ok = pcall(setVal, not cur)
					if not ok then say("Could not change " .. name, false) end
					rec.refresh()
					return
				end
				if typeof(cur) == "Instance" or typeof(cur) == "nil" then return end
				rec.editing = true
				local tb = New("TextBox", { Position = vb.Position, Size = vb.Size, BackgroundColor3 = C_HEAD, BorderSizePixel = 0, ClearTextOnFocus = false, Text = fmt(cur), Font = FONT, TextSize = 12, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, f)
				New("UIPadding", { PaddingLeft = UDim.new(0, 4) }, tb)
				tb:CaptureFocus()
				tb.FocusLost:Connect(function(enter)
					rec.editing = false
					if enter then
						local nv = parse(cur, tb.Text)
						if nv == nil then say("Can't read that value for " .. name, false)
						else
							local ok = pcall(setVal, nv)
							say(ok and ("Set " .. name) or ("The game won't let " .. name .. " change"), ok)
						end
					end
					tb:Destroy()
					rec.refresh()
				end)
			end)
			function rec.refresh()
				local ok, nv = pcall(getVal)
				if ok and not rec.editing then
					vb.Text = fmt(nv)
					if typeof(nv) == "boolean" then vb.TextColor3 = nv and Color3.fromRGB(110, 210, 130) or Color3.fromRGB(255, 120, 120) end
				end
			end
		end
		-- remotes and bindables get a fire/invoke box above their properties
		if inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") or inst:IsA("BindableEvent") or inst:IsA("BindableFunction") or inst.ClassName == "UnreliableRemoteEvent" then
			order += 1
			local f = New("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1, LayoutOrder = order }, props)
			local argBox = New("TextBox", { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 0, 24), BackgroundColor3 = C_HEAD, BorderSizePixel = 0, ClearTextOnFocus = false, Font = FONT, TextSize = 12, TextColor3 = WHITE, PlaceholderText = "arguments, e.g. 1, \"hi\", true, me", PlaceholderColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left }, f)
			New("UICorner", { CornerRadius = UDim.new(0, 4) }, argBox)
			New("UIPadding", { PaddingLeft = UDim.new(0, 6) }, argBox)
			local remote, invokable = inst, inst:IsA("RemoteFunction") or inst:IsA("BindableFunction")
			local isBindable = inst:IsA("BindableEvent") or inst:IsA("BindableFunction")
			local label = isBindable and (invokable and "Invoke" or "Fire") or (invokable and "Invoke Server" or "Fire Server")
			local btn = New("TextButton", { Position = UDim2.fromOffset(8, 28), Size = UDim2.new(1, -16, 0, 22), BackgroundColor3 = C_ROW, BorderSizePixel = 0, AutoButtonColor = false, Text = label, Font = FONT_B, TextSize = 12, TextColor3 = WHITE }, f)
			New("UICorner", { CornerRadius = UDim.new(0, 4) }, btn)
			btn.MouseEnter:Connect(function() btn.BackgroundColor3 = C_ROWHOV end)
			btn.MouseLeave:Connect(function() btn.BackgroundColor3 = C_ROW end)
			btn.MouseButton1Click:Connect(function()
				local args, n = parseArgs(argBox.Text)
				local ok, result = pcall(function()
					if isBindable then
						if invokable then return remote:Invoke(table.unpack(args, 1, n)) end
						remote:Fire(table.unpack(args, 1, n))
					else
						if invokable then return remote:InvokeServer(table.unpack(args, 1, n)) end
						remote:FireServer(table.unpack(args, 1, n))
					end
				end)
				if not ok then say("Failed: " .. tostring(result), false)
				elseif invokable then say("Got back: " .. ui.Ser(result), true)
				else say("Fired", true) end
			end)
		end
		header("PROPERTIES")
		for _, name in ipairs(propNames(inst)) do
			row(name, function() return inst[name] end, function(v) inst[name] = v end)
		end
		local okA, attrs = pcall(inst.GetAttributes, inst)
		if okA and next(attrs) then
			header("ATTRIBUTES")
			local keys = {}
			for k in pairs(attrs) do keys[#keys + 1] = k end
			table.sort(keys)
			for _, k in ipairs(keys) do row(k, function() return inst:GetAttribute(k) end, function(v) inst:SetAttribute(k, v) end) end
		end
	end
	selectInst = function(inst)
		EX.sel = inst
		refreshProps()
		render()
	end

	-- ---- jumping to something in the tree ----
	local function reveal(inst)
		search, box.Text = "", ""
		local cur = inst.Parent
		while cur and cur ~= game do EX.expanded[cur] = true; cur = cur.Parent end
		flatten()
		selectInst(inst)
		for i, node in ipairs(flat) do
			if node.inst == inst then
				list.CanvasPosition = Vector2.new(0, math.max(0, (i - 1) * RH - list.AbsoluteSize.Y / 2))
				break
			end
		end
		render()
	end

	table.insert(EX.conns, UIS.InputBegan:Connect(function(i, gp)
		local click = i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
		if EX.menu and (click or i.UserInputType == Enum.UserInputType.MouseButton2) then
			local p, at, size = ui.MousePos(i), EX.menu.AbsolutePosition, EX.menu.AbsoluteSize
			if p.X < at.X or p.Y < at.Y or p.X > at.X + size.X or p.Y > at.Y + size.Y then EX.menu:Destroy(); EX.menu = nil end
		end
		if not (picking and click) or gp then return end
		local cam = workspace.CurrentCamera
		local screen = i.UserInputType == Enum.UserInputType.Touch and Vector2.new(i.Position.X, i.Position.Y) or UIS:GetMouseLocation()
		local ray = i.UserInputType == Enum.UserInputType.Touch and cam:ScreenPointToRay(screen.X, screen.Y) or cam:ViewportPointToRay(screen.X, screen.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { LP.Character }
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 5000, params)
		picking = false
		pickBtn.Text = "Pick"
		if hit then reveal(hit.Instance) else say("Nothing there", false) end
	end))

	-- ---- right-click menu ----
	local function setOpen(inst, open, depth)
		EX.expanded[inst] = open or nil
		if depth <= 0 then return end
		local ok, kids = pcall(inst.GetChildren, inst)
		if ok then for _, k in ipairs(kids) do setOpen(k, open, depth - 1) end end
	end
	rowMenu = function(inst)
		if EX.menu then EX.menu:Destroy(); EX.menu = nil end
		local items = {}
		local function item(label, fn) items[#items + 1] = { label, fn } end
		local function copy(text, what)
			if type(setclipboard) == "function" then setclipboard(text); say("Copied the " .. what, true) else say("This executor has no setclipboard", false) end
		end
		if inst:IsA("LuaSourceContainer") then item("View script", function() ui.EX.ViewScript(inst, say) end) end
		item("Copy path", function() copy(ui.PathOf(inst), "path") end)
		item("Copy name", function() copy(inst.Name, "name") end)
		item("Rename", function()
			local tb = New("TextBox", { Position = selName.Position, Size = selName.Size, BackgroundColor3 = C_HEAD, BorderSizePixel = 0, ClearTextOnFocus = false, Font = FONT_B, TextSize = 14, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = inst.Name, ZIndex = 5 }, win)
			tb:CaptureFocus()
			tb.FocusLost:Connect(function(enter)
				if enter and tb.Text ~= "" then
					local ok = pcall(function() inst.Name = tb.Text end)
					say(ok and "Renamed" or "Could not rename that", ok)
					dirty = true; refreshProps()
				end
				tb:Destroy()
			end)
		end)
		item("Duplicate", function()
			local ok, c = pcall(function() local c = inst:Clone(); c.Parent = inst.Parent; return c end)
			say(ok and c and "Duplicated" or "Could not duplicate that", ok and c ~= nil); dirty = true
		end)
		item("Delete", function()
			local ok = pcall(function() inst:Destroy() end)
			if ok then EX.sel = nil; refreshProps() end
			say(ok and "Deleted" or "Could not delete that", ok); dirty = true
		end)
		item("Teleport to", function()
			local r = Root()
			local ok = pcall(function()
				local cf = inst:IsA("BasePart") and inst.CFrame or (inst:IsA("Model") and inst:GetPivot())
				if not cf or not r then error("no") end
				r.CFrame = cf + Vector3.new(0, 4, 0)
			end)
			say(ok and "Teleported" or "That has no position to go to", ok)
		end)
		if inst.Parent and inst.Parent ~= game then item("Select parent", function() reveal(inst.Parent) end) end
		item("Show in tree", function() reveal(inst) end)
		item("Expand children", function() setOpen(inst, true, 2); dirty = true end)
		item("Collapse all", function() table.clear(EX.expanded); dirty = true end)

		local MW, IH = 150, 22
		local height = #items * IH + 8
		local p = ui.MousePos()
		local screen = ui.Gui.AbsoluteSize
		local menu = New("Frame", { Name = "ZenithExplorerMenu", Position = UDim2.fromOffset(math.clamp(p.X - MW, 4, math.max(4, screen.X - MW - 4)), math.clamp(p.Y, 4, math.max(4, screen.Y - height - 4))), Size = UDim2.fromOffset(MW, height), BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0, Active = true, ZIndex = 200 }, ui.Gui)
		New("UICorner", { CornerRadius = UDim.new(0, 6) }, menu)
		New("UIStroke", { Color = Accent(0.2), Transparency = 0.4 }, menu)
		for n, it in ipairs(items) do
			local b = New("TextButton", { Position = UDim2.fromOffset(4, 4 + (n - 1) * IH), Size = UDim2.fromOffset(MW - 8, IH), BackgroundColor3 = C_ROWHOV, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "  " .. it[1], Font = FONT, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 201 }, menu)
			b.MouseEnter:Connect(function() b.BackgroundTransparency = 0 end)
			b.MouseLeave:Connect(function() b.BackgroundTransparency = 1 end)
			b.MouseButton1Click:Connect(function()
				if EX.menu then EX.menu:Destroy(); EX.menu = nil end
				it[2]()
			end)
		end
		EX.menu = menu
	end

	-- ---- loop ----
	table.insert(EX.conns, RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local gate = search ~= "" and 1 or 0.2
		if search ~= "" and now - lastScan > 3 then dirty = true end
		if dirty and now - lastScan > gate then
			dirty = false; lastScan = now
			flatten(); render()
			if EX.sel and not EX.sel.Parent then EX.sel = nil; refreshProps() end
		end
		if now - (EX.valT or 0) > 0.5 then
			EX.valT = now
			for _, r in ipairs(valueLabels) do if r.refresh then r.refresh() end end
		end
	end))
	flatten(); render()
	updateReserve()
end
Module{ Name = "Zenith Explorer", Category = "Utility", Desc = "A game explorer like Studio's, docked to the right edge. Browse every service and object in the game, search by name or class, and click one to see and edit its properties and attributes. Fire or invoke a selected RemoteEvent, RemoteFunction, BindableEvent or BindableFunction with your own arguments. Right-click (or long-press) anything for more: view a script, rename, duplicate, delete, teleport, select its parent. Pick selects whatever you click in the world, and the selection is outlined in 3D.",
	OnEnable = function(m) ui.EX.mod = m; ui.EX.Build() end,
	OnDisable = function(m) ui.EX.Destroy() end }


----------------------------------------------------------------------
-- Remote Spy: logs what the game's remotes are sent, and lets you copy, replay, ignore or block them
----------------------------------------------------------------------
ui.RS = { log = {}, ignored = {}, blocked = {}, active = false }
function ui.RS.Install()
	local RS = ui.RS
	if RS.hooked then return true end
	if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return false end
	local old
	local queue = RS.queue or {}
	RS.queue = queue
	local ok = pcall(function()
		old = hookmetamethod(game, "__namecall", (newcclosure or function(f) return f end)(function(self, ...)
			local method = getnamecallmethod()
			if RS.active and (method == "FireServer" or method == "InvokeServer") then
				local cn = typeof(self) == "Instance" and self.ClassName
				if cn == "RemoteEvent" or cn == "RemoteFunction" or cn == "UnreliableRemoteEvent" then
					if not (checkcaller and checkcaller() and not RS.logOwn) and not RS.ignored[self] then
						queue[#queue + 1] = { remote = self, method = method, args = table.pack(...), t = os.clock() }
						if #queue > 400 then table.remove(queue, 1) end
					end
					if RS.blocked[self] then return nil end
				end
			end
			return old(self, ...)
		end))
	end)
	RS.hooked = ok
	return ok
end
function ui.RS.Destroy()
	local RS = ui.RS
	RS.active = false
	if RS.win then RS.win:Destroy(); RS.win = nil end
	for _, c in ipairs(RS.conns or {}) do c:Disconnect() end
	RS.conns = nil
end
function ui.RS.Build()
	local RS = ui.RS
	if RS.win then return end
	local win, W, H = ui.NewWindow("ZenithRemoteSpy", "Remote Spy", 820, 480, function()
		if RS.mod then SetEnabled(RS.mod, false) else ui.RS.Destroy() end
	end)
	RS.win, RS.conns = win, {}
	local LW = math.floor(W * 0.38)
	local groups, order, selR, selCall = {}, {}, nil, nil
	local rebuildList, showCall

	local list = New("ScrollingFrame", { Position = UDim2.fromOffset(10, 48), Size = UDim2.fromOffset(LW - 10, H - 100), BackgroundColor3 = C_SET, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, list)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, list)
	New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, list)
	local status = ui.WLabel(win, "Waiting for remotes...", 10, H - 46, LW - 10, 14, 11, C_DIM)
	ui.WBtn(win, "Clear", 10, H - 30, 70, 22, function() groups, order, selR, selCall = {}, {}, nil, nil; table.clear(RS.log); rebuildList(); showCall(nil) end)
	local pauseB
	pauseB = ui.WBtn(win, "Pause", 86, H - 30, 70, 22, function()
		RS.paused = not RS.paused
		pauseB.Text = RS.paused and "Resume" or "Pause"
	end)

	local RX = LW + 10
	local RW = W - RX - 10
	local title = ui.WLabel(win, "Select a remote", RX, 46, RW, 20, 15, WHITE, FONT_B)
	local sub = ui.WLabel(win, "", RX, 66, RW, 14, 11, C_DIM)
	local code = New("TextBox", { Position = UDim2.fromOffset(RX, 88), Size = UDim2.fromOffset(RW, H - 160), BackgroundColor3 = C_SET, BorderSizePixel = 0, ClearTextOnFocus = false, MultiLine = true, TextEditable = false, TextWrapped = true, Font = Enum.Font.Code, TextSize = 12, TextColor3 = Color3.fromRGB(204, 204, 204), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, code)
	New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingRight = UDim.new(0, 8) }, code)

	local function callCode(g, c)
		local parts = {}
		for i = 1, c.args.n do parts[i] = ui.Ser(c.args[i]) end
		return ui.PathOf(g.remote) .. ":" .. c.method .. "(" .. table.concat(parts, ", ") .. ")"
	end
	showCall = function(c)
		selCall = c
		if not selR then title.Text, sub.Text, code.Text = "Select a remote", "", "" return end
		local g = groups[selR]
		title.Text = selR.Name
		sub.Text = selR.ClassName .. "  -  " .. g.count .. " calls" .. (RS.blocked[selR] and "  -  BLOCKED" or "") .. (RS.ignored[selR] and "  -  IGNORED" or "")
		c = c or g.calls[#g.calls]
		selCall = c
		code.Text = c and callCode(g, c) or ""
	end
	local function selectedGroup() return selR and groups[selR] end
	ui.WBtn(win, "Copy Code", RX, H - 66, 90, 24, function()
		if selCall and selectedGroup() and setclipboard then setclipboard(callCode(selectedGroup(), selCall)); status.Text = "Copied" end
	end)
	ui.WBtn(win, "Run Again", RX + 96, H - 66, 90, 24, function()
		local g = selectedGroup()
		if not (g and selCall) then return end
		RS.logOwn = true
		local old = RS.active
		RS.active = false
		task.spawn(function()
			local ok, err = pcall(function() g.remote[selCall.method](g.remote, table.unpack(selCall.args, 1, selCall.args.n)) end)
			RS.active = old
			status.Text = ok and "Sent again" or ("Failed: " .. tostring(err))
		end)
	end)
	ui.WBtn(win, "Ignore", RX + 192, H - 66, 70, 24, function()
		if selR then RS.ignored[selR] = not RS.ignored[selR] or nil; showCall(selCall) end
	end)
	ui.WBtn(win, "Block", RX + 268, H - 66, 70, 24, function()
		if selR then RS.blocked[selR] = not RS.blocked[selR] or nil; showCall(selCall) end
	end)
	ui.WBtn(win, "Copy Path", RX + 344, H - 66, 90, 24, function()
		if selR and setclipboard then setclipboard(ui.PathOf(selR)); status.Text = "Copied the path" end
	end)

	local rowsGui = {}
	rebuildList = function()
		for _, r in pairs(rowsGui) do r:Destroy() end
		table.clear(rowsGui)
		for i, r in ipairs(order) do
			local g = groups[r]
			local b = New("TextButton", { Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = (selR == r) and C_ROWHOV or C_ROW, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = i }, list)
			New("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
			New("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -60, 1, 0), BackgroundTransparency = 1, Text = (r.ClassName == "RemoteFunction" and "[F] " or "[E] ") .. r.Name, Font = FONT, TextSize = 12, TextColor3 = RS.ignored[r] and C_DIM or WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, b)
			New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(46, 24), BackgroundTransparency = 1, Text = tostring(g.count), Font = FONT_B, TextSize = 11, TextColor3 = RS.blocked[r] and Color3.fromRGB(255, 105, 105) or C_DIM, TextXAlignment = Enum.TextXAlignment.Right }, b)
			b.MouseButton1Click:Connect(function() selR = r; rebuildList(); showCall(nil) end)
			rowsGui[i] = b
		end
	end

	local dirtyList = false
	table.insert(RS.conns, RunService.Heartbeat:Connect(function()
		local q = RS.queue
		if not q or #q == 0 then return end
		if RS.paused then table.clear(q) return end
		local cap = (RS.mod and RS.mod.Values["Calls Kept"]) or 50
		for i = 1, math.min(#q, 40) do
			local c = table.remove(q, 1)
			local g = groups[c.remote]
			if not g then
				g = { remote = c.remote, calls = {}, count = 0 }
				groups[c.remote] = g
				order[#order + 1] = c.remote
				dirtyList = true
			end
			g.count += 1
			g.calls[#g.calls + 1] = c
			if #g.calls > cap then table.remove(g.calls, 1) end
			if selR == c.remote then showCall(nil) end
		end
		dirtyList = true
	end))
	local last = 0
	table.insert(RS.conns, RunService.Heartbeat:Connect(function()
		if dirtyList and os.clock() - last > 0.4 then
			dirtyList, last = false, os.clock()
			rebuildList()
			status.Text = #order .. " remotes seen"
		end
	end))
end
Module{ Name = "Remote Spy", Category = "Utility", Desc = "Watches the remotes your client sends (FireServer and InvokeServer) and lists each one with its arguments. Copy a call as code, send it again, ignore a noisy remote or block one. Needs an executor that supports hookmetamethod.",
	Settings = { Slider("Calls Kept", 10, 200, 10, 50, "How many recent calls are remembered for each remote.") },
	OnEnable = function(m)
		ui.RS.mod = m
		if not ui.RS.Install() then
			ui.Notify("Remote Spy needs hookmetamethod, which your executor doesn't have", false)
			task.defer(function() SetEnabled(m, false) end)
			return
		end
		ui.RS.active, ui.RS.paused = true, false
		ui.RS.Build()
	end,
	OnDisable = function(m) ui.RS.Destroy() end }

----------------------------------------------------------------------
-- Macros: record keys and clicks, add waits, commands and module toggles, play them back, bind them to a key
----------------------------------------------------------------------
ui.MC = { macros = {}, dir = ui.Dir .. "/Macros" }
function ui.MC.Load()
	local MC = ui.MC
	MC.macros = {}
	if not ui.CanFS or type(listfiles) ~= "function" then return end
	pcall(function()
		for _, f in ipairs(listfiles(MC.dir)) do
			local nm = tostring(f):match("([^/\\]+)%.json$")
			if nm then
				local ok, d = pcall(function() return game:GetService("HttpService"):JSONDecode(readfile(f)) end)
				if ok and type(d) == "table" and type(d.steps) == "table" then MC.macros[#MC.macros + 1] = { name = nm, steps = d.steps, bind = d.bind, loops = d.loops or 1 } end
			end
		end
	end)
	table.sort(MC.macros, function(a, b) return a.name:lower() < b.name:lower() end)
end
function ui.MC.Save(mac)
	if not ui.CanFS then return ui.Notify("Saving macros needs file functions", false) end
	pcall(function() if not isfolder(ui.MC.dir) then makefolder(ui.MC.dir) end end)
	ui.WriteFile(ui.MC.dir .. "/" .. mac.name .. ".json", game:GetService("HttpService"):JSONEncode({ steps = mac.steps, bind = mac.bind, loops = mac.loops }))
end
function ui.MC.Describe(s)
	if s.t == "key" then return (s.down and "Press " or "Release ") .. s.key
	elseif s.t == "mouse" then return (s.down and "Mouse down " or "Mouse up ") .. (s.btn == 2 and "right" or "left") .. " at " .. math.floor(s.x or 0) .. ", " .. math.floor(s.y or 0)
	elseif s.t == "wait" then return ("Wait %.2fs"):format(s.s or 0)
	elseif s.t == "cmd" then return "Command: " .. tostring(s.text)
	elseif s.t == "mod" then return (s.state == "on" and "Turn on " or s.state == "off" and "Turn off " or "Toggle ") .. tostring(s.name)
	end
	return tostring(s.t)
end
-- runs a command exactly as if it was typed in the admin command bar, whether or not AdminCommands is on
function ui.MC.Cmd(text)
	local cm = ui.FindModule("admincommands")
	if not cm then return ui.Notify("Admin commands are not available", false) end
	local pf = cm.Values.Prefix
	if type(pf) ~= "string" or pf == "" then pf = ";" end
	ui.RunCommand(pf .. text:gsub("^%s*[;!%.:%-%$%?,']", ""), cm)
end
function ui.MC.Play(mac, onDone)
	local MC = ui.MC
	if MC.playing then return ui.Notify("A macro is already playing", false) end
	local VIM = game:GetService("VirtualInputManager")
	MC.playing = { stop = false }
	local run = MC.playing
	task.spawn(function()
		local loops = mac.loops or 1
		local n = 0
		repeat
			n += 1
			for _, s in ipairs(mac.steps) do
				if run.stop then break end
				if s.t == "wait" then
					local left = (s.s or 0) / math.max(0.1, MC.speed or 1)
					while left > 0 and not run.stop do local d = math.min(left, 0.1); task.wait(d); left -= d end
				elseif s.t == "key" then
					local ok, kc = pcall(function() return Enum.KeyCode[s.key] end)
					if ok and kc then pcall(function() VIM:SendKeyEvent(s.down, kc, false, game) end) end
				elseif s.t == "mouse" then
					pcall(function() VIM:SendMouseButtonEvent(s.x or 0, s.y or 0, (s.btn or 1) - 1, s.down, game, 0) end)
				elseif s.t == "cmd" then
					ui.MC.Cmd(tostring(s.text))
				elseif s.t == "mod" then
					local m = ui.FindModule(tostring(s.name))
					if m then
						if s.state == "on" then SetEnabled(m, true) elseif s.state == "off" then SetEnabled(m, false) else ToggleModule(m) end
					end
				end
			end
		until run.stop or (loops > 0 and n >= loops)
		MC.playing = nil
		if onDone then onDone() end
	end)
end
function ui.MC.Stop() if ui.MC.playing then ui.MC.playing.stop = true end end
function ui.MC.Destroy()
	local MC = ui.MC
	MC.Stop()
	MC.recording = nil
	if MC.win then MC.win:Destroy(); MC.win = nil end
	for _, c in ipairs(MC.conns or {}) do c:Disconnect() end
	MC.conns = nil
end
function ui.MC.Build()
	local MC = ui.MC
	if MC.win then return end
	ui.MC.Load()
	local win, W, H = ui.NewWindow("ZenithMacros", "Macros", 820, 470, function()
		if MC.mod then SetEnabled(MC.mod, false) else ui.MC.Destroy() end
	end)
	MC.win, MC.conns = win, {}
	local LW = math.floor(W * 0.34)
	local selM
	local drawList, drawSteps, say
	local nameBox = ui.WBox(win, 10, 48, LW - 76, 26, "New macro name")
	local status = ui.WLabel(win, "", 10, H - 22, W - 20, 14, 11, C_DIM)
	say = function(t, good) status.Text = t; status.TextColor3 = good == false and Color3.fromRGB(255, 105, 105) or C_DIM end
	ui.WBtn(win, "Create", LW - 60, 48, 60, 26, function()
		local nm = nameBox.Text:gsub("[^%w _%-]", ""):gsub("^%s+", ""):gsub("%s+$", "")
		if nm == "" then return say("Type a name first", false) end
		for _, m in ipairs(MC.macros) do if m.name == nm then selM = m; drawList(); drawSteps() return say("That name is taken", false) end end
		local mac = { name = nm, steps = {}, loops = 1 }
		MC.macros[#MC.macros + 1] = mac
		table.sort(MC.macros, function(a, b) return a.name:lower() < b.name:lower() end)
		selM = mac
		nameBox.Text = ""
		ui.MC.Save(mac); drawList(); drawSteps()
	end)
	local list = New("ScrollingFrame", { Position = UDim2.fromOffset(10, 80), Size = UDim2.fromOffset(LW - 10, H - 106), BackgroundColor3 = C_SET, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, list)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, list)
	New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, list)

	local RX = LW + 10
	local RW = W - RX - 10
	local title = ui.WLabel(win, "Pick or create a macro", RX, 46, RW - 4, 20, 15, WHITE, FONT_B)
	local steps = New("ScrollingFrame", { Position = UDim2.fromOffset(RX, 110), Size = UDim2.fromOffset(RW, H - 200), BackgroundColor3 = C_SET, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, steps)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, steps)
	New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 2), PaddingRight = UDim.new(0, 4) }, steps)

	-- row 1: play / record / loops / bind
	local playB, recB, bindB, loopB
	local function refreshBtns()
		if playB then playB.Text = MC.playing and "Stop" or "Play" end
		if recB then recB.Text = MC.recording and "Stop Recording" or "Record" end
		if loopB and selM then loopB.Text = "Loops: " .. ((selM.loops or 1) == 0 and "forever" or selM.loops or 1) end
		if bindB and selM then bindB.Text = MC.binding and "Press a key..." or ("Bind: " .. (selM.bind or "none")) end
	end
	playB = ui.WBtn(win, "Play", RX, 72, 70, 26, function()
		if MC.playing then ui.MC.Stop() return end
		if not selM or #selM.steps == 0 then return say("Nothing to play yet", false) end
		ui.MC.Play(selM, function() refreshBtns(); say("Finished", true) end)
		refreshBtns()
	end)
	recB = ui.WBtn(win, "Record", RX + 76, 72, 110, 26, function()
		if not selM then return say("Pick a macro first", false) end
		if MC.recording then
			MC.recording = nil
			ui.MC.Save(selM); drawSteps(); say("Saved " .. #selM.steps .. " steps", true)
		else
			MC.recording = { mac = selM, last = os.clock() }
			say("Recording. Press keys and click in the game. Press the Record button again to stop.", true)
		end
		refreshBtns()
	end)
	loopB = ui.WBtn(win, "Loops: 1", RX + 192, 72, 110, 26, function()
		if not selM then return end
		local order = { 1, 2, 3, 5, 10, 0 }
		local i = table.find(order, selM.loops or 1) or 0
		selM.loops = order[i % #order + 1]
		ui.MC.Save(selM); refreshBtns()
	end)
	bindB = ui.WBtn(win, "Bind: none", RX + 308, 72, 130, 26, function()
		if not selM then return end
		if selM.bind and not MC.binding then selM.bind = nil; ui.MC.Save(selM); refreshBtns() return end
		MC.binding = true; refreshBtns()
	end)

	-- row 2 (bottom): manual steps
	local by = H - 84
	local waitBox = ui.WBox(win, RX, by, 60, 24, "secs")
	ui.WBtn(win, "+ Wait", RX + 64, by, 60, 24, function()
		if not selM then return end
		local n = tonumber(waitBox.Text)
		if not n or n < 0 then return say("Type seconds like 0.5", false) end
		table.insert(selM.steps, { t = "wait", s = n }); ui.MC.Save(selM); drawSteps()
	end)
	local cmdBox = ui.WBox(win, RX + 132, by, 150, 24, "command, e.g. fly")
	ui.WBtn(win, "+ Command", RX + 286, by, 80, 24, function()
		if not selM or cmdBox.Text == "" then return end
		table.insert(selM.steps, { t = "cmd", text = cmdBox.Text }); ui.MC.Save(selM); drawSteps()
	end)
	local modBox = ui.WBox(win, RX + 372, by, 120, 24, "module name")
	ui.WBtn(win, "+ Toggle", RX + 496, by, 66, 24, function()
		if not selM then return end
		local m = ui.FindModule(modBox.Text)
		if not m then return say("No module called that", false) end
		table.insert(selM.steps, { t = "mod", name = m.Name, state = "toggle" }); ui.MC.Save(selM); drawSteps()
	end)
	ui.WBtn(win, "Delete Macro", RX, by + 30, 100, 24, function()
		if not selM then return end
		pcall(function() if delfile then delfile(MC.dir .. "/" .. selM.name .. ".json") end end)
		table.remove(MC.macros, table.find(MC.macros, selM))
		selM = nil; drawList(); drawSteps()
	end)
	ui.WBtn(win, "Clear Steps", RX + 106, by + 30, 90, 24, function()
		if not selM then return end
		selM.steps = {}; ui.MC.Save(selM); drawSteps()
	end)

	drawSteps = function()
		for _, c in ipairs(steps:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
		if not selM then title.Text = "Pick or create a macro" refreshBtns() return end
		title.Text = selM.name .. "  (" .. #selM.steps .. " steps)"
		for i, s in ipairs(selM.steps) do
			if i > 400 then break end
			local f = New("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, LayoutOrder = i }, steps)
			New("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -30, 1, 0), BackgroundTransparency = 1, Text = i .. ".  " .. ui.MC.Describe(s), Font = FONT, TextSize = 12, TextColor3 = (s.t == "wait") and C_DIM or WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, f)
			local x = New("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Text = "x", Font = FONT_B, TextSize = 12, TextColor3 = C_DIM }, f)
			x.MouseButton1Click:Connect(function() table.remove(selM.steps, i); ui.MC.Save(selM); drawSteps() end)
		end
		refreshBtns()
	end
	drawList = function()
		for _, c in ipairs(list:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
		if #MC.macros == 0 then
			New("TextLabel", { Size = UDim2.new(1, -4, 0, 60), BackgroundTransparency = 1, Text = "No macros yet. Type a name above and press Create, then Record.", Font = FONT, TextSize = 12, TextColor3 = C_DIM, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, list)
		end
		for i, m in ipairs(MC.macros) do
			local b = New("TextButton", { Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = (selM == m) and C_ROWHOV or C_ROW, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = i }, list)
			New("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
			New("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -60, 1, 0), BackgroundTransparency = 1, Text = m.name, Font = FONT, TextSize = 12, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, b)
			New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(48, 24), BackgroundTransparency = 1, Text = m.bind or "", Font = FONT_B, TextSize = 11, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Right }, b)
			b.MouseButton1Click:Connect(function() selM = m; drawList(); drawSteps() end)
		end
	end

	-- recording and bound keys
	table.insert(MC.conns, UIS.InputBegan:Connect(function(i, gp)
		if MC.binding and i.UserInputType == Enum.UserInputType.Keyboard then
			MC.binding = nil
			if i.KeyCode ~= Enum.KeyCode.Escape and selM then selM.bind = i.KeyCode.Name; ui.MC.Save(selM) end
			refreshBtns(); drawList()
			return
		end
		if UIS:GetFocusedTextBox() then return end
		local rec = MC.recording
		if rec then
			local now = os.clock()
			local dt = now - rec.last
			if dt > 0.03 then table.insert(rec.mac.steps, { t = "wait", s = math.floor(dt * 100 + 0.5) / 100 }) end
			rec.last = now
			if i.UserInputType == Enum.UserInputType.Keyboard then
				table.insert(rec.mac.steps, { t = "key", key = i.KeyCode.Name, down = true })
			elseif i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.MouseButton2 then
				local p = UIS:GetMouseLocation()
				table.insert(rec.mac.steps, { t = "mouse", btn = i.UserInputType == Enum.UserInputType.MouseButton2 and 2 or 1, down = true, x = p.X, y = p.Y })
			end
			return
		end
		if i.UserInputType == Enum.UserInputType.Keyboard and not gp then
			for _, m in ipairs(MC.macros) do
				if m.bind == i.KeyCode.Name then
					if MC.playing then ui.MC.Stop() else ui.MC.Play(m, refreshBtns) end
					refreshBtns()
					break
				end
			end
		end
	end))
	table.insert(MC.conns, UIS.InputEnded:Connect(function(i)
		local rec = MC.recording
		if not rec or UIS:GetFocusedTextBox() then return end
		local now = os.clock()
		local dt = now - rec.last
		if i.UserInputType == Enum.UserInputType.Keyboard then
			if dt > 0.03 then table.insert(rec.mac.steps, { t = "wait", s = math.floor(dt * 100 + 0.5) / 100 }) end
			rec.last = now
			table.insert(rec.mac.steps, { t = "key", key = i.KeyCode.Name, down = false })
		elseif i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.MouseButton2 then
			if dt > 0.03 then table.insert(rec.mac.steps, { t = "wait", s = math.floor(dt * 100 + 0.5) / 100 }) end
			rec.last = now
			local p = UIS:GetMouseLocation()
			table.insert(rec.mac.steps, { t = "mouse", btn = i.UserInputType == Enum.UserInputType.MouseButton2 and 2 or 1, down = false, x = p.X, y = p.Y })
		end
	end))
	drawList(); drawSteps(); refreshBtns()
end
Module{ Name = "Macros", Category = "Utility", Desc = "Record your keys and clicks, add waits, chat commands and module toggles, then play the macro back, loop it and bind it to a key. Commands cover every module, so a macro can do anything Zenith can. Saved in Zenith/Macros. Bound macros keep working while this module is on.",
	Settings = { Slider("Speed", 0.5, 4, 0.5, 1, "How fast waits play back. 2 is twice as fast.") },
	OnChanged = function(m) ui.MC.speed = m.Values.Speed end,
	OnEnable = function(m) ui.MC.mod = m; ui.MC.speed = m.Values.Speed; ui.MC.Build() end,
	OnDisable = function(m) ui.MC.Destroy() end }

Module{ Name = "Waypoints", Category = "Utility", Passive = true, NoSave = true, Desc = "Ten waypoint slots for the game you are in. Name them, save your position, and teleport back. They are kept per game in their own file, separate from your config.",
	Settings = {
		Mode("Slot", function() return ui.WP.Labels() end, "1: empty", "Which of the ten slots the buttons below use."),
		{ Name = "Name", Type = "Text", Placeholder = "waypoint name", Default = "", Desc = "The name given to the selected slot when you save or rename it." },
		Button("Save Here", "Saves your current position into the selected slot, using the name above.", function(m)
			local r = Root()
			if not r then ui.Notify("You need a character", false) return end
			local i = ui.WP.Sel(m)
			local name = tostring(m.Values.Name or "")
			if name == "" then name = "Waypoint " .. i end
			ui.WP.Slots()[tostring(i)] = { name = name, cf = { r.CFrame:GetComponents() } }
			ui.WP.Write(); ui.WP.Refresh(m)
			ui.Notify("Saved " .. name, true)
		end),
		Button("Teleport", "Teleports you to the selected slot.", function(m)
			local w, r = ui.WP.Slots()[tostring(ui.WP.Sel(m))], Root()
			if w and r then r.CFrame = CFrame.new(table.unpack(w.cf)); ui.Notify("Teleported to " .. w.name, true)
			else ui.Notify("That slot is empty", false) end
		end),
		Button("Rename", "Gives the selected slot the name above without moving it.", function(m)
			local w = ui.WP.Slots()[tostring(ui.WP.Sel(m))]
			local name = tostring(m.Values.Name or "")
			if w and name ~= "" then w.name = name; ui.WP.Write(); ui.WP.Refresh(m) else ui.Notify("Pick a filled slot and type a name first", false) end
		end),
		Button("Clear", "Empties the selected slot.", function(m)
			ui.WP.Slots()[tostring(ui.WP.Sel(m))] = nil
			ui.WP.Write(); ui.WP.Refresh(m)
		end),
	} }
end
-- FPS Unlocker
Module{ Name = "FPS Unlocker", Category = "Utility", Desc = "Raises the game's frame rate cap above the default 60.",
	Settings = {
		Slider("FPS Cap", 30, 1000, 10, 240, "The highest frame rate the game is allowed to run at."),
		Toggle("Uncapped", false, "Removes the limit completely. Your screen and hardware decide the speed."),
	},
	OnEnable = function(m)
		if type(setfpscap) ~= "function" then
			ui.Notify("Your executor can't change the FPS cap", false)
			task.defer(function() SetEnabled(m, false, true) end)
			return
		end
		pcall(setfpscap, m.Values.Uncapped and 0 or m.Values["FPS Cap"])
	end,
	OnChanged = function(m)
		if m.Enabled and type(setfpscap) == "function" then pcall(setfpscap, m.Values.Uncapped and 0 or m.Values["FPS Cap"]) end
	end,
	OnDisable = function(m) if type(setfpscap) == "function" then pcall(setfpscap, 60) end end }

-- High Performance Mode: client-side only. Everything it changes is remembered and put back when it is turned off.
ui.HP = {}
function ui.HP.Set(m, inst, prop, val)
	local ok, old = pcall(function() return inst[prop] end)
	if ok and old ~= val then
		local o = m._o
		o[#o + 1] = { inst, prop, old }
		pcall(function() inst[prop] = val end)
	end
end
function ui.HP.Do(m, inst)
	if not m._o or inst.Name:sub(1, 6) == "Zenith" or inst:IsA("Terrain") then return end
	local V = m.Values
	local function set(prop, val) ui.HP.Set(m, inst, prop, val) end
	if V["Simplify Players"] and inst:IsA("Accessory") then
		local ch = inst.Parent
		local hnd = inst:FindFirstChild("Handle")
		if hnd and ch and ch ~= LP.Character and Players:GetPlayerFromCharacter(ch) then ui.HP.Set(m, hnd, "LocalTransparencyModifier", 1) end
		return
	end
	if inst:IsA("BasePart") or inst:IsA("Decal") or inst:IsA("Texture") or inst:IsA("SurfaceAppearance") or inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") then
		if V["Keep Players"] then
			local mdl = inst:FindFirstAncestorOfClass("Model")
			if mdl and m._chars[mdl] then return end
		end
	end
	if inst:IsA("BasePart") then
		if V["Simple Materials"] then
			set("Material", Enum.Material.Plastic); set("Reflectance", 0)
			if inst:IsA("MeshPart") then set("RenderFidelity", Enum.RenderFidelity.Performance) end
		end
		if V["No Shadows"] then set("CastShadow", false) end
		if V["Cull Distant Parts"] and m._parts then m._parts[#m._parts + 1] = inst end
	elseif inst:IsA("Decal") or inst:IsA("Texture") then
		if V["Remove Textures"] then set("Transparency", 1) end
	elseif inst:IsA("SurfaceAppearance") then
		if V["Remove Textures"] then
			local o = m._o
			o[#o + 1] = { inst, "Parent", inst.Parent }
			inst.Parent = nil
		end
	elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") then
		if V["No Particles"] then set("Enabled", false) end
	elseif inst:IsA("Light") then
		if V["No Lights"] then set("Enabled", false) end
	elseif inst:IsA("Explosion") then
		set("Visible", false)
	elseif inst:IsA("Humanoid") then
		if V["Simplify Players"] and inst.Parent ~= LP.Character then
			set("DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None)
			set("HealthDisplayType", Enum.HumanoidHealthDisplayType.AlwaysOff)
		end
	elseif inst:IsA("PostEffect") then
		if V["No Post Effects"] then set("Enabled", false) end
	elseif inst:IsA("Atmosphere") then
		if V["No Post Effects"] then set("Density", 0) end
	end
end
function ui.HP.Apply(m)
	m._o, m._chars = {}, {}
	local V = m.Values
	local function watch(p)
		if p.Character then m._chars[p.Character] = true end
		Hook(m, p.CharacterAdded, function(c) m._chars[c] = true end)
	end
	for _, p in ipairs(Players:GetPlayers()) do watch(p) end
	Hook(m, Players.PlayerAdded, watch)
	ui.Perf = V["Optimize Zenith"] and true or false
	if V["No Shadows"] then ui.HP.Set(m, Lighting, "GlobalShadows", false) end
	if V["Simple Materials"] then
		ui.HP.Set(m, Lighting, "EnvironmentDiffuseScale", 0); ui.HP.Set(m, Lighting, "EnvironmentSpecularScale", 0)
	end
	m._parts, m._hid, m._ci = {}, {}, 1
	if V["Throttle Physics"] then pcall(function() ui.HP.Set(m, settings().Physics, "PhysicsEnvironmentalThrottle", Enum.EnviromentalPhysicsThrottle.Always) end) end
	if V["Uncap FPS"] and type(setfpscap) == "function" then pcall(setfpscap, 0); m._fpscap = true end
	if V["Flat Terrain"] then
		local t = workspace.Terrain
		pcall(function() ui.HP.Set(m, t.Clouds, "Enabled", false) end)
		ui.HP.Set(m, t, "WaterWaveSize", 0); ui.HP.Set(m, t, "WaterWaveSpeed", 0); ui.HP.Set(m, t, "WaterReflectance", 0)
		pcall(function() ui.HP.Set(m, t, "Decoration", false) end)
	end
	if V["Low Quality"] then
		pcall(function() ui.HP.Set(m, settings().Rendering, "QualityLevel", Enum.QualityLevel.Level01) end)
		pcall(function() ui.HP.Set(m, UserSettings():GetService("UserGameSettings"), "SavedQualityLevel", Enum.SavedQualitySetting.QualityLevel1) end)
	end
	if V["Simple Materials"] then pcall(function() ui.HP.Set(m, settings().Rendering, "MeshPartDetailLevel", Enum.MeshPartDetailLevel.Level04) end) end
	-- engine flags, the same kind of settings launchers like Bloxstrap change. Some only take effect after a rejoin.
	m._ff = {}
	if V["Fast Flags"] and type(setfflag) == "function" then
		local list = {}
		local function add(on, ...) if on then for _, f in ipairs({ ... }) do list[#list + 1] = f end end end
		add(V["Remove Textures"], { "DFFlagTextureQualityOverrideEnabled", "True" }, { "DFIntTextureQualityOverride", "0" })
		add(V["No Shadows"], { "FIntRenderShadowIntensity", "0" }, { "DFIntCullFactorPixelThresholdShadowMapHighQuality", "2147483647" }, { "DFIntCullFactorPixelThresholdShadowMapLowQuality", "2147483647" })
		add(V["No Post Effects"], { "FFlagDisablePostFx", "True" })
		add(V["Flat Terrain"], { "FIntFRMMinGrassDistance", "0" }, { "FIntFRMMaxGrassDistance", "0" }, { "FIntRenderGrassDetailStrands", "0" })
		add(V["Simple Materials"], { "DFIntCSGLevelOfDetailSwitchingDistance", "0" }, { "DFIntCSGLevelOfDetailSwitchingDistanceL12", "0" }, { "DFIntCSGLevelOfDetailSwitchingDistanceL23", "0" }, { "DFIntCSGLevelOfDetailSwitchingDistanceL34", "0" })
		add(V["Low Quality"], { "DFIntDebugFRMQualityLevelOverride", "1" }, { "FIntDebugForceMSAASamples", "0" }, { "FIntRenderLocalLightUpdatesMax", "1" }, { "FIntRenderLocalLightUpdatesMin", "1" })
		for _, f in ipairs(list) do
			local old
			if type(getfflag) == "function" then pcall(function() old = getfflag(f[1]) end) end
			if pcall(setfflag, f[1], f[2]) and old ~= nil and old ~= "" then m._ff[#m._ff + 1] = { f[1], old } end
		end
	end
	-- things that load in later are handled a few at a time, so crowded or streaming games don't hitch
	m._q = {}
	Hook(m, workspace.DescendantAdded, function(d) local q = m._q; if q then q[#q + 1] = d end end)
	Hook(m, Lighting.DescendantAdded, function(d) local q = m._q; if q then q[#q + 1] = d end end)
	Hook(m, RunService.Heartbeat, function()
		local q = m._q
		if q and #q > 0 then
			for _ = 1, math.min(#q, 60) do pcall(ui.HP.Do, m, table.remove(q, 1)) end
		end
		-- distant parts are made invisible so they are not drawn, a slice of the list per frame
		local list = m._parts
		if V["Cull Distant Parts"] and list and #list > 0 then
			local cam = workspace.CurrentCamera
			if not cam then return end
			local cp, R = cam.CFrame.Position, V["Render Distance"]
			local hid = m._hid
			local i = m._ci
			for _ = 1, 250 do
				if i > #list then i = 1 end
				local part = list[i]
				if part.Parent then
					local far = (part.Position - cp).Magnitude - part.Size.Magnitude * 0.5 > R
					if far then
						if not hid[part] then hid[part] = true; part.LocalTransparencyModifier = 1 end
					elseif hid[part] and (part.Position - cp).Magnitude - part.Size.Magnitude * 0.5 < R * 0.9 then
						hid[part] = nil; part.LocalTransparencyModifier = 0
					end
					i += 1
				else
					hid[part] = nil
					list[i] = list[#list]; list[#list] = nil
				end
			end
			m._ci = i
		end
	end)
	local token = {}
	m._tok = token
	task.spawn(function()
		local n = 0
		for _, root in ipairs({ workspace, Lighting }) do
			for _, d in ipairs(root:GetDescendants()) do
				if m._tok ~= token then return end
				pcall(ui.HP.Do, m, d)
				n += 1
				if n % 250 == 0 then task.wait() end
			end
		end
		if m._tok == token then ui.Notify("High Performance Mode applied", true) end
	end)
end
function ui.HP.Restore(m, done)
	local o = m._o
	if m._hid then for part in pairs(m._hid) do pcall(function() part.LocalTransparencyModifier = 0 end) end end
	if m._fpscap and type(setfpscap) == "function" then
		local unlocker
		for _, x in ipairs(Modules) do if x.Name == "FPS Unlocker" then unlocker = x break end end
		if not (unlocker and unlocker.Enabled) then pcall(setfpscap, 60) end
	end
	m._o, m._tok, m._q, m._parts, m._hid, m._fpscap = nil, nil, nil, nil, nil, nil
	if m._ff and type(setfflag) == "function" then for _, f in ipairs(m._ff) do pcall(setfflag, f[1], f[2]) end end
	m._ff = nil
	ui.Perf = false
	task.spawn(function()
		if o then
			for i = #o, 1, -1 do
				local e = o[i]
				pcall(function() e[1][e[2]] = e[3] end)
				if i % 250 == 0 then task.wait() end
			end
		end
		if done then done() end
	end)
end
Module{ Name = "High Performance Mode", Category = "Utility", Desc = "Strips detail from the game on your screen only, to raise your frame rate: simple materials, no textures, no shadows, no particles. Everything is put back when you turn it off.",
	Settings = {
		ui.Header("World"),
		Toggle("Simple Materials", true, "Turns every material into plain plastic and removes shine. Meshes drop to their cheapest detail level."),
		Toggle("Remove Textures", true, "Hides decals and textures and removes surface appearance maps."),
		Toggle("No Shadows", true, "Turns off shadows everywhere."),
		Toggle("No Particles", true, "Turns off particles, trails, beams, fire and smoke."),
		Toggle("No Post Effects", true, "Turns off bloom, blur, color correction, depth of field, sun rays and atmosphere."),
		Toggle("No Lights", true, "Turns off point lights, spotlights and surface lights. Many lights are very heavy on weak graphics cards."),
		Toggle("Flat Terrain", true, "Flattens water waves and reflections and removes grass."),
		Toggle("Low Quality", true, "Drops Roblox's graphics quality to the lowest level."),
		Toggle("Cull Distant Parts", true, "Stops drawing parts that are far from your camera. This is one of the biggest boosts on weak machines."),
		Slider("Render Distance", 100, 3000, 50, 600, "How far from your camera, in studs, parts are still drawn. Lower is faster, but the world pops out sooner."),
		Toggle("Keep Players", true, "Leaves every player's character, including yours, looking normal."),
		Toggle("Simplify Players", false, "Hides other players' hats and accessories on your screen. Helps a lot in crowded servers."),
		ui.Header("Engine"),
		Toggle("Uncap FPS", true, "Removes the 60 FPS limit while this mode is on."),
		Toggle("Throttle Physics", true, "Lets Roblox simulate far away physics less often."),
		Toggle("Fast Flags", true, "Also changes Roblox's own graphics settings, the way launchers like Bloxstrap do: lowest texture quality, no shadow rendering, no grass, simplest model detail. Needs an executor with setfflag. Some of these only apply after you rejoin, and they are put back when your executor can read the old values."),
		ui.Header("Zenith"),
		Toggle("Optimize Zenith", true, "Makes Zenith itself lighter: animated themes and the aurora update less often."),
	},
	OnEnable = function(m) ui.HP.Apply(m) end,
	OnChanged = function(m, name)
		if not m.Enabled or not m._o then return end
		if name == "Optimize Zenith" then ui.Perf = m.Values[name] return end
		local token = {}
		m._re = token
		ui.HP.Restore(m, function() if m._re == token and m.Enabled then ui.HP.Apply(m) end end)
	end,
	OnDisable = function(m)
		m._re = nil
		ui.HP.Restore(m)
	end }

-- AntiCheat: watches the other players in your server and warns you when someone looks like they are using exploits.
-- It only measures how far a player actually moves between checks, since the speed a player reports can be faked.
----------------------------------------------------------------------
-- Executor Tester: what this executor is, whether its identity claim holds up, and which UNC
-- functions really work. Each test calls the function and checks the result, not just that it exists.
----------------------------------------------------------------------
ui.XT = {}
do
local XT = ui.XT
local function get(path)
	local first, rest = path:match("^([^%.]+)%.?(.*)$")
	local v
	if type(getgenv) == "function" then pcall(function() v = getgenv()[first] end) end
	if v == nil then pcall(function() v = getfenv()[first] end) end
	if v == nil then pcall(function() v = _G[first] end) end
	for seg in (rest or ""):gmatch("[^%.]+") do
		local ok, nx = pcall(function() return v[seg] end)
		v = ok and nx or nil
	end
	return v
end
local function must(cond, why) if not cond then error(why or "wrong result", 0) end end
local function fired(signal, fn)
	local hit = false
	local c = signal:Connect(function() hit = true end)
	fn()
	for _ = 1, 20 do if hit then break end task.wait() end
	c:Disconnect()
	return hit
end
local function temp(class) local i = Instance.new(class) return i end

-- { group, name, behaviour test (nil = only check it exists) }
local T = {}
local function add(group, name, fn) T[#T + 1] = { group = group, name = name, fn = fn } end

add("Environment", "getgenv", function(f) f().__zt = 5 local ok = f().__zt == 5 f().__zt = nil must(ok) end)
add("Environment", "getrenv", function(f) must(type(f()) == "table" and f().game ~= nil) end)
add("Environment", "getsenv")
add("Environment", "getreg", function(f) must(type(f()) == "table") end)
add("Environment", "getgc", function(f) local mark = { zenith = true } local found = false for _, v in ipairs(f(true)) do if v == mark then found = true break end end must(found, "a live table wasn't in the list") end)
add("Environment", "filtergc")

add("Closures", "loadstring", function(f) must(f("return 2 + 3")() == 5) end)
add("Closures", "checkcaller", function(f) must(f() == true) end)
add("Closures", "islclosure", function(f) must(f(function() end) == true and f(print) == false) end)
add("Closures", "iscclosure", function(f) must(f(print) == true and f(function() end) == false) end)
add("Closures", "newcclosure", function(f) local w = f(function() return 7 end) must(w() == 7) local isc = get("iscclosure") if isc then must(isc(w), "result isn't a C closure") end end)
add("Closures", "clonefunction", function(f) local o = function() return 9 end local c = f(o) must(c ~= o and c() == 9) end)
add("Closures", "hookfunction", function(f) local o = function() return 1 end local old = f(o, function() return 2 end) must(o() == 2 and old() == 1) end)
add("Closures", "restorefunction", function(f) local hf = get("hookfunction") must(hf, "needs hookfunction") local o = function() return 1 end hf(o, function() return 2 end) f(o) must(o() == 1) end)
add("Closures", "isexecutorclosure", function(f) must(f(function() end) == true and f(print) == false) end)

add("Metatables", "getrawmetatable", function(f) local mt = setmetatable({}, { __metatable = "locked", __index = { a = 1 } }) must(type(f(mt)) == "table" and f(mt).__index.a == 1) end)
add("Metatables", "setrawmetatable", function(f) local t = setmetatable({}, { __metatable = "locked" }) f(t, { __index = function() return 4 end }) must(t.x == 4) end)
add("Metatables", "setreadonly", function(f) local t = table.freeze({ a = 1 }) f(t, false) t.a = 2 must(t.a == 2) end)
add("Metatables", "isreadonly", function(f) must(f(table.freeze({})) == true and f({}) == false) end)
add("Metatables", "hookmetamethod", function(f) local p = newproxy(true) getmetatable(p).__index = function() return 1 end local old = f(p, "__index", function() return 2 end) must(p.x == 2 and old(p, "x") == 1) end)
add("Metatables", "getnamecallmethod")

add("Debug", "debug.getconstants", function(f) local found = false for _, c in pairs(f(function() return "zenith_const" end)) do if c == "zenith_const" then found = true end end must(found) end)
add("Debug", "debug.getconstant")
add("Debug", "debug.setconstant")
add("Debug", "debug.getupvalues", function(f) local up = "zenith_up" local found = false for _, v in pairs(f(function() return up end)) do if v == "zenith_up" then found = true end end must(found) end)
add("Debug", "debug.getupvalue", function(f) local up = 33 must(f(function() return up end, 1) == 33) end)
add("Debug", "debug.setupvalue", function(f) local up = 1 local function g() return up end f(g, 1, 2) must(g() == 2) end)
add("Debug", "debug.getprotos", function(f) must(#f(function() local function a() end return a end) >= 1) end)
add("Debug", "debug.getinfo", function(f) must(type(f(print)) == "table") end)
add("Debug", "debug.getstack")

add("Instances", "gethui", function(f) must(typeof(f()) == "Instance") end)
add("Instances", "getinstances", function(f) must(#f() > 50) end)
add("Instances", "getnilinstances", function(f) local p = temp("Part") p.Name = "zenith_nil" local found = false for _, v in ipairs(f()) do if v == p then found = true break end end p:Destroy() must(found, "a nil part wasn't listed") end)
add("Instances", "getscripts", function(f) must(type(f()) == "table") end)
add("Instances", "getrunningscripts", function(f) must(type(f()) == "table") end)
add("Instances", "getloadedmodules", function(f) must(type(f()) == "table") end)
add("Instances", "getconnections", function(f) local e = temp("BindableEvent") local c = e.Event:Connect(function() end) local n = #f(e.Event) c:Disconnect() must(n >= 1) end)
add("Instances", "firesignal", function(f) local e = temp("BindableEvent") must(fired(e.Event, function() f(e.Event) end), "the connection never ran") end)
add("Instances", "getcallbackvalue", function(f) local b = temp("BindableFunction") local fn = function() end b.OnInvoke = fn must(f(b, "OnInvoke") == fn) end)
add("Instances", "cloneref", function(f) local p = temp("Part") local r = f(p) must(r ~= p and r.ClassName == "Part") end)
add("Instances", "compareinstances", function(f) local cr = get("cloneref") local p = temp("Part") must(f(p, cr and cr(p) or p) == true) end)
add("Instances", "gethiddenproperty", function(f) local fire = temp("Fire") local v = f(fire, "size_xml") must(v == 5) end)
add("Instances", "sethiddenproperty", function(f) local g = get("gethiddenproperty") local fire = temp("Fire") f(fire, "size_xml", 10) must(not g or g(fire, "size_xml") == 10) end)
add("Instances", "isscriptable", function(f) must(f(temp("Fire"), "size_xml") == false) end)
add("Instances", "setscriptable")
add("Instances", "fireclickdetector", function(f) local part = temp("Part") local cd = temp("ClickDetector") cd.Parent = part part.Anchored, part.Transparency, part.CanCollide = true, 1, false part.Parent = workspace local ok = fired(cd.MouseClick, function() f(cd) end) part:Destroy() must(ok, "the click never arrived") end)
add("Instances", "fireproximityprompt", function(f) local part = temp("Part") part.Anchored, part.Transparency, part.CanCollide = true, 1, false part.CFrame = Root() and Root().CFrame or CFrame.new() local pp = temp("ProximityPrompt") pp.Parent = part part.Parent = workspace task.wait(0.1) local ok = fired(pp.Triggered, function() f(pp) end) part:Destroy() must(ok, "the prompt never triggered") end)
add("Instances", "firetouchinterest")
add("Instances", "isnetworkowner")

local DIR = "Zenith/_test"
local function files() local mk, wf, rf = get("makefolder"), get("writefile"), get("readfile") must(mk and wf and rf, "needs writefile, readfile and makefolder") local isf = get("isfolder") if not isf or not isf("Zenith") then mk("Zenith") end if not isf or not isf(DIR) then mk(DIR) end return wf, rf end
add("Files", "writefile", function(f) local _, rf = files() f(DIR .. "/a.txt", "abc") must(rf(DIR .. "/a.txt") == "abc") end)
add("Files", "readfile", function(f) local wf = files() wf(DIR .. "/b.txt", "xyz") must(f(DIR .. "/b.txt") == "xyz") end)
add("Files", "appendfile", function(f) local wf, rf = files() wf(DIR .. "/c.txt", "1") f(DIR .. "/c.txt", "2") must(rf(DIR .. "/c.txt") == "12") end)
add("Files", "isfile", function(f) local wf = files() wf(DIR .. "/d.txt", "") must(f(DIR .. "/d.txt") == true and f(DIR .. "/none.txt") == false) end)
add("Files", "isfolder", function(f) files() must(f(DIR) == true and f(DIR .. "/none") == false) end)
add("Files", "makefolder", function(f) files() f(DIR .. "/sub") local isf = get("isfolder") must(not isf or isf(DIR .. "/sub")) end)
add("Files", "listfiles", function(f) local wf = files() wf(DIR .. "/e.txt", "") must(#f(DIR) >= 1) end)
add("Files", "loadfile", function(f) local wf = files() wf(DIR .. "/f.lua", "return 11") must(f(DIR .. "/f.lua")() == 11) end)
add("Files", "delfile", function(f) local wf = files() wf(DIR .. "/g.txt", "") f(DIR .. "/g.txt") local isf = get("isfile") must(not isf or not isf(DIR .. "/g.txt")) end)
add("Files", "delfolder")
add("Files", "getcustomasset", function(f) local wf = files() wf(DIR .. "/h.txt", "x") must(tostring(f(DIR .. "/h.txt")):find("rbxasset", 1, true)) end)

add("Network", "request", function(f) local r = f({ Url = "https://httpbin.org/user-agent", Method = "GET" }) must(r and (r.StatusCode or r.status_code) == 200, "no 200 reply") end)
add("Network", "game:HttpGet", function() must(#game:HttpGet("https://httpbin.org/user-agent") > 0) end)
add("Network", "WebSocket.connect")
add("Network", "queue_on_teleport")

add("Crypt", "crypt.base64encode", function(f) must(f("zenith") == "emVuaXRo") end)
add("Crypt", "crypt.base64decode", function(f) must(f("emVuaXRo") == "zenith") end)
add("Crypt", "crypt.generatekey", function(f) must(type(f()) == "string" and #f() > 8) end)
add("Crypt", "crypt.generatebytes", function(f) must(type(f(16)) == "string") end)
add("Crypt", "crypt.encrypt", function(f) local d, g = get("crypt.decrypt"), get("crypt.generatekey") must(d and g, "needs decrypt and generatekey") local k = g() local enc, iv = f("hello", k, nil, "CBC") must(enc ~= "hello" and d(enc, k, iv, "CBC") == "hello") end)
add("Crypt", "crypt.hash", function(f) must(tostring(f("abc", "md5")):lower() == "900150983cd24fb0d6963f7d28e17f72") end)
add("Crypt", "lz4compress", function(f) local d = get("lz4decompress") must(d, "needs lz4decompress") local text = string.rep("zenith", 20) must(d(f(text), #text) == text) end)

add("Input", "isrbxactive", function(f) must(type(f()) == "boolean") end)
for _, n in ipairs({ "mouse1click", "mouse1press", "mouse1release", "mouse2click", "mousemoveabs", "mousemoverel", "mousescroll", "keypress", "keyrelease" }) do add("Input", n) end
add("Input", "setclipboard")

add("Other", "identifyexecutor", function(f) must(type((f())) == "string") end)
add("Other", "getthreadidentity", function(f) must(type(f()) == "number") end)
add("Other", "setthreadidentity")
add("Other", "setfpscap")
add("Other", "setfflag")
add("Other", "getscriptbytecode")
add("Other", "getscripthash")
add("Other", "decompile")
add("Other", "Drawing.new", function(f) local l = f("Line") must(l ~= nil) l.Visible = false l:Remove() end)
add("Other", "protectgui")

-- what printidentity really prints, and whether the permissions back it up
local function identity()
	local out = {}
	local LogService = game:GetService("LogService")
	local claimed
	local c = LogService.MessageOut:Connect(function(msg)
		local n = tostring(msg):match("[Ii]dentity is (%d+)")
		if n then claimed = tonumber(n) end
	end)
	pcall(function() printidentity() end)
	for _ = 1, 30 do if claimed then break end task.wait() end
	c:Disconnect()
	local fake = {}
	local isl = get("islclosure")
	if isl then local ok, lua = pcall(isl, printidentity) if ok and lua then fake[#fake + 1] = "printidentity has been replaced with a Lua function" end end
	local ok, src = pcall(function() return debug.info(printidentity, "s") end)
	if ok and src and src ~= "[C]" then fake[#fake + 1] = "printidentity isn't Roblox's own (source: " .. tostring(src) .. ")" end
	local real
	local gti = get("getthreadidentity")
	if gti then pcall(function() real = gti() end) end
	if claimed and real and claimed ~= real then fake[#fake + 1] = "printidentity says " .. claimed .. " but getthreadidentity says " .. real end

	local function probe(fn) return (pcall(fn)) end
	local plugin = probe(function() local f = Instance.new("Folder") f.Parent = game:GetService("CoreGui") f:Destroy() end)
	local roblox1 = probe(function() local _ = game:GetService("GuiService").OpenBrowserWindow end)
	local roblox2 = probe(function() local _ = game:GetService("MarketplaceService").PerformPurchase end)
	out[#out + 1] = "printidentity(): " .. (claimed and tostring(claimed) or "printed nothing readable")
	out[#out + 1] = "getthreadidentity(): " .. (real and tostring(real) or "not available")
	out[#out + 1] = "Can write to CoreGui (above a normal script): " .. (plugin and "yes" or "no")
	out[#out + 1] = "Can reach RobloxScript-only members: " .. ((roblox1 and roblox2) and "yes" or (roblox1 or roblox2) and "partly" or "no")
	local top = claimed or real or 2
	local verdict
	if #fake > 0 then verdict = "FAKE: " .. table.concat(fake, "; ")
	elseif top > 2 and not plugin then verdict = "NOT BACKED UP: it claims identity " .. top .. " but can't even write to CoreGui"
	elseif top >= 7 and not (roblox1 or roblox2) then verdict = "DOUBTFUL: identity " .. top .. " is claimed but RobloxScript members are refused (some executors block these on purpose)"
	elseif top > 2 then verdict = "HOLDS UP: the permissions match identity " .. top
	else verdict = "Normal script permissions (identity " .. top .. ")" end
	out[#out + 1] = "Verdict: " .. verdict
	return out
end

local function info()
	local out = {}
	local name, ver = "Unknown", ""
	local id = get("identifyexecutor") or get("getexecutorname")
	if id then pcall(function() local a, b = id() name, ver = tostring(a), tostring(b or "") end) end
	out[#out + 1] = "Executor: " .. name .. " " .. ver
	pcall(function() out[#out + 1] = "Roblox client: " .. version() end)
	pcall(function() out[#out + 1] = "Screen: " .. math.floor(Camera.ViewportSize.X) .. " x " .. math.floor(Camera.ViewportSize.Y) .. (UIS.TouchEnabled and ", touch" or "") .. (UIS.KeyboardEnabled and ", keyboard" or "") end)
	pcall(function() out[#out + 1] = "Ping: " .. math.floor(LP:GetNetworkPing() * 2000) .. " ms" end)
	pcall(function() out[#out + 1] = "Memory: " .. math.floor(game:GetService("Stats"):GetTotalMemoryUsageMb()) .. " MB" end)
	pcall(function()
		local n, t0 = 0, os.clock()
		while os.clock() - t0 < 0.5 do RunService.RenderStepped:Wait() n += 1 end
		out[#out + 1] = "FPS: " .. math.floor(n / (os.clock() - t0) + 0.5)
	end)
	out[#out + 1] = "Place: " .. game.PlaceId .. "  Universe: " .. game.GameId
	return out
end

-- runs one test with a time limit so a hanging function can't stall the rest
local function runTest(t)
	local f = get(t.name)
	if t.name == "game:HttpGet" then f = true end
	if f == nil then return "missing" end
	if not t.fn then return "present" end
	local done, ok, err = false, false, nil
	local thread = task.spawn(function()
		ok, err = pcall(t.fn, f)
		done = true
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < 6 do task.wait() end
	if not done then pcall(task.cancel, thread) return "broken", "timed out" end
	if ok then return "works" end
	return "broken", tostring(err):gsub("^.-:%d+: ", "")
end

function XT.Close()
	XT.run = (XT.run or 0) + 1
	if XT.win then XT.win:Destroy(); XT.win = nil end
end
function XT.Open()
	XT.Close()
	local win, W, H = ui.NewWindow("ZenithTester", "Executor Tester", 560, 470, XT.Close)
	XT.win = win
	local status = ui.WLabel(win, "Starting...", 10, 44, W - 20, 18, 13, WHITE, FONT_B)
	local list = New("ScrollingFrame", { Position = UDim2.fromOffset(10, 66), Size = UDim2.fromOffset(W - 20, H - 104), BackgroundColor3 = C_SET, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, list)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
	New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6) }, list)
	local report, order = {}, 0
	local function line(text, color, bold)
		order += 1
		report[#report + 1] = text
		New("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = text, TextWrapped = true, Font = bold and FONT_B or FONT, TextSize = bold and 13 or 12, TextColor3 = color or C_LIGHT, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order }, list)
	end
	ui.WBtn(win, "Run Again", 10, H - 32, 100, 24, XT.Open)
	ui.WBtn(win, "Copy Report", 118, H - 32, 100, 24, function()
		if type(setclipboard) == "function" then setclipboard(table.concat(report, "\n")) status.Text = "Report copied"
		else status.Text = "This executor has no setclipboard" end
	end)

	local run = XT.run
	task.spawn(function()
		local function gone() return XT.run ~= run or not list.Parent end
		status.Text = "Reading executor info..."
		line("INFORMATION", nil, true)
		for _, l in ipairs(info()) do if gone() then return end line(l) end
		line(" ")
		line("IDENTITY CHECK", nil, true)
		for _, l in ipairs(identity()) do
			if gone() then return end
			local c = l:find("FAKE", 1, true) and Color3.fromRGB(255, 105, 105) or (l:find("HOLDS UP", 1, true) and Color3.fromRGB(110, 210, 130)) or (l:find("Verdict", 1, true) and Color3.fromRGB(255, 190, 80)) or nil
			line(l, c)
		end
		line(" ")
		local counts = { works = 0, present = 0, broken = 0, missing = 0 }
		local bad, group, groups = {}, nil, {}
		line("FUNCTIONS", nil, true)
		for i, t in ipairs(T) do
			if gone() then return end
			status.Text = "Testing " .. t.name .. " (" .. i .. "/" .. #T .. ")"
			local result, why = runTest(t)
			counts[result] += 1
			if t.group ~= group then group = t.group line(group, C_DIM, true) end
			local color = result == "works" and Color3.fromRGB(110, 210, 130) or result == "present" and C_LIGHT or Color3.fromRGB(255, 105, 105)
			local word = result == "present" and "exists (not behaviour tested)" or result
			line("  " .. t.name .. ":  " .. word .. (why and ("  -  " .. why) or ""), color)
			if result == "missing" or result == "broken" then bad[#bad + 1] = t.name end
			task.wait()
		end
		local tested = counts.works + counts.broken + counts.missing
		local unc = math.floor((counts.works + counts.present) / #T * 100 + 0.5)
		local sunc = tested > 0 and math.floor(counts.works / tested * 100 + 0.5) or 0
		line(" ")
		line("RESULTS", nil, true)
		line("UNC coverage (function exists): " .. unc .. "%", WHITE, true)
		line("Behaviour score (actually works, of those testable): " .. sunc .. "%", WHITE, true)
		line(("%d work, %d exist only, %d broken, %d missing"):format(counts.works, counts.present, counts.broken, counts.missing))
		line("Can't use: " .. (#bad > 0 and table.concat(bad, ", ") or "nothing"), #bad > 0 and Color3.fromRGB(255, 160, 100) or nil)
		line("These are Zenith's own checks modelled on the UNC function names. They are not the official sUNC test, so scores can differ.", C_DIM)
		status.Text = "Done: " .. unc .. "% present, " .. sunc .. "% working"
	end)
end
end

Module{ Name = "Executor Tester", Category = "Utility", Desc = "Opens a report on your executor: what it is, whether printidentity() is telling the truth, which UNC functions exist and really work, and what it can't run.",
	Action = function() ui.XT.Open() end }

Module{ Name = "AntiCheat", Category = "Utility", Desc = "Watches the other players in your server and shows a notification when someone moves like they are using speed, fly, fling or teleport exploits. These are estimates, not proof.",
	Settings = {
		Mode("Sensitivity", { "Low", "Normal", "High" }, "Normal", "High catches more but may flag legit players. Low only flags obvious cases."),
		Toggle("Speed", true, "Flags players moving much faster than their walk speed allows."),
		Toggle("Fly", true, "Flags players that hover or climb in the air for several seconds."),
		Toggle("Fling", true, "Flags players spinning or carrying a huge speed that does not match how they actually move. Players who just got flung are not flagged."),
		Toggle("Teleport", true, "Flags players that jump a huge distance in an instant."),
		Slider("Cooldown", 5, 120, 5, 25, "Seconds before the same player can be flagged for the same thing again."),
	},
	OnEnable = function(m)
		m._ps, m._acc, m._spawns = {}, 0, {}
		for _, d in ipairs(workspace:GetDescendants()) do if d:IsA("SpawnLocation") then m._spawns[#m._spawns + 1] = d end end
		Hook(m, workspace.DescendantAdded, function(d) if d:IsA("SpawnLocation") then m._spawns[#m._spawns + 1] = d end end)
		m._rp = RaycastParams.new()
		m._rp.FilterType = Enum.RaycastFilterType.Exclude
		Hook(m, Players.PlayerRemoving, function(p) m._ps[p] = nil end)
	end,
	OnTick = function(m, dt)
		m._acc += dt
		if m._acc < 0.25 then return end
		local step = m._acc
		m._acc = 0
		local V, now = m.Values, os.clock()
		local k = ({ Low = 1.5, Normal = 1, High = 0.75 })[V.Sensitivity] or 1
		local function flag(p, st, kind, text)
			if (st.cd[kind] or 0) > now then return end
			st.cd[kind] = now + V.Cooldown
			ui.Notify("AntiCheat: " .. p.DisplayName .. " (@" .. p.Name .. ") " .. text, false)
		end
		-- a teleport the game does itself (lobby, round start, checkpoint) moves several people at once, moves you too,
		-- or lands on a spawn. Those are not flagged, and nobody is checked for speed or fly for a few seconds after.
		local jumped = {}
		local myRoot = Root()
		local ownJump = false
		if myRoot then
			if m._myPos and (myRoot.Position - m._myPos).Magnitude > 120 then ownJump = true end
			m._myPos = myRoot.Position
		end
		local function nearSpawn(pos)
			for _, sp in ipairs(m._spawns) do
				if sp.Parent and (sp.Position - pos).Magnitude < 40 then return true end
			end
			return false
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP then
				local ch = p.Character
				local root = ch and ch:FindFirstChild("HumanoidRootPart")
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				local st = m._ps[p]
				if not root or not hum or hum.Health <= 0 then
					m._ps[p] = nil
				elseif not st or st.ch ~= ch then
					m._ps[p] = { ch = ch, born = now, pos = root.Position, cd = {}, fly = 0, climb = 0, spd = 0, fling = 0, spin = 0 }
				else
					local pos = root.Position
					local d = pos - st.pos
					st.pos = pos
					local flat = Vector3.new(d.X, 0, d.Z).Magnitude / step
					local all = d.Magnitude / step
					local vy = d.Y / step
					local vel, ang = root.AssemblyLinearVelocity.Magnitude, root.AssemblyAngularVelocity.Magnitude
					local seated = hum.Sit or hum.SeatPart ~= nil
					if d.Magnitude > 120 then
						-- any big jump gives a grace period before other checks, and resets their counters
						st.grace = now + 4
						st.fly, st.climb, st.spd, st.fling = 0, 0, 0, 0
						if now - st.born > 3 and vel < 60 and not nearSpawn(pos) then jumped[#jumped + 1] = { p, st } end
					end
					if now - st.born > 3 and not seated and now > (st.grace or 0) then
						-- fling: a speed that does not match how they really move, or spinning in place
						local spoof = vel > 300 and all < vel * 0.25
						local spin = ang > 80 and flat < 25
						st.fling = (spoof or spin) and st.fling + 1 or math.max(0, st.fling - 1)
						if V.Fling and st.fling >= math.ceil(3 * k) then flag(p, st, "fling", "may be using fling") end
						-- speed: real movement well above what their walk speed allows
						local limit = math.max(hum.WalkSpeed, 16) * 1.45 * k + 8
						local fast = flat > limit and flat < 220 and ang < 40
						st.spd = fast and st.spd + 1 or math.max(0, st.spd - 1)
						if V.Speed and st.spd >= math.ceil(5 * k) then flag(p, st, "speed", "may be speeding (" .. math.floor(flat) .. " studs/s)") end
						-- fly: staying up in the air, level or climbing, with nothing holding them
						local state = hum:GetState()
						local free = state ~= Enum.HumanoidStateType.Climbing and state ~= Enum.HumanoidStateType.Swimming
						local air = false
						if free then
							m._rp.FilterDescendantsInstances = { ch, LP.Character }
							local hit = workspace:Raycast(pos, Vector3.new(0, -14, 0), m._rp)
							air = hit == nil
						end
						st.fly = (air and math.abs(vy) < 4) and st.fly + 1 or math.max(0, st.fly - 2)
						st.climb = (air and vy > 22) and st.climb + 1 or 0
						if V.Fly and (st.fly >= math.ceil(14 * k) or st.climb >= math.ceil(8 * k)) then flag(p, st, "fly", "may be flying") end
					end
				end
			end
		end
		-- one lone player teleporting while you did not is the only case that gets reported
		if V.Teleport and #jumped == 1 and not ownJump then
			local p, st = jumped[1][1], jumped[1][2]
			flag(p, st, "tp", "teleported a long way instantly")
		end
	end }

Module{ Name = "TP To Spawn", Category = "Utility", Desc = "Teleports you to the first spawn point in the map.",
	Action = function()
		local s, r = workspace:FindFirstChildWhichIsA("SpawnLocation", true), Root()
		if s and r then r.CFrame = s.CFrame + Vector3.new(0, 5, 0) else ui.Notify("No spawn found", false) end
	end }

-- On-screen keyboard: tapping a key makes the game see a real key press, so phone players can use
-- keybinds (including this menu's key) and keyboard-only controls.
function ui.GetVIM()
	if ui.VIM == nil then
		local ok, v = pcall(function() return game:GetService("VirtualInputManager") end)
		ui.VIM = ok and v or false
	end
	return ui.VIM
end
ui.KBPages = {
	{
		{ { "One", "1" }, { "Two", "2" }, { "Three", "3" }, { "Four", "4" }, { "Five", "5" }, { "Six", "6" }, { "Seven", "7" }, { "Eight", "8" }, { "Nine", "9" }, { "Zero", "0" } },
		{ { "Q" }, { "W" }, { "E" }, { "R" }, { "T" }, { "Y" }, { "U" }, { "I" }, { "O" }, { "P" } },
		{ { "A" }, { "S" }, { "D" }, { "F" }, { "G" }, { "H" }, { "J" }, { "K" }, { "L" } },
		{ { "LeftShift", "Shift", 1.6 }, { "Z" }, { "X" }, { "C" }, { "V" }, { "B" }, { "N" }, { "M" }, { "Backspace", "Del", 1.6 } },
		{ { "LeftControl", "Ctrl", 1.3 }, { "LeftAlt", "Alt", 1.3 }, { "Space", "Space", 4 }, { "Return", "Enter", 1.6 }, { "@more", "More", 1.4 } },
	},
	{
		{ { "Escape", "Esc" }, { "Tab" }, { "Insert", "Ins" }, { "Delete", "Del" }, { "Home" }, { "End" }, { "PageUp", "PgUp" }, { "PageDown", "PgDn" } },
		{ { "F1" }, { "F2" }, { "F3" }, { "F4" }, { "F5" }, { "F6" }, { "F7" }, { "F8" }, { "F9" }, { "F10" } },
		{ { "F11" }, { "F12" }, { "LeftShift", "LShift", 1.3 }, { "RightShift", "RShift", 1.3 }, { "RightControl", "RCtrl", 1.3 }, { "RightAlt", "RAlt", 1.3 } },
		{ { "Up", "Up" }, { "Left", "Left" }, { "Down", "Down" }, { "Right", "Right" }, { "Space", "Space", 3 }, { "@more", "ABC", 1.4 } },
	},
}

Module{ Name = "Keyboard", Category = "Utility", Desc = "Shows an on-screen keyboard for mobile. Tapping a key makes the game see that key being pressed, so keybinds and keyboard-only controls work on a phone.",
	Settings = {
		Slider("Size", 0.6, 1.5, 0.05, 1, "How big the keyboard and its keys are."),
		Slider("Opacity", 0.2, 1, 0.05, 0.85, "How solid the keys are. Lower lets you see the game behind them."),
		Toggle("Sticky Modifiers", true, "Shift, Ctrl and Alt stay held after one tap and release on the next tap, so you can use key combinations."),
	},
	OnChanged = function(m) if m._build then m._build() end end,
	OnEnable = function(m)
		local vim = ui.GetVIM()
		if not vim then
			ui.Notify("This executor can't simulate key presses, so the keyboard can't work", false)
		end
		m._down, m._page = {}, 1
		local MODS = { LeftShift = true, RightShift = true, LeftControl = true, RightControl = true, LeftAlt = true, RightAlt = true }
		local function send(key, state)
			if vim then pcall(function() vim:SendKeyEvent(state, key, false, game) end) end
		end
		local function release(key)
			if m._down[key] then m._down[key] = nil; send(key, false) end
		end
		local frame = New("Frame", { Name = "ZenithKeyboard", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, ZIndex = 40 }, ui.Gui)
		New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3), HorizontalAlignment = Enum.HorizontalAlignment.Center }, frame)
		local bar = New("TextButton", { Size = UDim2.fromOffset(300, 20), BackgroundColor3 = C_HEAD, BackgroundTransparency = 0.1, BorderSizePixel = 0, AutoButtonColor = false, Text = "KEYBOARD  -  drag here to move", Font = FONT_B, TextSize = 11, TextColor3 = C_DIM, LayoutOrder = 0, ZIndex = 41 }, frame)
		-- keep the title bar as wide as the keys: the first key row decides the width
		local barLine = New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0, ZIndex = 41 }, bar)
		Reg(barLine, "BackgroundColor3")
		bar.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				-- switch from the bottom-center anchor to plain offsets so dragging works like the panels
				local ap, sz = frame.AbsolutePosition, frame.AbsoluteSize
				frame.AnchorPoint = Vector2.zero
				frame.Position = UDim2.fromOffset(ap.X, ap.Y)
				ui.BeginDrag(frame, i)
			end
		end)
		m._kbFrame = frame
		local rows = {}
		function m._build()
			for _, r in ipairs(rows) do r:Destroy() end
			rows = {}
			local V = m.Values
			local u = math.floor(34 * V.Size + 0.5)
			-- the title bar is as wide as the widest row (a scale width would collapse inside an auto-sized frame)
			local widest = 0
			for _, row in ipairs(ui.KBPages[m._page]) do
				local w = 3 * (#row - 1)
				for _, k in ipairs(row) do local kw = k[3] or 1; w += math.floor(u * kw + (kw - 1) * 3 + 0.5) end
				widest = math.max(widest, w)
			end
			bar.Size = UDim2.fromOffset(widest, 20)
			for ri, row in ipairs(ui.KBPages[m._page]) do
				local rf = New("Frame", { Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = ri, ZIndex = 41 }, frame)
				New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, rf)
				table.insert(rows, rf)
				for ci, k in ipairs(row) do
					local name, label, w = k[1], k[2] or k[1], k[3] or 1
					local key = name ~= "@more" and Enum.KeyCode[name] or nil
					if name == "@more" or key then
						local b = New("TextButton", { Size = UDim2.fromOffset(math.floor(u * w + (w - 1) * 3 + 0.5), u), BackgroundColor3 = C_ROW, BackgroundTransparency = 1 - V.Opacity, BorderSizePixel = 0, AutoButtonColor = false, Text = label, Font = FONT_B, TextSize = math.max(9, math.floor(12 * V.Size)), TextColor3 = WHITE, LayoutOrder = ci, ZIndex = 42 }, rf)
						New("UICorner", { CornerRadius = UDim.new(0, 4) }, b)
						local function paint() b.BackgroundColor3 = (key and m._down[key]) and Accent() or C_ROW end
						paint()
						if name == "@more" then
							b.Activated:Connect(function() m._page = m._page == 1 and 2 or 1; m._build() end)
						else
							b.InputBegan:Connect(function(i)
								if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
								-- while a keybind is waiting for a key, the tapped key is the answer
								if ui.TryBind and ui.TryBind(key) then paint() return end
								if MODS[name] and V["Sticky Modifiers"] then
									-- tap once to hold, tap again to let go
									if m._down[key] then release(key) else m._down[key] = true; send(key, true) end
								else
									m._down[key] = true; send(key, true)
								end
								paint()
							end)
							b.InputEnded:Connect(function(i)
								if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
								if MODS[name] and V["Sticky Modifiers"] then return end
								release(key)
								paint()
								-- a normal key press also lets go of any sticky modifiers
								if V["Sticky Modifiers"] then
									local any = false
									for mk in pairs(MODS) do
										local code = Enum.KeyCode[mk]
										if m._down[code] and name ~= mk then release(code); any = true end
									end
									if any then m._build() end
								end
							end)
						end
					end
				end
			end
		end
		m._build()
		m._kbFrame, m._release = frame, release
	end,
	OnDisable = function(m)
		if m._down then
			for key in pairs(m._down) do
				local vim = ui.VIM
				if vim then pcall(function() vim:SendKeyEvent(false, key, false, game) end) end
			end
			m._down = {}
		end
		if m._kbFrame then m._kbFrame:Destroy(); m._kbFrame = nil end
		m._build = nil
	end }

Module{ Name = "AntiAFK", Category = "Utility", Desc = "Stops Roblox from kicking you for being idle for too long.",
	OnEnable = function(m)
		Hook(m, LP.Idled, function()
			pcall(function()
				local vu = game:GetService("VirtualUser")
				vu:CaptureController(); vu:ClickButton2(Vector2.new())
			end)
		end)
	end }

Module{ Name = "PlayerAlerts", Category = "Utility", Desc = "Shows a notification whenever a player joins or leaves the server.",
	OnEnable = function(m)
		Hook(m, Players.PlayerAdded, function(p) ui.Notify(p.Name .. " joined", true) end)
		Hook(m, Players.PlayerRemoving, function(p) ui.Notify(p.Name .. " left", false) end)
	end }

Module{ Name = "Rejoin", Category = "Utility", Desc = "Rejoins the server you are in right now. Only works in a published game, not in Studio.",
	Action = function()
		local ok = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
		if not ok then ui.Notify("Rejoin only works in a published game", false) end
	end }

-- Player Lookup: search any Roblox player by username or display name, see their profile and act on them
ui.PL = { conns = {} }
function ui.PL.Http(url)
	local ok, r = pcall(function() return game:GetService("HttpService"):JSONDecode(game:HttpGet(url)) end)
	return ok and r or nil
end
function ui.PL.Stop()
	local PL = ui.PL
	for _, c in ipairs(PL.conns) do pcall(function() c:Disconnect() end) end
	PL.conns, PL.following, PL.spectating = {}, nil, nil
	PL.abort = true -- a fling in progress cleans up after itself
	local h = Hum()
	if h and Camera.CameraSubject ~= h then Camera.CameraSubject = h end
end
function ui.PL.Destroy()
	ui.PL.Stop()
	if ui.PL.win then ui.PL.win:Destroy(); ui.PL.win = nil end
end
function ui.PL.Btn(parent, text, fn, order)
	local b = New("TextButton", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = C_ROW, BorderSizePixel = 0, AutoButtonColor = false, Text = text, Font = FONT, TextSize = 13, TextColor3 = WHITE, LayoutOrder = order }, parent)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	b.MouseEnter:Connect(function() b.BackgroundColor3 = C_ROWHOV end)
	b.MouseLeave:Connect(function() b.BackgroundColor3 = C_ROW end)
	b.MouseButton1Click:Connect(function() Safe(fn, b) end)
	return b
end
function ui.PL.Thumb(img, id, big)
	img.Image = "rbxthumb://type=" .. (big and "AvatarBust" or "AvatarHeadShot") .. "&id=" .. tostring(id) .. "&w=150&h=150"
end
function ui.PL.Copy(text, what)
	if setclipboard then pcall(setclipboard, text); ui.Notify(what .. " copied", true) else ui.Notify("Your executor can't copy to the clipboard", false) end
end
-- watches the target while your character whips around and through their body, then puts you back
function ui.PL.FlingTo(p)
	local PL = ui.PL
	if PL.flinging then return end
	local char, r, hum = LP.Character, Root(), Hum()
	local tc = p.Character
	local tr, th = tc and tc:FindFirstChild("HumanoidRootPart"), tc and tc:FindFirstChildOfClass("Humanoid")
	if not tr or not th or not r or not hum then ui.Notify("They have no character right now", false) return end
	if tr.Anchored then ui.Notify(p.DisplayName .. " is anchored and can't be moved", false) return end
	if th.SeatPart then ui.Notify(p.DisplayName .. " is sitting, so they may not budge", false) end
	PL.flinging, PL.abort = true, false

	local home, startPos = r.CFrame, tr.Position
	local prevSubject = Camera.CameraSubject
	local conns, solid, states, voidY = {}, {}, {}, nil
	local done, turn, pose = false, 0, nil
	local t0 = os.clock()

	-- nothing may sit you down, trip you or delete you while you're moving like this
	for _, st in ipairs({ Enum.HumanoidStateType.Seated, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll }) do
		pcall(function() states[st] = hum:GetStateEnabled(st); hum:SetStateEnabled(st, false) end)
	end
	pcall(function() hum.Sit = false end)
	pcall(function() voidY = workspace.FallenPartsDestroyHeight; workspace.FallenPartsDestroyHeight = 0 / 0 end)

	local function still()
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then part.AssemblyLinearVelocity = Vector3.zero; part.AssemblyAngularVelocity = Vector3.zero end
		end
	end
	local function finish(flung)
		if done then return end
		done = true
		for _, c in ipairs(conns) do c:Disconnect() end
		if not flung and not PL.abort and PL.stickyFling ~= p then ui.Notify(p.DisplayName .. " didn't budge. Player collisions may be off here", false) end
		-- hold yourself still where you started for a moment, so no speed carries over
		local frames = 0
		local hold
		hold = Conn(RunService.Heartbeat, function()
			frames += 1
			local rr = Root()
			if rr and frames <= 20 and LP.Character == char then
				rr.CFrame = home
				still()
				return
			end
			hold:Disconnect()
			for part in pairs(solid) do if part.Parent then part.CanCollide = true end end
			if hum.Parent then
				for st, on in pairs(states) do pcall(hum.SetStateEnabled, hum, st, on) end
				pcall(hum.ChangeState, hum, Enum.HumanoidStateType.GettingUp)
			end
			if voidY then pcall(function() workspace.FallenPartsDestroyHeight = voidY end) end
			local back = prevSubject and prevSubject.Parent and prevSubject or Hum()
			if LP.Character ~= char then back = Hum() end
			if back then Camera.CameraSubject = back end
			PL.flinging = false
		end)
	end

	local function place()
		local rr = Root()
		if not rr or not pose then return end
		local a = turn * 2.4
		rr.CFrame = pose
		rr.AssemblyLinearVelocity = Vector3.new(math.cos(a) * 9e4, 9e4, math.sin(a) * 9e4)
		rr.AssemblyAngularVelocity = Vector3.new(9e4, 9e4, 9e4)
	end

	-- before physics: your own parts pass through theirs on your screen, so only they get thrown
	table.insert(conns, Conn(RunService.Stepped, function()
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and part.CanCollide then solid[part] = true; part.CanCollide = false end
		end
		place()
	end))
	-- after physics: jump to the next spot around them
	table.insert(conns, Conn(RunService.Heartbeat, function()
		if PL.abort or LP.Character ~= char or not Root() then return finish(false) end
		local t = p.Character == tc and tr.Parent and tr
		if not t then return finish(true) end
		local v = t.AssemblyLinearVelocity
		if v.Magnitude > 300 or (t.Position - startPos).Magnitude > 700 then return finish(true) end
		if os.clock() - t0 > 3.5 then return finish(false) end
		turn += 1
		-- they are further along on their own screen than on yours, so aim ahead by about the lag
		local lag = 0.1
		pcall(function() lag = math.clamp(LP:GetNetworkPing() * 2 + 0.05, 0.05, 0.35) end)
		-- some passes go right through them, others swing a little wide, at different heights
		local a = turn * 2.4
		local radius = (turn % 3) * 0.9
		local offset = Vector3.new(math.cos(a) * radius, math.sin(turn * 1.7) * 1.5, math.sin(a) * radius)
		local ahead = turn % 2 == 0 and v * lag or v * (lag * 0.4)
		pose = CFrame.new(t.Position + ahead + offset) * CFrame.Angles(turn * 1.3, turn * 2.1, turn * 0.7)
		place()
	end))
	table.insert(conns, Conn(RunService.RenderStepped, function()
		if th.Parent then Camera.CameraSubject = th end
	end))
end
-- keeps re-casting FlingTo on the same player every so often until turned off, so you don't have
-- to keep clicking or re-typing the command - each cast fully finishes (0.4s) before the next one
-- fires, so this never overlaps itself
function ui.PL.ToggleSticky(p, btn)
	local PL = ui.PL
	if PL.stickyFling == p then
		PL.stickyFling = nil
		if btn and btn.Parent then btn.Text = "Keep Flinging" end
		return false
	end
	PL.stickyFling = p
	if btn and btn.Parent then btn.Text = "Stop Flinging" end
	local nextAt = 0
	table.insert(PL.conns, Conn(RunService.Heartbeat, function()
		if PL.stickyFling ~= p then return end
		if not p.Parent then PL.stickyFling = nil; return end
		local now = os.clock()
		if now < nextAt then return end
		nextAt = now + 1.8
		ui.PL.FlingTo(p)
	end))
	return true
end
ui.CmdHooks.fling = function(words)
	if tonumber(words[1]) then return false end
	local mode = (words[2] or ""):lower()
	local keep = mode == "keep" or mode == "stick" or mode == "sticky"
	local list = {}
	for _, p in ipairs(ui.FindPlayers(words[1])) do if p ~= LP then list[#list + 1] = p end end
	if #list == 0 then ui.Notify("No player matches '" .. tostring(words[1]) .. "'", false) return true end
	if keep then
		local on = ui.PL.ToggleSticky(list[1])
		ui.Notify((on and "Will keep flinging " or "Stopped flinging ") .. list[1].DisplayName, true)
		return true
	end
	ui.Notify("Flinging " .. (#list == 1 and list[1].DisplayName or (#list .. " players")), true)
	ui.PL.queueRun = (ui.PL.queueRun or 0) + 1
	local run = ui.PL.queueRun
	task.spawn(function()
		for _, p in ipairs(list) do
			while ui.PL.flinging do task.wait(0.1) end
			if ui.PL.queueRun ~= run then return end
			if p.Parent then ui.PL.FlingTo(p); task.wait(0.2) end
		end
	end)
	return true
end
function ui.PL.Actions(u)
	local PL = ui.PL
	for _, c in ipairs(PL.acts:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	local p = Players:GetPlayerByUserId(u.id)
	local n = 0
	local function add(text, fn) n += 1; return ui.PL.Btn(PL.acts, text, fn, n) end
	if p and p ~= LP then
		add("Teleport To", function()
			local tr, r = p.Character and p.Character:FindFirstChild("HumanoidRootPart"), Root()
			if tr and r then r.CFrame = tr.CFrame * CFrame.new(0, 0, 3) else ui.Notify("They have no character right now", false) end
		end)
		local fb = add(PL.following == p and "Stop Following" or "Follow", function(b)
			if PL.following == p then
				PL.following = nil; b.Text = "Follow"
				local h, r = Hum(), Root(); if h and r then h:MoveTo(r.Position) end
				return
			end
			PL.following = p; b.Text = "Stop Following"
			local c = Conn(RunService.Heartbeat, function()
				if PL.following ~= p then return end
				local tr, h = p.Character and p.Character:FindFirstChild("HumanoidRootPart"), Hum()
				if tr and h then h:MoveTo(tr.Position) end
			end)
			table.insert(PL.conns, c)
		end)
		add(PL.spectating == p and "Stop Spectating" or "Spectate", function(b)
			if PL.spectating == p then
				PL.spectating = nil; b.Text = "Spectate"
				local h = Hum(); if h then Camera.CameraSubject = h end
				return
			end
			local th = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if not th then ui.Notify("They have no character right now", false) return end
			PL.spectating = p; b.Text = "Stop Spectating"
			Camera.CameraSubject = th
			table.insert(PL.conns, Conn(RunService.RenderStepped, function()
				if PL.spectating ~= p then return end
				local nh = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if nh and Camera.CameraSubject ~= nh then Camera.CameraSubject = nh end
			end))
		end)
		add("Fling", function() ui.PL.FlingTo(p) end)
		add(PL.stickyFling == p and "Stop Flinging" or "Keep Flinging", function(b) ui.PL.ToggleSticky(p, b) end)
	end
	add("Copy Username", function() ui.PL.Copy(u.name, "Username") end)
	add("Copy User ID", function() ui.PL.Copy(tostring(u.id), "User ID") end)
	add("Copy Profile Link", function() ui.PL.Copy("https://www.roblox.com/users/" .. u.id .. "/profile", "Profile link") end)
end
function ui.PL.Select(u)
	local PL = ui.PL
	PL.sel = u
	PL.dn.Text = u.display or u.name
	PL.un.Text = "@" .. u.name .. (u.verified and "  (verified)" or "")
	PL.info.Text = "Loading..."
	PL.av.Image = ""
	ui.PL.Thumb(PL.av, u.id, true)
	ui.PL.Actions(u)
	task.spawn(function()
		local HS = "https://%s.roblox.com/v1/users/%d"
		local d = ui.PL.Http(string.format(HS, "users", u.id)) or {}
		local fr = ui.PL.Http("https://friends.roblox.com/v1/users/" .. u.id .. "/friends/count") or {}
		local fo = ui.PL.Http("https://friends.roblox.com/v1/users/" .. u.id .. "/followers/count") or {}
		local fg = ui.PL.Http("https://friends.roblox.com/v1/users/" .. u.id .. "/followings/count") or {}
		if PL.sel ~= u or not PL.info.Parent then return end
		local lines = { "<b>User ID</b>  " .. u.id }
		if d.created then
			local ok, dt = pcall(function() return DateTime.fromIsoDate(d.created) end)
			if ok and dt then
				lines[#lines + 1] = "<b>Joined</b>  " .. dt:FormatUniversalTime("LL", "en-us") .. "  (" .. math.floor((os.time() - dt.UnixTimestamp) / 86400) .. " days old)"
			end
		end
		lines[#lines + 1] = "<b>Friends</b>  " .. tostring(fr.count or "?") .. "    <b>Followers</b>  " .. tostring(fo.count or "?") .. "    <b>Following</b>  " .. tostring(fg.count or "?")
		if d.isBanned then lines[#lines + 1] = "<b>Banned</b>  yes" end
		local p = Players:GetPlayerByUserId(u.id)
		if p then
			local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			local tr, r = p.Character and p.Character:FindFirstChild("HumanoidRootPart"), Root()
			local extra = "<b>Status</b>  in your server"
			if h then extra ..= "  -  " .. math.floor(h.Health) .. " HP" end
			if tr and r then extra ..= "  -  " .. math.floor((tr.Position - r.Position).Magnitude) .. " studs away" end
			lines[#lines + 1] = extra
		else
			lines[#lines + 1] = "<b>Status</b>  not in your server"
		end
		if d.description and d.description ~= "" then
			local desc = d.description:gsub("[<>&]", ""):gsub("%s+", " ")
			lines[#lines + 1] = "<b>About</b>  " .. string.sub(desc, 1, 160)
		end
		PL.info.Text = table.concat(lines, "\n")
	end)
end
function ui.PL.Row(u, tag)
	local PL = ui.PL
	local b = New("TextButton", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = C_ROW, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = #PL.list:GetChildren() }, PL.list)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	local img = New("ImageLabel", { Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = C_HEAD, BorderSizePixel = 0 }, b)
	New("UICorner", { CornerRadius = UDim.new(1, 0) }, img)
	ui.PL.Thumb(img, u.id, false)
	New("TextLabel", { Position = UDim2.fromOffset(50, 6), Size = UDim2.new(1, -56, 0, 18), BackgroundTransparency = 1, Text = u.display or u.name, Font = FONT_B, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, b)
	New("TextLabel", { Position = UDim2.fromOffset(50, 24), Size = UDim2.new(1, -56, 0, 16), BackgroundTransparency = 1, Text = "@" .. u.name .. (tag and ("  -  " .. tag) or ""), Font = FONT, TextSize = 11, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, b)
	b.MouseEnter:Connect(function() b.BackgroundColor3 = C_ROWHOV end)
	b.MouseLeave:Connect(function() b.BackgroundColor3 = C_ROW end)
	b.MouseButton1Click:Connect(function() ui.PL.Select(u) end)
end
function ui.PL.Search(q)
	local PL = ui.PL
	q = tostring(q or ""):gsub("^%s+", ""):gsub("%s+$", "")
	for _, c in ipairs(PL.list:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	if q == "" then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP then ui.PL.Row({ id = p.UserId, name = p.Name, display = p.DisplayName }, "in your server") end
		end
		PL.status.Text = "Players in your server. Press enter to search anyone."
		return
	end
	local seen = {}
	local lq = q:lower()
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Name:lower():find(lq, 1, true) or p.DisplayName:lower():find(lq, 1, true) then
			seen[p.UserId] = true
			ui.PL.Row({ id = p.UserId, name = p.Name, display = p.DisplayName }, "in your server")
		end
	end
	PL.status.Text = "Searching..."
	local my = os.clock(); PL.stamp = my
	task.spawn(function()
		local found = {}
		local ok, uid = pcall(function() return Players:GetUserIdFromNameAsync(q) end)
		if ok and uid and not seen[uid] then
			seen[uid] = true
			found[#found + 1] = { id = uid, name = q, display = q }
		end
		local res = ui.PL.Http("https://users.roblox.com/v1/users/search?limit=10&keyword=" .. game:GetService("HttpService"):UrlEncode(q))
		if res and res.data then
			for _, d in ipairs(res.data) do
				if not seen[d.id] then
					seen[d.id] = true
					found[#found + 1] = { id = d.id, name = d.name, display = d.displayName, verified = d.hasVerifiedBadge }
				end
			end
		end
		if PL.stamp ~= my or not PL.list.Parent then return end
		for _, u in ipairs(found) do ui.PL.Row(u) end
		PL.status.Text = (#PL.list:GetChildren() - 1 <= 0) and "No players found" or ""
	end)
end
function ui.PL.Build()
	local PL = ui.PL
	if PL.win then return end
	local vp = Camera.ViewportSize
	if vp.X < 400 then vp = Vector2.new(1280, 720) end
	local W, H = math.min(600, vp.X - 20), math.min(420, vp.Y - 30)
	local BG = Color3.fromRGB(18, 18, 25)
	local win = New("Frame", { Name = "ZenithLookup", Size = UDim2.fromOffset(W, H), Position = UDim2.fromOffset((vp.X - W) / 2, (vp.Y - H) / 2), BackgroundColor3 = BG, BorderSizePixel = 0, ZIndex = 60, ClipsDescendants = true }, ui.Gui)
	PL.win = win
	ui.Pop(win)
	New("UICorner", { CornerRadius = UDim.new(0, 10) }, win)
	local stroke = New("UIStroke", { Thickness = 1.5, Transparency = 0.35 }, win)
	AddPainter(stroke, function() stroke.Color = Accent(0.2) end)
	local bar = New("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 10) }, bar)
	New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0 }, bar)
	New("TextLabel", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.6, 0, 1, 0), BackgroundTransparency = 1, Text = "Player Lookup", Font = FONT_B, TextSize = 16, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, bar)
	local x = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = "X", Font = FONT_B, TextSize = 14, TextColor3 = C_LIGHT }, bar)
	x.MouseButton1Click:Connect(function() if PL.mod then SetEnabled(PL.mod, false) else ui.PL.Destroy() end end)
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then ui.BeginDrag(win, i) end
	end)
	local line = New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0 }, bar)
	ui.StyleLine(line, 0, bar)
	-- left: search + results
	local LW = math.floor(W * 0.4)
	local box = New("TextBox", { Position = UDim2.fromOffset(10, 48), Size = UDim2.new(0, LW - 20, 0, 30), BackgroundColor3 = C_HEAD, BorderSizePixel = 0, ClearTextOnFocus = false, Font = FONT, TextSize = 13, TextColor3 = WHITE, PlaceholderText = "Username or display name", PlaceholderColor3 = C_DIM, Text = "", TextXAlignment = Enum.TextXAlignment.Left }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, box)
	New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, box)
	box.FocusLost:Connect(function(enter) if enter then ui.PL.Search(box.Text) end end)
	PL.status = New("TextLabel", { Position = UDim2.fromOffset(10, 82), Size = UDim2.new(0, LW - 20, 0, 14), BackgroundTransparency = 1, Text = "Press enter to search", Font = FONT, TextSize = 11, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left }, win)
	PL.list = New("ScrollingFrame", { Position = UDim2.fromOffset(10, 100), Size = UDim2.new(0, LW - 20, 1, -110), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, win)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, PL.list)
	New("Frame", { Position = UDim2.fromOffset(LW, 46), Size = UDim2.new(0, 1, 1, -56), BackgroundColor3 = Color3.fromRGB(38, 38, 50), BorderSizePixel = 0 }, win)
	-- right: profile
	local R = New("Frame", { Position = UDim2.fromOffset(LW + 10, 46), Size = UDim2.new(1, -(LW + 20), 1, -56), BackgroundTransparency = 1 }, win)
	PL.av = New("ImageLabel", { Size = UDim2.fromOffset(72, 72), BackgroundColor3 = C_HEAD, BorderSizePixel = 0 }, R)
	New("UICorner", { CornerRadius = UDim.new(0, 8) }, PL.av)
	PL.dn = New("TextLabel", { Position = UDim2.fromOffset(82, 8), Size = UDim2.new(1, -82, 0, 24), BackgroundTransparency = 1, Text = "No player selected", Font = FONT_B, TextSize = 18, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, R)
	PL.un = New("TextLabel", { Position = UDim2.fromOffset(82, 34), Size = UDim2.new(1, -82, 0, 18), BackgroundTransparency = 1, Text = "Search for someone on the left", Font = FONT, TextSize = 12, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, R)
	PL.info = New("TextLabel", { Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 0, 96), BackgroundTransparency = 1, Text = "", Font = FONT, TextSize = 12, TextColor3 = C_LIGHT, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, RichText = true }, R)
	PL.acts = New("ScrollingFrame", { Position = UDim2.fromOffset(0, 180), Size = UDim2.new(1, 0, 1, -180), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, R)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, PL.acts)
	ui.PL.Search("")
end
Module{ Name = "PlayerLookup", Category = "Utility", Desc = "Opens a window listing the players in your server. Search any Roblox player by username or display name to see their profile. For players in your server you can teleport to, follow, spectate and fling them.",
	OnEnable = function(m) ui.PL.mod = m; ui.PL.Build() end,
	OnDisable = function(m) ui.PL.Destroy() end }

-- Game Teleporter: browse the discovery page or search for games, and click one to go straight there
ui.GT = {}
function ui.GT.Destroy()
	if ui.GT.win then ui.GT.win:Destroy(); ui.GT.win = nil end
	ui.GT.stamp = nil
end
function ui.GT.Join(g)
	ui.Notify("Teleporting to " .. tostring(g.name), true)
	local ok = pcall(function() TeleportService:Teleport(g.placeId, LP) end)
	if not ok then
		if setclipboard then pcall(setclipboard, "roblox://experiences/start?placeId=" .. tostring(g.placeId)) end
		ui.Notify("Could not teleport from here. The game link was copied if your executor allows it", false)
	end
end
function ui.GT.Show(list, stamp)
	local GT = ui.GT
	if GT.stamp ~= stamp or not GT.grid or not GT.grid.Parent then return end
	for _, c in ipairs(GT.grid:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	if not list or #list == 0 then GT.status.Text = "No games found"; return end
	GT.status.Text = ""
	for i, g in ipairs(list) do
		if g.placeId then
			local card = New("TextButton", { Size = UDim2.fromOffset(140, 176), BackgroundColor3 = C_ROW, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = i }, GT.grid)
			New("UICorner", { CornerRadius = UDim.new(0, 8) }, card)
			local img = New("ImageLabel", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(128, 110), BackgroundColor3 = C_HEAD, BorderSizePixel = 0, Image = "rbxthumb://type=GameIcon&id=" .. tostring(g.universeId or 0) .. "&w=150&h=150", ScaleType = Enum.ScaleType.Crop }, card)
			New("UICorner", { CornerRadius = UDim.new(0, 6) }, img)
			New("TextLabel", { Position = UDim2.fromOffset(8, 120), Size = UDim2.new(1, -16, 0, 32), BackgroundTransparency = 1, Text = tostring(g.name), Font = FONT_B, TextSize = 12, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd }, card)
			local up, dn = g.totalUpVotes or 0, g.totalDownVotes or 0
			local rate = (up + dn) > 0 and (math.floor(up / (up + dn) * 100) .. "%") or "-"
			New("TextLabel", { Position = UDim2.fromOffset(8, 154), Size = UDim2.new(1, -16, 0, 16), BackgroundTransparency = 1, Text = tostring(g.playerCount or 0) .. " playing  -  " .. rate, Font = FONT, TextSize = 11, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left }, card)
			card.MouseEnter:Connect(function() card.BackgroundColor3 = C_ROWHOV end)
			card.MouseLeave:Connect(function() card.BackgroundColor3 = C_ROW end)
			card.MouseButton1Click:Connect(function() ui.GT.Join(g) end)
		end
	end
end
-- walks a decoded JSON reply and collects every table that matches (the reply's exact nesting can change)
function ui.GT.Walk(t, out, pred, depth)
	if type(t) ~= "table" or depth > 6 then return end
	if pred(t) then out[#out + 1] = t return end
	if #t > 0 then for _, v in ipairs(t) do ui.GT.Walk(v, out, pred, depth + 1) end
	else for _, v in pairs(t) do ui.GT.Walk(v, out, pred, depth + 1) end end
end
function ui.GT.Games(res)
	local raw, out, seen = {}, {}, {}
	ui.GT.Walk(res, raw, function(t) return t.rootPlaceId ~= nil or (t.universeId ~= nil and t.name ~= nil and t.playerCount ~= nil) end, 0)
	for _, g in ipairs(raw) do
		local pid = g.rootPlaceId or g.placeId
		if pid and not seen[pid] then
			seen[pid] = true
			out[#out + 1] = { placeId = pid, universeId = g.universeId, name = g.name or "Unknown", playerCount = g.playerCount, totalUpVotes = g.totalUpVotes, totalDownVotes = g.totalDownVotes }
		end
	end
	return out
end
function ui.GT.Get(url)
	local ok, body = pcall(function() return game:HttpGet(url) end)
	if not ok then return nil, tostring(body) end
	local ok2, res = pcall(function() return game:GetService("HttpService"):JSONDecode(body) end)
	if not ok2 then return nil, "unreadable reply: " .. string.sub(tostring(body), 1, 60) end
	return res
end
function ui.GT.Fetch(kind, arg, tries)
	local GT = ui.GT
	local stamp = os.clock(); GT.stamp = stamp
	GT.status.Text = "Loading..."
	task.spawn(function()
		local HS = game:GetService("HttpService")
		local sid = HS:GenerateGUID(false)
		local url
		if kind == "search" then
			url = "https://apis.roblox.com/search-api/omni-search?searchQuery=" .. HS:UrlEncode(arg) .. "&sessionId=" .. sid .. "&pageType=all"
		else
			url = "https://apis.roblox.com/explore-api/v1/get-sort-content?sessionId=" .. sid .. "&device=computer&country=all&sortId=" .. HS:UrlEncode(tostring(arg))
		end
		local res, err = ui.GT.Get(url)
		if GT.stamp ~= stamp then return end
		local games = res and ui.GT.Games(res) or {}
		-- a sort that comes back empty: try the next one so the home page is never blank
		if #games == 0 and kind == "sort" and GT.sorts and (tries or 1) < #GT.sorts then
			ui.GT.Fetch("sort", GT.sorts[(tries or 1) + 1], (tries or 1) + 1)
			return
		end
		if #games == 0 and kind == "sort" then
			ui.GT.Fetch("search", "popular")
			return
		end
		if not GT.status.Parent then return end
		if #games == 0 then GT.status.Text = err and ("Could not load games: " .. string.sub(err, 1, 90)) or "No games found" return end
		ui.GT.Show(games, stamp)
	end)
end
function ui.GT.Build()
	local GT = ui.GT
	if GT.win then return end
	local vp = Camera.ViewportSize
	if vp.X < 400 then vp = Vector2.new(1280, 720) end
	local W, H = math.min(660, vp.X - 20), math.min(450, vp.Y - 30)
	local win = New("Frame", { Name = "ZenithGames", Size = UDim2.fromOffset(W, H), Position = UDim2.fromOffset((vp.X - W) / 2, (vp.Y - H) / 2), BackgroundColor3 = Color3.fromRGB(18, 18, 25), BorderSizePixel = 0, ZIndex = 60, ClipsDescendants = true }, ui.Gui)
	GT.win = win
	New("UICorner", { CornerRadius = UDim.new(0, 10) }, win)
	local stroke = New("UIStroke", { Thickness = 1.5, Transparency = 0.35 }, win)
	AddPainter(stroke, function() stroke.Color = Accent(0.2) end)
	local bar = New("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 10) }, bar)
	New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0 }, bar)
	New("TextLabel", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.6, 0, 1, 0), BackgroundTransparency = 1, Text = "Game Teleporter", Font = FONT_B, TextSize = 16, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, bar)
	local x = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = "X", Font = FONT_B, TextSize = 14, TextColor3 = C_LIGHT }, bar)
	x.MouseButton1Click:Connect(function() if GT.mod then SetEnabled(GT.mod, false) else ui.GT.Destroy() end end)
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then ui.BeginDrag(win, i) end
	end)
	local line = New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0 }, bar)
	ui.StyleLine(line, 0, bar)
	local box = New("TextBox", { Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -24, 0, 30), BackgroundColor3 = C_HEAD, BorderSizePixel = 0, ClearTextOnFocus = false, Font = FONT, TextSize = 13, TextColor3 = WHITE, PlaceholderText = "Search games and press enter", PlaceholderColor3 = C_DIM, Text = "", TextXAlignment = Enum.TextXAlignment.Left }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, box)
	New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, box)
	box.FocusLost:Connect(function(enter)
		if enter and box.Text:gsub("%s", "") ~= "" then
			ui.GT.Fetch("search", box.Text)
		end
	end)
	local sorts = New("ScrollingFrame", { Position = UDim2.fromOffset(12, 84), Size = UDim2.new(1, -24, 0, 28), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X }, win)
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, sorts)
	GT.status = New("TextLabel", { Position = UDim2.fromOffset(12, 118), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, Text = "", Font = FONT, TextSize = 12, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left }, win)
	GT.grid = New("ScrollingFrame", { Position = UDim2.fromOffset(12, 120), Size = UDim2.new(1, -24, 1, -130), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, win)
	New("UIGridLayout", { CellSize = UDim2.fromOffset(140, 176), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, GT.grid)
	GT.status.ZIndex = 2
	GT.status.Text = "Loading..."
	task.spawn(function()
		local res, err = ui.GT.Get("https://apis.roblox.com/explore-api/v1/get-sorts?sessionId=" .. game:GetService("HttpService"):GenerateGUID(false) .. "&device=computer&country=all")
		if not GT.win or not sorts.Parent then return end
		local list = {}
		if res then ui.GT.Walk(res, list, function(t) return t.sortId ~= nil end, 0) end
		GT.sorts = {}
		local function tab(i, nm, fn)
			local b = New("TextButton", { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C_ROW, BorderSizePixel = 0, AutoButtonColor = false, Text = tostring(nm), Font = FONT_B, TextSize = 12, TextColor3 = WHITE, LayoutOrder = i }, sorts)
			New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
			New("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, b)
			b.MouseButton1Click:Connect(function() box.Text = ""; fn() end)
		end
		for i, srt in ipairs(list) do
			GT.sorts[#GT.sorts + 1] = srt.sortId
			tab(i, srt.sortDisplayName or srt.displayName or srt.name or srt.sortName or ("Sort " .. i), function() ui.GT.Fetch("sort", srt.sortId) end)
		end
		if #list == 0 then
			-- the discovery list could not be read, so the home page falls back to popular searches
			if err then GT.status.Text = "Discovery unavailable (" .. string.sub(err, 1, 60) .. "). Showing popular games." end
			for i, kw in ipairs({ "Popular", "Obby", "Simulator", "Tycoon", "Horror", "Roleplay", "Fighting", "Racing" }) do
				tab(i, kw, function() ui.GT.Fetch("search", kw) end)
			end
			ui.GT.Fetch("search", "popular")
			return
		end
		ui.GT.Fetch("sort", list[1].sortId, 1)
	end)
end
Module{ Name = "GameTeleporter", Category = "Utility", Desc = "Opens a window with the discovery page and a game search. Click any game to teleport straight into it without leaving.",
	OnEnable = function(m) ui.GT.mod = m; ui.GT.Build() end,
	OnDisable = function(m) ui.GT.Destroy() end }

-- Telekinesis: you get a tool. Hold left click (or touch) on any loose part to lift it and move it with your cursor.
ui.TK = {}
function ui.TK.Key(name)
	local ok, k = pcall(function() return Enum.KeyCode[name] end)
	return ok and k or nil
end
-- other players only see a part move if you own its physics, so the claim is made several ways and checked
ui.TK._claimers = 0
function ui.TK.ClaimLoop()
	if ui.TK._claiming then return end
	ui.TK._claiming = true
	Conn(RunService.Heartbeat:Connect(function()
		if ui.TK._claimers <= 0 then ui.TK._claiming = false; return true end
		ui.TK.Claim()
	end))
end
function ui.TK.ClaimStart() ui.TK._claimers = ui.TK._claimers + 1; ui.TK.ClaimLoop() end
function ui.TK.ClaimStop() ui.TK._claimers = math.max(0, ui.TK._claimers - 1) end
function ui.TK.Claim()
	pcall(function() LP.ReplicationFocus = workspace end)
	pcall(function() sethiddenproperty(LP, "SimulationRadius", 1e9) end)
	pcall(function() sethiddenproperty(LP, "MaximumSimulationRadius", 1e9) end)
	pcall(function() LP.MaximumSimulationRadius = 1e9 end)
	if type(setsimulationradius) == "function" then pcall(setsimulationradius, 1e9, 1e9) end
end
function ui.TK.Keep(part)
	if not part.CustomPhysicalProperties or part.CustomPhysicalProperties.Density > 0 then
		pcall(function() part.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0, 0, 0, 0) end)
	end
end
function ui.TK.Owned(part)
	if type(isnetworkowner) ~= "function" then return true end
	local ok, r = pcall(isnetworkowner, part)
	return not ok or r
end
-- Deep scan: reads every part in the world directly, so parts that spatial queries and raycasts cannot see (CanQuery off) are found too
function ui.TK.All()
	local c = ui.TK._all
	if not c or os.clock() - c.t > 1.5 then
		local list = {}
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") then list[#list + 1] = d end
		end
		c = { t = os.clock(), list = list }
		ui.TK._all = c
	end
	return c.list
end
function ui.TK.Mine(part)
	local mdl = part:FindFirstAncestorOfClass("Model")
	while mdl do
		if mdl:FindFirstChildOfClass("Humanoid") then return mdl end
		mdl = mdl.Parent and mdl.Parent:FindFirstAncestorOfClass("Model")
	end
	return nil
end
-- loose parts (assembly roots) within radius of a point
function ui.TK.Near(pos, radius, players, anchored, skip)
	local out, seen = {}, {}
	for _, p in ipairs(ui.TK.All()) do
		if p.Parent and (anchored or not p.Anchored) and (p.Position - pos).Magnitude <= radius + p.Size.Magnitude * 0.5 then
			local owner = ui.TK.Mine(p)
			if (not owner or (players and owner ~= LP.Character)) and p ~= skip then
				local root = (not p.Anchored and p.AssemblyRootPart) or p
				if not seen[root] then seen[root] = true; out[#out + 1] = root end
			end
		end
	end
	return out
end
-- Override: parts that someone else owns cannot be moved by physics from here, so they are anchored for you only and moved by CFrame.
-- Other players' updates to an anchored part are not applied on your screen, so you decide where it is.
-- contest: a part someone else is actively driving (like a spin/tornado script) is anchored on your screen only
-- and placed directly each frame, so your placement wins the race against their writes. Screen-only, like everything here.
function ui.TK.Ov(m, part, on)
	m._ov = m._ov or {}
	if on then
		if not m._ov[part] then m._ov[part] = part.Anchored end
		if not part.Anchored then part.Anchored = true end
	elseif m._ov[part] ~= nil then
		local was = m._ov[part]; m._ov[part] = nil
		if part.Parent then part.Anchored = was end
	end
end
function ui.TK.OvClear(m)
	for part, was in pairs(m._ov or {}) do if part.Parent then part.Anchored = was end end
	m._ov = {}
end
-- every loose assembly root within radius: spatial search, deep scan (cached) and anything already overridden
function ui.TK.Roots(m, pos, radius, players, deep)
	local out, seen, now = {}, {}, os.clock()
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { LP.Character }
	if not players then for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then skip[#skip + 1] = pl.Character end end end
	op.FilterDescendantsInstances = skip
	for _, p in ipairs(workspace:GetPartBoundsInRadius(pos, radius, op)) do
		local root = p.Anchored and p or (p.AssemblyRootPart or p)
		if (not root.Anchored or (m._ov and m._ov[root])) and not seen[root] then seen[root] = true; out[#out + 1] = root end
	end
	if deep then
		if now - (m._deep or 0) > 0.2 then m._deep = now; m._dl = ui.TK.Near(pos, radius, players, false) end
		for _, root in ipairs(m._dl or {}) do if root.Parent and not seen[root] then seen[root] = true; out[#out + 1] = root end end
	end
	for part in pairs(m._ov or {}) do
		if part.Parent and not seen[part] and (part.Position - pos).Magnitude <= radius * 1.5 then seen[part] = true; out[#out + 1] = part end
	end
	return out
end
function ui.TK.Pos()
	if ui.Phone and ui.TouchPos then return ui.TouchPos end
	return UIS:GetMouseLocation()
end
function ui.TK.Pick(m)
	local mp = ui.TK.Pos()
	local ray = Camera:ViewportPointToRay(mp.X, mp.Y)
	local params = RayParams()
	local ignore = { LP.Character }
	-- anchored parts (and anything attached to one) are looked through, so the next loose part behind them is the one grabbed
	for _ = 1, 30 do
		params.FilterDescendantsInstances = ignore
		local res = workspace:Raycast(ray.Origin, ray.Direction * m.Values.Reach, params)
		if not res then return nil end
		local part = res.Instance
		local blocked = not m.Values["Grab Anchored"] and (part.Anchored or (part.AssemblyRootPart ~= nil and part.AssemblyRootPart.Anchored))
		if not blocked and not m.Values["Grab Players"] then
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl.Character and part:IsDescendantOf(pl.Character) then blocked = true break end
			end
		end
		if not blocked then return part, res.Distance end
		table.insert(ignore, part)
	end
	return nil
end
-- nothing found by raycast: pick the loose part closest to the cursor line, even if it ignores raycasts
function ui.TK.PickDeep(m)
	local mp = ui.TK.Pos()
	local ray = Camera:ViewportPointToRay(mp.X, mp.Y)
	local best, bt
	for _, p in ipairs(ui.TK.All()) do
		if p.Parent and (m.Values["Grab Anchored"] or not p.Anchored) and (m.Values["Grab Players"] or not ui.TK.Mine(p)) and not p:IsDescendantOf(LP.Character) then
			local rel = p.Position - ray.Origin
			local t = rel:Dot(ray.Direction)
			if t > 0 and t < m.Values.Reach then
				local perp = (rel - ray.Direction * t).Magnitude
				if perp <= math.max(p.Size.Magnitude * 0.5, 1.5) and (not bt or t < bt) then best, bt = p, t end
			end
		end
	end
	return best, bt
end
-- held parts do not collide with or touch you, and get their collision back only once they are away from you
function ui.TK.Ghost(list)
	local saved = {}
	for _, q in ipairs(list) do
		saved[#saved + 1] = { q, q.CanCollide, q.CanTouch }
		q.CanCollide = false; q.CanTouch = false
	end
	return saved
end
function ui.TK.Unghost(saved)
	task.spawn(function()
		local t = os.clock()
		while os.clock() - t < 8 do
			local r, near = Root(), false
			for _, e in ipairs(saved) do
				if r and e[1].Parent and (e[1].Position - r.Position).Magnitude < 12 then near = true break end
			end
			if not near then break end
			task.wait(0.25)
		end
		for _, e in ipairs(saved) do
			if e[1].Parent then pcall(function() e[1].CanCollide = e[2]; e[1].CanTouch = e[3] end) end
		end
	end)
end
function ui.TK.Release(m)
	local g = m._grab
	if not g then return end
	m._grab = nil
	if g.saved then ui.TK.Unghost(g.saved) end
	for _, o in ipairs({ g.ap, g.ao, g.a0, g.anchor }) do pcall(function() o:Destroy() end) end
	for _, e in ipairs(g.extra or {}) do
		for _, o in ipairs(e.objs) do pcall(function() o:Destroy() end) end
		if e.was then pcall(function() e.part.Anchored = true end) end
	end
	if g.was then pcall(function() g.part.Anchored = true end) end
	ui.TK.Ov(m, g.part, false)
	for _, e in ipairs(g.extra or {}) do ui.TK.Ov(m, e.part, false) end
	for _, o in ipairs(g.hls or {}) do pcall(function() o:Destroy() end) end
	pcall(function() game:GetService("ContextActionService"):UnbindAction("ZenithTKWheel") end)
end
function ui.TK.Grab(m)
	if m._grab then return end
	local part, dist = ui.TK.Pick(m)
	if not part and m.Values["Deep Scan"] then part, dist = ui.TK.PickDeep(m) end
	if not part then return false end
	ui.TK.Claim()
	local was = part.Anchored
	if was then part.Anchored = false end
	local anchor = New("Part", { Name = "ZenithTK", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(0.5, 0.5, 0.5), CFrame = part.CFrame }, workspace)
	local a1 = New("Attachment", {}, anchor)
	local a0 = New("Attachment", {}, part)
	local ap = New("AlignPosition", { Attachment0 = a0, Attachment1 = a1, MaxForce = math.huge, MaxVelocity = math.huge, Responsiveness = m.Values.Stiffness, RigidityEnabled = false }, part)
	local ao = New("AlignOrientation", { Attachment0 = a0, Attachment1 = a1, MaxTorque = math.huge, MaxAngularVelocity = math.huge, Responsiveness = m.Values.Stiffness }, part)
	local hls = {}
	if m.Values.Highlight then
		-- the whole welded assembly moves with the part, so the whole assembly is outlined
		local group = part:GetConnectedParts(true)
		if #group == 0 then group = { part } end
		for i = 1, math.min(#group, 30) do
			hls[#hls + 1] = New("Highlight", { Adornee = group[i], FillTransparency = 0.75, OutlineTransparency = 0, FillColor = Accent(), OutlineColor = Accent() }, group[i])
		end
	end
	part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + Vector3.new(0, 0.05, 0)
	if not ui.TK.Owned(part) then ui.Notify("You don't own this part's physics, so other players may not see it move", false) end
	-- cluster: everything loose around the grabbed part comes along, holding its offset
	local extra = {}
	if m.Values["Cluster Radius"] > 0 then
		for _, q in ipairs(ui.TK.Near(part.Position, m.Values["Cluster Radius"], m.Values["Grab Players"], m.Values["Grab Anchored"], part)) do
			if q ~= part and not (q:IsGrounded() and not m.Values["Grab Anchored"]) and #extra < 150 then
				local qw = q.Anchored
				if qw then q.Anchored = false end
				local b1 = New("Attachment", { CFrame = anchor.CFrame:ToObjectSpace(q.CFrame) }, anchor)
				local b0 = New("Attachment", {}, q)
				local qp = New("AlignPosition", { Attachment0 = b0, Attachment1 = b1, MaxForce = math.huge, MaxVelocity = math.huge, Responsiveness = m.Values.Stiffness }, q)
				local qo = New("AlignOrientation", { Attachment0 = b0, Attachment1 = b1, MaxTorque = math.huge, MaxAngularVelocity = math.huge, Responsiveness = m.Values.Stiffness }, q)
				extra[#extra + 1] = { part = q, was = qw, objs = { b1, b0, qp, qo } }
			end
		end
	end
	if m.Values["Override Owners"] and not ui.TK.Owned(part) then ui.TK.Ov(m, part, true) end
	for _, e in ipairs(extra) do
		e.off = anchor.CFrame:ToObjectSpace(e.part.CFrame)
		if m.Values["Override Owners"] and not ui.TK.Owned(e.part) then ui.TK.Ov(m, e.part, true) end
	end
	local held = { part }
	for _, e in ipairs(extra) do held[#held + 1] = e.part end
	m._grab = { saved = ui.TK.Ghost(held), part = part, was = was, extra = extra, dist = math.clamp(dist, 4, m.Values.Reach * 2), anchor = anchor, a0 = a0, ap = ap, ao = ao, hls = hls, rot = part.CFrame.Rotation }
	game:GetService("ContextActionService"):BindActionAtPriority("ZenithTKWheel", function(_, state, input)
		if m._grab and state == Enum.UserInputState.Change then
			m._grab.dist = math.clamp(m._grab.dist + input.Position.Z * 4, 4, m.Values.Reach * 2)
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 30, Enum.UserInputType.MouseWheel)
	return true
end
function ui.TK.Throw(m)
	if not m._grab and not ui.TK.Grab(m) then return end
	local g = m._grab
	local part = g.part
	local extra = g.extra or {}
	local ovs = {}
	for _, q in ipairs({ part, table.unpack((function() local t = {} for _, e in ipairs(extra) do t[#t + 1] = e.part end return t end)()) }) do
		if m._ov and m._ov[q] then ovs[#ovs + 1] = q end
	end
	ui.TK.Release(m)
	local vel = Camera.CFrame.LookVector * m.Values["Throw Power"]
	m._fly = m._fly or {}
	for _, q in ipairs(ovs) do ui.TK.Ov(m, q, true); m._fly[q] = { v = vel, t = os.clock() + 4 } end
	part.AssemblyLinearVelocity = vel
	part.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))
	for _, e in ipairs(extra) do
		if e.part.Parent then e.part.AssemblyLinearVelocity = vel end
	end
end
function ui.TK.MakeTool(m)
	local bp = LP:FindFirstChildOfClass("Backpack") or LP:WaitForChild("Backpack", 5)
	if not bp then return end
	if m._tool then pcall(function() m._tool:Destroy() end) end
	local tool = New("Tool", { Name = "Telekinesis", RequiresHandle = false, CanBeDropped = false, ToolTip = "Hold click on a loose part to move it" }, bp)
	m._tool = tool
	tool.Equipped:Connect(function() m._eq = true end)
	tool.Unequipped:Connect(function() m._eq = false; ui.TK.Release(m) end)
	tool.Activated:Connect(function() ui.TK.Grab(m) end)
	tool.Deactivated:Connect(function() ui.TK.Release(m) end)
end
Module{ Name = "Telekinesis", Category = "Utility", Desc = "Gives you a Telekinesis tool. Equip it, hold click on a loose part to lift just that part and move it with your cursor. Anchored parts are looked through. Scroll, or use the push and pull keys, to change its distance. The throw key launches it and lets go.",
	Settings = {
		ui.Header("Keys"),
		Toggle("Use Keys", true, "Turns the push, pull and throw keys on or off. Turn it off if they clash with your keybinds. The phone buttons still work."),
		ui.Key("Push Key", "E", "Hold to push the held object farther away."),
		ui.Key("Pull Key", "Q", "Hold to pull the held object closer."),
		ui.Key("Throw Key", "F", "Launches the held object where you are looking and lets go of it."),
		ui.Header("Grabbing"),
		Slider("Reach", 30, 1000, 10, 200, "How far away you can grab something."),
		Slider("Move Speed", 5, 200, 1, 50, "How fast the push and pull keys move the object."),
		Slider("Throw Power", 50, 2000, 10, 300, "How fast the object is launched when you throw it."),
		Slider("Stiffness", 10, 400, 5, 120, "How tightly the object follows your cursor. Lower is floatier."),
		Slider("Cluster Radius", 0, 60, 1, 0, "Also grabs every loose part this close to the one you clicked, and moves them all together. 0 grabs one part."),
		Toggle("Deep Scan", true, "If a click hits nothing, finds the loose part nearest your cursor even when it ignores raycasts. Catches parts that are normally ungrabbable."),
		Toggle("Grab Anchored", false, "Also grabs anchored parts. They are unanchored for you while held and anchored again when you let go."),
		Toggle("Grab Players", false, "Lets you pick up other players too."),
		Toggle("Highlight", true, "Outlines the object you are holding."),
	},
	OnEnable = function(m)
		m._eq = false
		ui.TK.MakeTool(m)
		Hook(m, LP.CharacterAdded, function() task.wait(0.5); ui.TK.Release(m); ui.TK.MakeTool(m) end)
		Hook(m, UIS.InputBegan, function(i, gp)
			if gp or Typing() or not m._eq or not m.Values["Use Keys"] or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
			if i.KeyCode == ui.TK.Key(m.Values["Throw Key"]) then ui.TK.Throw(m) end
		end)
		if UIS.TouchEnabled then
			m._tP, m._tN, m._tT = ui.TouchBtn("PUSH", 4), ui.TouchBtn("PULL", 3), ui.TouchBtn("THROW", 2)
		end
		m._claim = 0
	end,
	OnDisable = function(m)
		ui.TK.Release(m); ui.TK.OvClear(m)
		ui.DropTouch(m._tP); ui.DropTouch(m._tN); ui.DropTouch(m._tT); m._tP, m._tN, m._tT = nil, nil, nil
		if m._tool then pcall(function() m._tool:Destroy() end); m._tool = nil end
	end,
	OnRender = function(m, dt)
		if m._tT then
			if m._tT.held and not m._tTh then ui.TK.Throw(m) end
			m._tTh = m._tT.held
		end
		for q, f in pairs(m._fly or {}) do
			if os.clock() > f.t or not q.Parent then m._fly[q] = nil; ui.TK.Ov(m, q, false)
			else q.CFrame = q.CFrame + f.v * dt end
		end
		local g = m._grab
		if not g then return end
		if not g.part.Parent or not m._eq then ui.TK.Release(m) return end
		local V = m.Values
		local keys = V["Use Keys"]
		local push = (keys and Down(ui.TK.Key(V["Push Key"]) or Enum.KeyCode.E)) or (m._tP and m._tP.held)
		local pull = (keys and Down(ui.TK.Key(V["Pull Key"]) or Enum.KeyCode.Q)) or (m._tN and m._tN.held)
		if push then g.dist = math.min(g.dist + V["Move Speed"] * dt, V.Reach * 2) end
		if pull then g.dist = math.max(g.dist - V["Move Speed"] * dt, 4) end
		local mp = ui.TK.Pos()
		local ray = Camera:ViewportPointToRay(mp.X, mp.Y)
		g.anchor.CFrame = CFrame.new(ray.Origin + ray.Direction * g.dist) * g.rot
		if m._ov then
			if m._ov[g.part] then g.part.CFrame = g.anchor.CFrame end
			for _, e in ipairs(g.extra) do if m._ov[e.part] then e.part.CFrame = g.anchor.CFrame * e.off end end
		end
		if os.clock() - (m._claim or 0) > 0.5 then m._claim = os.clock(); ui.TK.Claim() end
		for _, hl in ipairs(g.hls) do hl.FillColor, hl.OutlineColor = Accent(), Accent() end
	end }

Module{ Name = "FakeLag", Category = "Player", Desc = "Holds what the server sees of you for a set delay, then lets it through, over and over. Other players see you stutter and jump forward. A ghost shows where they think you are.",
	Settings = {
		Slider("Delay", 50, 2000, 10, 300, "How long, in milliseconds, you are held back before the server catches up."),
		Slider("Release", 20, 300, 10, 60, "How long, in milliseconds, the server is allowed to catch up each time."),
		Mode("Method", { "Anchor", "Auto", "Bandwidth", "Sender Rate" }, "Anchor", "Anchor works in the most games. Bandwidth and Sender Rate throttle your connection instead. Auto uses all three."),
		Toggle("Ghost Clone", true, "Shows a see-through copy of you where other players currently see you."),
	},
	OnEnable = function(m)
		if m.Values["Ghost Clone"] then ui.DS.Ghost(m) end
		m._t, m._hold = os.clock(), true
		ui.DS.ShowGhost(m, true)
		ui.NetHold(m, true)
	end,
	OnTick = function(m, dt)
		local V = m.Values
		local now = os.clock()
		if now - m._t >= (m._hold and V.Delay or V.Release) / 1000 then
			m._hold, m._t = not m._hold, now
			if m._hold then ui.DS.ShowGhost(m, true); ui.NetHold(m, true)
			else ui.NetHold(m, false); ui.DS.ShowGhost(m, false) end
		end
		ui.NetStep(m, dt)
	end,
	OnDisable = function(m)
		ui.NetHold(m, false)
		if m._mark then m._mark:Destroy(); m._mark = nil end
	end }

-- Velocity: like the Minecraft module, a sudden shove (knockback, fling) is scaled down to a percentage of itself.
Module{ Name = "Velocity", Category = "Player", Desc = "Anti knockback. When something suddenly shoves you, only a percentage of that push is kept. 0% ignores it completely.",
	Settings = {
		Slider("Horizontal", 0, 100, 1, 0, "Percent of sideways knockback you keep."),
		Slider("Vertical", 0, 100, 1, 0, "Percent of upward knockback you keep."),
		Slider("Chance", 0, 100, 1, 100, "Chance, in percent, that a push is reduced. Lower looks more legit."),
		Slider("Sensitivity", 10, 200, 5, 35, "How big a sudden change in speed has to be, in studs per second, to count as knockback. Lower catches weaker pushes but may react to normal movement."),
	},
	OnEnable = function(m)
		m._last, m._ig = nil, 0
		Hook(m, UIS.JumpRequest, function() m._ig = os.clock() end)
	end,
	OnTick = function(m)
		local r, h = Root(), Hum()
		if not r or not h or h.Health <= 0 then m._last = nil return end
		local V = m.Values
		local v, last = r.AssemblyLinearVelocity, m._last
		if last then
			local d = v - last
			local dh = Vector3.new(d.X, 0, d.Z)
			local jumping = h.Jump or os.clock() - m._ig < 0.3
			local hHit = dh.Magnitude > V.Sensitivity
			local vHit = d.Y > V.Sensitivity and v.Y > 8 and not jumping
			if (hHit or vHit) and math.random() * 100 <= V.Chance then
				local hf, vf = V.Horizontal / 100, V.Vertical / 100
				local nx, ny, nz = v.X, v.Y, v.Z
				if hHit then nx, nz = last.X + dh.X * hf, last.Z + dh.Z * hf end
				if vHit then ny = last.Y + d.Y * vf end
				r.AssemblyLinearVelocity = Vector3.new(nx, ny, nz)
				r.AssemblyAngularVelocity = r.AssemblyAngularVelocity * math.max(hf, vf)
			end
		end
		m._last = r.AssemblyLinearVelocity
	end }

-- SafeMode: protection against other players' part flinging (telekinesis scripts)
ui.SM = {}
function ui.SM.RestoreParts(m)
	for part, was in pairs(m._cc or {}) do
		if part.Parent then pcall(function() part.CanCollide = was[1]; part.CanTouch = was[2] end) end
	end
	for part in pairs(m._anch or {}) do
		if part.Parent then pcall(function() part.Anchored = false end) end
	end
	m._cc, m._anch = {}, {}
end
function ui.SM.Restore(m)
	local r, h = Root(), Hum()
	if r then r.Anchored = false end
	if h and m._st then h.WalkSpeed, h.JumpPower, h.JumpHeight = m._st[1], m._st[2], m._st[3] end
end
Module{ Name = "SafeMode", Category = "Player", Desc = "Your position, speed and velocity cannot be changed while it is on. Lock freezes you in place. Ghost lets you walk but nothing can hit you. Pair it with AntiPartFling.",
	Settings = {
		Mode("Method", { "Lock", "Ghost" }, "Lock", "Lock freezes you where you are, nothing can move you. Ghost lets you move but makes you untouchable."),
		Toggle("Lock Stats", true, "Keeps your walk speed and jump power from being changed."),
	},
	OnEnable = function(m)
		local r, h = Root(), Hum()
		if r then m._cf = r.CFrame end
		if h then m._st = { h.WalkSpeed, h.JumpPower, h.JumpHeight } end
	end,
	OnDisable = function(m) ui.SM.Restore(m) end,
	OnTick = function(m)
		local r, h, ch = Root(), Hum(), LP.Character
		if not r or not h or not ch or h.Health <= 0 then return end
		local V, now = m.Values, os.clock()
		local lock = V.Method == "Lock"
		if V["Lock Stats"] and m._st then
			if h.WalkSpeed ~= m._st[1] then h.WalkSpeed = m._st[1] end
			if h.JumpPower ~= m._st[2] then h.JumpPower = m._st[2] end
			if h.JumpHeight ~= m._st[3] then h.JumpHeight = m._st[3] end
		end
		if lock then
			if not r.Anchored then r.Anchored = true end
			r.CFrame = m._cf
			r.AssemblyLinearVelocity = Vector3.zero
			r.AssemblyAngularVelocity = Vector3.zero
		else
			m._cf = r.CFrame
			if r.Anchored then r.Anchored = false end
			if r.AssemblyLinearVelocity.Magnitude > 120 then r.AssemblyLinearVelocity = Vector3.zero end
		end
		for _, p in ipairs(ch:GetDescendants()) do
			if p:IsA("BasePart") then
				if p.CanTouch then p.CanTouch = false end
				if not lock and p.CanCollide then p.CanCollide = false end
				if p.AssemblyAngularVelocity.Magnitude > 60 then p.AssemblyAngularVelocity = Vector3.zero end
			end
		end
	end }

-- AntiPartFling: neutralizes loose parts around you so they cannot collide with you and send you flying
Module{ Name = "AntiPartFling", Category = "Player", Desc = "Stops parts from flinging you. Loose parts near you stop colliding with you, and Seize claims their physics, stops them and removes forces other players attached. Runs a few times a second and only touches each part when needed.",
	Settings = {
		Slider("Radius", 10, 300, 5, 60, "How far around you loose parts are neutralized, in studs."),
		Toggle("Seize Parts", true, "Claims and stops nearby parts continuously, every frame, and strips movers other players attached."),
		Toggle("Deep Scan", false, "Also finds parts that spatial searches miss (CanQuery off). Heavier on big maps."),
	},
	OnEnable = function(m) m._cc, m._t, m._deep, m._done = setmetatable({}, { __mode = "k" }), 0, 0, setmetatable({}, { __mode = "k" }); if m.Values["Seize Parts"] then ui.TK.ClaimStart() end end,
	OnDisable = function(m) ui.SM.RestoreParts(m); if m.Values["Seize Parts"] then ui.TK.ClaimStop() end end,
	OnChanged = function(m, name) if name == "Seize Parts" then if m.Values["Seize Parts"] then ui.TK.ClaimStart() else ui.TK.ClaimStop() end end end,
	OnTick = function(m, dt)
		m._t = m._t + dt
		if m._t < 0.12 then return end
		m._t = 0
		local r = Root(); if not r then return end
		local V, now = m.Values, os.clock()
		local op = OverlapParams.new()
		op.FilterType = Enum.RaycastFilterType.Exclude
		local skip = {}
		for _, p in ipairs(Players:GetPlayers()) do if p.Character then skip[#skip + 1] = p.Character end end
		op.FilterDescendantsInstances = skip
		local parts = workspace:GetPartBoundsInRadius(r.Position, V.Radius, op)
		if V["Deep Scan"] and now - m._deep > 0.6 then
			m._deep = now
			m._dl = {}
			for _, root in ipairs(ui.TK.Near(r.Position, V.Radius, false, false)) do m._dl[#m._dl + 1] = root end
		end
		if V["Deep Scan"] then for _, p in ipairs(m._dl or {}) do if p.Parent then parts[#parts + 1] = p end end end
		for i = 1, math.min(#parts, 400) do
			local part = parts[i]
			if not part.Anchored then
				if part.CanCollide or part.CanTouch then
					if not m._cc[part] then m._cc[part] = { part.CanCollide, part.CanTouch } end
					part.CanCollide = false
					part.CanTouch = false
				end
				if V["Seize Parts"] and ui.TK.Owned(part) then
					if not m._done[part] then
						m._done[part] = true
						for _, o in ipairs(part:GetChildren()) do
							if o:IsA("BodyMover") or o:IsA("AlignPosition") or o:IsA("AlignOrientation") or o:IsA("VectorForce") or o:IsA("LinearVelocity") or o:IsA("Torque") then
								pcall(function() o:Destroy() end)
							end
						end
					end
					if part.AssemblyLinearVelocity.Magnitude > 1 then part.AssemblyLinearVelocity = Vector3.zero end
				end
			end
		end
	end }

-- PartBlast: every loose part around you is flung away from you, automatically
Module{ Name = "PartBlast", Category = "Utility", Desc = "While on, every loose part around you is launched with huge force, away from you, at the nearest player, or where you look. Deep Scan finds parts that raycasts and normal searches cannot see.",
	Settings = {
		Mode("Direction", { "Away", "Nearest Player", "Look", "Up", "Orbit" }, "Away", "Where parts go. Away flings them from you, Nearest Player sends them at the closest other player, Look sends them where your camera points, Orbit spins them around you."),
		Slider("Range", 10, 1000, 5, 120, "How far around you parts are affected, in studs."),
		Slider("Power", 100, 1000000, 100, 5000, "How fast parts are launched, in studs per second."),
		Slider("Upward", 0, 1, 0.05, 0.3, "How much of the launch goes upward instead of straight along the direction."),
		Toggle("Deep Scan", true, "Reads every part in the world, so parts that normal searches skip are launched too."),
		Toggle("Include Anchored", false, "Also unanchors and launches anchored parts, for you."),
		Toggle("Include Players", false, "Also launches other players' characters."),
	},
	OnEnable = function(m) m._deep, m._ov = 0, {}; ui.TK.ClaimStart() end,
	OnDisable = function(m) ui.TK.OvClear(m); ui.TK.ClaimStop() end,
	OnTick = function(m, dt)
		local r = Root(); if not r then return end
		local V, now = m.Values, os.clock()
		local roots, seen = {}, {}
		if V["Deep Scan"] then
			if now - m._deep > 0.2 then m._deep = now; m._list = ui.TK.Near(r.Position, V.Range, V["Include Players"], V["Include Anchored"]) end
			for _, p in ipairs(m._list or {}) do if p.Parent and not seen[p] then seen[p] = true; roots[#roots + 1] = p end end
		end
		local op = OverlapParams.new()
		op.FilterType = Enum.RaycastFilterType.Exclude
		local skip = { LP.Character }
		if not V["Include Players"] then
			for _, p in ipairs(Players:GetPlayers()) do if p.Character then skip[#skip + 1] = p.Character end end
		end
		op.FilterDescendantsInstances = skip
		for _, part in ipairs(workspace:GetPartBoundsInRadius(r.Position, V.Range, op)) do
			local root = part.Anchored and part or (part.AssemblyRootPart or part)
			if (V["Include Anchored"] or not root.Anchored) and not seen[root] then seen[root] = true; roots[#roots + 1] = root end
		end
		local target
		if V.Direction == "Nearest Player" then
			local bd = math.huge
			for _, pl in ipairs(Players:GetPlayers()) do
				local tr = pl ~= LP and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if tr and (tr.Position - r.Position).Magnitude < bd then bd, target = (tr.Position - r.Position).Magnitude, tr end
			end
		end
		for part in pairs(m._ov) do if part.Parent and not seen[part] then seen[part] = true; roots[#roots + 1] = part end end
		for _, root in ipairs(roots) do
			if not ui.TK.Owned(root) then continue end
			ui.TK.Keep(root)
			local ov = false
			if root.Anchored then root.Anchored = false end
			local dir
			if V.Direction == "Look" then dir = Camera.CFrame.LookVector
			elseif V.Direction == "Up" then dir = Vector3.yAxis
			elseif V.Direction == "Nearest Player" and target then dir = (target.Position - root.Position)
			elseif V.Direction == "Orbit" then
				local d = root.Position - r.Position
				dir = Vector3.new(-d.Z, 0, d.X) + (r.Position + Vector3.new(0, 4, 0) - root.Position) * 0.15
			else dir = root.Position - r.Position end
			dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.yAxis
			if V.Direction ~= "Up" and V.Direction ~= "Orbit" then dir = (dir + Vector3.new(0, V.Upward, 0)).Unit end
			local sp = V.Direction == "Orbit" and math.min(V.Power, 200) or V.Power
			if ov then
				ui.TK.Ov(m, root, true)
				if (root.Position - r.Position).Magnitude > V.Range * 2 then ui.TK.Ov(m, root, false)
				else root.CFrame = root.CFrame + dir * math.min(sp, 4000) * dt end
			else
				root.AssemblyLinearVelocity = dir * sp
			end
		end
	end }

-- PartControl: you decide where every loose part near you is, no matter who is controlling it
Module{ Name = "PartControl", Category = "Player", Desc = "Controls every loose part around you that you own the physics of. Parts you do not own are never touched, so what you see is what everyone sees.",
	Settings = {
		Mode("Mode", { "Push Out", "Orbit", "Pull In", "Freeze" }, "Push Out", "Push Out keeps a bubble around you empty. Orbit makes parts circle around you. Pull In gathers them near you. Freeze holds them where they are."),
		Slider("Radius", 10, 500, 5, 80, "How far around you parts are controlled, in studs."),
		Slider("Bubble", 4, 100, 1, 25, "Push Out: how close a part may come. Orbit: the circle size."),
		Slider("Speed", 1, 100, 1, 12, "Orbit and Pull In speed."),
		Toggle("Deep Scan", true, "Reads every part in the world, so parts that normal searches skip are controlled too."),
		Toggle("Include Players", false, "Also controls other players' characters."),
		Toggle("Force Override", false, "For a part another script is actively driving (like a spin or tornado script) and you cannot take real ownership of, this anchors it for your screen only and places it directly each frame, so your placement wins the race against their writes on your screen. Only matters for parts something else is actively moving; it does nothing to a part that is not being moved."),
	},
	OnEnable = function(m) m._deep, m._ov = 0, {}; ui.TK.ClaimStart() end,
	OnDisable = function(m) ui.TK.OvClear(m); ui.TK.ClaimStop() end,
	OnRender = function(m, dt)
		local r = Root(); if not r then return end
		local V, now = m.Values, os.clock()
		local roots = ui.TK.Roots(m, r.Position, V.Radius, V["Include Players"], V["Deep Scan"])
		local n = math.min(#roots, 250)
		local cnt, stillOv = 0, {}
		for i = 1, n do
			local part = roots[i]
			local owned = ui.TK.Owned(part)
			if owned or V["Force Override"] then
				local d = part.Position - r.Position
				local dist = d.Magnitude
				local goal
				if V.Mode == "Freeze" then
					goal = part.Position
				elseif V.Mode == "Push Out" then
					if dist < V.Bubble then goal = r.Position + (dist > 0.1 and d.Unit or Vector3.xAxis) * V.Bubble end
				elseif V.Mode == "Orbit" then
					local a = now * V.Speed * 0.15 + i * 6.2832 / n
					goal = r.Position + Vector3.new(math.cos(a) * V.Bubble, 2 + (i % 5), math.sin(a) * V.Bubble)
				else
					goal = r.Position + Vector3.new(0, 6, 0) + (dist > 0.1 and d.Unit or Vector3.xAxis) * V.Bubble
				end
				if owned then
					cnt = cnt + 1
					if goal then
						local vel = (goal - part.Position) * V.Speed * 0.5
						if vel.Magnitude > 150 then vel = vel.Unit * 150 end
						ui.TK.Keep(part); part.AssemblyLinearVelocity = vel; part.AssemblyAngularVelocity = Vector3.zero
					end
				elseif goal then
					ui.TK.Ov(m, part, true)
					stillOv[part] = true
					part.CFrame = part.CFrame.Rotation + part.Position:Lerp(goal, math.min(1, dt * math.max(V.Speed, 8)))
					part.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end
		for part in pairs(m._ov or {}) do if not stillOv[part] then ui.TK.Ov(m, part, false) end end
		if not m._warned and #roots > 0 and cnt == 0 and not V["Force Override"] then m._warned = true; ui.Notify("None of the nearby parts are owned by you. Turn on Force Override to contest parts something else is moving", false) end
	end }

Module{ Name = "PartMagnet", Category = "Utility", Desc = "The opposite of PartBlast: pulls every loose part toward your character instead of away. Lets you grab parts someone is using to fling another player before those parts reach them, since parts attracted to you no longer hit anyone else.",
	Settings = {
		Slider("Range", 10, 1000, 5, 150, "How far around you parts are pulled from, in studs."),
		Slider("Power", 50, 50000, 50, 4000, "How fast parts are pulled toward you, in studs per second."),
		Toggle("Deep Scan", true, "Reads every part in the world, so parts that normal searches skip are pulled too."),
		Toggle("Include Anchored", false, "Also unanchors and pulls anchored parts, for you."),
		Toggle("Include Players", false, "Also pulls other players' characters toward you."),
		Toggle("Force Override", false, "For a part something else is actively driving and you cannot win real ownership of, holds it on your screen so it still comes to you."),
	},
	OnEnable = function(m) m._deep, m._ov = 0, {}; ui.TK.ClaimStart() end,
	OnDisable = function(m) ui.TK.OvClear(m); ui.TK.ClaimStop() end,
	OnTick = function(m, dt)
		local r = Root(); if not r then return end
		local V, now = m.Values, os.clock()
		local roots, seen = {}, {}
		if V["Deep Scan"] then
			if now - m._deep > 0.2 then m._deep = now; m._list = ui.TK.Near(r.Position, V.Range, V["Include Players"], V["Include Anchored"]) end
			for _, p in ipairs(m._list or {}) do if p.Parent and not seen[p] then seen[p] = true; roots[#roots + 1] = p end end
		end
		local op = OverlapParams.new()
		op.FilterType = Enum.RaycastFilterType.Exclude
		local skip = { LP.Character }
		if not V["Include Players"] then
			for _, p in ipairs(Players:GetPlayers()) do if p.Character then skip[#skip + 1] = p.Character end end
		end
		op.FilterDescendantsInstances = skip
		for _, part in ipairs(workspace:GetPartBoundsInRadius(r.Position, V.Range, op)) do
			local root = part.Anchored and part or (part.AssemblyRootPart or part)
			if (V["Include Anchored"] or not root.Anchored) and not seen[root] then seen[root] = true; roots[#roots + 1] = root end
		end
		local stillOv = {}
		for _, root in ipairs(roots) do
			local d = r.Position - root.Position
			if d.Magnitude < 2 then continue end
			local dir = d.Unit
			if ui.TK.Owned(root) then
				if root.Anchored then root.Anchored = false end
				ui.TK.Keep(root)
				root.AssemblyLinearVelocity = dir * V.Power
				root.AssemblyAngularVelocity = Vector3.zero
			elseif V["Force Override"] then
				ui.TK.Ov(m, root, true)
				stillOv[root] = true
				root.CFrame = root.CFrame.Rotation + root.Position:Lerp(r.Position, math.min(1, dt * math.max(V.Power / 100, 8)))
			end
		end
		for part in pairs(m._ov or {}) do if not stillOv[part] then ui.TK.Ov(m, part, false) end end
	end }

-- Instant Respawn: asks the server to respawn you as soon as you die (needs an executor that can fire that signal),
-- and can put you back where you died
Module{ Name = "ServerHop", Category = "Utility", Desc = "Moves you to a different public server of this game.",
	Settings = { Mode("Server", { "Random", "Smallest", "Largest" }, "Random", "Which server to join: any other server, the emptiest one, or the fullest one that still has room.") },
	Action = function(m)
		ui.Notify("Finding a server...", true)
		task.spawn(function()
			local ok, list = pcall(function()
				local HS = game:GetService("HttpService")
				local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"
				return HS:JSONDecode(game:HttpGet(url)).data
			end)
			if not ok or type(list) ~= "table" then ui.Notify("Could not get the server list", false) return end
			local pool = {}
			for _, sv in ipairs(list) do
				if sv.id ~= game.JobId and sv.playing and sv.maxPlayers and sv.playing < sv.maxPlayers then pool[#pool + 1] = sv end
			end
			if #pool == 0 then ui.Notify("No other server found", false) return end
			local pick
			local mode = m.Values.Server
			if mode == "Smallest" then table.sort(pool, function(a, b) return a.playing < b.playing end); pick = pool[1]
			elseif mode == "Largest" then table.sort(pool, function(a, b) return a.playing > b.playing end); pick = pool[1]
			else pick = pool[math.random(#pool)] end
			ui.Notify("Joining a server with " .. pick.playing .. " players", true)
			if not pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, LP) end) then ui.Notify("Server hop failed", false) end
		end)
	end }

-- HappyMod Flight: the old-school flight. Hold jump and you shoot upward with an invisible water splash going off over and over.
-- Move your joystick or keys to swim around, let go of jump and you fall.
Module{ Name = "HappyModFlight", Category = "Movement", Desc = "The classic old-school flight. Hold jump and you shoot upward with a rapid water splash sound. Move to swim around while you hold it. Let go of jump and you fall.",
	Settings = {
		Slider("Power", 10, 120, 1, 45, "How fast you rise while holding jump, in studs per second."),
		Slider("Swim Speed", 0, 60, 1, 22, "How fast you move around while holding jump."),
		Toggle("Splash Sound", true, "Plays the water splash sound over and over while you are flying."),
		Toggle("Lie Down", false, "Lays your body flat, belly down, while you are flying."),
	},
	OnEnable = function(m)
		m._last = 0
		Hook(m, UIS.JumpRequest, function() m._last = os.clock() end)
	end,
	OnTick = function(m)
		local r, h = Root(), Hum()
		if not r or not h or h.Health <= 0 then return end
		local V = m.Values
		local held = h.Jump or UIS:IsKeyDown(Enum.KeyCode.Space) or os.clock() - m._last < 0.12
		if held then
			local md = h.MoveDirection
			local v = r.AssemblyLinearVelocity
			local hv = Vector3.new(v.X, 0, v.Z):Lerp(md * V["Swim Speed"], 0.25)
			r.AssemblyLinearVelocity = Vector3.new(hv.X, V.Power, hv.Z)
			m._flying = true
			if V["Lie Down"] then
				h.PlatformStand = true
				local look = Camera.CFrame.LookVector
				r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0) * CFrame.Angles(math.rad(-90), 0, 0)
				r.AssemblyAngularVelocity = Vector3.zero
				m._lay = true
			end
		elseif m._flying then
			m._flying = false
			if m._lay then
				m._lay = false
				h.PlatformStand = false
				local look = r.CFrame.LookVector
				r.CFrame = CFrame.new(r.Position + Vector3.new(0, 2, 0)) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
			end
		end
		if V["Splash Sound"] and m._flying and os.clock() - (m._sndT or 0) > 0.06 then
			m._sndT = os.clock()
			local sd = Instance.new("Sound")
			sd.SoundId = "rbxasset://sounds/impact_water.mp3"
			sd.Volume = 0.5
			sd.PlaybackSpeed = 1 + math.random() * 0.5
			sd.Parent = r
			sd:Play()
			game:GetService("Debris"):AddItem(sd, 1.5)
		end
	end,
	OnDisable = function(m)
		if m._snd then m._snd:Destroy(); m._snd = nil end
		local r, h = Root(), Hum()
		if h and m._lay then
			m._lay = false
			h.PlatformStand = false
			if r then
				local look = r.CFrame.LookVector
				r.CFrame = CFrame.new(r.Position + Vector3.new(0, 2, 0)) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
			end
		end
	end }

-- Freefall: every animation (idle, walk, run, swim...) is replaced by your fall animation
Module{ Name = "Freefall", Category = "Player", Desc = "Plays your falling animation all the time. Walking, running and standing still all show you mid-fall.",
	OnEnable = function(m)
		Hook(m, RunService.RenderStepped, function()
			local c = LP.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			local an = h and h:FindFirstChildOfClass("Animator")
			if not an then return end
			if not m._track or m._owner ~= c then
				if m._track then pcall(function() m._track:Stop(0) end) end
				local id
				local sc = c:FindFirstChild("Animate")
				local f = sc and sc:FindFirstChild("fall")
				local a = f and f:FindFirstChildOfClass("Animation")
				id = a and a.AnimationId
				if not id or id == "" then id = h.RigType == Enum.HumanoidRigType.R15 and "rbxassetid://507767968" or "rbxassetid://180436148" end
				local anim = Instance.new("Animation")
				anim.AnimationId = id
				local ok, tr = pcall(function() return an:LoadAnimation(anim) end)
				if not ok then return end
				tr.Priority = Enum.AnimationPriority.Action
				tr.Looped = true
				m._track, m._owner = tr, c
			end
			if not m._track.IsPlaying then m._track:Play(0.1) end
		end)
	end,
	OnDisable = function(m)
		if m._track then pcall(function() m._track:Stop(0.1) end); m._track = nil end
	end }

----------------------------------------------------------------------
-- SETTINGS
----------------------------------------------------------------------
local ArrayList = Module{ Name = "ArrayList", Category = "Settings", Desc = "Lists your enabled modules on the right side of the screen, starting at the top.",
	Settings = {
		ui.Header("Layout"),
		Mode("Position", { "Top Right", "Top Left", "Bottom Right", "Bottom Left", "Middle" }, "Top Right", "Where the array list sits on your screen. Middle puts it a bit right of the center of the screen, halfway down. The title stays in the top right."),
		Mode("Sort", { "Longest", "Shortest", "Alphabetical" }, "Longest", "Order of the list: longest names first, shortest first, or alphabetical."),
		Toggle("Show Suffix", true, "Shows a module's current mode next to its name, for example Speed WalkSpeed."),
		ui.Header("Style"),
		Toggle("Background", true, "Draws a dark box behind each entry."),
		Toggle("Side Bar", true, "Draws a colored bar on the right edge of each entry."),
		Slider("Opacity", 0, 1, 0.05, 0.45, "How solid the background boxes are."),
		Slider("Text Size", 12, 26, 1, 16, "Size of the list text in pixels."),
	},
	OnChanged = function(m, name) if name == "Position" and ui.ApplyListPos then ui.ApplyListPos() end end }
local Notifs = Module{ Name = "Notifications", Category = "Settings", Desc = "Shows small pop-ups in the bottom right for warnings, teleports and other events.",
	Settings = {
		Slider("Duration", 1, 8, 0.5, 3, "How many seconds each pop-up stays on screen."),
		Toggle("Module Toggles", false, "Also shows a pop-up whenever a module is turned on or off."),
	} }
Module{ Name = "Theme", Category = "Settings", Desc = "Sets the accent color of the whole client. Gradient themes (Astral, Ocean, Sunset and more) and Rainbow animate, all at the speed of Theme Speed.", Passive = true,
	Settings = {
		Mode("Color", ThemeOrder, "Purple", "The accent color used across the menu, array list and visuals."),
		Slider("Theme Speed", 0.02, 1, 0.02, 0.2, "How fast every animated theme (Rainbow, Astral, Ocean, Sunset and the rest) moves through its colors."),
	},
	OnChanged = function(m)
		ThemeName, Themes.Speed = m.Values.Color, m.Values["Theme Speed"]
		Repaint()
	end }
local GuiSettings = Module{ Name = "GUI", Category = "Settings", Desc = "Controls how this menu opens and what it looks like.", Passive = true,
	Settings = {
		ui.Header("Menu"),
		Slider("UI Scale", 0.5, 1.5, 0.05, ui.Phone and 0.75 or 1, "Makes the whole menu bigger or smaller. Lower it if the menu is too large for your screen."),
		Mode("UI Type", { "Click GUI", "Window" }, "Click GUI", "Click GUI shows every category as its own panel. Window shows one box with the categories on the left and the selected category on the right."),
		ui.Key("Menu Key", "RightShift", "The key that opens and closes this menu."),
		Toggle("Startup Logo", true, "Shows the Zenith logo for a moment when the client loads."),
		ui.Header("Look"),
		Toggle("Background Blur", true, "Blurs the game behind the menu while it is open."),
		Toggle("Background Dim", true, "Darkens the game behind the menu while it is open."),
		ui.Header("Help"),
		Toggle("Descriptions", true, "Shows a short description of whatever you hover over. Turn off to hide them completely."),
		Mode("Description Style", { "Cursor", "Bottom Bar" }, ui.Phone and "Bottom Bar" or "Cursor", "Cursor shows a small tip next to your mouse. Bottom Bar pins it to the bottom of the screen."),
		ui.Header("Controls"),
		Toggle("Ctrl To Lower", true, "Left Ctrl lowers you in Fly, VehicleFly, AirWalk and Jesus. Turn off if Ctrl gets in the way."),
		Toggle("Shift To Descend", true, "Left Shift makes you descend in Fly and VehicleFly. Turn off if Shift gets in the way."),
		ui.Header("Advanced"),
		Toggle("High Slider Values", false, "Raises the maximum of speed, distance and size sliders far beyond their normal limits."),
		Toggle("Keep Across Teleports", false, "Reloads Zenith with your current settings after a rejoin or teleport. Needs this script saved as Zenith.luau in your executor workspace."),
	},
	OnChanged = function(m, name)
		if name == "High Slider Values" and ui.OnHighChanged then ui.OnHighChanged() end
		if name == "UI Scale" and ui.ApplyScale then ui.ApplyScale() end
		if name == "UI Type" and ui.SetUIType then ui.SetUIType(m.Values["UI Type"]) end
		if name == "Keep Across Teleports" and ui.SetKeep then ui.SetKeep(m.Values[name]) end
		ui.ApplyInterface()
	end }
-- everything about saving and loading lives in this one dropdown. "Default" is the normal saved config;
-- every game you add gets its own entry in the Target list.
ui.ConfigsMod = Module{ Name = "Configs", Category = "Settings", Desc = "Save and load your settings, with a separate config for each game. Open it to pick a config and save, load, add or delete it.", Passive = true, NoSave = true,
	Settings = {
		Mode("Target", function() return ui.GameNames and ui.GameNames() or { "Default" } end, "Default", "Which config the buttons below use. Default is your normal saved settings. Games you add show up here."),
		Button("Save Config", "Saves your current settings into the selected config.", function() ui.SaveTarget() end),
		Button("Load Config", "Loads the selected config right now.", function() ui.LoadTarget() end),
		Button("Add Game Config", "Creates a config for the game you are in, named after it, from your current settings.", function() ui.AddGameConfig() end),
		Button("Delete Config", "Deletes the selected game config. The Default config can't be deleted.", function() ui.DeleteTarget() end),
	} }
Module{ Name = "Reset Panels", Category = "Settings", Desc = "Puts every panel back in its default position.",
	Action = function() ui.ResetPanels() end }
Module{ Name = "Panic", Category = "Settings", Desc = "Instantly turns off every module. Use it if something goes wrong.",
	Action = function()
		for _, m in ipairs(Modules) do if m.Enabled and m.Category ~= "Settings" then SetEnabled(m, false, true) end end
		ui.RebuildList(); ui.Notify("All modules disabled", false)
	end }
function ui.Reload()
	pcall(function() if ui.SaveSession then ui.SaveSession() end end)
	task.spawn(function()
		ui.Unload()
		task.wait(4)
		local ok, err = pcall(function() loadstring(game:HttpGet(ui.SourceUrl))() end)
		if not ok then warn("[Zenith] reload failed: " .. tostring(err)) end
	end)
end
Module{ Name = "Reload", Category = "Settings", Desc = "Completely removes Zenith, waits a few seconds, then downloads and runs the latest official script again. Your settings carry over.", Action = function() ui.Reload() end }
Module{ Name = "Unload", Category = "Settings", Desc = "Completely removes Zenith from your game until you run it again.", Action = function() ui.Unload() end }

----------------------------------------------------------------------
-- high slider values + config file (writefile / readfile from the executor's file library)
----------------------------------------------------------------------
do
	local FILE = ui.Dir .. "/Config.json"
	local HttpService = game:GetService("HttpService")
	ui.ConfigFile = FILE
	ui.StateFile = ui.Dir .. "/State.json" -- keep flag and the teleport session, in one small file
	ui.SourceUrl = "https://raw.githubusercontent.com/GeniusBillionare/Zenith/refs/heads/main/src/main.luau"
	ui.CanFS = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
	ui.SliderRows = {}

	-- "Module.Setting" -> highest value while High Slider Values is on
	ui.HighMax = {
		["Speed.Speed"] = 900, ["Fly.Speed"] = 1500, ["Fly.Vertical"] = 900, ["VehicleFly.Speed"] = 2000, ["VehicleFly.Vertical"] = 1200,
		["InfiniteJump.Power"] = 500, ["HighJump.Power"] = 1500, ["Bhop.Boost"] = 150, ["Glide.Fall Speed"] = 200,
		["Spider.Speed"] = 300, ["Gravity.Gravity"] = 1500, ["Dash.Power"] = 1000, ["Spinbot.Speed"] = 240, ["HipHeight.Height"] = 150,
		["Jetpack.Power"] = 600, ["NoFall.Threshold"] = 400, ["AntiFling.Threshold"] = 5000, ["Follow.Distance"] = 200,
		["ESP.Max Distance"] = 20000, ["NameTags.Max Distance"] = 20000, ["Tracers.Max Distance"] = 20000, ["Chams.Max Distance"] = 20000,
		["CamDistance.Max Zoom"] = 10000, ["Freecam.Speed"] = 1000, ["FreeClimb.Speed"] = 300, ["Minimap.Range"] = 5000,
		["Hitbox Visualizer.Max Distance"] = 20000, ["Hitbox Expander.Size"] = 200, ["FOV Circle.Radius"] = 1500,
		["Aim Assist.Max Distance"] = 10000, ["Aim Assist.Pull Speed"] = 720, ["Aimbot.Max Distance"] = 10000, ["Triggerbot.Max Distance"] = 10000,
	}
	for _, m in ipairs(Modules) do
		for _, st in ipairs(m.Settings or {}) do
			if st.Type == "Slider" then st.High = ui.HighMax[m.Name .. "." .. st.Name] end
		end
	end

	function ui.MaxOf(st)
		return (GuiSettings.Values["High Slider Values"] and st.High) or st.Max
	end

	-- pulls any value that is above the current maximum back down; returns what it changed
	function ui.ClampSliders()
		local changedList = {}
		for _, m in ipairs(Modules) do
			for _, st in ipairs(m.Settings or {}) do
				if st.Type == "Slider" then
					local v, lim = m.Values[st.Name], ui.MaxOf(st)
					if type(v) == "number" and v > lim and v <= (st.High or st.Max) then
						m.Values[st.Name] = lim
						table.insert(changedList, { m, st.Name })
					end
				end
			end
		end
		return changedList
	end

	function ui.EncodeValue(v)
		if typeof(v) == "Color3" then return { t = "Color3", r = v.R, g = v.G, b = v.B } end
		return v
	end
	local function decode(v)
		if type(v) == "table" and v.t == "Color3" and type(v.r) == "number" and type(v.g) == "number" and type(v.b) == "number" then
			return Color3.new(math.clamp(v.r, 0, 1), math.clamp(v.g, 0, 1), math.clamp(v.b, 0, 1))
		end
		return v
	end

	-- returns the saved config, or nil when there is no file / it can't be read (defaults are used then)
	function ui.ReadConfig(file)
		if not ui.CanFS then return nil end
		file = file or ui.FindFile({ FILE, ui.Dir .. "/ZenithConfig.json" })
		if not file then return nil end
		local okF, exists = pcall(isfile, file)
		if not okF or not exists then return nil end
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(file)) end)
		if ok and type(data) == "table" and type(data.modules) == "table" then return data end
		return nil
	end

	-- settings, keybinds and bind modes (before the menu is built so every row shows the loaded value)
	function ui.ApplyConfigValues(cfg)
		for _, m in ipairs(Modules) do
			local e = cfg.modules[m.Name]
			if type(e) == "table" then
				if type(e.values) == "table" then
					for _, st in ipairs(m.Settings or {}) do
						local v = decode(e.values[st.Name])
						if v ~= nil then
							if st.Type == "Slider" and type(v) == "number" then
								m.Values[st.Name] = math.max(v, st.Min)
							elseif st.Type == "Toggle" and type(v) == "boolean" then
								m.Values[st.Name] = v
							elseif st.Type == "Mode" and type(v) == "string" then
								if type(st.Options) == "function" or table.find(st.Options, v) then m.Values[st.Name] = v end
							elseif st.Type == "Key" and type(v) == "string" and pcall(function() return Enum.KeyCode[v] end) then
								m.Values[st.Name] = v
							elseif st.Type == "Text" and type(v) == "string" then
								m.Values[st.Name] = v
							elseif st.Type == "Color" and typeof(v) == "Color3" then
								m.Values[st.Name] = v
							end
						end
					end
				end
				if type(e.bind) == "string" then
					local ok, key = pcall(function() return Enum.KeyCode[e.bind] end)
					if ok and key then m.Bind = key end
				end
				if e.bindMode == "Hold" or e.bindMode == "Toggle" then m.BindMode = e.bindMode end
			end
		end
		ui.ClampSliders() -- the High Slider Values toggle itself was just loaded, so settle the limits
		for _, m in ipairs(Modules) do
			if m.Name == "Theme" and m.OnChanged then Safe(m.OnChanged, m, "Color") end
			-- this just set ArrayList.Values.Position straight from the config, but nothing actually
			-- re-ran ApplyListPos for it, so the list kept rendering wherever it was built the first
			-- time (Top Right) no matter what the saved position said - fire it the same way Theme does
			if m.Name == "ArrayList" and m.OnChanged then Safe(m.OnChanged, m, "Position") end
		end
	end

	-- which modules were on
	function ui.ApplyConfigEnabled(cfg, filter)
		for _, m in ipairs(Modules) do
			local e = cfg.modules[m.Name]
			if type(e) == "table" and type(e.enabled) == "boolean" and not m.Action and not m.Passive and (not filter or filter(m)) then
				SetEnabled(m, e.enabled, true)
			end
		end
	end

	-- Keep Across Teleports: queue_on_teleport only runs after a teleport / rejoin from this game, never on a
	-- normal join, and the queued code does nothing unless the keep flag file still says "1".
	function ui.ReadState()
		if not ui.CanFS then return {} end
		local ok, d = pcall(function() return HttpService:JSONDecode(readfile(ui.StateFile)) end)
		return (ok and type(d) == "table") and d or {}
	end
	function ui.WriteState(patch)
		if not ui.CanFS then return end
		local d = ui.ReadState()
		for k, v in pairs(patch) do if v == false and k == "session" then d[k] = nil else d[k] = v end end
		ui.WriteFile(ui.StateFile, HttpService:JSONEncode(d))
	end
	local PAYLOAD = 'local ok, d = pcall(function() return game:GetService("HttpService"):JSONDecode(readfile("' .. ui.StateFile .. '")) end) if ok and type(d) == "table" and d.keep == true then loadstring(game:HttpGet("' .. ui.SourceUrl .. '"))() end'
	function ui.QueuePersist()
		if ui._queued then return end
		if type(queue_on_teleport) ~= "function" then
			ui.Notify("Your executor has no queue_on_teleport, so settings can't carry over", false)
			return
		end
		ui._queued = true
		queue_on_teleport(PAYLOAD)
	end
	function ui.SetKeep(on)
		if not ui.CanFS then
			ui.Notify("Keeping settings needs an executor with file functions", false)
			return
		end
		ui.WriteState({ keep = on and true or false })
		if on then
			ui.QueuePersist()
		end
	end

	-- per-game configs live together in one file; the game is identified by its universe id
	ui.GamesFile = ui.Dir .. "/Games.json"
	ui.GameKey = tostring(game.GameId ~= 0 and game.GameId or game.PlaceId)
	function ui.ReadGames()
		local list = {}
		if not ui.CanFS then return list end
		local gf = ui.FindFile({ ui.GamesFile, ui.Dir .. "/ZenithGames.json" })
		if not gf then return list end
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(gf)) end)
		if ok and type(data) == "table" and type(data.games) == "table" then
			for _, g in ipairs(data.games) do
				if type(g) == "table" and type(g.id) == "string" and type(g.name) == "string" and type(g.cfg) == "table" and type(g.cfg.modules) == "table" then
					table.insert(list, g)
				end
			end
		end
		return list
	end
	function ui.WriteGames()
		if not ui.CanFS then return false end
		return (ui.WriteFile(ui.GamesFile, HttpService:JSONEncode({ games = ui.Games })))
	end
	ui.Games = ui.ReadGames()
	function ui.FindGame(id)
		for _, g in ipairs(ui.Games) do if g.id == id then return g end end
	end

	ui.CM.LoadAll()

	-- a session file written right before a teleport (under 2 minutes old) beats the saved config once
	local cfg = ui.ReadState().session
	if type(cfg) ~= "table" or type(cfg.modules) ~= "table" then cfg = nil end
	if cfg and type(cfg.t) == "number" and math.abs(os.time() - cfg.t) < 120 then
		ui.FromSession = true
	else
		-- this game's own config if it has one, otherwise the default
		local g = ui.FindGame(ui.GameKey)
		if g then
			cfg, ui.GameLoaded = g.cfg, g.name
		else
			cfg = ui.ReadConfig()
		end
	end
	ui.Config = cfg
	if cfg then ui.ApplyConfigValues(cfg) end
end

----------------------------------------------------------------------
-- main loop
----------------------------------------------------------------------
Conn(RunService.Heartbeat, function(dt)
	for _, m in ipairs(Modules) do if m.Enabled and m.OnTick then Safe(m.OnTick, m, dt) end end
end)

----------------------------------------------------------------------
-- gui root
----------------------------------------------------------------------
-- some games clear out anything they don't recognize in PlayerGui, or run their own UI so high up
-- it buries ours; gethui()/CoreGui are hidden from and outrank the game's own scripts, so prefer
-- those when the executor has them. Every attempt is pcall'd end to end (including the Parent
-- assignment itself) so a blocked CoreGui/gethui never takes the whole client down with it - it
-- just falls through to the next option, ending at PlayerGui, which always works.
local function TryHost(getHost, props)
	local ok, inst = pcall(function()
		local host = getHost()
		if not host then return nil end
		local g = Instance.new("ScreenGui")
		for k, v in pairs(props) do g[k] = v end
		g.Parent = host
		return g
	end)
	return ok and inst or nil
end
local GUI_PROPS = { Name = "ZenithClient", Enabled = false, ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 2147483647 }
local Gui = TryHost(function() return gethui and gethui() end, GUI_PROPS)
	or TryHost(function() return game:GetService("CoreGui") end, GUI_PROPS)
	or New("ScreenGui", GUI_PROPS, PG)
ui.Gui = Gui
pcall(function()
	if syn and syn.protect_gui then syn.protect_gui(Gui)
	elseif type(protectgui) == "function" then protectgui(Gui) end
end)
-- if a game script unparents (rather than destroys) our gui during one of those cleanup sweeps,
-- put it right back instead of leaving the whole client invisible until a rejoin
Conn(RunService.Heartbeat, function()
	if Gui.Parent == nil then
		local ok = pcall(function() Gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
		if not ok or Gui.Parent == nil then pcall(function() Gui.Parent = PG end) end
	end
end)

-- Two coordinate spaces are in play. "Raw" space is the real screen: UserInputService's mouse,
-- Camera:WorldToViewportPoint / ViewportPointToRay, and where a Position offset actually draws.
-- "Abs" space is GuiObject.AbsolutePosition, which can sit one GUI inset above raw space.
-- ui.MousePos() returns the cursor in abs space (for sliders, the color wheel, hover calibration).
-- Anything you place with Position, like the tooltip or the FOV circle, uses the raw mouse instead.
function ui.CalDY()
	local origin = ui.MenuFrame and -ui.MenuFrame.AbsolutePosition.Y or 0
	if not (ui.CalLo and ui.CalHi) then return origin end
	local inset = GuiService:GetGuiInset().Y
	for _, c in ipairs({ origin, 0, inset, -inset }) do
		if c >= ui.CalLo - 1.5 and c <= ui.CalHi + 1.5 then return c end
	end
	return (ui.CalLo + ui.CalHi) / 2
end
function ui.MousePos(i)
	if i and i.UserInputType == Enum.UserInputType.Touch then ui.TouchPos = Vector2.new(i.Position.X, i.Position.Y) end
	-- on a phone the "cursor" is the last touch; its position is already in GUI space
	if ui.Phone and ui.TouchPos then return ui.TouchPos end
	return UIS:GetMouseLocation() - Vector2.new(0, ui.CalDY())
end

local Blur = New("BlurEffect", { Name = "ZenithBlur", Size = 0 }, Lighting)

----------------------------------------------------------------------
-- ESP drawing
----------------------------------------------------------------------
local DrawGui = New("Frame", { Name = "ESP", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, Gui)
local Draw = {}
local function GetDraw(p)
	local d = Draw[p]; if d then return d end
	d = {}
	d.Box = New("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, DrawGui)
	d.Stroke = New("UIStroke", { Thickness = 1.5 }, d.Box)
	d.Label = New("TextLabel", { BackgroundTransparency = 1, Font = FONT_B, TextSize = 13, TextStrokeTransparency = 0.4, Size = UDim2.fromOffset(260, 16), AnchorPoint = Vector2.new(0.5, 1), Visible = false }, DrawGui)
	d.HBg = New("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false }, DrawGui)
	d.HFill = New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, d.HBg)
	d.Tracer = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false }, DrawGui)
	Draw[p] = d
	return d
end
local function HideDraw(d) d.Box.Visible, d.Label.Visible, d.HBg.Visible, d.Tracer.Visible = false, false, false, false end
Conn(Players.PlayerRemoving, function(p)
	local d = Draw[p]
	if d then d.Box:Destroy(); d.Label:Destroy(); d.HBg:Destroy(); d.Tracer:Destroy(); Draw[p] = nil end
	if ChamObjs[p] then ChamObjs[p]:Destroy(); ChamObjs[p] = nil end
end)

local BOX = Vector3.new(2.2, 2.9, 2.2)
-- the box follows the real head and feet, so VR avatars (whose root part can sit far from the body) are boxed correctly
function ui.CharBounds(ch, root)
	local head = ch and ch:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return root.Position, BOX.Y end
	local top = head.Position.Y + 1
	local bot
	for _, n in ipairs({ "LeftFoot", "RightFoot", "Left Leg", "Right Leg" }) do
		local f = ch:FindFirstChild(n)
		if f and f:IsA("BasePart") then
			local y = f.Position.Y - (n:find("Foot") and 0.6 or 1)
			bot = bot and math.min(bot, y) or y
		end
	end
	bot = bot or (math.min(root.Position.Y, head.Position.Y) - BOX.Y)
	if top - bot < 2 then return root.Position, BOX.Y end
	return Vector3.new(head.Position.X, (top + bot) / 2, head.Position.Z), (top - bot) / 2
end
local function Project(root, ch)
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	local c, hy = ui.CharBounds(ch, root)
	for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
				local v = Camera:WorldToViewportPoint(c + Vector3.new(sx * BOX.X, sy * hy, sz * BOX.Z))
				if v.Z <= 0 then return nil end
				minX, maxX = math.min(minX, v.X), math.max(maxX, v.X)
				minY, maxY = math.min(minY, v.Y), math.max(maxY, v.Y)
			end end end
	return minX, minY, maxX, maxY
end

local function SetLine(f, a, b, thick)
	local dx, dy = b.X - a.X, b.Y - a.Y
	f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), thick)
	f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	f.Rotation = math.deg(math.atan2(dy, dx))
	f.Visible = true
end

-- Target HUD: a small info card for whoever your cursor is closest to (one player at a time)
ui.TH = {}
function ui.TH.Build()
	if ui.TH.card then return end
	local card = New("Frame", { Name = "ZenithTarget", Size = UDim2.fromOffset(188, 52), BackgroundColor3 = Color3.fromRGB(14, 14, 20), BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false, ZIndex = 3 }, ui.Gui)
	New("UICorner", { CornerRadius = UDim.new(0, 7) }, card)
	local stroke = New("UIStroke", { Thickness = 1, Transparency = 0.45 }, card)
	local c = { card = card, stroke = stroke }
	c.img = New("ImageLabel", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.fromRGB(30, 30, 40), BorderSizePixel = 0 }, card)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, c.img)
	c.name = New("TextLabel", { Position = UDim2.fromOffset(54, 6), Size = UDim2.new(1, -60, 0, 16), BackgroundTransparency = 1, Font = FONT_B, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true, Text = "" }, card)
	c.stats = New("TextLabel", { Position = UDim2.fromOffset(54, 23), Size = UDim2.new(1, -60, 0, 14), BackgroundTransparency = 1, Font = FONT, TextSize = 11, TextColor3 = Color3.fromRGB(170, 170, 185), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" }, card)
	c.bg = New("Frame", { Position = UDim2.fromOffset(54, 41), Size = UDim2.new(1, -62, 0, 3), BackgroundColor3 = Color3.fromRGB(44, 44, 58), BorderSizePixel = 0 }, card)
	c.fill = New("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, c.bg)
	New("UICorner", { CornerRadius = UDim.new(1, 0) }, c.bg)
	New("UICorner", { CornerRadius = UDim.new(1, 0) }, c.fill)
	ui.TH.card = c
end
function ui.TH.Destroy()
	if ui.TH.card then ui.TH.card.card:Destroy(); ui.TH.card = nil end
end
Module{ Name = "TargetHUD", Category = "Render", Desc = "Shows a small info card with a picture, name, health, distance and speed for the one player your cursor is closest to.",
	Settings = {
		Slider("Cursor Range", 40, 600, 10, 160, "How close, in pixels, your cursor has to be to a player for their info card to show."),
		Slider("Max Distance", 100, 5000, 50, 1500, D_DIST),
		Toggle("Show Name", true, "Shows the player's @username next to their display name."),
		Toggle("Show Health", true, "Shows their health and a health bar."),
		Toggle("Show Distance", true, "Shows how far away they are, in studs."),
		Toggle("Show Speed", true, "Shows how fast they are moving, in studs per second."),
		Toggle("Team Check", false, D_TEAM),
	},
	OnEnable = function(m) ui.TH.Build() end,
	OnDisable = function(m) ui.TH.Destroy() end,
	OnRender = function(m)
		local c = ui.TH.card
		if not c then return end
		local V = m.Values
		local mp = UIS:GetMouseLocation()
		if ui.Phone and ui.TouchPos then mp = ui.TouchPos end
		local me = Root()
		local best, bn, bx = nil, V["Cursor Range"] + 1, nil
		for _, p in ipairs(Players:GetPlayers()) do
			local ch = p ~= LP and p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 and not (V["Team Check"] and ui.SameTeam(p)) then
				local dist = me and (root.Position - me.Position).Magnitude or 0
				if dist <= V["Max Distance"] then
					local x1, y1, x2, y2 = Project(root, ch)
					if x1 then
						local near = (mp.X >= x1 and mp.X <= x2 and mp.Y >= y1 and mp.Y <= y2) and 0 or (Vector2.new((x1 + x2) / 2, (y1 + y2) / 2) - mp).Magnitude
						if near < bn then best, bn, bx = p, near, { x1, y1, x2, y2, root, hum, dist } end
					end
				end
			end
		end
		if not best then c.card.Visible = false return end
		local x1, y1, x2, y2, root, hum, dist = table.unpack(bx)
		local col = Accent(0)
		if c.uid ~= best.UserId then
			c.uid = best.UserId
			c.img.Image = "rbxthumb://type=AvatarHeadShot&id=" .. best.UserId .. "&w=150&h=150"
		end
		c.name.Text = best.DisplayName .. ((V["Show Name"] and best.DisplayName ~= best.Name) and ("  <font color=\"rgb(150,150,165)\" size=\"11\">@" .. best.Name .. "</font>") or "")
		local parts = {}
		if V["Show Health"] then parts[#parts + 1] = "HP " .. math.floor(hum.Health) end
		if V["Show Distance"] then parts[#parts + 1] = math.floor(dist) .. " studs" end
		if V["Show Speed"] then parts[#parts + 1] = math.floor(root.AssemblyLinearVelocity.Magnitude + 0.5) .. " st/s" end
		c.stats.Text = table.concat(parts, "  -  ")
		c.bg.Visible = V["Show Health"]
		local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		c.fill.Size = UDim2.fromScale(frac, 1)
		c.fill.BackgroundColor3 = Color3.fromHSV(frac * 0.33, 0.8, 1)
		c.stroke.Color = col
		local vp = ui.Gui.AbsoluteSize
		local cw, ch2 = 188, 52
		local px, py = mp.X + 18, mp.Y + 18
		if px + cw > vp.X - 4 then px = mp.X - cw - 14 end
		if py + ch2 > vp.Y - 4 then py = mp.Y - ch2 - 14 end
		c.card.Position = UDim2.fromOffset(math.clamp(px, 4, math.max(4, vp.X - cw - 4)), math.clamp(py, 4, math.max(4, vp.Y - ch2 - 4)))
		c.card.Visible = true
	end }

local function UpdateESP()
	if not (ESP.Enabled or Names.Enabled or Tracers.Enabled) then
		-- everything is hidden once when the last of the three turns off, not again every frame
		if not ui._espIdle then
			ui._espIdle = true
			for _, d in pairs(Draw) do HideDraw(d) end
		end
		return
	end
	ui._espIdle = false
	local vp = Camera.ViewportSize
	local me = Root()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			local d = GetDraw(p)
			local ch = p.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if hum and root and hum.Health > 0 then
				local okE = ESP.Enabled and Pass(ESP, p, root)
				local okN = Names.Enabled and Pass(Names, p, root)
				local okT = Tracers.Enabled and Pass(Tracers, p, root)
				local x1, y1, x2, y2
				if okE or okN then x1, y1, x2, y2 = Project(root, ch) end
				if okE and x1 then
					d.Box.Visible = true
					d.Box.Position = UDim2.fromOffset(x1, y1)
					d.Box.Size = UDim2.fromOffset(x2 - x1, y2 - y1)
					d.Stroke.Color = ColorFor(p, ESP.Values.Color)
					if ESP.Values["Health Bar"] then
						local f = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
						d.HBg.Visible = true
						d.HBg.Position = UDim2.fromOffset(x1 - 6, y1)
						d.HBg.Size = UDim2.fromOffset(3, y2 - y1)
						d.HFill.Size = UDim2.fromScale(1, f)
						d.HFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(70, 255, 100), f)
					else d.HBg.Visible = false end
				else d.Box.Visible, d.HBg.Visible = false, false end
				if okN and x1 then
					local dist = me and (root.Position - me.Position).Magnitude or 0
					local txt = p.DisplayName
					if Names.Values["Show Distance"] then txt ..= (" [%dm]"):format(dist) end
					if Names.Values["Show Health"] then txt ..= (" %dhp"):format(hum.Health) end
					d.Label.Visible = true
					d.Label.Text = txt
					d.Label.TextColor3 = ColorFor(p, Names.Values.Color)
					d.Label.Position = UDim2.fromOffset((x1 + x2) / 2, y1 - 2)
				else d.Label.Visible = false end
				if okT then
					local v = Camera:WorldToViewportPoint((ui.CharBounds(ch, root)))
					if v.Z > 0 then
						local o = Tracers.Values.Origin
						local origin = o == "Bottom" and Vector2.new(vp.X / 2, vp.Y) or o == "Center" and vp / 2 or UIS:GetMouseLocation()
						d.Tracer.BackgroundColor3 = ColorFor(p, Tracers.Values.Color)
						SetLine(d.Tracer, origin, Vector2.new(v.X, v.Y), Tracers.Values.Thickness)
					else d.Tracer.Visible = false end
				else d.Tracer.Visible = false end
			else HideDraw(d) end
		end
	end
end

----------------------------------------------------------------------
-- notifications (bottom right)
----------------------------------------------------------------------
do
local NotifHolder = New("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(240, 320), BackgroundTransparency = 1, ZIndex = 50 }, Gui)
New("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, NotifHolder)
local notifCount = 0
-- a quick ease-in for things that appear
function ui.Pop(f)
	local sc = f:FindFirstChild("ZPop") or New("UIScale", { Name = "ZPop" }, f)
	sc.Scale = 0.94
	TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end
function ui.Notify(text, good)
	if not Notifs.Enabled then return end
	notifCount += 1
	local f = New("Frame", { Size = UDim2.fromOffset(230, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C_HEAD, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = notifCount }, NotifHolder)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, f)
	local edge = New("Frame", { Position = UDim2.fromOffset(3, 5), Size = UDim2.new(0, 3, 1, -10), BorderSizePixel = 0, BackgroundColor3 = good == false and Color3.fromRGB(255, 80, 90) or Accent() }, f)
	New("UICorner", { CornerRadius = UDim.new(1, 0) }, edge)
	-- long messages wrap onto more lines and the box grows taller to fit them
	local l = New("TextLabel", { Size = UDim2.new(1, -16, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1, Text = text, Font = FONT, TextSize = 13, TextColor3 = WHITE, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, f)
	New("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, l)
	l.TextTransparency = 1
	ui.Pop(f)
	TweenService:Create(f, TweenInfo.new(0.16), { BackgroundTransparency = 0.1 }):Play()
	TweenService:Create(l, TweenInfo.new(0.16), { TextTransparency = 0 }):Play()
	task.delay(Notifs.Values.Duration, function()
		if f.Parent then
			TweenService:Create(f, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			TweenService:Create(edge, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			task.wait(0.3)
			f:Destroy()
		end
	end)
end
end

----------------------------------------------------------------------
-- ArrayList (right side, starting at the top)
----------------------------------------------------------------------
local TopRight = New("Frame", { Name = "TopRight", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(300, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 1 }, Gui)
New("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, TopRight)
ui.TopRight = TopRight

local ListHolder = New("Frame", { Name = "ArrayList", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1 }, TopRight)
New("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, ListHolder)

local ListEntries = {}
function ui.Layout(force)
	if ui.Splashing then return end
	local now = os.clock()
	if not force and now - (ui._lt or 0) < 0.1 then return end
	ui._lt = now
	local G = ui.Gui
	local stack = {}
	-- RR has to exist before place() is defined - place() closes over it as an upvalue, and a local
	-- declared AFTER a function body is written is invisible to that function; it was reading a
	-- never-set global instead, so any non-Left corner hit a nil-arithmetic error here, got silently
	-- swallowed by the pcall this runs under, and left AnchorPoint changed with Position never touched
	local RR = ui.RightReserve or 0
	local function cur(c) return stack[c] or (c:find("Bottom") and 8 or 6) end
	local function place(f, c, mx)
		local left, bottom = c:find("Left") ~= nil, c:find("Bottom") ~= nil
		local y = cur(c)
		f.AnchorPoint = Vector2.new(left and 0 or 1, bottom and 1 or 0)
		f.Position = UDim2.new(left and 0 or 1, left and mx or -(mx + RR), bottom and 1 or 0, bottom and -y or y)
		return y
	end
	local wmh = G:FindFirstChild("WatermarkHolder")
	if wmh then wmh.Position = UDim2.new(1, -6 - RR, 0, 6) end
	local wm = wmh and wmh:FindFirstChild("Watermark")
	if wm and wm.Visible and wm.AbsoluteSize.Y > 0 then stack["Top Right"] = 6 + wm.AbsoluteSize.Y + 6 end
	local tg = G:FindFirstChild("ZenithTabGui")
	if tg and tg.Visible then stack["Top Left"] = tg.Position.Y.Offset + tg.AbsoluteSize.Y + 4 end
	local inf = G:FindFirstChild("Info")
	if inf and inf.Visible then
		local c = HUDm.Values["Info Position"] or "Bottom Left"
		local y = place(inf, c, 8)
		stack[c] = y + inf.AbsoluteSize.Y + 4
	end
	local pos = ui.ListPos or "Top Right"
	if pos == "Middle" then
		TopRight.AnchorPoint = Vector2.new(0, 0.5)
		TopRight.Position = UDim2.fromScale(0.6, 0.5)
	else
		place(TopRight, pos, 6)
	end
end
function ui.ApplyListPos()
	local pos = ArrayList.Values.Position or "Top Right"
	if pos == "Right Middle" or pos == "Left Middle" then pos = "Middle" end
	ui.ListPos = pos
	local left = pos == "Middle" or pos:find("Left") ~= nil
	ui.ListLeft = left
	local ha = left and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right
	TopRight:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = ha
	ListHolder:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = ha
	for _, e in pairs(ListEntries) do
		e.bar.AnchorPoint = Vector2.new(left and 0 or 1, 0)
		e.bar.Position = UDim2.fromScale(left and 0 or 1, 0)
		e.lbl.Position = UDim2.fromOffset(left and 2 or 0, 0)
	end
	pcall(ui.Layout, true)
	if ui.RebuildList then ui.RebuildList() end
end
Conn(RunService.Heartbeat, function() pcall(ui.Layout) end)
local TWEEN_IN = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_OUT = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local NoSuffix = { ClickTP = true, Zoom = true, Theme = true, GUI = true, Configs = true }
local function GetSuffix(m)
	for _, s in ipairs(m.Settings or {}) do
		if s.Suffix then return tostring(m.Values[s.Name]) end
	end
	if NoSuffix[m.Name] then return nil end
	for _, s in ipairs(m.Settings or {}) do
		if s.Type == "Mode" and (s.Name == "Mode" or s.Name == "Method" or s.Name == "Style") then return tostring(m.Values[s.Name]) end
	end
end

-- entry = clipped outer frame (animates its height) holding an inner frame (slides in from the right)
local function CreateEntry(w, rowH)
	local e = { idx = 1, w = w, h = rowH }
	e.outer = New("Frame", { Size = UDim2.fromOffset(w, 0), BackgroundTransparency = 1, ClipsDescendants = true, BorderSizePixel = 0 }, ListHolder)
	e.inner = New("Frame", { Size = UDim2.new(1, 0, 0, rowH), Position = UDim2.fromScale(ui.ListLeft and -1 or 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, e.outer)
	e.lbl = New("TextLabel", { BackgroundTransparency = 1, Font = FONT, RichText = true, TextXAlignment = Enum.TextXAlignment.Left }, e.inner)
	New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, e.lbl)
	e.bar = New("Frame", { AnchorPoint = Vector2.new(ui.ListLeft and 0 or 1, 0), Position = UDim2.fromScale(ui.ListLeft and 0 or 1, 0), Size = UDim2.new(0, 2, 1, 0), BorderSizePixel = 0 }, e.inner)
	AddPainter(e.lbl, function() e.lbl.TextColor3 = Accent(e.idx * 0.03) end)
	AddPainter(e.bar, function() e.bar.BackgroundColor3 = Accent(e.idx * 0.03) end)
	e.tw = TweenService:Create(e.outer, TWEEN_IN, { Size = UDim2.fromOffset(w, rowH) })
	e.tw.Completed:Connect(function() e.tw = nil end)
	e.tw:Play()
	TweenService:Create(e.inner, TWEEN_IN, { Position = UDim2.fromScale(0, 0) }):Play()
	return e
end

local function UpdateEntry(e, it, V, order, rowH)
	e.idx = order
	e.outer.LayoutOrder = order
	if e.w ~= it.w or e.h ~= rowH then
		e.w, e.h = it.w, rowH
		if e.tw then e.tw:Cancel(); e.tw = nil end
		e.outer.Size = UDim2.fromOffset(it.w, rowH)
		e.inner.Size = UDim2.new(1, 0, 0, rowH)
	end
	e.inner.BackgroundTransparency = V.Background and (1 - V.Opacity) or 1
	e.lbl.Size = UDim2.new(1, V["Side Bar"] and -2 or 0, 1, 0)
	e.lbl.Position = UDim2.fromOffset((ui.ListLeft and V["Side Bar"]) and 2 or 0, 0)
	e.lbl.TextSize = V["Text Size"]
	e.lbl.TextStrokeTransparency = V.Background and 1 or 0.6
	local txt = it.name
	if it.suffix then txt ..= " <font color=\"rgb(170,170,180)\">" .. it.suffix .. "</font>" end
	e.lbl.Text = txt
	e.bar.Visible = V["Side Bar"]
end

local function RemoveEntry(e)
	if e.tw then e.tw:Cancel(); e.tw = nil end
	TweenService:Create(e.inner, TWEEN_OUT, { Position = UDim2.fromScale(ui.ListLeft and -1 or 1, 0) }):Play()
	local t = TweenService:Create(e.outer, TWEEN_OUT, { Size = UDim2.fromOffset(e.w, 0) })
	t.Completed:Connect(function() e.outer:Destroy() end)
	t:Play()
end

local function RebuildArrayList()
	ListHolder.Visible = ArrayList.Enabled
	local V = ArrayList.Values
	local size = V["Text Size"]
	local rowH = size + 4
	local items, wanted = {}, {}
	for _, m in ipairs(Modules) do
		if m.Enabled and not m.Action and not m.Passive and m.Category ~= "Settings" then
			local suffix = V["Show Suffix"] and GetSuffix(m) or nil
			local plain = m.Name .. (suffix and (" " .. suffix) or "")
			local w = TextService:GetTextSize(plain, size, FONT, Vector2.new(1e4, 1e4)).X + 14 + (V["Side Bar"] and 2 or 0)
			table.insert(items, { m = m, name = m.Name, suffix = suffix, w = math.ceil(w) })
			wanted[m] = true
		end
	end
	if V.Sort == "Longest" then table.sort(items, function(a, b) return a.w > b.w end)
	elseif V.Sort == "Shortest" then table.sort(items, function(a, b) return a.w < b.w end)
	else table.sort(items, function(a, b) return a.name < b.name end) end

	for m, e in pairs(ListEntries) do
		if not wanted[m] then ListEntries[m] = nil; RemoveEntry(e) end
	end
	for i, it in ipairs(items) do
		local e = ListEntries[it.m]
		if not e then e = CreateEntry(it.w, rowH); ListEntries[it.m] = e end
		UpdateEntry(e, it, V, i, rowH)
	end
end
ui.RebuildList = RebuildArrayList
Safe(ui.ApplyListPos)

----------------------------------------------------------------------
-- menu root
----------------------------------------------------------------------
local Menu = New("Frame", { Name = "Menu", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 10 }, Gui)
ui.MenuFrame = Menu
local Dim = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, Menu)
-- every panel lives in this frame, which the mouse wheel slides up and down
ui.ScrollY, ui.ScrollTarget = 0, 0
ui.Scroller = New("Frame", { Name = "Scroller", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4 }, Menu)

-- gradient themes: panel underlines become a drifting gradient of the theme's colors
ui.Lines = {}
function ui.StyleLine(line, offset, header)
	local g = New("UIGradient", { Enabled = false }, line)
	table.insert(ui.Lines, g)
	local cur
	AddPainter(line, function()
		local st = Themes.G[ThemeName]
		if st then
			if cur ~= ThemeName then
				cur = ThemeName
				local n, kp = #st, {}
				for i, c in ipairs(st) do kp[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), c) end
				g.Color = ColorSequence.new(kp)
			end
			line.BackgroundColor3 = WHITE
		else
			line.BackgroundColor3 = Accent(offset)
		end
		g.Enabled = st ~= nil
	end)
end
-- gradient themes: the panel underlines slowly shimmer
function ui.AuroraStep()
	if not Themes.G[ThemeName] then return end
	local t = tick()
	for i, g in ipairs(ui.Lines) do g.Offset = Vector2.new(math.sin(t * 0.5 + i) * 0.3, 0) end
end
local Modal = New("TextButton", { Size = UDim2.new(), BackgroundTransparency = 1, Text = "", Modal = false }, Menu)

-- hover description bar
local DescLabel = New("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = C_HEAD, BackgroundTransparency = 0.1, BorderSizePixel = 0, Font = FONT, TextSize = 13, TextColor3 = C_LIGHT, TextWrapped = true, RichText = true, Text = "", Visible = false, ZIndex = 300 }, Menu)
New("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, DescLabel)
New("UISizeConstraint", { MaxSize = Vector2.new(560, 1e4) }, DescLabel)
do
local DescStroke = New("UIStroke", { Thickness = 1, Transparency = 0.3 }, DescLabel); Reg(DescStroke, "Color")
end
local function SetDesc(t) DescLabel.Text = t or ""; DescLabel.Visible = (t ~= nil and t ~= "") end

-- tooltip style follows the cursor; bottom bar style stays pinned
local function PlaceDesc()
	if ui.Phone or GuiSettings.Values["Description Style"] == "Bottom Bar" then
		DescLabel.AnchorPoint = Vector2.new(0.5, 1)
		DescLabel.Position = UDim2.new(0.5, 0, 1, -18)
		return
	end
	local mp, vp, sz = UIS:GetMouseLocation(), Gui.AbsoluteSize, DescLabel.AbsoluteSize
	local x = math.min(mp.X + 16, vp.X - sz.X - 6)
	local y = mp.Y + 22
	if y + sz.Y > vp.Y - 6 then y = mp.Y - sz.Y - 12 end
	DescLabel.AnchorPoint = Vector2.zero
	DescLabel.Position = UDim2.fromOffset(math.max(x, 6), math.max(y, 6))
end

do
local function Brief(str)
	if not str or str == "" then return "" end
	return str:match("^(.-%.)%s") or str
end
function ui.HoverText(title, desc)
	local d = Brief(desc)
	if d == "" then return "<b>" .. title .. "</b>" end
	return "<b>" .. title .. "</b>  -  " .. d
end
end

----------------------------------------------------------------------
-- hover system (checks the mouse against every target each frame,
-- so it can never get stuck like MouseEnter / MouseLeave can)
----------------------------------------------------------------------
local HoverTargets = {}
function ui.AddHover(inst, textFn, zref, cb)
	local t = { inst = inst, text = textFn, z = zref or inst, cb = cb, over = false, since = 0 }
	table.insert(HoverTargets, t)
	inst.MouseEnter:Connect(function() t.over = true; t.since = tick() end)
	inst.MouseLeave:Connect(function() t.over = false end)
end

local function Shown(inst)
	local o = inst
	while o and o ~= Gui do
		if o:IsA("GuiObject") and not o.Visible then return false end
		o = o.Parent
	end
	return o == Gui
end

local CurHover
local function SetHover(t)
	if CurHover == t then return end
	if CurHover and CurHover.cb then CurHover.cb(false) end
	CurHover = t
	if t then
		if t.cb then t.cb(true) end
		if GuiSettings.Values.Descriptions then SetDesc(t.text()) else SetDesc(nil) end
	else
		SetDesc(nil)
	end
end

local function InsideClip(inst)
	local o = inst.Parent
	while o and o ~= Gui do
		if o:IsA("GuiObject") and o.ClipsDescendants then return true end
		o = o.Parent
	end
	return false
end

-- the engine says the cursor is inside t, so its real Y lies between t's top and bottom;
-- every such sample narrows down how far the raw cursor reading is off
local function Calibrate(t)
	local inst = t.inst
	if InsideClip(inst) then return end
	local p, sz = inst.AbsolutePosition, inst.AbsoluteSize
	if sz.Y > 60 then return end
	local ry = UIS:GetMouseLocation().Y
	local lo, hi = ry - (p.Y + sz.Y), ry - p.Y
	if not ui.CalLo or lo > ui.CalHi + 3 or hi < ui.CalLo - 3 then
		ui.CalLo, ui.CalHi = lo, hi
	else
		ui.CalLo = math.max(ui.CalLo - 0.2, lo)
		ui.CalHi = math.min(ui.CalHi + 0.2, hi)
		if ui.CalLo > ui.CalHi then
			local mid = (ui.CalLo + ui.CalHi) / 2
			ui.CalLo, ui.CalHi = mid, mid
		end
	end
end

local function UpdateHover()
	if not ui.MenuOpen then
		-- with the menu closed this used to walk every hover target every frame; it now clears them once
		if ui._hovLive then
			ui._hovLive = false
			for _, t in ipairs(HoverTargets) do t.over = false end
			SetHover(nil)
		end
		return
	end
	ui._hovLive = true
	local best, bestZ
	for i = #HoverTargets, 1, -1 do
		local t = HoverTargets[i]
		if not t.inst.Parent then
			table.remove(HoverTargets, i)
		elseif t.over then
			if Shown(t.inst) then
				local z = t.z.ZIndex
				if not best or z > bestZ or (z == bestZ and t.since > best.since) then best, bestZ = t, z end
			else
				t.over = false
			end
		end
	end
	SetHover(best)
	if best then Calibrate(best) end
	if CurHover and GuiSettings.Values.Descriptions then
		local txt = CurHover.text()
		if DescLabel.Text ~= txt then DescLabel.Text = txt end
		DescLabel.Visible = true
		PlaceDesc()
	else
		DescLabel.Visible = false
	end
end

local Drag, PanelDrag, Listening
local ROWH, SETH, PANEL_W, HEADER_H, GAP = 26, 24, 190, 30, 12
if ui.Phone then ROWH, SETH, PANEL_W, HEADER_H = 32, 30, 210, 34 end

-- no right click on touch: a quick tap on a panel header (no dragging) folds the panel up or down
function ui.TapCollapse(header, content)
	header.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.Touch then return end
		local start, t0 = Vector2.new(i.Position.X, i.Position.Y), tick()
		local c
		c = i.Changed:Connect(function()
			if i.UserInputState == Enum.UserInputState.End or i.UserInputState == Enum.UserInputState.Cancel then
				c:Disconnect()
				local moved = (Vector2.new(i.Position.X, i.Position.Y) - start).Magnitude
				if moved < 8 and tick() - t0 < 0.35 then content.Visible = not content.Visible end
			end
		end)
	end)
end

-- a panel's list of modules; on a phone it scrolls once it would be taller than the screen
function ui.MakeContent(panel)
	if not ui.Phone then
		local c = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2 }, panel)
		New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, c)
		return c
	end
	local c = New("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, panel)
	local lay = New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, c)
	local function fit()
		local maxH = math.max(120, ui.Gui.AbsoluteSize.Y * 0.7 - HEADER_H)
		c.Size = UDim2.new(1, 0, 0, math.min(lay.AbsoluteContentSize.Y, maxH))
	end
	lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	fit()
	return c
end

local function changed(m, name)
	if m.OnChanged then Safe(m.OnChanged, m, name) end
	ui.RebuildList()
end

----------------------------------------------------------------------
-- color picker (one shared popup used by every Color setting)
----------------------------------------------------------------------
local PK_W, PK_H, WR = 176, 236, 60
local Picker = New("Frame", { Name = "Picker", Size = UDim2.fromOffset(PK_W, PK_H), BackgroundColor3 = C_HEAD, BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 250 }, Menu)
do
local pkStroke = New("UIStroke", { Thickness = 1.5 }, Picker); Reg(pkStroke, "Color")
end
local pkTitle = New("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -40, 0, 18), BackgroundTransparency = 1, Font = FONT_B, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, Picker)
local pkClose = New("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(20, 18), BackgroundTransparency = 1, Font = FONT_B, TextSize = 14, TextColor3 = C_DIM, Text = "x" }, Picker)

local Wheel = New("Frame", { Position = UDim2.fromOffset(PK_W / 2 - WR, 34), Size = UDim2.fromOffset(WR * 2, WR * 2), BackgroundTransparency = 1 }, Picker)
do
	local WL, N = WR + 4, 90
	for i = 0, N - 1 do
		local hue = i / N
		local ang = hue * 2 * math.pi
		local spoke = New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.cos(ang) * WL / 2, 0.5, math.sin(ang) * WL / 2),
			Size = UDim2.fromOffset(WL, 6), Rotation = hue * 360,
			BackgroundColor3 = WHITE, BorderSizePixel = 0,
		}, Wheel)
		New("UIGradient", { Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE),
			ColorSequenceKeypoint.new(WR / WL, Color3.fromHSV(hue, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(hue, 1, 1)),
		}) }, spoke)
	end
end
local WheelDark = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WR * 2, WR * 2), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, Wheel)
New("UICorner", { CornerRadius = UDim.new(0.5, 0) }, WheelDark)
do
local WheelRing = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WR * 2, WR * 2), BackgroundTransparency = 1, BorderSizePixel = 0 }, Wheel)
New("UICorner", { CornerRadius = UDim.new(0.5, 0) }, WheelRing)
New("UIStroke", { Thickness = 10, Color = C_HEAD, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, WheelRing)
end
local Marker = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BorderSizePixel = 0 }, Wheel)
New("UICorner", { CornerRadius = UDim.new(0.5, 0) }, Marker)
New("UIStroke", { Thickness = 2, Color = WHITE }, Marker)
local WheelHit = New("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, Wheel)

local Bar = New("Frame", { Position = UDim2.fromOffset(18, 34 + WR * 2 + 14), Size = UDim2.fromOffset(PK_W - 36, 14), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, Picker)
local BarGrad = New("UIGradient", { Color = ColorSequence.new(Color3.new(0, 0, 0), WHITE) }, Bar)
local Knob = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(4, 20), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, Bar)
New("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0) }, Knob)
local BarHit = New("TextButton", { Position = UDim2.fromOffset(12, 34 + WR * 2 + 8), Size = UDim2.fromOffset(PK_W - 24, 26), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, Picker)

local Preview = New("Frame", { Position = UDim2.fromOffset(18, PK_H - 34), Size = UDim2.fromOffset(40, 22), BorderSizePixel = 0 }, Picker)
New("UIStroke", { Thickness = 1, Color = Color3.fromRGB(80, 80, 98) }, Preview)
local RgbLabel = New("TextLabel", { Position = UDim2.fromOffset(66, PK_H - 34), Size = UDim2.new(1, -74, 0, 22), BackgroundTransparency = 1, Font = FONT, TextSize = 12, TextColor3 = C_LIGHT, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, Picker)

local Pk = { m = nil, s = nil, h = 0, sat = 0, v = 1 }
local function PickerApply(fromUser)
	local col = Color3.fromHSV(Pk.h, Pk.sat, Pk.v)
	local ang = Pk.h * 2 * math.pi
	Marker.Position = UDim2.new(0.5, math.cos(ang) * Pk.sat * WR, 0.5, math.sin(ang) * Pk.sat * WR)
	Marker.BackgroundColor3 = col
	WheelDark.BackgroundTransparency = Pk.v
	BarGrad.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.fromHSV(Pk.h, Pk.sat, 1))
	Knob.Position = UDim2.fromScale(Pk.v, 0.5)
	Preview.BackgroundColor3 = col
	RgbLabel.Text = string.format("R %d   G %d   B %d", B255(col.R), B255(col.G), B255(col.B))
	if fromUser and Pk.m then
		Pk.m.Values[Pk.s.Name] = col
		Repaint(Pk.m)
		changed(Pk.m, Pk.s.Name)
	end
end

local function WheelFromMouse(x, y)
	local c = Wheel.AbsolutePosition + Wheel.AbsoluteSize / 2
	local dx, dy = x - c.X, y - c.Y
	if Pk.v < 0.05 then Pk.v = 1 end
	Pk.sat = math.min(math.sqrt(dx * dx + dy * dy) / (Wheel.AbsoluteSize.X / 2), 1)
	Pk.h = (math.atan2(dy, dx) / (2 * math.pi)) % 1
	PickerApply(true)
end
do
local function BarFromMouse(x)
	Pk.v = math.clamp((x - Bar.AbsolutePosition.X) / math.max(Bar.AbsoluteSize.X, 1), 0, 1)
	PickerApply(true)
end
WheelHit.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		Drag = WheelFromMouse
		local ml = ui.MousePos(i); WheelFromMouse(ml.X, ml.Y)
	end
end)
BarHit.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		Drag = function(x) BarFromMouse(x) end
		BarFromMouse(ui.MousePos(i).X)
	end
end)
end

local function ClosePicker() Picker.Visible = false; Pk.m, Pk.s = nil, nil end
pkClose.MouseButton1Click:Connect(ClosePicker)

function ui.OpenPicker(m, s, row)
	if Picker.Visible and Pk.m == m and Pk.s == s then ClosePicker() return end
	Pk.m, Pk.s = m, s
	Pk.h, Pk.sat, Pk.v = m.Values[s.Name]:ToHSV()
	pkTitle.Text = m.Name .. ": " .. s.Name
	local rp, rs = row.AbsolutePosition, row.AbsoluteSize
	local vp = Camera.ViewportSize
	local org = Menu.AbsolutePosition
	local x = rp.X - org.X + rs.X + 8
	if x + PK_W > vp.X then x = rp.X - org.X - PK_W - 8 end
	local y = math.clamp(rp.Y - org.Y - 20, 10, math.max(vp.Y - PK_H - 10, 10))
	Picker.Position = UDim2.fromOffset(math.max(x, 4), y)
	Picker.Visible = true
	PickerApply(false)
end

do
local function pickerText() return ui.HoverText("Color wheel", "Click or drag to pick a color. The bar sets brightness.") end
for _, o in ipairs({ Picker, WheelHit, BarHit, pkClose }) do ui.AddHover(o, pickerText, Picker) end
end

----------------------------------------------------------------------
-- setting rows
----------------------------------------------------------------------
local function SettingButton(parent, order)
	return New("TextButton", { Size = UDim2.new(1, 0, 0, SETH), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = order }, parent)
end
local function SettingLabel(row, text)
	return New("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.6, 0, 1, 0), BackgroundTransparency = 1, Text = text, Font = FONT, TextSize = 12, TextColor3 = C_LIGHT, TextXAlignment = Enum.TextXAlignment.Left }, row)
end
local function RightLabel(row)
	return New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.new(0.45, 0, 1, 0), BackgroundTransparency = 1, Font = FONT, TextSize = 12, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Right }, row)
end

local function SliderRow(m, s, parent, order)
	local row = SettingButton(parent, order)
	-- thin rounded track along the bottom with a knob, like Vape's sliders
	local track = New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -3), Size = UDim2.new(1, -20, 0, 3), BackgroundColor3 = Color3.fromRGB(44, 44, 58), BorderSizePixel = 0 }, row)
	New("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local fill = New("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, track)
	New("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	Reg(fill, "BackgroundColor3")
	local knob = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(9, 9), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, track)
	New("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local lbl = SettingLabel(row, s.Name)
	lbl.Position = UDim2.fromOffset(10, -3)
	-- the number is a text box: click it and type any value, even above the slider's maximum
	local valL = New("TextBox", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, -3), Size = UDim2.new(0.4, 0, 1, 0), BackgroundTransparency = 1, Font = FONT, TextSize = 12, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Right, ClearTextOnFocus = true, Text = "" }, row)
	valL.FocusLost:Connect(function()
		local v = tonumber(valL.Text)
		if v and v == v and math.abs(v) < 1e9 then
			m.Values[s.Name] = tonumber(string.format("%.4f", math.max(v, s.Min)))
			changed(m, s.Name)
		end
		ui.RefreshSliders()
	end)
	local function show()
		local v = m.Values[s.Name]
		local f = math.clamp((v - s.Min) / (ui.MaxOf(s) - s.Min), 0, 1)
		fill.Size = UDim2.fromScale(f, 1)
		knob.Position = UDim2.fromScale(f, 0.5)
		valL.Text = Fmt(v)
	end
	show()
	table.insert(ui.SliderRows, { row = row, show = show })
	local function setFromX(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local hi = ui.MaxOf(s)
		local v = s.Min + (hi - s.Min) * a
		v = s.Min + math.floor((v - s.Min) / s.Step + 0.5) * s.Step
		v = tonumber(string.format("%.4f", math.clamp(v, s.Min, hi)))
		m.Values[s.Name] = v
		show(); changed(m, s.Name)
	end
	row.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			Drag = function(x) setFromX(x) end
			setFromX(ui.MousePos(i).X)
		end
	end)
	return row
end

function ui.RefreshSliders()
	local list = ui.SliderRows
	for i = #list, 1, -1 do
		local r = list[i]
		if r.row.Parent then r.show() else table.remove(list, i) end
	end
end
function ui.OnHighChanged()
	for _, c in ipairs(ui.ClampSliders()) do
		local m = c[1]
		if m.OnChanged then Safe(m.OnChanged, m, c[2]) end
	end
	ui.RefreshSliders()
	ui.RebuildList()
end

local function ToggleRow(m, s, parent, order)
	local row = SettingButton(parent, order)
	SettingLabel(row, s.Name)
	-- a small switch: the knob slides and the track takes the theme color
	local track = New("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(26, 13), BorderSizePixel = 0 }, row)
	New("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local knob = New("Frame", { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(9, 9), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, track)
	New("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local last = m.Values[s.Name] and true or false
	local function spot(on) return UDim2.new(0, on and 15 or 2, 0.5, 0) end
	knob.Position = spot(last)
	local function paint()
		local on = m.Values[s.Name] and true or false
		track.BackgroundColor3 = on and Accent() or Color3.fromRGB(44, 44, 58)
		knob.BackgroundColor3 = on and WHITE or Color3.fromRGB(150, 150, 165)
		if on ~= last then
			last = on
			TweenService:Create(knob, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Position = spot(on) }):Play()
		end
	end
	paint()
	AddPainter(track, paint)
	row.MouseButton1Click:Connect(function() m.Values[s.Name] = not m.Values[s.Name]; paint(); changed(m, s.Name) end)
	return row
end

local function ModeRow(m, s, parent, order)
	local function opts() return type(s.Options) == "function" and s.Options() or s.Options end
	if type(s.Options) == "function" then
		local o = opts()
		if not table.find(o, m.Values[s.Name]) then m.Values[s.Name] = o[1] end
	end
	local row = SettingButton(parent, order)
	SettingLabel(row, s.Name)
	local valL = RightLabel(row)
	Reg(valL, "TextColor3")
	local function refresh() valL.Text = tostring(m.Values[s.Name]) end
	refresh()
	AddPainter(valL, refresh)
	local function step(dir)
		local o = opts()
		local idx = table.find(o, m.Values[s.Name]) or 0
		idx = ((idx - 1 + dir) % #o) + 1
		m.Values[s.Name] = o[idx]
		refresh(); changed(m, s.Name)
	end
	row.MouseButton1Click:Connect(function() step(1) end)
	row.MouseButton2Click:Connect(function() step(-1) end)
	return row
end

local function ColorRow(m, s, parent, order)
	local row = SettingButton(parent, order)
	SettingLabel(row, s.Name)
	local sw = New("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(30, 12), BorderSizePixel = 0 }, row)
	New("UIStroke", { Color = Color3.fromRGB(90, 90, 108), Thickness = 1 }, sw)
	AddPainter(sw, function() sw.BackgroundColor3 = m.Values[s.Name] end, m)
	row.MouseButton1Click:Connect(function() ui.OpenPicker(m, s, row) end)
	return row
end

local function ButtonRow(m, s, parent, order)
	local row = SettingButton(parent, order)
	SettingLabel(row, s.Name)
	local r = RightLabel(row)
	r.Text = "click"
	Reg(r, "TextColor3")
	row.MouseButton1Click:Connect(function() Safe(s.Fn, m) end)
	return row
end

function ui.TextRow(m, s, parent, order)
	local row = SettingButton(parent, order)
	SettingLabel(row, s.Name)
	local box = New("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.5, 0, 1, -6), BackgroundColor3 = C_HEAD, BorderSizePixel = 0, ClearTextOnFocus = false, Font = FONT, TextSize = 12, TextColor3 = WHITE, PlaceholderText = s.Placeholder or "type here", PlaceholderColor3 = C_DIM, Text = tostring(m.Values[s.Name] or ""), TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true }, row)
	New("UICorner", { CornerRadius = UDim.new(0, 4) }, box)
	New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, box)
	box.FocusLost:Connect(function() m.Values[s.Name] = box.Text; changed(m, s.Name) end)
	return row
end

local function BindRow(m, parent, order)
	local row = SettingButton(parent, order)
	SettingLabel(row, "Bind")
	local valL = RightLabel(row)
	AddPainter(valL, function()
		valL.TextColor3 = C_DIM
		valL.Text = m.Bind and ("[" .. m.Bind.Name .. "]") or "[NONE]"
	end, m)
	row.MouseButton1Click:Connect(function()
		if Listening then Repaint(Listening.m) end
		Listening = { m = m }
		valL.Text = "..."
		valL.TextColor3 = Accent()
	end)
	return row
end

-- key setting: looks and works like the Bind row. Click it, press a key, done (Backspace cancels)
function ui.KeyRow(m, s, parent, order)
	local row = SettingButton(parent, order)
	SettingLabel(row, s.Name)
	local valL = RightLabel(row)
	local function refresh() valL.TextColor3 = C_DIM; valL.Text = "[" .. tostring(m.Values[s.Name]) .. "]" end
	refresh()
	AddPainter(valL, refresh)
	row.MouseButton1Click:Connect(function()
		if ui.KeyCancel then ui.KeyCancel() end
		if Listening then Repaint(Listening.m); Listening = nil end
		valL.Text = "..."
		valL.TextColor3 = Accent()
		ui.KeyCancel = function() ui.KeyCapture, ui.KeyCancel = nil, nil; refresh() end
		ui.KeyCapture = function(key)
			ui.KeyCancel = nil
			if key ~= Enum.KeyCode.Backspace and key ~= Enum.KeyCode.Unknown then
				m.Values[s.Name] = key.Name
				changed(m, s.Name)
			end
			refresh()
		end
	end)
	return row
end
function ui.HeaderRow(m, s, parent, order)
	local row = New("Frame", { Size = UDim2.new(1, 0, 0, SETH), BackgroundTransparency = 1, LayoutOrder = order }, parent)
	New("TextLabel", { Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 1, -5), BackgroundTransparency = 1, Font = FONT_B, TextSize = 10, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(s.Name) }, row)
	New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -1), Size = UDim2.new(1, -20, 0, 1), BackgroundColor3 = Color3.fromRGB(58, 58, 76), BorderSizePixel = 0 }, row)
	return row
end

----------------------------------------------------------------------
-- module row (used in panels and in search results)
----------------------------------------------------------------------
local function BindModeRow(m, parent, order)
	local row = SettingButton(parent, order)
	SettingLabel(row, "Bind Mode")
	local valL = RightLabel(row)
	Reg(valL, "TextColor3")
	local function refresh() valL.Text = m.BindMode end
	refresh()
	local function flip() m.BindMode = (m.BindMode == "Hold") and "Toggle" or "Hold"; refresh() end
	row.MouseButton1Click:Connect(flip)
	row.MouseButton2Click:Connect(flip)
	return row
end

local function BuildModuleRow(m, parent, showCat, idx, zref)
	local holder = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = idx or 0 }, parent)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, holder)
	if m.Custom and zref ~= ui.WinRes then
		m._rows = m._rows or {}
		table.insert(m._rows, holder)
	end

	local btn = New("TextButton", { Size = UDim2.new(1, 0, 0, ROWH), BackgroundColor3 = C_ROW, BackgroundTransparency = 0.05, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = 1 }, holder)
	local nameL = New("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.6, 0, 1, 0), BackgroundTransparency = 1, Text = m.Name, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left }, btn)
	New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 0), Size = UDim2.new(0.4, 0, 1, 0), BackgroundTransparency = 1, Text = showCat and m.Category or "", Font = FONT, TextSize = 11, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Right }, btn)
	local ind = New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(12, ROWH), BackgroundTransparency = 1, Font = FONT_B, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center }, btn)

	-- fixed height + clipping so the settings can be tweened open and closed
	local setFrame = New("Frame", { Size = UDim2.new(1, 0, 0, 0), ClipsDescendants = true, BackgroundColor3 = C_SET, BackgroundTransparency = 0.05, BorderSizePixel = 0, Visible = false, LayoutOrder = 2 }, holder)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, setFrame)

	local expanded, hover = false, false
	local function paint()
		if m.Enabled then
			btn.BackgroundColor3 = Accent((idx or 0) * 0.05):Lerp(Color3.new(0, 0, 0), 0.25)
			btn.BackgroundTransparency = 0
		else
			btn.BackgroundColor3 = hover and C_ROWHOV or C_ROW
			btn.BackgroundTransparency = 0.05
		end
		nameL.TextColor3 = (m.Enabled or hover) and WHITE or C_LIGHT
		ind.Text = expanded and "-" or "+"
		ind.TextColor3 = m.Enabled and WHITE or C_DIM
	end
	AddPainter(btn, paint, m)

	-- the settings rows are only built the first time a module is expanded (hundreds of widgets less at startup)
	local nRows = #(m.Settings or {})
	if not m.Passive then nRows += m.Action and 1 or 2 end
	local fullH = nRows * SETH
	for _, s in ipairs(m.Settings or {}) do
		-- a list that depends on the game must be settled now, not when the row is first drawn
		if s.Type == "Mode" and type(s.Options) == "function" then
			local o = s.Options()
			if not table.find(o, m.Values[s.Name]) then m.Values[s.Name] = o[1] end
		end
	end
	local built = false
	local function buildSettings()
		if built then return end
		built = true
		local rows = 0
		for _, s in ipairs(m.Settings or {}) do
			rows += 1
			local row
			if s.Type == "Slider" then row = SliderRow(m, s, setFrame, rows)
			elseif s.Type == "Mode" then row = ModeRow(m, s, setFrame, rows)
			elseif s.Type == "Color" then row = ColorRow(m, s, setFrame, rows)
			elseif s.Type == "Button" then row = ButtonRow(m, s, setFrame, rows)
			elseif s.Type == "Text" then row = ui.TextRow(m, s, setFrame, rows)
			elseif s.Type == "Key" then row = ui.KeyRow(m, s, setFrame, rows)
			elseif s.Type == "Header" then row = ui.HeaderRow(m, s, setFrame, rows)
			else row = ToggleRow(m, s, setFrame, rows) end
			if s.Type ~= "Header" then ui.AddHover(row, function() return ui.HoverText(m.Name .. ": " .. s.Name, s.Desc) end, zref) end
		end
		if not m.Passive then
			rows += 1
			local row = BindRow(m, setFrame, rows)
			ui.AddHover(row, function()
				return ui.HoverText(m.Name .. ": Bind", "Sets a key that " .. (m.Action and "runs" or "toggles") .. " this module.")
			end, zref)
			if not m.Action then
				rows += 1
				local mrow = BindModeRow(m, setFrame, rows)
				ui.AddHover(mrow, function()
					return ui.HoverText(m.Name .. ": Bind Mode", "Toggle switches it on and off with the key, Hold keeps it on only while the key is down.")
				end, zref)
			end
		end
	end

	ui.AddHover(btn, function() return ui.HoverText(m.Name, m.Desc) end, zref, function(on) hover = on; paint() end)

	local expTween
	local function toggleExpand()
		expanded = not expanded
		if expTween then expTween:Cancel() end
		if expanded then
			buildSettings()
			setFrame.Visible = true
			expTween = TweenService:Create(setFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 0, fullH) })
		else
			if Pk.m == m then ClosePicker() end
			local t = TweenService:Create(setFrame, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.new(1, 0, 0, 0) })
			t.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed and not expanded then setFrame.Visible = false end
			end)
			expTween = t
		end
		expTween:Play()
		paint()
	end
	btn.MouseButton1Click:Connect(function()
		if m._longPressed then m._longPressed = false return end
		if m.Passive then toggleExpand() else ToggleModule(m) end
	end)
	btn.MouseButton2Click:Connect(toggleExpand)
	-- touch has no right click: press and hold a module to open its settings
	btn.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.Touch then return end
		local start = Vector2.new(i.Position.X, i.Position.Y)
		task.delay(0.45, function()
			if i.UserInputState == Enum.UserInputState.End or i.UserInputState == Enum.UserInputState.Cancel then return end
			if (Vector2.new(i.Position.X, i.Position.Y) - start).Magnitude > 10 then return end
			m._longPressed = true
			toggleExpand()
		end)
	end)
	return holder
end

----------------------------------------------------------------------
-- panels
----------------------------------------------------------------------
local PanelFrames, PanelContents, PanelOrder = {}, {}, {}
ui.CountLabels, ui.HubBtns, ui.WinBtns = {}, {}, {}
function ui.CountLabel(cat, label)
	if not label then return end
	ui.CountLabels[cat] = ui.CountLabels[cat] or {}
	table.insert(ui.CountLabels[cat], label)
end
local function Raise(panel)
	local i = table.find(PanelOrder, panel); if i then table.remove(PanelOrder, i) end
	table.insert(PanelOrder, panel)
	for n, p in ipairs(PanelOrder) do p.ZIndex = 4 + n end
end

do
local function CreatePanel(cat, index)
	local panel = New("Frame", { Name = cat, Size = UDim2.fromOffset(PANEL_W, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, ui.Scroller)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, panel)
	local header = New("TextButton", { Size = UDim2.new(1, 0, 0, HEADER_H), BackgroundColor3 = C_HEAD, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = 1 }, panel)
	New("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -40, 1, -2), BackgroundTransparency = 1, Text = cat, Font = FONT_B, TextSize = 15, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, header)
	New("TextLabel", { Name = "Count", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.new(0, 24, 1, -2), BackgroundTransparency = 1, Text = tostring(#ByCat[cat]), Font = FONT, TextSize = 11, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Right }, header)
	ui.CountLabel(cat, panel:FindFirstChild("Count", true))
	local line = New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0 }, header)
	ui.StyleLine(line, index * 0.12, header)

	local content = ui.MakeContent(panel)
	for i, m in ipairs(ByCat[cat]) do BuildModuleRow(m, content, false, i, panel) end

	header.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			ClosePicker()
			ui.BeginDrag(panel, i)
			Raise(panel)
		end
	end)
	header.MouseButton2Click:Connect(function() content.Visible = not content.Visible end)
	ui.TapCollapse(header, content)
	ui.AddHover(header, function()
		return ui.HoverText(cat, CatDesc[cat])
	end, panel)

	PanelFrames[index], PanelContents[index] = panel, content
	table.insert(PanelOrder, panel)
end
ui.CreatePanel = CreatePanel
for i, cat in ipairs(Categories) do CreatePanel(cat, i) end
end

-- small icons for the Hub and Window rows, rasterised from shapes at runtime (no images to upload)
ui.IconShapes = {
	Combat = { { "k", 7.9, 8.1, 13.4, 2.6, 2.2 }, { "k", 4.7, 7.6, 8.7, 11.6, 1.8 }, { "k", 6.7, 9.6, 3.7, 12.6, 1.9 }, { "c", 2.9, 13.4, 1.4 } },
	Movement = { { "c", 10.4, 2.7, 1.8 }, { "k", 8.7, 5.3, 7.4, 9.3, 2.1 }, { "k", 7.4, 9.3, 10.4, 11.2, 1.9 }, { "k", 10.4, 11.2, 9.9, 14.3, 1.9 }, { "k", 7.4, 9.3, 5.2, 12.0, 1.9 }, { "k", 5.2, 12.0, 2.6, 12.4, 1.9 }, { "k", 8.5, 5.8, 11.6, 7.3, 1.6 }, { "k", 11.6, 7.3, 12.6, 5.4, 1.6 }, { "k", 8.3, 6.0, 5.6, 7.6, 1.6 }, { "k", 5.6, 7.6, 4.2, 5.6, 1.6 } },
	Player = { { "c", 8, 4.9, 2.8 }, { "k", 3.7, 12.3, 12.3, 12.3, 5.6 } },
	Render = { { "l", 8, 8, 4.55, 8.35, 6.85 }, { "c", 8, 8, 2.3 } },
	Utility = { { "k", 4.6, 11.4, 10.4, 5.6, 2.4 }, { "c", 3.9, 12.1, 1.6 }, { "c", 11.3, 4.7, 3.4 }, { "-k", 11.3, 4.7, 14.8, 1.2, 2.6 } },
	Settings = { { "r", 8, 8, 4.9, 2.2 }, { "k", 8.0, 3.4, 8.0, 1.5, 2.4 }, { "k", 11.25, 4.75, 12.6, 3.4, 2.4 }, { "k", 12.6, 8.0, 14.5, 8.0, 2.4 }, { "k", 11.25, 11.25, 12.6, 12.6, 2.4 }, { "k", 8.0, 12.6, 8.0, 14.5, 2.4 }, { "k", 4.75, 11.25, 3.4, 12.6, 2.4 }, { "k", 3.4, 8.0, 1.5, 8.0, 2.4 }, { "k", 4.75, 4.75, 3.4, 3.4, 2.4 } },
}
ui.IconImg, ui.IconEI = {}, {}
function ui.IconAlpha(kind, S, SUB)
	local shapes = ui.IconShapes[kind] or ui.IconShapes.Settings
	local N = 16 * S
	local function inside(sh, x, y)
		local t = sh[1]:gsub("^%-", "")
		if t == "c" then return (x - sh[2]) ^ 2 + (y - sh[3]) ^ 2 <= sh[4] ^ 2
		elseif t == "r" then local d = (x - sh[2]) ^ 2 + (y - sh[3]) ^ 2; return d >= sh[5] ^ 2 and d <= sh[4] ^ 2
		elseif t == "k" then
			local x1, y1, x2, y2, w = sh[2], sh[3], sh[4], sh[5], sh[6]
			local dx, dy = x2 - x1, y2 - y1
			local u = math.clamp(((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy), 0, 1)
			return (x - (x1 + u * dx)) ^ 2 + (y - (y1 + u * dy)) ^ 2 <= (w / 2) ^ 2
		else
			local cx, cy, d, R, R2 = sh[2], sh[3], sh[4], sh[5], sh[6]
			local a1, a2 = (x - cx) ^ 2 + (y - (cy + d)) ^ 2, (x - cx) ^ 2 + (y - (cy - d)) ^ 2
			return a1 <= R * R and a2 <= R * R and not (a1 <= R2 * R2 and a2 <= R2 * R2)
		end
	end
	local A = table.create(N * N, 0)
	for py = 0, N - 1 do
		for px = 0, N - 1 do
			local hit = 0
			for sy = 0, SUB - 1 do
				for sx = 0, SUB - 1 do
					local x, y = (px + (sx + 0.5) / SUB) / S, (py + (sy + 0.5) / SUB) / S
					local pos, neg = false, false
					for _, sh in ipairs(shapes) do
						if sh[1]:sub(1, 1) == "-" then
							if not neg and inside(sh, x, y) then neg = true end
						elseif not pos and inside(sh, x, y) then pos = true end
					end
					if pos and not neg then hit += 1 end
				end
			end
			A[py * N + px + 1] = hit / (SUB * SUB)
		end
	end
	return A, N
end
setmetatable(ui.IconShapes, { __index = function(t) return rawget(t, "Utility") end })
function ui.IconContent(kind)
	if ui.IconImg[kind] then return ui.IconImg[kind] end
	local A, N = ui.IconAlpha(kind, 3, 3)
	local buf = buffer.create(N * N * 4)
	for i = 1, N * N do
		local o = (i - 1) * 4
		buffer.writeu8(buf, o, 255); buffer.writeu8(buf, o + 1, 255); buffer.writeu8(buf, o + 2, 255)
		buffer.writeu8(buf, o + 3, math.floor(A[i] * 255 + 0.5))
	end
	local ei = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(N, N) })
	ei:WritePixelsBuffer(Vector2.zero, Vector2.new(N, N), buf)
	ui.IconEI[#ui.IconEI + 1] = ei
	ui.IconImg[kind] = Content.fromObject(ei)
	return ui.IconImg[kind]
end
-- turns an alpha grid into rows of 1px frames with partial transparency (used when the executor has no EditableImage)
function ui.PixelFrames(parent, A, W, H)
	local out = {}
	for y = 0, H - 1 do
		local x = 0
		while x < W do
			local q = math.floor(A[y * W + x + 1] * 8 + 0.5) / 8
			if q > 0 then
				local start = x
				while x + 1 < W and math.floor(A[y * W + x + 2] * 8 + 0.5) / 8 == q do x += 1 end
				out[#out + 1] = New("Frame", { Position = UDim2.fromOffset(start, y), Size = UDim2.fromOffset(x - start + 1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1 - q, BorderSizePixel = 0 }, parent)
			end
			x += 1
		end
	end
	return out
end
function ui.Icon(parent, kind, px, py)
	local ok, content = pcall(ui.IconContent, kind)
	if ok then
		local img = New("ImageLabel", { Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, BorderSizePixel = 0 }, parent)
		img.ImageContent = content
		return function(c) img.ImageColor3 = c end
	end
	local box = New("Frame", { Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1 }, parent)
	if not ui.IconPix then ui.IconPix = {} end
	local A, N = ui.IconPix[kind], 16
	if not A then A = ui.IconAlpha(kind, 1, 4); ui.IconPix[kind] = A end
	local frames = ui.PixelFrames(box, A, N, N)
	return function(c) for _, f in ipairs(frames) do f.BackgroundColor3 = c end end
end

-- the Hub is the only tab open at first; it opens and closes every other tab
local HubPanel, HubContent
local HubPaints = {}
local function HubRefresh() for _, f in ipairs(HubPaints) do f() end end

-- panels can never leave the screen: the whole width and the header always stay visible
function ui.ClampXY(x, y)
	local vp = Vector2.new(math.min(ui.Gui.AbsoluteSize.X, Camera.ViewportSize.X), math.min(ui.Gui.AbsoluteSize.Y, Camera.ViewportSize.Y))
	local top = -(ui.ScrollY or 0)
	local sc = GuiSettings.Values["UI Scale"] or 1
	return math.clamp(x, 0, math.max(vp.X - PANEL_W * sc, 0)), math.clamp(y, top, math.max(vp.Y - HEADER_H * sc + top, top))
end
local function ClampPanel(p)
	local x, y = ui.ClampXY(p.Position.X.Offset, p.Position.Y.Offset)
	p.Position = UDim2.fromOffset(x, y)
end
function ui.ClampPanels()
	if HubPanel then ClampPanel(HubPanel) end
	for _, p in ipairs(PanelFrames) do ClampPanel(p) end
end

do
local function SetTab(index, open)
	local panel = PanelFrames[index]
	if not panel or panel.Visible == open then return end
	if open then
		ClampPanel(panel)
		panel.Visible = true
		Raise(panel)
		local pos = panel.Position
		panel.Position = pos + UDim2.fromOffset(0, 12)
		TweenService:Create(panel, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos }):Play()
	else
		if Pk.m and Pk.m.Category == Categories[index] then ClosePicker() end
		panel.Visible = false
	end
	HubRefresh()
end
ui.SetTab = SetTab

do
	local panel = New("Frame", { Name = "Hub", Size = UDim2.fromOffset(PANEL_W, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0 }, ui.Scroller)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, panel)
	local header = New("TextButton", { Size = UDim2.new(1, 0, 0, HEADER_H), BackgroundColor3 = C_HEAD, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = 1 }, panel)
	New("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -60, 1, -2), BackgroundTransparency = 1, Text = "Hub", Font = FONT_B, TextSize = 15, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, header)
	New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.new(0, 44, 1, -2), BackgroundTransparency = 1, Text = VERSION, Font = FONT, TextSize = 11, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Right }, header)
	local line = New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0 }, header)
	ui.StyleLine(line, 0, header)

	local content = ui.MakeContent(panel)

	local function Row(order, text)
		local btn = New("TextButton", { Size = UDim2.new(1, 0, 0, ROWH), BackgroundColor3 = C_ROW, BackgroundTransparency = 0.05, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = order }, content)
		local nameL = New("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.6, 0, 1, 0), BackgroundTransparency = 1, Text = text, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left }, btn)
		return btn, nameL
	end

	local function HubCat(i, cat)
		local btn, nameL = Row(i, cat)
		ui.HubBtns[cat] = btn
		nameL.Position = UDim2.fromOffset(34, 0)
		local setIcon = ui.Icon(btn, cat, 10, math.floor((ROWH - 16) / 2))
		ui.CountLabel(cat, New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0.3, 0, 1, 0), BackgroundTransparency = 1, Text = tostring(#ByCat[cat]), Font = FONT, TextSize = 11, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Right }, btn))
		local hover = false
		local function paint()
			local open = PanelFrames[i].Visible
			if open then
				btn.BackgroundColor3 = Accent(i * 0.12):Lerp(Color3.new(0, 0, 0), 0.25)
				btn.BackgroundTransparency = 0
			else
				btn.BackgroundColor3 = hover and C_ROWHOV or C_ROW
				btn.BackgroundTransparency = 0.05
			end
			nameL.TextColor3 = (open or hover) and WHITE or C_LIGHT
			setIcon(nameL.TextColor3)
		end
		AddPainter(btn, paint)
		table.insert(HubPaints, paint)
		btn.MouseButton1Click:Connect(function() SetTab(i, not PanelFrames[i].Visible) end)
		ui.AddHover(btn, function() return ui.HoverText(cat, CatDesc[cat]) end, panel, function(on) hover = on; paint() end)
	end
	ui.HubCat = HubCat
	for i, cat in ipairs(Categories) do HubCat(i, cat) end

	local function ActionRow(order, text, desc, fn)
		local btn, nameL = Row(order, text)
		nameL.TextColor3 = C_DIM
		btn.MouseButton1Click:Connect(fn)
		ui.AddHover(btn, function() return ui.HoverText(text, desc) end, panel, function(on)
			btn.BackgroundColor3 = on and C_ROWHOV or C_ROW
			nameL.TextColor3 = on and WHITE or C_DIM
		end)
	end
	ActionRow(1000, "Open All", "Opens every tab.", function() for i, c in ipairs(Categories) do if #ByCat[c] > 0 then SetTab(i, true) end end end)
	ActionRow(1001, "Close All", "Closes every tab and leaves only the Hub.", function() for i = 1, #Categories do SetTab(i, false) end end)

	header.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			ClosePicker()
			ui.BeginDrag(panel, i)
			Raise(panel)
		end
	end)
	header.MouseButton2Click:Connect(function() content.Visible = not content.Visible end)
	ui.TapCollapse(header, content)
	ui.AddHover(header, function() return ui.HoverText("Hub", "Open and close the tabs you want to see.") end, panel)

	HubPanel, HubContent = panel, content
	table.insert(PanelOrder, panel)
end
end

function ui.ResetPanels()
	ClosePicker()
	ui.ScrollY, ui.ScrollTarget = 0, 0
	ui.Scroller.Position = UDim2.new()
	local vp = Camera.ViewportSize
	if vp.X < 400 then vp = Vector2.new(1280, 720) end
	local sc = GuiSettings.Values["UI Scale"] or 1
	local cols = #PanelFrames + 1
	local step = math.min((PANEL_W + GAP) * sc, (vp.X - 20 - PANEL_W * sc) / (cols - 1))
	local total = (cols - 1) * step + PANEL_W * sc
	local x0 = math.max(10, (vp.X - total) / 2)
	HubPanel.Position = UDim2.fromOffset(x0, 70)
	HubContent.Visible = true
	Raise(HubPanel)
	for i, p in ipairs(PanelFrames) do
		p.Position = UDim2.fromOffset(x0 + i * step, 70)
		PanelContents[i].Visible = true
		Raise(p)
	end
end
ui.ResetPanels()
HubRefresh()

----------------------------------------------------------------------
-- adding and removing custom modules while Zenith is running
----------------------------------------------------------------------
do
local CM = ui.CM
function CM.RefreshCats()
	for i, cat in ipairs(Categories) do
		local n = #ByCat[cat]
		for _, l in ipairs(ui.CountLabels[cat] or {}) do l.Text = tostring(n) end
		if ui.HubBtns[cat] then ui.HubBtns[cat].Visible = n > 0 end
		if ui.WinBtns[cat] then ui.WinBtns[cat].Visible = n > 0 end
		if n == 0 and PanelFrames[i] then PanelFrames[i].Visible = false end
	end
	HubRefresh()
	if ui.Win and ui.Win.Visible then
		local i = ui.WinCat or 1
		if #ByCat[Categories[i] or ""] == 0 then i = 1 end
		ui.WinSelect(i)
	end
	ui.RebuildList()
	Repaint()
end

local function attach(def)
	local i = table.find(Categories, def.Category)
	if not PanelFrames[i] then
		ui.CreatePanel(def.Category, i) -- builds rows for everything already in the category
		local p = PanelFrames[i]
		p.Position = HubPanel.Position + UDim2.fromOffset(PANEL_W + GAP, 40)
		ui.HubCat(i, def.Category)
		if ui.AddWinCat then ui.AddWinCat(i, def.Category) end
	elseif not def._rows or #def._rows == 0 then
		BuildModuleRow(def, PanelContents[i], false, table.find(ByCat[def.Category], def), PanelFrames[i])
	end
end

-- takes one file's modules out. the file itself stays unless delete is true
function CM.Unload(fileName, delete)
	local entry = CM.files[fileName]
	if entry then
		for _, def in ipairs(entry.defs) do
			SetEnabled(def, false, true)
			ClosePicker()
			for _, row in ipairs(def._rows or {}) do row:Destroy() end
			def._rows = {}
			local i = table.find(Modules, def); if i then table.remove(Modules, i) end
			local list = ByCat[def.Category]
			local j = table.find(list, def); if j then table.remove(list, j) end
		end
		CM.files[fileName] = nil
	end
	if delete and type(delfile) == "function" then pcall(delfile, CM.Path(fileName)) end
	CM.RefreshCats()
end

-- installs or updates. nothing is changed unless the new code is good. returns ok, message
function CM.Install(src, fileName)
	local pending, err = CM.Compile(src, fileName or "module")
	if not pending then return false, err end
	fileName = fileName or (pending[1].Name:gsub("[^%w _%-]", ""):sub(1, 40))
	if fileName == "" then fileName = "module" end
	err = CM.Check(pending, fileName)
	if err then return false, err end

	local was = {}
	for _, d in ipairs(CM.files[fileName] and CM.files[fileName].defs or {}) do
		was[d.Name] = { on = d.Enabled, values = d.Values, bind = d.Bind }
	end
	CM.Unload(fileName)
	local ok, defs = pcall(CM.Register, pending, fileName)
	if not ok then return false, tostring(defs) end
	for _, def in ipairs(defs) do
		local old = was[def.Name]
		if old then
			for _, s in ipairs(def.Settings) do
				local v = old.values[s.Name]
				if s.Name and v ~= nil and typeof(v) == typeof(def.Values[s.Name]) then def.Values[s.Name] = v end
			end
			def.Bind = old.bind or def.Bind
		end
		local good, e = pcall(attach, def)
		if not good then warn("[Zenith] " .. tostring(e)) end
		if old and old.on then SetEnabled(def, true, true) end
	end
	ui.ApplyScale()
	CM.RefreshCats()

	local saved = false
	if ui.CanFS then
		saved = pcall(function()
			ui.EnsureDir()
			if type(isfolder) == "function" and not isfolder(CM.Dir) then makefolder(CM.Dir) end
			writefile(CM.Path(fileName), src)
		end)
	end
	local names = {}
	for _, d in ipairs(defs) do names[#names + 1] = d.Name .. " (" .. d.Category .. ")" end
	return true, "Installed " .. table.concat(names, ", ") .. (saved and "" or " - this executor couldn't save it, so it lasts until you leave"), fileName
end
end


function ui.BuildConfig()
	local cfg = { version = VERSION, modules = {}, panels = {} }
	for _, m in ipairs(Modules) do
		if m.NoSave then continue end
		local e = { values = {}, bindMode = m.BindMode }
		if m.Bind then e.bind = m.Bind.Name end
		if not m.Action and not m.Passive then e.enabled = m.Enabled end
		for _, st in ipairs(m.Settings or {}) do e.values[st.Name] = ui.EncodeValue(m.Values[st.Name]) end
		cfg.modules[m.Name] = e
	end
	cfg.panels.Hub = { x = HubPanel.Position.X.Offset, y = HubPanel.Position.Y.Offset, collapsed = not HubContent.Visible }
	for i, cat in ipairs(Categories) do
		local p = PanelFrames[i]
		cfg.panels[cat] = { x = p.Position.X.Offset, y = p.Position.Y.Offset, open = p.Visible, collapsed = not PanelContents[i].Visible }
	end
	return cfg
end

function ui.SaveConfig()
	if not ui.CanFS then
		ui.Notify("Saving needs an executor with writefile and readfile", false)
		return
	end
	local ok, err = pcall(function()
		assert(ui.WriteFile(ui.ConfigFile, game:GetService("HttpService"):JSONEncode(ui.BuildConfig())))
	end)
	if ok then
		ui.Notify("Settings saved", true)
	else
		ui.Notify("Could not save settings", false)
		warn("[Zenith] " .. tostring(err))
	end
end

-- written right before a rejoin or teleport, so the next session picks up exactly where this one left off
function ui.SaveSession()
	if not ui.CanFS then return end
	pcall(function()
		local cfg = ui.BuildConfig()
		cfg.t = os.time()
		ui.WriteState({ session = cfg })
	end)
end

-- panel positions, which tabs are open and which are collapsed
function ui.ApplyLayout(cfg)
	local P = cfg.panels
	if type(P) ~= "table" then return end
	local function place(panel, e)
		if type(e) == "table" and type(e.x) == "number" and type(e.y) == "number" then
			panel.Position = UDim2.fromOffset(e.x, e.y)
		end
	end
	place(HubPanel, P.Hub)
	if type(P.Hub) == "table" then HubContent.Visible = P.Hub.collapsed ~= true end
	for i, cat in ipairs(Categories) do
		local e = P[cat]
		if type(e) == "table" then
			place(PanelFrames[i], e)
			if type(e.open) == "boolean" then PanelFrames[i].Visible = e.open end
			PanelContents[i].Visible = e.collapsed ~= true
		end
	end
	HubRefresh()
	ui.ClampPanels()
end


----------------------------------------------------------------------
-- game configs: names, add, save, load, delete
----------------------------------------------------------------------
-- shown name of a config; two games with the same title get their id added
function ui.GameLabel(g)
	local n = 0
	for _, o in ipairs(ui.Games) do if o.name == g.name then n += 1 end end
	return n > 1 and (g.name .. " [" .. g.id .. "]") or g.name
end
function ui.GameNames()
	local t = { "Default" }
	for _, g in ipairs(ui.Games) do table.insert(t, ui.GameLabel(g)) end
	return t
end
-- the selected game config, or nil when Default is selected
function ui.TargetGame()
	local v = ui.ConfigsMod.Values.Target
	for _, g in ipairs(ui.Games) do if ui.GameLabel(g) == v then return g end end
end
-- applies a whole config to the running client and refreshes everything on screen
function ui.CfgApply(cfg)
	ui.ApplyConfigValues(cfg)
	ui.ApplyConfigEnabled(cfg)
	ui.ApplyLayout(cfg)
	ui.OnHighChanged()
	ui.ApplyInterface()
	Repaint()
end
function ui.AddGameConfig()
	if not ui.CanFS then ui.Notify("Game configs need an executor with file functions", false) return end
	if ui.FindGame(ui.GameKey) then
		ui.Notify("This game already has a config. Select it and use Save Config", false)
		return
	end
	task.spawn(function()
		local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
		local name = ok and type(info) == "table" and type(info.Name) == "string" and info.Name or ("Game " .. ui.GameKey)
		if ui.FindGame(ui.GameKey) then return end
		local entry = { id = ui.GameKey, name = name, cfg = ui.BuildConfig() }
		table.insert(ui.Games, entry)
		if ui.WriteGames() then
			ui.ConfigsMod.Values.Target = ui.GameLabel(entry)
			Repaint()
			ui.Notify("Added config for " .. name .. ". Settings you save now go to it", true)
		else
			table.remove(ui.Games, #ui.Games)
			ui.Notify("Could not save the new config", false)
		end
	end)
end
function ui.SaveTarget()
	local g = ui.TargetGame()
	if not g then ui.SaveConfig() return end
	if not ui.CanFS then ui.Notify("Saving needs an executor with writefile and readfile", false) return end
	g.cfg = ui.BuildConfig()
	if ui.WriteGames() then ui.Notify("Saved to " .. g.name, true) else ui.Notify("Could not save the config", false) end
end
function ui.LoadTarget()
	local g = ui.TargetGame()
	local cfg = g and g.cfg or ui.ReadConfig()
	if not cfg then ui.Notify("Nothing saved there yet", false) return end
	ui.CfgApply(cfg)
	ui.Notify("Loaded " .. (g and g.name or "default settings"), true)
end
function ui.DeleteTarget()
	local g = ui.TargetGame()
	if not g then ui.Notify("The Default config can't be deleted", false) return end
	table.remove(ui.Games, table.find(ui.Games, g))
	ui.ConfigsMod.Values.Target = "Default"
	Repaint()
	if ui.WriteGames() then ui.Notify("Deleted " .. g.name, true) else ui.Notify("Could not update the config file", false) end
end

----------------------------------------------------------------------
-- search
----------------------------------------------------------------------
ui.SearchBar = nil
local SearchBar = New("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(340, 32), BackgroundColor3 = C_HEAD, BorderSizePixel = 0, ZIndex = 200 }, Menu)
ui.SearchBar = SearchBar
do
local sStroke = New("UIStroke", { Thickness = 1.5 }, SearchBar); Reg(sStroke, "Color")
end
do
local SearchBox = New("TextBox", { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), BackgroundTransparency = 1, PlaceholderText = "Search any module...  (Ctrl+F)", PlaceholderColor3 = C_DIM, Text = "", ClearTextOnFocus = false, Font = FONT, TextSize = 14, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, SearchBar)
local Results = New("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 50), Size = UDim2.fromOffset(340, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 200 }, Menu)
New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, Results)
local CurrentResults = {}
local function searchText() return ui.HoverText("Search", "Type to find any module from any tab.") end
ui.AddHover(SearchBar, searchText, SearchBar)
ui.AddHover(SearchBox, searchText, SearchBar)

local function RebuildSearch()
	for _, c in ipairs(Results:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	local q = SearchBox.Text:lower()
	CurrentResults = {}
	if q == "" then return end
	for _, m in ipairs(Modules) do
		if m.Name:lower():find(q, 1, true) or (m.Desc and m.Desc:lower():find(q, 1, true)) or m.Category:lower():find(q, 1, true) then
			table.insert(CurrentResults, m)
		end
	end
	table.sort(CurrentResults, function(a, b)
		local ap, bp = a.Name:lower():sub(1, #q) == q, b.Name:lower():sub(1, #q) == q
		if ap ~= bp then return ap end
		return a.Name < b.Name
	end)
	for i = 1, math.min(#CurrentResults, 8) do BuildModuleRow(CurrentResults[i], Results, true, i, Results) end
end
SearchBox:GetPropertyChangedSignal("Text"):Connect(RebuildSearch)
SearchBox.FocusLost:Connect(function(enter)
	if enter and CurrentResults[1] then ToggleModule(CurrentResults[1]) end
end)

----------------------------------------------------------------------
-- dragging (panels, HUD, sliders, color wheel)
----------------------------------------------------------------------
function ui.BeginDrag(frame, input, onEnd, clamp)
	PanelDrag = { panel = frame, start = Vector2.new(input.Position.X, input.Position.Y), pos = frame.Position, onEnd = onEnd, clamp = clamp }
end

Conn(UIS.InputChanged, function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
	if i.UserInputType == Enum.UserInputType.Touch then ui.TouchPos = Vector2.new(i.Position.X, i.Position.Y) end
	if Drag then
		local ml = ui.MousePos()
		Drag(ml.X, ml.Y)
	end
	if PanelDrag then
		local d = Vector2.new(i.Position.X, i.Position.Y) - PanelDrag.start
		local nx, ny = PanelDrag.pos.X.Offset + d.X, PanelDrag.pos.Y.Offset + d.Y
		nx, ny = ui.ClampXY(nx, ny)
		PanelDrag.panel.Position = UDim2.fromOffset(nx, ny)
	end
end)
-- how far the menu can scroll: until the lowest open panel's bottom edge is on screen
function ui.ScrollLimit()
	local bottom = 0
	local function chk(p) if p and p.Visible then bottom = math.max(bottom, p.Position.Y.Offset + p.AbsoluteSize.Y) end end
	chk(HubPanel)
	for _, p in ipairs(PanelFrames) do chk(p) end
	return math.max(0, bottom - ui.Gui.AbsoluteSize.Y + 40)
end
Conn(UIS.InputChanged, function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseWheel or not ui.MenuOpen or ui.Phone then return end
	if Typing() then return end
	if Picker.Visible then ClosePicker() end
	ui.ScrollTarget = math.clamp(ui.ScrollTarget + i.Position.Z * 70, -ui.ScrollLimit(), 0)
end)
function ui.ScrollStep(dt)
	if ui.MenuOpen then ui.ScrollTarget = math.clamp(ui.ScrollTarget, -ui.ScrollLimit(), 0) end
	if ui.ScrollY == ui.ScrollTarget then return end
	ui.ScrollY += (ui.ScrollTarget - ui.ScrollY) * math.min(1, dt * 14)
	if math.abs(ui.ScrollTarget - ui.ScrollY) < 0.5 then ui.ScrollY = ui.ScrollTarget end
	ui.Scroller.Position = UDim2.fromOffset(0, ui.ScrollY)
end
Conn(UIS.InputEnded, function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		if PanelDrag and PanelDrag.onEnd then Safe(PanelDrag.onEnd) end
		Drag, PanelDrag = nil, nil
	end
end)

----------------------------------------------------------------------
-- toggle callback, interface, open / close
----------------------------------------------------------------------
ui.OnToggle = function(m, silent)
	Repaint(m)
	RebuildArrayList()
	if not silent and Notifs.Values["Module Toggles"] and m.Category ~= "Settings" then
		ui.Notify(m.Name .. (m.Enabled and " enabled" or " disabled"), m.Enabled)
	end
end

local function MenuKey() return Enum.KeyCode[GuiSettings.Values["Menu Key"]] end

function ui.ApplyInterface()
	if ui.MenuOpen then
		TweenService:Create(Blur, TweenInfo.new(0.2), { Size = GuiSettings.Values["Background Blur"] and 14 or 0 }):Play()
		TweenService:Create(Dim, TweenInfo.new(0.2), { BackgroundTransparency = GuiSettings.Values["Background Dim"] and 0.6 or 1 }):Play()
	end
end

-- Window UI type: one box, categories on the left, the selected category's modules on the right
function ui.BuildWindow()
	local vp = Camera.ViewportSize
	if vp.X < 400 then vp = Vector2.new(1280, 720) end
	local W, H = math.min(700, vp.X - 20), math.min(460, vp.Y - 40)
	local SW = W < 520 and 118 or 160
	local win = New("Frame", { Name = "Window", Size = UDim2.fromOffset(W, H), Position = UDim2.fromOffset((vp.X - W) / 2, (vp.Y - H) / 2), BackgroundColor3 = Color3.fromRGB(18, 18, 25), BorderSizePixel = 0, Visible = false, ClipsDescendants = true, ZIndex = 5 }, Menu)
	New("UICorner", { CornerRadius = UDim.new(0, 10) }, win)
	local stroke = New("UIStroke", { Thickness = 1.5, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, win)
	AddPainter(stroke, function() stroke.Color = Accent(0.2) end)
	-- title bar
	local bar = New("TextButton", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 10) }, bar)
	New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.fromRGB(13, 13, 19), BorderSizePixel = 0 }, bar)
	local title = New("TextLabel", { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0, 90, 1, -2), BackgroundTransparency = 1, Text = "Zenith", Font = FONT_B, TextSize = 19, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, bar)
	ui.WinCrumb = New("TextLabel", { Position = UDim2.fromOffset(SW + 14, 0), Size = UDim2.new(1, -(SW + 214), 1, -2), BackgroundTransparency = 1, Text = "", Font = FONT, TextSize = 13, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, bar)
	local sb = New("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(170, 26), BackgroundColor3 = Color3.fromRGB(26, 26, 36), BorderSizePixel = 0, ClearTextOnFocus = false, Font = FONT, TextSize = 13, TextColor3 = WHITE, PlaceholderText = "Search modules...", PlaceholderColor3 = C_DIM, Text = "", TextXAlignment = Enum.TextXAlignment.Left }, bar)
	New("UICorner", { CornerRadius = UDim.new(0, 6) }, sb)
	New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, sb)
	sb:GetPropertyChangedSignal("Text"):Connect(function() ui.WinSearch(sb.Text) end)
	ui.WinSearchBox = sb
	local line = New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0 }, bar)
	ui.StyleLine(line, 0, bar)
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			ClosePicker()
			ui.BeginDrag(win, i)
		end
	end)
	-- sidebar
	local sideBg = New("Frame", { Position = UDim2.fromOffset(0, 46), Size = UDim2.new(0, SW, 1, -46), BackgroundColor3 = Color3.fromRGB(14, 14, 20), BorderSizePixel = 0 }, win)
	New("UICorner", { CornerRadius = UDim.new(0, 10) }, sideBg)
	New("Frame", { Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.fromRGB(14, 14, 20), BorderSizePixel = 0 }, sideBg)
	New("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 12, 1, 0), BackgroundColor3 = Color3.fromRGB(14, 14, 20), BorderSizePixel = 0 }, sideBg)
	New("TextLabel", { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -16, 0, 14), BackgroundTransparency = 1, Text = "CATEGORIES", Font = FONT_B, TextSize = 10, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left }, sideBg)
	local side = New("ScrollingFrame", { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -62), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, sideBg)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, side)
	New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, side)
	local foot = New("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -8), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, Text = LP.Name, Font = FONT, TextSize = 12, TextColor3 = C_DIM, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, sideBg)
	New("Frame", { Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = Color3.fromRGB(34, 34, 46), BorderSizePixel = 0 }, sideBg)
	-- module list
	ui.WinBody = New("ScrollingFrame", { Position = UDim2.fromOffset(SW, 46), Size = UDim2.new(1, -SW, 1, -46), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y }, win)
	ui.WinHolder = New("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -26, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, ui.WinBody)
	New("UIPadding", { PaddingBottom = UDim.new(0, 10) }, ui.WinHolder)
	ui.WinCounts = {}
	local function addCat(i, cat)
		local b = New("TextButton", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Color3.fromRGB(26, 26, 36), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = i }, side)
		New("UICorner", { CornerRadius = UDim.new(0, 7) }, b)
		local mark = New("Frame", { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(0, 3, 1, -16), BorderSizePixel = 0 }, b)
		New("UICorner", { CornerRadius = UDim.new(1, 0) }, mark)
		local setIcon = ui.Icon(b, cat, 14, 9)
		local l = New("TextLabel", { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -68, 1, 0), BackgroundTransparency = 1, Text = cat, Font = FONT_B, TextSize = 14, TextColor3 = C_LIGHT, TextXAlignment = Enum.TextXAlignment.Left }, b)
		local cnt = New("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(26, 16), BackgroundColor3 = Color3.fromRGB(12, 12, 18), BorderSizePixel = 0, Text = tostring(#ByCat[cat]), Font = FONT, TextSize = 11, TextColor3 = C_DIM }, b)
		New("UICorner", { CornerRadius = UDim.new(1, 0) }, cnt)
		ui.CountLabel(cat, cnt)
		ui.WinBtns[cat] = b
		local hov = false
		b.MouseEnter:Connect(function() hov = true; Repaint() end)
		b.MouseLeave:Connect(function() hov = false; Repaint() end)
		AddPainter(b, function()
			local sel = ui.WinCat == i
			b.BackgroundTransparency = (sel or hov) and 0 or 1
			b.BackgroundColor3 = sel and Color3.fromRGB(30, 30, 42) or Color3.fromRGB(24, 24, 33)
			mark.Visible = sel
			mark.BackgroundColor3 = Accent(i * 0.1)
			l.TextColor3 = sel and WHITE or C_LIGHT
			setIcon(sel and Accent(i * 0.1):Lerp(WHITE, 0.35) or l.TextColor3)
		end)
		b.MouseButton1Click:Connect(function() ClosePicker(); ui.WinSelect(i) end)
	end
	ui.AddWinCat = addCat
	for i, cat in ipairs(Categories) do addCat(i, cat) end
	ui.Win = win
end
function ui.ApplyScale()
	local sc = GuiSettings.Values["UI Scale"] or 1
	local function put(f)
		local u = f:FindFirstChild("ZScale") or New("UIScale", { Name = "ZScale" }, f)
		u.Scale = sc
	end
	for _, p in ipairs(PanelFrames) do put(p) end
	if HubPanel then put(HubPanel) end
	if ui.Win then
		put(ui.Win)
		local vp = Camera.ViewportSize
		if vp.X < 400 then vp = Vector2.new(1280, 720) end
		local w, h = math.min(700, (vp.X - 20) / sc), math.min(460, (vp.Y - 40) / sc)
		ui.Win.Size = UDim2.fromOffset(w, h)
		local pos = ui.Win.Position
		local nx, ny = ui.ClampXY(pos.X.Offset, pos.Y.Offset)
		ui.Win.Position = UDim2.fromOffset(math.clamp(nx, 0, math.max(vp.X - w * sc, 0)), ny)
	end
	if ui.ClampPanels then ui.ClampPanels() end
end
function ui.WinSearch(text)
	local q = tostring(text or ""):lower()
	if ui.WinRes then ui.WinRes:Destroy(); ui.WinRes = nil end
	if q == "" then ui.WinSelect(ui.WinCat or 1) return end
	for j, c in ipairs(PanelContents) do c.Parent = PanelFrames[j]; c.LayoutOrder = 2 end
	ui.WinRes = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, ui.WinHolder)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, ui.WinRes)
	local list = {}
	for _, m in ipairs(Modules) do
		if m.Name:lower():find(q, 1, true) or (m.Desc and m.Desc:lower():find(q, 1, true)) or m.Category:lower():find(q, 1, true) then list[#list + 1] = m end
	end
	table.sort(list, function(a, b)
		local ap, bp = a.Name:lower():sub(1, #q) == q, b.Name:lower():sub(1, #q) == q
		if ap ~= bp then return ap end
		return a.Name < b.Name
	end)
	for i = 1, math.min(#list, 40) do BuildModuleRow(list[i], ui.WinRes, true, i, ui.WinRes) end
	if ui.WinCrumb then ui.WinCrumb.Text = #list .. " result" .. (#list == 1 and "" or "s") end
	ui.WinBody.CanvasPosition = Vector2.new()
end
function ui.WinSelect(i)
	if ui.WinRes then ui.WinRes:Destroy(); ui.WinRes = nil end
	if ui.WinSearchBox and ui.WinSearchBox.Text ~= "" then ui.WinSearchBox.Text = "" end
	ui.WinCat = i
	for j, c in ipairs(PanelContents) do
		if j == i then c.Parent = ui.WinHolder; c.Visible = true; c.LayoutOrder = 1
		else c.Parent = PanelFrames[j]; c.LayoutOrder = 2 end
	end
	ui.WinBody.CanvasPosition = Vector2.new()
	if ui.WinCrumb then ui.WinCrumb.Text = Categories[i] .. "  \xC2\xB7  " .. (CatDesc[Categories[i]] or "") end
	Repaint()
end
function ui.SetUIType(t)
	local win = t == "Window"
	if win and not ui.Win then ui.BuildWindow() end
	ui.UIType = t
	ui.Scroller.Visible = not win
	if ui.SearchBar then ui.SearchBar.Visible = not win end
	if ui.Win then ui.Win.Visible = win end
	if win then ui.WinSelect(ui.WinCat or 1)
	else for j, c in ipairs(PanelContents) do c.Parent = PanelFrames[j]; c.LayoutOrder = 2 end end
	ui.ApplyScale()
end

function ui.WheelSink(on)
	local cas = game:GetService("ContextActionService")
	if on then
		cas:BindActionAtPriority("ZenithWheel", function() return Enum.ContextActionResult.Sink end, false, Enum.ContextActionPriority.High.Value + 20, Enum.UserInputType.MouseWheel)
	else
		pcall(function() cas:UnbindAction("ZenithWheel") end)
	end
end

local function SetMenu(open)
	ui.MenuOpen = open
	Modal.Modal = open
	ui.WheelSink(open)
	if open then
		Menu.Visible = true
		ui.ClampPanels()
		ui.ApplyInterface()
	else
		ClosePicker()
		SearchBox:ReleaseFocus()
		SetHover(nil)
		Drag, PanelDrag = nil, nil
		TweenService:Create(Blur, TweenInfo.new(0.2), { Size = 0 }):Play()
		TweenService:Create(Dim, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
		task.delay(0.2, function() if not ui.MenuOpen then Menu.Visible = false end end)
	end
end

ui.SetMenu = SetMenu

----------------------------------------------------------------------
-- keybinds
----------------------------------------------------------------------
-- true when a keybind row was waiting for a key and this key was given to it
function ui.TryBind(key)
	if ui.KeyCapture then
		local cb = ui.KeyCapture
		ui.KeyCapture = nil
		cb(key)
		return true
	end
	if not Listening then return false end
	local m = Listening.m; Listening = nil
	if key == Enum.KeyCode.Escape or key == Enum.KeyCode.Backspace then m.Bind = nil else m.Bind = key end
	Repaint(m)
	return true
end
Conn(UIS.InputBegan, function(input, gp)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local key = input.KeyCode
	if ui.TryBind(key) then return end
	if key == MenuKey() then
		if not Typing() then SetMenu(not ui.MenuOpen) end
		return
	end
	if ui.MenuOpen and key == Enum.KeyCode.F and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
		SearchBox:CaptureFocus() return
	end
	if gp or Typing() then return end
	for _, m in ipairs(Modules) do
		if m.Bind == key then
			if m.Action or m.BindMode ~= "Hold" then ToggleModule(m) end
		end
	end
end)
end

-- Hold keybinds: checked every frame from the real key state, so they can't miss a press or get stuck
Conn(RunService.Heartbeat, function()
	for _, m in ipairs(Modules) do
		if m.Bind and m.BindMode == "Hold" and not m.Action and not m.Passive then
			local down = UIS:IsKeyDown(m.Bind) and not Typing() and not Listening
			if down and not m.Enabled and not m._held then
				m._held = true
				SetEnabled(m, true)
			elseif not down and m._held then
				m._held = false
				if m.Enabled then SetEnabled(m, false) end
			end
		end
	end
end)

----------------------------------------------------------------------
-- render step (runs right after Roblox's camera so FOV / Freecam stick)
----------------------------------------------------------------------
RunService:BindToRenderStep("ZenithRender", Enum.RenderPriority.Camera.Value + 1, function(dt)
	Camera = workspace.CurrentCamera
	if ui.AimBtn then ui.AimBtn.btn.Visible = false end
	for _, m in ipairs(Modules) do if m.Enabled and m.OnRender then Safe(m.OnRender, m, dt) end end
	Safe(UpdateESP)
	Safe(UpdateHover)
	-- animated themes repaint 30 times a second (20 in High Performance Mode) instead of every frame,
	-- and the menu's own widgets are skipped while the menu is closed
	ui._acc = (ui._acc or 0) + dt
	if ui._acc >= (ui.Perf and 0.05 or 0.033) then
		ui._acc = 0
		if ThemeName == "Rainbow" or Themes.G[ThemeName] then Safe(ui.RepaintLive) end
		Safe(ui.AuroraStep)
	end
	Safe(ui.ScrollStep, dt)
end)

----------------------------------------------------------------------
-- unload
----------------------------------------------------------------------
function ui.Unload()
	for _, m in ipairs(Modules) do if m.Enabled then SetEnabled(m, false, true) end end
	for _, c in ipairs(Conns) do c:Disconnect() end
	pcall(function() RunService:UnbindFromRenderStep("ZenithRender") end)
	for _, n in ipairs({ "ZenithWheel", "ZenithTKWheel", "ZenithTabGui", "ZenithVFlySink" }) do
		pcall(function() game:GetService("ContextActionService"):UnbindAction(n) end)
	end
	Modal.Modal = false
	for _, e in ipairs(ui.IconEI) do pcall(function() e:Destroy() end) end
	Blur:Destroy()
	Gui:Destroy()
end

----------------------------------------------------------------------
-- start
----------------------------------------------------------------------
-- anything a previous copy of Zenith left bound (it can stop the scroll wheel from zooming the camera)
for _, n in ipairs({ "ZenithWheel", "ZenithTKWheel", "ZenithTabGui", "ZenithVFlySink" }) do
	pcall(function() game:GetService("ContextActionService"):UnbindAction(n) end)
end
SetEnabled(ArrayList, true, true)
SetEnabled(Notifs, true, true)
SetEnabled(HUDm, true, true)
-- a saved config overrides the defaults above; with no file (or no file functions) the defaults stay
ui.Display = { ArrayList = true, Notifications = true, HUD = true, TabGUI = true }
if ui.Config then
	-- with the startup logo on, only the on-screen displays load now; everything else loads once they have shot out
	ui.ApplyConfigEnabled(ui.Config, GuiSettings.Values["Startup Logo"] and function(m) return ui.Display[m.Name] end or nil)
	ui.ApplyLayout(ui.Config)
end
function ui.Stage2()
	if ui._stage2 then return end
	ui._stage2 = true
	if ui.Config and GuiSettings.Values["Startup Logo"] then
		ui.ApplyConfigEnabled(ui.Config, function(m) return not ui.Display[m.Name] end)
	end
end
Conn(LP.OnTeleport, function(state)
	if GuiSettings.Values["Keep Across Teleports"] and (state == Enum.TeleportState.Started or state == Enum.TeleportState.InProgress) then
		ui.SaveSession()
	end
end)
if GuiSettings.Values["Keep Across Teleports"] then ui.SetKeep(true) end
ui.GuiMod = GuiSettings
Safe(ui.SetUIType, GuiSettings.Values["UI Type"])
Safe(ui.ApplyScale)
if GuiSettings.Values["Startup Logo"] then
	Safe(ui.Splash, function() Safe(ui.Stage2) end)
	task.delay(8, function() Safe(ui.Stage2) end)
else
	ui._stage2 = true
end
Gui.Enabled = true
do
	-- the Configs list starts on this game's own config when it has one, so Save Config goes there
	local g0 = ui.FindGame(ui.GameKey)
	if g0 then ui.ConfigsMod.Values.Target = ui.GameLabel(g0) end
end
ui.Notify("Zenith Client loaded" .. (ui.Config and (ui.FromSession and " (restored after teleport)" or (ui.GameLoaded and (" (" .. ui.GameLoaded .. " config loaded)") or " (config loaded)")) or "") .. " - press " .. GuiSettings.Values["Menu Key"] .. " to open the menu", true)