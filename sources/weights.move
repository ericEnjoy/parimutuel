module parimutuel::weights;

const EInvalidDecayFactor: u64 = 0;

const DENOMINATOR: u128 = 1_000_000_000_000_000_000;

public fun weight(decay_factor: u128, num: u8, round_up: bool): u128 {
    assert!(decay_factor <= DENOMINATOR, EInvalidDecayFactor);
    if (num == 0) {
        return DENOMINATOR
    };

    let mut factor = decay_factor; 
    let mut num_mut = num;
    let mut res: u128 = DENOMINATOR;
    while (num_mut > 0) {

        if (num_mut % 2 == 1) {
            res = fixed_mul_u128(res, factor);
            if(res == 0) break;
        };

        factor = fixed_mul_u128(factor, factor);
        
        num_mut = num_mut >> 1;
    };
    if(round_up) res = res + 1;
    res
} 

public fun get_denominator(): u128 {
    DENOMINATOR
}

fun fixed_mul_u128(a: u128, b: u128): u128 {
    let product = (a as u256) * (b as u256);
    let result = product / (DENOMINATOR as u256);
    (result as u128)
}