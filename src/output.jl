# Output of a run: writing its years, the capital summary, and fixed-point
# formatting of the printed figures.

"""
    write_years(path, y::Years)

Write `y` in the layout that `read_years` reads: a header
`year,<class>_gross,<class>_net,...` and one row per simulated year, numbered
from 1. Each number is written in full, so reading it back gives the same
`Float64`.
"""
function write_years(path::AbstractString, y::Years)
  open(path, "w") do io
    print(io, "year")
    for c in y.classes
      print(io, ",", c, "_gross,", c, "_net")
    end
    println(io)
    for i in 1:size(y.gross, 1)
      print(io, i)
      for j in 1:length(y.classes)
        print(io, ",", y.gross[i, j], ",", y.net[i, j])
      end
      println(io)
    end
  end
  path
end

"""
    capital_summary(a, y; cover = true) -> Vector{Pair{String, Float64}}

The figures that `scripts/run_model.jl` prints, in order: net premium, the
99.5% VaR and TVaR of the total net loss, required capital on each measure,
the co-TVaR allocated capital of every column of `y` (`allocated_tvar995_<column>`),
then its spread VaR allocated capital (`allocated_var995_<column>`), each in the
order of `y.classes`, and the plan's and the model's loss ratios by class.
`y` may have any columns, in any order. Premiums go by column name (see
`column_premiums`): only `property` and `liability` take premium, so net
premium is the sum over the columns present.
"""
function capital_summary(a::Assumptions, y::Years; cover::Bool = true)
  p = CONFIDENCE
  premiums = column_premiums(a, y.classes; cover = cover)
  total = vec(sum(y.net; dims = 2))
  al = allocated_capital(y.net, premiums, p)
  av = allocated_var_capital(y.net, premiums, p)
  r = loss_ratios(a)
  vcat(["premium_net" => sum(premiums),
        "var995" => value_at_risk(total, p),
        "tvar995" => tail_value_at_risk(total, p),
        "required_capital_var995" => required_capital(total, sum(premiums), p; measure = :var),
        "required_capital_tvar995" => required_capital(total, sum(premiums), p)],
       ["allocated_tvar995_$(c)" => al[j] for (j, c) in enumerate(y.classes)],
       ["allocated_var995_$(c)" => av[j] for (j, c) in enumerate(y.classes)],
       ["plan_loss_ratio_property" => r.plan[1],
        "model_loss_ratio_property" => r.model[1],
        "plan_loss_ratio_liability" => r.plan[2],
        "model_loss_ratio_liability" => r.model[2]])
end

"""
    fixed(x, digits) -> String

`x` rounded to `digits` decimal places (halves away from zero) and written
with exactly that many, such as `fixed(24, 1) == "24.0"`.
"""
function fixed(x::Real, digits::Integer)
  isfinite(x) || return string(x)
  digits >= 0 || throw(ArgumentError("digits must be at least 0"))
  s = 10^digits
  r = round(Int, abs(x) * s, RoundNearestTiesAway)
  body = digits == 0 ? string(r) : string(div(r, s), ".", lpad(rem(r, s), digits, '0'))
  (x < 0 && r != 0 ? "-" : "") * body
end
