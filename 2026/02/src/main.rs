use std::{env, error::Error, fs::read_to_string};

#[derive(Clone, Copy, Debug)]
#[repr(u8)]
enum Roygbv {
    R = 0,
    O,
    Y,
    G,
    B,
    V,
}

impl TryFrom<char> for Roygbv {
    type Error = String;

    fn try_from(c: char) -> Result<Self, Self::Error> {
        match c {
            'r' => Ok(Self::R),
            'o' => Ok(Self::O),
            'y' => Ok(Self::Y),
            'g' => Ok(Self::G),
            'b' => Ok(Self::B),
            'v' => Ok(Self::V),
            _ => Err(format!("unexpected input {c:?}")),
        }
    }
}

fn parse_input(input: &str) -> Result<Vec<Roygbv>, Box<dyn Error>> {
    Ok(input
        .trim()
        .chars()
        .map(Roygbv::try_from)
        .collect::<Result<_, _>>()?)
}

fn distance(input: &[Roygbv]) -> i64 {
    let colors = input.iter().map(|&x| x as i64);

    std::iter::once(0)
        .chain(colors.clone())
        .zip(colors)
        .map(|(prev, cur)| (cur - prev - 1).rem_euclid(6) + 1)
        .sum()
}

fn part_1(input: &[Roygbv]) -> i64 {
    distance(input)
}

fn part_2(input: &mut [Roygbv]) -> i64 {
    input.sort_unstable_by_key(|&c| (6 - c as u8) % 6);
    distance(input)
}

fn main() -> Result<(), Box<dyn Error>> {
    let contents = read_to_string(env::args().nth(1).expect("Input file expected as argument"))?;

    let mut input = parse_input(&contents)?;

    println!("Part 1: {}", part_1(&input));
    println!("Part 2: {}", part_2(&mut input));

    Ok(())
}
