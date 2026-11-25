# cpe300l-pong-mips
Pong running on a single cycle MIPS processor on the DE2-115. The game logic is MIPS assembly running in a frame interrupt handler, VGA output is 640x480.

Jessica Ryn & Gokul Sathyamoorthy - CPE 300L

## Files
- `pong_top.sv` - DE2-115 wrapper + system (cpu, memories, io, vga)
- `mips.sv` - single cycle mips with cop0 (status/cause/epc), interrupts and eret
- `mem.sv` - instruction memory (loads memfile.dat) and data memory
- `io.sv` - memory mapped io, debounce, seven seg
- `vga.sv` - vga controller and video gen
- `pong.asm` - game code, `memfile.dat` is the assembled version
- `*_testbench.sv` - testbenches

## Running it
1. Open `pong.qpf` in Quartus
2. Compile
3. Programmer -> `output_files/pong.sof` -> Start

## Controls
- SW0 - reset (flip up then down to start)
- KEY3 / KEY2 - left paddle up / down
- KEY1 / KEY0 - right paddle up / down
- HEX7 left score, HEX0 right score, first past 9 resets the game
- LEDR3-0 show the buttons, LEDG0 is the interrupt enable bit

## Memory map
| addr | what |
| --- | --- |
| 0x000-0x0FF | data memory |
| 0x100 | left paddle y |
| 0x104 | right paddle y |
| 0x108 | ball x |
| 0x10C | ball y |
| 0x110 | left score |
| 0x114 | right score |
| 0x118 | buttons (read) |

## Interrupts
The vga controller pulses `frame` at the start of vblank (line 480). If the ie bit in status (cop0 reg 12) is set the cpu saves the pc into epc, clears ie and jumps to 0x180. The handler does one frame of game logic, writes the positions out and does `eret` which goes back to epc and turns ie back on. Main just sits in a loop counting.

Added instructions: `bne, andi, ori, slti, lui, jal, jr, mfc0, mtc0, eret`
