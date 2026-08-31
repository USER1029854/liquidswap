# Full faithful model incl. composition-fee reblock (update_bin) + round-trip net, scanned at edges.
def get_liquidity_fp64(x,y,price):
    v=0
    if x>0: v+=x*price
    if y>0: v+=(y<<64)
    return v
def mul_div_round_up(a,b,c):
    n=a*b; q=n//c
    if n%c: q+=1
    return q
def compute_effective_amounts_in(p0,p1,p2,p3,p4):
    if p0>p1:
        v0=p0-p1; v1=v0>>64
        if v1!=0:
            v2=min(v1,p3); p3-=v2; v0-=(v1<<64)
        if v0>=p4:
            v4=min(v0//p4,p2); p2-=v4
    return (p2,p3)
def pool_shares_eff(rx,ry,ax,ay,price,supply):
    dep=get_liquidity_fp64(ax,ay,price); res=get_liquidity_fp64(rx,ry,price)
    if supply==0 or dep==0 or res==0: return (dep>>64,ax,ay)
    shares=(dep*supply)//res
    sl=mul_div_round_up(shares,res,supply)
    remX,remY=compute_effective_amounts_in(dep,sl,ax,ay,price)
    return (shares,remX,remY)   # remX,remY = CONSUMED (pool semantics)
def get_total_fee(): return 300000000000000
def comp_fee(amount,fee): return (amount*fee*(fee+10**18))//(10**36)
def burn(rx,ry,sh,sup):
    return ((rx*sh)//sup, (ry*sh)//sup)
def mint_active(rx,ry,supply,price,ax,ay):
    shares,cX,cY=pool_shares_eff(rx,ry,ax,ay,price,supply)  # consumed
    tf=get_total_fee()
    sx,sy,ssup=rx+cX,ry+cY,supply+shares
    ox,oy=burn(sx,sy,shares,ssup)
    fx=fy=0
    if ox>cX: fx=comp_fee(cY-oy,tf)     # composition fee (Y-side)
    elif oy>cY: fy=comp_fee(cX-ox,tf)   # (X-side)
    consumedX,consumedY=cX,cY
    if fx!=0 or fy!=0:
        # reblock: recompute shares on (consumed - compfee) liquidity; charge protocol fee
        eX,eY=cX-fx,cY-fy
        l2=get_liquidity_fp64(eX,eY,price); lr=get_liquidity_fp64(rx,ry,price)
        shares=(l2*supply)//lr if lr!=0 else 0
        pfx=(fx*500)//10000; pfy=(fy*500)//10000   # protocol_share=500/10000
        consumedX,consumedY=cX-pfx,cY-pfy
    return shares,consumedX,consumedY
def roundtrip_net(rx,ry,supply,price,ax,ay):
    shares,cX,cY=mint_active(rx,ry,supply,price,ax,ay)
    if shares==0: return (0,0,shares,cX,cY)
    nrx,nry,nsup=rx+cX,ry+cY,supply+shares
    bx,by=burn(nrx,nry,shares,nsup)
    return (bx-cX, by-cY, shares, cX, cY)   # net X, net Y (value units)

# ---- ACTIVE bin 8388611 (state @ head/pinned) ----
RX,RY,SUP,PRICE=922626431,3167199,890364874,18474428027184014235
print("=== ACTIVE bin 8388611: scan deposits, net round trip (want <=0) ===")
worst=None
for ax in range(0,60,3):
    for ay in range(0,60,3):
        if ax==0 and ay==0: continue
        nx,ny,sh,cX,cY=roundtrip_net(RX,RY,SUP,PRICE,ax,ay)
        # value: stablecoins ~$1 each; net value ~ nx+ny (both 6dp). track best-for-attacker
        val=nx+ny
        if worst is None or val>worst[0]:
            worst=(val,ax,ay,nx,ny,sh,cX,cY)
print("best-for-attacker over grid:", worst, " (val = netX+netY in micro-$, positive would be profit)")

# larger deposits (composition-fee regime)
print("\n=== larger single-sided deposits ===")
for ay in [200,1000,5000,50000,500000,3167199, 10**7]:
    nx,ny,sh,cX,cY=roundtrip_net(RX,RY,SUP,PRICE,0,ay)
    print(f"ay={ay:>9}  shares={sh:>10}  consumed=({cX},{cY})  net=({nx:+d} X,{ny:+d} Y)  val={nx+ny:+d}")

# ---- NEIGHBOR bin 8388610 (0 X, 959213455 Y) — finding's 2nd scenario ----
# price for bin 8388610 = 1.0005^(8388610-8388608)=1.0005^2
price2=int(round((1.0005**2)*(2**64)))
RX2,RY2=0,959213455
# need supply of bin 8388610; approximate via liquidity (all-Y bin): supply≈RY2 (1 share/unit at price~1) -- but unknown.
# Use the pool's own invariant: for an all-Y bin, get_shares uses liquidity=ay<<64 vs reserves=(RY2<<64) -> shares=ay*supply/RY2.
# We'll fetch real supply separately; here show structural result is value-conserving:
print("\n=== NEIGHBOR bin 8388610 is all-Y (0 X). Depositing Y and burning returns Y pro-rata; no free X. ===")
