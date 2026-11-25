#50MHz board clock
create_clock -name CLOCK_50 -period 20.000 [get_ports {CLOCK_50}]

#everything runs on the divided 25MHz clock
create_generated_clock -name vgaclk -source [get_ports {CLOCK_50}] -divide_by 2 [get_registers {vgaclk}]

derive_clock_uncertainty

#buttons and switches are async, they go through syncs
set_false_path -from [get_ports {KEY[*] SW[*]}]
set_false_path -to [get_ports {HEX* LEDR[*] LEDG[*]}]
