/*==============================================================================
  Replication do-file
  "Natal Versus Affinal Intergenerational Conflict and Married Women's
   Depressive Symptoms in South Korea: The Moderating Role of Marital Quality"

  Reproduces Tables 1-5, Figure 1, and the supplementary statistics in the text.
  Data: KLoWF Waves 1-8, individual long file (see README for access).
  Stata 15+. Set the path global below, then run.
==============================================================================*/

clear all
set more off
set maxvar 12000
version 15

global root    "/path/to/project"      // <-- set to your project folder
global datadir "$root/data"
global outdir  "$root/output"
capture mkdir "$outdir"

capture log close
log using "$outdir/replication.log", replace text

use "$datadir/klowf_01_08_p_L.dta", clear
gen wave = Pwave
rename OPID pid
xtset pid wave

*--- CES-D (0-30; items E,H reverse-scored; complete cases only) --------------
foreach v in P28SS02A P28SS02B P28SS02C P28SS02D P28SS02F P28SS02G P28SS02I P28SS02J {
    gen `v'_r = 4 - `v' if inrange(`v',1,4)
}
foreach v in P28SS02E P28SS02H {
    gen `v'_r = `v' - 1 if inrange(`v',1,4)
}
egen cesd_score = rowtotal(P28SS02A_r P28SS02B_r P28SS02C_r P28SS02D_r ///
                           P28SS02E_r P28SS02F_r P28SS02G_r P28SS02H_r ///
                           P28SS02I_r P28SS02J_r), missing
egen cesd_n = rownonmiss(P28SS02A_r P28SS02B_r P28SS02C_r P28SS02D_r ///
                         P28SS02E_r P28SS02F_r P28SS02G_r P28SS02H_r ///
                         P28SS02I_r P28SS02J_r)
replace cesd_score = . if cesd_n < 10

*--- Conflict items: recode 5-x so 1=none ... 4=frequent (natal P22; affinal P23)
foreach v in P22SC01 P22SC02 P22SC03 P22SC04 P22SC05 P22SC06 P22SC07 P22SC08 ///
             P23SC01 P23SC02 P23SC03 P23SC04 P23SC05 P23SC06 P23SC07 P23SC08 {
    gen `v'_c = 5 - `v' if inrange(`v',1,4)
}
*--- Core-4 index: economic(01), husband(02), relatives(04), lifestyle(08) ----
egen natal_core   = rowmean(P22SC01_c P22SC02_c P22SC04_c P22SC08_c)
egen natal_core_n = rownonmiss(P22SC01_c P22SC02_c P22SC04_c P22SC08_c)
replace natal_core = . if natal_core_n < 3
egen affinal_core   = rowmean(P23SC01_c P23SC02_c P23SC04_c P23SC08_c)
egen affinal_core_n = rownonmiss(P23SC01_c P23SC02_c P23SC04_c P23SC08_c)
replace affinal_core = . if affinal_core_n < 3

*--- Marital quality: 4-item mean, fixed at baseline (first-observed) ----------
gen th1 = 5 - P07TH01  if inrange(P07TH01,1,4)
gen th2 = 5 - P07TH02  if inrange(P07TH02,1,4)
gen th3 = 5 - P07TH03  if inrange(P07TH03,1,4)
gen th4 = 5 - P07TH04A if inrange(P07TH04A,1,4)
egen mq4 = rowmean(th1 th2 th3 th4)
bysort pid (wave): gen _c = sum(!missing(mq4))
gen _f = mq4 if _c==1 & !missing(mq4)
bysort pid (wave): egen mq4_bl = max(_f)
drop _c _f

*--- Controls -----------------------------------------------------------------
gen mar_spouse = (P07ML02==1) if inrange(P07ML02,1,4)
gen employed = inrange(PP99RA,1,5)
replace employed = 0 if PP99RA==. | PP99RA<0
gen hh_income = HH03TI03 if HH03TI03>0
gen ln_hh_income = ln(hh_income)
gen income_miss = (ln_hh_income==.)
replace ln_hh_income = 0 if income_miss==1
gen n_pre = P18CN02 if P18CN02>=0
replace n_pre = 0 if missing(n_pre)
gen n_sch = P19CN09 if P19CN09>=0
replace n_sch = 0 if missing(n_sch)
gen n_children = n_pre + n_sch
gen has_pre = (n_pre>=1) if n_pre!=.
gen cores_natal   = (P22LT03==1) if inrange(P22LT03,1,4)
gen cores_affinal = (P23LT04==1) if inrange(P23LT04,1,4)
gen age = P99AG if inrange(P99AG,15,90)
bysort pid (wave): gen _ac = sum(!missing(age))
gen _af = age if _ac==1 & !missing(age)
bysort pid (wave): egen age_bl = max(_af)
drop _ac _af

