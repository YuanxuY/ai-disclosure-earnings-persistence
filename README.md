# AI Disclosure in 10-K Filings and Earnings Persistence

**Yuanxu Yan** · Washington University in St. Louis · November 2026

Do firms that discuss artificial intelligence (AI) in their annual reports have more persistent earnings? This repository contains the paper and the code behind it. The code builds a measure of AI disclosure from the text of 118,262 10-K filings, checks the dictionary against the passages it matches, links the measure to Compustat, and estimates earnings-persistence regressions for 40,547 firm-years of 5,516 U.S. nonfinancial, nonutility firms over fiscal 2010–2024.

## Paper

- [Full paper](paper/Yuanxu_Yan_Writing_Sample.pdf), with all robustness tables and the appendix on the disclosure measure
- [Short version](paper/Yuanxu_Yan_Writing_Sample_Short.pdf) (7 pages)

The paper began as my research paper for ECON 6110 at Washington University in St. Louis.

## Main results

- In high-disclosure firm-years, the slope of next-year earnings on operating cash flow is 0.068 higher than in other firm-years (0.861 versus 0.793; p = 0.001). The accrual slope does not differ on average (0.030; p = 0.425).
- The cash-flow difference survives year- and industry-specific persistence slopes. It is smaller and less precise with firm fixed effects (0.054; p = 0.084) and when the abbreviation "AI" is counted in every filing (0.032; p = 0.116).
- The high-minus-other accrual difference fell by 0.242 in fiscal 2023–2024, after the release of ChatGPT (p = 0.008). The later period covers only two years.
- In a holdout drawn after the dictionary was fixed, all 40 randomly sampled counted occurrences refer to AI. In 15 of 20 filings that use the abbreviation "AI" without a core phrase, the abbreviation also refers to AI.
- The estimates describe how persistence varies with disclosure. They do not identify the effects of adopting AI.

## Repository contents

```
code.ipynb                              Full pipeline: text measure, panels, tables, Stata models, holdout check
10-K/fusion_output/
    run_own_models.do                   Stata script for the main tables (exported by code.ipynb)
    validation_passages.xlsx            First review of matched passages
    validation_passages_rechecked.xlsx  Recheck of that review
    blind_holdout_v1/                   Holdout review: blind workbook, sampling key, locked judgments
data/
    filing_review.csv                   Manual decisions on 106 filings
    sec_report_dates.csv                Filing and report dates from SEC EDGAR
paper/                                  Full and short versions of the paper
```

In the holdout review, the workbook shows only the passages. The group of each passage is stored separately in `blind_holdout_v1/private/key.json`, which is kept closed while the passages are judged. The key is included here, with the locked judgments, so that the holdout results can be checked.

## Data not included

Some inputs are licensed or too large for GitHub. Place them at these paths before running the notebook.

| Input | Source | Path |
| --- | --- | --- |
| Compustat North America Fundamentals Annual | WRDS (licensed) | `data/compustat_annual_raw.dta` |
| AI Intensity Dataset (Dong, Doukas, and Zhang, 2026) | Authors' release | `data/ai_disclosure_raw.csv` |
| 10-K filings, 2010–2025 | SEC EDGAR | `10-K/`, one ZIP archive per filing year, named by year (for example `2010.zip`) |

The analysis panels (`output/analysis_panel.dta` and `10-K/fusion_output/analysis_panel_own.dta`) contain Compustat data and are not included. To rebuild them from the inputs above, set `REBUILD_PROVIDER = True` in the settings cell and run the notebook from the start.

## Running the code

The author's environment used Python 3.13.9, NumPy 2.3.5, pandas 2.3.3, lxml 5.3.0, openpyxl 3.1.5, Jupyter, stata_setup 0.1.3, and Stata/MP 19. The regression cells need a licensed Stata installation.

1. Place the inputs listed above.
2. Start Jupyter in the repository root, or set the `PROJECT_ROOT` environment variable to it. Set `STATA_HOME` if Stata is not installed in `C:\Program Files\StataNow19`.
3. Open `code.ipynb` and run all cells in order in one kernel. The first pass reads every filing and can take several hours. Later runs reuse the cached counts in `10-K/ai_counts_output/`.

Once `analysis_panel_own.dta` exists, the main regressions can also be run in Stata alone. From the repository root:

```stata
do "10-K/fusion_output/run_own_models.do"
```

The script writes `run_own_models.log` and `Table_5_stata.csv` to `10-K/fusion_output/`.

The last cells of the notebook check the holdout review. They compare the saved workbook in `blind_holdout_v1/` with the locked judgments and report exact 95% confidence intervals. Keep `FINALIZE = False`, because the review is complete.

## Where each table comes from

The notebook and the Stata script keep the table numbers of the ECON 6110 version of the paper, so some of their labels differ from the numbers in the paper. Cell numbers are the notebook's execution counts. The Stata script contains cells [23]–[29] and [34]–[35].

| Full paper | Label in the notebook and script | Cells |
| --- | --- | --- |
| Table 1. Sample construction | Table 1 | [18], [23] |
| Table 2. Descriptive statistics | Table 3 | [18], [23] |
| Table 3. Main results, columns 1–2 | Table 4 | [24] |
| Table 3. Main results, column 3 | Period comparison (Section 6.4) | [29] |
| Table 4. Sensitivity, Panel A columns 1–3 and 6, and Panel B | Table 5 | [25] |
| Table 4. Sensitivity, Panel A columns 4–5 | Alternative slopes (Section 6.2) | [27] |
| Table 5. Disclosure intensity, columns 1–3 | Table 6 | [26] |
| Table 5. Disclosure intensity, columns 4–5 | Alternative scales (Section 6.3) | [28] |
| Table A1. Disclosure by fiscal year | Table 2 | [18], [23] |
| Table A2. Dictionary | Section 4.1 | [19] |
| Table A3. Validation | Sections 4.2–4.3 | [20]–[21] |
| Holdout, Section 3.3 | Appendix B | [38]–[45] |
| Table A4. Comparison with the released measure | Section 7 | [30]–[33] |

Table 1 of the short version corresponds to Table 3 of the full paper. Figures 1 and 2 plot values reported in Table A1 and in Tables 3 and 4.

## Citation

Yan, Yuanxu. 2026. "AI Disclosure in 10-K Filings and Earnings Persistence." Working paper, Washington University in St. Louis.
