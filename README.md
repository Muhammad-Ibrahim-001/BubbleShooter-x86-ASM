# BubbleShooter x86 ASM

A retro DOS shooter game written entirely in x86 real-mode assembly (NASM), targeting DOS `.COM` format. Features a hand-rolled cooperative multitasking scheduler, custom interrupt service routines, and classic text-mode graphics via BIOS interrupts.

## Gameplay

- Move your player (`█`) left and right across the bottom of the screen
- Shoot upward (`^`) with the **Up Arrow** key to destroy falling bubbles (`O`)
- Each bubble destroyed earns 1 point
- If any bubble reaches the bottom row — game over
- Press **Escape** to quit

## Controls

| Key        | Action      |
|------------|-------------|
| ← Left     | Move left   |
| → Right    | Move right  |
| ↑ Up       | Fire bullet |
| Escape     | Quit        |

## Technical Highlights

- **Dual-task cooperative multitasker** — context switches between the game loop and a bullet/bubble update task via a hooked IRQ0 (timer) ISR
- **Custom keyboard ISR** — hooks INT 09h to track key press/release states directly from the scancode
- **Software mutex** — a `video_lock` spinlock prevents rendering conflicts between tasks
- **BIOS text-mode rendering** — all graphics drawn using INT 10h (cursor positioning + character write)
- **LCG pseudo-random number generator** — seeded from the BIOS real-time clock for bubble placement
- **Up to 5 simultaneous bullets** tracked in parallel arrays

## Build & Run

Requires [NASM](https://www.nasm.us/) and a DOS environment (DOSBox recommended).
```bash
nasm -f bin game.asm -o game.com
```

Run in DOSBox:
```
dosbox game.com
```

## Requirements

- NASM assembler
- DOS or [DOSBox](https://www.dosbox.com/) emulator
- Real-mode x86 environment (`.COM` binary, `ORG 100h`)
- You can run this game [ONLINE](https://xide.nullprime.com/)
## Project Structure
```
game.asm       # Entire game in a single flat assembly file
```

## License

MIT
