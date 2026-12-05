use std::{env, error::Error, fs::read_to_string};

fn parse_input(input: &str) -> Vec<Vec<char>> {
    input
        .lines()
        .map(|l| l.chars().collect::<Vec<_>>())
        .collect::<Vec<_>>()
}

/// Each row as a bitset: column k is bit k % 64 of word k / 64.
fn bitset_rows(grid: &[Vec<char>]) -> Vec<Vec<u64>> {
    let words = grid.first().map_or(0, Vec::len).div_ceil(64);
    grid.iter()
        .map(|row| {
            let mut bits = vec![0u64; words];
            for (k, &c) in row.iter().enumerate() {
                if c == '#' {
                    bits[k / 64] |= 1 << (k % 64);
                }
            }
            bits
        })
        .collect()
}

/// Word j of `bits >> x`, treating `bits` as one long number.
fn shr(bits: &[u64], j: usize, x: usize) -> u64 {
    let (q, r) = (j + x / 64, x % 64);
    let lo = bits.get(q).copied().unwrap_or(0);
    if r == 0 {
        return lo;
    }
    let hi = bits.get(q + 1).copied().unwrap_or(0);
    (lo >> r) | (hi << (64 - r))
}

fn part_1_popcount(grid: &[Vec<char>]) -> u64 {
    let (h, w) = (grid.len(), grid.first().map_or(0, Vec::len));
    let words = w.div_ceil(64);
    let rows = bitset_rows(grid); // the `rows` block from part_1_popcount, moved into a function
    let mut both = vec![0u64; words];
    let mut sum = 0;

    for i in 0..h {
        for x in 1..(h - i).min(w) {
            // Bit k of `both` is set when column k is '#' in row i and in row i + x.
            for (b, (top, bottom)) in both.iter_mut().zip(rows[i].iter().zip(&rows[i + x])) {
                *b = top & bottom;
            }
            // A square of size x at column k needs bits k and k + x of `both`.
            sum += (0..words)
                .map(|j| u64::from((both[j] & shr(&both, j, x)).count_ones()))
                .sum::<u64>();
        }
    }
    sum
}

#[allow(unused)]
fn part_2_popcount(grid: &[Vec<char>]) -> u64 {
    let (h, w) = (grid.len(), grid.first().map_or(0, Vec::len));
    let words = w.div_ceil(64);
    let rows = bitset_rows(grid); // the `rows` block from part_1_popcount, moved into a function
    let mut sum = 0;

    for i in 0..h {
        for x in 1..(h - i).min(w) {
            for y in 0..(h - i - x).min(w - x) {
                // Leftmost corner: row i + x, column c. Then clockwise from the top:
                // row i at c + y, row i + y at c + x + y, row i + x + y at c + x.
                let (left, top, right, bottom) =
                    (&rows[i + x], &rows[i], &rows[i + y], &rows[i + x + y]);
                sum += (0..words)
                    .map(|j| {
                        let all =
                            left[j] & shr(top, j, y) & shr(right, j, x + y) & shr(bottom, j, x);
                        u64::from(all.count_ones())
                    })
                    .sum::<u64>();
            }
        }
    }
    sum
}

#[allow(unused)]
fn part_1(grid: &[Vec<char>]) -> u64 {
    let (h, w) = (grid.len(), grid.first().map_or(0, Vec::len));
    let mut sum = 0;
    for i in 0..h {
        for k in 0..w {
            if grid[i][k] != '#' {
                continue;
            }

            for x in 1..(h - i).min(w - k) {
                if grid[i][k + x] == '#' && grid[i + x][k] == '#' && grid[i + x][k + x] == '#' {
                    sum += 1;
                }
            }
        }
    }
    sum
}

fn part_2(grid: &[Vec<char>]) -> u64 {
    let (h, w) = (grid.len(), grid.first().map_or(0, Vec::len));
    let mut sum = 0;
    for i in 0..h {
        for k in 0..w {
            if grid[i][k] != '#' {
                continue;
            }

            for x in 1..(h - i).min(w - k) {
                for y in 0..=k.min(h - i - x - 1) {
                    if grid[i + y][k + x] == '#'
                        && grid[i + y + x][k + x - y] == '#'
                        && grid[i + x][k - y] == '#'
                    {
                        sum += 1;
                    }
                }
            }
        }
    }
    sum
}

fn main() -> Result<(), Box<dyn Error>> {
    let contents = read_to_string(env::args().nth(1).expect("Input file expected as argument"))?;

    let input = parse_input(&contents);

    println!("Part 1: {}", part_1_popcount(&input));
    println!("Part 2: {}", part_2(&input));

    Ok(())
}
