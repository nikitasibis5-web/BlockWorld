-- BlockWorld Studio Bridge v1.0.0
-- Install: save this file as a local Roblox Studio plugin, then enable it from Plugins > Manage Plugins.
-- Imports BlockWorld JSON as native Roblox Instances and provides Creator Store model search.
-- The plugin does not bypass Roblox asset permissions or moderation.

assert(plugin, "Run this script as a Roblox Studio plugin.")

local HttpService = game:GetService("HttpService")
local InsertService = game:GetService("InsertService")
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local toolbar = plugin:CreateToolbar("BlockWorld")
local toggle = toolbar:CreateButton("BlockWorldBridge", "Open BlockWorld importer and Creator Store tools", "")
toggle.ClickableWhenViewportHidden = true

local widgetInfo = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Right, true, false, 420, 560, 320, 360)
local widget = plugin:CreateDockWidgetPluginGui("BlockWorldBridgeWidget_v1", widgetInfo)
widget.Title = "BlockWorld · Roblox Engine Bridge"

local root = Instance.new("Frame")
root.Size = UDim2.fromScale(1,1)
root.BackgroundColor3 = Color3.fromRGB(25,29,38)
root.Parent = widget
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0,8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = root
local pad = Instance.new("UIPadding")
pad.PaddingTop=UDim.new(0,10);pad.PaddingBottom=UDim.new(0,10);pad.PaddingLeft=UDim.new(0,10);pad.PaddingRight=UDim.new(0,10);pad.Parent=root

local function label(text,height)
 local x=Instance.new("TextLabel");x.Size=UDim2.new(1,0,0,height or 26);x.BackgroundTransparency=1;x.TextColor3=Color3.fromRGB(235,240,250);x.TextXAlignment=Enum.TextXAlignment.Left;x.Font=Enum.Font.Gotham;x.TextSize=13;x.TextWrapped=true;x.Text=text;x.Parent=root;return x
end
local function box(placeholder,height,multiline)
 local x=Instance.new("TextBox");x.Size=UDim2.new(1,0,0,height);x.BackgroundColor3=Color3.fromRGB(39,46,59);x.TextColor3=Color3.fromRGB(245,248,255);x.PlaceholderColor3=Color3.fromRGB(150,160,180);x.PlaceholderText=placeholder;x.ClearTextOnFocus=false;x.Font=Enum.Font.Code;x.TextSize=12;x.TextXAlignment=Enum.TextXAlignment.Left;x.TextYAlignment=Enum.TextYAlignment.Top;x.TextWrapped=false;x.MultiLine=multiline or false;x.Text="";x.Parent=root;return x
end
local function button(text,callback)
 local b=Instance.new("TextButton");b.Size=UDim2.new(1,0,0,34);b.BackgroundColor3=Color3.fromRGB(47,104,168);b.TextColor3=Color3.new(1,1,1);b.Font=Enum.Font.GothamSemibold;b.TextSize=13;b.Text=text;b.Parent=root;b.Activated:Connect(callback);return b
end
local status=label("Готов. В BlockWorld нажми «Экспорт JSON», затем вставь содержимое файла ниже.",42)
local jsonBox=box("Вставь сюда содержимое JSON-файла из BlockWorld…",150,true)

local function colorFromHex(value)
 if type(value)~="string" then return Color3.fromRGB(59,130,246) end
 local h=value:gsub("#","")
 if #h~=6 then return Color3.fromRGB(59,130,246) end
 return Color3.fromRGB(tonumber(h:sub(1,2),16) or 59,tonumber(h:sub(3,4),16) or 130,tonumber(h:sub(5,6),16) or 246)
end
local function safeName(v,fallback)
 local s=tostring(v or fallback or "Object")
 return s:sub(1,80)
end
local function vec3(x,y,z)
 return Vector3.new(tonumber(x) or 0,tonumber(y) or 0,tonumber(z) or 0)
end
local function applyPartProperties(part,d)
 part.Anchored=d.anchored~=false
 part.CanCollide=d.canCollide~=false
 part.CastShadow=d.castShadow~=false
 part.Transparency=math.clamp(tonumber(d.transparency) or 0,0,1)
 part.Reflectance=math.clamp(tonumber(d.reflectance) or 0,0,1)
 part.Color=colorFromHex(d.color)
 local materialMap={plastic=Enum.Material.Plastic,metal=Enum.Material.Metal,wood=Enum.Material.Wood,glass=Enum.Material.Glass,neon=Enum.Material.Neon,concrete=Enum.Material.Concrete,ice=Enum.Material.Ice,rubber=Enum.Material.Rubber,woodplanks=Enum.Material.WoodPlanks}
 if d.materialType and materialMap[string.lower(tostring(d.materialType))] then part.Material=materialMap[string.lower(tostring(d.materialType))] end
