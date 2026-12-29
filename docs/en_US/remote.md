Commands:
- **get_data** -- Return APCS data
	Input formate: `get_data **args**`. If we have any arg, then default args will be ignored
	
	Args:
	- apcsGeneral -- General APCS data; Output:
		- 1st byte -- Bytes count in next value (APCS Version). Number. Size: 1 byte. We'll write this as `n`
		- n bytes -- APCS Version. String. Size: n bytes
		- n+1 byte -- APCS Mode from config.mode. byte. Size: 1 byte
		- n+2 byte -- APCS State from tags.state. String. Size: 1 byte
		
		Example (in hex formate, utf-8 encoding, separator between fields): `05-312e322e33-02-4f`. There is `APCS Mode = 2`; `APCS State = "O"`; `APCS Version = "1.2.3"` (5 byte)
	- gensGeneral -- Generators General data; Output:
		- 1st byte -- Count of types of gens. Size: 1 byte
		
		Next, for every gen type will be next fields:
			- 1st 2 bytes -- Generators count of this type. Size: 2 bytes
			
			Next, for every gen will be next fields:
				- 1st byte -- Generator State. String. Size: 1 byte
				- 2nd byte -- Is Generator Data known. Bool or "U" (if bool == true, then 1, else false, then 0. U -- Unknown). Size: 1 byte
				- 3rd byte -- Is Generator Working. Bool or "U" (if bool == true, then 1, else false, then 0. U -- Unknown). Size: 1 byte
				- 4th byte -- Generator Throttle. Number. Size: 1 byte
				
				Example (in hex formate, utf-8 encoding, separator between fields): `45-00-00-00`. There is `Generator State = "E"` (Emergency); `Is Generator Data known = false`; `Is Generator Working = false`; `Generator Throttle = 0`
			
			Example: `0001--45-00-00-00`. There is 1 generator
		
		Example: `01--0001--45-00-00-00`. There is 1 generator type
	
	Default args:
	- apcsGeneral
	- gensGeneral
	
	Output formate: `**apcs data****gens data**`
- **set_state** -- Set APCS state, requires 2-nd element-value, fana key at [keyboard UI](/docs/en_US/physical.md). Formate `set_state *state*`
