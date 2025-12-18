module parimutuel::oracle_mock;

public struct OracleCap has drop {
    id: ID
}

public fun get_oracle_id_by_cap(oracle_cap: &OracleCap): ID {
    oracle_cap.id
}


// some functions to get oracle info or state

// test
#[test_only]
public fun create_oracle_cap(id: ID): OracleCap {

    OracleCap {id}

}