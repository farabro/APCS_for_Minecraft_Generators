_G.modules.physical = {}
_G.tags.physical = {
	keyboard = {
		keys = {
			[18] = "E",
			[19] = "R",
			[24] = "O",
			[46] = "C",
			[50] = "M",
			[200] = "UP",
			[203] = "LEFT",
			[205] = "RIGHT",
			[208] = "DOWN",
		},
	},
	redirectAllToDisplay = false,
}

-- keysData = {
--   keyName = {
--     act, -- next will be for set_state (0)
--     isNeedTwoPressToActivate,
--     TimeOut, -- working if isNeedTwoPressToActivate == true
--   },
-- }
-- acts:
--   0 -- set_state or reset_state
--   1 -- display module

local keysData = {
	E = {
		0,
		false,
	},
	R = {
		0,
		true,
		15,
	},
	C = {
		0,
		true,
		15,
	},
	O = {
		0,
		true,
		60,
	},
	M = {
		0,
		true,
		15,
	},
	UP = {
		1,
	},
	LEFT = {
		1,
	},
	DOWN = {
		1,
	},
	RIGHT = {
		1,
	},
}


local function processAction(actionFunc, state, ...)
	if keysData[state] then
		if keysData[state][2] then
			if keysData[state][4] and computer.uptime() - keysData[state][4] <= keysData[state][3] then
				actionFunc(state, ...)
			else
				keysData[state][4] = computer.uptime()
			end
		else
			actionFunc(state, ...)
		end
	else
		actionFunc(state, ...)
	end
end

function _G.modules.physical.process_keyboard_act(event)
	local key = _G.tags.physical.keyboard.keys[event[4]]
	if _G.tags.physical.redirectAllToDisplay and not (key and keysData[key][1] == 1) then
		if event[3] then 
			local ok, nkey = pcall(string.char, event[3])
			if not ok then return false
			else key = nkey end
		else return false end
		
		_G.modules.display.redirect(key, event[5])
		return true
	end
	
	if not key then return false end
	
	if keysData[key][1] == 0 then
		_G.set_state(
			key,
			event[5],
			_G.config.physical.users_can.set_state,
			_G.config.physical.users_can.reset_state,
			_G.config.physical.su,
			processAction
		)
	elseif keysData[key][1] == 1 then
		if key == "LEFT" then
			_G.modules.display.ToLeftTab(event[5])
		elseif key == "RIGHT" then
			_G.modules.display.ToRightTab(event[5])
		end
	end
	
	return true
end

function _G.modules.physical.init()
	_G.config.physical.su = set_value_for_every_element(_G.config.physical.su, true)
	
	_G.sub_to_event("key_up", _G.modules.physical.process_keyboard_act)
end
