"""Analytical LUT-cost model of the bit-level MAC core (revision, Section 4.2).

For one plane pair (i, j) the N-bit planes are cut into NG = ceil(N/G) groups;
group q has g_q bits (the last one may be shorter).  Its count table has 2 g_q
address bits and w(g_q) = ceil(log2(g_q + 1)) output bits.

  table cost     T(G) = sum_q  w(g_q) * L_k(2 g_q)
  adder cost     A(G) = (sum_q w(g_q) - w(N)) + (NG - 1)
  pair cost      P(G) = T(G) + A(G)
  core cost      C(G) = K^2 * P(G) + C_merge + C_shift   (last two independent of G)

A(G): a carry-chain adder of two m-bit operands uses m LUT cells, takes 2m bits
and returns m + 1, i.e. it retires m - 1 bits with m cells.  Summing NG counts
into one w(N)-bit count retires sum_q w(g_q) - w(N) bits with NG - 1 additions.

L_k(n): LUTs for one output bit with n inputs on k-input LUTs.
  n <= k : 1
  n >  k : between the cascade bound 1 + ceil((n - k) / (k - 1)) and the
           Shannon bound 2^(n - k) (plus 2^(n-k) - 1 wide multiplexers).
Fracturable LUTs (AMD LUT6_2, Intel ALM): two functions of at most k - 1 shared
inputs fit one LUT, so a table with 2 g_q <= k - 1 costs ceil(w / 2) LUTs.
"""
from math import ceil, log2


def w(g):
    return ceil(log2(g + 1))


def groups(N, G):
    NG = ceil(N / G)
    return [G] * (NG - 1) + [N - (NG - 1) * G]


def L(n, k, bound):
    if n <= k:
        return 1
    return 1 + ceil((n - k) / (k - 1)) if bound == 'cascade' else 2 ** (n - k)


def pair_cost(N, G, k, bound='cascade', fracturable=False):
    gs = groups(N, G)
    T = 0
    for g in gs:
        if fracturable and 2 * g <= k - 1:
            T += ceil(w(g) / 2)
        else:
            T += w(g) * L(2 * g, k, bound)
    A = (sum(w(g) for g in gs) - w(N)) + (len(gs) - 1)
    return T, A, T + A


if __name__ == '__main__':
    N = 16
    for k in (6, 4):
        print('k = %d' % k)
        print('  G  groups          T_casc A  P_casc | T_shan P_shan | P_frac')
        for G in range(1, 7):
            Tc, A, Pc = pair_cost(N, G, k, 'cascade')
            Ts, _, Ps = pair_cost(N, G, k, 'shannon')
            _, _, Pf = pair_cost(N, G, k, 'cascade', fracturable=True)
            print('  %d  %-14s %5d %3d %5d | %5d %6d | %5d' % (G, groups(N, G), Tc, A, Pc, Ts, Ps, Pf))
