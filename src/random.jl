# Seeded random draws used across the model: generators keyed by a text (every
# risk's and src/Reserving.jl's), and Gamma and chi-square draws.

# A generator whose four state words are the SHA-256 of `key`, read as four
# big-endian 64-bit words.
function keyed_rng(key::AbstractString)
  h = sha256(key)
  w = ntuple(i -> foldl((a, b) -> (a << 8) | UInt64(b), h[8i-7:8i]; init = UInt64(0)), 4)
  Xoshiro(w...)
end

# Gamma(a, 1) by Marsaglia and Tsang (2000); for a < 1, Gamma(a + 1) * U^(1/a).
function rand_gamma(rng, a::Float64)
  a < 1 && return rand_gamma(rng, a + 1) * rand(rng)^(1 / a)
  d = a - 1 / 3
  c = 1 / sqrt(9d)
  while true
    x = randn(rng)
    v = (1 + c * x)^3
    v <= 0 && continue
    u = rand(rng)
    log(u) < 0.5 * x^2 + d - d * v + d * log(v) && return d * v
  end
end

# Chi-square with df degrees of freedom is Gamma(df / 2) times 2.
rand_chisq(rng, df::Float64) = 2 * rand_gamma(rng, df / 2)
