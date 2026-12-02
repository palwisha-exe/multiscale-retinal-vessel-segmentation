# Methodology

## Evidence and scope

This description is based on the preserved combined MATLAB workflow, STEP analysis scripts, CSV outputs, STEP 78 script, and manuscript draft. It describes the completed analysis documented by those files; it does not add experiments or assert independent validation.

## Dataset and evaluation cohort

The manuscript draft identifies the source as the High-Resolution Fundus (HRF) database and the analyzed set as 15 healthy images, `01_h` to `15_h`. The STEP 72 script processes those filenames and corresponding manual annotation and FOV mask paths. The archive also includes `g` and `dr` filename groups. This portfolio reports the HRF provenance as stated in the draft; it does not independently authenticate provenance. The archive does not provide a license or redistribution authorization, so raw images and annotations are not included here.

## Preprocessing

According to the draft, RGB inputs were converted to double precision, the green channel was extracted, and contrast was enhanced using CLAHE (`adapthisteq`, `NumTiles = [8 8]`, `ClipLimit = 0.01`). The enhanced image was complemented (inverted) before FiberMetric processing. The response was normalized with `mat2gray`. Predictions and ground-truth annotations were restricted to the valid FOV for evaluation.

## Multiscale FiberMetric response

The STEP 72 final export script explicitly sets MATLAB `fibermetric` thickness values to `4:2:44`, a vector of 21 values from 4 through 44 pixels. The manuscript draft reports the same configuration. The STEP 78 script reads `fiberScales` from the STEP 72 MAT output and reports its count; the archived STEP 72 source code itself therefore directly confirms the selected vector.

## Parameter selection

The manuscript draft reports five scale configurations compared on `02_h` to `15_h` at a fixed threshold of 0.80: `4:2:20`, `4:2:44`, `4:2:46`, `4:2:48`, and `4:2:50`. It reports `4:2:44` as the highest mean Dice among those configurations (0.72888 ± 0.04116).

The draft then reports nine threshold candidates from 0.900 to 0.940 in increments of 0.005 evaluated on the same 14 images. The selected threshold was 0.915 (mean Dice 0.76035 ± 0.031353), just 0.00004 above the reported mean for 0.910. The draft states that no paired test was performed for this difference, so it does not establish statistical superiority.

## Final segmentation and metrics

The manuscript describes classifying normalized response values greater than or equal to 0.915 as vessel pixels, then intersecting the prediction with the FOV. Pixel classifications were compared with the manual vessel labels. The STEP 72 CSV supplies per-image TP, FP, FN, TN and Dice, sensitivity, specificity, precision, and accuracy for 15 images. The formulas are listed in the README.

Reported overall values are arithmetic means and sample standard deviations across the 15 image-wise scores. The manuscript also describes pooled-pixel metrics derived by summing confusion counts; those differ slightly because they weight images by pixel count. These are distinct summaries and should not be conflated.

## Validation design and interpretation

The manuscript explicitly states that the formal scale and threshold optimization used images `02_h`–`15_h`, and final metrics were reported for `01_h`–`15_h`. Thus 14 of 15 images overlap between parameter optimization and final evaluation. The manuscript correctly characterizes this as internal performance characterization rather than independent test-set validation.

The STEP 76 script computes descriptive statistics and two-sided t-based 95% confidence intervals (14 degrees of freedom). It contains an initial standardized Kolmogorov–Smirnov normality analysis and a later explicitly labeled corrected Lilliefors test; the archived corrected CSV matches the latter. The manuscript describes the corrected Lilliefors results. These analyses describe the 15-image cohort and do not address optimization/evaluation overlap or establish generalization. With only 15 images, failure to reject normality should not be interpreted as proof of normality.

## STEP 78 research presentation workflow

The preserved `Step_78_Research_Presentation.m` script documents six stages:

1. **STEP 78.1 — Setup and source checks:** loads STEP 72 saved results, summary table, threshold, and scale vector; checks that the five metric columns are present; reports image count, threshold, and scale count.
2. **STEP 78.2 — Publication performance table:** calculates mean, standard deviation, minimum, and maximum for Dice, sensitivity, specificity, precision, and accuracy, then exports `STEP78_Publication_Performance_Table.csv`.
3. **STEP 78.3 — Dice distribution:** plots image-wise Dice values with a mean reference line and exports `STEP78_Dice_Score_Distribution.png`.
4. **STEP 78.4 — Combined metrics:** plots the five metric means with standard deviation error bars and exports `STEP78_Overall_Performance_Metrics.png`.
5. **STEP 78.5 — Representative cases:** combines the existing comparisons for lowest, intermediate, and highest Dice cases (`03_h`, `09_h`, `06_h`) into `STEP78_Representative_Image_Comparison.png`.
6. **STEP 78.6 — File verification:** checks existence of the three figure files and publication CSV and prints file dimensions/sizes and pass/fail counts.

The STEP 78 artifacts in this repository are copied from the archive; the workflow was not rerun. STEP 78.6 verifies file presence and basic file metadata, not scientific validity or manuscript suitability. It checks three STEP 78 figures and one table; it does not verify the four manuscript figures as a set. The manuscript's four references map to existing STEP 75, STEP 76, STEP 78.4, and STEP 78.5 outputs.

## Limitations

- Only the 15 healthy HRF images are summarized in the final evaluation; results do not characterize the HRF diabetic-retinopathy or glaucoma subsets.
- Fourteen images overlap between formal parameter optimization and final evaluation; an independent test cohort is needed for generalization claims.
- The threshold 0.915 narrowly exceeds 0.910 on the reported optimization mean; no paired significance test for that difference is reported.
- There is no same-protocol comparison against another segmentation method in the supplied final results.
- Dataset permission, exact MATLAB release/toolbox versions, and complete environment details are not provided.
- Scripts use a hard-coded MATLAB Drive project path and some scripts rely on intermediate `.mat` files not included here.
