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

function _G.get_parced_data(...)
	local args
	if ... then
		args = _G.set_value_for_every_element(table.pack(...), true)
	else
		args = { -- Default args
			apcsGeneral = true,
			gensGeneral = true,
		}
	end
	
	local data = ""
	
	-- APCS
	
	if args.apcsGeneral then -- APCS General data
		data = data
			.. assert(parce_value(string.len(_G.APCSVERSION), 255, "APCS VERSION", ">I1"))
			.. assert(_G.APCSVERSION)
			.. assert(parce_value(_G.config.mode, 255, "APCS MODE", ">I1"))
			.. assert(parce_value(_G.tags.state, 1, "APCS STATE"))
	end
	
	-- Gens data
	
	if args.gensGeneral then -- gens General data
		local gens_data = ""
		local gen_drivers_count = 0
		for gen_driver in pairs(_G.drivers.gen) do
			if _G.tags.gen[gen_driver].elements.n > 0 then
				gen_drivers_count = gen_drivers_count + 1
				local gen_driver_data = assert(parce_value(_G.tags.gen[gen_driver].elements.n, 65535, "GENS", ">I2"))
				for gen_index = 1, _G.tags.gen[gen_driver].elements.n do
					gen_driver_data = gen_driver_data
						.. assert(parce_value(_G.tags.gen[gen_driver].data[gen_index].state, 1, "GEN STATE"))
						.. assert(parce_value(_G.tags.gen[gen_driver].data[gen_index].known_data) or "U")
						.. assert(parce_value(_G.tags.gen[gen_driver].data[gen_index].working) or "U")
						.. assert(parce_value(_G.tags.gen[gen_driver].data[gen_index].throttle, 255, "GEN THROTTLE", ">I1"))
				end
				gens_data = gens_data .. gen_driver_data
			end
		end
		
		data = data
			.. assert(parce_value(gen_drivers_count, 255, "GEN TYPES", ">I1"))
			.. assert(gens_data)
	end
	
	-- Storages (FS, ES, etc.)
	-- IN DEV
	--
	--if args.storagesGeneral then -- storages General data
	--	data = data
	--		.. assert(parce_value(_G.tags.all_storage, 18446744073709551615, "STORAGES: ALL STORAGE", ">I8"))
	--		.. assert(parce_value(_G.tags.all_max_storage, 18446744073709551615, "STORAGES: ALL MAX STORAGE", ">I8"))
	--end
	
	return data
end
