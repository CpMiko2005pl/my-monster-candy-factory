"""Measures how heavy the game is in Studio. Take a window, `reload` and `play` first.

  python tools/perf.py <agent> <label> [factories] [level1|level2|level3] [modules]

  python tools/perf.py <agent> leak <minutes>    object counts once a minute
  python tools/perf.py show <label>              print a saved result again

factories: how many plots stand full (default 6). level: pin Quality to a level (3 on a computer, 2 and 1 on phones).
modules: also hide one module at a time.
Script time comes from ScriptProfilerService and is split by client module, draw calls come from Stats.
Frames per second in Studio mean nothing: a window without focus is held at 15. Compare counts and ms.
Result: printed table and .agenci/Wydajnosc/<label>.json.
"""
import json, os, re, subprocess, sys, tempfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, ".agenci", "Wydajnosc")

FILL = r"""
local F = require(game:GetService("ServerScriptService").Server.Factory)
local list = require(game.ReplicatedStorage.Shared.Purchases).purchases
local n = 0
for pass = 1, 2 do
	for i = 1, 6 do
		local plot = workspace["Plot" .. i]
		local f = plot:FindFirstChild("Factory")
		if pass == 1 and f and plot:GetAttribute("Owner") then
			for k = 1, 24 do
				if not f:FindFirstChild(list[k].id) then F.build(f, k) end
			end
			f:SetAttribute("Count", 24)
			n += 1
		elseif pass == 1 and f then
			n += 1
		elseif pass == 2 and not f and n < FACTORIES then
			local m = F.restore(plot, { count = 24, rebirths = 1 })
			m:SetAttribute("Count", 24)
			F.pile(m, 5000)
			n += 1
		end
	end
end
return n
"""

