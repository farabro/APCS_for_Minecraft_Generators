_G.config = {
	mode = 1,
	modes_config = {
		Y_max = 60,
		Y_min = 45,
		gen_start = 60,
		gen_stop = 45,
		
		auto_search_FS = true,
		manual_FS_address_table = {},
		
		auto_search_ES = true,
		manual_ES_address_table = {},
	},
	
	auto_search_gens = true,
	manual_gens_address_table = {},
	
	reboot_with_err = true,
	time_sleep = 1,
	
	
	logging = {
		enabled = true,
		log_lvl = 2,
		
		log_devices = {},
		log_directory = {
			enabled = true,
			directories = {"logs"},
		},
		log_name = "gen_APCS.log",
		max_log_size = 0,
		
		syslog_servers_addrs = {},
		
		log_lvls_names = {
			"DBG",
			"INF",
			"WRN",
			"CRT",
			"ERR",
		},
	},
	
	
	-- SCADA
	
	
	display = { -- IN DEV. Soon™
		enabled = false,
		lang = 1,
		screen_addr = nil,
		resolution = "max",
		
		users_can = {
			log = {
				read = false,
			},
			config = {
				read = false,
				write = false,
			},
		},
	},
	
	physical = {
		su = {"FaraBro"},
		users_can = {
			set_state = {
				E = true,
				M = false,
				C = false,
				R = false,
			},
			reset_state = {
				E = false,
				M = false,
				O = false,
			},
		},
	},
	
	remote = {
		encrypting = false,
		accept_unencrypted_data_from_wireless_cards = true,
		AES_keys = {},
		
		control_port = 4840,
		controller_port = 4841,
		
		heatbeat_servers = {},
		heatbeat_config = {
			enabled = false,
			isHeatbeatCritical = true,
			
			default_message = "It's heatbeat!",
			default_port = 4840,
		},
		
		authorized_mashines = {},
		unauthorized_mashines_can = {
			get_data = false,
			set_state = {
				E = false,
				M = false,
				C = false,
				R = false,
			},
			reset_state = {
				E = false,
				M = false,
				O = false,
			},
		},
	},
}
