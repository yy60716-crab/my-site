* ====================================================================
* PSM 第四關：Stata 實作
* 資料：psm_farm.dta（教學用假設資料），真正效果＝化肥每公頃 -50
* 註解裡的數字：用 Stata 16 跑出來的結果
* ====================================================================

clear all
set more off
capture log close

global work "C:\你的資料夾"    // 改成你的資料夾：log 和圖存在這裡

log using "$work/psm_lesson4.log", replace text

* ====================================================================
* 讀資料
* ====================================================================
use "https://yy60716-crab.github.io/my-site/data/psm_farm.dta", clear
des
sum                     // 1,000 戶
tab apply               // 沒申請 670、有申請 330
tabstat area age training fert2019, by(apply) statistics(mean)
* 有申請 vs 沒申請：area 1.15 vs 1.55、age 57.4 vs 61.4、training .59 vs .35、fert2019 400.3 vs 482.3

* ====================================================================
* 不配對，直接比
* ====================================================================
regress fert2022 apply          // -136.8

* ====================================================================
* ① 估傾向分數
* ====================================================================
logit apply area age training   // area -0.79、age -0.03、training +1.02
predict ps, pr
sum ps if apply == 1            // 平均 .418，最高 .815
sum ps if apply == 0            // 平均 .287，最高 .685

* ====================================================================
* ③⑤ 配對＋ATT
* ====================================================================
teffects psmatch (fert2022) (apply area age training), atet   // ATET -81.6（SE 5.2）

* ====================================================================
* ④ 平衡檢定
* ====================================================================
tebalance summarize             // 配對後 std diff：area -.089、age -.025、training -.087

* ====================================================================
* ② 共同支撐圖
* ====================================================================
teffects overlap, ptlevel(1)    // Stata 18 以後改名 teoverlap
graph export "$work/overlap.png", replace

* ====================================================================
* ⑥ PSM＋DiD
* ====================================================================
gen double dfert = fert2022 - fert2019
label var dfert "化肥用量變化（2022-2019）"
regress dfert apply                                       // -54.9
teffects psmatch (dfert) (apply area age training), atet  // ATET -49.8（SE 1.8）

* ====================================================================
* 加碼：psmatch2（1 對 1、不放回、caliper 0.05）
* ====================================================================
capture which psmatch2
if _rc ssc install psmatch2
set seed 20261216
gen double u = runiform()
sort u
psmatch2 apply area age training, outcome(fert2022 dfert) logit ///
    neighbor(1) noreplacement caliper(0.05) common    // ATT -76.5、-51.0；47 戶沒配到
pstest area age training, both   // 配對後 %bias：area -3.7、age 11.4（超過 10%）、training -3.6
psgraph
graph export "$work/psgraph.png", replace

* ====================================================================
* 加碼：每戶配 3 個、算 ATE
* ====================================================================
teffects psmatch (fert2022) (apply area age training), nneighbor(3)   // ATE -78.2（SE 4.7）

log close
