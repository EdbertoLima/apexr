# apexr: run and calibrate APEX from R

Typical workflow: “\` apex \<- apexr_editor\$new(project_path =
"TxtInOut") \# read a project apex\$setup_apex_folder(run_path =
"runs/test", overwrite = TRUE) apex\$update_APEXRUN(ASTN = "TEST", ISIT
= "4816", ISUB = "48161") apex\$update_APEXCONT(NBYR = 28, IYR = 1996)
apex\$create_sample_matrices(params, gsa_method = list(method =
"SENSOBOL", arguments = list(matrices = c("A", "B", "AB"), samplesize =
100, order = 1, type = "QRN"))) apex\$RunAPEX(save_outputs = TRUE,
output_ext = c("ACY", "OUT")) “\`

## Parameter names

Parameters to change are given as columns named \`"\<label\>::\<PARAM\>
\| \<FILE\> \| change = \<type\> \[\| \<filter\>\]"\`, e.g.
\`"WA_WWHT::WA \| CROPCOM \| change = relchg \| CROP == 'WWHT'"\` or
\`"BD_LAYER1::BD \| SOILCOM \| change = absval \| LAYER == 'LAYER_1'"\`.
\`\<FILE\>\` is one of \`PARM1501\`, \`APEXCONT\`, \`SOILCOM\`,
\`CROPCOM\`; \`\<type\>\` is \`absval\` (set), \`abschg\` (add),
\`relchg\` (multiply by 1 + value) or \`constval\` (constant across
runs).

## Executable

See \[apex_command()\]. A native macOS/Linux build can be made with
\`system.file("fortran", "build_apex.sh", package = "apexr")\`.

## See also

Useful links:

- <https://edbertolima.github.io/apexr/>

- <https://github.com/EdbertoLima/apexr>

- Report bugs at <https://github.com/EdbertoLima/apexr/issues>

## Author

**Maintainer**: Edberto Moura Lima <edberto.moura@gmail.com>
([ORCID](https://orcid.org/0000-0002-8447-8460)) (affiliation: BAW
Research, Petzenkirchen, Austria)

Authors:

- Edberto Moura Lima <edberto.moura@gmail.com>
  ([ORCID](https://orcid.org/0000-0002-8447-8460)) (affiliation: BAW
  Research, Petzenkirchen, Austria)
