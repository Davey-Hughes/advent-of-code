use std::{env, error::Error, fs::read_to_string};

fn parse_input(input: &str) -> Vec<&str> {
    input.lines().collect::<Vec<_>>()
}

fn period(s: &str) -> usize {
    let b = s.as_bytes();
    (1..=b.len())
        .find(|&p| {
            (0..p).all(|r| {
                let mut known = b[r..].iter().step_by(p).filter(|&&c| c != b'?');
                let first = known.next();
                known.all(|c| Some(c) == first)
            })
        })
        .unwrap_or(0)
}

fn part_1(barcodes: &[&str]) -> usize {
    barcodes.iter().map(|l| period(l)).sum()
}

fn part_2(barcodes: &[&str]) -> usize {
    period(&barcodes.concat())
}

fn main() -> Result<(), Box<dyn Error>> {
    let contents = read_to_string(env::args().nth(1).expect("Input file expected as argument"))?;

    let input = parse_input(&contents);

    println!("Part 1: {}", part_1(&input));
    println!("Part 2: {}", part_2(&input));

    Ok(())
}
