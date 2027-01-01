_G.modules.display = {}
_G.tags.display = {
	inited = false,
}

local resolution_values = {
	min = {50, 16},
}

local access = {
	{read=true, write=false, su_write=false},
	{read=_G.config.display.users_can.log.read, write=false, su_write=false},
	{read=_G.config.display.users_can.config.read, write=_G.config.display.users_can.config.write, su_write=true},
	{read=false, write=false, su_write=true},
	{read=false, write=false, su_write=true},
}

local colorForState = {
	I = 0x2196F3,
	O = 0x4CAF50,
	E = 0xE74C3C,
	M = 0xF1C40F,
}

local function canReadTab(tab, user)
	return _G.config.physical.su[user] or access[tab].read
end

local function canWriteTab(tab, user)
	return _G.config.physical.su[user] and access[tab].su_write or access[tab].write
end

local function clearPage()
	_G.tags.display.gpu.fill(
		_G.tags.display.grid[2]+1,
		_G.tags.display.grid[1]+1,
		_G.tags.display.resolution[1]-_G.tags.display.grid[2]-1,
		_G.tags.display.resolution[2]-_G.tags.display.grid[1]-1,
		" "
	)
end

local function createTabLine(y, tabs, nowTab)
	local x = 1
	
	for tab = 1, tabs.n do
		if tab == nowTab then
			local lastBackground = 0x000000 -- Black
			if _G.tags.display.depth >= 4 then
				lastBackground = _G.tags.display.gpu.getBackground()
				_G.tags.display.gpu.setBackground(0xFF0000) -- Red
			elseif tab > 1 then
				_G.tags.display.gpu.set(x-1, y, ">")
			end
			
			for str = 1, tabs[tab][2] do
				_G.tags.display.gpu.set(x, y, string.sub(tabs[tab][1], str, str))
				x = x + 1
			end
			
			if _G.tags.display.depth >= 4 then
				_G.tags.display.gpu.setBackground(lastBackground)
			elseif tab < tabs.n then
				_G.tags.display.gpu.set(x, y, "<")
			end
		else
			for str = 1, tabs[tab][2] do
				_G.tags.display.gpu.set(x, y, string.sub(tabs[tab][1], str, str))
				x = x + 1
			end
			_G.tags.display.gpu.set(x, y, " ")
		end
		x = x + 1
	end
end

function _G.modules.display.ToRightTab(user)
	if not _G.tags.display.inited then return false, "Init module before do it!" end
	if _G.tags.display.nowTab[1] == _G.tags.display.tabs.n then return true end
	local lastTab = tonumber(_G.tags.display.nowTab[1])
	
	local exiting = false
	_G.tags.display.nowTab[2] = 1
	repeat
		_G.tags.display.nowTab[1] = _G.tags.display.nowTab[1] + 1
		exiting = canReadTab(_G.tags.display.nowTab[1], user)
	until exiting or _G.tags.display.nowTab[1] >= _G.tags.display.tabs.n
	
	if exiting and lastTab ~= _G.tags.display.nowTab[1] then
		local func = _G.tags.display.tabs[lastTab].exit
		if func then func() end
		clearPage()
		
		_G.tags.display.nowTabData = {}
		local func = _G.tags.display.tabs[_G.tags.display.nowTab[1]].init
		if func then func() end
		
		createTabLine(1, _G.tags.display.tabs, _G.tags.display.nowTab[1])
		_G.tags.display.gpu.bitblt()
		
		return true
	else
		return false, "Access Denied"
	end
end

function _G.modules.display.ToLeftTab(user)
	if not _G.tags.display.inited then return false, "Init module before do it!" end
	if _G.tags.display.nowTab[1] == 1 then return true end
	local lastTab = tonumber(_G.tags.display.nowTab[1])
	
	local exiting = false
	_G.tags.display.nowTab[2] = 1
	repeat
		_G.tags.display.nowTab[1] = _G.tags.display.nowTab[1] - 1
		exiting = canReadTab(_G.tags.display.nowTab[1], user)
	until exiting or _G.tags.display.nowTab[1] <= 1
	
	if exiting and lastTab ~= _G.tags.display.nowTab[1] then
		local func = _G.tags.display.tabs[lastTab].exit
		if func then func() end
		clearPage()
		
		_G.tags.display.nowTabData = {}
		local func = _G.tags.display.tabs[_G.tags.display.nowTab[1]].init
		if func then func() end
		
		createTabLine(1, _G.tags.display.tabs, _G.tags.display.nowTab[1])
		_G.tags.display.gpu.bitblt()
		
		return true
	else
		return false, "Access Denied"
	end
