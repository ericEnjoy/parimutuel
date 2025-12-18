/*
/// Module: parimutuel
module parimutuel::parimutuel;
*/

// For Move coding conventions, see
// https://docs.sui.io/concepts/sui-move-concepts/conventions

module parimutuel::market;

use parimutuel::weights;
use parimutuel::oracle_mock::{Self, OracleCap};
use sui::balance::{Self, Balance};
use sui::sui::SUI;
use sui::event;
use sui::coin::{Self, Coin};
use sui::clock::{Self, Clock};
use std::vector::{tabulate};

const EInvalidOutcomeBound: u64 = 0;
const EInvalidCutoffTime: u64 = 1;
const EBucketSizeSettingError: u64 = 2;
const EInvalidMaxBucket: u64 = 3;
const EMarketNotOpen: u64 = 4;
const EMarketNotCancel: u64 = 5;
const EPredictionOutOfBound: u64 = 6;
const EInvalidOracle: u64 = 7;
const EMarketNotResolved: u64 = 8;
const EReceiptIsClaimed: u64 = 9;
const EOutcomeOutOfBound: u64 = 10;
const EMarketCutoffTimeExpired: u64 = 11;
const EMarketCutoffTimeNotExpired: u64 = 12;
const EInvalidOutcomeMaxBucketRelationship: u64 = 13;

const MAX_BUCKET_SIZE: u64 = 255;
const DECAY_FACTOR: u128 = 800_000_000_000_000_000; // represent as 0.8

public struct Market has key {
    id: UID,
    creator: address,
    state: u8,            // OPEN = 0, RESOLVED = 1, CANCELED = 2
    min_outcome: u64,
    max_outcome: u64,
    cutoff_time: u64,
    bucket_size: u64,
    max_bucket: u64,
    total_staked: u64,
    total_score_fp: u128,
    outcome: Option<u64>,
    vault: Balance<SUI>,
    oracle: ID, // OR oracle capability id
    bucket_totals: vector<u64>   // prediction buckets
}

public struct BetReceipt has key, store {
    id: UID,
    market_id: ID,
    owner: address,
    prediction: u64,
    amount: u64,
    claimed: bool
}

public struct MarketCreated has copy, store, drop {
    market_id: ID,
    creator: address,
    oracle_cap_id: ID,
    min_outcome: u64,
    max_outcome: u64,
    max_buckets: u64,
    bucket_size: u64,
    total_buckets_init: u64
}

public struct BetPlaced has copy, store, drop {
    market_id: ID,
    receipt_id: ID,
    prediction: u64,
    staked_amount: u64
}

public struct MarketResolved has copy, store, drop {
    market_id: ID,
    outcome: u64,
    total_fp_score: u128,
    total_staked: u64
}

public struct MarketCanceled has copy, store, drop {
    market_id: ID,
    total_staked: u64
}

public struct Claimed has copy, store, drop {
    market_id: ID,
    receipt_id: ID,
    fp_score: u128,
    claimed_amount: u64
}

public struct Refunded has copy, store, drop {
    market_id: ID,
    receipt_id: ID,
    claimed_amount: u64
}


public fun create_market(
    min_outcome: u64, 
    max_outcome: u64, 
    cutoff_time: u64, 
    bucket_size: u64, 
    max_bucket: u64, 
    oracle_cap: OracleCap,
    clock: &Clock,
    ctx: &mut TxContext
) {
    // assert min/max outcome correctness
    assert!(min_outcome < max_outcome, EInvalidOutcomeBound);
    // assert cutoff time is valid
    assert!(cutoff_time > clock::timestamp_ms(clock), EInvalidCutoffTime);
    // assert bucket_size/max_bucket is correct
    assert!((max_outcome - min_outcome)/bucket_size <= max_bucket, EBucketSizeSettingError);
    // assert max_bucket not exceed MAX_BUCKET_SIZE
    assert!(max_bucket <= MAX_BUCKET_SIZE, EInvalidMaxBucket);
    // assert max bucket is enough
    assert!(((max_outcome - min_outcome) / bucket_size + 1) <= max_bucket, EInvalidOutcomeMaxBucketRelationship);

    let market = new_market(min_outcome, max_outcome, cutoff_time, bucket_size, max_bucket, oracle_cap, ctx);

    event::emit(MarketCreated{
        market_id: object::uid_to_inner(&market.id),
        creator: market.creator,
        oracle_cap_id: market.oracle,
        min_outcome: market.min_outcome,
        max_outcome: market.max_outcome,
        max_buckets: market.max_bucket,
        bucket_size: market.bucket_size,
        total_buckets_init: max_bucket
    });

    transfer::share_object(market);

}

