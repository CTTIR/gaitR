# Interactive gait analysis app

Opens a 'Shiny' app that runs the gaitR processing chain without code:
load a trial (open example data, a simulated trial or your own file),
set gap filling, filtering and event detection, and inspect the events,
the curves over the gait cycle against a normative band, the
spatiotemporal parameters, stick figures and the filter residual
analysis. Results can be downloaded as CSV or C3D files together with an
R script that reproduces the analysis.

## Usage

``` r
gait_app(
  trial = NULL,
  host = "127.0.0.1",
  port = NULL,
  launch.browser = interactive(),
  max_upload_mb = 200
)

gait_app_object(trial = NULL)
```

## Arguments

- trial:

  Optional `gait_trial` to open with.

- host:

  Host to bind. The default makes the app reachable from this computer
  only.

- port:

  Port, or `NULL` to let 'Shiny' choose.

- launch.browser:

  Open a browser window.

- max_upload_mb:

  Largest file that can be uploaded, in MB.

## Value

Invisible `NULL`; called for the app.

`gait_app_object()`: a 'Shiny' app object, for example for deployment or
testing with 'shinytest2'.

## Details

The app needs the packages `shiny` and `bslib` (\>= 0.6.0), which are
only suggested by gaitR. It runs on this computer only by default
(`host = "127.0.0.1"`): uploaded files stay in a temporary folder of the
R session and nothing is sent elsewhere. Known C3D identifier fields are
removed on reading, as with
[`gait_read_c3d()`](https://cttir.github.io/gaitR/reference/gait_read_c3d.md).
Review custom metadata and free text before sharing exports;
pseudonymisation does not guarantee anonymous data.

## Examples

``` r
if (FALSE) { # interactive()
gait_app()
gait_app(vancriekinge_trials$stroke_1)
}
```
