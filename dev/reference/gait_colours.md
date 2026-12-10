# Colours and theme for gait graphics

`gait_colours()` returns the colours used for the left and right side
and for the gaitR accent. The default `"cttir"` scheme uses CTTIR v5
design tokens (gait terracotta for left, blue for right), which stay
distinguishable with colour vision deficiencies. `"clinical"` follows
the convention of many gait laboratories (left red, right green); it is
not safe for readers with red-green colour vision deficiency.

## Usage

``` r
gait_colours(scheme = getOption("gaitR.colours", "cttir"))

theme_gait(base_size = 11)
```

## Arguments

- scheme:

  `"cttir"` or `"clinical"`. The default can be set with
  `options(gaitR.colours = "clinical")`.

- base_size:

  Base font size.

## Value

`gait_colours()`: a named character vector (`left`, `right`, `both`,
`accent`, `band`). `theme_gait()`: a 'ggplot2' theme.

## Details

`theme_gait()` is a minimal 'ggplot2' theme with CTTIR typography
colours.

## Examples

``` r
gait_colours()
#>      left     right      both    accent      band 
#> "#A4583A" "#0072B2" "#424242" "#A4583A" "#D8D8D8" 
```
