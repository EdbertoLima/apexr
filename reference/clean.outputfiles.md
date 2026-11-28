# Run-folder utilities

\`clean.outputfiles()\` deletes APEX output files from a folder;
\`join.apexdb()\` merges per-thread SQLite databases into one.

## Usage

``` r
clean.outputfiles(directory_path = NULL, file_extensions = NULL)
join.apexdb(db_files, new_db_name)
```

## Arguments

- directory_path:

  Folder.

- file_extensions:

  Extensions to delete (default: all APEX outputs).

- db_files:

  SQLite files to merge (deleted afterwards).

- new_db_name:

  Target database.
