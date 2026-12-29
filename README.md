# Links
[Documentation](/docs)  
[LICENSE](#LICENSE)  
[Source Code](/src)  
[Change Log](/changelog.md)  
[CONTRIBUTING](/CONTRIBUTING.md)  

[README English (US)](#About-APCS)  
[README Russian (RU)](/README-RU.md)  

## Links
[Documentation](/docs/en_US/README.md)  

## About APCS
This APCS is ~~fully bullshit~~ a system designed to control generators.  
To run the code, you will need a Lua emulator similar to [OpenComputers](https://github.com/MightyPirates/OpenComputers).  
Currently, only generators and storage units from the [NTM](https://github.com/HbmMods/Hbm-s-Nuclear-Tech-GIT) are supported.  
Tested and working on:
- Minecraft: v1.7.10
- Lua: 5.3 & 5.4
	- Lua 5.4 -- test thing from OpenComputers Developers. Config at OpenComputers config. *!!EXPEREMENTAL!!*
- OpenComputers: v1.8.10
	- RAM: 192 Kb (1 plate of 1-st tier)
	- CPU: 1 tier
	- Data Card: 2 tier (for remote trafic encrypting)
	- Network Card (for remote access)
	- GPU: 1 & 2 tier
	- APCS HDD: 1 Mb (1 HDD of 1-st tier)
	- EEPROM: Standart Lua BIOS
	- Components Bus: CREATIVE (for stress-tests)
	- 53 Gens (32 Industrial engine; 21 CCGT)

- NTM: v1.0.27 X5911

## How to install?
Simply find a way to download the code onto a disk in OpenComputers, without installing an OS onto it.

### How?!
Just do it somehow. Alright...
- You can go to the game directory; there, you’ll find a saves folder. Inside, look for your world (by its name), and within that, you’ll see an opencomputers folder containing disks (identified by their addresses). Just drag your code in there.
If a disk address folder is missing, you can either create one manually (which is time-consuming), disable file buffering in the OpenComputers configuration, or try downloading something to the disk—this will cause the folder to appear (just don’t forget to delete that "something" afterward).
- If you’re on a server, knowing how to use the OpenOS terminal will come in handy. Third-party programs might also be useful. Essentially, you can create files within `mnt/*disk address (at least the first few characters)/*`, paste your code into them, and repeat this for every file. Is it slow? But it works!

# LICENSE

This software is made available under the terms of *either* of the licenses
found in [LICENSE-APACHE](/LICENSE-APACHE) or [LICENSE-MIT](/LICENSE-MIT). Contributions to this software are made
under the terms of *both* these licenses.
