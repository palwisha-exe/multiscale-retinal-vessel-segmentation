# Workflow Guide

## Recommended reading order

1. Read the root README and this portfolio's [Research Summary](Research_Summary.md).
2. Review the combined script `MATLAB/Main_Research_Workflow/Retinal_Analysis_V1.m` for the earlier exploratory pipeline and development history.
3. Inspect individual STEP scripts in numeric order. Some numbers are absent because the source project does not contain a separate script for every step.
4. Review final per-image outputs in `Results/Performance_Tables/STEP72_Final_Metrics.csv` and summary tables in the same folder.
5. Read `STEP72_Final_Segmentation_Export.m` for final mask/metric export, then STEP 73–78 for error analysis, representative comparisons, visualization, statistics, and presentation outputs.
6. Consult [Methodology](Methodology.md) for the documented parameters and evaluation design, and [Reproducibility and Data Notes](Reproducibility_and_Data.md) before attempting any run.

## Script families represented

- **Validation and consistency:** STEP 44–49.
- **Performance and error exploration:** STEP 50, STEP 52–59.
- **Scale, width, and threshold studies:** STEP 60–71.
- **Final segmentation export:** STEP 72.
- **Final error/reporting sequence:** STEP 73–78.
- **STEP 79.1–79.2:** caption text exists inside the STEP 78 script and is transcribed into `Results/Research_Presentation/Captions/`. These are source-code transcriptions, not recovered generated output files.

The four manuscript figure references combine existing outputs from STEP 75 and STEP 76 with two figures produced by STEP 78.4–78.5; see `Manuscript/Figure_Register.md`. The STEP 78.6 check covers only its three STEP 78 figures and one table.

## Script expectations

Scripts contain hard-coded MATLAB Drive paths and may load `.mat` files created by earlier steps. The portfolio omits the dataset and large intermediate outputs. Treat the scripts as preserved research source, not as a ready-to-run package. No script was executed to prepare this guide.
