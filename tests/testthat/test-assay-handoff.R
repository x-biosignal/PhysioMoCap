test_that("tagged motion axes give physical derivatives and consistent speed", {
  t <- (0:100) / 100
  pe <- PhysioExperiment::PhysioExperiment(
    assays = list(position_x = matrix(3*t), position_y = matrix(4*t),
                  position_z = matrix(0*t)), samplingRate = 200)
  for (k in c("position_x", "position_y", "position_z")) {
    pe <- PhysioExperiment::setAssaySamplingRate(pe, k, 100)
  }
  vel <- do.call(computeVelocity, list(pe))
  out <- computeSpeed(vel)
  expect_equal(as.numeric(SummarizedExperiment::assay(out, "speed"))[2:100], rep(5, 99))
  expect_equal(unname(PhysioExperiment::assaySamplingRates(out)), rep(100, 7))
  p <- PhysioExperiment::provenance(out)
  expect_equal(p$package, rep("PhysioMoCap", 2))
  expect_equal(p$generated[1], p$used[2])
  expect_equal(p$generated[2], "speed")
  expect_error(computeSpeed(PhysioExperiment::setAssaySamplingRate(vel, "velocity_x", 50)),
               "share one sampling rate")
  y <- resampleSignal(pe, 50)
  expect_equal(nrow(y), 51)
  expect_equal(unname(PhysioExperiment::assaySamplingRates(y)), rep(50, 3))
})

test_that("synchronization respects tagged clocks before truncating", {
  signal <- function(n, hz) PhysioExperiment::PhysioExperiment(
    assays = list(raw = matrix((0:n) / hz)), samplingRate = 200)
  slow <- PhysioExperiment::setAssaySamplingRate(signal(100, 100), "raw", 100)
  fast <- signal(180, 200)
  out <- synchronizeSignals(list(slow = slow, fast = fast))
  expect_equal(names(out), c("slow", "fast"))
  expect_equal(nrow(out$slow), 181)
  expect_equal(SummarizedExperiment::assay(out$slow), SummarizedExperiment::assay(fast))
  expect_equal(unname(PhysioExperiment::assaySamplingRates(out$slow)), 200)
  expect_equal(PhysioExperiment::provenance(out$slow)$activity,
               c("resampleSignal", "synchronizeSignals"))
})
