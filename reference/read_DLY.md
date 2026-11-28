# Read / write APEX daily weather files (\`.DLY\`)

Read / write APEX daily weather files (\`.DLY\`)

## Usage

``` r
read_DLY(project_path = NULL, apex_file = NULL)
write_DLY(weather_df, file_name = NULL, dateformat = "%m-%d-%Y")
```

## Arguments

- project_path, apex_file:

  Folder and file name to read.

- weather_df:

  Data frame with \`DATE\`, \`SRAD\`, \`TMAX\`, \`TMIN\`, \`PRCP\` (and
  optionally \`RHUM\`, \`WIND\`).

- file_name:

  Output path.

- dateformat:

  Format of \`DATE\` if character.
