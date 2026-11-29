* Run this file directly, or pass an alternative output folder as the first argument.
version 19.0
args folder
if `"`folder'"' == "" local folder `"10-K/fusion_output"'
global own_out `"`folder'"'
global own_panel "$own_out/analysis_panel_own.dta"
confirm file "$own_panel"

* Replication: Setup
version 19.0
set more off
set linesize 120
set varabbrev off
global own_ctrl size loss rd_w rd_miss
global own_fe absorb(fyear industry2) vce(cluster firm_id)
capture log close own_models
log using "$own_out/run_own_models.log", name(own_models) text replace

* Table 1. Sample selection
use "$own_panel", clear
tabstat sample_prelim sample_timing sample_unshared sample_eligible sample_no_floor ///
    sample_main main_firm, statistics(sum) columns(statistics) format(%12.0fc)

* Table 2. AI disclosure by fiscal year
keep if sample_main == 1
generate double high_ai_pct = 100 * high_ai
generate double any_ai_pct = 100 * (ai_core_raw > 0) if !missing(ai_core_raw)
table fyear, nototals statistic(frequency) statistic(total high_ai) ///
    statistic(max p80_core) statistic(mean high_ai_pct) statistic(mean any_ai_pct)
count if any_ai_pct == 100
display "Firm-years with a core AI mention (%): " %5.2f (100 * r(N) / _N)

* Table 3. Descriptive statistics
tabstat earn_next_w cfo_w acc_w size loss rd_w rd_miss ai_core high_ai, ///
    statistics(n mean sd p25 p50 p75) columns(statistics)
summarize ai_core, detail

* Replication: Table 4
use "$own_panel", clear

* Column 1. Baseline persistence
areg earn_next_w cfo_w acc_w $own_ctrl if sample_main == 1, $own_fe
local baseline_r2 = e(r2)
lincom cfo_w - acc_w

