# Segment cohort recordings while preserving subject and session identity

Reuses the PhysioCore cohort hierarchy and
[`segmentMultimodalCycles()`](https://x-biosignal.github.io/PhysioMoCap/reference/segmentMultimodalCycles.md).
Sessions must be `MultiPhysioExperiment` objects with at least two
consistently named streams. No resampling or synchronization is
performed.

## Usage

``` r
segmentCohortCycles(
  x,
  cycles,
  assay = "raw",
  incomplete = c("error", "retain")
)
```

## Arguments

- x:

  A PhysioCore `PhysioCohort`.

- cycles:

  Nonempty data frame with character `subject_id`, `session_id`,
  `trial_id`, `side`, `cycle_id`, and numeric `start_time`, `end_time`.
  Times are seconds relative to each session's master-clock `t0`, as in
  [`PhysioExperiment::streamTimeIndex()`](https://rdrr.io/pkg/PhysioExperiment/man/streamTimeIndex.html).
  Trial IDs describe intervals within a session; they are never inferred
  from session IDs. Additional columns are retained. An optional
  `participant_id` must equal `subject_id`.

- assay:

  A single assay name used in every stream (default `"raw"`). Assays
  must be numeric time-by-channel matrices.

- incomplete:

  Passed to
  [`segmentMultimodalCycles()`](https://x-biosignal.github.io/PhysioMoCap/reference/segmentMultimodalCycles.md).

## Value

A `multimodal_cycles` object accepted by
[`summarizeCycleFeatures()`](https://x-biosignal.github.io/PhysioMoCap/reference/summarizeCycleFeatures.md).
Canonical keys include subject, session, trial, side and cycle. The
`participant_id` alias is derived from `subject_id`. `cohort_design`
contains the source cohort's subject/session table; `recordings`
contains one entry per selected subject/session/trial context, including
clock and per-modality acquisition metadata. Cycle rows retain input
order.

## Details

Subject-level splits can be made using existing cohort subsetting before
extraction, together with the corresponding cycle rows. This bridge does
not enforce statistical independence or downstream training splits.
Units, anatomical channel meaning, and event detection remain the
caller's responsibility. The selected sessions must share stream names;
feature summarization additionally checks feature names within each
stream. Feature callbacks receive matrices, not recording metadata. For
rate-dependent features, process contexts with their own rate settings
before pooling; a single fixed-rate callback is inappropriate when
session rates differ.

Each stream must have a regular sampling grid. Measured times returned
by
[`PhysioExperiment::streamTimeIndex()`](https://rdrr.io/pkg/PhysioExperiment/man/streamTimeIndex.html)
must match the clock offset and sampling rate to within one millionth of
a sample. A gap, reset or other clock mismatch stops segmentation even
with `incomplete = "retain"`. Correct the clock and restore the regular
grid first. For missing signal values on a regular grid, keep the rows
and mark the values as `NA` so that affected cycles are flagged as
`nonfinite_data`.

## See also

[`segmentMultimodalCycles()`](https://x-biosignal.github.io/PhysioMoCap/reference/segmentMultimodalCycles.md),
[`summarizeCycleFeatures()`](https://x-biosignal.github.io/PhysioMoCap/reference/summarizeCycleFeatures.md)

## Examples

``` r
# The cohort constructors are provided by PhysioExperiment.
pe <- function(hz) PhysioExperiment(
  list(raw = cbind(signal = seq_len(hz))), samplingRate = hz)
visit <- MultiRatePhysioExperiment(motion = pe(100), emg = pe(1000),
  t0 = 0, offsets = c(motion = 0, emg = 0))
cohort <- PhysioCohort(P1 = PhysioLongitudinal(S1 = visit))
cycles <- data.frame(subject_id = "P1", session_id = "S1", trial_id = "T1",
  side = "Left", cycle_id = "C1", start_time = 0, end_time = 1)
segmentCohortCycles(cohort, cycles)$status
#>   participant_id trial_id side cycle_id cycle_row modality complete reason
#> 1             P1       T1 Left       C1         1   motion     TRUE     ok
#> 2             P1       T1 Left       C1         1      emg     TRUE     ok
#>   n_samples subject_id session_id
#> 1       100         P1         S1
#> 2      1000         P1         S1
```
