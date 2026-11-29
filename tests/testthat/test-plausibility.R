fx <- function(f) testthat::test_path("fixtures", f)

test_that("plausibility_rules() has one row per indicator and valid limits", {
  r <- plausibility_rules()
  expect_true(all(c("group", "indicator", "unit", "lower", "upper", "hint") %in% names(r)))
  expect_false(anyDuplicated(r$indicator) > 0)
  both <- !is.na(r$lower) & !is.na(r$upper)
  expect_true(all(r$lower[both] < r$upper[both]))
})

test_that("check_plausibility() computes N, water and stress indicators", {
  chk <- check_plausibility(fx("balance_example.OUT"), sad = fx("plausibility_example.SAD"),
                            acy = fx("plausibility_example.ACY"), area_ha = 0.5)
  v <- setNames(chk$value, chk$indicator); s <- setNames(chk$status, chk$indicator)
  ctx <- attr(chk, "context")
  expect_equal(ctx[["n_years"]], 2)                                 # calendar years in the SAD
  expect_equal(ctx[["precip_mm"]], 30)                              # (10 + 20 + 30) / 2; duplicate crop row dropped
  expect_equal(ctx[["percolation_mm"]], 4.5)
  expect_equal(v[["Nitrate in surface runoff"]], 600 / 0.5 / 2)     # QO kg / ha / yr
  expect_equal(s[["Nitrate in surface runoff"]], "high")
  expect_equal(v[["Denitrification / fertiliser N"]], 150 / 1900)
  expect_equal(v[["Organic N change over the run"]], 7700 / 9000 - 1)
  expect_equal(v[["ET / precipitation"]], 9 / 30)
  expect_equal(v[["Water-stress days per year"]], 15)
  expect_equal(s[["P-stress days per year"]], "low")
})

test_that("missing inputs give 'not checked' and area is read from SUM WSA", {
  tmp <- tempfile(fileext = ".OUT")
  writeLines(c("    SUM WSA =     0.5000000000E+00    0.5000000000E+00", readLines(fx("balance_example.OUT"))), tmp)
  chk <- check_plausibility(tmp, n_years = 2)
  expect_equal(attr(chk, "context")[["area_ha"]], 0.5)
  expect_true(all(chk$status[chk$group %in% c("Water", "Plant")] == "not checked"))
  expect_equal(chk$value[chk$indicator == "Nitrate in surface runoff"], 600)
  expect_error(check_plausibility(fx("balance_example.OUT"), n_years = 2), "SUM WSA")
})
