test_that("paste operators", {
  expect_equal("a" %&&% "b", "a b")
  expect_equal("a" %.% "b", "a.b")
  expect_equal("a" %&% "b", "ab")
})

test_that("apex_command honours option, env var and explicit path", {
  exe <- tempfile(); file.create(exe)
  expect_equal(apex_command(exe), normalizePath(exe))
  withr_opt <- options(apexr.exe = exe); on.exit(options(withr_opt), add = TRUE)
  expect_equal(apex_command("APEX1501release"), normalizePath(exe))
})

test_that("run_index parses output names", {
  expect_equal(run_index(c("out/HOLLITS_12.ACY", "HOLL_ITS_3.SAD")), c(12L, 3L))
})

test_that("format_apex_parameter + extract_ranges + set_samples", {
  vals <- tibble::tibble(
    "P26::P26| PARM1501 | change = abschg" = c(0.35, 0.45),
    "WA_WWHT::WA | CROPCOM | change = relchg | CROP == 'WWHT'" = c(0.4, 0.5),
    "BD_LAYER1::BD| SOILCOM | change = absval | LAYER =='LAYER_1'" = c(1.4, 1.5))
  PARMS <- format_apex_parameter(vals)
  expect_equal(ncol(extract_ranges(PARMS, "PARM1501")), 1)
  expect_equal(ncol(extract_ranges(PARMS, "APEXCONT")), 0)

  apex <- new.env(); apex$globalInputs <- list(sample_matrices = list())
  set_samples(apex, PARMS, blocks = tibble::tibble(block = c("A", "B")))
  sm <- apex$globalInputs$sample_matrices
  expect_equal(nrow(sm$sampling_object$X), 2)
  for (g in c("ParmcomParams", "apexcontParms", "soilcomParms", "cropcomParms", "ccprojection"))
    expect_s3_class(sm[[g]], "data.frame")
  expect_equal(sm$block$block, c("A", "B"))
})

test_that("sampling methods no longer depend on globals", {
  rng <- tibble::tibble(a = c(0, 1), b = c(10, 20))
  for (m in c("LHS", "SRC")) {
    s <- apexr:::create_sample_matrix(rng, list(method = m, arguments = list(samplesize = 5)))
    expect_equal(nrow(s$X), 5, info = m)
  }
  s <- apexr:::create_sample_matrix(rng, list(method = "SENSOBOL",
         arguments = list(matrices = c("A", "B", "AB"), samplesize = 4, order = 1, type = "QRN")))
  expect_equal(nrow(s$X), 4 * (2 + 2))
  expect_true(all(s$X$b >= 10 & s$X$b <= 20))
})

test_that("benchmark_efficiency generalises NSE", {
  obs <- c(4, 6, 8, 10); sim <- c(4.5, 5.5, 8.5, 9.5)
  nse <- 1 - sum((obs - sim)^2) / sum((obs - mean(obs))^2)
  expect_equal(benchmark_efficiency(obs, sim, mean(obs)), nse)
  expect_equal(benchmark_efficiency(obs, obs, c(5, 5, 9, 9)), 1)
  expect_lt(benchmark_efficiency(obs, c(5, 5, 9, 9), obs + 0.1), 0)
  expect_true(is.na(benchmark_efficiency(obs, sim, obs)))
})

test_that("write_apex_files truncates the target (no leftover bytes)", {
  f <- tempfile(fileext = ".SUB")
  src <- c("   48161       1", "     48161     48161         1         0         0         0         0      8520         0         0         0         0",
           "      0.00      0.00    48.563    16.065      0.00    253.00      0.00      0.00      0.00          ",
           "     0.420     0.100     0.015    0.0011     0.015    0.0022    15.239     0.150     0.000     0.000")
  writeBin(charToRaw(paste0(paste(src, collapse = "\r\n"), "\r\n")), f)      # Windows line endings
  write_apex_files(list(values = tibble::tibble(SLP = 0.064), definition = tibble::tibble(SLP = "absval")),
                   "file_str_SUBS.R", f, NULL)
  out <- readLines(f)
  expect_length(out, length(src))
  expect_match(out[4], "0\\.0640")
})

test_that("fit_field fills the whole field and keeps precision", {
  ff <- apexr:::fit_field
  expect_equal(ff(0.064, "%8.3f", 51, 60), "   0.06400")
  expect_equal(ff(0.0011, "%8.3f", 31, 40), "   0.00110")
  expect_equal(nchar(ff(253, "%8.3f", 51, 60)), 10)
  expect_equal(ff(1.416667, "%8.3f", 1, 8), "   1.417")          # width == format: unchanged
  expect_equal(ff(48161L, "%10i", 1, 10), "     48161")
  expect_error(ff(1e12, "%8.3f", 1, 8), "does not fit")
})

test_that("read_acn and soc_by_depth", {
  a <- read_acn(test_path("fixtures", "riesel_sample.ACN"))   # TAMU Riesel example (public), APEX1501 2026
  expect_true(all(c("WOC(kg/ha)", "BD 33KPA(t/m3)", "DEPTH(m)") %in% c(unique(a$variable), "DEPTH(m)")))
  expect_equal(unique(a$YR), 1998L)
  s <- soc_by_depth(a, c(0, 0.10, 0.30))
  expect_equal(nrow(s), 2)
  expect_true(all(s$SOC_pct > 0.5 & s$SOC_pct < 3))
})

test_that("read_dhs parses layers and filters dates", {
  f <- test_path("fixtures", "riesel_small.DHS")   # TAMU Riesel example (public), APEX1501 2026
  all <- read_dhs(f)
  expect_true(all(c("date", "layer", "z_top", "z_bottom", "sw_mm", "theta", "tsoil") %in% names(all)))
  expect_equal(length(unique(all$layer)), 10L)
  expect_true(all(all$z_bottom > all$z_top))
  expect_true(all(all$theta > 0 & all$theta < 0.6))
  one <- read_dhs(f, dates = as.Date("2003-03-17"))
  expect_equal(unique(one$date), as.Date("2003-03-17"))
  expect_equal(nrow(one), 10L)
  none <- read_dhs(f, dates = as.Date("1900-01-01"))
  expect_equal(nrow(none), 0L)
  wide <- read_dhs(f, dates = as.Date("2003-03-17"), layers = FALSE)
  expect_equal(nrow(wide), 1L)
  expect_true(all(c("PRCP", "ET", "Z1", "SW1") %in% names(wide)))
})

test_that("build_APEX_run rejects a non-function post_run", {
  expect_error(apexr:::build_APEX_run(input = list(), cc_projections = NULL, print_daily = FALSE, rewrite_MGT = FALSE,
                                      performance_estimators = FALSE, copy_inputs = FALSE, save_outputs = FALSE,
                                      output_ext = "ACY", date_filter = NULL, filter_by_OPC = FALSE,
                                      obs_dataframe = NULL, output_name_cc = NULL, ncores = 1, post_run = "x"),
               "post_run must be a function")
})
