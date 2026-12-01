#![feature(binary_heap_into_iter_sorted)]

use std::{
    collections::{BTreeMap, BinaryHeap},
    env,
    error::Error,
    fs::read_to_string,
};

fn parse_input(input: &str) -> Result<Vec<u64>, Box<dyn Error>> {
    Ok(input
        .lines()
        .map(str::parse)
        .collect::<Result<Vec<_>, _>>()?)
}

fn max_three(nums: &[u64], max_heap: bool) -> u64 {
    nums.iter()
        .fold(BTreeMap::default(), |mut acc, x| {
            *acc.entry(x).or_insert(1) += 1;
            acc
        })
        .iter()
        .fold(BinaryHeap::default(), |mut acc, x| {
            acc.push((*x.1 * if max_heap { 1 } else { -1 }, **x.0));
            acc
        })
        .into_iter_sorted()
        .take(3)
        .fold(1, |acc, x| acc * x.1)
}

fn part_1(nums: &[u64]) -> u64 {
    max_three(nums, true)
}

fn part_2(nums: &[u64]) -> u64 {
    max_three(nums, false)
}

fn main() -> Result<(), Box<dyn Error>> {
    let contents = read_to_string(env::args().nth(1).expect("Input file expected as argument"))?;

    let nums = parse_input(&contents)?;
    println!("Part 1: {}", part_1(&nums));
    println!("Part 2: {}", part_2(&nums));

    Ok(())
}
