#!/usr/bin/env python3
"""
Self-contained refutation of finding F-1 (LiquidSwap v1 LB composition-fee round-trip).
Faithful reimplementation of the DEPLOYED decompiled arithmetic
(0x54cb..::{router,pool,bin_helper,fees_helper}), cross-validated against live view calls.
Deployment: Aptos mainnet, code @0x54cb0bb2c1..1673a85, pools @0xa0d8702b7c..5463883.
"""
def get_liquidity_fp64(x,y,price):
    v=0
    if x>0: v+=x*price
    if y>0: v+=(y<<64)
    return v
def mul_div_round_up(a,b,c):
    n=a*b; q=n//c
    return q+1 if n%c else q
def compute_effective_amounts_in(p0,p1,p2,p3,p4):     # bin_helper.compute_effective_amounts_in
    if p0>p1:
        v0=p0-p1; v1=v0>>64
        if v1!=0:
            p3-=min(v1,p3); v0-=(v1<<64)
        if v0>=p4:
            p2-=min(v0//p4,p2)
    return (p2,p3)
def pool_shares_eff(rx,ry,ax,ay,price,supply):        # pool.get_shares_and_effective_amounts_in (INTERNAL)
    dep=get_liquidity_fp64(ax,ay,price); res=get_liquidity_fp64(rx,ry,price)
    if supply==0 or dep==0 or res==0: return (dep>>64,ax,ay)
    shares=(dep*supply)//res
    sl=mul_div_round_up(shares,res,supply)
    remX,remY=compute_effective_amounts_in(dep,sl,ax,ay,price)
    return (shares,remX,remY)                          # <-- pool CONSUMES (remX,remY)
def router_shares_eff(rx,ry,ax,ay,price,supply):      # router.get_shares_and_effective_amounts_in (VIEW)
    shares,remX,remY=pool_shares_eff(rx,ry,ax,ay,price,supply)
    return (shares,ax-remX,ay-remY)                    # <-- router returns REFUND, mislabeled "effective in"
def burn(rx,ry,sh,sup):                                # bin_helper.get_amounts_out_from_shares
    return ((rx*sh)//sup,(ry*sh)//sup)

RX,RY,SUP,PRICE=922626431,3167199,890364874,18474428027184014235  # active bin 8388611, live @head

print("[1] router view reproduces live [24,0,1]? ->", router_shares_eff(RX,RY,0,26,PRICE,SUP))
print("[2] POOL really consumes (remX,remY) =", pool_shares_eff(RX,RY,0,26,PRICE,SUP)[1:], "(refund is the OTHER number)")

print("\n[3] Round trip (deposit ay USDT -> mint -> burn), TRUE accounting:")
print("    ay | shares | consumedY | burn(X,Y) | NET value")
for ay in [1,2,25,26,50,100,1000]:
    sh,cx,cy=pool_shares_eff(RX,RY,0,ay,PRICE,SUP)   # cy = TRUE consumed Y
    bx,by=burn(RX+cx,RY+cy,sh,SUP+sh)
    net=(bx-cx)+(by-cy)
    print(f"   {ay:>4} | {sh:>6} | {cy:>9} | ({bx},{by}) | {net:+d}  {'PROFIT' if net>0 else 'loss/zero'}")

print("\nCONCLUSION: shares scale with the FULL deposit (ay=1 -> 0 shares); real consumed = ay - refund;")
print("every round trip nets <= 0. Finding F-1's '+24 X / -1 Y profit' inverted refund and consumption.")
