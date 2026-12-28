* ====================================================================
* IV 第四關：Stata 實作（Stata 16）
* 資料：Wooldridge 的 fish（紐約 Fulton 魚市場，牙鱈，97 天）
* ====================================================================

clear all
set more off
capture log close

global work "C:\我的資料夾"     // 改成你的資料夾

log using "$work/iv_lesson4.log", replace text

* ====================================================================
* 讀資料
* ====================================================================
capture which bcuse
if _rc ssc install bcuse
bcuse fish
des
sum ltotqty lavgprc wave2 wave3     // 97 天

* ====================================================================
* ⑤ 先跑 OLS（等一下拿來比）
* ====================================================================
reg ltotqty lavgprc mon tues wed thurs, vce(robust)     // lavgprc -0.525（p 0.002）
estimates store ols

* ====================================================================
* ② 第一階段
* ====================================================================
reg lavgprc wave2 wave3 mon tues wed thurs, vce(robust)     // wave2 .094、wave3 .053
test wave2 wave3                    // F 20.77

* ====================================================================
* ③ 簡化式
* ====================================================================
reg ltotqty wave2 wave3 mon tues wed thurs, vce(robust)     // wave2 -.082（p .085）、wave3 -.037（p .345）
test wave2 wave3                    // F 3.47（p .0355）

* ====================================================================
* ④ 2SLS
* ====================================================================
ivregress 2sls ltotqty mon tues wed thurs (lavgprc = wave2 wave3), vce(robust)   // lavgprc -0.816（SE .323，p .012）
estimates store iv
estat firststage                    // Robust F 20.77

* ====================================================================
* ⑤ OLS vs 2SLS 並排
* ====================================================================
estimates table ols iv, b(%9.3f) se // OLS -0.525 vs 2SLS -0.816

log close
