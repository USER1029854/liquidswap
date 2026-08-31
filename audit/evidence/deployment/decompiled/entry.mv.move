module 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::entry {
    use 0x1::coin;
    use 0x1::option;
    use 0x1::signer;
    use 0x1::vector;
    use 0x3::token;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::pool;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::router;
    public entry fun add_liquidity<T0, T1, T2>(p0: &signer, p1: u64, p2: u64, p3: vector<u32>, p4: u32, p5: u32, p6: vector<u64>, p7: vector<u64>, p8: u64, p9: u64) {
        let _v0 = coin::withdraw<T0>(p0, p1);
        let _v1 = coin::withdraw<T1>(p0, p2);
        let (_v2,_v3,_v4) = router::add_liquidity<T0, T1, T2>(_v0, _v1, p3, p4, p5, p6, p7, p8, p9);
        let _v5 = _v2;
        while (!vector::is_empty<token::Token>(&_v5)) {
            let _v6 = vector::pop_back<token::Token>(&mut _v5);
            token::deposit_token(p0, _v6);
            continue
        };
        vector::destroy_empty<token::Token>(_v5);
        let _v7 = signer::address_of(p0);
        coin::deposit<T0>(_v7, _v3);
        coin::deposit<T1>(_v7, _v4);
    }
    public entry fun initialize(p0: &signer, p1: address, p2: address, p3: address, p4: u128, p5: u128) {
        router::initialize(p0, p1, p2, p3, p4, p5);
    }
    public entry fun register_pool_with_custom_fee_params<T0, T1, T2>(p0: &signer, p1: u32, p2: u128, p3: u64, p4: u64, p5: u32, p6: u32, p7: u128, p8: u32, p9: u128) {
        router::register_pool<T0, T1, T2>(p0, p1, p2, p3, p4, p5, p6, p7, p8, p9);
    }
    public entry fun remove_liquidity<T0, T1, T2>(p0: &signer, p1: vector<u32>, p2: vector<u64>, p3: u64, p4: u64) {
        let _v0 = vector::empty<token::Token>();
        let _v1 = vector::length<u32>(&p1);
        let _v2 = 0;
        while (_v2 < _v1) {
            let _v3 = *vector::borrow<u32>(&p1, _v2);
            let _v4 = *vector::borrow<u64>(&p2, _v2);
            let (_v5,_v6,_v7) = pool::get_bin_fields<T0, T1, T2>(_v3);
            let _v8 = token::create_token_id(option::destroy_some<token::TokenDataId>(_v7), 0);
            let _v9 = token::withdraw_token(p0, _v8, _v4);
            vector::push_back<token::Token>(&mut _v0, _v9);
            _v2 = _v2 + 1;
            continue
        };
        let (_v10,_v11) = router::remove_liquidity<T0, T1, T2>(_v0, p3, p4);
        let _v12 = signer::address_of(p0);
        if (!coin::is_account_registered<T0>(_v12)) coin::register<T0>(p0);
        if (!coin::is_account_registered<T1>(_v12)) coin::register<T1>(p0);
        coin::deposit<T0>(_v12, _v10);
        coin::deposit<T1>(_v12, _v11);
    }
    public entry fun swap_exact_x_for_y<T0, T1, T2>(p0: &signer, p1: u64, p2: u64) {
        let _v0 = router::swap_exact_x_for_y<T0, T1, T2>(coin::withdraw<T0>(p0, p1), p2);
        let _v1 = signer::address_of(p0);
        if (!coin::is_account_registered<T1>(_v1)) coin::register<T1>(p0);
        coin::deposit<T1>(_v1, _v0);
    }
    public entry fun swap_exact_y_for_x<T0, T1, T2>(p0: &signer, p1: u64, p2: u64) {
        let _v0 = router::swap_exact_y_for_x<T0, T1, T2>(coin::withdraw<T1>(p0, p1), p2);
        let _v1 = signer::address_of(p0);
        if (!coin::is_account_registered<T0>(_v1)) coin::register<T0>(p0);
        coin::deposit<T0>(_v1, _v0);
    }
    public entry fun swap_x_for_exact_y<T0, T1, T2>(p0: &signer, p1: u64, p2: u64) {
        let (_v0,_v1) = router::swap_x_for_exact_y<T0, T1, T2>(coin::withdraw<T0>(p0, p1), p2);
        let _v2 = signer::address_of(p0);
        if (!coin::is_account_registered<T1>(_v2)) coin::register<T1>(p0);
        coin::deposit<T0>(_v2, _v1);
        coin::deposit<T1>(_v2, _v0);
    }
    public entry fun swap_y_for_exact_x<T0, T1, T2>(p0: &signer, p1: u64, p2: u64) {
        let (_v0,_v1) = router::swap_y_for_exact_x<T0, T1, T2>(coin::withdraw<T1>(p0, p1), p2);
        let _v2 = signer::address_of(p0);
        if (!coin::is_account_registered<T0>(_v2)) coin::register<T0>(p0);
        coin::deposit<T1>(_v2, _v1);
        coin::deposit<T0>(_v2, _v0);
    }
}