end
local function makePart(parent,d)
 local kind=tostring(d.type or "block")
 local classMap={wedge="WedgePart",cornerWedge="CornerWedgePart"}
 local part=Instance.new(classMap[kind] or "Part")
 part.Name=safeName(d.name,kind)
 local sx=math.max(.05,tonumber(d.scaleX) or 1)
 local sy=math.max(.05,tonumber(d.scaleY) or 1)
 local sz=math.max(.05,tonumber(d.scaleZ) or 1)
 local dims={block=Vector3.new(sx,sy,sz),platform=Vector3.new(3*sx,.35*sy,3*sz),sphere=Vector3.new(1.3*sx,1.3*sy,1.3*sz),cylinder=Vector3.new(1.1*sx,sy,1.1*sz),wall=Vector3.new(3*sx,2*sy,.35*sz),spawn=Vector3.new(1.6*sx,.18*sy,1.6*sz),seat=Vector3.new(1.4*sx,.18*sy,1.2*sz),truss=Vector3.new(sx,2.2*sy,sz),cone=Vector3.new(1.3*sx,1.4*sy,1.3*sz),torus=Vector3.new(1.6*sx,.35*sy,1.6*sz),gem=Vector3.new(1.4*sx,1.4*sy,1.4*sz),npc=Vector3.new(2*sx,3*sy,sz)}
 part.Size=dims[kind] or Vector3.new(sx,sy,sz)
 if kind=="sphere" or kind=="gem" then part.Shape=Enum.PartType.Ball elseif kind=="cylinder" or kind=="lamp" then part.Shape=Enum.PartType.Cylinder end
 if kind=="spawn" then
  local spawn=Instance.new("SpawnLocation");spawn.Name=part.Name;spawn.Size=part.Size;spawn.CFrame=CFrame.new(tonumber(d.x) or 0,(tonumber(d.y) or 0)+.09*(tonumber(d.scaleY) or 1),tonumber(d.z) or 0);spawn.Anchored=d.anchored~=false;spawn.Color=colorFromHex(d.color);spawn.Parent=parent;return spawn
 end
 local yOffset=kind=="platform" and .175*sy or kind=="sphere" and .65*sy or kind=="cylinder" and .5*sy or kind=="wall" and sy or kind=="lamp" and sy or .5*sy
 part.CFrame=CFrame.new(tonumber(d.x) or 0,(tonumber(d.y) or 0)+yOffset,tonumber(d.z) or 0)*CFrame.Angles(tonumber(d.rotationX) or 0,tonumber(d.rotationY) or 0,tonumber(d.rotationZ) or 0)
 applyPartProperties(part,d)
 part.Parent=parent
 if kind=="seat" then
  local seat=Instance.new("Seat");seat.Name="Seat";seat.Size=Vector3.new(1.4*sx,.2*sy,1.2*sz);seat.CFrame=part.CFrame;seat.Anchored=part.Anchored;seat.Parent=parent;part:Destroy();part=seat
 elseif kind=="pointLight" or kind=="spotLight" or kind=="lamp" then
  local light=Instance.new(kind=="spotLight" and "SpotLight" or "PointLight");light.Brightness=2;light.Range=kind=="lamp" and 7 or 14;light.Color=part.Color;light.Parent=part
 elseif kind=="particleEmitter" then
  local att=Instance.new("Attachment");att.Name="ParticleAttachment";att.Parent=part
  local emitter=Instance.new("ParticleEmitter");emitter.Rate=18;emitter.Lifetime=NumberRange.new(.5,1.5);emitter.Speed=NumberRange.new(2,5);emitter.Color=ColorSequence.new(part.Color);emitter.Parent=att
 elseif kind=="sound" then
  local sound=Instance.new("Sound");sound.Name="Sound";sound.Volume=.5;sound.RollOffMaxDistance=60;sound.Parent=part
 elseif kind=="attachment" then
  local att=Instance.new("Attachment");att.Name="Attachment";att.Parent=part
 elseif kind=="decal" then
  local decal=Instance.new("Decal");decal.Name="Decal";decal.Face=Enum.NormalId.Front;decal.Parent=part
 elseif kind=="beam" or kind=="trail" then
  local a0=Instance.new("Attachment");a0.Position=Vector3.new(-.5,0,0);a0.Parent=part
  local a1=Instance.new("Attachment");a1.Position=Vector3.new(.5,0,0);a1.Parent=part
  local fx=Instance.new(kind=="beam" and "Beam" or "Trail");fx.Attachment0=a0;fx.Attachment1=a1;fx.Enabled=true;fx.Parent=part
 end
 return part
