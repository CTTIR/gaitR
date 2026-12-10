# Resample point-rate streams without bridging missing intervals

Resamples points, scalar signals and confidence on the same acquisition
clock. Analog samples and exact event times are retained. The
recording's half-open duration determines the number of frames;
upsampling can leave trailing missing values because values beyond the
last measured sample are never extrapolated. Recompute cycles after
resampling.

## Usage

``` r
gait_resample(x, rate, antialias = TRUE)
```

## Arguments

- x:

  A `gait_trial`.

- rate:

  New point/signal sampling rate in Hz.

- antialias:

  Apply low-pass filtering before downsampling.

## Value

A `gait_trial` on the new point-rate grid.

## Details

When reducing the rate, the default applies the package's zero-lag
Butterworth filter at 0.4 times the new rate before linear
interpolation. Valid runs shorter than 15 samples cannot support that
filter and become missing. Original missing intervals remain breaks even
when they fall between displayed samples. Confidence is interpolated
within valid runs, without filtering. Disabling anti-alias filtering is
an explicit choice for already band-limited inputs and is recorded in
provenance.

## Examples

``` r
x <- gait_simulate(n_strides = 3, rate = 100)
y <- gait_resample(x, rate = 50)
c(original = x$rate, resampled = y$rate)
#>  original resampled 
#>       100        50 
```