# Two fixed views: "plot" is what a player sees in front of the own factory, "middle" looks across the island.
SAMPLE = r"""
local S = game:GetService("Stats") :: any
local R = game:GetService("RunService")
local me = game:GetService("Players").LocalPlayer
local cam = workspace.CurrentCamera
local own
for i = 1, 6 do
	if workspace["Plot" .. i]:GetAttribute("Owner") == me.UserId then own = workspace["Plot" .. i] end
end
local cf = own:GetPivot()
local views = {
	plot = CFrame.lookAt(cf * Vector3.new(6, 17, 42), cf * Vector3.new(4, 3, -2)),
	middle = CFrame.lookAt(cf * Vector3.new(0, 20, -24), cf * Vector3.new(0, 2, 60)),
}
cam.CameraType = Enum.CameraType.Scriptable
local function measure(view, seconds)
	cam.CFrame = views[view]
	task.wait(0.7)
	local sum, n, t = {}, 0, 0
	local names = { "SceneDrawcallCount", "SceneTriangleCount", "ShadowsDrawcallCount", "ShadowsTriangleCount",
		"RenderCPUFrameTime", "RenderGPUFrameTime", "FrameTime", "HeartbeatTime", "UI2DDrawcallCount", "UI3DDrawcallCount" }
	while t < seconds do
		t += R.PreRender:Wait()
		n += 1
		for _, k in names do sum[k] = (sum[k] or 0) + S[k] end
	end
	for k, v in sum do sum[k] = v / n end
	return sum
end
-- How many visible parts change place between two frames: the engine redraws each of them.
local function moving()
	local list, sum = {}, 0
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then table.insert(list, d) end
	end
	for _ = 1, 10 do
		local was = table.create(#list)
		for i, p in list do was[i] = p.CFrame end
		R.PreRender:Wait()
		R.PostSimulation:Wait()
		for i, p in list do if p.CFrame ~= was[i] then sum += 1 end end
	end
	return sum / 10
end
local function count(list)
	local c = { parts = 0, visible = 0, neon = 0, clear = 0, shadow = 0, mesh = 0, lights = 0, emitters = 0, beams = 0, gui = 0, all = 0 }
	for _, root in list do
		for _, d in root:GetDescendants() do
			c.all += 1
			if d:IsA("BasePart") and not d:IsA("Terrain") then
				c.parts += 1
				if d.Transparency < 1 then
					c.visible += 1
					if d.Material == Enum.Material.Neon then c.neon += 1 end
					if d.Transparency > 0 then c.clear += 1 end
					if d.CastShadow then c.shadow += 1 end
				end
			elseif d:IsA("SpecialMesh") then c.mesh += 1
			elseif d:IsA("Light") then c.lights += 1
			elseif d:IsA("ParticleEmitter") then c.emitters += 1
			elseif d:IsA("Beam") then c.beams += 1
			elseif d:IsA("LayerCollector") then c.gui += 1 end
		end
	end
	return c
end
local groups = { Customers = {}, FactoryArt = {}, Guide = {}, Social = {}, Plots = {} }
for i = 1, 6 do
	local plot = workspace["Plot" .. i]
	for _, p in plot:GetChildren() do
		if p.Name ~= "Factory" then table.insert(groups.Plots, p) end
	end
	local f = plot:FindFirstChild("Factory")
	for _, m in if f then f:GetChildren() else {} do
		if m.Name == "Customers" then table.insert(groups.Customers, m)
		elseif m:IsA("Model") then table.insert(groups.FactoryArt, m) end
	end
end
for _, c in workspace:GetChildren() do
	if c.Name:match("^Guide") then table.insert(groups.Guide, c)
	elseif c.Name:match("Board$") then table.insert(groups.Social, c)
	elseif c.Name == "WinterFx" or c.Name == "Holiday" then groups[c.Name] = { c }
	elseif c.Name:match("^Plot") or c:IsA("Terrain") or c:IsA("Camera") then
	elseif game:GetService("Players"):GetPlayerFromCharacter(c) then groups.Player = { c }
	elseif not c:IsA("BasePart") then groups[c.Name] = { c } end
end
local out = { views = {}, groups = {}, off = {}, memory = S:GetTotalMemoryUsageMb(), instances = S.InstanceCount,
	gcinfo = gcinfo(), quality = tostring(settings().Rendering.QualityLevel), total = count({ workspace }) }
for _, tag in { "Instances", "GraphicsMeshParts", "GraphicsParts", "LuaHeap", "Script", "GraphicsTexture", "TerrainVoxels" } do
	local ok, v = pcall(function() return S:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag[tag]) end)
	if ok then out["mem" .. tag] = v end
end
for name, list in groups do out.groups[name] = count(list) end
-- Network churn seen by this client in 3 s: attribute changes and RemoteEvent firings.
local churn = { attrs = {}, remotes = {}, seconds = 3 }
local watched = {}
local function watch(inst, attr, key)
	table.insert(watched, inst:GetAttributeChangedSignal(attr):Connect(function() churn.attrs[key] = (churn.attrs[key] or 0) + 1 end))
end
watch(workspace, "Hunger", "Hunger") watch(workspace, "RainUntil", "RainUntil")
watch(me, "Coins", "Coins") watch(me, "Income", "Income") watch(me, "Combo", "Combo")
for i = 1, 6 do
	local f = workspace["Plot" .. i]:FindFirstChild("Factory")
	if f then watch(f, "Amount", "Amount") watch(f, "Count", "Count") end
end
local net = game:GetService("ReplicatedStorage"):FindFirstChild("Net")
churn.remoteCount = 0
for _, ev in if net then net:GetDescendants() else {} do
	if ev:IsA("RemoteEvent") then
		churn.remoteCount += 1
		table.insert(watched, ev.OnClientEvent:Connect(function() churn.remotes[ev.Name] = (churn.remotes[ev.Name] or 0) + 1 end))
	end
end
task.wait(churn.seconds)
for _, c in watched do c:Disconnect() end
out.churn = churn
if HIDE then
	for name, list in groups do
		local parents = {}
		for i, root in list do parents[i] = root.Parent; root.Parent = nil end
		out.off[name] = { plot = measure("plot", 0.8), middle = measure("middle", 0.8) }
		for i, root in list do pcall(function() root.Parent = parents[i] end) end
	end
else
	for view in views do
		out.views[view] = measure(view, 3)
		out.views[view].moving = moving()
	end
end
cam.CFrame = views.plot
return game:GetService("HttpService"):JSONEncode(out)
"""

