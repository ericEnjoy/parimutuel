/*
#[test_only]
module parimutuel::parimutuel_tests;
// uncomment this line to import the module
// use parimutuel::parimutuel;

const ENotImplemented: u64 = 0;

#[test]
fun test_parimutuel() {
    // pass
}

#[test, expected_failure(abort_code = ::parimutuel::parimutuel_tests::ENotImplemented)]
fun test_parimutuel_fail() {
    abort ENotImplemented
}
*/

#[test_only]
module parimutuel::weights_tests;

use parimutuel::weights;

#[test, expected_failure]
fun test_decay_factor_failure() {
    let mut decay_factor = weights::get_denominator();
    decay_factor = decay_factor + 1;
    weights::weight(decay_factor, 10, false);
}

#[test]
fun test_weight_calc() {
    // decay factor 0.9
    let decay_factor = 900_000_000_000_000_000;
    let weight = weights::weight(decay_factor, 1, false);
    assert!(weight == 900_000_000_000_000_000, 1);
    let weight = weights::weight(decay_factor, 2, false);
    assert!(weight == 810_000_000_000_000_000, 2);
    let weight = weights::weight(decay_factor, 3, false);
    assert!(weight == 729_000_000_000_000_000, 3);
    let weight = weights::weight(decay_factor, 4, false);
    assert!(weight == 656_100_000_000_000_000, 4);
    let weight = weights::weight(decay_factor, 255, false);
    assert!(weight == 2147038, 255);

    // decay factor 0.7
    let decay_factor = 700_000_000_000_000_000;
    let weight = weights::weight(decay_factor, 1, false);
    assert!(weight == 700_000_000_000_000_000, 1);
    let weight = weights::weight(decay_factor, 2, false);
    assert!(weight == 490_000_000_000_000_000, 2);
    let weight = weights::weight(decay_factor, 3, false);
    assert!(weight == 343_000_000_000_000_000, 3);
    let weight = weights::weight(decay_factor, 116, false);
    assert!(weight == 1, 116);
    let weight = weights::weight(decay_factor, 117, false);
    assert!(weight == 0, 117);
}