*--- Analytic sample + centered marital quality -------------------------------
gen insample = (mar_spouse==1)
gen analytic = (insample & cesd_score!=. & affinal_core!=. & natal_core!=.)
quietly summarize mq4_bl if analytic
gen mq4_blc = mq4_bl - r(mean)

global X  employed ln_hh_income income_miss n_children has_pre
global cl vce(cluster pid)
xtset pid wave

*==================== TABLE 1. Descriptive statistics ====================
tabstat cesd_score affinal_core natal_core mq4_bl employed ln_hh_income ///
        n_children has_pre cores_affinal cores_natal if analytic, ///
        stat(mean sd min max) col(stat) format(%9.2f)
count if analytic
preserve
    keep if analytic
    bysort pid: keep if _n==1
    count
restore

*==================== TABLE 2. Main fixed-effects models ====================
xtreg cesd_score affinal_core natal_core i.wave if analytic, fe $cl
estimates store T2_m1
xtreg cesd_score affinal_core natal_core $X cores_affinal cores_natal ///
      i.wave if analytic, fe $cl
estimates store T2_m2

*==================== TABLE 3. Domain-specific associations ====================
* 01 Economic 02 Husband 03 Marriage/dating 04 Relatives
* 05 Child education 06 Childbearing 07 Work 08 Lifestyle
foreach k in 01 02 03 04 05 06 07 08 {
    xtreg cesd_score P23SC`k'_c P22SC`k'_c $X i.wave if analytic, fe $cl
    estimates store T3_`k'
}

*==================== TABLE 4. Marital quality as a moderator ====================
xtreg cesd_score c.affinal_core##c.mq4_blc c.natal_core##c.mq4_blc ///
      $X i.wave if analytic, fe $cl
estimates store T4

*==================== FIGURE 1. In-law conflict x marital quality ====================
quietly xtreg cesd_score c.affinal_core##c.mq4_blc c.natal_core##c.mq4_blc ///
      $X i.wave if analytic, fe $cl
quietly summarize mq4_blc if e(sample)
local sdlo = -1*r(sd)
local sdhi =  1*r(sd)
lincom _b[affinal_core] + (`sdlo')*_b[c.affinal_core#c.mq4_blc]
scalar s_alo = r(estimate)
lincom _b[affinal_core] + (`sdhi')*_b[c.affinal_core#c.mq4_blc]
scalar s_ahi = r(estimate)
quietly summarize cesd_score if e(sample)
scalar ybar = r(mean)
quietly summarize affinal_core if e(sample)
scalar cbar = r(mean)
preserve
    clear
    set obs 31
    gen conflict = 1 + (_n-1)*(3/30)
    gen lowMQ  = ybar + s_alo*(conflict - cbar)
    gen highMQ = ybar + s_ahi*(conflict - cbar)
    quietly summarize lowMQ
    local ylo = floor(r(min))
    quietly summarize highMQ
    local yhi = ceil(r(max))
    twoway (line lowMQ  conflict, lcolor(black) lpattern(solid) lwidth(medthick)) ///
           (line highMQ conflict, lcolor(gs9)   lpattern(dash)  lwidth(medthick)), ///
        xtitle("In-law (affinal) conflict (1 = none ... 4 = frequent)", size(small)) ///
        ytitle("Predicted CES-D", size(small)) ///
        yscale(range(`ylo' `yhi')) ylabel(`ylo'(1)`yhi', grid glcolor(gs14) angle(0)) ///
        xlabel(1(1)4) ///
        legend(order(1 "Low marital quality (-1 SD)" 2 "High marital quality (+1 SD)") ///
               ring(0) pos(11) cols(1) size(small) region(lcolor(gs10) fcolor(white))) ///
        graphregion(color(white)) plotregion(lcolor(gs10))
    graph export "$outdir/figure1.png", replace width(1800)
    graph export "$outdir/figure1.pdf", replace
restore

*==================== TABLE 5. Domain-specific moderation ====================
foreach k in 01 02 03 04 05 06 07 08 {
    xtreg cesd_score c.P23SC`k'_c##c.mq4_blc c.P22SC`k'_c##c.mq4_blc ///
          $X i.wave if analytic, fe $cl
    estimates store T5_`k'
}

*==================== Supplementary statistics (cited in text) ====================
* (a) Reliabilities: CES-D (10 items) and marital quality (4 items)
alpha P28SS02A_r P28SS02B_r P28SS02C_r P28SS02D_r P28SS02E_r ///
      P28SS02F_r P28SS02G_r P28SS02H_r P28SS02I_r P28SS02J_r if analytic
alpha th1 th2 th3 th4 if analytic

* (b) Sample-construction waterfall (Waves 4-8)
capture program drop _stage
program define _stage
    args label cond
    quietly count if `cond'
    local pw = r(N)
    preserve
        quietly keep if `cond'
        bysort pid: gen byte _ff = (_n==1)
        quietly count if _ff==1
        local np = r(N)
    restore
    display "`label': person-waves = `pw' | women = `np'"
end
_stage "S0 Waves 4-8"                  "inrange(wave,4,8)"
_stage "S1 + married with spouse"      "inrange(wave,4,8) & insample"
_stage "S2 + CES-D observed"           "inrange(wave,4,8) & insample & cesd_score!=."
_stage "S3 + in-law conflict observed" "inrange(wave,4,8) & insample & cesd_score!=. & affinal_core!=."
_stage "S4 analytic sample"            "analytic"

* (c) Test that the two moderation effects are equal
quietly xtreg cesd_score c.affinal_core##c.mq4_blc c.natal_core##c.mq4_blc ///
      $X i.wave if analytic, fe $cl
test c.affinal_core#c.mq4_blc = c.natal_core#c.mq4_blc

* (d) In-law vs natal conflict correlation (overall, then within-person)
pwcorr affinal_core natal_core if analytic, sig
preserve
    keep if analytic
    foreach v in affinal_core natal_core {
        bysort pid: egen _m_`v' = mean(`v')
        gen _w_`v' = `v' - _m_`v'
    }
    pwcorr _w_affinal_core _w_natal_core, sig
