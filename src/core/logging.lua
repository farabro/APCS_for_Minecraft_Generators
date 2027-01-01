local log = {
	buffer={
		data={{}, 0},
	},
}

if _G.config.logging.enabled then
	function log.set_log_device(numb)
		if numb > log.count_of_log_devices then
			return false
		else
			local log_device_proxy = component.proxy(_G.config.logging.log_devices[numb])
			
			-- Check that log directory is exists (if log directory is enabled)
			if _G.config.logging.log_directory.enabled then
				local path = ""
				
				for _, directory in ipairs(_G.config.logging.log_directory.directories) do
					path = path .. "/" .. directory
					
					if log_device_proxy.exists(path) then
						if not log_device_proxy.isDirectory(path) then -- if it's file
							log_device_proxy.remove(path)
							log_device_proxy.makeDirectory(path)
						end
					else -- if it's not exists
						log_device_proxy.makeDirectory(path)
					end
				end
			end
			
			log.log_device = {numb, _G.config.logging.log_devices[numb], log_device_proxy}
			return true
		end
	end
	
	function log._parse(data, list_of_events)
		if type(data) ~= "table" or data == {} then return end
		local result = ""
		
		if list_of_events then
			for event = 1, #data do
				if data[event][2] >= _G.config.logging.log_lvl then
					result = result
						.. "[" .. tostring(data[event][1]) .. "] "
						.. "[" .. tostring(_G.config.logging.log_lvls_names[data[event][2]]) .. "] "
						.. tostring(data[event][3]) .. "\n"
				end
			end
		else
			if data[1] < _G.config.logging.log_lvl then return end
			result =
				"[" .. tostring(os.time()) .. "] "
				.. "[" .. tostring(_G.config.logging.log_lvls_names[data[1]]) .. "] "
				.. tostring(data[2]) .. "\n"
		end
		
		return result
	end
	
	function log._write(data)
		if type(data) ~= "string" or data == "" then return end
		
		local len_of_result = string.len(data)
		local new_log_size = log.log_size + len_of_result
		
		local ok, err = pcall(function()
			local spaceLeft = log.log_device[3].spaceTotal() - log.log_device[3].spaceUsed()
			
			-- Check that we can begin log
			if (new_log_size > _G.config.logging.max_log_size and _G.config.logging.max_log_size ~= 0) or len_of_result > spaceLeft then
				if log.count_of_log_devices == log.log_device[1] then
					log.set_log_device(1)
				else
					log.set_log_device(log.log_device[1]+1)
				end
				
				log.log_device[3].remove(log.path)
				log.log_size = 0
			end
			
			-- write to a log file
			local handle = log.log_device[3].open(log.path, 'a')
			local ok = pcall(log.log_device[3].write, handle, data)
			log.log_device[3].close(handle)
			
			if ok then log.log_size = new_log_size end -- set new log size (if write was successfully)
		end)
		
		if not ok then
			data = data .. log._parse({5, "Write log to disk Error: " .. err})
		end
		
		-- send to syslog servers
		for addr_n in pairs(_G.config.logging.syslog_servers_addrs) do
			_G.modules.remote.send(
				_G.config.logging.syslog_servers_addrs[addr_n][2],
				data,
				nil,
				_G.config.logging.syslog_servers_addrs[addr_n][1]
			)
		end
	end
	
	-- metatable
	setmetatable(
		log,
		{
			__call = function(_, log_event, list_of_events)
				log._write(log._parse(log_event, list_of_events))
			end,
		}
	)
	
	setmetatable(
		log.buffer,
		{
			__call = function(...) return log.buffer.data[1] end
		}
	)
	
	function log.buffer.add(log_event, list_of_events)
		if type(log_event) ~= "table" or log_event == {} then return false, "log event isn't table" end
		
		if list_of_events then
			local count_of_log_events = #log_event
			local losted_events = 0
			for event = 1, count_of_log_events do
				if log_event[event][2] < _G.config.logging.log_lvl then
					losted_events = losted_events + 1
				else
					log.buffer.data[1][log.buffer.data[2]+event-losted_events] = log_event[event]
				end
			end
			log.buffer.data[2] = log.buffer.data[2]+count_of_log_events-losted_events
		else
			if log_event[1] < _G.config.logging.log_lvl then return false end
			log_event = {
				os.time(),
				log_event[1],
				log_event[2],
			}
			table.insert(log.buffer.data[1], log_event)
		end
	end
	
	function log.buffer.push()
		local buffer = log.buffer()
		if buffer == {} then return end
		log(buffer, true)
		log.buffer.data = {{}, 0}
	end
	
	function log.init()
		local init_log_events = {}
		
		-- config check
		if _G.config.logging.max_log_size ~= 0 then if _G.config.logging.max_log_size < 256 then error({"Err E-120: Max log size < 256", 120}) end end
		
		-- check that we have log device
		if not _G.config.logging.log_devices[1] then
			table.insert(init_log_events, {os.time(), 4, "Log devices is not found, but logging is enabled"})
			
			_G.config.logging.log_devices[1] = _G.BootFilesystemAddr
			
			_G.config.logging.log_directory.enabled = true
			_G.config.logging.log_directory.directories = {"logs"}
			
			_G.config.logging.log_name = "reserve.log"
			
			table.insert(init_log_events, {os.time(), 3, "We will use boot device for logging"})
		end
		
		-- set log path
		if _G.config.logging.log_directory.enabled then
			local path = ""
			
			for _, directory in ipairs(_G.config.logging.log_directory.directories) do
				path = path .. "/" .. directory
			end
			log.path = path .. "/" .. _G.config.logging.log_name
		else
			log.path = "/" .. _G.config.logging.log_name
		end
		
		-- set log device
		log.count_of_log_devices = #_G.config.logging.log_devices
		log.set_log_device(1)
		log.log_size = log.log_device[3].size(log.path) -- if file isn't exists will be return 0, but we set 0 if file isn't exists or an error was occurred anyway
		
		log.buffer.add(init_log_events, true)
	end
	
	log.init()
else
	-- metatables for disenabled logging
	
	setmetatable(
		log,
		{
			__call = function(...) end,
		}
	)
	
	setmetatable(
		log.buffer,
		{
			__index = function(...) return function(...) end end,
			__call = function(...) end,
		}
	)
end

-- Let's do log table read-only table!

local readonly_log = {}

local function readonly__index(tbl, key)
	local sub = tbl[key]
	
	if type(sub) == "table" then
		local readonly_tbl_subtable = {}
		setmetatable(
			readonly_tbl_subtable,
			{
				__call = function(_, ...) sub(...) end,
				__index = function(_, key) return readonly__index(sub, key) end,
				__newindex = function(_, sub_key, sub_value)
					log.buffer.add({4, "Attempt to edit log read-only subtable!\n  Key: " .. sub_key .. "\n  Value: " .. sub_value})
					log.buffer.push()
				end,
			}
		)
		
		return readonly_tbl_subtable
	else
		return sub
	end
end

setmetatable(
	readonly_log,
	{
		__index = function(_, key) return readonly__index(log, key) end,
		__call = function(_, ...) log(...) end,
		__newindex = function(_, key, value) log.buffer.add({4, "Attempt to edit log read-only table!\n  Key: " .. tostring(key) .. "\n  Value: " .. tostring(value)}) log.buffer.push() end,
	}
)

return readonly_log
