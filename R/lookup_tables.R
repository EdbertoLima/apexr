# ---- from tbl_str_IHC.R -----------------------------------------------

apex_IHC <- tibble::tribble(
  ~IHC,                       ~Description,
  0L,             "Plowing/Other (IHC = 0)",
  1L,           "Stop Crop Cycle (IHC = 1)",
  2L,             "Harvest Crops (IHC = 2)",
  3L,             "Harvest Trees (IHC = 3)",
  4L,                   "Tractor (IHC = 4)",
  5L,            "Seeding/Sowing (IHC = 5)",
  6L,    "Planting/Transplanting (IHC = 6)",
  7L,           "Apply Pesticide (IHC = 7)",
  8L,                  "Irrigate (IHC = 8)",
  9L,                 "Fertilize (IHC = 9)",
  10L,           "Bagging & Ties (IHC = 10)",
  11L,                  "Ginning (IHC = 11)",
  12L,                  "Hauling (IHC = 12)",
  13L,                   "Drying (IHC = 13)",
  14L,                     "Burn (IHC = 14)",
  15L,  "Start Puddle Rice Paddy (IHC = 15)",
  16L,  "Stop Puddle rice Paddy (IHC = 16)",
  17L,       "Build Furrow Dikes (IHC = 17)",
  18L,      "Remove Furrow Dikes (IHC = 18)",
  19L,            "Start Grazing (IHC = 19)",
  20L,             "Stop Grazing (IHC = 20)",
  21L,           "Scrape Manure (IHC = 21)",
  22L,                 "Auto Mow (IHC = 22)",
  23L,        "Put Plastic Cover (IHC = 23)",
  24L,     "Remove Plastic Cover (IHC = 24)",
  25L,    "Start Drainage System (IHC = 25)",
  26L,     "Stop Drainage System (IHC = 26)",
  27L,                   "Liming (IHC = 27)"
)
# ---- from tbl_str_IDC.R -----------------------------------------------

apex_IDC <- tibble::tribble(
  ~IDC,       ~Description,
  1L, "Warm season annual legume",
  2L, "Cold season annual legume",
  3L,          "Perennial legume",
  4L,        "Warm season annual",
  5L,        "Cold season annual",
  6L,                 "Perennial",
  7L,       "Evergreen Tree crop",
  8L,       "Deciduous Tree crop",
  9L,                    "Cotton",
  10L,      "Leguminous Tree Crop",
  11L,               "Unpalatable"
)
