# APEX project editor (R6 class)

Reads an APEX project (\`APEXFILE.DAT\` and every file it references),
keeps the inputs in \`\$APEXInput\`, edits run control files and runs
the model.

## Methods

- \`new(project_path)\`:

  Read the project in \`project_path\` (a \`TxtInOut\` folder). The
  site/subarea read are those named in \`APEXRUN.DAT\`.

- \`setup_apex_folder(project_path, run_path, overwrite = FALSE)\`:

  Create a run folder (\`TxtInOut\`, \`backup_files\`,
  \`modified_inputs\`, \`outputs\`, \`GSA_outputs\`) and copy the
  inputs. The original project is never modified.

- \`update_APEXRUN(ASTN, ISIT, IWPN, ISUB)\`:

  Run name, site, weather station, subarea.

- \`update_SUBAREA(INPS, IOPS, IWTH, LUNS, BFT)\`:

  Soil, operation schedule, weather station, land use and BFT of the
  subarea.

- \`update_APEXCONT(NBYR, IYR, NGN, IET, IPRK, IDNT, ISW, SATO, IKAT,
  IPAT, ...)\`:

  Run control; any other \`APEXCONT.DAT\` variable can be given by name,
  e.g. \`ICO2 = 2\`.

- \`update_PARM(parm.tbl)\`:

  Set PARM1501 values, e.g. \`tibble(P23 = 0.0027)\`.

- \`update_PRNT(output_ext, over_write_PRNT, save_output, ...)\`:

  Select output files.

- \`create_sample_matrices(params, gsa_method, ...)\`:

  Build a parameter sample. \`params\` is a tibble with two rows (min,
  max) per parameter column; methods: \`SENSOBOL\`, \`MORRIS\`
  (\`arguments\$r\`, \`arguments\$levels\`), \`LHS\`, \`SRC\`, \`SRRC\`,
  \`SOBOL\`, \`SOBOL2002\`, \`SOBOL2007\`, \`SOBOLEFF\`
  (\`arguments\$samplesize\`).

- \`set_cc_projections(ccfile, update_OPC, mgtrulefile)\`:

  Zip of projected daily weather files (tab-separated YEAR JDAY TMIN
  TMAX PRCP SRAD) used per run.

- \`RunAPEX(...)\`:

  Run one APEX simulation per sample row, in parallel (\`ncores\`),
  saving outputs to \`outputs/\<EXT\>/\<ASTN\>\_\<run\>.\<EXT\>\` and a
  SQLite database in \`outputs/sqlite\`. \`post_run\` (optional function
  with arguments \`run_dir\`, \`save_file\`, \`run_idx\`, \`save_path\`)
  is called in the worker after each successful run, e.g. to extract a
  few days from a daily file with \[read_dhs()\]; \`timeout\` sets the
  time limit per run in seconds (default 90).

- \`save()\`:

  Save the object.

## See also

\[set_samples()\], \[format_apex_parameter()\], \[apex_command()\]
