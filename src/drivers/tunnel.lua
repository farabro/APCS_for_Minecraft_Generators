_G.tags.networking.tunnel = {}
_G.drivers.networking.tunnel = {}

function _G.drivers.networking.tunnel.send(element, ...)
	assert(_G.tags.networking.tunnel.elements[element].send(...))
end

function _G.drivers.networking.tunnel.init()
	_G.tags.networking.tunnel.elements, _G.tags.networking.tunnel.data = _G.drivers_tools.get_components("tunnel", "networking")
	
	_G.tags.networking.tunnel.isTunnel = true
	
	_G.tags.networking.tunnel.mbWirelessIndividual = false
	_G.tags.networking.tunnel.isWireless = false
	
	_G.tags.networking.tunnel.elements.n = # _G.tags.networking.tunnel.elements
	if _G.tags.networking.tunnel.elements.n > 0 then
		for element = 1, _G.tags.networking.tunnel.elements.n do
			_G.tags.networking.addrs[_G.tags.networking.tunnel.elements[element].address] = {"tunnel", element}
			_G.tags.networking.tunnel.data[element].maxPacketSize = _G.tags.networking.tunnel.elements[element].maxPacketSize(),
			
			log.buffer.add({
				1,
				"networking card (tunnel) added"
					.. "\n  Addr: " .. (_G.tags.networking.tunnel.elements[element].address or "Unkown")
					.. "\n  Max Packet Size: " .. tostring(_G.tags.networking.tunnel.data[element].maxPacketSize)
					.. "\n  Tunnel: " .. (_G.tags.networking.tunnel.elements[element].getChannel() or "Unkown")
			})
		end
	end
end
