# Multiscale FiberMetric-Based Retinal Vessel Segmentation

**Research area:** biomedical image processing · retinal imaging · multiscale analysis · MATLAB

This repository presents a completed research workflow for retinal vessel enhancement and segmentation using MATLAB's multiscale FiberMetric filter and threshold-based classification. It is organized as a transparent research portfolio: original code and available outputs are preserved, numerical claims are traceable to result files, and missing validation or sharing information is identified openly.

> **Evaluation context:** The final table summarizes 15 healthy HRF images. Fourteen of those images were also used for formal scale and threshold optimization. These are internal evaluation results, not independent test-set performance.

## Research question

Can multiscale FiberMetric responses, combined with contrast enhancement and thresholding, produce useful vessel segmentations in retinal fundus images, and how do scale and threshold choices affect image-wise performance?

## Objectives

- Apply a multiscale Hessian-based FiberMetric response to retinal fundus imagery.
- Explore scale configurations and threshold candidates using manual vessel annotations.
- Export final masks and evaluate them with image-wise pixel metrics.
- Characterize representative segmentation errors and summarize performance statistically.

## Method overview

The STEP 72 final-export script and manuscript draft document the following final pipeline (the combined development script contains earlier exploratory variants):

1. Convert the RGB image to double precision and extract the green channel.
2. Apply CLAHE (`adapthisteq`, `NumTiles = [8 8]`, `ClipLimit = 0.01`).
3. Invert the enhanced image and apply MATLAB `fibermetric` at thickness values `4:2:44` (21 values).
4. Normalize the response to `[0, 1]` and classify response values `>= 0.915` as vessel pixels.
5. Restrict prediction and evaluation to the field of view using the FOV mask.
6. Compare with manual vessel annotations and compute pixel confusion counts and metrics.

The STEP 72 script directly sets `fiberScales = 4:2:44` (21 values) and `threshold = 0.915`. The manuscript reports choosing `4:2:44` from five tested configurations and 0.915 from nine candidate thresholds. The threshold optimization and scale comparison used images `02_h`–`15_h`; final results include `01_h`–`15_h`. See [Methodology](Documentation/Methodology.md) for the details and limitations.

## Dataset

