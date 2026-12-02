# Dataset Attribution and Third-Party Materials

## HRF database

This research uses images, vessel reference segmentations, and field-of-view (FOV) masks from the healthy subset of the High-Resolution Fundus (HRF) Image Database. The HRF site states that the database is released under the Creative Commons Attribution 4.0 International license (CC BY 4.0). The database is not owned by this project author.

**Dataset source:** [High-Resolution Fundus (HRF) Image Database](https://www5.informatik.uni-erlangen.de/research/data/fundus-images/)

**Recommended dataset citation:**

Budai, A., Bock, R., Maier, A., Hornegger, J., & Michelson, G. (2013). Robust vessel segmentation in fundus images. *International Journal of Biomedical Imaging*, 2013, Article ID 154860. https://doi.org/10.1155/2013/154860

**License:** [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/). Follow the license terms, including appropriate attribution, a link to the license, and an indication of changes. The license does not imply endorsement by the dataset creators or institution. Review the license and any other applicable rights for the intended use.

## Attribution for included dataset-derived outputs

The files below are derived from HRF images, annotations, and/or FOV masks. The original data are not included in this repository. Attribution and change notices are provided here rather than burned into the existing image files; the image pixels and figure files have not been changed for this attribution update.

### Segmentation and error-analysis images

Every PNG in `Results/Segmentation_Results/` and `Results/Error_Analysis/` is an HRF-derived visual output. These include representative fundus-image panels, predicted segmentation masks, segmentation comparisons, error maps, and difference maps. Specific case identifiers are present in filenames, including `03_h`, `08_h`, and `15_h`.

**Attribution and modification notice:** “Contains or is derived from material in the High-Resolution Fundus (HRF) Image Database by Budai et al., licensed under CC BY 4.0. This project generated segmentation, comparison, or error-analysis visualizations from the source image and corresponding annotations/FOV masks. Changes: derived visualization and, where applicable, segmentation/error overlay; original HRF data are not redistributed here.”

### Aggregate and presentation figures

The following figures summarize measurements or combine existing case visuals. The aggregate metric charts and Dice distributions derive from measurements produced on HRF cases; the representative comparison includes HRF-derived case panels.

- `Results/Figures/STEP75_Dice_Score_Distribution.png`
- `Results/Figures/STEP75_Overall_Performance_Summary.png`
- `Results/Figures/STEP76_Confidence_Interval_Plot.png`
- `Results/Figures/STEP78_Dice_Score_Distribution.png`
- `Results/Figures/STEP78_Overall_Performance_Metrics.png`
- `Results/Figures/STEP78_Representative_Image_Comparison.png`

**Attribution and modification notice:** “Performance values and, for representative panels, source image material are based on the HRF Image Database by Budai et al., licensed under CC BY 4.0. This project created the plots/compilation from its analysis outputs; the representative figure rearranges existing comparison panels. No original data pixels were modified for this documentation update. HRF-derived source material remains attributed to its source.”

The four manuscript figures use existing files registered in [`../Manuscript/Figure_Register.md`](../Manuscript/Figure_Register.md). Figures 1, 2, and 4 are aggregate visualizations; Figure 3 includes representative HRF-derived case panels. The illustrated manuscript embeds copies of those four existing figures; no figure was regenerated or changed as part of this attribution update.

## Scope of project licensing

The HRF database and its source material remain subject to their own CC BY 4.0 license and are not owned by this project author. This notice does not apply an MIT license or other project license to HRF data, dataset-derived figures, manuscript content, or any third-party material. The repository's original MATLAB code and other authored content require a separate, clearly scoped license decision. Third-party article text, trademarks, software, and any material whose authorship or rights are unclear require separate review before reuse.

## Raw data distribution

Raw HRF images, vessel annotations, and FOV masks are not included. Users should obtain the data from the official HRF source, cite the dataset paper, and follow the CC BY 4.0 terms. This repository's results do not imply endorsement by the HRF contributors or their institution.
