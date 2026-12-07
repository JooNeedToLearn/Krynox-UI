-- Minimal logic-only Lua 5.4 client fixture, not Roblox rendering/property validation.
local function sig()
    local listeners={}; local s={}
    function s:Connect(fn) local c={Connected=true};function c:Disconnect() self.Connected=false end;listeners[#listeners+1]={c,fn};return c end
    function s:Fire(...) for _,v in ipairs(listeners) do if v[1].Connected then v[2](...) end end end
    return s
end
local function typed(name,props) props.__type=name;return props end
function typeof(v) return type(v)=='table' and v.__type or type(v) end
function table.find(t,v) for i,x in ipairs(t) do if x==v then return i end end end
function table.clone(t) local n={};for k,v in pairs(t)do n[k]=v end;return n end
function table.clear(t) for k in pairs(t)do t[k]=nil end end
function math.clamp(v,a,b) assert(a<=b);return math.min(b,math.max(a,v)) end
local function enum(name)
 local t={};return setmetatable(t,{__index=function(o,k)local v=typed('EnumItem',{Name=k,EnumType=o,Value=1});rawset(o,k,v);return v end})
end
Enum=setmetatable({},{__index=function(o,k)local t=enum(k);rawset(o,k,t);return t end})
local vmt={__add=function(a,b)return Vector2.new(a.X+b.X,a.Y+b.Y)end,__sub=function(a,b)return Vector2.new(a.X-b.X,a.Y-b.Y)end,__div=function(a,b)return Vector2.new(a.X/b,a.Y/b)end,__index=function(a,k) if k=="Magnitude" then return math.sqrt(a.X*a.X+a.Y*a.Y) end end}
Vector2={new=function(x,y)return setmetatable(typed('Vector2',{X=x,Y=y}),vmt)end};Vector2.zero=Vector2.new(0,0)
UDim={new=function(s,o)return typed('UDim',{Scale=s,Offset=o})end};UDim2={new=function(xs,xo,ys,yo)return typed('UDim2',{X=UDim.new(xs,xo),Y=UDim.new(ys,yo)})end}
function UDim2.fromOffset(x,y)return UDim2.new(0,x,0,y)end;function UDim2.fromScale(x,y)return UDim2.new(x,0,y,0)end
local cmt={__eq=function(a,b)return a.R==b.R and a.G==b.G and a.B==b.B end}
Color3={new=function(r,g,b)return setmetatable(typed('Color3',{R=r,G=g,B=b,Lerp=function(self,to,t)return Color3.new(self.R+(to.R-self.R)*t,self.G+(to.G-self.G)*t,self.B+(to.B-self.B)*t)end,ToHex=function(self)return ('%02X%02X%02X'):format(math.floor(self.R*255+.5),math.floor(self.G*255+.5),math.floor(self.B*255+.5))end,ToHSV=function()return 0,1,1 end}),cmt)end}
function Color3.fromRGB(r,g,b)return Color3.new(r/255,g/255,b/255)end
function Color3.fromHex(h)return Color3.fromRGB(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16))end
function Color3.fromHSV(h,s,v)return Color3.new(v,v,v)end
NumberSequence={new=function(...)return {...}end}; NumberSequenceKeypoint={new=function(...)return {...}end};ColorSequence={new=function(...)return {...}end};ColorSequenceKeypoint={new=function(...)return {...}end}; TweenInfo={new=function(t)return {Time=t}end};Rect={new=function(...)return {...}end}
local all,focus={},nil; local methods,mt={},{}
local events={ChildRemoved=true,Activated=true,Destroying=true,DescendantAdded=true,MouseEnter=true,MouseLeave=true,InputBegan=true,InputEnded=true,InputChanged=true,Focused=true,FocusLost=true,ReturnPressedFromOnScreenKeyboard=true,MouseButton1Click=true,MouseButton1Down=true,MouseButton1Up=true,MouseMoved=true,AncestryChanged=true,Changed=true,WindowFocusReleased=true}
local guiObjects={Frame=true,ScrollingFrame=true,TextLabel=true,TextButton=true,TextBox=true,ImageLabel=true,ImageButton=true}
function methods:IsA(c) return self.ClassName==c or (c=='GuiObject' and guiObjects[self.ClassName]) or (c=='GuiButton' and (self.ClassName=='TextButton' or self.ClassName=='ImageButton')) or c=='Instance' end
function methods:GetChildren()local a={};for _,o in ipairs(all)do if o.Parent==self then a[#a+1]=o end end;return a end
function methods:GetDescendants()local a={};local function walk(o)for _,c in ipairs(o:GetChildren())do a[#a+1]=c;walk(c)end end;walk(self);return a end
function methods:FindFirstChild(n)for _,o in ipairs(self:GetChildren())do if o.Name==n then return o end end end
function methods:FindFirstChildOfClass(n)for _,o in ipairs(self:GetChildren())do if o:IsA(n) then return o end end end
methods.WaitForChild=methods.FindFirstChild
function methods:IsDescendantOf(o)local p=self.Parent;while p do if p==o then return true end;p=p.Parent end;return false end
function methods:GetPropertyChangedSignal(k)local t=self._signals;t[k]=t[k] or sig();return t[k]end
function methods:SetAttribute(k,v)self._attrs[k]=v end
function methods:GetAttribute(k)return self._attrs[k]end
function methods:ReleaseFocus(confirm)if focus==self then focus=nil;self.FocusLost:Fire(confirm)end end
function methods:CaptureFocus()focus=self;self.Focused:Fire()end
function methods:Destroy()if self._dead then return end;self._dead=true;self.Destroying:Fire();for _,c in ipairs(self:GetChildren())do c:Destroy()end;self.Parent=nil end
function mt.__index(o,k)if methods[k]then return methods[k]end;if events[k]then local t=o._events;t[k]=t[k] or sig();return t[k]end;return o._props[k]end
function mt.__newindex(o,k,v)local old=o._props[k];o._props[k]=v;if o.Name=="Restore" and typeof(v)=="UDim2" then if k=="Size" then o._props.AbsoluteSize=Vector2.new(v.X.Offset,v.Y.Offset) elseif k=="Position" then o._props.AbsolutePosition=Vector2.new(v.X.Offset,v.Y.Offset) end end;if old~=v then if k=='Parent' and old then old.ChildRemoved:Fire(o)end;if o._signals[k]then o._signals[k]:Fire()end end end
Instance={new=function(c)local o=setmetatable({__type='Instance',_props={ClassName=c,Name=c,Visible=true,Active=true,Selectable=true,Text='',TextEditable=true,AbsoluteSize=Vector2.new(1366,704),AbsolutePosition=Vector2.zero,TextBounds=Vector2.zero,AbsoluteContentSize=Vector2.zero,BackgroundColor3=Color3.new(1,1,1),TextColor3=Color3.new(0,0,0),BackgroundTransparency=0,ZIndex=1,Image="",IsLoaded=false},_events={},_signals={},_attrs={},_dead=false},mt);all[#all+1]=o;return o end}
local player=Instance.new('Player');local pg=Instance.new('PlayerGui');pg.Parent=player
local input=Instance.new('UserInputService');local cursor=Vector2.zero;function methods:GetMouseLocation()return cursor end;function methods:GetFocusedTextBox()return focus end;function methods:IsKeyDown()return false end
local gui={MenuIsOpen=false}; local id=0; local context={BindActionAtPriority=function()end,UnbindAction=function()end}
local services={Players={LocalPlayer=player},CoreGui=Instance.new('CoreGui'),UserInputService=input,GuiService=gui,ContextActionService=context,HttpService={GenerateGUID=function()id=id+1;return tostring(id)end},TweenService={Create=function(_,obj,_,target)local s=sig();return {Completed=s,Play=function()for k,v in pairs(target)do obj[k]=v end;s:Fire()end,Cancel=function()end,Destroy=function()end}end},RunService={Heartbeat=sig(),RenderStepped=sig()}}
game={GetService=function(_,n)return assert(services[n],n)end};task={delay=function(_,fn)return {fn=fn}end,defer=function(fn)return {fn=fn}end,cancel=function()end};warn=function(...)print('WARN',...)end
local api=assert(loadfile(KRYNOX_BUNDLE))()
assert(api:GetVersion()=='0.19.0-rc.5')
local demo=assert(loadfile(KRYNOX_EXAMPLE))()
local w=demo(api)
assert(w.screen.Parent==pg and #w.tabs==4)
assert(w.bounds.width==800 and w.bounds.height==490)
assert(w.active.name=='Overview' and w.active.columnWide)
for _,tab in ipairs(w.tabs)do tab:Select();assert(w.active==tab)end
local a=w.tabs[2];a:Select();assert(a.page.Visible)
local sel=a.sections[1]; local toggle=sel.controls[1].handle;local slider=sel.controls[3].handle;local dropdown=sel.controls[4].handle
assert(toggle:GetValue()==false);toggle:SetValue(true);assert(toggle:GetValue()==true)
slider:SetValue(77);assert(slider:GetValue()==77)
dropdown:SetValue('Gamma');assert(dropdown:GetValue()=='Gamma')
sel:SetCollapsed(true);assert(sel:IsCollapsed() and not sel.body.Visible);sel:SetCollapsed(false);assert(sel.body.Visible)
local seg=a.sections[2].controls[1].handle;seg:SetValue('Wide');assert(seg:GetValue()=='Wide')
w:SetSize(Vector2.new(460,420));assert(w.mobile and not a.columnWide);w:SetSize(Vector2.new(800,490));assert(not w.mobile and a.columnWide)
w:SetTheme('Classic');w:SetTheme('Obsidian');assert(w:SetStatus('Ready'))
-- RC2 regression checks, using a permissive logic fixture, not Roblox rendering.
local count=0
local function check(name,fn) fn(); count=count+1; print("PASS RC3 "..name) end
check("live columns and section move",function()
 a:SetColumns(1); assert(not a.columnWide and sel.container.Parent==a.page)
 a:SetColumns(2,.5); assert(a.columnWide and sel.container.Parent==a.columnHosts[1])
 sel:SetColumn(2); assert(sel.container.Parent==a.columnHosts[2]);sel:SetColumn(1)
 a:SetDescription("Updated description"); assert(a.pageDescription.Text=="Updated description")
end)
check("disabled slider and keyboard-safe state",function()
 slider:SetEnabled(false); sel.controls[3].slide(900); assert(slider:GetValue()==77)
 slider:SetEnabled(true); slider:SetValue(33); assert(slider:GetValue()==33)
end)
check("stepper endpoints and click",function()
 local h=sel:AddStepper({Title="Stepper test",Min=0,Max=10,Step=3,Default=9})
 local line=sel.controls[#sel.controls].row:FindFirstChild("StepperLine")
 line:FindFirstChild("Increment").Activated:Fire();assert(h:GetValue()==10)
 line:FindFirstChild("Decrement").Activated:Fire();assert(h:GetValue()==9)
 h:SetEnabled(false);line:FindFirstChild("Increment").Activated:Fire();assert(h:GetValue()==9)
 h:Destroy()
end)
check("dynamic disabled dropdown values",function()
 dropdown:SetValue("Gamma"); dropdown:SetDisabledOptions({"Gamma"});assert(dropdown:GetValue()=="Alpha")
 assert(dropdown:SetValue("Gamma")==false and dropdown:GetDisabledOptions()[1]=="Gamma")
 dropdown:SetDisabledOptions({});assert(dropdown:SetValue("Gamma"))
end)
check("hidden control excluded from global search",function()
 local h=sel:AddToggle({Title="HiddenUniqueMarker",Visible=false})
 w:OpenSearch("HiddenUniqueMarker");local results=w.searchView:FindFirstChild("Matches")
 assert(results:FindFirstChild("Empty").Visible==true)
 h:SetVisible(true);assert(results:FindFirstChild("Empty").Visible==false)
 h:SetVisible(false);assert(results:FindFirstChild("Empty").Visible==true)
 w:CloseSearch();h:Destroy()
end)
check("status notification generation and cleanup",function()
 local old=w:Notify({Mode="Status",Title="Old",Duration=0});assert(w:GetStatus()=="Old")
 local item=w:Notify({Mode="Status",Content="New",Duration=2});old:Dismiss();assert(w:GetStatus()=="New")
 item:Dismiss();assert(w:GetStatus()=="Ready" and w.statusTimer==nil)
 w:Notify({Mode="Status",Content="Pending",Duration=10});assert(w.statusTimer)
end)
check("brand asset fallback and update",function()
 assert(w:GetLogo()==nil and w.brandMarks[1].Visible)
 assert(w:SetLogo("rbxassetid://123")); assert(w:GetLogo()=="rbxassetid://123")
 assert(w.brandImage.Visible and w.brandMarks[1].Visible)
 w.brandImage.IsLoaded=true; assert(not w.brandMarks[1].Visible)
 w:SetLogo(nil); assert(not w.brandImage.Visible and w.brandMarks[1].Visible)
 local asset,err=api:ResolveBrandLogo(); assert(asset==nil and type(err)=="string")
end)
-- RC5 integrated launcher regression: actual rebuilt library and input router.
local function launcherInput(kind,x,y,state)
 return {UserInputType=Enum.UserInputType[kind],Position=Vector2.new(x,y),UserInputState=state or Enum.UserInputState.Change}
end
local function mouse(kind,x,y,signal)
 cursor=Vector2.new(x,y);signal:Fire(launcherInput(kind,x,y))
end
w.surface.AbsoluteSize=Vector2.new(800,600)
w:Minimize();local b=w.reopen;assert(b.Visible and not w:IsVisible() and b.Text=="K")
assert(b.Position.X.Offset==8 and b.Position.Y.Offset==273 and b.Size.X.Offset==54)
mouse("MouseButton1",30,300,b.InputBegan);mouse("MouseMovement",320,340,input.InputChanged);mouse("MouseButton1",320,340,input.InputEnded)
assert(not w:IsVisible() and b.Position.X.Offset==298 and b.Position.Y.Offset==313)
b.Activated:Fire(launcherInput("MouseButton1",320,340));assert(not w:IsVisible())
mouse("MouseButton1",320,340,b.InputBegan);mouse("MouseButton1",321,341,input.InputEnded);assert(w:IsVisible())
w:Minimize();assert(b.Position.X.Offset==298 and b.Position.Y.Offset==313)
print("PASS RC5 integrated mouse drag, click, activation suppression and position memory")
local t=launcherInput("Touch",320,340);b.InputBegan:Fire(t);input.InputChanged:Fire(launcherInput("Touch",700,500));assert(b.Position.X.Offset==298)
t.Position=Vector2.new(900,900);input.InputChanged:Fire(t);input.InputEnded:Fire(t)
assert(not w:IsVisible() and b.Position.X.Offset==738 and b.Position.Y.Offset==538)
w.surface.AbsoluteSize=Vector2.new(200,100);assert(b.Position.X.Offset==138 and b.Position.Y.Offset==38)
w.surface.AbsoluteSize=Vector2.new(800,600);assert(b.Position.X.Offset==738 and b.Position.Y.Offset==538)
print("PASS RC5 integrated touch isolation, clamping and viewport position recovery")
mouse("MouseButton1",750,550,b.InputBegan);input.WindowFocusReleased:Fire();mouse("MouseButton1",750,550,input.InputEnded);assert(not w:IsVisible())
mouse("MouseButton1",750,550,b.InputBegan);w:Restore();w:Minimize();mouse("MouseButton1",750,550,input.InputEnded);assert(not w:IsVisible())
print("PASS RC5 integrated focus loss and programmatic restore cancellation")
local logo=b:FindFirstChild("RestoreLogo");w:SetLogo("rbxassetid://321");assert(logo.Image=="rbxassetid://321" and b.Text=="K");logo.IsLoaded=true;assert(logo.Visible and b.Text=="")
w:SetLogo(nil);assert(not logo.Visible and b.Text=="K")
b.Activated:Fire(launcherInput("Gamepad1",750,550));assert(w:IsVisible())
print("PASS RC5 integrated logo sync, fallback and gamepad restore")
w:Minimize();w:Destroy();assert(w.dead and not w.statusTimer and not w.restoreInput and not w.brandImage)
input.InputEnded:Fire(launcherInput("MouseButton1",750,550));assert(w.dead)
print("PASS RC5 integrated destruction and late input")
local v=api:Window({Id="RC5.disabled",UseBrandLogo=false,RestoreDraggable=false,RestoreButtonSize=54.7});v.surface.AbsoluteSize=Vector2.new(800,600);v:Minimize();local vb=v.reopen;assert(vb.Size.X.Offset==55)
mouse("MouseButton1",30,300,vb.InputBegan);mouse("MouseMovement",100,350,input.InputChanged);mouse("MouseButton1",100,350,input.InputEnded);assert(not v:IsVisible() and vb.Position.X.Offset==8)
v:Destroy();print("PASS RC5 integrated drag opt-out and size normalization")
print("PASS "..count.." additional RC3 regression groups")
print('PASS logic mock: gallery mount, tabs, toggle, slider, dropdown, segmented, collapse, resize reflow, theme, visibility and destroy')
