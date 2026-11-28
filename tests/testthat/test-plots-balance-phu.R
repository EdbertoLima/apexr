test_that("read_balance parses subarea and total blocks with roles", {
  f <- test_path("fixtures", "balance_example.OUT")
  b <- read_balance(f)
  expect_setequal(unique(b$balance), c("water", "N", "C"))
  w <- b[b$balance == "water" & b$scope == "subarea", ]
  expect_equal(w$value[w$var == "PCP"], 90000)
  expect_equal(w$role[w$var == "ETSA"], "output")
  expect_equal(w$id[1], 101L)
  expect_equal(b$value[b$balance == "C" & b$var == "ELSC"], 1500)
  expect_equal(b$role[b$balance == "C" & b$var == "ELSC"], "other")
  expect_true(any(b$scope == "total"))
  b2 <- read_balance(f, balance = "water", area_ha = 1)
  expect_equal(b2$value_per_ha[b2$var == "PCP" & b2$scope == "subarea"], 9000)   # 90000 m3 on 1 ha = 9000 mm
  expect_s3_class(plot_balance(b, balance = "N"), "ggplot")
})

test_that("read_sad keeps growing crops and builds dates", {
  s <- read_sad(test_path("fixtures", "sad_example.SAD"))
  expect_equal(nrow(s), 2)
  expect_equal(s$date, as.Date(c("2020-05-01", "2020-05-02")))
  expect_equal(s$REG, c(0.8, 0.7))
  expect_equal(nrow(read_sad(test_path("fixtures", "sad_example.SAD"), growing_only = FALSE)), 3)
  expect_s3_class(plot_stress(s), "ggplot")
})

test_that("compute_phu accumulates like APEX (day after sowing to harvest, not capped)", {
  w <- data.frame(YEAR = 2020, MONTH = 4, DAY = 1:30, TMAX = c(rep(20, 29), 60), TMIN = 8)
  expect_equal(compute_phu(w, as.Date("2020-04-01"), as.Date("2020-04-29"), 6), 28 * 8)
  expect_equal(compute_phu(w, as.Date("2020-04-29"), as.Date("2020-04-30"), 6), 34 - 6)   # no cap at TOP
  p <- check_phu(data.frame(crop = "X", sow = as.Date("2020-04-01"), harvest = as.Date("2020-04-29"), phu = 448, tbs = 6), w)
  expect_equal(p$ratio, 0.5)
})

test_that("pareto_front, compromise_set and plots", {
  d <- data.frame(a = c(1, 2, 3, 2.5, 1), b = c(3, 2, 1, 2.5, 3))
  expect_equal(pareto_front(d, c("a", "b")), c(TRUE, TRUE, TRUE, FALSE, TRUE))
  expect_equal(compromise_set(d, c("a", "b")), 2)
  expect_s3_class(plot_pareto(d, "a", "b", highlight = 2), "ggplot")
  expect_s3_class(plot_dotty(data.frame(`P1::P1 | PARM1501` = 1:5, check.names = FALSE), d$a, best = 2), "ggplot")
  yl <- data.frame(CPNM = c("WWHT", "CORN"), YR = 2020:2021, obs = c(6, 9), sim = c(5.5, 9.4))
  expect_s3_class(plot_yields(yl), "ggplot")
  expect_s3_class(plot_yields(yl, type = "time"), "ggplot")
})

test_that("soil_matrix round-trips and format_opc_line matches the OPC layout", {
  long <- data.frame(block = rep(c("A", "B"), each = 4), layer = rep(1:2, 4),
                     variable = rep(c("FC", "FC", "WOC", "WOC"), 2), value = c(.30, .28, 1.4, .9, .31, .29, 1.5, 1))
  m <- soil_matrix(long, id = "block")
  expect_equal(nrow(m), 2)
  expect_true("FC_LAYER1::FC | SOILCOM | change = absval | LAYER == 'LAYER_1'" %in% names(m))
  back <- soil_profile(m)
  expect_equal(sum(back$value), sum(long$value))
  x <- format_opc_line(3, 10, 22, op = 132, machine = 54, crop = 10, opv = c(2200, 0, 0, 0, 350))
  expect_equal(nchar(x), 9 + 4 * 5 + 7 * 8)
  expect_equal(substr(x, 1, 29), "  3 10 22  132   54   10    0")
  expect_equal(substr(x, 30, 37), " 2200.00")
})
