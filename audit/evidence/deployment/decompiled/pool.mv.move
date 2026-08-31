module 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::pool {
    use 0x1::account;
    use 0x1::coin;
    use 0x1::comparator;
    use 0x1::error;
    use 0x1::event;
    use 0x1::option;
    use 0x1::signer;
    use 0x1::string;
    use 0x1::table;
    use 0x1::type_info;
    use 0x1::vector;
    use 0x3::property_map;
    use 0x3::token;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::bin_helper;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::bin_steps;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::config;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::emergency;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::fees_helper;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::fp64_math;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::lb_token;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::oracle;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::treasury;
    use 0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85::tree_math;
    struct Bin has store {
        reserves_x: u64,
        reserves_y: u64,
        token_data_id: token::TokenDataId,
    }
    struct BurnEvent has drop, store {
        bin_ids: vector<u32>,
        x_liq_reedemed: vector<u64>,
        y_liq_reedemed: vector<u64>,
        lb_tokens_to_burn: vector<u64>,
    }
    struct ChangeFeeParamsEvent has drop, store {
        base_factor: u128,
        filter_period: u64,
        decay_period: u64,
        reduction_factor: u32,
        variable_fee_control: u32,
        protocol_share: u128,
        max_volatility_accum: u32,
        flashloan_fee: u128,
    }
    struct CompositionFeesEvent has drop, store {
        bin_id: u32,
        fee_x: u64,
        fee_y: u64,
        protocol_fee_x: u64,
        protocol_fee_y: u64,
    }
    struct Flashloan<phantom T0, phantom T1, phantom T2> {
        loan_x: u64,
        loan_y: u64,
    }
    struct FlashloanEvent has drop, store {
        loan_x: u64,
        loan_y: u64,
        fee_x: u64,
        fee_y: u64,
        protocol_fee_x: u64,
        protocol_fee_y: u64,
    }
    struct InitConfiguration has key {
        resource_signer_cap: account::SignerCapability,
        pool_counter: u128,
        pool_created_handler: event::EventHandle<PoolCreatedEvent>,
    }
    struct PoolCreatedEvent has drop, store {
        x: type_info::TypeInfo,
        y: type_info::TypeInfo,
        bin_step: u32,
        pool_id: u128,
    }
    struct MintEvent has drop, store {
        bin_ids: vector<u32>,
        x_liq: vector<u64>,
        y_liq: vector<u64>,
        lb_tokens_minted: vector<u64>,
    }
    struct Pool<phantom T0, phantom T1, phantom T2> has key {
        active_bin_id: u32,
        bin_step: u32,
        tree: tree_math::BinsTree,
        bins: table::Table<u32, Bin>,
        coins_x: coin::Coin<T0>,
        coins_y: coin::Coin<T1>,
        collection_name: string::String,
        is_locked: bool,
        fee_params: fees_helper::StaticFeeParams,
        swap_event_handler: event::EventHandle<SwapEvent>,
        mint_event_handler: event::EventHandle<MintEvent>,
        composition_fees_event_handler: event::EventHandle<CompositionFeesEvent>,
        burn_event_handler: event::EventHandle<BurnEvent>,
        flashloan_event_handler: event::EventHandle<FlashloanEvent>,
        change_fee_params_event_handler: event::EventHandle<ChangeFeeParamsEvent>,
    }
    struct SwapEvent has drop, store {
        bin_ids: vector<u32>,
        x_in: vector<u64>,
        y_in: vector<u64>,
        x_out: vector<u64>,
        y_out: vector<u64>,
        volatility_accumulators: vector<u32>,
        fees: vector<u64>,
        protocol_fees: vector<u64>,
        active_bin_id: u32,
    }
    public fun is_locked<T0, T1, T2>(): bool
        acquires Pool
    {
        *&borrow_global<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883).is_locked
    }
    public fun burn<T0, T1, T2>(p0: vector<token::Token>): (coin::Coin<T0>, coin::Coin<T1>)
        acquires InitConfiguration, Pool
    {
        assert!(vector::length<token::Token>(&p0) > 0, 11);
        let _v0 = borrow_global_mut<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        assert!(!*&_v0.is_locked, 19);
        let _v1 = account::create_signer_with_capability(&borrow_global<InitConfiguration>(@0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85).resource_signer_cap);
        let _v2 = &_v1;
        let _v3 = vector::empty<u32>();
        let _v4 = vector::empty<u64>();
        let _v5 = vector::empty<u64>();
        let _v6 = vector::empty<u64>();
        let _v7 = BurnEvent{bin_ids: _v3, x_liq_reedemed: _v4, y_liq_reedemed: _v5, lb_tokens_to_burn: _v6};
        let _v8 = 0;
        let _v9 = 0;
        while (!vector::is_empty<token::Token>(&p0)) {
            let _v10 = vector::pop_back<token::Token>(&mut p0);
            let (_v11,_v12,_v13) = unwrap_liq_nft<T0, T1, T2>(freeze(_v0), _v2, _v10);
            let _v14 = _v12;
            let _v15 = _v11;
            let (_v16,_v17,_v18) = burn_bin_liquidity<T0, T1, T2>(_v0, _v15, _v14);
            let _v19 = _v17;
            let _v20 = _v16;
            let _v21 = *&_v0.collection_name;
            token::burn_by_creator(_v2, @0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883, _v21, _v13, 0, _v15);
            _v8 = _v8 + _v20;
            _v9 = _v9 + _v19;
            vector::push_back<u32>(&mut (&mut _v7).bin_ids, _v14);
            vector::push_back<u64>(&mut (&mut _v7).lb_tokens_to_burn, _v15);
            vector::push_back<u64>(&mut (&mut _v7).x_liq_reedemed, _v20);
            vector::push_back<u64>(&mut (&mut _v7).y_liq_reedemed, _v19);
            if (!_v18) continue;
            tree_math::remove_from_tree(&mut _v0.tree, _v14);
            let Bin{reserves_x: _v22, reserves_y: _v23, token_data_id: _v24} = table::remove<u32, Bin>(&mut _v0.bins, _v14);
            continue
        };
        vector::destroy_empty<token::Token>(p0);
        event::emit_event<BurnEvent>(&mut _v0.burn_event_handler, _v7);
        let _v25 = coin::extract<T0>(&mut _v0.coins_x, _v8);
        let _v26 = coin::extract<T1>(&mut _v0.coins_y, _v9);
        (_v25, _v26)
    }
    fun burn_bin_liquidity<T0, T1, T2>(p0: &mut Pool<T0, T1, T2>, p1: u64, p2: u32): (u64, u64, bool) {
        let _v0;
        let _v1 = table::borrow_mut<u32, Bin>(&mut p0.bins, p2);
        let _v2 = *&_v1.reserves_x;
        let _v3 = *&_v1.reserves_y;
        let _v4 = lb_token::get_supply_by_token_data_id(*&_v1.token_data_id);
        let (_v5,_v6) = bin_helper::get_amounts_out_from_shares(_v2, _v3, p1, _v4);
        let _v7 = _v6;
        let _v8 = _v5;
        _v2 = _v2 - _v8;
        _v3 = _v3 - _v7;
        let _v9 = &mut _v1.reserves_x;
        *_v9 = _v2;
        let _v10 = &mut _v1.reserves_y;
        *_v10 = _v3;
        if (_v2 == 0) _v0 = _v3 == 0 else _v0 = false;
        (_v8, _v7, _v0)
    }
    public fun exists_at<T0, T1, T2>(): bool {
        exists<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883)
    }
    public fun flashloan<T0, T1, T2>(p0: u64, p1: u64): (coin::Coin<T0>, coin::Coin<T1>, Flashloan<T0, T1, T2>)
        acquires Pool
    {
        let _v0;
        emergency::assert_no_emergency();
        if (p0 > 0) _v0 = true else _v0 = p1 > 0;
        assert!(_v0, 12);
        let _v1 = borrow_global_mut<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        assert!(!*&_v1.is_locked, 19);
        let _v2 = &mut _v1.is_locked;
        *_v2 = true;
        let _v3 = coin::extract<T0>(&mut _v1.coins_x, p0);
        let _v4 = coin::extract<T1>(&mut _v1.coins_y, p1);
        let _v5 = Flashloan<T0, T1, T2>{loan_x: p0, loan_y: p1};
        (_v3, _v4, _v5)
    }
    public fun get_active_bin_id<T0, T1, T2>(): u32
        acquires Pool
    {
        *&borrow_global<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883).active_bin_id
    }
    public fun get_amount_in<T0, T1, T2>(p0: u64, p1: bool): (u64, u64, u64)
        acquires Pool
    {
        let _v0;
        let _v1;
        let _v2 = borrow_global<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        let _v3 = *&_v2.bin_step;
        let _v4 = *&_v2.active_bin_id;
        let _v5 = *&_v2.fee_params;
        fees_helper::update_references(&mut _v5, _v4);
        let _v6 = !table::contains<u32, Bin>(&_v2.bins, _v4);
        'l1: loop {
            loop {
                if (_v6) {
                    let _v7 = tree_math::find_first_bin(&_v2.tree, _v4, !p1);
                    if (option::is_none<u32>(&_v7)) break;
                    _v4 = option::destroy_some<u32>(_v7)
                };
                _v0 = 0;
                _v1 = 0;
                'l0: loop {
                    loop {
                        let _v8;
                        let _v9 = table::borrow<u32, Bin>(&_v2.bins, _v4);
                        if (p1) _v8 = *&_v9.reserves_x else _v8 = *&_v9.reserves_y;
                        let _v10 = _v8;
                        if (_v10 > 0) {
                            let _v11;
                            let _v12;
                            let _v13 = bin_helper::get_price_from_id_fp64(_v4, _v3);
                            if (_v10 > p0) _v12 = p0 else _v12 = _v10;
                            let _v14 = _v12;
                            let _v15 = fees_helper::update_volatility_accumulator(&mut _v5, _v4);
                            if (p1) _v11 = fp64_math::mul_fp64_to_u64_round_up(_v14, _v13) else _v11 = fp64_math::div_fp64_to_u64_round_up(_v14, _v13);
                            let _v16 = _v11;
                            let _v17 = fees_helper::get_total_fee(&_v5);
                            let _v18 = fees_helper::get_fee_amount(_v16, _v17);
                            let _v19 = _v16 + _v18;
                            _v0 = _v0 + _v19;
                            p0 = p0 - _v14;
                            _v1 = _v1 + _v18
                        };
                        if (p0 == 0) break;
                        let _v20 = tree_math::find_first_bin(&_v2.tree, _v4, !p1);
                        if (option::is_none<u32>(&_v20)) break 'l0;
                        _v4 = option::destroy_some<u32>(_v20);
                        continue
                    };
                    break 'l1
                };
                break 'l1
            };
            fees_helper::destroy_static_fee_params(_v5);
            return (0, p0, 0)
        };
        fees_helper::destroy_static_fee_params(_v5);
        (_v0, p0, _v1)
    }
    public fun get_amount_out<T0, T1, T2>(p0: u64, p1: bool): (u64, u64, u64)
        acquires Pool
    {
        let _v0;
        let _v1;
        let _v2 = borrow_global<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        let _v3 = *&_v2.bin_step;
        let _v4 = *&_v2.active_bin_id;
        let _v5 = *&_v2.fee_params;
        fees_helper::update_references(&mut _v5, _v4);
        let _v6 = !table::contains<u32, Bin>(&_v2.bins, _v4);
        'l1: loop {
            loop {
                if (_v6) {
                    let _v7 = tree_math::find_first_bin(&_v2.tree, _v4, !p1);
                    if (option::is_none<u32>(&_v7)) break;
                    _v4 = option::destroy_some<u32>(_v7)
                };
                _v0 = 0;
                _v1 = 0;
                'l0: loop {
                    loop {
                        let _v8;
                        let _v9 = table::borrow<u32, Bin>(&_v2.bins, _v4);
                        if (p1) _v8 = *&_v9.reserves_x else _v8 = *&_v9.reserves_y;
                        if (_v8 > 0) {
                            let _v10 = fees_helper::update_volatility_accumulator(&mut _v5, _v4);
                            let _v11 = &_v5;
                            let (_v12,_v13,_v14,_v15) = get_amounts(_v9, _v11, _v3, _v4, p1, p0);
                            p0 = p0 - _v12;
                            _v0 = _v0 + _v13;
                            _v1 = _v1 + _v14 + _v15
                        };
                        if (p0 == 0) break;
                        let _v16 = tree_math::find_first_bin(&_v2.tree, _v4, !p1);
                        if (option::is_none<u32>(&_v16)) break 'l0;
                        _v4 = option::destroy_some<u32>(_v16);
                        continue
                    };
                    break 'l1
                };
                break 'l1
            };
            fees_helper::destroy_static_fee_params(_v5);
            return (0, p0, 0)
        };
        fees_helper::destroy_static_fee_params(_v5);
        (_v0, p0, _v1)
    }
    fun get_amounts(p0: &Bin, p1: &fees_helper::StaticFeeParams, p2: u32, p3: u32, p4: bool, p5: u64): (u64, u64, u64, u64) {
        let _v0;
        let _v1;
        let _v2;
        let _v3;
        let _v4 = bin_helper::get_price_from_id_fp64(p3, p2);
        if (p4) {
            let _v5 = *&p0.reserves_x;
            _v0 = fp64_math::mul_fp64_to_u64_round_up(_v5, _v4);
            _v3 = _v5
        } else {
            let _v6 = *&p0.reserves_y;
            _v0 = fp64_math::div_fp64_to_u64_round_up(_v6, _v4);
            _v3 = _v6
        };
        let _v7 = _v0;
        let _v8 = _v3;
        let _v9 = fees_helper::get_total_fee(p1);
        let _v10 = fees_helper::get_fee_amount(_v7, _v9);
        _v7 = _v7 + _v10;
        if (p5 >= _v7) {
            _v2 = _v10;
            p5 = _v7;
            _v1 = _v8
        } else {
            let _v11;
            _v2 = fees_helper::get_fee_amount_from(p5, _v9);
            let _v12 = p5 - _v2;
            if (p4) _v11 = (((_v12 as u128) << 64u8) / _v4) as u64 else _v11 = ((_v12 as u128) * _v4 >> 64u8) as u64;
            _v1 = _v11;
            if (_v1 > _v8) _v1 = _v8
        };
        if (!p4) return (p5, _v1, _v2, 0);
        (p5, _v1, 0, _v2)
    }
    public fun get_bin_fields<T0, T1, T2>(p0: u32): (u64, u64, option::Option<token::TokenDataId>)
        acquires Pool
    {
        let _v0 = borrow_global<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        if (!table::contains<u32, Bin>(&_v0.bins, p0)) {
            let _v1 = option::none<token::TokenDataId>();
            return (0, 0, _v1)
        };
        let _v2 = table::borrow<u32, Bin>(&_v0.bins, p0);
        let _v3 = *&_v2.reserves_x;
        let _v4 = *&_v2.reserves_y;
        let _v5 = option::some<token::TokenDataId>(*&_v2.token_data_id);
        (_v3, _v4, _v5)
    }
    public fun get_bin_step<T0, T1, T2>(): u32
        acquires Pool
    {
        *&borrow_global<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883).bin_step
    }
    public fun get_collection_name<T0, T1, T2>(): string::String
        acquires Pool
    {
        *&borrow_global<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883).collection_name
    }
    public fun get_fee_amount<T0, T1, T2>(p0: u64): u64
        acquires Pool
    {
        let _v0 = fees_helper::get_total_fee(&borrow_global<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883).fee_params);
        fees_helper::get_fee_amount(p0, _v0)
    }
    public fun get_fee_amount_from<T0, T1, T2>(p0: u64): u64
        acquires Pool
    {
        let _v0 = fees_helper::get_total_fee(&borrow_global<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883).fee_params);
        fees_helper::get_fee_amount_from(p0, _v0)
    }
    public fun get_pool_reserves<T0, T1, T2>(): (u64, u64)
        acquires Pool
    {
        let _v0 = borrow_global<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        let _v1 = coin::value<T0>(&_v0.coins_x);
        let _v2 = coin::value<T1>(&_v0.coins_y);
        (_v1, _v2)
    }
    fun get_shares_and_effective_amounts_in(p0: u64, p1: u64, p2: u64, p3: u64, p4: u128, p5: u64): (u64, u64, u64) {
        let _v0;
        let _v1;
        let _v2;
        let _v3;
        let _v4;
        let _v5;
        if (p2 != 0) _v3 = true else _v3 = p3 != 0;
        assert!(_v3, 17);
        let _v6 = bin_helper::get_liquidity_fp64(p2, p3, p4);
        let _v7 = bin_helper::get_liquidity_fp64(p0, p1, p4);
        if (p5 == 0) _v1 = true else _v1 = _v6 == 0u128;
        if (_v1) _v0 = true else _v0 = _v7 == 0u128;
        loop {
            if (!_v0) {
                let _v8 = p5 as u128;
                _v5 = _v7;
                _v2 = _v8;
                _v4 = _v6;
                if (_v5 != 0u128) break;
                let _v9 = error::invalid_argument(4);
                abort _v9
            };
            return ((_v6 >> 64u8) as u64, p2, p3)
        };
        let _v10 = _v4 as u256;
        let _v11 = _v2 as u256;
        let _v12 = _v10 * _v11;
        let _v13 = _v5 as u256;
        let _v14 = ((_v12 / _v13) as u128) as u64;
        let _v15 = _v14 as u128;
        let _v16 = p5 as u128;
        let _v17 = fp64_math::mul_div_round_up(_v15, _v7, _v16);
        let (_v18,_v19) = bin_helper::compute_effective_amounts_in(_v6, _v17, p2, p3, p4);
        (_v14, _v18, _v19)
    }
    public fun get_static_fee_params<T0, T1, T2>(): fees_helper::StaticFeeParams
        acquires Pool
    {
        *&borrow_global<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883).fee_params
    }
    public fun initialize(p0: &signer, p1: address, p2: address, p3: address, p4: u128, p5: u128) {
        assert!(signer::address_of(p0) == @0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85, 2);
        assert!(!exists<InitConfiguration>(@0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85), 0);
        let (_v0,_v1) = account::create_resource_account(p0, vector[108u8, 105u8, 113u8, 117u8, 105u8, 100u8, 115u8, 119u8, 97u8, 112u8, 95u8, 118u8, 49u8, 95u8, 97u8, 99u8, 99u8, 111u8, 117u8, 110u8, 116u8, 95u8, 115u8, 101u8, 101u8, 100u8]);
        let _v2 = _v0;
        config::initialize(&_v2, p1, p2, p3);
        fees_helper::initialize(&_v2, p4, p5);
        emergency::initialize(&_v2);
        let _v3 = account::new_event_handle<PoolCreatedEvent>(&_v2);
        let _v4 = InitConfiguration{resource_signer_cap: _v1, pool_counter: 0u128, pool_created_handler: _v3};
        move_to<InitConfiguration>(p0, _v4);
    }
    fun is_coin_sorted_inner(p0: &type_info::TypeInfo, p1: &type_info::TypeInfo): bool {
        let _v0 = type_info::struct_name(p0);
        let _v1 = type_info::struct_name(p1);
        let _v2 = &_v0;
        let _v3 = &_v1;
        let _v4 = comparator::compare<vector<u8>>(_v2, _v3);
        let _v5 = !comparator::is_equal(&_v4);
        loop {
            let _v6;
            if (_v5) return comparator::is_smaller_than(&_v4) else {
                let _v7 = type_info::module_name(p0);
                let _v8 = type_info::module_name(p1);
                let _v9 = &_v7;
                let _v10 = &_v8;
                _v6 = comparator::compare<vector<u8>>(_v9, _v10);
                if (!!comparator::is_equal(&_v6)) break
            };
            return comparator::is_smaller_than(&_v6)
        };
        let _v11 = type_info::account_address(p0);
        let _v12 = type_info::account_address(p1);
        let _v13 = &_v11;
        let _v14 = &_v12;
        let _v15 = comparator::compare<address>(_v13, _v14);
        comparator::is_smaller_than(&_v15)
    }
    public fun is_coins_sorted<T0, T1>(): bool {
        let _v0 = type_info::type_of<T0>();
        let _v1 = type_info::type_of<T1>();
        let _v2 = &_v0;
        let _v3 = &_v1;
        is_coin_sorted_inner(_v2, _v3)
    }
    public fun is_initialized(): bool {
        exists<InitConfiguration>(@0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85)
    }
    public fun mint<T0, T1, T2>(p0: coin::Coin<T0>, p1: coin::Coin<T1>, p2: vector<u32>, p3: vector<u64>, p4: vector<u64>): (vector<token::Token>, coin::Coin<T0>, coin::Coin<T1>)
        acquires InitConfiguration, Pool
    {
        let _v0;
        let _v1;
        emergency::assert_no_emergency();
        let _v2 = vector::length<u32>(&p2);
        if (_v2 > 0) {
            let _v3 = vector::length<u64>(&p3);
            _v1 = _v2 == _v3
        } else _v1 = false;
        if (_v1) {
            let _v4 = vector::length<u64>(&p4);
            _v0 = _v2 == _v4
        } else _v0 = false;
        assert!(_v0, 4);
        let _v5 = borrow_global_mut<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        assert!(!*&_v5.is_locked, 19);
        let _v6 = coin::value<T0>(&p0);
        let _v7 = coin::value<T1>(&p1);
        let (_v8,_v9,_v10,_v11,_v12) = mint_bins<T0, T1, T2>(_v5, _v6, _v7, p2, p3, p4);
        let _v13 = coin::extract<T0>(&mut p0, _v11);
        let _v14 = coin::extract<T1>(&mut p1, _v12);
        treasury::deposit<T0, T1, T2>(_v13, _v14);
        let _v15 = coin::extract<T0>(&mut p0, _v9);
        let _v16 = coin::extract<T1>(&mut p1, _v10);
        coin::merge<T0>(&mut _v5.coins_x, p0);
        coin::merge<T1>(&mut _v5.coins_y, p1);
        (_v8, _v15, _v16)
    }
    fun mint_bins<T0, T1, T2>(p0: &mut Pool<T0, T1, T2>, p1: u64, p2: u64, p3: vector<u32>, p4: vector<u64>, p5: vector<u64>): (vector<token::Token>, u64, u64, u64, u64)
        acquires InitConfiguration
    {
        let _v0;
        let _v1 = account::create_signer_with_capability(&borrow_global<InitConfiguration>(@0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85).resource_signer_cap);
        let _v2 = &_v1;
        let _v3 = *&p0.collection_name;
        let _v4 = vector::empty<token::Token>();
        let _v5 = *&p0.active_bin_id;
        let _v6 = *&p0.bin_step;
        let _v7 = p1;
        let _v8 = p2;
        let _v9 = 0;
        let _v10 = 0;
        let _v11 = 0;
        let _v12 = 0;
        let _v13 = vector::empty<u32>();
        let _v14 = vector::empty<u64>();
        let _v15 = vector::empty<u64>();
        let _v16 = vector::empty<u64>();
        let _v17 = MintEvent{bin_ids: _v13, x_liq: _v14, y_liq: _v15, lb_tokens_minted: _v16};
        let _v18 = 0;
        let _v19 = vector::length<u32>(&p3);
        'l0: loop {
            loop {
                if (!(_v18 < _v19)) break 'l0;
                let _v20 = *vector::borrow<u32>(&p3, _v18);
                if (!(_v20 < 16777216u32)) break;
                vector::push_back<u32>(&mut (&mut _v17).bin_ids, _v20);
                if (!table::contains<u32, Bin>(freeze(&mut p0.bins), _v20)) {
                    let _v21 = lb_token::create_token_data_id(_v2, _v3, _v20);
                    let _v22 = &mut p0.bins;
                    let _v23 = Bin{reserves_x: 0, reserves_y: 0, token_data_id: _v21};
                    table::add<u32, Bin>(_v22, _v20, _v23);
                    tree_math::add_to_tree(&mut p0.tree, _v20)
                };
                let _v24 = table::borrow_mut<u32, Bin>(&mut p0.bins, _v20);
                let _v25 = *vector::borrow<u64>(&p4, _v18);
                let _v26 = *vector::borrow<u64>(&p5, _v18);
                let _v27 = *&_v24.token_data_id;
                let _v28 = lb_token::get_supply_by_token_data_id(_v27);
                let _v29 = &mut p0.fee_params;
                let _v30 = &mut p0.composition_fees_event_handler;
                let (_v31,_v32,_v33,_v34,_v35) = update_bin<T0, T1, T2>(_v24, _v29, _v28, _v6, _v5, _v20, _v25, _v26, _v30);
                let _v36 = _v35;
                let _v37 = _v34;
                let _v38 = _v33;
                let _v39 = _v32;
                let _v40 = _v31;
                let _v41 = _v39 + _v37;
                _v7 = _v7 - _v41;
                let _v42 = _v38 + _v36;
                _v8 = _v8 - _v42;
                _v9 = _v9 + _v39;
                _v10 = _v10 + _v38;
                _v11 = _v11 + _v37;
                _v12 = _v12 + _v36;
                let _v43 = lb_token::mint_token(_v2, _v27, _v40);
                vector::push_back<token::Token>(&mut _v4, _v43);
                vector::push_back<u64>(&mut (&mut _v17).x_liq, _v39);
                vector::push_back<u64>(&mut (&mut _v17).y_liq, _v38);
                vector::push_back<u64>(&mut (&mut _v17).lb_tokens_minted, _v40);
                _v18 = _v18 + 1;
                continue
            };
            abort 9
        };
        if (_v9 + _v7 + _v11 <= p1) _v0 = _v10 + _v8 + _v12 <= p2 else _v0 = false;
        assert!(_v0, 8);
        event::emit_event<MintEvent>(&mut p0.mint_event_handler, _v17);
        (_v4, _v7, _v8, _v11, _v12)
    }
    public fun pay_flashloan<T0, T1, T2>(p0: coin::Coin<T0>, p1: coin::Coin<T1>, p2: Flashloan<T0, T1, T2>)
        acquires Pool
    {
        let _v0 = borrow_global_mut<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        let Flashloan<T0, T1, T2>{loan_x: _v1, loan_y: _v2} = p2;
        let _v3 = _v2;
        let _v4 = _v1;
        let (_v5,_v6) = fees_helper::get_flashloan_fee_amounts(&_v0.fee_params, _v4, _v3);
        let _v7 = _v6;
        let _v8 = _v5;
        let _v9 = _v4 + _v8;
        let _v10 = _v3 + _v7;
        assert!(coin::value<T0>(&p0) >= _v9, 20);
        assert!(coin::value<T1>(&p1) >= _v10, 20);
        let _v11 = coin::extract<T0>(&mut p0, _v4);
        let _v12 = coin::extract<T1>(&mut p1, _v3);
        coin::merge<T0>(&mut _v0.coins_x, _v11);
        coin::merge<T1>(&mut _v0.coins_y, _v12);
        let _v13 = coin::value<T0>(&p0);
        let _v14 = coin::value<T1>(&p1);
        let _v15 = _v14;
        let _v16 = _v13;
        let _v17 = &_v0.bins;
        let _v18 = *&_v0.active_bin_id;
        if (table::contains<u32, Bin>(_v17, _v18)) {
            let _v19 = &mut _v0.bins;
            let _v20 = *&_v0.active_bin_id;
            let _v21 = table::borrow_mut<u32, Bin>(_v19, _v20);
            if (lb_token::get_supply_by_token_data_id(*&_v21.token_data_id) >= 100000000) {
                let (_v22,_v23) = fees_helper::get_protocol_fee_amount_x_y(&_v0.fee_params, _v8, _v7);
                let _v24 = _v8 - _v22;
                let _v25 = _v7 - _v23;
                let _v26 = coin::extract<T0>(&mut p0, _v24);
                let _v27 = coin::extract<T1>(&mut p1, _v25);
                let _v28 = *&_v21.reserves_x + _v24;
                let _v29 = &mut _v21.reserves_x;
                *_v29 = _v28;
                let _v30 = *&_v21.reserves_y + _v25;
                let _v31 = &mut _v21.reserves_y;
                *_v31 = _v30;
                coin::merge<T0>(&mut _v0.coins_x, _v26);
                coin::merge<T1>(&mut _v0.coins_y, _v27);
                _v16 = _v16 - _v24;
                _v15 = _v15 - _v25
            }
        };
        treasury::deposit<T0, T1, T2>(p0, p1);
        let _v32 = &mut _v0.is_locked;
        *_v32 = false;
        let _v33 = &mut _v0.flashloan_event_handler;
        let _v34 = FlashloanEvent{loan_x: _v4, loan_y: _v3, fee_x: _v13, fee_y: _v14, protocol_fee_x: _v16, protocol_fee_y: _v15};
        event::emit_event<FlashloanEvent>(_v33, _v34);
    }
    public fun register_pool<T0, T1, T2>(p0: &signer, p1: u32, p2: u128, p3: u64, p4: u64, p5: u32, p6: u32, p7: u128, p8: u32, p9: u128)
        acquires InitConfiguration
    {
        emergency::assert_no_emergency();
        assert!(!exists<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883), 1);
        assert!(p1 < 16777216u32, 9);
        assert!(coin::is_coin_initialized<T0>(), 3);
        assert!(coin::is_coin_initialized<T1>(), 3);
        let _v0 = type_info::type_of<T0>();
        let _v1 = type_info::type_of<T1>();
        let _v2 = signer::address_of(p0);
        let _v3 = config::get_pools_creator_address();
        assert!(_v2 == _v3, 2);
        let _v4 = &_v0;
        let _v5 = &_v1;
        assert!(is_coin_sorted_inner(_v4, _v5), 13);
        let _v6 = borrow_global_mut<InitConfiguration>(@0x54cb0bb2c18564b86e34539b9f89cfe1186e39d89fce54e1cd007b8e61673a85);
        let _v7 = account::create_signer_with_capability(&_v6.resource_signer_cap);
        let _v8 = &_v7;
        treasury::register<T0, T1, T2>(_v8);
        oracle::create_oracle<T0, T1, T2>(_v8);
        oracle::increase_oracle_length<T0, T1, T2>(2);
        let _v9 = bin_steps::get_bin_step<T2>();
        let _v10 = *&_v6.pool_counter + 1u128;
        let _v11 = coin::symbol<T0>();
        let _v12 = coin::symbol<T1>();
        let _v13 = bin_steps::get_bin_step_symbol<T2>();
        let _v14 = lb_token::create_token_collection(_v8, _v10, _v11, _v12, _v13);
        let _v15 = 16777216u32 + 1u32;
        let _v16 = lb_token::create_token_data_id(_v8, _v14, _v15);
        let _v17 = lb_token::mint_token(_v8, _v16, 1);
        token::deposit_token(_v8, _v17);
        let _v18 = fees_helper::create_static_fees_params(p2, _v9, p3, p4, p5, p6, p7, p8, p9);
        let _v19 = account::new_event_handle<ChangeFeeParamsEvent>(_v8);
        let _v20 = &mut _v19;
        let _v21 = ChangeFeeParamsEvent{base_factor: p2, filter_period: p3, decay_period: p4, reduction_factor: p5, variable_fee_control: p6, protocol_share: p7, max_volatility_accum: p8, flashloan_fee: p9};
        event::emit_event<ChangeFeeParamsEvent>(_v20, _v21);
        let _v22 = tree_math::create_tree();
        let _v23 = table::new<u32, Bin>();
        let _v24 = coin::zero<T0>();
        let _v25 = coin::zero<T1>();
        let _v26 = account::new_event_handle<SwapEvent>(_v8);
        let _v27 = account::new_event_handle<MintEvent>(_v8);
        let _v28 = account::new_event_handle<CompositionFeesEvent>(_v8);
        let _v29 = account::new_event_handle<BurnEvent>(_v8);
        let _v30 = account::new_event_handle<FlashloanEvent>(_v8);
        let _v31 = Pool<T0, T1, T2>{active_bin_id: p1, bin_step: _v9, tree: _v22, bins: _v23, coins_x: _v24, coins_y: _v25, collection_name: _v14, is_locked: false, fee_params: _v18, swap_event_handler: _v26, mint_event_handler: _v27, composition_fees_event_handler: _v28, burn_event_handler: _v29, flashloan_event_handler: _v30, change_fee_params_event_handler: _v19};
        move_to<Pool<T0, T1, T2>>(_v8, _v31);
        let _v32 = &mut _v6.pool_counter;
        *_v32 = _v10;
        let _v33 = &mut _v6.pool_created_handler;
        let _v34 = PoolCreatedEvent{x: _v0, y: _v1, bin_step: _v9, pool_id: _v10};
        event::emit_event<PoolCreatedEvent>(_v33, _v34);
    }
    fun swap_inner<T0, T1, T2>(p0: &mut Pool<T0, T1, T2>, p1: coin::Coin<T0>, p2: coin::Coin<T1>, p3: bool): (coin::Coin<T0>, coin::Coin<T1>) {
        let _v0;
        let _v1;
        let _v2;
        let _v3;
        emergency::assert_no_emergency();
        assert!(!*&p0.is_locked, 19);
        let _v4 = *&p0.active_bin_id;
        let _v5 = _v4;
        let _v6 = vector::empty<u32>();
        let _v7 = vector::empty<u64>();
        let _v8 = vector::empty<u64>();
        let _v9 = vector::empty<u64>();
        let _v10 = vector::empty<u64>();
        let _v11 = vector::empty<u32>();
        let _v12 = vector::empty<u64>();
        let _v13 = vector::empty<u64>();
        let _v14 = SwapEvent{bin_ids: _v6, x_in: _v7, y_in: _v8, x_out: _v9, y_out: _v10, volatility_accumulators: _v11, fees: _v12, protocol_fees: _v13, active_bin_id: 0u32};
        let _v15 = 0;
        if (p3) _v1 = coin::value<T1>(&p2) else _v1 = coin::value<T0>(&p1);
        let _v16 = _v1;
        let _v17 = 0;
        let _v18 = 0;
        fees_helper::update_references(&mut p0.fee_params, _v4);
        if (!table::contains<u32, Bin>(&p0.bins, _v4)) {
            let _v19 = tree_math::find_first_bin(&p0.tree, _v4, !p3);
            assert!(option::is_some<u32>(&_v19), 5);
            _v4 = option::destroy_some<u32>(_v19);
            let _v20 = &mut p0.active_bin_id;
            *_v20 = _v4
        };
        'l0: loop {
            loop {
                let _v21;
                let _v22;
                let _v23 = table::borrow_mut<u32, Bin>(&mut p0.bins, _v4);
                if (p3) _v21 = false else _v21 = *&_v23.reserves_y != 0;
                if (_v21) _v22 = true else {
                    let _v24;
                    if (p3) _v24 = *&_v23.reserves_x != 0 else _v24 = false;
                    _v22 = _v24
                };
                if (_v22) {
                    let _v25 = fees_helper::update_volatility_accumulator(&mut p0.fee_params, _v4);
                    let _v26 = &p0.fee_params;
                    let _v27 = *&p0.bin_step;
                    let (_v28,_v29,_v30,_v31) = get_amounts(freeze(_v23), _v26, _v27, _v4, p3, _v16);
                    let _v32 = _v31;
                    let _v33 = _v30;
                    let _v34 = _v29;
                    let _v35 = _v28;
                    if (_v35 > 0) {
                        vector::push_back<u32>(&mut (&mut _v14).bin_ids, _v4);
                        vector::push_back<u32>(&mut (&mut _v14).volatility_accumulators, _v25);
                        _v16 = _v16 - _v35;
                        _v15 = _v15 + _v34;
                        let (_v36,_v37) = fees_helper::get_protocol_fee_amount_x_y(&p0.fee_params, _v33, _v32);
                        let _v38 = _v37;
                        let _v39 = _v36;
                        if (p3) {
                            if (_v38 > 0) {
                                _v18 = _v18 + _v38;
                                _v35 = _v35 - _v38
                            };
                            let _v40 = *&_v23.reserves_y + _v35;
                            let _v41 = &mut _v23.reserves_y;
                            *_v41 = _v40;
                            let _v42 = *&_v23.reserves_x - _v34;
                            let _v43 = &mut _v23.reserves_x;
                            *_v43 = _v42;
                            vector::push_back<u64>(&mut (&mut _v14).y_in, _v35);
                            vector::push_back<u64>(&mut (&mut _v14).x_out, _v34);
                            vector::push_back<u64>(&mut (&mut _v14).fees, _v32);
                            vector::push_back<u64>(&mut (&mut _v14).protocol_fees, _v38)
                        } else {
                            if (_v39 > 0) {
                                _v17 = _v17 + _v39;
                                _v35 = _v35 - _v39
                            };
                            let _v44 = *&_v23.reserves_x + _v35;
                            let _v45 = &mut _v23.reserves_x;
                            *_v45 = _v44;
                            let _v46 = *&_v23.reserves_y - _v34;
                            let _v47 = &mut _v23.reserves_y;
                            *_v47 = _v46;
                            vector::push_back<u64>(&mut (&mut _v14).x_in, _v35);
                            vector::push_back<u64>(&mut (&mut _v14).y_out, _v34);
                            vector::push_back<u64>(&mut (&mut _v14).fees, _v33);
                            vector::push_back<u64>(&mut (&mut _v14).protocol_fees, _v39)
                        }
                    }
                };
                if (_v16 == 0) break 'l0;
                let _v48 = tree_math::find_first_bin(&p0.tree, _v4, !p3);
                if (!option::is_some<u32>(&_v48)) break;
                _v4 = option::destroy_some<u32>(_v48);
                let _v49 = &mut p0.active_bin_id;
                *_v49 = _v4;
                continue
            };
            abort 5
        };
        assert!(_v15 > 0, 7);
        if (p3) {
            let _v50 = coin::extract<T1>(&mut p2, _v18);
            treasury::deposit<T0, T1, T2>(coin::zero<T0>(), _v50);
            coin::merge<T1>(&mut p0.coins_y, p2);
            coin::destroy_zero<T0>(p1);
            _v3 = coin::extract<T0>(&mut p0.coins_x, _v15);
            _v2 = coin::zero<T1>()
        } else {
            let _v51 = coin::extract<T0>(&mut p1, _v17);
            let _v52 = coin::zero<T1>();
            treasury::deposit<T0, T1, T2>(_v51, _v52);
            coin::merge<T0>(&mut p0.coins_x, p1);
            coin::destroy_zero<T1>(p2);
            _v3 = coin::zero<T0>();
            _v2 = coin::extract<T1>(&mut p0.coins_y, _v15)
        };
        let _v53 = *&p0.active_bin_id;
        if (_v5 > _v53) {
            let _v54 = *&p0.active_bin_id;
            _v0 = _v5 - _v54
        } else _v0 = *&p0.active_bin_id - _v5;
        let _v55 = fees_helper::get_volatility_accumulator(&p0.fee_params);
        oracle::update_oracle<T0, T1, T2>(_v5, _v55, _v0);
        let _v56 = *&p0.active_bin_id;
        let _v57 = &mut (&mut _v14).active_bin_id;
        *_v57 = _v56;
        event::emit_event<SwapEvent>(&mut p0.swap_event_handler, _v14);
        (_v3, _v2)
    }
    public fun swap_x_for_y<T0, T1, T2>(p0: coin::Coin<T0>): coin::Coin<T1>
        acquires Pool
    {
        assert!(coin::value<T0>(&p0) > 0, 6);
        let _v0 = borrow_global_mut<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        let _v1 = coin::zero<T1>();
        let (_v2,_v3) = swap_inner<T0, T1, T2>(_v0, p0, _v1, false);
        coin::destroy_zero<T0>(_v2);
        _v3
    }
    public fun swap_y_for_x<T0, T1, T2>(p0: coin::Coin<T1>): coin::Coin<T0>
        acquires Pool
    {
        assert!(coin::value<T1>(&p0) > 0, 6);
        let _v0 = borrow_global_mut<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        let _v1 = coin::zero<T0>();
        let (_v2,_v3) = swap_inner<T0, T1, T2>(_v0, _v1, p0, true);
        coin::destroy_zero<T1>(_v3);
        _v2
    }
    fun unwrap_liq_nft<T0, T1, T2>(p0: &Pool<T0, T1, T2>, p1: &signer, p2: token::Token): (u64, u32, string::String) {
        let _v0 = token::get_token_amount(&p2);
        assert!(_v0 > 0, 10);
        let _v1 = token::get_token_id(&p2);
        let _v2 = token::get_tokendata_id(_v1);
        let (_v3,_v4,_v5) = token::get_token_data_id_fields(&_v2);
        assert!(_v3 == @0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883, 14);
        let _v6 = *&p0.collection_name;
        assert!(_v4 == _v6, 15);
        token::deposit_token(p1, p2);
        let _v7 = token::get_property_map(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883, _v1);
        let _v8 = &_v7;
        let _v9 = string::utf8(vector[66u8, 105u8, 110u8, 32u8, 73u8, 68u8]);
        let _v10 = &_v9;
        let _v11 = property_map::read_u64(_v8, _v10) as u32;
        (_v0, _v11, _v5)
    }
    fun update_bin<T0, T1, T2>(p0: &mut Bin, p1: &mut fees_helper::StaticFeeParams, p2: u64, p3: u32, p4: u32, p5: u32, p6: u64, p7: u64, p8: &mut event::EventHandle<CompositionFeesEvent>): (u64, u64, u64, u64, u64) {
        let _v0;
        let _v1 = bin_helper::get_price_from_id_fp64(p5, p3);
        let _v2 = 0;
        let _v3 = 0;
        let _v4 = *&p0.reserves_x;
        let _v5 = *&p0.reserves_y;
        let (_v6,_v7,_v8) = get_shares_and_effective_amounts_in(_v4, _v5, p6, p7, _v1, p2);
        let _v9 = _v8;
        let _v10 = _v7;
        let _v11 = _v6;
        if (p5 == p4) {
            let _v12;
            let _v13 = fees_helper::update_volatility_parameters(p1, p5);
            let _v14 = *&p0.reserves_x;
            let _v15 = *&p0.reserves_y;
            let _v16 = freeze(p1);
            let (_v17,_v18) = bin_helper::get_composition_fees(_v14, _v15, _v16, _v10, _v9, p2, _v11);
            let _v19 = _v18;
            let _v20 = _v17;
            if (_v20 != 0) _v12 = true else _v12 = _v19 != 0;
            if (_v12) {
                let _v21 = _v10 - _v20;
                let _v22 = _v9 - _v19;
                let _v23 = bin_helper::get_liquidity_fp64(_v21, _v22, _v1);
                let _v24 = *&p0.reserves_x;
                let _v25 = *&p0.reserves_y;
                let _v26 = bin_helper::get_liquidity_fp64(_v24, _v25, _v1);
                let _v27 = p2 as u128;
                let _v28 = _v26;
                if (_v28 != 0u128) {
                    let _v29 = _v23 as u256;
                    let _v30 = _v27 as u256;
                    let _v31 = _v29 * _v30;
                    let _v32 = _v28 as u256;
                    _v11 = ((_v31 / _v32) as u128) as u64;
                    let (_v33,_v34) = fees_helper::get_protocol_fee_amount_x_y(freeze(p1), _v20, _v19);
                    _v3 = _v34;
                    _v2 = _v33;
                    _v10 = _v10 - _v2;
                    _v9 = _v9 - _v3;
                    oracle::update_oracle<T0, T1, T2>(p4, _v13, 0u32);
                    let _v35 = CompositionFeesEvent{bin_id: p5, fee_x: _v20, fee_y: _v19, protocol_fee_x: _v2, protocol_fee_y: _v3};
                    event::emit_event<CompositionFeesEvent>(p8, _v35)
                } else {
                    let _v36 = error::invalid_argument(4);
                    abort _v36
                }
            }
        } else bin_helper::assert_correct_liq_direction(p6, p7, p4, p5);
        assert!(_v11 != 0, 16);
        if (_v10 != 0) _v0 = true else _v0 = _v9 != 0;
        assert!(_v0, 18);
        let _v37 = *&p0.reserves_x + _v10;
        let _v38 = &mut p0.reserves_x;
        *_v38 = _v37;
        let _v39 = *&p0.reserves_y + _v9;
        let _v40 = &mut p0.reserves_y;
        *_v40 = _v39;
        (_v11, _v10, _v9, _v2, _v3)
    }
    public fun update_fees_configuration(p0: &signer, p1: u128, p2: u128) {
        let _v0 = signer::address_of(p0);
        let _v1 = config::get_dao_address();
        assert!(_v0 == _v1, 2);
        fees_helper::update_configuration(p1, p2);
    }
    public entry fun update_static_fee_parameters<T0, T1, T2>(p0: &signer, p1: u128, p2: u64, p3: u64, p4: u32, p5: u32, p6: u128, p7: u32, p8: u128)
        acquires Pool
    {
        let _v0 = signer::address_of(p0);
        let _v1 = config::get_dao_address();
        assert!(_v0 == _v1, 2);
        let _v2 = borrow_global_mut<Pool<T0, T1, T2>>(@0xa0d8702b7c696d989675cd2f894f44e79361531cff115c0063390922f5463883);
        fees_helper::update_fee_params(&mut _v2.fee_params, p1, p2, p3, p4, p5, p6, p7, p8);
        let _v3 = &mut _v2.change_fee_params_event_handler;
        let _v4 = ChangeFeeParamsEvent{base_factor: p1, filter_period: p2, decay_period: p3, reduction_factor: p4, variable_fee_control: p5, protocol_share: p6, max_volatility_accum: p7, flashloan_fee: p8};
        event::emit_event<ChangeFeeParamsEvent>(_v3, _v4);
    }
}
