CreateThread(function()
    local frames = {
[[
   ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░
             g C o r e   i n i t
   ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░
]],
[[
   ██████╗  ██████╗ ██████╗ ██████╗ ███████╗
  ██╔════╝ ██╔════╝██╔═══██╗██╔══██╗██╔════╝
  ██║  ███╗██║     ██║   ██║██████╔╝█████╗
  ██║   ██║██║     ██║   ██║██╔══██╗██╔══╝
  ╚██████╔╝╚██████╗╚██████╔╝██║  ██║███████╗
   ╚═════╝  ╚═════╝ ╚═════╝ ╚═╝  ╚═╝╚══════╝

        gCore | Loading modules...
]],
[[
        [✓] Database Connected
        [~] Loading Player System...
]],
[[
        [✓] Player System Ready
        [~] Loading Core Modules...
]],
[[
        [✓] Modules Loaded
        [✓] gCore Initialized Successfully

        Lightweight ERS + Civilian RP Core
]]
    }

    for i = 1, #frames do
        print(frames[i])
        Wait(800)
    end
end)