* Column 2. High-AI interactions
areg earn_next_w cfo_w acc_w high_ai cfo_ai acc_ai $own_ctrl if sample_main == 1, $own_fe
display "Change in R-squared: " %8.5f (e(r2) - `baseline_r2')
test cfo_ai acc_ai
lincom cfo_ai - acc_ai

* Cash-flow minus accrual persistence in each group
lincom cfo_w - acc_w
lincom cfo_w + cfo_ai - acc_w - acc_ai

* Individual slopes in the high-AI group
lincom cfo_w + cfo_ai
lincom acc_w + acc_ai

* Fitted group difference at the sample means and medians
quietly summarize cfo_w if e(sample), detail
local cfo_mean = r(mean)
local cfo_median = r(p50)
quietly summarize acc_w if e(sample), detail
local acc_mean = r(mean)
local acc_median = r(p50)
lincom high_ai + (`cfo_mean') * cfo_ai + (`acc_mean') * acc_ai
lincom high_ai + (`cfo_median') * cfo_ai + (`acc_median') * acc_ai

* Replication: Table 5
use "$own_panel", clear
xtset firm_id fyear
local specs Benchmark No_floor Broad_AI Reported_RD All_industries Core_phrases Standalone_AI Firm_year_FE
tempname handle
tempfile rows
postfile `handle' double(CFO_main CFO_main_SE CFO_main_p ACC_main ACC_main_SE ACC_main_p ///
    High_AI_main High_AI_main_SE High_AI_main_p CFO_interaction CFO_SE CFO_p ACC_interaction ACC_SE ACC_p ///
    Joint_p Change_in_gap Gap_SE Gap_p Other_gap Other_gap_p High_AI_gap High_AI_gap_p ///
    Model_F R2 R2_within Firm_years Firms Fiscal_year_FE Industry_FE Firm_FE) ///
    using "`rows'", replace

foreach spec of local specs {
    local sample sample_main
    local suffix ""
    local controls size loss rd_w rd_miss
    if "`spec'" == "No_floor"       local sample sample_no_floor
    if "`spec'" == "All_industries" local sample sample_all_industries
    if "`spec'" == "Reported_RD" {
        local sample sample_rd_reported
        local controls size loss rd_w
    }
    if "`spec'" == "Broad_AI"      local suffix _all
    if "`spec'" == "Core_phrases"  local suffix _phr
    if "`spec'" == "Standalone_AI" local suffix _abbr
    local terms cfo_w acc_w high_ai`suffix' cfo_ai`suffix' acc_ai`suffix'
    local rhs `terms' `controls'
    local cfo cfo_ai`suffix'
    local acc acc_ai`suffix'
    local firm_fe = ("`spec'" == "Firm_year_FE")

    display "Table 5: `spec'"
    if `firm_fe' {
        xtreg earn_next_w `rhs' i.fyear if `sample' == 1, fe vce(cluster firm_id)
        local r2 .
        local within_r2 = e(r2_w)
    }
    else {
        areg earn_next_w `rhs' if `sample' == 1, absorb(fyear industry2) vce(cluster firm_id)
        local r2 = e(r2)
        local within_r2 .
    }

    local coefficients ""
    foreach v of local terms {
        local p = 2 * ttail(e(df_r), abs(_b[`v'] / _se[`v']))
        local coefficients `coefficients' (_b[`v']) (_se[`v']) (`p')
    }

    quietly test `cfo' `acc'
    local joint_p = r(p)
    quietly lincom `cfo' - `acc'
    local gap = r(estimate)
    local gap_se = r(se)
    local gap_p = r(p)
    quietly lincom cfo_w - acc_w
    local other_gap = r(estimate)
    local other_p = r(p)
    quietly lincom cfo_w + `cfo' - acc_w - `acc'
    post `handle' `coefficients' (`joint_p') (`gap') (`gap_se') (`gap_p') ///
        (`other_gap') (`other_p') (r(estimate)) (r(p)) (e(F)) ///
        (`r2') (`within_r2') (e(N)) (e(N_clust)) (1) (1 - `firm_fe') (`firm_fe')
}
postclose `handle'

preserve
use "`rows'", clear
xpose, clear varname promote
rename _varname statistic
rename (v1 v2 v3 v4 v5 v6 v7 v8) (`specs')
order statistic
export delimited using "$own_out/Table_5_stata.csv", replace
local counts inlist(statistic, "Firm_years", "Firms", "Fiscal_year_FE", "Industry_FE", "Firm_FE")
format `specs' %12.4f
list if !`counts', noobs separator(0) abbreviate(15)
format `specs' %12.0fc
list if `counts', noobs separator(0) abbreviate(15)
restore

* Replication: Table 6
use "$own_panel", clear
keep if sample_main == 1
generate double cfo_int = cfo_w * ai_core
generate double acc_int = acc_w * ai_core
local intensity cfo_w acc_w ai_core cfo_int acc_int

* Column 1. Continuous intensity
areg earn_next_w `intensity' $own_ctrl, $own_fe
test cfo_int acc_int
lincom cfo_int - acc_int

* Column 2. Any mention and continuous intensity
generate byte any_ai = ai_core_raw > 0 if !missing(ai_core_raw)
generate double cfo_any = cfo_w * any_ai
generate double acc_any = acc_w * any_ai
areg earn_next_w `intensity' any_ai cfo_any acc_any $own_ctrl, $own_fe
test cfo_any acc_any
test cfo_int acc_int

* Column 3. Positive-intensity terciles, with zero disclosure as the base
xtile ai_group = ai_core_raw if ai_core_raw > 0 & !missing(ai_core_raw), nquantiles(3)
replace ai_group = 0 if ai_core_raw == 0
areg earn_next_w ib0.ai_group##c.cfo_w ib0.ai_group##c.acc_w $own_ctrl, $own_fe
lincom 3.ai_group#c.cfo_w - 1.ai_group#c.cfo_w
quietly summarize fyear, meanonly
generate byte recent = inrange(fyear, r(max) - 2, r(max))
tabulate ai_group recent, row

* Columns 4 and 5. Fiscal years through 2018 and from 2019 onward
foreach period in early late {
    local years "fyear <= 2018"
    if "`period'" == "late" local years "fyear >= 2019"
    quietly count if `years'
    if r(N) > 0 {
        display "`years'"
        areg earn_next_w `intensity' $own_ctrl if `years', $own_fe
        test cfo_int acc_int
    }
}

* Replication: Alternative slopes
use "$own_panel", clear
keep if sample_main == 1
generate double cfo_int = cfo_w * ai_core
generate double acc_int = acc_w * ai_core
generate byte business_services = industry2 == 73
generate double ai_sq = ai_core^2
generate double cfo_sq = cfo_w * ai_sq
generate double acc_sq = acc_w * ai_sq
xtile ai_group = ai_core_raw if ai_core_raw > 0 & !missing(ai_core_raw), nquantiles(3)
replace ai_group = 0 if ai_core_raw == 0

local years i.fyear#c.cfo_w i.fyear#c.acc_w
local industries i.industry2#c.cfo_w i.industry2#c.acc_w
foreach spec in services loss rd_size squared year year_industry {
    if "`spec'" == "services" local extra c.cfo_w#c.business_services c.acc_w#c.business_services
    if "`spec'" == "loss" local extra c.cfo_w#c.loss c.acc_w#c.loss
    if "`spec'" == "rd_size" local extra c.cfo_w#c.rd_w c.acc_w#c.rd_w c.cfo_w#c.size c.acc_w#c.size
    if "`spec'" == "squared" local extra ai_sq cfo_sq acc_sq
    if "`spec'" == "year" local extra `years'
    if "`spec'" == "year_industry" local extra `years' `industries'

    display "Continuous intensity: `spec'"
    quietly areg earn_next_w cfo_w acc_w ai_core cfo_int acc_int `extra' $own_ctrl, $own_fe
    lincom cfo_int
    lincom acc_int
    test cfo_int acc_int
    lincom cfo_int - acc_int
    if "`spec'" == "squared" {
        lincom cfo_sq
        test cfo_sq acc_sq
    }

    if inlist("`spec'", "year", "year_industry") {
        display "High AI: `spec'"
        quietly areg earn_next_w cfo_w acc_w high_ai cfo_ai acc_ai `extra' $own_ctrl, $own_fe
        display "R-squared = " %6.4f e(r2) "   Model F = " %9.2f e(F)
        lincom cfo_w
        lincom acc_w
        lincom high_ai
        lincom cfo_ai
        lincom acc_ai
        test cfo_ai acc_ai
        lincom cfo_ai - acc_ai

        display "Heavy versus light disclosure: `spec'"
        quietly areg earn_next_w ib0.ai_group##c.cfo_w ib0.ai_group##c.acc_w `extra' $own_ctrl, $own_fe
        lincom 3.ai_group#c.cfo_w - 1.ai_group#c.cfo_w
    }
}

* Replication: Alternative scales
use "$own_panel", clear
keep if sample_main == 1
generate double log_count = ln(1 + n_core)

foreach x in log_count ai_core_raw {
    display "Measure: `x'"
    areg earn_next_w c.`x'##(c.cfo_w c.acc_w) $own_ctrl, $own_fe
    test c.`x'#c.cfo_w c.`x'#c.acc_w
}

* Replication: Period comparison
use "$own_panel", clear
keep if sample_main == 1
generate byte post = fyear >= 2023
table post, statistic(frequency) statistic(total high_ai) statistic(min fyear) statistic(max fyear)

local main cfo_w acc_w high_ai cfo_ai acc_ai
foreach x of local main {
    generate double `x'_post = `x' * post
}
areg earn_next_w `main' cfo_w_post acc_w_post high_ai_post cfo_ai_post acc_ai_post $own_ctrl, $own_fe
test cfo_ai_post acc_ai_post
lincom cfo_ai + cfo_ai_post
lincom acc_ai + acc_ai_post
lincom cfo_ai_post - acc_ai_post

* Replication: Diagnostics
use "$own_panel", clear
xtset firm_id fyear
local x cfo_w acc_w high_ai cfo_ai acc_ai $own_ctrl
capture estimates drop clustered
capture estimates drop conventional

quietly regress earn_next_w `x' i.fyear i.industry2 if sample_main, vce(cluster firm_id)
estimates store clustered
generate byte fit_sample = e(sample)
predict double residual if fit_sample, residuals
estat vif
display "Firm-clustered joint test"
test cfo_ai acc_ai

quietly regress earn_next_w `x' i.fyear i.industry2 if fit_sample
estimates store conventional
lincom cfo_ai
lincom acc_ai
display "Conventional joint test"
test cfo_ai acc_ai
estimates table conventional clustered, keep(cfo_ai acc_ai) b(%9.4f) se(%9.4f) t(%9.2f) stats(N) ///
    title("Standard errors: conventional (left) and firm-clustered (right)")

* Do squared residuals vary with the substantive regressors, conditional on the fixed effects?
generate double residual_sq = residual^2 if fit_sample
quietly regress residual_sq `x' i.fyear i.industry2 if fit_sample, vce(cluster firm_id)
test `x'

* A one-year lag is missing across gaps in a firm's fiscal years.
regress residual L.residual if fit_sample, vce(cluster firm_id)

* Replication: Close log
capture log close own_models
