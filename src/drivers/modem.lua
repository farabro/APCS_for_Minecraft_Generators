_G.tags.networking.modem = {}
_G.drivers.networking.modem = {}

function _G.drivers.networking.modem.open(element, port)
	assert(_G.tags.networking.modem.elements[element].open(port))
end

function _G.drivers.networking.modem.close(element, port)
	assert(_G.tags.networking.modem.elements[element].close(port))
end

function _G.drivers.networking.modem.send(element, addr, port, ...)
	assert(_G.tags.networking.modem.elements[element].send(addr, port, ...))
end

function _G.drivers.networking.modem.broadcast(element, port, ...)
	assert(_G.tags.networking.modem.elements[element].broadcast(port, ...))
end

function _G.drivers.networking.modem.init()
	_G.tags.networking.modem.elements, _G.tags.networking.modem.data = _G.drivers_tools.get_components("modem", "networking")
	
	_G.tags.networking.modem.isTunnel = false
	_G.tags.networking.modem.isBroadcastSupported = true
	
	_G.tags.networking.modem.mbWirelessIndividual = true
	
	_G.tags.networking.modem.elements.n = # _G.tags.networking.modem.elements
	if _G.tags.networking.modem.elements.n > 0 then
		local isWireless
		for element = 1, _G.tags.networking.modem.elements.n do
			_G.tags.networking.addrs[_G.tags.networking.modem.elements[element].address] = {"modem", element}
			_G.tags.networking.modem.data[element].isWireless = _G.tags.networking.modem.elements[element].isWireless()
			_G.tags.networking.modem.data[element].maxPacketSize = _G.tags.networking.modem.elements[element].maxPacketSize()
			
			log.buffer.add({
				1,
				"networking card (modem) added"
					.. "\n  Addr: " .. (_G.tags.networking.modem.elements[element].address or "Unkown")
					.. "\n  Max Packet Size: " .. tostring(_G.tags.networking.modem.data[element].maxPacketSize)
					.. "\n  Is Wireless: " .. tostring(_G.tags.networking.modem.data[element].isWireless)
			})
		end
	end
end
