_G.modules.remote = {}
_G.tags.remote = {}

local function _send_from_modem(networking_driver, modemNumber, address, port, message)
	if _G.drivers.networking[networking_driver].isTunnel then
		message = address
	end
	
	local messageLen
	if type(message) == "table" then
		assert(type(message.text) == "string", "Message is table, but where message text?!")
		
		messageLen = message.n
		message = message.text
		if type(messageLen) ~= "number" then
			messageLen = string.len(message)
		end
	elseif type(message) == "string" then
		messageLen = string.len(message)
	else
		error("Message isn't in supported types")
	end
	
	local maxPacketSize = assert(_G.tags.networking[networking_driver].data[modemNumber].maxPacketSize, "maxPacketSize is Unknown. Driver's (" .. networking_driver .. ") fail")-18 -- -18 needed to save node.addr, addr and port
	local countOfPackets = messageLen // maxPacketSize
	if messageLen > maxPacketSize*countOfPackets then countOfPackets = countOfPackets + 1 end
	
	for packetNumber = 1, countOfPackets do
		_G.drivers.networking[networking_driver].send(modemNumber, address, port, string.sub(message, (maxPacketSize*(packetNumber-1))+1, maxPacketSize*packetNumber))
	end
end

local function _send_from_all_modems_with_type(networking_driver, ...)
	for element = 1, _G.tags.networking[networking_driver].elements.n do
		_send_from_modem(networking_driver, element, ...)
	end
end

local function __send_from_all_modems(...)
	for networking_driver in pairs(_G.drivers.networking) do
		_send_from_all_modems_with_type(networking_driver, ...)
	end
end

local function _send__wired_checkAndSend(IsDataEncrypted, modemData, sendFunc, ...)
	if modemData.isWireless then -- If network card is Wireless
		if IsDataEncrypted then -- If data is Encrypted
			sendFunc(...)
			return true
		else
			return false, "Data is not Encrypted, but modem is wireless"
		end
	else -- If network card is Wired
		sendFunc(...)
		return true
	end
	return false, "Unknown"
end

function _G.modules.remote.send(address, message, encrypt, network_card_addr, port)
	if encrypt == nil then encrypt = true end
	port = port or _G.config.remote.controller_port
	
	local IsDataEncrypted = false
	
	if _G.config.remote.encrypting and encrypt and _G.config.remote.AES_keys[address] then
		local iv = _G.tags.remote.data_card.random(16)
		message = iv .. _G.tags.remote.data_card.encrypt(message, _G.config.remote.AES_keys[address], iv)
		IsDataEncrypted = true
	end
	
	if network_card_addr then
		local hand = _G.tags.networking.addrs[network_card_addr]
		if not hand then return end
		if _G.drivers.networking[hand[1]].isTunnel then -- If networking card is Tunnel
			_send_from_modem(hand[1], hand[2], message)
		elseif not _G.config.remote.accept_unencrypted_data_from_wireless_cards then -- If we CAN'T send unecrypted data from wireless networking cards
			if _G.drivers.networking[hand[1]].mbWirelessIndividual then -- If network card may be Wireless and may be Wired
				if not _G.drivers.networking[hand[1]].data[hand[2]].isWireless then -- Is networking card wired
					_send_from_modem(hand[1], hand[2], address, port, message)
				end
			else
				if not _G.drivers.networking[hand[1]].isWireless then -- Is networking card wired
					_send_from_modem(hand[1], hand[2], address, port, message)
				end
			end
		else -- If we cand send unecrypted data from any networking card
			_send_from_modem(hand[1], hand[2], address, port, message)
		end
	else
		for networking_driver in pairs(_G.drivers.networking) do
			if _G.tags.networking[networking_driver].elements.n > 0 then
				if _G.drivers.networking[networking_driver].isTunnel then -- If networking card is Tunnel
					_send_from_all_modems_with_type(networking_driver, message)
				elseif not _G.config.remote.accept_unencrypted_data_from_wireless_cards then -- If we CAN'T send unecrypted data from wireless networking cards
					if _G.drivers.networking[networking_driver].mbWirelessIndividual then -- If network card may be Wireless and may be Wired
						for element = 1, _G.tags.networking[networking_driver].elements.n do
							assert(_send__wired_checkAndSend(
								IsDataEncrypted,
								_G.tags.networking[networking_driver].data[element],
								_send_from_modem,
								networking_driver, element, address, port, message
							))
						end
					else
						assert(_send__wired_checkAndSend(
							IsDataEncrypted,
							_G.tags.networking[networking_driver],
							_send_from_all_modems_with_type,
							networking_driver, address, port, message
						))
					end
				else -- If we can send unecrypted data from any networking cards
					_send_from_all_modems_with_type(networking_driver, address, port, message)
				end
			end
		end
	end
end

