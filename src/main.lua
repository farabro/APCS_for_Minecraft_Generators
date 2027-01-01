-- Pre-Cycle Actions

-- Var
local mode
local ok
local result
local elements_count
local disactivated_state
local gens_in_E_state = {}
local gens_in_M_state = {}

-- Func

function _G.stop_all_gens()
	log.buffer.add({2, "Send signal to stop all gens"})
	for gen_driver in pairs(_G.drivers.gen) do
		local elements_count = #_G.tags.gen[gen_driver].elements
		for gen_index = 1, elements_count do
			stop_gen(gen_driver, gen_index)
		end
	end
	log.buffer.add({2, "Stop signal has been sended to all gens"})
end

function _G.stop_gen(gen_driver, gen_index) 
	local ok, result = pcall(_G.drivers.gen[gen_driver].stop, gen_index)
	if ok then
		_G.tags.gen[gen_driver].data[gen_index].state = "S"
		log.buffer.add({1, "Stop signal has been sended to generator (" .. gen_driver .. ") #" .. tostring(gen_index)})
	else
		log.buffer.add({5, "Stop signal hasn't been sended to generator (" .. gen_driver .. ") #" .. tostring(gen_index) .. " reason: " .. (type(result)~=nil and tostring(result) or "Unkown")})
	end
end

function _G.start_gen(gen_driver, gen_index)
	local ok = pcall(_G.drivers.gen[gen_driver].start, gen_index)
	if ok then
		_G.tags.gen[gen_driver].data[gen_index].state = "W"
		log.buffer.add({1, "Start signal has been sended to generator (" .. gen_driver .. ") #" .. tostring(gen_index)})
	else
		log.buffer.add({5, "Start signal hasn't been sended to generator (" .. gen_driver .. ") #" .. tostring(gen_index)})
	end
end

function _G.check_perms(doing, user, perm_table, su_table)
	if su_table[user] then
		return true
	else
		return perm_table[doing]
	end
end

function _G.reset_gen_state(gen_driver, gen_index)
	if _G.tags.gen[gen_driver].data[gen_index].working == true then
		_G.tags.gen[gen_driver].data[gen_index].state = "W"
	elseif _G.tags.gen[gen_driver].data[gen_index].working == false then
		_G.tags.gen[gen_driver].data[gen_index].state = "S"
	end
end

_G.set_state = {
	default_decorator = function(actionFunc, ...) actionFunc(...) end,
	default_actions = {
		E = function(state, user, perm_table, perm_reset_table, su_table)
			_G.tags.state = "E"
			log.buffer.add({4, "Emergency mode has been activated by " .. user})
			_G.stop_all_gens()
			computer.beep(500)
		end,
		
		M = function(state, user, perm_table, perm_reset_table, su_table)
			_G.tags.state = "M"
			log.buffer.add({4, "Manual mode has been activated by " .. user})
			computer.beep(1000)
		end,
		
		C = function(state, user, perm_table, perm_reset_table, su_table)
			log.buffer.add({4, "Shutdown has been activated by " .. user})
			_G.stop_all_gens()
			computer.beep(1000, 0.2)
			computer.shutdown()
		end,
		
		R = function(state, user, perm_table, perm_reset_table, su_table)
			log.buffer.add({4, "Reboot has been activated by " .. user})
			_G.stop_all_gens()
			computer.beep(2000, 0.5)
			computer.shutdown(true)
		end,
		
		O = function(state, user, perm_table, perm_reset_table, su_table)
			disactivated_state = _G.tags.state
			if disactivated_state == "O" then
				if _G.check_perms("E", user, perm_reset_table, su_table) then
					for gen in pairs(gens_in_E_state) do
						_G.reset_gen_state(gen[1], gen[2])
					end
					gens_in_E_state = {}
				end
				
				if _G.check_perms("M", user, perm_reset_table, su_table) then
					for gen in pairs(gens_in_M_state) do
						_G.reset_gen_state(gen[1], gen[2])
					end
					gens_in_M_state = {}
				end
				
				disactivated_state = "Individial Generators"
			else 
				_G.tags.state = "O"
			end
			log.buffer.add({4, disactivated_state .. " State has been disactivated by " .. user})
			disactivated_state = nil
			computer.beep(1500)
		end,
	},
	
	default_safeActions = {}, -- O (reset) is safe action anyway
}

