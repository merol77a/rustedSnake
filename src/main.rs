use macroquad::prelude::*;
use ::rand::Rng;

const GRID_SIZE: i32 = 25;
const CELL_SIZE: f32 = 20.0;
const INITIAL_SPEED: f32 = 0.15;

#[derive(Clone, Copy, PartialEq)]
struct Position {
    x: i32,
    y: i32,
}

#[derive(Clone, Copy, PartialEq)]
enum Direction {
    Up,
    Down,
    Left,
    Right,
}

struct Snake {
    body: Vec<Position>,
    direction: Direction,
    next_direction: Direction,
}

impl Snake {
    fn new() -> Self {
        Snake {
            body: vec![
                Position { x: 5, y: 5 },
                Position { x: 4, y: 5 },
                Position { x: 3, y: 5 },
            ],
            direction: Direction::Right,
            next_direction: Direction::Right,
        }
    }

    fn head(&self) -> &Position {
        &self.body[0]
    }

    fn move_forward(&mut self, grow: bool) {
        self.direction = self.next_direction;

        let head = self.head();
        let new_head = match self.direction {
            Direction::Up => Position {
                x: head.x,
                y: head.y - 1,
            },
            Direction::Down => Position {
                x: head.x,
                y: head.y + 1,
            },
            Direction::Left => Position {
                x: head.x - 1,
                y: head.y,
            },
            Direction::Right => Position {
                x: head.x + 1,
                y: head.y,
            },
        };

        self.body.insert(0, new_head);
        if !grow {
            self.body.pop();
        }
    }

    fn change_direction(&mut self, new_direction: Direction) {
        let is_opposite = matches!(
            (&self.direction, &new_direction),
            (Direction::Up, Direction::Down)
                | (Direction::Down, Direction::Up)
                | (Direction::Left, Direction::Right)
                | (Direction::Right, Direction::Left)
        );

        if !is_opposite {
            self.next_direction = new_direction;
        }
    }

    fn check_collision(&self) -> bool {
        let head = self.head();

        // Wall collision
        if head.x < 0 || head.x >= GRID_SIZE || head.y < 0 || head.y >= GRID_SIZE {
            return true;
        }

        // Self collision
        for segment in self.body.iter().skip(1) {
            if segment.x == head.x && segment.y == head.y {
                return true;
            }
        }

        false
    }

    fn draw(&self) {
        for (i, segment) in self.body.iter().enumerate() {
            let x = segment.x as f32 * CELL_SIZE;
            let y = segment.y as f32 * CELL_SIZE;

            if i == 0 {
                // Head - darker green with border
                draw_rectangle(x, y, CELL_SIZE, CELL_SIZE, Color::from_rgba(34, 139, 34, 255));
                draw_rectangle_lines(x, y, CELL_SIZE, CELL_SIZE, 2.0, Color::from_rgba(20, 80, 20, 255));

                // Draw eyes on the head
                let eye_size = 3.0;
                let eye_color = BLACK;
                match self.direction {
                    Direction::Right => {
                        draw_circle(x + CELL_SIZE - 6.0, y + 5.0, eye_size, eye_color);
                        draw_circle(x + CELL_SIZE - 6.0, y + CELL_SIZE - 5.0, eye_size, eye_color);
                    }
                    Direction::Left => {
                        draw_circle(x + 6.0, y + 5.0, eye_size, eye_color);
                        draw_circle(x + 6.0, y + CELL_SIZE - 5.0, eye_size, eye_color);
                    }
                    Direction::Up => {
                        draw_circle(x + 5.0, y + 6.0, eye_size, eye_color);
                        draw_circle(x + CELL_SIZE - 5.0, y + 6.0, eye_size, eye_color);
                    }
                    Direction::Down => {
                        draw_circle(x + 5.0, y + CELL_SIZE - 6.0, eye_size, eye_color);
                        draw_circle(x + CELL_SIZE - 5.0, y + CELL_SIZE - 6.0, eye_size, eye_color);
                    }
                }
            } else {
                // Body - lighter green with border
                draw_rectangle(x, y, CELL_SIZE, CELL_SIZE, Color::from_rgba(50, 205, 50, 255));
                draw_rectangle_lines(x, y, CELL_SIZE, CELL_SIZE, 1.0, Color::from_rgba(34, 139, 34, 255));
            }
        }
    }
}

struct Game {
    snake: Snake,
    food: Position,
    score: u32,
    game_over: bool,
    last_update: f32,
}

impl Game {
    fn new() -> Self {
        let mut game = Game {
            snake: Snake::new(),
            food: Position { x: 0, y: 0 },
            score: 0,
            game_over: false,
            last_update: 0.0,
        };
        game.spawn_food();
        game
    }

    fn spawn_food(&mut self) {
        let mut rng = ::rand::thread_rng();
        loop {
            let pos = Position {
                x: rng.gen_range(0..GRID_SIZE),
                y: rng.gen_range(0..GRID_SIZE),
            };

            if !self.snake.body.contains(&pos) {
                self.food = pos;
                break;
            }
        }
    }