function _G.modules.remote.process_message(event)
	local ok, result = pcall(function(event)
		local message
		
		local ok, message = pcall(function()
			if _G.config.remote.encrypting and _G.config.remote.AES_keys[event[3]] then
				local iv = string.sub(event[6], 1, 16)
				message = string.sub(event[6], 17)
				message = _G.tags.remote.data_card.decrypt(message, _G.config.remote.AES_keys[event[3]], iv)
			else
				message = event[6]
			end
			
			return message
		end)
		if not ok then
			_G.modules.remote.send(event[3], "Err E-201", false, event[2])
			log.buffer.add({5, "E-201; addr: " .. event[3]})
			return
		end
		
		local message_gmatch = string.gmatch(message, "%S+")
		
		local commands = {}
		local commandsCount = 0
		for command in message_gmatch do
			table.insert(commands, command)
			commandsCount = commandsCount + 1
		end
		commands.n = commandsCount
		
		if commands[1] == "get_data" then
			if _G.config.remote.unauthorized_mashines_can.get_data or _G.config.remote.authorized_mashines[event[3]] then
				local args
				if commands.n > 1 then args = table.unpack(commands, 2) end
				_G.modules.remote.send(event[3], _G.get_parced_data(args))
			end
		elseif commands[1] == "set_state" then
			_G.set_state(commands[2], event[3], _G.config.remote.unauthorized_mashines_can.set_state, _G.config.remote.unauthorized_mashines_can.reset_state, _G.config.remote.authorized_mashines)
		end
	end, event)
	if not ok then log.buffer.add({1, "Network error: " .. result}) end
end

function _G.modules.remote.heatbeat()
	for heatbeat_server = 1, _G.config.remote.heatbeat_servers.n do
		_G.modules.remote.send(
			_G.config.remote.heatbeat_servers[heatbeat_server][1],
			_G.config.remote.heatbeat_servers[heatbeat_server][3],
			nil, nil,
			_G.config.remote.heatbeat_servers[heatbeat_server][2]
		)
	end
end

function _G.modules.remote.init()
	_G.config.remote.authorized_mashines = _G.set_value_for_every_element(_G.config.remote.authorized_mashines, true)
	
	-- encrypting
	
	if _G.config.remote.encrypting then
		local data
		
		for addr in component.list("data") do
			data = component.proxy(addr)
			if data.encrypt then
				_G.tags.remote.data_card = data
				log.buffer.add({1, "Data Card: " .. addr})
				break
			end
		end
		assert(_G.tags.remote.data_card, {"ERR E-110: Data Card hasn't been searched, but encrypting is enabled", 110})
		
		for addr in pairs(_G.config.remote.AES_keys) do
			_G.config.remote.AES_keys[addr] = _G.tags.remote.data_card.decode64(_G.config.remote.AES_keys[addr])
			assert(#_G.config.remote.AES_keys[addr] == 16, {"Err E-112:\n  addr: " .. addr, 112})
		end
	end
	
	-- set n (count) stuffs for optimizing, idk
	
	_G.config.remote.heatbeat_servers.n = #_G.config.remote.heatbeat_servers
	
	-- ports inspectinons
	
	local function inspect_port(port)
		assert(port > 0 and port < 65536, {"ERR E-111: Unvalid Port", 111})
	end
	
	-- main
	inspect_port(_G.config.remote.control_port)
	inspect_port(_G.config.remote.controller_port)
	
	-- heatbeat
	if _G.config.remote.heatbeat_config.enabled then
		for heatbeat_server = 1, _G.config.remote.heatbeat_servers.n do
			local ok, err = pcall(function(heatbeat_server)
				_G.config.remote.heatbeat_servers[heatbeat_server][2] = assert(
					_G.config.remote.heatbeat_servers[heatbeat_server][2] or _G.config.remote.heatbeat_config.default_port,
					{"ERR E-113: Default port isn't setted, but " .. tostring(heatbeat_server) .. " hasn't port", 113}
				)
				_G.config.remote.heatbeat_servers[heatbeat_server][3] = assert(
					_G.config.remote.heatbeat_servers[heatbeat_server][3] or _G.config.remote.heatbeat_config.default_message,
					{"ERR E-113: Default message isn't setted, but " .. tostring(heatbeat_server) .. " hasn't special message", 113}
				)
				
				inspect_port(_G.config.remote.heatbeat_servers[heatbeat_server][2])
			end, heatbeat_server)
			
			if not ok then
				if _G.config.remote.heatbeat_config.isHeatbeatCritical then 
					error(err)
				else
					log.buffer.add({3, tostring(heatbeat_server) .. " heatbeat server inspectinon has error (" .. err .. "). We'll ignore it"})
					table.remove(_G.config.remote.heatbeat_servers, heatbeat_server)
					_G.config.remote.heatbeat_servers.n = _G.config.remote.heatbeat_servers.n - 1
				end
			end
		end
	end
	
	for networking_driver in pairs(_G.drivers.networking) do
		if not _G.drivers.networking[networking_driver].isTunnel and _G.tags.networking[networking_driver].elements.n > 0 then
			for element = 1, _G.tags.networking[networking_driver].elements.n do
				log.buffer.add({
					1,
					"Opening port " .. tostring(_G.config.remote.control_port)
						.. " for networking card " .. _G.tags.networking[networking_driver].elements[element].address
				})
				_G.drivers.networking[networking_driver].open(element, _G.config.remote.control_port)
			end
		end
	end
	if _G.config.remote.heatbeat_config.enabled then table.insert(_G.cycle_subs, _G.modules.remote.heatbeat) end
	
	log.buffer.add({1, "Sub remote module to events with name modem_message..."})
	_G.sub_to_event("modem_message", _G.modules.remote.process_message)
end