The final STEP 72 script processes files named `01_h`–`15_h` and loads corresponding manual annotations and FOV masks; the source archive also contains `g` and `dr` filename groups. The analyzed subset is the 15 healthy HRF cases. The [official HRF page](https://www5.informatik.uni-erlangen.de/research/data/fundus-images/) states that the database is released under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The HRF database is third-party material and is not owned by this project author. **Raw images, annotations, and FOV masks are not included.** See [Dataset Attribution](Documentation/Dataset_Attribution.md) for the recommended citation, license attribution, and identification of HRF-derived result visuals.

## Verified final results

The STEP 72 per-image metrics, STEP 76 descriptive summary, and STEP 78 publication table agree on the following mean ± sample standard deviation across 15 images:

| Metric | Mean ± SD |
|---|---:|
| Dice | 0.75871 ± 0.03087 |
| Sensitivity | 0.75150 ± 0.04139 |
| Specificity | 0.97129 ± 0.01023 |
| Precision | 0.76982 ± 0.05795 |
| Accuracy | 0.94719 ± 0.00951 |

The values are image-wise means, with each image contributing equally. The manuscript also reports pooled-pixel metrics, which weight images by their pixel counts and should not be substituted for this table. The high specificity and lower sensitivity indicate that missed vessel pixels remain a relevant limitation; accuracy should not be interpreted alone under class imbalance.

## Evaluation metrics

For true positives (TP), false positives (FP), false negatives (FN), and true negatives (TN):

- Dice = `2 TP / (2 TP + FP + FN)`
- Sensitivity = `TP / (TP + FN)`
- Specificity = `TN / (TN + FP)`
- Precision = `TP / (TP + FP)`
- Accuracy = `(TP + TN) / (TP + FP + FN + TN)`

The STEP 72 table contains the per-image confusion counts and metrics.

## Technical work represented

The included MATLAB code documents practical work in medical image processing and quantitative evaluation: image preprocessing, CLAHE enhancement, FOV masking, multiscale FiberMetric filtering, threshold-based segmentation, per-image confusion-matrix metrics, scale and threshold investigations, error visualization, and statistical reporting. These are descriptions of repository contents, not claims about individual authorship or methodological novelty.

## STEP 78 research presentation

The preserved STEP 78 MATLAB script loads STEP 72 saved results, checks the required metric columns, creates a publication-style summary CSV, exports the image-wise Dice distribution and overall metric chart, combines three existing representative comparisons, and checks for the three expected figure files and table. The archive contains those three STEP 78 figures and the publication table. This repository copies these artifacts; it does not rerun the script. STEP 78.6 is a file-presence/metadata check, not an independent scientific review. The script's STEP 79.1 table caption is preserved at [`Results/Research_Presentation/Captions/STEP79_1_Table_Caption.md`](Results/Research_Presentation/Captions/STEP79_1_Table_Caption.md), and STEP 79.2 caption text at [`Results/Research_Presentation/Captions/STEP79_2_Figure_Captions.md`](Results/Research_Presentation/Captions/STEP79_2_Figure_Captions.md).

## Limitations and reproducibility

- The final evaluation includes only 15 healthy HRF images, and 14 overlap with formal parameter optimization; this is not an independent test set.
- The manuscript reports no paired test for the very small mean-Dice difference between thresholds 0.915 and 0.910.
- Pathology groups and other datasets are not represented in the final reported evaluation.
- No same-protocol comparison with another segmentation method is included in the final results.
- Dataset source terms are not included in the archive; raw data are not redistributed here.
- MATLAB release and exact toolbox versions are not documented.
- Scripts use an absolute MATLAB Drive path and some rely on intermediate MAT files excluded from this portfolio.
- This repository was not run end-to-end as part of its preparation. No experiment was repeated.

See [Reproducibility and Data Notes](Documentation/Reproducibility_and_Data.md) before attempting execution or public release.

## Understanding the MATLAB workflow

- [`MATLAB/Main_Research_Workflow/Retinal_Analysis_V1.m`](MATLAB/Main_Research_Workflow/Retinal_Analysis_V1.m) — combined 1,959-line exploratory/research workflow.
- [`MATLAB/Individual_Scripts/`](MATLAB/Individual_Scripts/) — 35 analysis scripts spanning validation, threshold/scale studies, segmentation export, error analysis, statistics, and presentation.
- Start with `STEP72_Final_Segmentation_Export.m` to understand final export inputs/outputs, then read `Step_73_Final_Error_Analysis.m` through `Step_78_Research_Presentation.m` for later reporting stages. Earlier STEP 44–71 scripts include validation and parameter/error investigations. Numbering is the source numbering; not every number has a separate script.
- Scripts commonly expect the project at `/MATLAB Drive/Retinal_Vessel_Analysis` and some require intermediate saved results. Inspect paths and inputs in a copy before execution.

## Repository structure

```text
Retinal_Vessel_GitHub_Repository/
├── README.md
├── .gitignore
├── MATLAB/
│   ├── Individual_Scripts/
│   └── Main_Research_Workflow/
├── Results/
│   ├── Error_Analysis/
│   ├── Figures/
│   ├── Performance_Tables/
│   ├── Research_Presentation/Captions/
│   └── Segmentation_Results/
├── Documentation/
├── Manuscript/
└── Supplementary_Materials/
```

Detailed file inventory and research context are in [Research Summary](Documentation/Research_Summary.md). The unformatted manuscript draft and figure register are in [`Manuscript/`](Manuscript/).

## Requirements and reproduction outline

The scripts use MATLAB and Image Processing Toolbox functions including `fibermetric`, `adapthisteq`, `imbinarize`, `imread`, and image export functions. Exact versions are not specified. To reproduce the archived workflow, obtain authorized HRF images, annotations, and FOV masks; arrange files in the expected `Dataset/images`, `Dataset/manual1`, and `Dataset/mask` structure; adapt hard-coded project paths in a working copy; and satisfy the intermediate-file dependencies by following the numbered scripts in order. Compare generated values with the preserved STEP 72/76/78 tables. These instructions describe requirements inferred from the existing scripts and do not claim a fresh reproduction.

## Manuscript and publication status

Two separate manuscript files are preserved:

- [Original research manuscript draft](Manuscript/Retinal_Vessel_Segmentation_Research_Manuscript_Draft.docx) — retained as the original draft, including its unfilled author fields and figure placeholders.
- [Illustrated author-review manuscript draft](Manuscript/Retinal_Vessel_Segmentation_Research_Manuscript_Illustrated_Draft.docx) — includes the four existing figures in the corresponding manuscript locations and the supplied title-page details for Palwisha Mirani (Biomedical Engineer), Department of Biomedical Engineering, Mehran University of Engineering and Technology (MUET), Jamshoro, Pakistan. The corresponding-author email remains a placeholder.

The illustrated file is explicitly labeled **Working draft for author review — not yet journal formatted**. Neither file is a published paper or submission-ready manuscript. Figure source files and their mapping are documented in [`Manuscript/Figure_Register.md`](Manuscript/Figure_Register.md). The editorial items for completing the paper before journal submission are kept separately in the [Manuscript Submission Checklist](Documentation/Manuscript_Submission_Checklist.md). No STEP 88.1 verification record was found in the inspected archive/local files; no such record is claimed here.

## Citation and data-use notes

The HRF database is identified by its official source as CC BY 4.0; HRF-derived outputs are attributed in [Dataset Attribution](Documentation/Dataset_Attribution.md). This does not license the entire mixed repository. No blanket license is applied to this repository: original MATLAB code, manuscript text, plots, and third-party content have distinct authorship and rights questions. Confirm any additional third-party material and review attribution notices before redistribution. The manuscript references should also be verified before publication.
