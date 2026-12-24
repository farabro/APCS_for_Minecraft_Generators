_G.modules.physical = {}
_G.tags.physical = {
	keyboard = {
		keys = {
			[18] = "E",
			[19] = "R",
			[24] = "O",
			[46] = "C",
			[50] = "M",
		},
	},
}


-- keysData = {
--   keyName = {
--     isNeedTwoPressToActivate,
--     TimeOut, -- working if isNeedTwoPressToActivate == true
--   },
-- }
local keysData = {
	E = {
		false,
	},
	R = {
		true,
		15,
	},
	C = {
		true,
		15,
	},
	O = {
		true,
		60,
	},
	M = {
		true,
		15,
	},
}

local function processAction(actionFunc, state, ...)
	if keysData[state][1] then
		if keysData[state][3] and computer.uptime() - keysData[state][3] <= keysData[state][2] then
			actionFunc(state, ...)
		else
			keysData[state][3] = computer.uptime()
		end
	end
end

function _G.modules.physical.process_keyboard_act(event)
	_G.set_state(
		_G.tags.physical.keyboard.keys[event[4]],
		event[5],
		_G.config.physical.users_can.set_state,
		_G.config.physical.users_can.reset_state,
		_G.config.physical.su,
		processAction
	)
end

function _G.modules.physical.init()
	_G.config.physical.su = set_value_for_every_element(_G.config.physical.su, true)
end
