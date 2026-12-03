-- Small client-only celebration. No assets, sounds, remotes or rewards.
local Confetti={}
function Confetti.create(playerGui)
    local RunService=game:GetService("RunService")
    local gui=Instance.new("ScreenGui")
    gui.Name="PlayerWinConfetti"
    gui.ResetOnSpawn=false
    gui.IgnoreGuiInset=true
    gui.DisplayOrder=50
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    gui.Parent=playerGui
    local self={gui=gui,particles={},connection=nil}
    local random=Random.new()
    local colors={Color3.fromRGB(100,160,255),Color3.fromRGB(255,210,70),
        Color3.fromRGB(100,255,140),Color3.fromRGB(255,120,155)}
    function self:stop()
        if self.connection then self.connection:Disconnect() self.connection=nil end
        for _,particle in ipairs(self.particles) do particle.object:Destroy() end
        self.particles={}
    end
    function self:play()
        self:stop()
        for index=1,32 do
            local part=Instance.new("Frame")
            part.Name="Confetti"..index
            part.AnchorPoint=Vector2.new(.5,.5)
            part.Size=UDim2.fromOffset(random:NextInteger(5,9),random:NextInteger(8,13))
            part.BackgroundColor3=colors[(index-1)%#colors+1]
            part.BorderSizePixel=0
            part.Active=false
            part.Position=UDim2.fromScale(.5,.4)
            part.Rotation=random:NextNumber(0,360)
            part.Parent=gui
            table.insert(self.particles,{object=part,x=0,y=0,
                vx=random:NextNumber(-.30,.30),vy=random:NextNumber(-.5,-.18),
                rotation=part.Rotation,spin=random:NextNumber(-240,240)})
        end
        local elapsed=0
        self.connection=RunService.RenderStepped:Connect(function(dt)
            elapsed=elapsed+dt
            if elapsed>=1.6 or not gui.Parent then self:stop() return end
            for _,particle in ipairs(self.particles) do
                -- Analytic motion stays consistent at different frame rates.
                particle.object.Position=UDim2.fromScale(.5+particle.vx*elapsed,
                    .4+particle.vy*elapsed+.48*elapsed*elapsed)
                particle.object.Rotation=particle.rotation+particle.spin*elapsed
                particle.object.BackgroundTransparency=math.clamp((elapsed-1)/.6,0,1)
            end
        end)
    end
    function self:destroy() self:stop() self.gui:Destroy() end
    return self
end
return Confetti
