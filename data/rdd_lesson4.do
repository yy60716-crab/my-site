* ====================================================================
* RDD 第四關：Stata 實作（Stata 16.0 就能跑）
* 資料：rdd_farm.dta（教學用假設例子：植保無人機補助，1,000 戶稻農）
* ====================================================================

clear all
set more off
capture log close

global work "C:\我的資料夾"     // 改成你的資料夾
cd "$work"

log using "$work/rdd_lesson4.log", replace text

* ====================================================================
* 安裝套件（成功一次以後可以跳過）
* ====================================================================
capture ado uninstall rdrobust
capture erase "`c(sysdir_plus)'l/lrdrobust.mlib"
net install st0366_1, from("http://www.stata-journal.com/software/sj17-2") replace
net install rddensity, from("https://raw.githubusercontent.com/rdpackages/rddensity/main/stata") replace
copy "https://raw.githubusercontent.com/rdpackages/rddensity/main/stata/rddensity_fun.do" "`c(sysdir_plus)'r/rddensity_fun.do", replace
mata: mata mlib index

* ====================================================================
* 讀資料
* ====================================================================
use "https://yy60716-crab.github.io/my-site/data/rdd_farm.dta", clear
des
sum                                 // 1,000 戶
tab elig drone                      // 有資格 375 戶，其中 253 戶買了

* ====================================================================
* 直接比（等一下拿來比）
* ====================================================================
reg inc drone, vce(robust)          // 2.878（高估）

* ====================================================================
* 手算版：頻寬 0.5，兩邊各畫一條線（不用套件）
* ====================================================================
gen double w  = 1 - abs(x)/0.5 if abs(x) < 0.5
gen double xr = x*elig
reg inc elig x xr [aw=w], vce(robust)                    // elig 1.155
reg drone elig x xr [aw=w], vce(robust)                  // elig .585
ivregress 2sls inc x xr (drone = elig) [aw=w], vce(robust)   // drone 1.975

* ====================================================================
* ① 先畫圖
* ====================================================================
rdplot inc x, c(0) p(1)
graph export "$work/rdd_plot_inc.png", replace
rdplot drone x, c(0) p(1)
graph export "$work/rdd_plot_drone.png", replace

* ====================================================================
* ② 密度檢定
* ====================================================================
rddensity x, c(0)                   // p .957
histogram x, start(-1) width(0.1) freq xline(0)
graph export "$work/rdd_density.png", replace

* ====================================================================
* ③ 兩邊像不像
* ====================================================================
rdrobust inc_pre x, c(0)            // p .876
rdrobust age x, c(0)                // p .522
rdrobust coop x, c(0)               // p .972

* ====================================================================
* ④ 估計
* ====================================================================
rdrobust inc x, c(0)                // 1.114（p .031）
rdrobust drone x, c(0)              // .625（p .000）
rdrobust inc x, c(0) fuzzy(drone)   // 1.797（p .017）

* ====================================================================
* ⑤ 穩健性：頻寬一半、兩倍
* ====================================================================
quietly rdrobust inc x, c(0) fuzzy(drone)
local h  = e(h_l)
local h1 = `h'/2
local h2 = `h'*2
display "最適頻寬 = " `h'             // .205
rdrobust inc x, c(0) fuzzy(drone) h(`h1')   // 1.701（p .106）
rdrobust inc x, c(0) fuzzy(drone) h(`h2')   // 1.942（p .027）

* ====================================================================
* ⑤ 穩健性：安慰劑斷點
* ====================================================================
rdrobust inc x if x < 0, c(-0.5)    // 假斷點 1.5 公頃：.058（p .962）
rdrobust inc x if x >= 0, c(0.5)    // 假斷點 2.5 公頃：1.262（p .279）

* ====================================================================
* 補充：真實資料，美國參議院選舉 1914–2010
* ====================================================================
use "https://raw.githubusercontent.com/rdpackages/rdrobust/main/stata/rdrobust_senate.dta", clear
des
sum vote margin demvoteshlag1
rdplot vote margin, c(0) p(1)
graph export "$work/rdd_plot_senate.png", replace
rddensity margin, c(0)              // p .381
rdrobust demvoteshlag1 margin, c(0) // p .238
rdrobust vote margin, c(0)          // 7.416（p .000）

log close
