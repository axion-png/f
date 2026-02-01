coroutine.wrap(function() 
    while not gethui or not getgenv or not newcclosure do 
        task.wait(0.1)
    end
    
    local drawingUI = Instance.new("ScreenGui", gethui())
    drawingUI.Name = "Arctic | Drawing"
    drawingUI.IgnoreGuiInset = true
    drawingUI.DisplayOrder = 0x7fffffff

    local drawingIndex = 0
    local activeDrawings = {}

    local baseDrawingObj = setmetatable({
        Visible = true,
        ZIndex = 0,
        Transparency = 1,
        Color = Color3.new(),
        Remove = function(self)
            setmetatable(self, nil)
        end,
        Destroy = function(self)
            setmetatable(self, nil)
        end
    }, {
        __add = function(t1, t2)
            local result = table.clone(t1)

            for index, value in t2 do
                result[index] = value
            end
            return result
        end
    })

    local drawingFontsEnum = {
        [0] = Font.fromEnum(Enum.Font.Roboto),
        [1] = Font.fromEnum(Enum.Font.Legacy),
        [2] = Font.fromEnum(Enum.Font.SourceSans),
        [3] = Font.fromEnum(Enum.Font.RobotoMono),
    }

    local function convertTransparency(transparency: number): number
        return math.clamp(1 - transparency, 0, 1)
    end

    local function lerp(a: Color3, b: Color3, t: number): Color3
        return Color3.new(
            a.R + (b.R - a.R) * t,
            a.G + (b.G - a.G) * t,
            a.B + (b.B - a.B) * t
        )
    end

    local DrawingLib = {}
    DrawingLib.Fonts = {
        ["UI"] = 0,
        ["System"] = 1,
        ["Plex"] = 2,
        ["Monospace"] = 3
    }

    function DrawingLib.new(drawingType)
        drawingIndex += 1
        local currentIndex = drawingIndex

        if drawingType == "Line" then
            local lineObj = ({
                From = Vector2.zero,
                To = Vector2.zero,
                Thickness = 1
            } + baseDrawingObj)

            local lineFrame = Instance.new("Frame")
            lineFrame.Name = currentIndex
            lineFrame.AnchorPoint = Vector2.new(0.5, 0.5)
            lineFrame.BorderSizePixel = 0
            lineFrame.BackgroundColor3 = lineObj.Color
            lineFrame.Visible = lineObj.Visible
            lineFrame.ZIndex = lineObj.ZIndex
            lineFrame.BackgroundTransparency = convertTransparency(lineObj.Transparency)
            lineFrame.Size = UDim2.new()
            lineFrame.Parent = drawingUI

            local function updateLine()
                local direction = (lineObj.To - lineObj.From)
                local center = (lineObj.To + lineObj.From) / 2
                local distance = direction.Magnitude
                local theta = math.deg(math.atan2(direction.Y, direction.X))

                lineFrame.Position = UDim2.fromOffset(center.X, center.Y)
                lineFrame.Rotation = theta
                lineFrame.Size = UDim2.fromOffset(math.max(distance, 0.1), lineObj.Thickness)
            end

            activeDrawings[currentIndex] = lineFrame

            return setmetatable({__type = "Drawing Object"}, {
                __newindex = function(_, index, value)
                    if typeof(lineObj[index]) == "nil" then return end

                    if index == "From" then
                        lineObj[index] = value
                        updateLine()
                    elseif index == "To" then
                        lineObj[index] = value
                        updateLine()
                    elseif index == "Thickness" then
                        lineObj[index] = math.max(value, 1)
                        updateLine()
                    elseif index == "Visible" then
                        lineFrame.Visible = value
                        lineObj[index] = value
                    elseif index == "ZIndex" then
                        lineFrame.ZIndex = value
                        lineObj[index] = value
                    elseif index == "Transparency" then
                        lineFrame.BackgroundTransparency = convertTransparency(value)
                        lineObj[index] = value
                    elseif index == "Color" then
                        lineFrame.BackgroundColor3 = value
                        lineObj[index] = value
                    end
                end,

                __index = function(self, index)
                    if index == "Remove" or index == "Destroy" then
                        return function()
                            lineFrame:Destroy()
                            activeDrawings[currentIndex] = nil
                            lineObj.Remove(self)
                            return lineObj:Remove()
                        end
                    end
                    return lineObj[index]
                end,

                __tostring = function() return "Drawing" end
            })

        elseif drawingType == "Text" then
            local textObj = ({
                Text = "",
                Font = DrawingLib.Fonts.UI,
                Size = 14,
                Position = Vector2.zero,
                Center = false,
                Outline = false,
                OutlineColor = Color3.new(),
                Rotation = 0
            } + baseDrawingObj)

            local textLabel = Instance.new("TextLabel")
            textLabel.Name = currentIndex
            textLabel.AnchorPoint = Vector2.new(0.5, 0.5)
            textLabel.BorderSizePixel = 0
            textLabel.BackgroundTransparency = 1
            textLabel.Visible = textObj.Visible
            textLabel.TextColor3 = textObj.Color
            textLabel.TextTransparency = convertTransparency(textObj.Transparency)
            textLabel.ZIndex = textObj.ZIndex
            textLabel.FontFace = drawingFontsEnum[textObj.Font]
            textLabel.TextSize = textObj.Size
            textLabel.TextWrapped = false
            textLabel.ClipsDescendants = false

            local uiStroke = Instance.new("UIStroke")
            uiStroke.Thickness = 2
            uiStroke.Enabled = textObj.Outline
            uiStroke.Color = textObj.OutlineColor
            uiStroke.Parent = textLabel

            textLabel.Parent = drawingUI

            local connection
            connection = textLabel:GetPropertyChangedSignal("TextBounds"):Connect(function()
                local textBounds = textLabel.TextBounds
                local offset = textBounds / 2

                textLabel.Size = UDim2.fromOffset(textBounds.X + 4, textBounds.Y + 4)
                if not textObj.Center then
                    textLabel.Position = UDim2.fromOffset(textObj.Position.X + offset.X, textObj.Position.Y + offset.Y)
                else
                    textLabel.Position = UDim2.fromOffset(textObj.Position.X, textObj.Position.Y)
                end
            end)

            activeDrawings[currentIndex] = textLabel

            return setmetatable({__type = "Drawing Object"}, {
                __newindex = function(_, index, value)
                    if typeof(textObj[index]) == "nil" then return end

                    if index == "Text" then
                        textLabel.Text = value
                        textObj[index] = value
                    elseif index == "Font" then
                        value = math.clamp(value, 0, 3)
                        textLabel.FontFace = drawingFontsEnum[value]
                        textObj[index] = value
                    elseif index == "Size" then
                        textLabel.TextSize = math.max(value, 1)
                        textObj[index] = math.max(value, 1)
                    elseif index == "Position" then
                        textObj[index] = value
                        local textBounds = textLabel.TextBounds
                        local offset = textBounds / 2
                        if not textObj.Center then
                            textLabel.Position = UDim2.fromOffset(value.X + offset.X, value.Y + offset.Y)
                        else
                            textLabel.Position = UDim2.fromOffset(value.X, value.Y)
                        end
                    elseif index == "Center" then
                        textObj[index] = value
                        local textBounds = textLabel.TextBounds
                        local offset = textBounds / 2
                        if not value then
                            textLabel.Position = UDim2.fromOffset(textObj.Position.X + offset.X, textObj.Position.Y + offset.Y)
                        else
                            textLabel.Position = UDim2.fromOffset(textObj.Position.X, textObj.Position.Y)
                        end
                    elseif index == "Outline" then
                        uiStroke.Enabled = value
                        textObj[index] = value
                    elseif index == "OutlineColor" then
                        uiStroke.Color = value
                        textObj[index] = value
                    elseif index == "Visible" then
                        textLabel.Visible = value
                        textObj[index] = value
                    elseif index == "ZIndex" then
                        textLabel.ZIndex = value
                        textObj[index] = value
                    elseif index == "Transparency" then
                        local transparency = convertTransparency(value)
                        textLabel.TextTransparency = transparency
                        uiStroke.Transparency = transparency
                        textObj[index] = value
                    elseif index == "Color" then
                        textLabel.TextColor3 = value
                        textObj[index] = value
                    elseif index == "Rotation" then
                        textLabel.Rotation = value
                        textObj[index] = value
                    end
                end,

                __index = function(self, index)
                    if index == "Remove" or index == "Destroy" then
                        return function()
                            connection:Disconnect()
                            textLabel:Destroy()
                            activeDrawings[currentIndex] = nil
                            textObj.Remove(self)
                            return textObj:Remove()
                        end
                    elseif index == "TextBounds" then
                        return textLabel.TextBounds
                    end
                    return textObj[index]
                end,

                __tostring = function() return "Drawing" end
            })

        elseif drawingType == "Circle" then
            local circleObj = ({
                Radius = 150,
                Position = Vector2.zero,
                Thickness = 1,
                Filled = false,
                NumSides = 32
            } + baseDrawingObj)

            local circleFrame = Instance.new("Frame")
            circleFrame.Name = currentIndex
            circleFrame.AnchorPoint = Vector2.new(0.5, 0.5)
            circleFrame.BorderSizePixel = 0
            circleFrame.BackgroundTransparency = (if circleObj.Filled then convertTransparency(circleObj.Transparency) else 1)
            circleFrame.BackgroundColor3 = circleObj.Color
            circleFrame.Visible = circleObj.Visible
            circleFrame.ZIndex = circleObj.ZIndex
            circleFrame.Size = UDim2.fromOffset(circleObj.Radius * 2, circleObj.Radius * 2)
            circleFrame.Position = UDim2.fromOffset(circleObj.Position.X, circleObj.Position.Y)
            circleFrame.Parent = drawingUI

            local uiCorner = Instance.new("UICorner")
            uiCorner.CornerRadius = UDim.new(1, 0)
            uiCorner.Parent = circleFrame

            local uiStroke = Instance.new("UIStroke")
            uiStroke.Thickness = circleObj.Thickness
            uiStroke.Enabled = not circleObj.Filled
            uiStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            uiStroke.Color = circleObj.Color
            uiStroke.Parent = circleFrame

            activeDrawings[currentIndex] = circleFrame

            return setmetatable({__type = "Drawing Object"}, {
                __newindex = function(_, index, value)
                    if typeof(circleObj[index]) == "nil" then return end

                    if index == "Radius" then
                        local radius = math.max(value, 1)
                        circleFrame.Size = UDim2.fromOffset(radius * 2, radius * 2)
                        circleObj[index] = radius
                    elseif index == "Position" then
                        circleFrame.Position = UDim2.fromOffset(value.X, value.Y)
                        circleObj[index] = value
                    elseif index == "Thickness" then
                        value = math.clamp(value, 1, 100)
                        uiStroke.Thickness = value
                        circleObj[index] = value
                    elseif index == "Filled" then
                        circleFrame.BackgroundTransparency = (if value then convertTransparency(circleObj.Transparency) else 1)
                        uiStroke.Enabled = not value
                        circleObj[index] = value
                    elseif index == "Visible" then
                        circleFrame.Visible = value
                        circleObj[index] = value
                    elseif index == "ZIndex" then
                        circleFrame.ZIndex = value
                        circleObj[index] = value
                    elseif index == "Transparency" then
                        local transparency = convertTransparency(value)
                        circleFrame.BackgroundTransparency = (if circleObj.Filled then transparency else 1)
                        uiStroke.Transparency = transparency
                        circleObj[index] = value
                    elseif index == "Color" then
                        circleFrame.BackgroundColor3 = value
                        uiStroke.Color = value
                        circleObj[index] = value
                    elseif index == "NumSides" then
                        circleObj[index] = math.max(value, 3)
                    end
                end,

                __index = function(self, index)
                    if index == "Remove" or index == "Destroy" then
                        return function()
                            circleFrame:Destroy()
                            activeDrawings[currentIndex] = nil
                            circleObj.Remove(self)
                            return circleObj:Remove()
                        end
                    end
                    return circleObj[index]
                end,

                __tostring = function() return "Drawing" end
            })

        elseif drawingType == "Square" then
            local squareObj = ({
                Size = Vector2.new(100, 100),
                Position = Vector2.zero,
                Thickness = 1,
                Filled = false,
                Rotation = 0
            } + baseDrawingObj)

            local squareFrame = Instance.new("Frame")
            squareFrame.Name = currentIndex
            squareFrame.BorderSizePixel = 0
            squareFrame.BackgroundTransparency = (if squareObj.Filled then convertTransparency(squareObj.Transparency) else 1)
            squareFrame.ZIndex = squareObj.ZIndex
            squareFrame.BackgroundColor3 = squareObj.Color
            squareFrame.Visible = squareObj.Visible
            squareFrame.Size = UDim2.fromOffset(squareObj.Size.X, squareObj.Size.Y)
            squareFrame.Position = UDim2.fromOffset(squareObj.Position.X, squareObj.Position.Y)
            squareFrame.Rotation = squareObj.Rotation
            squareFrame.Parent = drawingUI

            local uiStroke = Instance.new("UIStroke")
            uiStroke.Thickness = squareObj.Thickness
            uiStroke.Enabled = not squareObj.Filled
            uiStroke.LineJoinMode = Enum.LineJoinMode.Miter
            uiStroke.Color = squareObj.Color
            uiStroke.Parent = squareFrame

            activeDrawings[currentIndex] = squareFrame

            return setmetatable({__type = "Drawing Object"}, {
                __newindex = function(_, index, value)
                    if typeof(squareObj[index]) == "nil" then return end

                    if index == "Size" then
                        squareFrame.Size = UDim2.fromOffset(value.X, value.Y)
                        squareObj[index] = value
                    elseif index == "Position" then
                        squareFrame.Position = UDim2.fromOffset(value.X, value.Y)
                        squareObj[index] = value
                    elseif index == "Thickness" then
                        value = math.clamp(value, 1, 100)
                        uiStroke.Thickness = value
                        squareObj[index] = value
                    elseif index == "Filled" then
                        squareFrame.BackgroundTransparency = (if value then convertTransparency(squareObj.Transparency) else 1)
                        uiStroke.Enabled = not value
                        squareObj[index] = value
                    elseif index == "Visible" then
                        squareFrame.Visible = value
                        squareObj[index] = value
                    elseif index == "ZIndex" then
                        squareFrame.ZIndex = value
                        squareObj[index] = value
                    elseif index == "Transparency" then
                        local transparency = convertTransparency(value)
                        squareFrame.BackgroundTransparency = (if squareObj.Filled then transparency else 1)
                        uiStroke.Transparency = transparency
                        squareObj[index] = value
                    elseif index == "Color" then
                        uiStroke.Color = value
                        squareFrame.BackgroundColor3 = value
                        squareObj[index] = value
                    elseif index == "Rotation" then
                        squareFrame.Rotation = value
                        squareObj[index] = value
                    end
                end,

                __index = function(self, index)
                    if index == "Remove" or index == "Destroy" then
                        return function()
                            squareFrame:Destroy()
                            activeDrawings[currentIndex] = nil
                            squareObj.Remove(self)
                            return squareObj:Remove()
                        end
                    end
                    return squareObj[index]
                end,

                __tostring = function() return "Drawing" end
            })

        elseif drawingType == "Image" then
            local imageObj = ({
                Data = "",
                Size = Vector2.new(100, 100),
                Position = Vector2.zero,
                Rotation = 0
            } + baseDrawingObj)

            local imageFrame = Instance.new("ImageLabel")
            imageFrame.Name = currentIndex
            imageFrame.BorderSizePixel = 0
            imageFrame.ScaleType = Enum.ScaleType.Stretch
            imageFrame.BackgroundTransparency = 1
            imageFrame.Visible = imageObj.Visible
            imageFrame.ZIndex = imageObj.ZIndex
            imageFrame.ImageTransparency = convertTransparency(imageObj.Transparency)
            imageFrame.ImageColor3 = imageObj.Color
            imageFrame.Size = UDim2.fromOffset(imageObj.Size.X, imageObj.Size.Y)
            imageFrame.Position = UDim2.fromOffset(imageObj.Position.X, imageObj.Position.Y)
            imageFrame.Rotation = imageObj.Rotation
            imageFrame.Parent = drawingUI

            activeDrawings[currentIndex] = imageFrame

            return setmetatable({__type = "Drawing Object"}, {
                __newindex = function(_, index, value)
                    if typeof(imageObj[index]) == "nil" then return end

                    if index == "Data" then
                        imageFrame.Image = value
                        imageObj[index] = value
                    elseif index == "Size" then
                        imageFrame.Size = UDim2.fromOffset(value.X, value.Y)
                        imageObj[index] = value
                    elseif index == "Position" then
                        imageFrame.Position = UDim2.fromOffset(value.X, value.Y)
                        imageObj[index] = value
                    elseif index == "Visible" then
                        imageFrame.Visible = value
                        imageObj[index] = value
                    elseif index == "ZIndex" then
                        imageFrame.ZIndex = value
                        imageObj[index] = value
                    elseif index == "Transparency" then
                        imageFrame.ImageTransparency = convertTransparency(value)
                        imageObj[index] = value
                    elseif index == "Color" then
                        imageFrame.ImageColor3 = value
                        imageObj[index] = value
                    elseif index == "Rotation" then
                        imageFrame.Rotation = value
                        imageObj[index] = value
                    end
                end,

                __index = function(self, index)
                    if index == "Remove" or index == "Destroy" then
                        return function()
                            imageFrame:Destroy()
                            activeDrawings[currentIndex] = nil
                            imageObj.Remove(self)
                            return imageObj:Remove()
                        end
                    end
                    return imageObj[index]
                end,

                __tostring = function() return "Drawing" end
            })

        elseif drawingType == "Quad" then
            local QuadProperties = ({
                Thickness = 1,
                PointA = Vector2.new(),
                PointB = Vector2.new(),
                PointC = Vector2.new(),
                PointD = Vector2.new(),
                Filled = false,
                Color = Color3.new(),
                Visible = true,
                ZIndex = 0,
                Transparency = 1
            } + baseDrawingObj)

            local PointA = DrawingLib.new("Line")
            local PointB = DrawingLib.new("Line")
            local PointC = DrawingLib.new("Line")
            local PointD = DrawingLib.new("Line")

            activeDrawings[currentIndex] = {PointA, PointB, PointC, PointD}

            return setmetatable({__type = "Drawing Object"}, {
                __newindex = function(self, Property, Value)
                    if Property == "Thickness" then
                        PointA.Thickness = Value
                        PointB.Thickness = Value
                        PointC.Thickness = Value
                        PointD.Thickness = Value
                        QuadProperties[Property] = Value
                    elseif Property == "PointA" then
                        PointA.From = Value
                        PointB.To = Value
                        QuadProperties[Property] = Value
                    elseif Property == "PointB" then
                        PointB.From = Value
                        PointC.To = Value
                        QuadProperties[Property] = Value
                    elseif Property == "PointC" then
                        PointC.From = Value
                        PointD.To = Value
                        QuadProperties[Property] = Value
                    elseif Property == "PointD" then
                        PointD.From = Value
                        PointA.To = Value
                        QuadProperties[Property] = Value
                    elseif Property == "Visible" then
                        PointA.Visible = Value
                        PointB.Visible = Value
                        PointC.Visible = Value
                        PointD.Visible = Value
                        QuadProperties[Property] = Value
                    elseif Property == "Filled" then
                        QuadProperties[Property] = Value
                    elseif Property == "Color" then
                        PointA.Color = Value
                        PointB.Color = Value
                        PointC.Color = Value
                        PointD.Color = Value
                        QuadProperties[Property] = Value
                    elseif Property == "ZIndex" then
                        PointA.ZIndex = Value
                        PointB.ZIndex = Value
                        PointC.ZIndex = Value
                        PointD.ZIndex = Value
                        QuadProperties[Property] = Value
                    elseif Property == "Transparency" then
                        PointA.Transparency = Value
                        PointB.Transparency = Value
                        PointC.Transparency = Value
                        PointD.Transparency = Value
                        QuadProperties[Property] = Value
                    end
                end,

                __index = function(self, Property)
                    if Property == "Remove" or Property == "Destroy" then
                        return function()
                            PointA:Remove()
                            PointB:Remove()
                            PointC:Remove()
                            PointD:Remove()
                            activeDrawings[currentIndex] = nil
                        end
                    end
                    return QuadProperties[Property]
                end,

                __tostring = function() return "Drawing" end
            })

        elseif drawingType == "Triangle" then
            local triangleObj = ({
                PointA = Vector2.zero,
                PointB = Vector2.zero,
                PointC = Vector2.zero,
                Thickness = 1,
                Filled = false,
                Color = Color3.new(),
                Visible = true,
                ZIndex = 0,
                Transparency = 1
            } + baseDrawingObj)

            local _linePoints = {}
            _linePoints.A = DrawingLib.new("Line")
            _linePoints.B = DrawingLib.new("Line")
            _linePoints.C = DrawingLib.new("Line")

            activeDrawings[currentIndex] = _linePoints

            return setmetatable({__type = "Drawing Object"}, {
                __tostring = function() return "Drawing" end,

                __newindex = function(_, index, value)
                    if typeof(triangleObj[index]) == "nil" then return end

                    if index == "PointA" then
                        _linePoints.A.From = value
                        _linePoints.C.To = value
                        triangleObj[index] = value
                    elseif index == "PointB" then
                        _linePoints.B.From = value
                        _linePoints.A.To = value
                        triangleObj[index] = value
                    elseif index == "PointC" then
                        _linePoints.C.From = value
                        _linePoints.B.To = value
                        triangleObj[index] = value
                    elseif index == "Thickness" then
                        for _, linePoint in _linePoints do
                            linePoint.Thickness = value
                        end
                        triangleObj[index] = value
                    elseif index == "Visible" then
                        for _, linePoint in _linePoints do
                            linePoint.Visible = value
                        end
                        triangleObj[index] = value
                    elseif index == "Color" then
                        for _, linePoint in _linePoints do
                            linePoint.Color = value
                        end
                        triangleObj[index] = value
                    elseif index == "ZIndex" then
                        for _, linePoint in _linePoints do
                            linePoint.ZIndex = value
                        end
                        triangleObj[index] = value
                    elseif index == "Transparency" then
                        for _, linePoint in _linePoints do
                            linePoint.Transparency = value
                        end
                        triangleObj[index] = value
                    elseif index == "Filled" then
                        triangleObj[index] = value
                    end
                end,

                __index = function(self, index)
                    if index == "Remove" or index == "Destroy" then
                        return function()
                            for _, linePoint in _linePoints do
                                linePoint:Remove()
                            end
                            activeDrawings[currentIndex] = nil
                            triangleObj.Remove(self)
                            return triangleObj:Remove()
                        end
                    end
                    return triangleObj[index]
                end
            })
        end
    end

    getgenv().Drawing = DrawingLib

    getgenv().isrenderobj = newcclosure(function(obj)
        local s, r = pcall(function()
            return obj.__type == "Drawing Object"
        end)
        return s and r
    end)

    getgenv().cleardrawcache = newcclosure(function()
        for _, drawing in pairs(activeDrawings) do
            if typeof(drawing) == "Instance" then
                drawing:Destroy()
            elseif typeof(drawing) == "table" then
                for _, item in pairs(drawing) do
                    if typeof(item) == "Instance" then
                        item:Destroy()
                    end
                end
            end
        end
        activeDrawings = {}
        drawingUI:ClearAllChildren()
    end)

    getgenv().getrenderproperty = newcclosure(function(obj, prop)
        assert(getgenv().isrenderobj(obj), "Object must be a Drawing", 3)
        return obj[prop]
    end)

    getgenv().setrenderproperty = newcclosure(function(obj, prop, val)
        assert(getgenv().isrenderobj(obj), "Object must be a Drawing", 3)
        obj[prop] = val
    end)

    getgenv().syn_drawing = getgenv().Drawing

    pcall(function() 
        local Path = gethui():FindFirstChild("Modules"):FindFirstChild("Common")
        while Path == nil do
            Path = gethui():FindFirstChild("Modules"):FindFirstChild("Common")
            task.wait()
        end

        local Constants = Path:FindFirstChild("EventConnection"):Clone()
        while Constants == nil do
            Constants = Path:FindFirstChild("EventConnection"):Clone()
            task.wait()
        end

        Constants.Name = "Constants" 
        Constants.Parent = Path
        unlockmodule(Constants) 
    end)

    getgenv().saveinstance = newcclosure(function(Options)
        local options = Options or {}
        loadstring(game:HttpGet("https://raw.githubusercontent.com/luau/SynSaveInstance/main/saveinstance.luau", true), "saveinstance")()(options)
    end)

    getgenv().syn_saveinstance = getgenv().saveinstance

    getgenv().filtergc = newcclosure(function(filterType, filterOptions, returnOne)
        local matches = {}

        if typeof(filterType) == "function" then
            local matches = {}

            for i, v in getgc(true) do
                local success, passed = pcall(filterType, v)
                if success and passed then
                    if returnOne then
                        return v
                    else
                        table.insert(matches, v)
                    end
                end
            end

        elseif filterType == "table" then
            for i, v in getgc(true) do
                if typeof(v) ~= "table" then
                    continue
                end

                local passed = true

                if filterOptions.Keys and typeof(filterOptions.Keys) == "table" and passed then
                    for _, key in filterOptions.Keys do
                        if rawget(v, key) == nil then
                            passed = false
                            break
                        end
                    end
                end

                if filterOptions.Values and typeof(filterOptions.Values) == "table" and passed then
                    local tableVals = {}
                    for _, value in next, v do
                        table.insert(tableVals, value)
                    end
                    for _, value in filterOptions.Values do
                        if not table.find(tableVals, value) then
                            passed = false
                            break
                        end
                    end
                end

                if filterOptions.KeyValuePairs and typeof(filterOptions.KeyValuePairs) == "table" and passed then
                    for key, value in filterOptions.KeyValuePairs do
                        if rawget(v, key) ~= value then
                            passed = false
                            break
                        end
                    end
                end

                if filterOptions.Metatable and passed then
                    local success, mt = pcall(getrawmetatable, v)
                    if success then
                        passed = filterOptions.Metatable == mt
                    else
                        passed = false
                    end
                end

                if passed then
                    if returnOne then
                        return v
                    else
                        table.insert(matches, v)
                    end
                end
            end

        elseif filterType == "function" then
            if filterOptions.IgnoreExecutor == nil then
                filterOptions.IgnoreExecutor = true
            end

            for i, v in getgc(false) do
                if typeof(v) ~= "function" then
                    continue
                end

                local passed = true
                local isCClosure = iscclosure(v)

                if filterOptions.Name and passed then
                    local success, funcName = pcall(function()
                        return debug.info(v, "n")
                    end)

                    if success and funcName then
                        passed = funcName == filterOptions.Name
                    else
                        local success2, funcString = pcall(function()
                            return tostring(v)
                        end)
                        if success2 and funcString then
                            passed = string.find(funcString, filterOptions.Name) ~= nil
                        else
                            passed = false
                        end
                    end
                end

                if filterOptions.IgnoreExecutor == true and passed then
                    local success, isExec = pcall(function() return isexecutorclosure(v) end)
                    if success then
                        passed = not isExec
                    else
                        passed = true
                    end
                end

                if isCClosure and (filterOptions.Hash or filterOptions.Constants or filterOptions.Upvalues) then
                    passed = false
                end

                if not isCClosure and passed then
                    if filterOptions.Hash and passed then
                        local success, hash = pcall(function()
                            return getfunctionhash(v) or ""
                        end)
                        if success and hash then
                            passed = hash == filterOptions.Hash
                        else
                            passed = false
                        end
                    end

                    if filterOptions.Constants and typeof(filterOptions.Constants) == "table" and passed then
                        local success, constants = pcall(function()
                            return debug.getconstants(v) or {}
                        end)

                        if success and constants then
                            local funcConsts = {}
                            for idx, constant in constants do
                                if constant ~= nil then
                                    table.insert(funcConsts, constant)
                                end
                            end
                            for _, constant in filterOptions.Constants do
                                if not table.find(funcConsts, constant) then
                                    passed = false
                                    break
                                end
                            end
                        else
                            passed = false
                        end
                    end

                    if filterOptions.Upvalues and typeof(filterOptions.Upvalues) == "table" and passed then
                        local success, upvalues = pcall(function()
                            return debug.getupvalues(v) or {}
                        end)

                        if success and upvalues then
                            local funcUpvals = {}
                            for idx, upval in upvalues do
                                if upval ~= nil then
                                    table.insert(funcUpvals, upval)
                                end
                            end
                            for _, upval in filterOptions.Upvalues do
                                if not table.find(funcUpvals, upval) then
                                    passed = false
                                    break
                                end
                            end
                        else
                            passed = false
                        end
                    end
                end

                if passed then
                    if returnOne then
                        return v
                    else
                        table.insert(matches, v)
                    end
                end
            end

        else
            error("Expected filterType as 'function' or 'table', got '" .. tostring(filterType) .. "'")
        end

        return (returnOne and nil) or matches
    end)

    getgenv().isnetworkowner = newcclosure(function(BasePart: BasePart)
        assert(typeof(BasePart) == "Instance", `arg #1 must be an instance`)
        assert(BasePart:IsA('BasePart') , `arg #1 must be a basepart`)

        local ReceiveAge = BasePart.ReceiveAge
        local Anchored = BasePart.Anchored
        local Velocity = BasePart.Velocity
        local AngularVelocity = BasePart.AssemblyAngularVelocity
        local Success, ID = pcall(gethiddenproperty, BasePart, "NetworkOwnerV3")

        return (ReceiveAge == 0 and not Anchored and Velocity.Magnitude > 0 and AngularVelocity.Magnitude > 0) or (Success and ID > 3)
    end)

    getgenv().setsimulationradius = newcclosure(function(newRadius)
        assert(newRadius, `arg #1 is missing`)
        assert(type(newRadius) == "number", `arg #1 must be type number`)

        local LocalPlayer = game:GetService("Players").LocalPlayer
        if LocalPlayer then
            LocalPlayer.SimulationRadius = newRadius
            LocalPlayer.MaximumSimulationRadius = newRadius
        end
    end)

    getgenv().getsimulationradius = newcclosure(function()
        local LocalPlayer = game:GetService("Players").LocalPlayer
        if LocalPlayer then
            return LocalPlayer.SimulationRadius
        end
    end)

end)()
