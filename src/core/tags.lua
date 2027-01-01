_G.tags = {
	state = "I",
	gen = {},
	FS = {},
	ES = {},
	networking = {
		addrs = {},
	},
	log = {},
}

local fullStates = {
	I = "Initing",
	O = "Operational",
	E = "Emergency",
	M = "Manual",
}

function _G.stateToFull()
	return fullStates[_G.tags.state] or "Unknown"
end