fun new_market(
    min_outcome: u64, 
    max_outcome: u64, 
    cutoff_time: u64, 
    bucket_size: u64, 
    max_bucket: u64, 
    oracle_cap: OracleCap,
    ctx: &mut TxContext
): Market {

    let bucket_totals = tabulate!(max_bucket, |_| 0 );

    let market = Market{
        id: object::new(ctx),
        creator: tx_context::sender(ctx),
        state: 0,
        min_outcome,
        max_outcome,
        cutoff_time,
        bucket_size,
        max_bucket,
        total_staked: 0,
        total_score_fp: 0,
        outcome: option::none<u64>(),
        vault: balance::zero<SUI>(),
        oracle: oracle_mock::get_oracle_id_by_cap(&oracle_cap),
        bucket_totals
    };
    market
}

public fun place_bet(
    market: &mut Market, 
    prediction: u64, 
    coin: Coin<SUI>, 
    clock: &Clock,
    ctx: &mut TxContext
): BetReceipt {

    // assert cutoff time
    assert_market_cutoff_time_not_expired(market, clock);
    // assert prediction in range
    assert_prediction_in_range(market, prediction);
    // assert market state
    assert_market_state_is_open(market);
    //todo: maybe assert minimal coin balance can participant
    //calculate prediction in which bucket then accumulate the stake amount
    let bucket = scalar_in_which_bucket(market, prediction);
    let coin_value = coin.value();
    let bucket_stake_amount = market.bucket_totals.borrow_mut((bucket as u64));
    *bucket_stake_amount = *bucket_stake_amount + coin_value;
    market.total_staked = market.total_staked + coin_value;
    // put coin into vault
    coin::put(&mut market.vault, coin);
    let bet_receipt = BetReceipt {
        id: object::new(ctx),
        market_id: object::id(market),
        owner: tx_context::sender(ctx),
        prediction,
        amount: coin_value,
        claimed: false
    };
    event::emit(BetPlaced{
        market_id: object::uid_to_inner(&market.id),
        receipt_id: object::uid_to_inner(&bet_receipt.id),
        prediction: bet_receipt.prediction,
        staked_amount: bet_receipt.amount
    });
    bet_receipt
}

public fun resolve_market(
    market: &mut Market, 
    outcome: u64, 
    oracle_cap: OracleCap, 
    clock: &Clock
) {
    // assert market state
    assert_market_cutoff_time_expired(market, clock);
    // assert outcome in range
    assert_outcome_in_range(market, outcome);
    // assert oracle_cap
    verify_oracle_cap(market, &oracle_cap);

    //todo: calculate total fp
    let mut fp_total: u128 = 0;
    let outcome_bucket = scalar_in_which_bucket(market, outcome);
    market.bucket_totals.length().do!(|index| {
        let stake_amount = *market.bucket_totals.borrow(index); 
        let pow_num = abs_minus((index as u8), outcome_bucket);
        let weight = weights::weight(DECAY_FACTOR, pow_num, true);
        let fp = (stake_amount as u128) * weight; 
        fp_total = fp_total + fp;
    });
    // update market state
    market.outcome.fill(outcome);
    market.state = 1;
    market.total_score_fp = fp_total;

    event::emit(MarketResolved{
        market_id: object::uid_to_inner(&market.id),
        outcome,
        total_fp_score: market.total_score_fp,
        total_staked: market.total_staked
    });

}

public fun claim(market: &mut Market, receipt: &mut BetReceipt, ctx: &mut TxContext): Coin<SUI> {
    // assert market state
    assert!(market.state == 1, EMarketNotResolved);
    // assert receipt state
    assert!(!receipt.claimed, EReceiptIsClaimed);
    // calculate payout
    let prediction_bucket = scalar_in_which_bucket(market, receipt.prediction);
    let outcome = *market.outcome.borrow();
    let outcome_bucket = scalar_in_which_bucket(market, outcome);
    let pow_num = abs_minus(prediction_bucket, outcome_bucket);
    let weight = weights::weight(DECAY_FACTOR, pow_num, false);
    let fp = (receipt.amount as u128) * weight;
    // return nothing when total_score_fp is 0 
    let payout_amount_u256 = if(market.total_score_fp != 0) {
        ((fp as u256) * (market.total_staked as u256)) / (market.total_score_fp as u256)
    } else {
        0
    };

    let payout_amount = payout_amount_u256 as u64;
    // change receipt state
    receipt.claimed = true;
    event::emit(Claimed{
        market_id: object::uid_to_inner(&market.id),
        receipt_id: object::uid_to_inner(&receipt.id),
        fp_score: fp,
        claimed_amount: payout_amount
    });
    // do the transfer
    let payout = market.vault.split(payout_amount);
    coin::from_balance(payout, ctx)
}

