local RosterState = require(script.Parent.RosterState)
local Checklist = {}
local function escape(text)
    return (text:gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;"):gsub('"',"&quot;")):gsub("'","&apos;")
end
function Checklist.create(parent,W)
    local self={model=RosterState.new(),buttons={},connections={}}
    self.root=W.create("Frame",parent,{
        Name="PlayerNameChecklist",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
    })
    self.heading=W.text(self.root,"ChecklistTitle","PLAYER BOARD",18,true)
    self.heading.Position=UDim2.fromOffset(12,8)
    self.heading.Size=UDim2.new(1,-24,0,26)
    self.count=W.text(self.root,"RemainingPlayers","Loading player names...",13)
    self.count.Position=UDim2.fromOffset(12,38)
    self.count.Size=UDim2.new(1,-24,0,22)
    self.count.TextColor3=W.colors.muted
    self.hint=W.text(self.root,"ChecklistHint","Tap a name to cross it out. Tap again to restore.",13)
    self.hint.Position=UDim2.fromOffset(12,64)
    self.hint.Size=UDim2.new(1,-24,0,36)
    self.hint.TextColor3=W.colors.muted
    self.list=W.create("ScrollingFrame",self.root,{
        Name="PlayerNames",Position=UDim2.fromOffset(12,108),Size=UDim2.new(1,-24,1,-120),
        BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),
        AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=5,ScrollBarImageColor3=W.colors.blue,
    })
    self.grid=W.create("UIGridLayout",self.list,{
        CellPadding=UDim2.fromOffset(8,8),CellSize=UDim2.new(1,-8,0,44),
        SortOrder=Enum.SortOrder.LayoutOrder,
    })
    local function layout()
        local width=self.list.AbsoluteSize.X
        local columns=width>=360 and 2 or 1
        self.grid.CellSize=UDim2.new(1/columns,-(columns==2 and 8 or 6),0,44)
    end
    table.insert(self.connections,self.list:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
    layout()
    function self:render()
        local total=#self.model.names
        self.count.Text=total>0 and (self.model:remaining().." / "..total.." still in play") or "Loading player names..."
        for name,button in pairs(self.buttons) do
            local excluded=self.model.excluded[name]
            button.Text=excluded and ("<s>"..escape(name).."</s>") or escape(name)
            button.TextColor3=excluded and W.colors.muted or W.colors.text
            button.TextTransparency=excluded and .35 or 0
            button.BackgroundColor3=excluded and W.colors.input or W.colors.card
            button.BackgroundTransparency=excluded and .4 or .12
        end
    end
    function self:setNames(names)
        if not self.model:setNames(names) then return end
        for _,button in pairs(self.buttons) do button:Destroy() end
        self.buttons={}
        for index,name in ipairs(self.model.names) do
            local button=W.button(self.list,"PlayerName"..index,"",W.colors.card)
            button.LayoutOrder=index
            button.RichText=true
            button.TextScaled=true
            W.create("UITextSizeConstraint",button,{MinTextSize=11,MaxTextSize=16})
            button.Activated:Connect(function()
                self.model:toggle(name)
                self:render()
            end)
            self.buttons[name]=button
        end
        self:render()
    end
    function self:reset()
        self.model:reset()
        self.list.CanvasPosition=Vector2.new(0,0)
        self:render()
    end
    function self:destroy()
        for _,connection in ipairs(self.connections) do connection:Disconnect() end
        self.root:Destroy()
    end
    return self
end
return Checklist
