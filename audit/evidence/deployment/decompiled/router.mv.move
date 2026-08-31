module 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::router {
    use 0x1::coin;
    use 0x1::error;
    use 0x3::token;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::bin_helper;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::fp64_math;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::pool;
    public fun add_liquidity<T0, T1, T2>(p0: coin::Coin<T0>, p1: coin::Coin<T1>, p2: vector<u32>, p3: u32, p4: u32, p5: vector<u64>, p6: vector<u64>, p7: u64, p8: u64): (vector<token::Token>, coin::Coin<T0>, coin::Coin<T1>) {
        let _v0 = pool::get_active_bin_id<T0, T1, T2>();
        assert_active_bin_slippage(_v0, p3, p4);
        let _v1 = 0;
        let _v2 = 0x1::vector::length<u32>(&p2);
        'l0: loop {
            let _v3;
            if (_v0 > p3) {
                let _v4 = _v0 - p3;
                loop {
                    if (!(_v1 < _v2)) break 'l0;
                    let _v5 = 0x1::vector::borrow_mut<u32>(&mut p2, _v1);
                    *_v5 = *_v5 + _v4;
                    if (!(*_v5 < 16777216u32)) break;
                    _v1 = _v1 + 1;
                    continue
                };
                abort 106
            } else _v3 = p3 - _v0;
            loop {
                if (!(_v1 < _v2)) break 'l0;
                let _v6 = 0x1::vector::borrow_mut<u32>(&mut p2, _v1);
                if (!(*_v6 >= _v3)) break;
                *_v6 = *_v6 - _v3;
                _v1 = _v1 + 1;
                continue
            };
            abort 106
        };
        let (_v7,_v8,_v9) = add_liquidity_inner<T0, T1, T2>(p0, p1, p2, p5, p6, p7, p8);
        (_v7, _v8, _v9)
    }
    fun add_liquidity_inner<T0, T1, T2>(p0: coin::Coin<T0>, p1: coin::Coin<T1>, p2: vector<u32>, p3: vector<u64>, p4: vector<u64>, p5: u64, p6: u64): (vector<token::Token>, coin::Coin<T0>, coin::Coin<T1>) {
        let _v0 = coin::value<T0>(&p0);
        let _v1 = coin::value<T1>(&p1);
        let (_v2,_v3,_v4) = pool::mint<T0, T1, T2>(p0, p1, p2, p3, p4);
        let _v5 = _v4;
        let _v6 = _v3;
        let _v7 = coin::value<T0>(&_v6);
        assert!(_v0 - _v7 >= p5, 107);
        let _v8 = coin::value<T1>(&_v5);
        assert!(_v1 - _v8 >= p6, 107);
        (_v2, _v6, _v5)
    }
    fun assert_active_bin_slippage(p0: u32, p1: u32, p2: u32) {
        let _v0;
        let _v1;
        if (p1 < 16777216u32) _v1 = p2 < 16777216u32 else _v1 = false;
        assert!(_v1, 103);
        let _v2 = p1 + p2;
        if (p0 <= _v2) {
            let _v3 = p0 + p2;
            _v0 = p1 <= _v3
        } else _v0 = false;
        assert!(_v0, 104);
    }
    public fun get_amounts_out_from_shares_burn(p0: u64, p1: u64, p2: u64, p3: u64): (u64, u64) {
        let (_v0,_v1) = bin_helper::get_amounts_out_from_shares(p0, p1, p2, p3);
        (_v0, _v1)
    }
    public fun get_price_from_bin_id(p0: u32, p1: u32): u128 {
        bin_helper::get_price_from_id_fp64(p0, p1)
    }
    public fun get_prices_from_bin_ids(p0: vector<u32>, p1: u32): vector<u128> {
        let _v0 = 0x1::vector::empty<u128>();
        let _v1 = 0x1::vector::length<u32>(&p0);
        let _v2 = 0;
        while (_v2 < _v1) {
            let _v3 = bin_helper::get_price_from_id_fp64(*0x1::vector::borrow<u32>(&p0, _v2), p1);
            0x1::vector::push_back<u128>(&mut _v0, _v3);
            _v2 = _v2 + 1;
            continue
        };
        _v0
    }
    public fun get_shares_and_effective_amounts_in(p0: u64, p1: u64, p2: u64, p3: u64, p4: u128, p5: u64): (u64, u64, u64) {
        let _v0;
        let _v1;
        let _v2;
        let _v3;
        let _v4;
        let _v5;
        if (p2 == 0) _v0 = p3 == 0 else _v0 = false;
        'l0: loop {
            loop {
                if (!_v0) {
                    let _v6;
                    let _v7;
                    _v4 = bin_helper::get_liquidity_fp64(p2, p3, p4);
                    _v1 = bin_helper::get_liquidity_fp64(p0, p1, p4);
                    if (p5 == 0) _v6 = true else _v6 = _v4 == 0u128;
                    if (_v6) _v7 = true else _v7 = _v1 == 0u128;
                    if (_v7) break;
                    let _v8 = p5 as u128;
                    _v3 = _v1;
                    _v2 = _v8;
                    _v5 = _v4;
                    if (_v3 != 0u128) break 'l0;
                    let _v9 = error::invalid_argument(4);
                    abort _v9
                };
                return (0, p2, p3)
            };
            return ((_v4 >> 64u8) as u64, 0, 0)
        };
        let _v10 = _v5 as u256;
        let _v11 = _v2 as u256;
        let _v12 = _v10 * _v11;
        let _v13 = _v3 as u256;
        let _v14 = ((_v12 / _v13) as u128) as u64;
        let _v15 = _v14 as u128;
        let _v16 = p5 as u128;
        let _v17 = fp64_math::mul_div_round_up(_v15, _v1, _v16);
        let (_v18,_v19) = bin_helper::compute_effective_amounts_in(_v4, _v17, p2, p3, p4);
        let _v20 = p2 - _v18;
        let _v21 = p3 - _v19;
        (_v14, _v20, _v21)
    }
    public fun initialize(p0: &signer, p1: address, p2: address, p3: address, p4: u128, p5: u128) {
        pool::initialize(p0, p1, p2, p3, p4, p5);
    }
    public fun register_pool<T0, T1, T2>(p0: &signer, p1: u32, p2: u128, p3: u64, p4: u64, p5: u32, p6: u32, p7: u128, p8: u32, p9: u128) {
        pool::register_pool<T0, T1, T2>(p0, p1, p2, p3, p4, p5, p6, p7, p8, p9);
    }
    public fun remove_liquidity<T0, T1, T2>(p0: vector<token::Token>, p1: u64, p2: u64): (coin::Coin<T0>, coin::Coin<T1>) {
        let _v0;
        let (_v1,_v2) = pool::burn<T0, T1, T2>(p0);
        let _v3 = _v2;
        let _v4 = _v1;
        if (coin::value<T0>(&_v4) >= p1) _v0 = coin::value<T1>(&_v3) >= p2 else _v0 = false;
        assert!(_v0, 105);
        (_v4, _v3)
    }
    public fun swap_exact_x_for_y<T0, T1, T2>(p0: coin::Coin<T0>, p1: u64): coin::Coin<T1> {
        let _v0 = pool::swap_x_for_y<T0, T1, T2>(p0);
        assert!(coin::value<T1>(&_v0) >= p1, 100);
        _v0
    }
    public fun swap_exact_y_for_x<T0, T1, T2>(p0: coin::Coin<T1>, p1: u64): coin::Coin<T0> {
        let _v0 = pool::swap_y_for_x<T0, T1, T2>(p0);
        assert!(coin::value<T0>(&_v0) >= p1, 100);
        _v0
    }
    public fun swap_x_for_exact_y<T0, T1, T2>(p0: coin::Coin<T0>, p1: u64): (coin::Coin<T1>, coin::Coin<T0>) {
        let (_v0,_v1,_v2) = pool::get_amount_in<T0, T1, T2>(p1, false);
        let _v3 = _v0;
        assert!(_v1 == 0, 101);
        let _v4 = coin::value<T0>(&p0);
        assert!(_v3 <= _v4, 102);
        let _v5 = &mut p0;
        let _v6 = _v4 - _v3;
        let _v7 = coin::extract<T0>(_v5, _v6);
        (pool::swap_x_for_y<T0, T1, T2>(p0), _v7)
    }
    public fun swap_y_for_exact_x<T0, T1, T2>(p0: coin::Coin<T1>, p1: u64): (coin::Coin<T0>, coin::Coin<T1>) {
        let (_v0,_v1,_v2) = pool::get_amount_in<T0, T1, T2>(p1, true);
        let _v3 = _v0;
        assert!(_v1 == 0, 101);
        let _v4 = coin::value<T1>(&p0);
        assert!(_v3 <= _v4, 102);
        let _v5 = &mut p0;
        let _v6 = _v4 - _v3;
        let _v7 = coin::extract<T1>(_v5, _v6);
        (pool::swap_y_for_x<T0, T1, T2>(p0), _v7)
    }
}
