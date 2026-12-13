-- What the player sees right now. Client datamodel.
local player = game:GetService("Players").LocalPlayer
local gui = player:FindFirstChild("PlayerGui")
local camera = workspace.CurrentCamera
local out = {
	ready = player:GetAttribute("Ready") == true,
	viewport = { camera.ViewportSize.X, camera.ViewportSize.Y },
	coins = player:GetAttribute("Coins"),
	ui = false,
	open = false,
	buttons = {},
	touch = {},
}
local function rect(g)
	local p, s = g.AbsolutePosition, g.AbsoluteSize
	return { p.X, p.Y, s.X, s.Y }
end
local function shown(g)
	while g and g:IsA("GuiObject") do
		if not g.Visible then
			return false
		end
		g = g.Parent
	end
	return g ~= nil and (not g:IsA("ScreenGui") or g.Enabled)
end
local ui = gui and gui:FindFirstChild("CandyUI")
if ui then
	out.ui = true
	local safe = ui:FindFirstChild("Safe")
	if safe then
		out.safe = rect(safe)
	end
	local shade = safe and safe:FindFirstChild("Shade")
	local panel = shade and shade.Visible and shade:FindFirstChild("Panel")
	out.open = panel ~= nil and panel ~= false
	if panel then
		out.panel = rect(panel)
		local head = panel:FindFirstChild("Header")
		local title = head and head:FindFirstChildOfClass("TextLabel")
		out.title = title and title.Text
		local texts = {}
		for _, d in panel:GetDescendants() do
			if d:IsA("TextLabel") and d.Text ~= "" and shown(d) then
				table.insert(texts, d.Text)
			end
		end
		out.texts = texts
	end
	for _, d in ui:GetDescendants() do
		if d:IsA("GuiButton") and shown(d) then
			local label = d:FindFirstChildOfClass("TextLabel")
			local parts = {}
			local node = d
			while node and node ~= gui do
				table.insert(parts, 1, node.Name)
				node = node.Parent
			end
			table.insert(out.buttons, {
				path = "LocalPlayer.PlayerGui." .. table.concat(parts, "."),
				name = d.Name,
				rect = rect(d),
				active = d.Active,
				text = label and label.Text or "",
			})
		end
	end
end
local touch = gui and gui:FindFirstChild("TouchGui")
if touch and touch.Enabled then
	for _, d in touch:GetDescendants() do
		if d:IsA("GuiObject") and shown(d) and (d.Name == "JumpButton" or d.Name == "ThumbstickStart" or d.Name == "DynamicThumbstickFrame") then
			table.insert(out.touch, { name = d.Name, rect = rect(d) })
		end
	end
end
local gourmet = gui and gui:FindFirstChild("Gourmet")
out.gourmet = gourmet ~= nil and gourmet.Enabled
return out
