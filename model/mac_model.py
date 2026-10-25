"""Python reference model of the bit-level MAC (unsigned operands).

Every function returns the same value as ordinary multiplication and addition,
C = A1*B1 + ... + AN*BN, but computes it the way the hardware does.
"""
import random


def popcount(x):
    return bin(x).count("1")


def mac_conventional(A, B):
    """Ordinary multiply-accumulate: N multipliers and an adder tree."""
    return sum(a * b for a, b in zip(A, B))


def bit_planes(vec, K):
    """Plane i holds bit i of every element; element m sits at bit m of the plane."""
    return [sum(((v >> i) & 1) << m for m, v in enumerate(vec)) for i in range(K)]


def shift_and_accumulate(S):
    """C = sum of (S_s << s)."""
    return sum(s_val << s for s, s_val in enumerate(S))


def mac_pure(A, B, K, trace=False):
    """Pure digital circuit of the base paper: AND, bit-count, merge, shift, accumulate."""
    pa, pb = bit_planes(A, K), bit_planes(B, K)
    counts = [[popcount(pa[i] & pb[j]) for j in range(K)] for i in range(K)]
    S = [0] * (2 * K - 1)
    for i in range(K):
        for j in range(K):
            S[i + j] += counts[i][j]
    C = shift_and_accumulate(S)
    if trace:
        return C, pa, pb, counts, S
    return C


def count_table(G):
    """Table of 2^(2G) entries: address {x, y} -> bit-count of (x AND y)."""
    mask = (1 << G) - 1
    return [popcount((n >> G) & (n & mask)) for n in range(1 << (2 * G))]


def groups(N, G):
    """(low bit, width) of every group of a plane; the last group may be smaller."""
    return [(lo, min(G, N - lo)) for lo in range(0, N, G)]


def mac_lut(A, B, K, G):
    """Count tables with group size G.  G = 4 is Swap A&C of the base paper."""
    N = len(A)
    pa, pb = bit_planes(A, K), bit_planes(B, K)
    tables = {w: count_table(w) for _, w in groups(N, G)}
    S = [0] * (2 * K - 1)
    for i in range(K):
        for j in range(K):
            for lo, w in groups(N, G):
                x = (pa[i] >> lo) & ((1 << w) - 1)
                y = (pb[j] >> lo) & ((1 << w) - 1)
                S[i + j] += tables[w][(x << w) | y]
    return shift_and_accumulate(S)


def mac_swap_all(A, B, K, G=4):
    """Swap All of the base paper: every table stores the count already shifted."""
    N = len(A)
    pa, pb = bit_planes(A, K), bit_planes(B, K)
    total = 0
    for i in range(K):
        for j in range(K):
            for lo, w in groups(N, G):
                table = [c << (i + j) for c in count_table(w)]
                x = (pa[i] >> lo) & ((1 << w) - 1)
                y = (pb[j] >> lo) & ((1 << w) - 1)
                total += table[(x << w) | y]
    return total


def all_variants(A, B, K):
    return {
        "conventional":       mac_conventional(A, B),
        "pure digital":       mac_pure(A, B, K),
        "Swap A&C (G = 4)":   mac_lut(A, B, K, 4),
        "Swap All (G = 4)":   mac_swap_all(A, B, K, 4),
        "proposed (G = 3)":   mac_lut(A, B, K, 3),
        "proposed (G = 2)":   mac_lut(A, B, K, 2),
    }


def show_example():
    """The worked example of the project note."""
    A, B, K = [5, 3, 10, 12], [6, 9, 3, 5], 4
    N = len(A)
    C, pa, pb, counts, S = mac_pure(A, B, K, trace=True)
    plane = lambda p: "".join(str((p >> m) & 1) for m in range(N))   # elements 1..N, left to right
    print("A =", A, "  B =", B)
    print("Conventional:", " + ".join(f"{a}x{b}" for a, b in zip(A, B)), "=", mac_conventional(A, B))
    print("\nBit planes (elements 1 to 4, left to right)")
    for i in range(K):
        print(f"  a{i} = {plane(pa[i])}    b{i} = {plane(pb[i])}")
    print("\nCounts (rows a0..a3, columns b0..b3)")
    for i in range(K):
        print(f"  a{i}: {counts[i]}")
    print("\nMerged sums")
    for s, v in enumerate(S):
        print(f"  shift {s}: sum {v}  ->  {v} x 2^{s} = {v << s}")
    print("\nAccumulator:", C)
    print("\nAll variants:")
    for name, val in all_variants(A, B, K).items():
        print(f"  {name:20s} {val}")


def random_test(N=8, K=8, n_vectors=20000, seed=1):
    """Corner cases and random vectors: every variant must equal the conventional result."""
    rng = random.Random(seed)
    top = (1 << K) - 1
    vectors = [([0] * N, [0] * N), ([top] * N, [top] * N), ([top] * N, [0] * N),
               ([0x55 & top] * N, [0xAA & top] * N), ([1] + [0] * (N - 1), [top] * N)]
    vectors += [([rng.randint(0, top) for _ in range(N)], [rng.randint(0, top) for _ in range(N)])
                for _ in range(n_vectors)]
    errors = {}
    for A, B in vectors:
        res = all_variants(A, B, K)
        for name, val in res.items():
            if val != res["conventional"]:
                errors[name] = errors.get(name, 0) + 1
    print(f"N = {N}, K = {K}: {len(vectors)} vectors, largest possible result {N * top * top}")
    for name in all_variants([0] * N, [0] * N, K):
        print(f"  {'PASS' if name not in errors else 'FAIL'}  {name}")
    return not errors


def parameter_table(N=8, K=8):
    """Sizing formulas of the look-up stage for group sizes 4, 3 and 2."""
    import math
    print(f"N = {N}, K = {K}")
    print(f"{'Parameter':34s}{'g = 4':>8s}{'g = 3':>8s}{'g = 2':>8s}")
    rows = [
        ("Pairs of bit planes  K^2",         lambda g: K * K),
        ("Shift values  2K - 1",             lambda g: 2 * K - 1),
        ("Groups per plane  ceil(N/g)",      lambda g: math.ceil(N / g)),
        ("Look-ups per unit  L",             lambda g: K * K * math.ceil(N / g)),
        ("Entries per table  E = 2^(2g)",    lambda g: 1 << (2 * g)),
        ("Bits per entry  w",                lambda g: math.ceil(math.log2(g + 1))),
        ("Distinct entries (symmetry)  U",   lambda g: (1 << (g - 1)) * ((1 << g) + 1)),
        ("Result width  W (bits)",           lambda g: math.ceil(math.log2(N * ((1 << K) - 1) ** 2 + 1))),
    ]
    for label, f in rows:
        print(f"{label:34s}" + "".join(f"{f(g):8d}" for g in (4, 3, 2)))


if __name__ == "__main__":
    show_example()
    print()
    random_test()
    print()
    parameter_table()