PROFILE = r"""
local S = game:GetService("ScriptProfilerService")
local H = game:GetService("HttpService")
local P = game:GetService("Players"):GetPlayers()[1]
local got = {}
local c = S.OnNewData:Connect(function(p, json) got[if p then "client" else "server"] = json end)
S:ClientStart(P, 2000) S:ServerStart(2000)
task.wait(8)
S:ClientStop(P) S:ServerStop()
S:ClientRequestData(P) S:ServerRequestData()
local t = 0
while not (got.client and got.server) and t < 8 do t += task.wait(0.1) end
c:Disconnect()
local out = {}
for side, json in got do
	local d = H:JSONDecode(json)
	local sums, hot = {}, {}
	local function add(to, key, v) to[key] = (to[key] or 0) + v end
	local function walk(id, owner, fname)
		local node = d.Nodes[id]
		local self = node.TotalDuration or 0
		for i, child in node.NodeIds or {} do
			self -= d.Nodes[child].TotalDuration or 0
			local f = d.Functions[node.FunctionIds[i]]
			local src = f.Source
			local native = src == nil or src == "" or src == "[C]"
			walk(child, if native then owner else src, if native then fname .. ">" .. (f.Name or "?") else src:match("[^%.]+%.?[^%.]*$") .. ":" .. (f.Name or "anon") .. ":" .. (f.Line or 0))
		end
		add(sums, owner, self)
		add(hot, fname, self)
	end
	for _, cat in d.Categories do walk(cat.NodeId, "engine", cat.Name) end
	out[side] = { us = sums, hot = hot, span = d.SessionEndTime - d.SessionStartTime }
end
return H:JSONEncode(out)
"""


def luau(agent, side, code):
    with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False, encoding="utf-8") as f:
        f.write(code)
    try:
        for _ in range(4):  # now and then a call gets lost when many windows are open
            try:
                r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "studio.py"), "luau", agent, side,
                                    f.name], capture_output=True, text=True, encoding="utf-8", timeout=45)
            except subprocess.TimeoutExpired:
                continue
            if r.returncode == 0 or "do not hold" in r.stdout:
                break
            time.sleep(3)
    finally:
        os.remove(f.name)
    if r.returncode:
        sys.exit("%s failed: %s" % (side, (r.stdout + r.stderr)[-1500:]))
    return r.stdout.strip()


def modules(us):
    """Time per module folder: ...Client.Monsters.Fx counts as Monsters."""
    out = {}
    for source, v in us.items():
        m = re.search(r"(?:PlayerScripts\.Client|ServerScriptService\.Server)\.([^.]+)", source)
        name = m.group(1) if m else "engine" if source == "engine" else "Roblox"
        out[name] = out.get(name, 0) + v
    return out


LEAK = r"""
local S = game:GetService("Stats")
local me = game:GetService("Players").LocalPlayer
local function now()
	return { workspace = #workspace:GetDescendants(), gui = #me.PlayerGui:GetDescendants(), all = S.InstanceCount,
		mb = math.floor(S:GetTotalMemoryUsageMb()), luau = gcinfo() // 1024 }
end
return game:GetService("HttpService"):JSONEncode(now())
"""


def leak(agent, minutes):
    """Objects must not pile up while the game just runs."""
    for i in range(minutes + 1):
        print(i, "min", luau(agent, "Client", LEAK), flush=True)
        if i < minutes:
            time.sleep(60)