end

local function createRig(parent,d,rigType)
 local model=Instance.new("Model");model.Name=safeName(d.name,rigType.." Rig");model.Parent=parent
 local skin=Color3.fromRGB(215,166,128);local shirt=colorFromHex(d.color);local pants=Color3.fromRGB(42,59,86)
 local function limb(name,size,pos,color)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.Position=pos;p.Color=color;p.Material=Enum.Material.SmoothPlastic;p.Anchored=false;p.CanCollide=false;p.Parent=model;return p
 end
 local rootPart=limb("HumanoidRootPart",Vector3.new(2,2,1),Vector3.new(tonumber(d.x) or 0,(tonumber(d.y) or 0)+3,tonumber(d.z) or 0),Color3.new(1,1,1));rootPart.Transparency=1;rootPart.CanCollide=false
 local center=rootPart.Position
 local function motor(name,p0,p1,world)
  local m=Instance.new("Motor6D");m.Name=name;m.Part0=p0;m.Part1=p1;m.C0=p0.CFrame:ToObjectSpace(world);m.C1=p1.CFrame:ToObjectSpace(world);m.Parent=p0;return m
 end
 local torso
 if rigType=="R6" then
  torso=limb("Torso",Vector3.new(2,2,1),center,shirt)
  local head=limb("Head",Vector3.new(2,1,1),center+Vector3.new(0,1.5,0),skin)
  local la=limb("Left Arm",Vector3.new(1,2,1),center+Vector3.new(-1.5,0,0),shirt)
  local ra=limb("Right Arm",Vector3.new(1,2,1),center+Vector3.new(1.5,0,0),shirt)
  local ll=limb("Left Leg",Vector3.new(1,2,1),center+Vector3.new(-.5,-2,0),pants)
  local rl=limb("Right Leg",Vector3.new(1,2,1),center+Vector3.new(.5,-2,0),pants)
  motor("RootJoint",rootPart,torso,torso.CFrame)
  motor("Neck",torso,head,torso.CFrame*CFrame.new(0,1,0))
  motor("Left Shoulder",torso,la,torso.CFrame*CFrame.new(-1, .5,0))
  motor("Right Shoulder",torso,ra,torso.CFrame*CFrame.new(1,.5,0))
  motor("Left Hip",torso,ll,torso.CFrame*CFrame.new(-.5,-1,0))
  motor("Right Hip",torso,rl,torso.CFrame*CFrame.new(.5,-1,0))
 else
  local lower=limb("LowerTorso",Vector3.new(2,1,1),center+Vector3.new(0,-.5,0),shirt)
  torso=limb("UpperTorso",Vector3.new(2,1.5,1),center+Vector3.new(0,.75,0),shirt)
  local head=limb("Head",Vector3.new(1,1,1),center+Vector3.new(0,2,0),skin)
  local lu=limb("LeftUpperArm",Vector3.new(1,1,1),center+Vector3.new(-1.5,.75,0),shirt)
  local ll=limb("LeftLowerArm",Vector3.new(1,1,1),center+Vector3.new(-1.5,-.25,0),skin)
  local ru=limb("RightUpperArm",Vector3.new(1,1,1),center+Vector3.new(1.5,.75,0),shirt)
  local rl=limb("RightLowerArm",Vector3.new(1,1,1),center+Vector3.new(1.5,-.25,0),skin)
  local lul=limb("LeftUpperLeg",Vector3.new(1,1,1),center+Vector3.new(-.5,-1.5,0),pants)
  local lll=limb("LeftLowerLeg",Vector3.new(1,1,1),center+Vector3.new(-.5,-2.5,0),pants)
  local rul=limb("RightUpperLeg",Vector3.new(1,1,1),center+Vector3.new(.5,-1.5,0),pants)
  local rll=limb("RightLowerLeg",Vector3.new(1,1,1),center+Vector3.new(.5,-2.5,0),pants)
  motor("Root",rootPart,lower,lower.CFrame)
  motor("Waist",lower,torso,lower.CFrame*CFrame.new(0,.5,0))
  motor("Neck",torso,head,torso.CFrame*CFrame.new(0,.75,0))
  motor("LeftShoulder",torso,lu,torso.CFrame*CFrame.new(-1,.5,0))
  motor("LeftElbow",lu,ll,lu.CFrame*CFrame.new(0,-.5,0))
  motor("RightShoulder",torso,ru,torso.CFrame*CFrame.new(1,.5,0))
  motor("RightElbow",ru,rl,ru.CFrame*CFrame.new(0,-.5,0))
  motor("LeftHip",lower,lul,lower.CFrame*CFrame.new(-.5,-.5,0))
  motor("LeftKnee",lul,lll,lul.CFrame*CFrame.new(0,-.5,0))
  motor("RightHip",lower,rul,lower.CFrame*CFrame.new(.5,-.5,0))
  motor("RightKnee",rul,rll,rul.CFrame*CFrame.new(0,-.5,0))
 end
 local hum=Instance.new("Humanoid");hum.RigType=rigType=="R6" and Enum.HumanoidRigType.R6 or Enum.HumanoidRigType.R15;hum.MaxHealth=100;hum.Health=100;hum.WalkSpeed=16;hum.Parent=model
 model.PrimaryPart=rootPart
 return model