    fn update(&mut self) {
        if self.game_over {
            return;
        }

        let ate_food = self.snake.head().x == self.food.x && self.snake.head().y == self.food.y;

        self.snake.move_forward(ate_food);

        if self.snake.check_collision() {
            self.game_over = true;
            return;
        }

        if ate_food {
            self.score += 10;
            self.spawn_food();
        }
    }

    fn draw(&self) {
        // Draw grid background
        let grid_color = Color::from_rgba(30, 30, 30, 255);
        for y in 0..GRID_SIZE {
            for x in 0..GRID_SIZE {
                let color = if (x + y) % 2 == 0 {
                    Color::from_rgba(40, 40, 40, 255)
                } else {
                    grid_color
                };
                draw_rectangle(
                    x as f32 * CELL_SIZE,
                    y as f32 * CELL_SIZE,
                    CELL_SIZE,
                    CELL_SIZE,
                    color,
                );
            }
        }

        // Draw food (red apple)
        let food_x = self.food.x as f32 * CELL_SIZE;
        let food_y = self.food.y as f32 * CELL_SIZE;
        draw_circle(
            food_x + CELL_SIZE / 2.0,
            food_y + CELL_SIZE / 2.0,
            CELL_SIZE / 2.5,
            Color::from_rgba(220, 20, 60, 255),
        );
        // Highlight on apple
        draw_circle(
            food_x + CELL_SIZE / 2.0 - 3.0,
            food_y + CELL_SIZE / 2.0 - 3.0,
            3.0,
            Color::from_rgba(255, 100, 120, 200),
        );

        // Draw snake
        self.snake.draw();

        // Draw UI
        let ui_y = GRID_SIZE as f32 * CELL_SIZE + 20.0;
        draw_text(
            &format!("Score: {}", self.score),
            10.0,
            ui_y,
            30.0,
            WHITE,
        );

        draw_text(
            "Controls: Arrow Keys or WASD | R to Restart | ESC to Quit",
            10.0,
            ui_y + 30.0,
            20.0,
            LIGHTGRAY,
        );

        if self.game_over {
            // Draw game over overlay
            let screen_width = GRID_SIZE as f32 * CELL_SIZE;
            let screen_height = GRID_SIZE as f32 * CELL_SIZE;

            draw_rectangle(
                0.0,
                0.0,
                screen_width,
                screen_height,
                Color::from_rgba(0, 0, 0, 180),
            );

            let text = "GAME OVER!";
            let text_size = 60.0;
            let text_dims = measure_text(text, None, text_size as u16, 1.0);
            draw_text(
                text,
                (screen_width - text_dims.width) / 2.0,
                screen_height / 2.0 - 50.0,
                text_size,
                RED,
            );

            let score_text = format!("Final Score: {}", self.score);
            let score_dims = measure_text(&score_text, None, 40, 1.0);
            draw_text(
                &score_text,
                (screen_width - score_dims.width) / 2.0,
                screen_height / 2.0 + 20.0,
                40.0,
                YELLOW,
            );

            let restart_text = "Press R to Restart";
            let restart_dims = measure_text(restart_text, None, 30, 1.0);
            draw_text(
                restart_text,
                (screen_width - restart_dims.width) / 2.0,
                screen_height / 2.0 + 70.0,
                30.0,
                WHITE,
            );
        }
    }
}

fn window_conf() -> Conf {
    Conf {
        window_title: "Snake Game - Rust".to_owned(),
        window_width: (GRID_SIZE as f32 * CELL_SIZE) as i32,
        window_height: (GRID_SIZE as f32 * CELL_SIZE + 80.0) as i32,
        window_resizable: false,
        ..Default::default()
    }
}

#[macroquad::main(window_conf)]
async fn main() {
    let mut game = Game::new();

    loop {
        clear_background(BLACK);

        // Handle input
        if is_key_pressed(KeyCode::Up) || is_key_pressed(KeyCode::W) {
            game.snake.change_direction(Direction::Up);
        }
        if is_key_pressed(KeyCode::Down) || is_key_pressed(KeyCode::S) {
            game.snake.change_direction(Direction::Down);
        }
        if is_key_pressed(KeyCode::Left) || is_key_pressed(KeyCode::A) {
            game.snake.change_direction(Direction::Left);
        }
        if is_key_pressed(KeyCode::Right) || is_key_pressed(KeyCode::D) {
            game.snake.change_direction(Direction::Right);
        }
        if is_key_pressed(KeyCode::Escape) {
            break;
        }
        if is_key_pressed(KeyCode::R) {
            game = Game::new();
        }

        // Update game at fixed intervals
        if get_time() as f32 - game.last_update > INITIAL_SPEED {
            game.update();
            game.last_update = get_time() as f32;
        }

        // Draw game
        game.draw();

        next_frame().await
    }
}
