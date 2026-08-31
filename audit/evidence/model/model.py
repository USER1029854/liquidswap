# Faithful reimplementation of the deployed LiquidSwap v1 (LB) decompiled arithmetic.
# Each primitive is cross-checked against a live deployed view call (see verify.sh).
U64=2**64
U128=2**128

def get_liquidity_fp64(x, y, price):           # bin_helper.get_liquidity_fp64
    v=0
    if x>0: v += x*price
    if y>0: v += (y<<64)
    assert v <= U128-1, "liq overflow"
    return v

def mul_div_round_up(a,b,c):                    # fp64_math.mul_div_round_up (u128 domain, round up)
    n=a*b
    q=n//c
    if n % c != 0: q+=1
    return q

def compute_effective_amounts_in(p0,p1,p2,p3,p4):   # bin_helper.compute_effective_amounts_in
    # p0=deposit_liq, p1=shares_liq, p2=amtX, p3=amtY, p4=price ; returns (remX, remY)
    if p0 > p1:
        v0 = p0 - p1
        v1 = v0 >> 64
        if v1 != 0:
            v2 = min(v1, p3)
            p3 = p3 - v2
            v3 = v1 << 64
            v0 = v0 - v3
        if v0 >= p4:
            v4 = min(v0 // p4, p2)
            p2 = p2 - v4
    return (p2, p3)

def pool_shares_and_eff(rx, ry, ax, ay, price, supply):  # POOL private get_shares_and_effective_amounts_in
    assert (ax!=0 or ay!=0)
    dep = get_liquidity_fp64(ax, ay, price)
    res = get_liquidity_fp64(rx, ry, price)
    if supply==0 or dep==0 or res==0:
        return (dep>>64, ax, ay)
    shares = (dep*supply)//res            # u128->u64
    shares_liq = mul_div_round_up(shares, res, supply)
    remX, remY = compute_effective_amounts_in(dep, shares_liq, ax, ay, price)
    return (shares, remX, remY)           # POOL returns raw (remX,remY) as effective consumed

def router_shares_and_eff(rx, ry, ax, ay, price, supply):  # ROUTER public get_shares_and_effective_amounts_in
    shares, remX, remY = pool_shares_and_eff(rx, ry, ax, ay, price, supply)
    return (shares, ax-remX, ay-remY)     # ROUTER subtracts -> reports (ax-rem, ay-rem)

def get_total_fee():                      # from live probe (fp, 1e18 precision)
    return 300000000000000               # ~0.0003 ; validated vs get_fee_amount_from probe below

def get_composition_fee(amount, fee):     # fees_helper.get_composition_fee
    assert fee <= 100000000000000000
    return (amount*fee*(fee+10**18))//(10**36)

def get_amounts_out_from_shares(rx, ry, shares, supply):  # bin_helper.get_amounts_out_from_shares
    ox=0; oy=0
    if shares>0:
        assert supply!=0
        ox=(rx*shares)//supply
    # NOTE decompiled uses same shares for both legs (p0,p1). burn passes (shares,shares).
    return ox

def get_amounts_out_from_shares_burn(rx, ry, shares, supply): # both legs = shares
    assert supply!=0
    ox=(rx*shares)//supply
    oy=(ry*shares)//supply
    return (ox, oy)

# ---- MINT into active bin: exact update_bin path when composition fee == 0 ----
def mint_active(rx, ry, supply, price, ax, ay):
    shares, remX, remY = pool_shares_and_eff(rx, ry, ax, ay, price, supply)
    # eff consumed = remX, remY  (pool interpretation)
    effX, effY = remX, remY
    # composition fees (active bin p5==p4)
    total_fee = get_total_fee()
    # get_composition_fees(rx,ry,fee, effX,effY, supply, shares):
    sx = rx + effX; sy = ry + effY; ssup = supply + shares
    ox, oy = get_amounts_out_from_shares_burn(sx, sy, shares, ssup)
    fee_x=0; fee_y=0
    if ox > effX:
        fee_x_comp = get_composition_fee(effY - oy, total_fee)   # _v0 -> composition fee on Y side
        comp = ('Y', fee_x_comp)
    elif oy > effY:
        fee_y_comp = get_composition_fee(effX - ox, total_fee)
        comp = ('X', fee_y_comp)
    else:
        comp = ('none', 0)
    # if composition fee nonzero -> reblock recomputes shares & charges protocol fee; else skip
    consumedX, consumedY = effX, effY
    if comp[1] != 0:
        # (not our case) reblock would run; we flag it
        return dict(reblock=True, shares=shares, consumedX=consumedX, consumedY=consumedY, comp=comp)
    # reserves += consumed
    return dict(reblock=False, shares=shares, consumedX=consumedX, consumedY=consumedY,
                new_rx=rx+consumedX, new_ry=ry+consumedY, new_supply=supply+shares, comp=comp)

# ================= scenario from the finding =================
rx=922626431; ry=3167199; supply=890364874
price=18474428027184014235
ax=0; ay=26

print("== router view (should match live [24,0,1]) ==")
print(router_shares_and_eff(rx,ry,ax,ay,price,supply))

print("== POOL real consumed (update_bin) ==")
m=mint_active(rx,ry,supply,price,ax,ay)
print(m)

print("== burn the minted shares ==")
bx,by=get_amounts_out_from_shares_burn(m['new_rx'], m['new_ry'], m['shares'], m['new_supply'])
print("burn out:", bx, "X,", by, "Y")

refundY = ay - m['consumedY']
refundX = ax - m['consumedX']
print(f"\ndeposited: {ax} X, {ay} Y ; refunded: {refundX} X, {refundY} Y ; consumed: {m['consumedX']} X, {m['consumedY']} Y")
netX = bx - m['consumedX']
netY = by - m['consumedY']
print(f"burn returned: {bx} X, {by} Y")
print(f"NET per round trip:  {netX:+d} X , {netY:+d} Y   (both ~$1e-6 stablecoin units)")