end

local function addScript(parent,d)
 local class=tostring(d.className or "Script")
 if class~="Script" and class~="LocalScript" and class~="ModuleScript" then class="Script" end
 local obj=Instance.new(class);obj.Name=safeName(d.name,class)
 local source=tostring(d.source or d.code or "")
 local ok,err=pcall(function()obj.Source=source end)
 if not ok then warn("BlockWorld: script source could not be written: "..tostring(err)) end
 obj.Parent=parent
end

local function importProject()
 local ok,data=pcall(function()return HttpService:JSONDecode(jsonBox.Text)end)
 if not ok or type(data)~="table" or type(data.objects)~="table" then status.Text="Ошибка JSON. Используй файл «Экспорт JSON» из BlockWorld.";return end
 ChangeHistoryService:SetWaypoint("Before BlockWorld import")
 local folder=Instance.new("Folder");folder.Name=safeName(data.name,"BlockWorld").." (BlockWorld)";folder.Parent=Workspace
 local made={}
 local models={}
 for index,d in ipairs(data.objects) do
  if type(d)=="table" then
   local target=folder
   local modelName=tostring(d.model or "")
   if modelName~="" then if not models[modelName] then local m=Instance.new("Model");m.Name=modelName;m.Parent=folder;models[modelName]=m end;target=models[modelName] end
   local obj
   if d.type=="rigR6" or d.rigType=="R6" then obj=createRig(target,d,"R6")
   elseif d.type=="rigR15" or d.rigType=="R15" then obj=createRig(target,d,"R15")
   elseif d.type=="npc" then obj=createRig(target,d,"R6");obj.Name=safeName(d.name,"NPC")
   else obj=makePart(target,d) end
   obj:SetAttribute("BlockWorldType",tostring(d.type or "Part"))
   obj:SetAttribute("BlockWorldIndex",index)
   if obj:IsA("BasePart") then obj:SetAttribute("BlockWorldUUID",tostring(d.uuid or "")) end
   made[index]=obj
   if type(d.scripts)=="table" then for _,sc in ipairs(d.scripts) do if type(sc)=="table" then addScript(obj,sc) end end
   elseif type(d.script)=="string" and d.script~="" then addScript(obj,{className="Script",name="Script",source=d.script}) end
  end
 end
 -- Rebuild scene constraints using actual Roblox constraints.
 for index,d in ipairs(data.objects) do
  if type(d)=="table" and type(d.constraints)=="table" then
   local source=made[index]
   local sourcePart=source and (source:IsA("BasePart") and source or source.PrimaryPart)
   for _,c in ipairs(d.constraints) do
    local target=made[tonumber(c.target)+1]
    local targetPart=target and (target:IsA("BasePart") and target or target.PrimaryPart)
    if sourcePart and targetPart and sourcePart~=targetPart then
     local a0=Instance.new("Attachment");a0.Name="BW_Constraint0";a0.Parent=sourcePart
     local a1=Instance.new("Attachment");a1.Name="BW_Constraint1";a1.Parent=targetPart
     local kind=tostring(c.type or "weld")
     if kind=="hinge" then local x=Instance.new("HingeConstraint");x.Attachment0=a0;x.Attachment1=a1;x.Parent=sourcePart
     elseif kind=="rope" then local x=Instance.new("RopeConstraint");x.Attachment0=a0;x.Attachment1=a1;x.Length=(sourcePart.Position-targetPart.Position).Magnitude+1;x.Parent=sourcePart
     else local x=Instance.new("WeldConstraint");x.Part0=sourcePart;x.Part1=targetPart;x.Parent=sourcePart end
    end
   end
  end
 end
 -- Rebuild basic ScreenGui objects in StarterGui.
 if type(data.gui)=="table" and #data.gui>0 then
  local screen=Instance.new("ScreenGui");screen.Name="BlockWorldGui";screen.ResetOnSpawn=false;screen.Parent=StarterGui
  for _,g in ipairs(data.gui) do
   if type(g)=="table" then
    local cls=({Frame="Frame",TextLabel="TextLabel",TextButton="TextButton",ImageLabel="ImageLabel",ImageButton="ImageButton"})[g.type] or "Frame"
    local item=Instance.new(cls);item.Name=safeName(g.name,cls);item.Position=UDim2.fromScale(math.clamp(tonumber(g.x) or 0,0,100)/100,math.clamp(tonumber(g.y) or 0,0,100)/100);item.Size=UDim2.fromScale(math.clamp(tonumber(g.w) or 20,3,100)/100,math.clamp(tonumber(g.h) or 15,3,100)/100);item.BackgroundColor3=colorFromHex(g.color);item.BackgroundTransparency=0
    if item:IsA("TextLabel") or item:IsA("TextButton") then item.Text=tostring(g.text or "");item.TextColor3=colorFromHex(g.textColor or "#ffffff");item.TextScaled=true end
    item.Parent=screen
   end
  end
 end
 -- Convert keyframe metadata to an inspectable folder for follow-up Animation Editor work.
 if type(data.animation)=="table" then
  local anim=Instance.new("Folder");anim.Name="BlockWorldAnimationData";anim.Parent=folder
  local value=Instance.new("StringValue");value.Name="Keyframes";value.Value=HttpService:JSONEncode(data.animation.keys or {});value:SetAttribute("Duration",tonumber(data.animation.duration) or 5);value.Parent=anim
 end
 Selection:Set({folder})
 ChangeHistoryService:SetWaypoint("BlockWorld import complete")
 status.Text="Импорт завершён: "..tostring(#data.objects).." объектов. Созданы нативные Roblox Instances, физика и Humanoid работают в Roblox Studio."
end

button("⬇ Импортировать проект в Roblox Engine",importProject)
label("Creator Store / Toolbox · поиск бесплатных моделей",24)
local searchBox=box("Поиск модели (например zombie, car, tree)…",30,false)
local searchButton=button("🔎 Найти модели в Creator Store",function()
 status.Text="Ищу модели в Creator Store…"
 task.spawn(function()
  local ok,results=pcall(function()return InsertService:GetFreeModelsAsync(searchBox.Text,1)end)
  if not ok then status.Text="Поиск недоступен: "..tostring(results);return end
  if type(results)~="table" or #results==0 then status.Text="Ничего не найдено или Roblox не вернул публичные модели.";return end
  status.Text="Найдено: "..tostring(#results)..". Нажми на результат, чтобы вставить."
  for _,child in ipairs(root:GetChildren()) do if child:GetAttribute("BWSearchResult") then child:Destroy() end end
  for i,item in ipairs(results) do
   local id=tonumber(item.AssetId or item.assetId or item.Id or item.id)
   if id then
    local b=Instance.new("TextButton");b.Size=UDim2.new(1,0,0,30);b.BackgroundColor3=Color3.fromRGB(53,65,84);b.TextColor3=Color3.new(1,1,1);b.Font=Enum.Font.Gotham;b.TextSize=12;b.Text= tostring(item.Name or item.name or ("Model "..id)).." · "..id;b.Parent=root;b:SetAttribute("BWSearchResult",true)
    b.Activated:Connect(function()
     status.Text="Загружаю asset "..id.."…"
     task.spawn(function()
      local loaded,asset=pcall(function()return InsertService:LoadAsset(id)end)
      if loaded and asset then asset.Parent=Workspace;Selection:Set({asset});status.Text="Модель добавлена в Workspace."
      else status.Text="Roblox не разрешил вставить asset: "..tostring(asset)..". Проверь права доступа/разрешение на бесплатные модели." end
     end)
    end)
   end
  end
 end)
end)
label("Важно: Creator Store assets загружаются с учётом прав владельца, настроек Studio и модерации Roblox. Плагин не обходит ограничения доступа.",48)
toggle.Click:Connect(function()widget.Enabled=not widget.Enabled end)
widget.Enabled=true
