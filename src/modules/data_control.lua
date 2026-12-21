local function parce_value(value, maxValueLen, value_displayName, fmt)
	local valueLen
	if type(value) == "string" then
		valueLen = string.len(value)
	elseif type(value) == "number" then
		valueLen = value
		value = string.pack(fmt, value)
	elseif type(value) == "boolean" then
		return (value and "1" or "0")
	else
		return nil, "Unknown type " .. type(value) .. " (modules/data_control.lua/parce_value func)"
	end
	assert(maxValueLen, "There's no maxValueLen")
	if valueLen > maxValueLen then return nil, "TOO BIG (" .. tostring(valueLen) .. ") " .. value_displayName .. " VALUE (" .. tostring(value) .. ")" end
	
	return value
end

function _G.get_parced_data()
	local data = 
		   assert(parce_value(string.len(_G.APCSVERSION), 255, "APCS VERSION", ">I1"))
		.. assert(_G.APCSVERSION)
		.. assert(parce_value(_G.tags.state, 1, "APCS STATE"))
	
	local gens_data = ""
	local gen_drivers_count = 0
	for gen_driver in pairs(_G.drivers.gen) do
		if _G.tags.gen[gen_driver].elements.n > 0 then
			gen_drivers_count = gen_drivers_count + 1
			local gen_driver_data = assert(parce_value(_G.tags.gen[gen_driver].elements.n, 65535, "GENS", ">I2"))
			for gen_index = 1, _G.tags.gen[gen_driver].elements.n do
				gen_driver_data = gen_driver_data
					.. assert(parce_value(_G.tags.gen[gen_driver].data[gen_index].state, 1, "GEN STATE"))
					.. assert(parce_value(_G.tags.gen[gen_driver].data[gen_index].known_data))
					.. assert(parce_value(_G.tags.gen[gen_driver].data[gen_index].working) or "U")
					.. assert(parce_value(_G.tags.gen[gen_driver].data[gen_index].throttle, 255, "GEN THROTTLE", ">I1") or "U")
			end
			gens_data = gens_data .. gen_driver_data
		end
	end
	
	data = data
		.. assert(parce_value(gen_drivers_count, 255, "GEN TYPES", ">I1"))
		.. assert(gens_data)
	
	return data
end
