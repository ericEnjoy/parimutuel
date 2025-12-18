#[test_only]
module parimutuel::market_tests;

use parimutuel::market;
use parimutuel::oracle_mock;
use sui::test_scenario::{Self, Scenario, TxContextBuilder};
use sui::clock::{Self, Clock};
use sui::coin;
use sui::sui::SUI;

#[test]
fun test_create_market_success() {
    
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    market::create_market(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    end_scenario(scenario, clock);
}

#[test, expected_failure]
fun test_create_market_failure_with_cutoff_time() {
    
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    market::create_market(0, 100, 1000, 10, 100, oracle_cap, &clock, tx_context);
    end_scenario(scenario, clock);
}

#[test, expected_failure]
fun test_create_market_failure_with_min_max_outcome() {
    
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    market::create_market(100, 0, 20000, 10, 100, oracle_cap, &clock, tx_context);
    end_scenario(scenario, clock);
}

#[test, expected_failure]
fun test_create_market_failure_with_max_bucket() {
    
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    market::create_market(0, 100, 20000, 10, 256, oracle_cap, &clock, tx_context);
    end_scenario(scenario, clock);
}

#[test]
fun test_place_bet_success() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    let coin_sui = coin::mint_for_testing<SUI>(1_000_000_000_000, tx_context);
    let receipt = market::place_bet(&mut market, 50, coin_sui, &clock, tx_context);
    transfer::public_transfer(receipt, @0x1234);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

#[test, expected_failure]
fun test_place_bet_failure_with_after_cutoff_time() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    let coin_sui = coin::mint_for_testing<SUI>(1_000_000_000_000, tx_context);
    // increase system timestamp to 30000
    clock::increment_for_testing(&mut clock, 20000);
    let receipt = market::place_bet(&mut market, 50, coin_sui, &clock, tx_context);
    transfer::public_transfer(receipt, @0x1234);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

#[test, expected_failure]
fun test_place_bet_failure_with_bet_outside() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    let coin_sui = coin::mint_for_testing<SUI>(1_000_000_000_000, tx_context);
    let receipt = market::place_bet(&mut market, 101, coin_sui, &clock, tx_context);
    transfer::public_transfer(receipt, @0x1234);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

#[test]
fun test_resolve_success() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    clock::increment_for_testing(&mut clock, 20000);
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    market::resolve_market(&mut market, 50, oracle_cap, &clock);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

#[test]
fun test_cancel_success() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    clock::increment_for_testing(&mut clock, 20000);
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    market::cancel_market(&mut market, oracle_cap);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

#[test, expected_failure]
fun test_cancel_failure_with_wrong_oracle() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    clock::increment_for_testing(&mut clock, 20000);
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xb));
    market::cancel_market(&mut market, oracle_cap);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

#[test, expected_failure]
fun test_resolve_failure_with_wrong_oracle() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    clock::increment_for_testing(&mut clock, 20000);
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xb));
    market::resolve_market(&mut market, 50, oracle_cap, &clock);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

#[test]
fun test_claims_success() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    let coin_sui = coin::mint_for_testing<SUI>(1_000_000_000_000, tx_context);
    let mut receipt = market::place_bet(&mut market, 50, coin_sui, &clock, tx_context);

    clock::increment_for_testing(&mut clock, 20000);
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    market::resolve_market(&mut market, 50, oracle_cap, &clock);

    let payout = market::claim(&mut market, &mut receipt, tx_context);
    assert!(coin::value(&payout) == 1000000000000, 1);
    coin::burn_for_testing(payout);
    transfer::public_transfer(receipt, @0x1234);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}


#[test, expected_failure]
fun test_double_claims_failure() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    let coin_sui = coin::mint_for_testing<SUI>(1_000_000_000_000, tx_context);
    let mut receipt = market::place_bet(&mut market, 50, coin_sui, &clock, tx_context);

    clock::increment_for_testing(&mut clock, 20000);
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    market::resolve_market(&mut market, 50, oracle_cap, &clock);

    let payout = market::claim(&mut market, &mut receipt, tx_context);
    coin::burn_for_testing(payout);
    // double claim 
    let payout = market::claim(&mut market, &mut receipt, tx_context);
    coin::burn_for_testing(payout);
    transfer::public_transfer(receipt, @0x1234);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

