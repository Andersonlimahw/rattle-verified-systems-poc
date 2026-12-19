#[test]
fn linked_example() {
    assert_eq!(smoke(), 0);
}

#[test]
fn every_small_ring_state() {
    for cap in 1..=32 {
        for h in 0..cap {
            for n in 0..=cap {
                let mut cells: Vec<u32> = (1..=cap as u32).collect();
                let before = cells.clone();
                let mut expected: Vec<_> = (0..n).map(|i| before[(h + i) % cap]).collect();
                let mut head = h;
                let mut count = ring::push(&mut cells, h, n, 0);
                if n < cap {
                    expected.push(0);
                }
                let mut physical = before;
                if n < cap {
                    physical[(h + n) % cap] = 0;
                }
                assert_eq!(cells, physical);
                assert_eq!(count, expected.len());
                for sample in expected {
                    let (ok, next, left, value) = ring::pop(&cells, head, count);
                    assert_eq!(
                        (ok, next, left, value),
                        (true, (head + 1) % cap, count - 1, sample)
                    );
                    head = next;
                    count = left;
                }
                assert_eq!(ring::pop(&cells, head, count), (false, head, 0, 0));
            }
        }
    }
}

#[test]
fn ledger_against_checked_arithmetic() {
    let edges = [0, 1, 2, 100, u64::MAX / 2, u64::MAX - 1, u64::MAX];
    for a in edges {
        for b in edges {
            for n in edges {
                let actual = ledger::transfer(a, b, n);
                let expected = match (a.checked_sub(n), b.checked_add(n)) {
                    (Some(x), Some(y)) => (true, x, y),
                    _ => (false, a, b),
                };
                assert_eq!(actual, expected);
                assert_eq!(actual.1 as u128 + actual.2 as u128, a as u128 + b as u128);
            }
        }
    }
}

#[test]
fn every_length_octet_at_and_around_all_sizes() {
    assert_eq!(frame::decode(&[]), (false, 0));
    for declared in 0..=255u8 {
        for kind in [0, 42, 255] {
            let mut data = [99; 258];
            data[0] = declared;
            data[1] = kind;
            for size in 1..=data.len() {
                let expected = if size == 2 + declared as usize {
                    (true, kind)
                } else {
                    (false, 0)
                };
                assert_eq!(frame::decode(&data[..size]), expected);
            }
        }
    }
}
