module 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::fees_helper {
    use 0x1::signer;
    use 0x1::timestamp;
    friend 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::pool;
    struct FeesConfiguration has key {
        max_protocol_fee: u128,
        max_flashloan_fee: u128,
    }
    struct StaticFeeParams has copy, store {
        base_fee: u128,
        bin_step: u32,
        filter_period: u64,
        decay_period: u64,
        reduction_factor: u32,
        variable_fee_control: u32,
        protocol_share: u128,
        max_volatility_accum: u32,
        flashloan_fee: u128,
        volatility_accumulator: u32,
        volatility_ref: u32,
        index_ref: u32,
        last_update_time: u64,
    }
    fun compute_new_volatility_ref(p0: &StaticFeeParams): u32 {
        let _v0 = *&p0.volatility_accumulator;
        let _v1 = *&p0.reduction_factor;
        _v0 * _v1 / 10000u32
    }
    public fun compute_newly_introduced_volatility(p0: u32, p1: u32): u32 {
        let _v0;
        if (p1 > p0) _v0 = p1 - p0 else _v0 = p0 - p1;
        _v0
    }
    public fun create_static_fees_params(p0: u128, p1: u32, p2: u64, p3: u64, p4: u32, p5: u32, p6: u128, p7: u32, p8: u128): StaticFeeParams
        acquires FeesConfiguration
    {
        let _v0 = p1 as u128;
        let _v1 = p0 * _v0 * 10000000000u128;
        validate_parameters_internal(_v1, p2, p3, p4, p6, p8);
        StaticFeeParams{base_fee: _v1, bin_step: p1, filter_period: p2, decay_period: p3, reduction_factor: p4, variable_fee_control: p5, protocol_share: p6, max_volatility_accum: p7, flashloan_fee: p8, volatility_accumulator: 0u32, volatility_ref: 0u32, index_ref: 0u32, last_update_time: 0}
    }
    public fun destroy_static_fee_params(p0: StaticFeeParams) {
        let StaticFeeParams{base_fee: _v0, bin_step: _v1, filter_period: _v2, decay_period: _v3, reduction_factor: _v4, variable_fee_control: _v5, protocol_share: _v6, max_volatility_accum: _v7, flashloan_fee: _v8, volatility_accumulator: _v9, volatility_ref: _v10, index_ref: _v11, last_update_time: _v12} = p0;
    }
    public fun get_base_fee(p0: &StaticFeeParams): u128 {
        *&p0.base_fee
    }
    public fun get_bin_step(p0: &StaticFeeParams): u32 {
        *&p0.bin_step
    }
    public fun get_composition_fee(p0: u64, p1: u128): u64 {
        let _v0 = p1 as u256;
        assert!(_v0 <= 100000000000000000u256, 105);
        let _v1 = (p0 as u256) * _v0;
        let _v2 = _v0 + 1000000000000000000u256;
        (_v1 * _v2 / 1000000000000000000000000000000000000u256) as u64
    }
    public fun get_configuration(): (u128, u128)
        acquires FeesConfiguration
    {
        let _v0 = borrow_global<FeesConfiguration>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        let _v1 = *&_v0.max_protocol_fee;
        let _v2 = *&_v0.max_flashloan_fee;
        (_v1, _v2)
    }
    public fun get_fee_amount(p0: u64, p1: u128): u64 {
        let _v0 = p1 as u256;
        assert!(_v0 <= 100000000000000000u256, 105);
        let _v1 = 1000000000000000000u256 - _v0;
        (((p0 as u256) * _v0 + _v1 - 1u256) / _v1) as u64
    }
    public fun get_fee_amount_from(p0: u64, p1: u128): u64 {
        let _v0 = p1 as u256;
        assert!(_v0 <= 100000000000000000u256, 105);
        (((p0 as u256) * _v0 + 999999999999999999u256) / 1000000000000000000u256) as u64
    }
    public fun get_flashloan_fee(p0: &StaticFeeParams): u128 {
        *&p0.flashloan_fee
    }
    public fun get_flashloan_fee_amounts(p0: &StaticFeeParams, p1: u64, p2: u64): (u64, u64) {
        let _v0 = p1 as u128;
        let _v1 = *&p0.flashloan_fee;
        let _v2 = (_v0 * _v1 + 999999u128) / 1000000u128;
        let _v3 = p2 as u128;
        let _v4 = *&p0.flashloan_fee;
        let _v5 = (_v3 * _v4 + 999999u128) / 1000000u128;
        let _v6 = _v2 as u64;
        let _v7 = _v5 as u64;
        (_v6, _v7)
    }
    public fun get_index_ref(p0: &StaticFeeParams): u32 {
        *&p0.index_ref
    }
    public fun get_last_update_time(p0: &StaticFeeParams): u64 {
        *&p0.last_update_time
    }
    public fun get_max_volatility_accum(p0: &StaticFeeParams): u32 {
        *&p0.max_volatility_accum
    }
    public fun get_periods(p0: &StaticFeeParams): (u64, u64) {
        let _v0 = *&p0.filter_period;
        let _v1 = *&p0.decay_period;
        (_v0, _v1)
    }
    public fun get_protocol_fee(p0: &StaticFeeParams): u128 {
        *&p0.protocol_share
    }
    public fun get_protocol_fee_amount(p0: &StaticFeeParams, p1: u64): u64 {
        let _v0 = p1 as u128;
        let _v1 = *&p0.protocol_share;
        (_v0 * _v1 / 10000u128) as u64
    }
    public fun get_protocol_fee_amount_x_y(p0: &StaticFeeParams, p1: u64, p2: u64): (u64, u64) {
        let _v0 = p1 as u128;
        let _v1 = *&p0.protocol_share;
        let _v2 = _v0 * _v1 / 10000u128;
        let _v3 = p2 as u128;
        let _v4 = *&p0.protocol_share;
        let _v5 = _v3 * _v4 / 10000u128;
        let _v6 = _v2 as u64;
        let _v7 = _v5 as u64;
        (_v6, _v7)
    }
    public fun get_reduction_factor(p0: &StaticFeeParams): u32 {
        *&p0.reduction_factor
    }
    public fun get_total_fee(p0: &StaticFeeParams): u128 {
        let _v0 = *&p0.base_fee;
        let _v1 = get_variable_fee(p0);
        _v0 + _v1
    }
    public fun get_variable_fee(p0: &StaticFeeParams): u128 {
        let _v0 = 0u128;
        if (*&p0.variable_fee_control != 0u32) {
            let _v1 = (*&p0.variable_fee_control) as u128;
            let _v2 = (*&p0.volatility_accumulator) as u128;
            let _v3 = (*&p0.bin_step) as u128;
            let _v4 = _v2 * _v3;
            _v0 = (_v4 * _v4 * _v1 + 99u128) / 100u128
        };
        _v0
    }
    public fun get_variable_fee_control(p0: &StaticFeeParams): u32 {
        *&p0.variable_fee_control
    }
    public fun get_volatility_accumulator(p0: &StaticFeeParams): u32 {
        *&p0.volatility_accumulator
    }
    public fun get_volatility_reference(p0: &StaticFeeParams): u32 {
        *&p0.volatility_ref
    }
    friend fun initialize(p0: &signer, p1: u128, p2: u128) {
        assert!(signer::address_of(p0) == @0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883, 203);
        assert!(p1 <= 10000u128, 201);
        assert!(p2 <= 1000000u128, 202);
        let _v0 = FeesConfiguration{max_protocol_fee: p1, max_flashloan_fee: p2};
        move_to<FeesConfiguration>(p0, _v0);
    }
    friend fun update_configuration(p0: u128, p1: u128)
        acquires FeesConfiguration
    {
        assert!(p0 <= 10000u128, 201);
        assert!(p1 <= 1000000u128, 202);
        let _v0 = borrow_global_mut<FeesConfiguration>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        let _v1 = &mut _v0.max_protocol_fee;
        *_v1 = p0;
        let _v2 = &mut _v0.max_flashloan_fee;
        *_v2 = p1;
    }
    friend fun update_fee_params(p0: &mut StaticFeeParams, p1: u128, p2: u64, p3: u64, p4: u32, p5: u32, p6: u128, p7: u32, p8: u128)
        acquires FeesConfiguration
    {
        let _v0 = (*&p0.bin_step) as u128;
        let _v1 = p1 * _v0 * 10000000000u128;
        validate_parameters_internal(_v1, p2, p3, p4, p6, p8);
        let _v2 = &mut p0.base_fee;
        *_v2 = _v1;
        let _v3 = &mut p0.filter_period;
        *_v3 = p2;
        let _v4 = &mut p0.decay_period;
        *_v4 = p3;
        let _v5 = &mut p0.reduction_factor;
        *_v5 = p4;
        let _v6 = &mut p0.variable_fee_control;
        *_v6 = p5;
        let _v7 = &mut p0.protocol_share;
        *_v7 = p6;
        let _v8 = &mut p0.max_volatility_accum;
        *_v8 = p7;
        let _v9 = &mut p0.flashloan_fee;
        *_v9 = p8;
    }
    friend fun update_references(p0: &mut StaticFeeParams, p1: u32) {
        let _v0 = timestamp::now_seconds();
        let _v1 = *&p0.last_update_time;
        let _v2 = _v0 - _v1;
        let _v3 = *&p0.decay_period;
        if (_v2 >= _v3) {
            let _v4 = &mut p0.index_ref;
            *_v4 = p1;
            let _v5 = &mut p0.volatility_ref;
            *_v5 = 0u32
        } else {
            let _v6 = *&p0.filter_period;
            if (_v2 >= _v6) {
                let _v7 = &mut p0.index_ref;
                *_v7 = p1;
                let _v8 = compute_new_volatility_ref(freeze(p0));
                let _v9 = &mut p0.volatility_ref;
                *_v9 = _v8
            }
        };
        let _v10 = &mut p0.last_update_time;
        *_v10 = _v0;
    }
    friend fun update_volatility_accumulator(p0: &mut StaticFeeParams, p1: u32): u32 {
        let _v0 = compute_newly_introduced_volatility(*&p0.index_ref, p1);
        let _v1 = *&p0.volatility_ref;
        let _v2 = _v0 * 10000u32;
        let _v3 = _v1 + _v2;
        let _v4 = *&p0.max_volatility_accum;
        if (_v3 > _v4) _v3 = _v4;
        let _v5 = &mut p0.volatility_accumulator;
        *_v5 = _v3;
        _v3
    }
    friend fun update_volatility_parameters(p0: &mut StaticFeeParams, p1: u32): u32 {
        update_references(p0, p1);
        update_volatility_accumulator(p0, p1)
    }
    fun validate_parameters_internal(p0: u128, p1: u64, p2: u64, p3: u32, p4: u128, p5: u128)
        acquires FeesConfiguration
    {
        let _v0 = borrow_global<FeesConfiguration>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        assert!(p1 < p2, 100);
        assert!(p3 <= 10000u32, 101);
        let _v1 = *&_v0.max_protocol_fee;
        assert!(p4 <= _v1, 102);
        let _v2 = *&_v0.max_flashloan_fee;
        assert!(p5 <= _v2, 103);
        let _v3 = 100000000000000000u256 as u128;
        assert!(p0 <= _v3, 104);
    }
}