#[test]
fun test_accounting_success() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    let coin_sui = coin::mint_for_testing<SUI>(1_000_000_000_000, tx_context);
    let mut receipt_1 = market::place_bet(&mut market, 50, coin_sui, &clock, tx_context);
    let coin_sui = coin::mint_for_testing<SUI>(2_000_000_000_000, tx_context);
    let mut receipt_2 = market::place_bet(&mut market, 10, coin_sui, &clock, tx_context);

    clock::increment_for_testing(&mut clock, 20000);
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    market::resolve_market(&mut market, 50, oracle_cap, &clock);

    let payout_1 = market::claim(&mut market, &mut receipt_1, tx_context);
    let payout_2 = market::claim(&mut market, &mut receipt_2, tx_context);
    let payout_1_amount = coin::value(&payout_1);
    let payout_2_amount = coin::value(&payout_2);
    let total_payout_amount = payout_1_amount + payout_2_amount;
    assert!(total_payout_amount <= 3_000_000_000_000, 1);
    coin::burn_for_testing(payout_1);
    coin::burn_for_testing(payout_2);
    transfer::public_transfer(receipt_1, @0x1234);
    transfer::public_transfer(receipt_2, @0x1234);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

#[test]
fun test_ordering_accurate() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    let coin_sui = coin::mint_for_testing<SUI>(1_000_000_000_000, tx_context);
    let mut receipt_1 = market::place_bet(&mut market, 50, coin_sui, &clock, tx_context);
    let coin_sui = coin::mint_for_testing<SUI>(2_000_000_000_000, tx_context);
    let mut receipt_2 = market::place_bet(&mut market, 10, coin_sui, &clock, tx_context);

    clock::increment_for_testing(&mut clock, 20000);
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    market::cancel_market(&mut market, oracle_cap);

    let payout_1 = market::refund(&mut market, &mut receipt_1, tx_context);
    let payout_2 = market::refund(&mut market, &mut receipt_2, tx_context);
    let payout_1_amount = coin::value(&payout_1);
    let payout_2_amount = coin::value(&payout_2);
    assert!(payout_1_amount == 1_000_000_000_000, 1);
    assert!(payout_2_amount == 2_000_000_000_000, 1);
    coin::burn_for_testing(payout_1);
    coin::burn_for_testing(payout_2);
    transfer::public_transfer(receipt_1, @0x1234);
    transfer::public_transfer(receipt_2, @0x1234);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

#[test]
fun test_cancellation_allow_refund() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 100, 20000, 10, 100, oracle_cap, &clock, tx_context);
    let coin_sui = coin::mint_for_testing<SUI>(1_000_000_000_000, tx_context);
    let mut receipt_1 = market::place_bet(&mut market, 50, coin_sui, &clock, tx_context);

    clock::increment_for_testing(&mut clock, 20000);
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    market::cancel_market(&mut market,oracle_cap);

    let payout_1 = market::refund(&mut market, &mut receipt_1, tx_context);
    coin::burn_for_testing(payout_1);
    transfer::public_transfer(receipt_1, @0x1234);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

#[test]
fun test_return_nothing_when_total_score_is_zero() {
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    let(_ctx_builder, mut scenario, mut clock) = set_scenario();
    let tx_context = test_scenario::ctx(&mut scenario);
    clock::increment_for_testing(&mut clock, 10000);
    let mut market = market::create_market_for_testing(0, 250, 20000, 1, 251, oracle_cap, &clock, tx_context);
    let coin_sui = coin::mint_for_testing<SUI>(1_000_000_000_000, tx_context);
    let mut receipt_1 = market::place_bet(&mut market, 250, coin_sui, &clock, tx_context);

    clock::increment_for_testing(&mut clock, 20000);
    let oracle_cap = oracle_mock::create_oracle_cap(object::id_from_address(@0xa));
    market::resolve_market(&mut market, 1, oracle_cap, &clock);

    let payout_1 = market::claim(&mut market, &mut receipt_1, tx_context);
    let payout_1_amount = coin::value(&payout_1);
    assert!(payout_1_amount == 0, 2);
    coin::burn_for_testing(payout_1);
    transfer::public_transfer(receipt_1, @0x1234);
    market::destroy_market_for_testing(market);
    end_scenario(scenario, clock);
}

fun set_scenario(): (TxContextBuilder, Scenario, Clock) {
    let mut scenario = test_scenario::begin(@0x1234);
    let ctx_builder = test_scenario::ctx_builder(&scenario);
    test_scenario::create_system_objects(&mut scenario);
    let tx_context = test_scenario::ctx(&mut scenario);
    let clock = clock::create_for_testing(tx_context);
    (ctx_builder, scenario, clock)
}

fun end_scenario(scenario: Scenario, clock: Clock) {
    test_scenario::end(scenario);
    clock::destroy_for_testing(clock);
}