setmetatable(
	_G.set_state,
	{
		__call = function(self, state, user, perm_table, perm_reset_table, su_table, decorator, actions, safeActions)
			actions = actions or self.default_actions
			safeActions = safeActions or self.default_safeActions
			decorator = decorator or self.default_decorator
			
			if not actions[state] then return end
			if _G.tags.state ~= "E" then
				if _G.tags.state ~= state and _G.check_perms(state, user, perm_table, su_table) then
					decorator(actions[state] or self.default_actions[state], state, user, perm_table, perm_reset_table, su_table)
				end
			end
			if state == "O" and _G.check_perms(_G.tags.state, user, perm_reset_table, su_table) then
				decorator(actions.O or self.default_actions.O, state, user, perm_table, perm_reset_table, su_table)
			elseif safeActions[state] and _G.check_perms(state, user, perm_table, su_table) then
				decorator(actions[state] or self.default_actions[state], state, user, perm_table, perm_reset_table, su_table)
			end
		end,
	}
)

_G.events_subs = {}
_G.cycle_subs = {}

function _G.sub_to_event(event_name, func)
	if not func or not event_name then return false end
	if _G.events_subs[event_name] then
		_G.events_subs[event_name].n = _G.events_subs[event_name].n + 1
		_G.events_subs[event_name][_G.events_subs[event_name].n] = func
	else
		_G.events_subs[event_name] = {func, n=1}
	end
end

-- Main Cycle

