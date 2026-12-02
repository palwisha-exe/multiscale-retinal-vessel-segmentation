# Research Summary

## Project

**Multiscale FiberMetric-Based Retinal Vessel Segmentation** investigates a classical MATLAB image-processing pipeline for enhancing and segmenting vessels in color fundus images. The supplied manuscript draft describes green-channel extraction, CLAHE contrast enhancement, image inversion, multiscale Hessian-based FiberMetric filtering, response normalization, and thresholding within the retinal field of view.

## Dataset and study design

The manuscript identifies the dataset as the High-Resolution Fundus (HRF) database. The final STEP 72 script processes the `01_h`–`15_h` image names and corresponding manual annotations and FOV masks. The source archive also contains `g` and `dr` image filename groups, but the reported STEP 72 table contains only the 15 `h` cases. Dataset provenance is described as stated in the draft, not independently authenticated here. Five scale configurations were reported as compared on 14 images (`02_h`–`15_h`), followed by nine candidate thresholds on the same 14 images. The final reported metrics include all 15 images, so 14 images overlap with formal parameter optimization. This is an internal evaluation, not an independent test-set assessment.

## Selected settings and results

The STEP 72 script directly sets FiberMetric scales `4:2:44` (21 values) and threshold 0.915; the manuscript reports the same settings. The manuscript reports `4:2:44` as the highest-Dice configuration among five tested and 0.915 as the highest-Dice threshold among nine candidates. Its mean Dice on the threshold-optimization subset was 0.76035 ± 0.031353; the reported difference from threshold 0.910 was 0.00004, with no paired significance test.

The final STEP 72 per-image CSV, STEP 76 descriptive statistics, and STEP 78 table agree on these 15-image mean ± SD results:

| Metric | Mean ± SD |
|---|---:|
| Dice | 0.75871 ± 0.03087 |
| Sensitivity | 0.75150 ± 0.04139 |
| Specificity | 0.97129 ± 0.01023 |
| Precision | 0.76982 ± 0.05795 |
| Accuracy | 0.94719 ± 0.00951 |

Specificity is higher than sensitivity in these results. Accuracy should be interpreted alongside vessel-focused overlap and detection metrics because foreground and background pixel counts differ substantially.

## Portfolio contents and state

The repository preserves the 1,959-line combined MATLAB workflow and 35 individual MATLAB scripts; selected final performance tables; overview, representative segmentation, and error-analysis figures; and the manuscript draft. STEP 78.1–78.6 is documented in the original presentation script and supporting documentation. The repository contains three STEP 78 publication figures and its performance table.

## Research and technical contribution represented

The code and outputs document hands-on MATLAB work in medical image processing: green-channel preprocessing, CLAHE, FOV masking, multiscale `fibermetric` response generation, threshold-based binary segmentation, and export of per-image predictions. The analysis scripts cover scale/threshold comparisons, validation analyses, pixel confusion counts, Dice/sensitivity/specificity/precision/accuracy calculations, error maps, representative-case comparisons, and descriptive/statistical summaries. This description identifies work visible in the repository; it does not assign individual authorship or claim algorithmic novelty beyond the evidence in the draft and code.

The manuscript references four figures: the STEP 75 Dice distribution, STEP 78 combined performance, STEP 78 representative comparison, and STEP 76 confidence-interval plot. The original manuscript DOCX retains figure placeholders; the separate illustrated author-review DOCX embeds the four existing images. Their source files and mappings are listed in `Manuscript/Figure_Register.md`. The STEP 78 script generates only the three STEP 78 figures; the STEP 75 and STEP 76 figures predate that presentation workflow. The four-file manuscript mapping does not constitute a STEP 88.1 verification record.

## Limitations and sharing

The 15-image evaluation overlaps with parameter optimization and is not an independent test. The results cover only healthy images, and no direct same-protocol baseline comparison is documented. Dataset redistribution permissions are not present in the supplied materials, so raw images and annotations are excluded. MATLAB release/toolbox versions and a complete execution environment are undocumented. The manuscript is an unformatted author-review draft with placeholders and requires author and journal review before submission.

No STEP 88.1 verification record was found in the supplied project archive or the inspected local project/download search. STEP 79.1 and STEP 79.2 caption text was recovered from the preserved STEP 78 script and is included under `Results/Research_Presentation/Captions/`; the corresponding separately generated caption text file was absent from the archive.
