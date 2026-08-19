local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local module = {}
local Variables = {
	Dragging = {
		CurrentlyDragging = false,
		DragInfo = {
			DragStart = nil,
			StartingPosition = nil
		}
	}
}

-- SetupConnections: InputBegan/InputEnded listeners. These should live for
-- the whole time the frame is draggable, across many drags.
local SetupConnections = {}
-- RenderConnection: only exists WHILE a drag is actively happening.
local RenderConnection = nil

local function GetMousePosition()
	local Input = UserInputService:GetMouseLocation()
	return Vector2.new(Input.X, Input.Y)
end

local function Update(Frame)
	local DragInfo = Variables.Dragging.DragInfo
	local CurrentPos = GetMousePosition()
	local Delta = CurrentPos - DragInfo.DragStart
	Frame.Position = UDim2.new(
		DragInfo.StartingPosition.X.Scale, DragInfo.StartingPosition.X.Offset + Delta.X,
		DragInfo.StartingPosition.Y.Scale, DragInfo.StartingPosition.Y.Offset + Delta.Y
	)
end

-- Ends the CURRENT drag only. Does NOT touch the InputBegan/InputEnded
-- listeners, so the frame is still ready to be dragged again.
local function EndDrag()
	Variables.Dragging.CurrentlyDragging = false
	if RenderConnection then
		RenderConnection:Disconnect()
		RenderConnection = nil
	end
end

-- Full teardown: ends any active drag AND removes the InputBegan/InputEnded
-- listeners. Call this when the frame is being destroyed / dragging should
-- be disabled entirely (e.g. when the stream stops).
function module.StopDragging()
	EndDrag()
	for _, Connection in ipairs(SetupConnections) do
		Connection:Disconnect()
	end
	table.clear(SetupConnections)
end

function module.StartDrag(Frame) -- Frame here is your ImageLabel
	module.StopDragging() -- clear out any previous setup before making a new one

	local function BeginDrag()
		local DragInfo = Variables.Dragging.DragInfo
		Variables.Dragging.CurrentlyDragging = true
		DragInfo.DragStart = GetMousePosition()
		DragInfo.StartingPosition = Frame.Position
		if RenderConnection then
			RenderConnection:Disconnect()
		end
		RenderConnection = RunService.RenderStepped:Connect(function()
			if Variables.Dragging.CurrentlyDragging then
				Update(Frame)
			end
		end)
	end

	local inputBeganConn = Frame.InputBegan:Connect(function(Input)
		if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
			BeginDrag()
		end
	end)
	local uisEndedConn = UserInputService.InputEnded:Connect(function(Input)
		if Variables.Dragging.CurrentlyDragging and
			(Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
			EndDrag() -- only stop THIS drag; keep listening for the next one
		end
	end)

	table.insert(SetupConnections, inputBeganConn)
	table.insert(SetupConnections, uisEndedConn)
end

return module