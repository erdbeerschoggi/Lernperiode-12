-- Local notes only: excluding a name never changes the server's player or guess.
local RosterState = {}
RosterState.__index = RosterState
function RosterState.new()
    return setmetatable({names={}, known={}, excluded={}}, RosterState)
end
function RosterState:setNames(values)
    if type(values) ~= "table" then return false end
    local names,known={},{}
    for _,name in ipairs(values) do
        if type(name)=="string" and name~="" and not known[name] then
            known[name]=true
            table.insert(names,name)
        end
    end
    table.sort(names,function(a,b) return string.lower(a)<string.lower(b) end)
    for name in pairs(self.excluded) do
        if not known[name] then self.excluded[name]=nil end
    end
    self.names,self.known=names,known
    return true
end
function RosterState:toggle(name)
    if not self.known[name] then return false end
    self.excluded[name]=not self.excluded[name] or nil
    return true
end
function RosterState:reset() self.excluded={} end
function RosterState:remaining()
    local count=0
    for _,name in ipairs(self.names) do
        if not self.excluded[name] then count=count+1 end
    end
    return count
end
return RosterState
