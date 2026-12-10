# Ordered inputs for the original Gait Deviation Index

The original 15-feature GDI uses nine degree-valued kinematic curves,
each sampled at 0, 2, ..., 100 percent of one gait cycle. This function
returns the required variable-major row order and explicit row keys. The
anatomical model, rotation signs and side conventions must match the
supplied original feature basis. Matching names alone does not establish
that compatibility.

## Usage

``` r
gait_gdi_layout()
```

## Value

A 459-row tibble with `variable`, `component`, `percent` and `key`.