return function()
	local ok_main, result_main = pcall(function()
		log.buffer.add({1, "Initialization main cycle"})
		
		log.buffer.add({1, "Setting pre-start gens data..."})
		for gen_driver in pairs(_G.drivers.gen) do
			log.buffer.add({1, "Setting pre-start data for " .. tostring(gen_driver) .. " gens type..."})
			
			_G.tags.gen[gen_driver].elements.n = #_G.tags.gen[gen_driver].elements
			if _G.tags.gen[gen_driver].elements.n > 0 then
				for gen_index = 1, _G.tags.gen[gen_driver].elements.n do
					local ok, result = pcall(_G.drivers.gen[gen_driver].get_data, gen_index)
					_G.tags.gen[gen_driver].data[gen_index].known_data = true
					_G.reset_gen_state(gen_driver, gen_index)
				end
			end
		end
		
		log.buffer.add({1, "Setting default FS data..."})
		for FS_driver in pairs(_G.drivers.FS) do
			log.buffer.add({1, "Setting default data for " .. tostring(FS_driver) .. " FS type..."})
			
			_G.tags.FS[FS_driver].elements.n = #_G.tags.FS[FS_driver].elements
			if _G.tags.FS[FS_driver].elements.n > 0 then
				for FS_index = 1, _G.tags.FS[FS_driver].elements.n do
					_G.tags.FS[FS_driver].data[FS_index].known_data = true
				end
			end
		end
		
		log.buffer.add({1, "Setting default ES data..."})
		for ES_driver in pairs(_G.drivers.ES) do
			log.buffer.add({1, "Setting default data for " .. tostring(ES_driver) .. " ES type..."})
			
			_G.tags.ES[ES_driver].elements.n = #_G.tags.ES[ES_driver].elements
			if _G.tags.ES[ES_driver].elements.n > 0 then
				for ES_index = 1, _G.tags.ES[ES_driver].elements.n do
					_G.tags.ES[ES_driver].data[ES_index].known_data = true
				end
			end
		end
		
		local time_now
		local all_storage_for_gen
		local all_max_storage_for_gen
		local time_sleep = _G.config.time_sleep
		local event = {n = 0}
		
		log.buffer.add({2, "Successfully main cycle initiate! Starting main cycle..."})
		log.buffer.push()
		
		local start_cycle_time = computer.uptime()
		while true do
			if event.n > 0 and events_subs[event[1]] then
				for sub = 1, events_subs[event[1]].n do
					events_subs[event[1]][sub](event)
				end
			end
			
			time_now = computer.uptime()
			time_elpased = time_now - start_cycle_time
			if time_elpased >= time_sleep then
				start_cycle_time = time_now
				
				
				if _G.config.mode == 1 then
					_G.tags.all_storage = {}
					_G.tags.all_max_storage = {}
					for FS_driver in pairs(_G.drivers.FS) do
						if _G.tags.FS[FS_driver].elements.n > 0 then
							for FS_index = 1, _G.tags.FS[FS_driver].elements.n do
								local ok, result = pcall(_G.drivers.FS[FS_driver].get_data, FS_index)
								if ok then
									if _G.tags.FS[FS_driver].data[FS_index].known_data == false then
										log.buffer.add({2, "We have FS (" .. FS_driver .. ") #" .. tostring(FS_index) .. " data again"})
										_G.tags.FS[FS_driver].data[FS_index].known_data = true
									end
									
									_G.tags.all_max_storage[_G.tags.FS[FS_driver].data[FS_index].fluid_type] = _G.tags.all_max_storage[_G.tags.FS[FS_driver].data[FS_index].fluid_type] or 0 + _G.tags.FS[FS_driver].data[FS_index].max_fluid
									_G.tags.all_storage[_G.tags.FS[FS_driver].data[FS_index].fluid_type] = _G.tags.all_storage[_G.tags.FS[FS_driver].data[FS_index].fluid_type] or 0 + _G.tags.FS[FS_driver].data[FS_index].fluid
								elseif _G.tags.FS[FS_driver].data[FS_index].known_data ~= false then
									log.buffer.add({5, "Get FS (" .. FS_driver .. ") #" .. tostring(FS_index) .. " Data Error: " .. (result or "Unkown")})
									_G.tags.FS[FS_driver].data[FS_index].known_data = false
									
									if result == "no such component" then
										log.buffer.add({4, "FS informational line hasn't signal"})
									end
								end
							end
						end
					end
				elseif _G.config.mode == 2 then
					_G.tags.all_storage = 0
					_G.tags.all_max_storage = 0
					for ES_driver in pairs(_G.drivers.ES) do
						if _G.tags.ES[ES_driver].elements.n > 0 then
							for ES_index = 1, _G.tags.ES[ES_driver].elements.n do
								local ok, result = pcall(_G.drivers.ES[ES_driver].get_data, ES_index)
								if ok then
									if _G.tags.ES[ES_driver].data[ES_index].known_data == false then
										log.buffer.add({2, "We have ES (" .. ES_driver .. ") #" .. tostring(ES_index) .. " data again"})
										_G.tags.ES[ES_driver].data[ES_index].known_data = true
									end
									
									_G.tags.all_max_storage = _G.tags.all_max_storage + _G.tags.ES[ES_driver].data[ES_index].max_power
									_G.tags.all_storage = _G.tags.all_storage + _G.tags.ES[ES_driver].data[ES_index].power
								elseif _G.tags.ES[ES_driver].data[ES_index].known_data ~= false then
									log.buffer.add({5, "Get ES (" .. ES_driver .. ") #" .. tostring(ES_index) .. " Data Error: " .. (result or "Unkown")})
									_G.tags.ES[ES_driver].data[ES_index].known_data = false
									
									if result == "no such component" then
										log.buffer.add({4, "ES informational line hasn't signal"})
									end
								end
							end
						end
					end
				end
				
				
				for gen_driver in pairs(_G.drivers.gen) do
					if _G.tags.gen[gen_driver].elements.n > 0 then
						for gen_index = 1, _G.tags.gen[gen_driver].elements.n do
							local ok, result = pcall(_G.drivers.gen[gen_driver].get_data, gen_index)
							if not ok then
								if _G.tags.gen[gen_driver].data[gen_index].known_data ~= false then
									log.buffer.add({5, "Get Generator (" .. gen_driver .. ") #" .. tostring(gen_index) .. " Data Error: " .. (result or "Unkown")})
									_G.tags.gen[gen_driver].data[gen_index].known_data = false
									
									_G.tags.gen[gen_driver].data[gen_index].state = "E"
									if result == "no such component" then
										log.buffer.add({4, "Generator informational line hasn't signal"})
									else
										log.buffer.add({4, "Attempt to initiate an E-STOP..."})
										local ok, result = pcall(_G.drivers.gen[gen_driver].stop, gen_index)
										if ok then
											log.buffer.add({2, "E-STOP has been successfully (that’s not certain). Working status may be unkown anyway"})
										else
											log.buffer.add({5, "E-STOP has been unsuccessfully"})
										end
									end
								end
							else
								if _G.tags.gen[gen_driver].data[gen_index].known_data == false then
									log.buffer.add({2, "We have generator (" .. gen_driver .. ") #" .. tostring(gen_index) .. " data again"})
									_G.tags.gen[gen_driver].data[gen_index].known_data = true
								end
								
								if _G.tags.state == "E" or _G.tags.gen[gen_driver].data[gen_index].state == "E" then
									if _G.tags.gen[gen_driver].data[gen_index].working then
										local ok, result = pcall(_G.drivers.gen[gen_driver].stop, gen_index)
										log.buffer.add({
											ok and 3 or 5,
											"Generator (" .. gen_driver .. ") #" .. tostring(gen_index) .. " has been manually started, but mode now is Emergency. E-Stop the gen is "
												.. (ok and "successfully" or ("unsuccessfully. Error: " .. result))
										})
									end
								else
									-- Generator State
									if _G.tags.gen[gen_driver].data[gen_index].working == true and _G.tags.gen[gen_driver].data[gen_index].state == "S" then
										log.buffer.add({4, "Generator (" .. gen_driver .. ") #" .. tostring(gen_index) .. " state set to E"})
										log.buffer.add({1, "GENERATOR DATA\n  working: " .. tostring(_G.tags.gen[gen_driver].data[gen_index].working) .. "\n  state (was): " .. (_G.tags.gen[gen_driver].data[gen_index].state or "unkown")})
										_G.tags.gen[gen_driver].data[gen_index].state = "E"
										table.insert(gens_in_E_state, {gen_driver, gen_index})
										
										pcall(_G.drivers.gen[gen_driver].stop, gen_index)
									end
									
									if _G.tags.gen[gen_driver].data[gen_index].state ~= "M" and _G.tags.state ~= "M" then
										-- PID Mode
										mode = _G.tags.gen[gen_driver].data[gen_index].mode or _G.config.mode
										if mode == 1 then
											all_storage_for_gen = _G.tags.all_storage[_G.tags.gen[gen_driver].data[gen_index].fluid_type]
											all_max_storage_for_gen = _G.tags.all_max_storage[_G.tags.gen[gen_driver].data[gen_index].fluid_type]
										elseif mode == 2 then
											all_storage_for_gen = _G.tags.all_storage
											all_max_storage_for_gen = _G.tags.all_max_storage
										end
										
										-- PID
										ok, result = pcall(_G.modules.pid.control[mode], gen_driver, gen_index, all_storage_for_gen, all_max_storage_for_gen)
										if not ok then
											log.buffer.add({5, "PID Error: " .. result})
											_G.tags.gen[gen_driver].data[gen_index].state = "E"
											
											if _G.tags.gen[gen_driver].data[gen_index].working then
												local ok = pcall(stop_gen, gen_driver, gen_index)
												log.buffer.add({
													ok and 4 or 5,
													"E-STOP Gen (" .. gen_driver .. ") #" .. tostring(gen_index) .. " is "
														.. (ok and "" or "un") .. "successfully"
												})
											end
										end
									end
								end
							end
						end
					end
				end
				
				for cycle_sub in pairs(_G.cycle_subs) do
					_G.cycle_subs[cycle_sub]()
				end
				
				log.buffer.push()
			end
			
			event = table.pack(computer.pullSignal(time_sleep-time_elpased))
		end
	end)

	log.buffer.add({4, "!!! PANIC !!!\n   We exited from main cycle"})
	pcall(log.buffer.push)
	local ok, result = pcall(_G.stop_all_gens)
	if not ok then
		pcall(log, {5, "E-STOP all gens is unsuccessfully"})
	end

	if not ok_main then
		error(result_main)
	end
end
