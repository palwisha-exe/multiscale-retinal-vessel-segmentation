# Reproducibility and Data Notes

## Data included and excluded

The source archive contains retinal fundus images, vessel masks, and manual annotations. The manuscript draft identifies the analyzed images as the 15 healthy HRF cases. No license or permission to redistribute those data was supplied. Consequently, this portfolio excludes all raw fundus images, masks, FOV data, and manual annotations. Do not add them to a public repository unless the applicable data terms explicitly permit it.

Intermediate MATLAB `.mat` files are also excluded. Several numbered scripts load saved outputs from earlier steps, so the current portfolio is not self-contained for end-to-end execution.

## Environment

The scripts require MATLAB and use Image Processing Toolbox functionality, including `fibermetric`, `adapthisteq`, `imbinarize`, and image I/O/export routines. The exact MATLAB release, toolbox release, operating system, and runtime configuration are not documented in the supplied files. Record these from the original environment before making a reproducibility claim.

## Path assumptions

The combined and individual scripts use absolute paths such as `/MATLAB Drive/Retinal_Vessel_Analysis`. Use a working copy and update paths only in that copy. The preserved scripts in this portfolio have not been altered. Check each script's expected input/output files and execute prerequisite workflow stages in the intended order only when authorized data and environment are available.

## Evaluation design

The manuscript reports scale and threshold selection on images `02_h`–`15_h`, with final reported metrics on `01_h`–`15_h`. Thus 14 of 15 images overlap between formal optimization and final evaluation. These results must be presented as an internal evaluation, not as independent test-set performance. No external cohort result is included.

## Output verification

The STEP 72 final metrics CSV and STEP 76/78 summaries were compared during portfolio preparation and agree to the reported precision. The STEP 78 script includes checks for three figure files and one table. Those outputs are present in the archive. These checks do not establish that the original run can be reproduced from this repository or that the manuscript figures pass journal production review.

## Before public release

- Confirm HRF data access, citation, and redistribution terms.
- Confirm author names, affiliations, contributions, funding, ethics, conflicts, and data/code availability statements.
- Record MATLAB and toolbox versions from the experiment environment.
- Review the hard-coded paths and intermediate dependencies without changing the preserved source scripts unless maintaining a separately documented runnable version.
- Reconcile figure captions, manuscript values, and current CSVs before submission.
- Do not describe the 15-image results as independent validation.
