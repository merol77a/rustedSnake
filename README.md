# Snake Game in Rust 🐍

A beautiful graphical snake game built with Rust and macroquad!

## Screenshots

The game features:
- **Smooth graphics** with a checkered grid background
- **Animated snake** with eyes that follow the direction
- **Colorful food** (red apples with highlights)
- **Game over overlay** with final score
- **Real-time score display**

## Prerequisites

You need to have Rust installed. If you don't have it, install from: https://rustup.rs/

## How to Build and Run

```bash
cargo build --release
cargo run --release
```

## How to Play

- Control the snake with **Arrow Keys** or **WASD**
- Eat the red apples to grow and score points
- Avoid hitting the walls or yourself
- Press **R** to restart after game over
- Press **ESC** to quit the game

## Game Features

- ✨ **Beautiful graphics** - Full graphical interface using macroquad
- 🎨 **Colorful design** - Green snake with eyes, red apples, checkered background
- 🎮 **Smooth gameplay** - 60 FPS rendering with smooth animations
- 🏆 **Score tracking** - See your score in real-time
- 🔄 **Quick restart** - Press R to instantly restart
- ⌨️ **Dual controls** - Use Arrow Keys or WASD
- 💀 **Game over screen** - Beautiful overlay showing final score
- 🖼️ **Window mode** - Opens in a proper game window (500x580 pixels)

## Controls

- **Arrow Keys** or **WASD** - Move the snake
- **R** - Restart the game
- **ESC** - Quit the game

## Technical Details

- **Framework**: macroquad 0.4
- **Language**: Rust (2021 edition)
- **Grid Size**: 25x25 cells
- **Cell Size**: 20 pixels
- **Update Speed**: ~150ms per move
- **Window Size**: 500x580 pixels

## What You'll Learn

This project demonstrates:
- 2D game development in Rust
- Using the macroquad game framework
- Game loop implementation
- Collision detection
- Real-time input handling
- Drawing primitives (rectangles, circles, text)
- Game state management

Enjoy your first graphical Rust game! 🎮