end

function _G.modules.display.redirect(key, user)
	if not _G.tags.display.inited then return false, "Init module before do it!" end
	if not key then return false, "Key? There's no one..." end
	canWriteTab(_G.tags.display.nowTab[1], user)
	
	local func = _G.tags.display.tabs[_G.tags.display.nowTab[1]].process
	if func then func(key, user) end
end

local function writeToLeftStuff(y, text)
	for x = 1, #text do
		_G.tags.display.gpu.set(x, y, string.sub(text, x, x))
	end
end

local function clearLeftStuff(y)
	for x = 1, _G.tags.display.grid[2]-1 do
		_G.tags.display.gpu.set(x, y, " ")
	end
end

local function updateLeftStuff()
	if _G.tags.state ~= _G.tags.display.displayedState then
		_G.tags.display.displayedState = _G.tags.state
		clearLeftStuff(_G.tags.display.grid[1]+2)
		writeToLeftStuff(_G.tags.display.grid[1]+2, "  " .. _G.stateToFull())
		
		if _G.tags.display.depth >= 4 and colorForState[_G.tags.state] then
			local lastBackground = _G.tags.display.gpu.setBackground(colorForState[_G.tags.state])
			_G.tags.display.gpu.set(2, _G.tags.display.grid[1]+2, " ")
			_G.tags.display.gpu.setBackground(lastBackground)
		end
		
		_G.tags.display.gpu.bitblt()
	end
end

