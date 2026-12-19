*==============================================================================
* 26_platform_pilot.do -- which platforms carry political information to young men and
*                         women? A descriptive pilot
*
* Do young men and women get political information from different platforms, and do
* users of different platforms place themselves differently? Pre-election survey 3584
* (October 2026), the only CIS file in the package that names the platform: REDES "social
* network followed for political and electoral information", asked of respondents who
* use social networks for it (0 = not
* applicable). Descriptive only: platform use is chosen.
* Groups: young 19-24 and older 35-64, by sex. CIS weights.
* Output: $SO/platform_pilot.csv  (share of each group naming each platform, among all
*                                  respondents and among those who name one; mean left-right
*                                  of each platform's users)
*==============================================================================
if "$BAR" != "4553" {
    display as text "26_platform_pilot runs in the long run only; skipped"
    exit
}
use "$SD/preelection.dta", clear
keep if study == 3584
gen byte grp = cond(inrange(age, 19, 24), 1, cond(inrange(age, 35, 64), 2, .))
keep if !missing(grp)
gen int plat = redes
replace plat = 0 if missing(plat)
* groups of codes: 1 Instagram 2 WhatsApp 3 TikTok 4 Facebook 5 YouTube 6 Twitter/X 7 Telegram
* 8 Twitch 9 Bluesky 10 Reddit 11 internet (Google, forums, blogs, podcasts) 12 media outlets'
* accounts 13 official bodies' accounts 96 other 98 DK 99 NA 0 not applicable
label define plat 0 "none (not applicable)" 1 "Instagram" 2 "WhatsApp" 3 "TikTok" 4 "Facebook" 5 "YouTube" ///
    6 "Twitter/X" 7 "Telegram" 8 "Twitch" 9 "Bluesky" 10 "Reddit" 11 "Internet (Google, forums, blogs, podcasts)" ///
    12 "Media outlets' accounts" 13 "Official bodies' accounts" 96 "Other" 98 "DK" 99 "NA", replace
label values plat plat
tab plat grp, missing
tempname P
postfile `P' str6 sex str6 age str44 platform int code double(share_all share_users n mean_ideol se_ideol n_ideol) ///
    using "$SO/platform_pilot.dta", replace
levelsof plat, local(codes)
foreach g in 0 1 {
    local sx = cond(`g' == 1, "women", "men")
    foreach a in 1 2 {
        local ag = cond(`a' == 1, "19-24", "35-64")
        quietly summarize weight if female == `g' & grp == `a'
        local W = r(sum)
        local nall = r(N)
        quietly summarize weight if female == `g' & grp == `a' & !inlist(plat, 0, 98, 99)
        local WU = r(sum)
        foreach c of local codes {
            quietly summarize weight if female == `g' & grp == `a' & plat == `c'
            local wc = r(sum)
            local nc = r(N)
            local su = cond(inlist(`c', 0, 98, 99), ., `wc' / `WU')
            local mi = .
            local si = .
            local ni = 0
            quietly count if female == `g' & grp == `a' & plat == `c' & !missing(ideol)
            if r(N) >= 2 {
                quietly regress ideol [pw = weight] if female == `g' & grp == `a' & plat == `c'
                local mi = _b[_cons]
                local si = _se[_cons]
                local ni = e(N)
            }
            post `P' ("`sx'") ("`ag'") ("`: label plat `c''") (`c') (`wc' / `W') (`su') (`nc') (`mi') (`si') (`ni')
        }
        * all who name a platform, and all
        quietly regress ideol [pw = weight] if female == `g' & grp == `a' & !inlist(plat, 0, 98, 99)
        post `P' ("`sx'") ("`ag'") ("any platform named") (-1) (`WU' / `W') (1) (e(N)) (_b[_cons]) (_se[_cons]) (e(N))
        quietly regress ideol [pw = weight] if female == `g' & grp == `a'
        post `P' ("`sx'") ("`ag'") ("all respondents") (-2) (1) (.) (`nall') (_b[_cons]) (_se[_cons]) (e(N))
    }
}
postclose `P'
* women-minus-men gap within each platform group (platforms named by at least 100 young
* respondents of each sex: Instagram, TikTok, Twitter/X), YouTube, and the two summary groups
gen byte pg = .
replace pg = 1 if plat == 1
replace pg = 3 if plat == 3
replace pg = 6 if plat == 6
replace pg = 5 if plat == 5
replace pg = 0 if plat == 0
gen byte named = !inlist(plat, 0, 98, 99)
tempname Q
postfile `Q' str6 age str28 group double(gap se p n) using "$SO/platform_gaps.dta", replace
foreach a in 1 2 {
    local ag = cond(`a' == 1, "19-24", "35-64")
    foreach c in 1 3 6 5 0 {
        local nm = cond(`c' == 1, "Instagram", cond(`c' == 3, "TikTok", cond(`c' == 6, "Twitter/X", cond(`c' == 5, "YouTube", "no platform named (n.a.)"))))
        quietly regress ideol female [pw = weight] if grp == `a' & pg == `c', vce(robust)
        post `Q' ("`ag'") ("`nm'") (_b[female]) (_se[female]) (2 * ttail(e(df_r), abs(_b[female] / _se[female]))) (e(N))
    }
    quietly regress ideol female [pw = weight] if grp == `a' & named, vce(robust)
    post `Q' ("`ag'") ("any platform named") (_b[female]) (_se[female]) (2 * ttail(e(df_r), abs(_b[female] / _se[female]))) (e(N))
    quietly regress ideol female [pw = weight] if grp == `a', vce(robust)
    post `Q' ("`ag'") ("all respondents") (_b[female]) (_se[female]) (2 * ttail(e(df_r), abs(_b[female] / _se[female]))) (e(N))
}
postclose `Q'
use "$SO/platform_gaps.dta", clear
export delimited using "$SO/platform_gaps.csv", replace
list, noobs abbreviate(28)
use "$SO/platform_pilot.dta", clear
export delimited using "$SO/platform_pilot.csv", replace
list sex age platform share_all share_users n mean_ideol n_ideol if inlist(age, "19-24") , noobs sepby(sex) abbreviate(12)