def main(a):
    agent, label = a[0], a[1]
    if label == "leak":
        return leak(agent, int(a[2]))
    n = int(a[2]) if len(a) > 2 else 6
    print("factories:", luau(agent, "Server", FILL.replace("FACTORIES", str(n))))
    level = next((x[5:] for x in a if x.startswith("level")), "3")
    luau(agent, "Client", 'workspace:SetAttribute("QualityLevel", %s) return 1' % level)
    time.sleep(12)  # models settle, queues fill up
    data = json.loads(luau(agent, "Client", SAMPLE.replace("HIDE", "false")))
    data["profile"] = json.loads(luau(agent, "Server", PROFILE))
    if "modules" in a:  # last, because hiding disturbs running modules
        data["off"] = json.loads(luau(agent, "Client", SAMPLE.replace("HIDE", "true")))["off"]
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, label + ".json"), "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1)
    show(data)


def show(d):
    t = d["total"]
    print("instances %d, memory %.0f MB, luau %.0f MB, quality %s" % (
        d["instances"], d["memory"], d["gcinfo"] / 1024, d["quality"]))
    print("parts %(parts)d visible %(visible)d neon %(neon)d see-through %(clear)d shadow %(shadow)d "
          "mesh %(mesh)d lights %(lights)d emitters %(emitters)d" % t)
    for view, v in d["views"].items():
        print("%-7s draws %.0f tris %.0fk shadow draws %.0f moving %.0f | cpu %.1f gpu %.1f frame %.1f ms" % (
            view, v["SceneDrawcallCount"], v["SceneTriangleCount"] / 1000, v["ShadowsDrawcallCount"], v["moving"],
            v["RenderCPUFrameTime"] * 1000, v["RenderGPUFrameTime"] * 1000, v["FrameTime"] * 1000))
    print("%-12s %6s %6s %6s %6s %6s %6s" % ("module", "parts", "neon", "clear", "shadow", "draws", "ktris"))
    for name, g in sorted(d["groups"].items(), key=lambda x: -x[1]["parts"]):
        off = d["off"].get(name) if d["off"] else None
        cut = [d["views"]["plot"][k] - off["plot"][k] for k in ("SceneDrawcallCount", "SceneTriangleCount")] if off else [0, 0]
        print("%-12s %6d %6d %6d %6d %6.0f %6.0f" % (name, g["parts"], g["neon"], g["clear"], g["shadow"], cut[0], cut[1] / 1000))
    churn = d.get("churn")
    if churn:
        sec = churn.get("seconds") or 3
        per = lambda t: ", ".join("%s %.1f" % (k, v / sec) for k, v in sorted(t.items(), key=lambda x: -x[1])) if isinstance(t, dict) else ""
        print("churn/s: remotes %s (%d events) | attrs %s" % (
            per(churn.get("remotes")) or "none", churn.get("remoteCount", 0), per(churn.get("attrs")) or "none"))
    frames = {"client": d["profile"]["client"]["span"] / 1000 / d["views"]["plot"]["FrameTime"]}
    for side, p in d["profile"].items():
        ms = modules(p["us"])
        per = frames.get(side) or p["span"] / 1000 * 60
        print("%s scripts, ms per frame: total %.2f | %s" % (side, sum(ms.values()) / 1000 / per, ", ".join(
            "%s %.2f" % (k, v / 1000 / per) for k, v in sorted(ms.items(), key=lambda x: -x[1])[:14])))
        print("   hot: " + ", ".join("%s %.2f" % (k, v / 1000 / per) for k, v in sorted(
            p["hot"].items(), key=lambda x: -x[1])[:16]))


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    if sys.argv[1] == "show":
        show(json.load(open(os.path.join(OUT, sys.argv[2] + ".json"), encoding="utf-8")))
    else:
        main(sys.argv[1:])