function _G.modules.display.init()
	if _G.config.display.enabled then
		_G.tags.display.gpuAddr = component.list("gpu")()
		if _G.tags.display.gpuAddr then
			_G.tags.display.gpu = component.proxy(_G.tags.display.gpuAddr)
			log.buffer.add({1, "GPU added\n  Addr: " .. _G.tags.display.gpuAddr})
		else
			_G.tags.display.gpu = nil
			log.buffer.add({5, "Display module is enabled, but GPU hasn't been found"})
			log.buffer.add({4, "Display module wanna sleep! Developer of this module too"})
			
			return false, "GPU hasn't been found"
		end
		
		if _G.config.display.screen_addr then
			log.buffer.add({1, "Setting screen " .. _G.config.display.screen_addr .. " as main display..."})
			
			if _G.tags.display.gpu.getScreen() ~= _G.config.display.screen_addr then
				if component.invoke(_G.config.display.display_addr, "type") == "screen" then
					local ok, result = _G.tags.display.gpu.bind(_G.config.display.screen_addr, true)
					if ok then
						log.buffer.add({2, "Screen " .. _G.config.display.screen_addr .. " has been successfully set as main screen"})
					else
						log.buffer.add({5, "Screen " .. _G.config.display.screen_addr .. " hasn't been set as main screen. Err: " .. (result or "Unknown")})
						log.buffer.add({3, "We will use auto-detected screen for display module"})
					end
				else
					log.buffer.add({5, "'Screen' " .. _G.config.display.screen_addr .. " isn't screen or isn't exist"})
				end
			else
				log.buffer.add({1, "So... Screen has been main forever. Nothing new"})
			end
		end
		
		local gpuMaxResolution = table.pack(_G.tags.display.gpu.maxResolution())
		if type(_G.config.display.resolution) == "string" then
			if _G.config.display.resolution == "min" then
				_G.tags.display.resolution = resolution_values.min
			elseif _G.config.display.resolution == "max" then
				_G.tags.display.resolution = gpuMaxResolution
			end
		elseif type(_G.config.display.resolution) == "table" then
			_G.tags.display.resolution = {}
			for i = 1, 2 do
				if type(_G.config.display.resolution[i]) == "string" then
					if _G.config.display.resolution[i] == "min" then
						_G.tags.display.resolution[i] = resolution_values.min[i]
					elseif _G.config.display.resolution[i] == "max" then
						_G.tags.display.resolution[i] = gpuMaxResolution[i]
					end
				elseif type(_G.config.display.resolution[i]) == "number" then
					_G.tags.display.resolution[i] = _G.config.display.resolution[i]
				else
					log.buffer.add({3, "GPU Resolution No." .. tostring(i) .. " at display config has unknown type of values! We will using max"})
					_G.tags.display.resolution[i] = gpuMaxResolution[i]
				end
			end
		end
		
		local gpuResolutionNow = table.pack(_G.tags.display.gpu.getResolution())
		log.buffer.add({1, "GPU Resolution: " .. tostring(_G.tags.display.resolution[1]) .. "x" .. tostring(_G.tags.display.resolution[2])})
		if gpuResolutionNow[1] ~= _G.tags.display.resolution[1] or gpuResolutionNow[2] ~= _G.tags.display.resolution[2] then
			local ok, result = _G.tags.display.gpu.setResolution(_G.tags.display.resolution[1], _G.tags.display.resolution[2])
			if ok then
				log.buffer.add({1, "GPU Resolution has been successfully setted for screen!"})
			else
				log.buffer.add({5, "GPU Resolution hasn't been setted for screen at display module..."})
				log.buffer.add({4, "Display module wanna sleep! Developer of this module too"})
				
				return false, "GPU Resolution setting failed"
			end
		else
			log.buffer.add({1, "GPU Resolution hasn't been edited"})
		end
		
		_G.tags.display.depth = _G.tags.display.gpu.getDepth()
		log.buffer.add({1, "GPU Depth: " .. tostring(_G.tags.display.depth)})
		
		_G.tags.display.buffer = _G.tags.display.gpu.allocateBuffer()
		_G.tags.display.gpu.setActiveBuffer(_G.tags.display.buffer)
		log.buffer.add({1, "GPU Buffer has been created and setted as main: " .. tostring(_G.tags.display.buffer)})
		
		log.buffer.add({1, "Crearning Screen..."})
		_G.tags.display.gpu.fill(1, 1, _G.tags.display.resolution[1], _G.tags.display.resolution[2], " ")
		
		log.buffer.add({1, "Creating grid..."})
		_G.tags.display.grid = {
			3,
			15,
		}
		
		for x = 1, _G.tags.display.resolution[1] do
			_G.tags.display.gpu.set(x, _G.tags.display.grid[1], "-")
		end
		
		for y = _G.tags.display.grid[1], _G.tags.display.resolution[2] do
			_G.tags.display.gpu.set(_G.tags.display.grid[2], y, "|")
		end
		_G.tags.display.gpu.set(_G.tags.display.grid[2], _G.tags.display.grid[1], "+")
		
		local function devInit()
			local text = "This page is in dev. Sorry"
			local y = _G.tags.display.grid[1] + 1
			for x = 1, #text do
				_G.tags.display.gpu.set(x+_G.tags.display.grid[2], y, string.sub(text, x, x))
			end
		end
		
		log.buffer.add({1, "Creating tabs..."})
		_G.tags.display.tabs = {
			{
				"Info", 4,
				{
					{
						"APCS", 4,
					},
					{
						"Gens", 4,
					},
					{
						"Storages", 8,
					},
					size = 16,
				},
				init=devInit, -- FIXME: THIS
			},
			{
				"Log", 3,
				nil,
				init=devInit, -- FIXME: THIS
			},
			{
				"Config", 6,
				nil,
				init=devInit, -- FIXME: THIS
			},
			{
				"Upgrade", 7,
				nil,
				init=devInit, -- FIXME: THIS
			},
			{
				"Console", 7,
				nil,
				init = function()
					_G.tags.display.nowTabData[1] = ""
					_G.tags.display.nowTabData[2] = _G.tags.display.grid[2]+1
					_G.tags.display.nowTabData[3] = _G.tags.display.resolution[2] - 5
					_G.tags.display.nowTabData[4] = _G.tags.display.nowTabData[2]
					_G.tags.display.nowTabData[5] = _G.tags.display.nowTabData[3]
					
					_G.tags.physical.redirectAllToDisplay = true
					log.buffer.add({1, "Now, physical events will be redirect to display module"})
				end,
				exit = function()
					_G.tags.physical.redirectAllToDisplay = false
					log.buffer.add({1, "Now, physical events will be don't redirect to display module"})
				end,
				process = function(key, user)
					if not canWriteTab(5, user) then return end
					if key == "\13" and _G.tags.display.nowTabData[1] then -- ENTER
						log.buffer.add({2, "[CONSOLE]\n  User: " .. (user or "Unknown") .. "\n  Command: " .. _G.tags.display.nowTabData[1]})
						
						local func, code_err = load(_G.tags.display.nowTabData[1])
						local ok, result
						if func then
							ok, result = pcall(func)
							
							_G.tags.display.gpu.fill(
								_G.tags.display.grid[2]+1,
								_G.tags.display.grid[1]+1,
								_G.tags.display.resolution[1]-_G.tags.display.grid[2]-1,
								_G.tags.display.resolution[2]-_G.tags.display.grid[1]-8,
								" "
							)
							
							if ok then
								log.buffer.add({2, "[CONSOLE] Congrats! Successfully console action"})
								log.buffer.add({1, "[CONSOLE] Output: " .. (result or "")})
							else
								log.buffer.add({5, "[CONSOLE] Console action is failed...\n  Output: " .. (result or "")})
							end
						else
							log.buffer.add({5, "[CONSOLE] Bad code! " .. (code_err or "")})
							result = code_err
						end
						
						if result then
							ok, result = pcall(tostring, result)
							if ok then
								local x = _G.tags.display.grid[2]+1
								local y = _G.tags.display.grid[1]+1
								for strNumber = 1, #result do
									str = string.sub(result, strNumber, strNumber)
									_G.tags.display.gpu.set(x, y, str)
									x = x + 1
									if x > _G.tags.display.resolution[1] then
										x = _G.tags.display.grid[2]+1
										y = math.min(_G.tags.display.resolution[2] - 7, y + 1)
									end
								end
							end
						end
						
						_G.tags.display.nowTabData[2] = _G.tags.display.nowTabData[4]
						_G.tags.display.nowTabData[3] = _G.tags.display.nowTabData[5]
						_G.tags.display.nowTabData[1] = ""
						
						_G.tags.display.gpu.bitblt()
					elseif key == "\8" then -- Backspace
						if _G.tags.display.nowTabData[1] == "" then return end
						_G.tags.display.nowTabData[1] = string.sub(_G.tags.display.nowTabData[1], 1, #_G.tags.display.nowTabData[1] - 1)
						_G.tags.display.nowTabData[2] = _G.tags.display.nowTabData[2] - 1
						if _G.tags.display.nowTabData[2] < 1 then
							_G.tags.display.nowTabData[2] = _G.tags.display.resolution[1]
							_G.tags.display.nowTabData[3] = _G.tags.display.nowTabData[3] - 1
						end
						_G.tags.display.gpu.set(_G.tags.display.nowTabData[2], _G.tags.display.nowTabData[3], " ")
						
						_G.tags.display.gpu.bitblt()
					elseif key ~= "\0" and key then
						if _G.tags.display.nowTabData[1] == "" then clearPage() end
						_G.tags.display.nowTabData[1] = _G.tags.display.nowTabData[1] .. key
						
						_G.tags.display.gpu.set(_G.tags.display.nowTabData[2], _G.tags.display.nowTabData[3], key)
						_G.tags.display.nowTabData[2] = _G.tags.display.nowTabData[2] + 1
						if _G.tags.display.nowTabData[2] > _G.tags.display.resolution[1] then
							_G.tags.display.nowTabData[2] = _G.tags.display.grid[2]+1
							_G.tags.display.nowTabData[3] = math.min(_G.tags.display.resolution[2], _G.tags.display.nowTabData[3] + 1)
						end
						
						_G.tags.display.gpu.bitblt()
					end
				end
			},
			size = 27,
			n = 5,
		}
		_G.tags.display.nowTab = {1, 1}
		_G.tags.display.nowTabData = {}
		
		createTabLine(1, _G.tags.display.tabs, _G.tags.display.nowTab[1])
		devInit() -- FIXME: THIS
		
		log.buffer.add({1, "Creating left screen stuff"})
		writeToLeftStuff(_G.tags.display.grid[1]+1, "APCS State")
		writeToLeftStuff(_G.tags.display.grid[1]+4, "APCS Version")
		writeToLeftStuff(_G.tags.display.grid[1]+5, "  " .. string.sub(_G.APCSVERSION, 1, 12))
		
		updateLeftStuff()
		
		log.buffer.add({1, "Adding update left screen func to every-cycle actions"})
		table.insert(
			_G.cycle_subs,
			updateLeftStuff
		)
		
		_G.tags.display.gpu.bitblt()
		_G.tags.display.inited = true
		return true
	else
		return false, "display module isn't enabled"
	end
end
