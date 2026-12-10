# Remove personal identifiers from a trial

Replaces the subject identifier by a pseudonym, removes names and dates
from the metadata and from stored C3D parameters, and drops the source
path. Use this before sharing processed trials. Readers already drop
names from C3D files by default.

## Usage

``` r
gait_deidentify(x, id = NULL, salt = NULL, keep_anthropometry = TRUE)
```

## Arguments

- x:

  A `gait_trial`.

- id:

  New subject identifier. If `NULL`, a pseudonym is derived from the
  current identifier and `salt`.

- salt:

  Secret text used to derive pseudonyms.

- keep_anthropometry:

  Keep height, body mass and segment lengths.

## Value

The de-identified `gait_trial`.

## Details

Pseudonyms are derived from the original identifier with a keyed hash
(HMAC-SHA-256 with `salt` as key, 16 hexadecimal digits), so the same
person gets the same pseudonym across trials as long as the same `salt`
is used. Keep the salt secret and separate from the data. When the trial
carries no identifier (C3D readers remove names by default), `id` must
be given: otherwise different people would get the same pseudonym.

Known identifiers are also redacted from custom text metadata,
processing history and channel labels. Common contact and date fields
are removed recursively. Numerical measurements and processing
parameters are retained. This is pseudonymisation: arbitrary free text
can still contain identifiers that were never recorded in an identifier
field. Review such text before sharing, and do not treat a pseudonym as
proof of anonymous data.

## Examples

``` r
tr <- gait_simulate(n_strides = 2)
tr$meta$subject_id <- "Jane Doe"
gait_deidentify(tr, salt = "keep-this-secret")$meta$subject_id
#> [1] "S602829d840282b71"
```