public fun cancel_market(market: &mut Market, oracle_cap: OracleCap) {
    // assert market state
    assert_market_state_is_open(market);
    // verify oracle cap 
    verify_oracle_cap(market, &oracle_cap);
    // change market state
    market.state = 2;
    event::emit(MarketCanceled{
        market_id: object::uid_to_inner(&market.id),
        total_staked: market.total_staked
    });

}

public fun refund(
    market: &mut Market, receipt: &mut BetReceipt, ctx: &mut TxContext
): Coin<SUI> {
    // assert market state
    assert_market_state_is_cancel(market);
    // assert receipt state 
    assert!(!receipt.claimed, EReceiptIsClaimed);
    receipt.claimed = true;
    // emit event
    event::emit(Refunded{
        market_id: object::uid_to_inner(&market.id),
        receipt_id: object::uid_to_inner(&receipt.id),
        claimed_amount: receipt.amount
    });
    // do the transfer
    let refund = market.vault.split(receipt.amount);
    coin::from_balance(refund, ctx)

}

///// view
public fun get_market_cutoff_time(market: &Market): u64 {
    market.cutoff_time
}

public fun get_max_bucket(market: &Market): u64 {
    market.max_bucket
}

public fun get_min_outcome(market: &Market): u64 {
    market.min_outcome
}

public fun get_max_outcome(market: &Market): u64 {
    market.max_outcome
}

public fun get_market_state(market: &Market): u8 {
    market.state
} 

public fun get_market_bucket_size(market: &Market): u64 {
    market.bucket_size
}

/// internal functions
fun assert_market_state_is_open(market: &Market) {
    let state = get_market_state(market);
    assert!(state == 0, EMarketNotOpen);
}

fun assert_market_state_is_cancel(market: &Market) {
    let state = get_market_state(market);
    assert!(state == 2, EMarketNotCancel);
}

fun assert_market_cutoff_time_not_expired(market: &Market, clock: &Clock) {
    let cutoff_time = get_market_cutoff_time(market);
    assert!(clock::timestamp_ms(clock) < cutoff_time, EMarketCutoffTimeExpired);
}

fun assert_market_cutoff_time_expired(market: &Market, clock: &Clock) {
    let cutoff_time = get_market_cutoff_time(market);
    assert!(clock::timestamp_ms(clock) >= cutoff_time, EMarketCutoffTimeNotExpired);
}

fun assert_prediction_in_range(market: &Market, prediction: u64) {
    let min_outcome = get_min_outcome(market);
    let max_outcome = get_max_outcome(market);
    assert!(prediction >= min_outcome, EPredictionOutOfBound);
    assert!(prediction <= max_outcome, EPredictionOutOfBound);
}

fun verify_oracle_cap(market: &Market, oracle_cap: &OracleCap) {
    let oracle_id = oracle_mock::get_oracle_id_by_cap(oracle_cap);
    assert!(oracle_id == market.oracle, EInvalidOracle);
}

fun assert_outcome_in_range(market: &Market, outcome: u64) {
    let min_outcome = get_min_outcome(market);
    let max_outcome = get_max_outcome(market);
    assert!(outcome >= min_outcome, EOutcomeOutOfBound);
    assert!(outcome <= max_outcome, EOutcomeOutOfBound);
}

fun scalar_in_which_bucket(market: &Market, scalar: u64): u8 {
    let min_outcome = get_min_outcome(market);
    let bucket_size = get_market_bucket_size(market);
    let bucket = (scalar - min_outcome) / bucket_size;
    (bucket as u8)
}

fun abs_minus(a: u8, b: u8): u8 {
    if (a >= b) {
        a - b
    } else {
        b - a
    }
}

#[test_only]
public fun create_market_for_testing(
    min_outcome: u64, 
    max_outcome: u64, 
    cutoff_time: u64, 
    bucket_size: u64, 
    max_bucket: u64, 
    oracle_cap: OracleCap,
    _clock: &Clock,
    ctx: &mut TxContext
): Market {
    new_market(min_outcome, max_outcome, cutoff_time, bucket_size, max_bucket, oracle_cap, ctx)
}

#[test_only]
public fun destroy_market_for_testing(market: Market) {
    let Market{
        id,
        creator: _,
        state: _,
        min_outcome: _,
        max_outcome: _,
        cutoff_time: _,
        bucket_size: _,
        max_bucket: _,
        total_staked: _,
        total_score_fp: _,
        outcome: _,
        vault,
        oracle: _,
        bucket_totals: _
    } = market;
    balance::destroy_for_testing(vault);
    object::delete(id);
}
