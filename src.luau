--[[
	> Humble module that interfaces with other modules to give ease of access for binding and unbinding inputs
	> acts like an "interface" from object oriented languages, and gives each module a similar input reading
		and handling device that allows interoperability with other modules
--]]
local ContextActionService = game:GetService("ContextActionService")

local InputHandler = {}
InputHandler.__index = InputHandler

export type Action = {
	Priority: number?,
	Callback: () -> (),
	Keys: {Enum.KeyCode}
}

export type InputHandler = {
	Start: (self: InputHandler) -> (),
	Close: (self: InputHandler) -> (),
	GetStatus: (self: InputHandler) -> (boolean),
	Bind: (self: InputHandler, actionName: string) -> (),
	Unbind: (self: InputHandler, actionName: string) -> (),
	UnbindAll: (self: InputHandler) -> ()
}

-- AUXILIARY FUNCTIONS

-- returns false if the input handler doesn't have actions or if it doesn't have said action
-- also returns false if said action doesn't have a callback or set of keys
-- otherwise returns true
local function actionIsValid(handler: InputHandler, actionName: string)
	local actions = handler.actions
	if not actions then return false end
	
	local action = actions[actionName]
	if not action then return false end
	
	if not (action.Callback and action.Keys) then return false end
	
	return true
end

-- actions -> table of action objects indexed by their action name (for CAS)
-- start -> function to be called that makes appropriate actions to handle input
-- close -> function to be called that terminates any procedures made by the start function (a "clean up", perse)
-- for actions with callbacks that need arguments (for instance, an item that has a method with a self parameter),
-- wrap the desired function with its arguments in a parameterless function.
function InputHandler.new(actions: {[string]: Action}, start: () -> (), close: () -> ()): InputHandler
	if not actions then return end
	
	local self
	self = setmetatable({}, InputHandler)
	self.actions = actions
	self.status = false -- true when started, false when closed
	
	-- different from class methods
	self.start = start
	self.close = close
	
	return self
end

function InputHandler.getStatus(self: InputHandler): boolean
	return self.status
end

-- simply calls the start function
function InputHandler.Start(self: InputHandler)
	if not self.actions or self.actions == {} then
		error("Input handler is missing actions or action table.")
	end
	
	if self.status then
		error("Input handler is currently running, cannot start.")
	end
	
	if self.start then
		self.start()
		self.status = true
	end
end

-- simply calls the close function
function InputHandler.Close(self: InputHandler)
	if not self.status then
		warn("Input handler is currently closed, cannot close.")
		return
	end
	
	if self.close then
		self.close()
		self.status = false
	end
end

function InputHandler.Bind(self: InputHandler, actionName: string)
	if not actionIsValid(self, actionName) then return end
	
	local action = self.actions[actionName]
	
	local priority = action.Priority
	if priority then
		ContextActionService:BindActionAtPriority(actionName, action.Callback, false, priority, table.unpack(action.Keys))
	else
		ContextActionService:BindAction(actionName, action.Callback, false, table.unpack(action.Keys))
	end
end

function InputHandler.Unbind(self: InputHandler, actionName: string)
	if not actionIsValid(self, actionName) then return end
	
	ContextActionService:UnbindAction(actionName)
end

function InputHandler.UnbindAll(self: InputHandler)
	for actionName, _ in pairs(self.actions) do
		self:Unbind(actionName)
	end
end

return InputHandler
