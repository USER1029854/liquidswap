module 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::bin_helper {
    use 0x1::error;
    use 0x1::math64;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::fees_helper;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::fp128_math;
    public fun assert_correct_liq_direction(p0: u64, p1: u64, p2: u32, p3: u32) {
        loop {
            if (p3 < p2) {
                if (p0 == 0) break;
                abort 102
            };
            if (!(p3 > p2)) break;
            if (p1 == 0) break;
            abort 103
        };
    }
    public fun compute_effective_amounts_in(p0: u128, p1: u128, p2: u64, p3: u64, p4: u128): (u64, u64) {
        if (p0 > p1) {
            let _v0 = p0 - p1;
            let _v1 = _v0 >> 64u8;
            if (_v1 != 0u128) {
                let _v2 = math64::min(_v1 as u64, p3);
                p3 = p3 - _v2;
                let _v3 = _v1 << 64u8;
                _v0 = _v0 - _v3
            };
            if (_v0 >= p4) {
                let _v4 = math64::min((_v0 / p4) as u64, p2);
                p2 = p2 - _v4
            }
        };
        (p2, p3)
    }
    public fun get_amounts_out_from_shares(p0: u64, p1: u64, p2: u64, p3: u64): (u64, u64) {
        let _v0 = 0;
        let _v1 = 0;
        if (p0 > 0) {
            let _v2 = p3;
            if (!(_v2 != 0)) {
                let _v3 = error::invalid_argument(4);
                abort _v3
            };
            let _v4 = p2 as u128;
            let _v5 = p0 as u128;
            let _v6 = _v4 * _v5;
            let _v7 = _v2 as u128;
            _v0 = (_v6 / _v7) as u64
        };
        if (p1 > 0) {
            let _v8 = p3;
            if (!(_v8 != 0)) {
                let _v9 = error::invalid_argument(4);
                abort _v9
            };
            let _v10 = p2 as u128;
            let _v11 = p1 as u128;
            let _v12 = _v10 * _v11;
            let _v13 = _v8 as u128;
            _v1 = (_v12 / _v13) as u64
        };
        (_v0, _v1)
    }
    public fun get_composition_fees(p0: u64, p1: u64, p2: &fees_helper::StaticFeeParams, p3: u64, p4: u64, p5: u64, p6: u64): (u64, u64) {
        let _v0;
        let _v1;
        loop {
            if (!(p6 == 0)) {
                let _v2 = p0 + p3;
                let _v3 = p1 + p4;
                let _v4 = p5 + p6;
                let (_v5,_v6) = get_amounts_out_from_shares(_v2, _v3, p6, _v4);
                let _v7 = _v6;
                let _v8 = _v5;
                let _v9 = fees_helper::get_total_fee(p2);
                _v1 = 0;
                _v0 = 0;
                if (_v8 > p3) {
                    _v0 = fees_helper::get_composition_fee(p4 - _v7, _v9);
                    break
                };
                if (!(_v7 > p4)) break;
                _v1 = fees_helper::get_composition_fee(p3 - _v8, _v9);
                break
            };
            return (0, 0)
        };
        (_v1, _v0)
    }
    public fun get_liquidity_fp64(p0: u64, p1: u64, p2: u128): u128 {
        let _v0 = 0u256;
        if (p0 > 0) {
            let _v1 = p0 as u256;
            let _v2 = p2 as u256;
            _v0 = _v1 * _v2
        };
        if (p1 > 0) {
            let _v3 = (p1 as u256) << 64u8;
            _v0 = _v0 + _v3
        };
        assert!(_v0 <= 340282366920938463463374607431768211455u256, 101);
        _v0 as u128
    }
    public fun get_price_from_id_fp64(p0: u32, p1: u32): u128 {
        let _v0;
        let _v1;
        assert!(p0 <= 16777215u32, 100);
        if (p0 >= 8388608u32) {
            let _v2 = p0 - 8388608u32;
            _v1 = false;
            _v0 = _v2
        } else {
            let _v3 = 8388608u32 - p0;
            _v1 = true;
            _v0 = _v3
        };
        let _v4 = _v0;
        if (_v4 == 0u32) return 18446744073709551616u128;
        fp128_math::power_fp64(fp128_math::price_base_fp64(p1), _v4, _v1)
    }
}
