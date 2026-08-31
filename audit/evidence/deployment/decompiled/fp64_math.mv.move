module 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::fp64_math {
    public fun div_fp64_to_u64_round_up(p0: u64, p1: u128): u64 {
        let _v0;
        assert!(p1 > 0u128, 901);
        let _v1 = p0 as u128;
        let _v2 = (_v1 << 64u8) / p1;
        let _v3 = p1 * _v2;
        let _v4 = _v1 << 64u8;
        if (_v3 < _v4) _v0 = _v2 + 1u128 else _v0 = _v2;
        let _v5 = _v0;
        assert!(_v5 <= 18446744073709551615u128, 902);
        _v5 as u64
    }
    fun fp64_to_u64_round_up(p0: u128): u64 {
        let _v0;
        if (p0 << 64u8 != 0u128) _v0 = (p0 >> 64u8) + 1u128 else _v0 = p0 >> 64u8;
        let _v1 = _v0;
        assert!(_v1 <= 18446744073709551615u128, 902);
        _v1 as u64
    }
    public fun mul_div_round_up(p0: u128, p1: u128, p2: u128): u128 {
        assert!(p2 > 0u128, 901);
        let _v0 = p0 as u256;
        let _v1 = p1 as u256;
        let _v2 = p2 as u256;
        let _v3 = _v0 * _v1 / _v2;
        if (_v0 * _v1 % _v2 != 0u256) _v3 = _v3 + 1u256;
        assert!(_v3 <= 340282366920938463463374607431768211455u256, 902);
        _v3 as u128
    }
    public fun mul_fp64_to_u64_round_up(p0: u64, p1: u128): u64 {
        fp64_to_u64_round_up((p0 as u128) * p1)
    }
}