restore

* (e) Baseline age and age-group x conflict interaction
preserve
    keep if analytic
    bysort pid: keep if _n==1
    tabstat age_bl, stat(n mean sd min p50 max) col(stat) format(%9.1f)
restore
quietly summarize age_bl if analytic, detail
gen age_old = (age_bl >= r(p50)) if age_bl!=.
xtreg cesd_score c.affinal_core##i.age_old c.natal_core##i.age_old ///
      $X i.wave if analytic, fe $cl
testparm 1.age_old#c.affinal_core
testparm 1.age_old#c.natal_core

*==================== Optional formatted export (needs -estout-) ====================
capture which esttab
if _rc==0 {
    esttab T2_m1 T2_m2 using "$outdir/table2.rtf", replace b(3) se(3) ///
        star(* 0.05 ** 0.01 *** 0.001) mtitles("Model 1" "Model 2")
    esttab T3_01 T3_02 T3_03 T3_04 T3_05 T3_06 T3_07 T3_08 ///
        using "$outdir/table3.rtf", replace b(3) se(3) star(* 0.05 ** 0.01 *** 0.001) ///
        mtitles("Econ" "Husb" "Marr" "Rela" "ChEdu" "ChBir" "Work" "Life")
    esttab T4 using "$outdir/table4.rtf", replace b(3) se(3) star(* 0.05 ** 0.01 *** 0.001)
    esttab T5_01 T5_02 T5_03 T5_04 T5_05 T5_06 T5_07 T5_08 ///
        using "$outdir/table5.rtf", replace b(3) se(3) star(* 0.05 ** 0.01 *** 0.001) ///
        mtitles("Econ" "Husb" "Marr" "Rela" "ChEdu" "ChBir" "Work" "Life")
}

capture log close
