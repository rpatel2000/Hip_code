********************************************************************************
*The data underlying the results presented in the study are available from The National Joint Registry (NJR) (https://www.njrcentre.org.uk). Restrictions apply to the availability of these data, which were used under license for the current study, and so are not publicly available. Data access applications can be made to the NJR Research Committee. With this in place and approval from the NJR scientific committee, the data and materials used for this research will be shared. With NJR permission in place, the data underlying the presented results will be available to access via the NJR data access network. The authors of this manuscript are not the data owner and do not have permission to share the data.
********************************************************************************

cd I:\
use "I:\Hip_data", clear

set scheme stcolor, permanently
********************************************************************************
*Define and label key variables

*The deciles are calculated by ranking the 32,844 LSOAs in England from most deprived to least deprived and dividing them into 10 equal groups. LSOAs in decile 1 fall within the most deprived 10% of LSOAs nationally and LSOAs in decile 10 fall within the least deprived 10% of LSOAs nationally

*Deciles
tab imd_dec,m

*Quintiles
gen rimd_qui=1 if imd_dec==9 | imd_dec==10
replace rimd_qui=2 if imd_dec==8 | imd_dec==7
replace rimd_qui=3 if imd_dec==6 | imd_dec==5
replace rimd_qui=4 if imd_dec==4 | imd_dec==3
replace rimd_qui=5 if imd_dec==2 | imd_dec==1
label def rimd_qui  1 "Q5 Least deprived (reference)" 2 "Q4" 3 "Q3" 4 "Q2" 5 "Q1 Most deprived"
label val rimd_qui rimd_qui
label var rimd_qui "IMD quintile"

*Recode asa grade 
ta asa, m
ta asa, m nol
replace asa=4 if asa==5
ta asa, m nol
lab define asa 4 "P4 - Life threatening disease/P5 - Expected to die within 24hrs", modify
label var asa "ASA grade"

*BMI
gen cBMI=.
replace cBMI=10 if BMI==0
replace cBMI=0 if BMI>=18.5 & BMI<25 // note ref cat is normal
replace cBMI=1 if BMI>00 & BMI<18.5
replace cBMI=2 if BMI>=25 & BMI<30
replace cBMI=3 if BMI>=30 & BMI!=.

label def fcBMI 0 "18.5-24.9" 1 "<18.5" 2 "25-29.9" 3 ">29.9" 10 "Unknown BMI"
/*normal weight, underweight, overweight, obese, unknown
*below 18.5 – you're in the underweight range
between 18.5 and 24.9 – you're in the healthy weight range
between 25 and 29.9 – you're in the overweight range
between 30 and 39.9 – you're in the obese range*/
label val cBMI fcBMI
label var cBMI "Body Mass Index at primary"
tab cBMI ,m  
bysort cBMI:sum BMI
sum cBMI BMI

label define fsex 0 "Female" 1"Male"  
label val  sex fsex
tab sex,m
label var sex "Sex"

*Encode year
tostring year, gen(yearn)
encode yearn, gen(year_cat)
ta year year_cat, nol
ta year year_cat, 

label var age_grpx "Age at primary (years)"

*Time to death
cap drop timetodeath
gen timetodeath=pat_death_date-p_opdate 
sum timetodeath, d


*Dead by 90 days
cap drop dead90
gen dead90=1 if timetodeath<=90 
replace dead90=0 if timetodeath>90 
replace dead90=0 if timetodeath==.
label val dead90 dead
lab var dead90 "Mortality status at 90 days"
tab dead90, m 
bysort dead90: sum timetodeath 

*Time to revision 
capture drop revised_delay
gen revised_delay=r_opdate-p_opdate  if r_opdate!=. 

cap drop revised_delay_y
gen revised_delay_y=revised_delay/365.25

*Revised by 5 years
cap drop revised_5y
gen revised_5y=1 if r_opdate!=. & (revised_delay_y<=5) 
replace revised_5y=0 if r_opdate!=. & (revised_delay_y>5) 
replace revised_5y=0 if r_opdate==.
label val revised_5y revised
lab var revised_5y "Revised by 5 years"
tab revised_5y, m 
bysort revised_5y:sum revised_delay_y

save "I:\Hip_data", replace
*******************************************************************************
*Programs
*******************************************************************************
*This creates an empty starting dataset
capture  program drop prog1
	program define prog1
	preserve
	clear
	set obs 1
	gen x=.
	save results.dta, replace
	restore
end 
*******************************************************************************
*Manipulate binary RR results dataset

capture  program drop prog2
	program define prog2
		preserve
		use results, clear
		drop x
		drop if strpos(var, "rimd_qui") == 0

		*This gives the Outcomes lables
		egen outcome2 = ends(var), punct(:) 
		egen imd_level = ends(var), punct(:) tail
		egen imd_level_num = ends(imd_level), punct(.) head
		replace imd_level_num="1" if imd_level_num=="1b"
		destring imd_level_num, replace
		label def rimd_qui2  1 "Q5 Least deprived (reference)" 2 "Q4" 3 "Q3" 4 "Q2" 5 "Q1 Most deprived", modify
		label val imd_level_num rimd_qui2
		label var imd_level_num "IMD quintile"

		format N %8.0fc
		tostring N, generate(Nstr)  usedisplayformat force
		gen outcome3=outcome + ", N=" +Nstr
		save "I:\rr.dta", replace		
		restore
end

********************************************************************************
*Manipulate continuous RR results dataset

capture program drop prog3
	program define prog3
	preserve
		use results, clear
	drop if strpos(var, "rimd_qui") == 0

	*This gives the IMD lables
	egen imd_level_num = ends(var), punct(.) 
	replace imd_level_num="1" if imd_level_num=="1bn"
	replace imd_level_num="1" if imd_level_num=="1b"
	destring imd_level_num, replace

	label def rimd_qui2  1 "Q5 Least deprived " 2 "Q4" 3"Q3" 4"Q2" 5"Q1 Most deprived"
	label val imd_level_num rimd_qui2
	label var imd_level_num "IMD quintile"

	format N %8.0fc
	tostring N, generate(Nstr)  usedisplayformat force
	gen outcome3=outcome + ", N=" +Nstr
	ta outcome3

	save "I:\cont_rr.dta", replace
	
	restore
end		

capture  program drop prog4
	program define prog4
	preserve
	
	use results, clear
	drop if strpos(var, "rimd_qui") == 0

	*This gives the IMD lables
	egen imd_level_num = ends(var), punct(.) 
	replace imd_level_num="1" if imd_level_num=="1bn"
	replace imd_level_num="1" if imd_level_num=="1b"
	destring imd_level_num, replace
	label def rimd_qui2  1 "Q5 Least deprived (reference)" 2 "Q4" 3"Q3" 4"Q2" 5"Q1 Most deprived", modify
	label val imd_level_num rimd_qui2
	label var imd_level_num "IMD quintile"
	
	format N %8.0fc
	tostring N, generate(Nstr)  usedisplayformat force
	gen outcome3=outcome + ", N=" +Nstr
	ta outcome3
	rename coef coef_rd
	rename ci_lower ci_lower_rd
	rename ci_upper ci_upper_rd
	rename pval pval_rd
				tostring coef_rd, replace force format(%8.2f)
				tostring ci_lower_rd, replace force format(%8.2f)
				tostring ci_upper_rd, replace force format(%8.2f)
				gen OHS_diff=coef_rd + " (" + ci_lower_rd + ", " + ci_upper_rd + ")" 
				keep outcome3 imd_level_num OHS_diff
				list, clean noobs
				list OHS_diff, clean noobs
	save "I:\cont_rd.dta", replace
	restore 
	end
		

		
use "I:\Hip_data", clear
*****************************************************************Binary Outcomes
********************************************************************************
*(1) Main outcomes 
********************************************************************************

*1. Unadjusted Risk Ratio:

foreach var of varlist c_PROMS_hr_bin  areop1_365 arehosp1_365 comps_6m_bin revised_5y  dead90{	
	xi:glm `var' ib1.rimd_qui  if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform 
}


*2. Adjusted Risk Ratio:
prog1
foreach var of varlist c_PROMS_hr_bin  areop1_365 arehosp1_365 comps_6m_bin revised_5y   dead90{	
	xi:glm `var' ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform 
	local lab: variable label `var'   
    regsave using results, tstat pval ci addlabel(outcome, "`lab'" ) append replace
}
prog2

********************************************************************************

*3. Unadjusted Risk Difference:

foreach var of varlist c_PROMS_hr_bin  areop1_365 arehosp1_365 comps_6m_bin revised_5y   dead90{	
	xi:glm `var' ib1.rimd_qui if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform 
	margins r.rimd_qui
}


*4. Adjusted Risk Difference:
	
foreach var of varlist c_PROMS_hr_bin  areop1_365 arehosp1_365 comps_6m_bin revised_5y   dead90{	
	xi:glm `var' ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform 
	local lab: variable label `var'   
	margins r.rimd_qui,  saving("`var'", replace) 
}

****************************************
*Combine graphs	  

foreach file in c_PROMS_hr_bin.dta  areop1_365.dta arehosp1_365.dta comps_6m_bin.dta revised_5y.dta dead90.dta{
use `file', clear
gen str outcome =  substr("`file'", 1, strlen("`file'") - 4)
save `file', replace
}

use dead90.dta, clear
append using revised_5y.dta 
append using comps_6m_bin.dta 
append using arehosp1_365.dta 
append using areop1_365.dta 
append using c_PROMS_hr_bin.dta
gen coef_rd=_margin*100
gen ci_lower_rd=_ci_lb*100
gen ci_upper_rd=_ci_ub*100
gen outcome3=""
replace outcome3="Mortality status at 90 days, N=448,184" if outcome=="dead90"
replace outcome3="Revised by 5 years, N=448,184" if outcome=="revised_5y"
replace outcome3="Complications by 6 months, N=448,184" if outcome=="comps_6m_bin"
replace outcome3="Rehospitalised by 1 year, N=448,184" if outcome=="arehosp1_365"
replace outcome3="Reoperated by 1 year, N=448,184" if outcome=="areop1_365"
replace outcome3="Oxford Hip Score MCID, N=200,522" if outcome=="c_PROMS_hr_bin"
replace outcome3="No MCID change in Oxford hip Score, N=200,522" if outcome3=="Oxford Hip Score MCID, N=200,522"	
gen imd_level_num=_m1
save "I:\rd.dta", replace
***********
use "I:\rr.dta", clear
drop outcome
rename outcome2 outcome 
merge 1:m  imd_level_num outcome using "I:\rd.dta"
gen order=.
replace order=1 if outcome=="dead90"
replace order=2 if outcome=="revised_5y"
replace order=3 if outcome=="comps_6m_bin"
replace order=4 if outcome=="arehosp1_365"
replace order=5 if outcome=="areop1_365"
replace order=6 if outcome=="c_PROMS_hr_bin"
replace coef_rd=0 if coef_rd==.
replace ci_lower_rd=0 if ci_lower_rd==.
replace ci_upper_rd=0 if ci_upper_rd==.
replace _m1=1 if _m1==.
lab define _m1 1 "Least deprived (Reference)" , add

sort order imd_level_num
metan  coef_rd ci_lower_rd ci_upper_rd,  nooverall nowt  nobox   by(outcome3) nosubgroup favours(% Better outcome  # % Worse outcome ) effect("Adjusted Risk Difference") lcols( _m1) xlabel(-2, 0,2,4) xlabel(, nogrid)  ylabel(, nogrid)   pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium))  graphregion(margin(0 0 0 0))plotregion(margin(0 0 0 0)) astext(55)  texts(110) name(RD,replace) 

metan  coef ci_lower ci_upper,  eform nooverall nowt  nobox  by(outcome3) nosubgroup favours(Better outcome  # Worse outcome ) effect("Adjusted Rate Ratio") lcols( imd_level_num) xlabel(0.8, 0.9, 1.0, 1.2, 1.4, 1.6, 1.8) xlabel(, nogrid) ylabel(, nogrid)    pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium)) graphregion(margin(0 0 0 0)) plotregion(margin(0 0 0 0)) astext(40) texts(110)  name(RR,replace) 
graph combine RR RD , 





********************************************************************************
*(2) Complications
********************************************************************************
use "I:\Hip_data", clear
*1. Unadjusted Risk Ratio:

foreach var of varlist all_surg_comps	nvi_6m_bin	fx_6m_bin	btrns_6m_bin	wd_6m_bin	ssi_6m_bin	dvtpe_6m_bin	pros_6m_bin	all_health_comps	strk_6m_bin	ami_6m_bin	arf_6m_bin	rti_6m_bin	uti_6m_bin{	
	xi:glm `var' ib1.rimd_qui  if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform 
}

*2. Adjusted Risk Ratio:
prog1	
foreach var of varlist  all_surg_comps	nvi_6m_bin fx_6m_bin	btrns_6m_bin	wd_6m_bin	ssi_6m_bin	dvtpe_6m_bin	pros_6m_bin	all_health_comps	strk_6m_bin	ami_6m_bin	arf_6m_bin	rti_6m_bin	uti_6m_bin    {
	xi:glm `var' ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform iterate(600)
 	local lab: variable label `var'   
    regsave using results, tstat pval ci addlabel(outcome, "`lab'" ) append replace
}
prog2


********************************************************************************
*3. Unadjusted Risk Difference:

foreach var of varlist all_surg_comps	nvi_6m_bin	fx_6m_bin	btrns_6m_bin	wd_6m_bin	ssi_6m_bin	dvtpe_6m_bin	pros_6m_bin	all_health_comps	strk_6m_bin	ami_6m_bin	arf_6m_bin	rti_6m_bin	uti_6m_bin{	
	xi:glm `var' ib1.rimd_qui if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform
	local lab: variable label `var'   
	margins r.rimd_qui,  saving("`var'", replace) 
}

*4. Adjusted Risk Difference:

foreach var of varlist all_surg_comps	nvi_6m_bin	fx_6m_bin	btrns_6m_bin	wd_6m_bin	ssi_6m_bin	dvtpe_6m_bin	pros_6m_bin	all_health_comps	strk_6m_bin	ami_6m_bin	arf_6m_bin	rti_6m_bin	uti_6m_bin{	
	xi:glm `var' ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform  iterate(600)
	local lab: variable label `var'   
	margins r.rimd_qui,  saving("`var'", replace) 
}

****************************************
*Combine graphs	 
foreach file in  all_surg_comps	nvi_6m_bin	fx_6m_bin	btrns_6m_bin	wd_6m_bin	ssi_6m_bin	dvtpe_6m_bin	pros_6m_bin	all_health_comps	strk_6m_bin	ami_6m_bin	arf_6m_bin	rti_6m_bin	uti_6m_bin{
use `file', clear
cap drop outcome
gen str outcome =  ("`file'")
save `file', replace
}

use all_surg_comps, clear
append using nvi_6m_bin
append using fx_6m_bin
append using btrns_6m_bin
append using wd_6m_bin
append using ssi_6m_bin
append using dvtpe_6m_bin
append using pros_6m_bin
append using all_health_comps
append using strk_6m_bin
append using ami_6m_bin
append using arf_6m_bin
append using rti_6m_bin
append using uti_6m_bin

gen coef_rd=_margin*100
gen ci_lower_rd=_ci_lb*100
gen ci_upper_rd=_ci_ub*100

replace coef_rd=0 if coef_rd==.
replace ci_lower_rd=0 if ci_lower_rd==.
replace ci_upper_rd=0 if ci_upper_rd==.
gen var=outcome

gen outcome2=""
replace outcome2="Stroke" 					if outcome=="strk_6m_bin"
replace outcome2="Respiratory infection" 	if outcome=="rti_6m_bin"
replace outcome2="Acute myocardial infarction" if outcome=="ami_6m_bin"
replace outcome2="PE/DVT" 					if outcome=="dvtpe_6m_bin"
replace outcome2="UTI" 						if outcome=="uti_6m_bin"
replace outcome2="Wound disruption" 		if outcome=="wd_6m_bin"
replace outcome2="Surgical site infection" 	if outcome=="ssi_6m_bin"
replace outcome2="Fracture after implant" 	if outcome=="fx_6m_bin"
replace outcome2="Prothesis" 				if outcome=="pros_6m_bin"
replace outcome2="Neurovascular injury" 	if outcome=="nvi_6m_bin"
replace outcome2="Acute renal failure" 		if outcome=="arf_6m_bin"
replace outcome2="Blood transfusion" 		if outcome=="btrns_6m_bin"
replace outcome2="Any surgery-related complications" if outcome=="all_surg_comps"
replace outcome2="Any health-related complications" if outcome=="all_health_comps"
gen imd_level_num=_m1
save rd.dta, replace
***********
use rr.dta, clear
drop outcome
rename outcome2 outcome

merge 1:1 outcome imd_level_num  using "I:\rd.dta"

gen order=.
replace order=5		if outcome=="strk_6m_bin"
replace order=2 	if outcome=="rti_6m_bin"
replace order=4 	if outcome=="ami_6m_bin"
replace order=8 	if outcome=="dvtpe_6m_bin"
replace order=1		if outcome=="uti_6m_bin"
replace order=10	if outcome=="wd_6m_bin"
replace order=9 	if outcome=="ssi_6m_bin"
replace order=12 	if outcome=="fx_6m_bin"
replace order=7		if outcome=="pros_6m_bin"
replace order=13	if outcome=="nvi_6m_bin"
replace order=3 	if outcome=="arf_6m_bin"
replace order=11	if outcome=="btrns_6m_bin"
replace order=14 	if outcome=="all_surg_comps"
replace order=6 	if outcome=="all_health_comps"

replace _m1=1 if _m1==.
replace coef_rd=0.00 if coef_rd==.
replace ci_lower_rd=0.00 if ci_lower_rd==.
replace ci_upper_rd=0.00 if ci_upper_rd==.
replace coef_rd=round(coef_rd, 0.01)
replace ci_lower_rd=round(ci_lower_rd, 0.01)
replace ci_lower_rd=round(ci_lower_rd, 0.01)
lab define _m1 1 "Least deprived (Reference)" , add

sort order imd_level_num

metan  coef ci_lower ci_upper if outcome=="all_health_comps"| outcome=="strk_6m_bin"| outcome=="ami_6m_bin"| outcome=="arf_6m_bin"| outcome=="rti_6m_bin"| outcome=="uti_6m_bin", eform nooverall nowt  nobox nosubgroup by(outcome3)  favours(Better outcome  # Worse outcome ) 	effect("Adjusted Rate Ratio") lcols( imd_level_num) xlabel(0.7, 0.8, 0.9, 1.0, 1.2, 1.4, 1.6, 1.8, 1.9)  ylabel(, nogrid) xlabel(, nogrid)   pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium))  astext(40) name(CRR1,replace) 

metan  coef_rd ci_lower_rd ci_upper_rd if outcome=="all_health_comps"| outcome=="strk_6m_bin"| outcome=="ami_6m_bin"| outcome=="arf_6m_bin"| outcome=="rti_6m_bin"| outcome=="uti_6m_bin",   nooverall nowt  nobox nosubgroup by(outcome3) favours(% Better outcome  # % Worse outcome ) 		effect("Adjusted Risk Difference") lcols( imd_level_num) xlabel( -0.1, 0.5, 1.0)  ylabel(, nogrid) xlabel(, nogrid)   pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium))  astext(42) name(CRD1,replace) 
		
graph combine CRR1 CRD1
 
metan  coef ci_lower ci_upper if   outcome=="wd_6m_bin"| outcome=="ssi_6m_bin"| outcome=="dvtpe_6m_bin"| outcome=="pros_6m_bin",  eform nooverall nowt  nobox nosubgroup by(outcome3) favours(Better outcome  # Worse outcome ) 		effect("Adjusted Rate Ratio") lcols( imd_level_num) xlabel(0.7, 0.8, 0.9, 1.0, 1.2, 1.4, 1.6, 1.8, 1.9)  ylabel(, nogrid) xlabel(, nogrid)   pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium))    astext(40) name(CRR2,replace) 
				***

metan  coef_rd ci_lower_rd ci_upper_rd if outcome=="wd_6m_bin"| outcome=="ssi_6m_bin"| outcome=="dvtpe_6m_bin"| outcome=="pros_6m_bin",   nooverall nowt  nobox nosubgroup by(outcome3) favours(% Better outcome  # % Worse outcome ) 		effect("Adjusted Risk Difference") lcols( imd_level_num) xlabel( -0.1,0.5, 1.0)  ylabel(, nogrid) xlabel(, nogrid)   pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium))  astext(40) name(CRD2,replace) 

graph combine CRR2 CRD2 


metan  coef ci_lower ci_upper if outcome=="all_surg_comps"| outcome=="nvi_6m_bin"| outcome=="fx_6m_bin"| outcome=="btrns_6m_bin",  eform nooverall nowt  nobox nosubgroup by(outcome3) favours(Better outcome  # Worse outcome ) 		effect("Adjusted Rate Ratio") lcols( imd_level_num) xlabel(0.7, 0.8, 0.9, 1.0, 1.2, 1.4, 1.6, 1.8, 1.9)  ylabel(, nogrid) xlabel(, nogrid)   pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium))    astext(40) name(CRR3,replace) 
				***

metan  coef_rd ci_lower_rd ci_upper_rd if outcome=="all_surg_comps"| outcome=="nvi_6m_bin"| outcome=="fx_6m_bin"| outcome=="btrns_6m_bin",   nooverall nowt  nobox nosubgroup by(outcome3) favours(% Better outcome  # % Worse outcome ) 		effect("Adjusted Risk Difference") lcols( imd_level_num) xlabel( -0.1,0.5, 1.0)  ylabel(, nogrid) xlabel(, nogrid)   pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium))  astext(40) name(CRD3,replace) 

graph combine CRR3 CRD3 

*************************************************************Continuous Outcomes
********************************************************************************
*(1) OHS -Absolute values
********************************************************************************
use "I:\Hip_data", clear
prog1
xi: regress c_PROMS_hr_q2_score  ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp   c_PROMS_hr_q1_score 
		margins rimd_qui, asbalanced post
		regsave using results, tstat pval ci addlabel(outcome, "Oxford Hip Score-12 questions" ) append replace
prog3

*Total OHS RR
use "I:\cont_rr.dta", clear
metan coef ci_lower ci_upper, nooverall nowt nobox  nosubgroup nulloff lcols(imd_level_num) by(outcome3)   force   effect("Adjusted OHS")  pointopt(msymbol(D)  msize(tiny)) ciopt( lcolor(black) lwidth(medium))     xlabel(37,38,39,40, 41)  xlabel(, nogrid)  favours(Worse outcome # Better outcome )  aspect(1) texts(110) name(P1,replace) 



********************************************************************************
*(2) OHS -For Risk Difference-Text
********************************************************************************
use "I:\Hip_data", clear
prog1
xi: regress c_PROMS_hr_q2_score  ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp   c_PROMS_hr_q1_score 
	regsave using results, tstat pval ci addlabel(outcome, "Oxford Hip Score-12 questions" ) append replace
prog4







********************************************************************************
********************************************************************************
*(1) Pain and Func-Absolute values 
*Pain OHS RR
prog1
xi: regress c_oxford_q2pain_score  ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp   c_oxford_q1pain_score
	margins rimd_qui, asbalanced post
	regsave using results, tstat pval ci addlabel(outcome, "Oxford Hip Pain Score-6 questions" ) append replace
prog3

preserve
use "I:\cont_rr.dta", clear
metan coef ci_lower ci_upper, nooverall nowt nobox  nosubgroup nulloff lcols(imd_level_num) by(outcome3)   force   effect("Adjusted OHS")  pointopt(msymbol(D)  msize(tiny)) ciopt( lcolor(black) lwidth(medium))     xlabel(18, 19, 20, 21)  xlabel(, nogrid)  favours(Worse outcome # Better outcome )  aspect(1) texts(70) name(P1,replace) 
restore
********************************************************************************
*Func OHS RR
prog1
xi: regress c_oxford_q2func_score  ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp  c_oxford_q1func_score
	margins rimd_qui, asbalanced post
	regsave using results, tstat pval ci addlabel(outcome, "Oxford Hip Function Score-6 questions" ) append replace
prog3

preserve
use "I:\cont_rr.dta", clear
metan coef ci_lower ci_upper, nooverall nowt nobox  nosubgroup nulloff lcols(imd_level_num) by(outcome3)   force   effect("Adjusted OHS")  pointopt(msymbol(D)  msize(tiny)) ciopt( lcolor(black) lwidth(medium))     xlabel(18, 19, 20, 21)  xlabel(, nogrid)  favours(Worse outcome # Better outcome )  aspect(1) texts(70) name(P2,replace) 
restore

graph combine P1 P2,title("" ,size(med)) graphregion(color(white))  cols(1) 


********************************************************************************
*(2) Pain and Func- Risk Difference-Text
********************************************************************************
prog1
xi: regress c_oxford_q2pain_score  ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp  c_oxford_q1pain_score
regsave using results, tstat pval ci addlabel(outcome, "Oxford Hip Pain Score-6 questions" ) append replace

xi: regress c_oxford_q2func_score  ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp  c_oxford_q1func_score
regsave using results, tstat pval ci addlabel(outcome, "Oxford Hip Function Score-6 questions" ) append replace
prog4



********************************************************************************
*Response to reviewers1
*Why not plot pre-mean versus post-mean for the five groups? The confidence intervals could be included as a cross-hair on each point. 
use "I:\Hip_data.dta", clear

*Drop all the ones with part OHS data
keep if PROMS_hr_q2_score_complete==1 & PROMS_hr_q1_score_complete==1 &PROMS_hr_q2_score_complete!=. & PROMS_hr_q1_score_complete!=. &c_PROMS_hr_q1_score!=. &c_PROMS_hr_q2_score!=.
count // 200,522

*Scatter OHS
cap drop ohs_mean1
bysort rimd_qui:egen ohs_mean1=mean(c_PROMS_hr_q1_score) 
label var ohs_mean1 "Pre-surgery OHS Total"

cap drop ohs_mean2
bysort rimd_qui:egen ohs_mean2=mean(c_PROMS_hr_q2_score) 
label var ohs_mean2 "Post-surgery OHS Total"

cap drop ohs_sd1
bysort rimd_qui:egen ohs_sd1=sd(c_PROMS_hr_q1_score) 

cap drop ohs_sd2
bysort rimd_qui:egen ohs_sd2=sd(c_PROMS_hr_q2_score) 

bysort rimd_qui:egen ohs_n1=count(c_PROMS_hr_q1_score) 
bysort rimd_qui:egen ohs_n2=count(c_PROMS_hr_q2_score) 

cap drop first
bysort rimd_qui ohs_mean1 ohs_mean2: gen first=_n if _n==1 &ohs_mean1!=.& ohs_mean2!=.
ta first
bysort rimd_qui: sum PROMS_hr_q1_score PROMS_hr_q2_score ohs_mean1 ohs_sd1 ohs_n1 ohs_mean2 ohs_sd2 ohs_n2 
br rimd_qui ohs_mean1 ohs_sd1 ohs_n1 ohs_mean2 ohs_sd2 ohs_n2 first if first==1

*Calculate 95%CIs
*When the population standard deviation is known, the formula for a confidence interval (CI) for a population mean is x̄ ± z* σ/√n, where x̄ is the sample mean, σ is the population standard deviation, n is the sample size, and z* represents the appropriate z*-value from the standard normal distribution for your desired confidence level.

*N very large so 95%ci very small
gen lci1= ohs_mean1-1.96*ohs_sd1/sqrt(ohs_n1)
gen lci2= ohs_mean2-1.96*ohs_sd2/sqrt(ohs_n2)
gen uci1= ohs_mean1+1.96*ohs_sd1/sqrt(ohs_n1)
gen uci2= ohs_mean2+1.96*ohs_sd2/sqrt(ohs_n2)
br rimd_qui ohs_mean1 ohs_sd1 ohs_n1 lci1 uci1 ohs_mean2 ohs_sd2 ohs_n2 lci2 uci2 first if first==1

*Tidy labels
label define rimd_qui 5 "Q1 Most deprived" 4 "Q2" 3 "Q3"  2 "Q4" 1 "Q5 Least deprived", modify

*95%CI
set scheme plotplain,
twoway  rcap uci2 lci2 ohs_mean1 if first==1,   || scatter ohs_mean2 ohs_mean1 if first==1, msymbol(o) mlabel(rimd_qui)  mlabgap(5)  || rcap uci1 lci1 ohs_mean2 if first==1,  hor xlab(14(2)22, nogrid) ylab(34(2)42, nogrid) xtitle("Pre-operative score  OHS") ytitle("Post-operative OHS") legend(off) 

bysort rimd_qui:su c_PROMS_hr_q1_score
bysort rimd_qui:su c_PROMS_hr_q2_score
********************************************************************************
*Sensitivity analysis
*(1) Outcomes of 90-day mortality and 5-year revision rates were examined 
*adjusted Risk Ratio for non-HES linked cohort N=550,910 Note we can't use Charlson:
********************************************************************************
use  "I:\Hip_data_wo_HES.dta", clear"
count 

prog1 
foreach var of varlist revised_5y dead90{	
	xi:glm `var' ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI  if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform 
	local lab: variable label `var'   
    regsave using results, tstat pval ci addlabel(outcome, "`lab'" ) append replace
}
prog2

preserve
use "I:\rr.dta", clear
metan  coef ci_lower ci_upper,  eform nooverall nowt  nobox  by(outcome3) nosubgroup favours(Better outcome  # Worse outcome ) effect("Adjusted Rate Ratio") lcols( imd_level_num) xlabel(0.8, 0.9, 1.0, 1.2, 1.4, 1.6, 1.8) xlabel(, nogrid) ylabel(, nogrid)    pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium)) graphregion(margin(0 0 0 0)) plotregion(margin(0 0 0 0)) astext(40) texts(110)  name(RR,replace) 
restore

********************************************************************************
*(2a) The main outcomes of 90-day mortality, 5-year revision rates, 6-month complications and reoperation and rehospitalisation at 1 year were additionally adjusted for pre-THR OHS where available, this reduced the sample size to N=260,427 
********************************************************************************
*Adjust for pre-op proms
use  "I:\Hip_data.dta", clear

*1. Adjusted Risk Ratio:
prog1 
foreach var of varlist c_PROMS_hr_bin  areop1_365 arehosp1_365 comps_6m_bin revised_5y   dead90{	
	xi:glm `var' ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp PROMS_hr_q1_score if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform 
	local lab: variable label `var'   
    regsave using results, tstat pval ci addlabel(outcome, "`lab'" ) append replace
}
prog2

preserve
use "I:\rr.dta", clear
metan  coef ci_lower ci_upper,  eform nooverall nowt  nobox  by(outcome3) nosubgroup favours(Better outcome  # Worse outcome ) effect("Adjusted Rate Ratio") lcols( imd_level_num) xlabel(0.8, 0.9, 1.0, 1.2, 1.4, 1.6, 1.8) xlabel(, nogrid) ylabel(, nogrid)    pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium)) graphregion(margin(0 0 0 0)) plotregion(margin(0 0 0 0)) astext(40) texts(110)  name(RR,replace) 
restore



********************************************************************************
*Sensitivity analysis check if calendar year makes a difference to main outcome:
*(2b) As the number of operations increased over the decade, year of operation 
*was included in the adjusted model
********************************************************************************
use "I:\Hip_data.dta", clear
*2. Adjusted Risk Ratio:
prog1
foreach var of varlist c_PROMS_hr_bin  areop1_365 arehosp1_365 comps_6m_bin revised_5y   dead90{	
	xi:glm `var' ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp i.year_cat if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform 
	local lab: variable label `var'   
    regsave using results, tstat pval ci addlabel(outcome, "`lab'" ) append replace
}
prog2

********************************************************************************

*4. Adjusted Risk Difference:
	
foreach var of varlist c_PROMS_hr_bin  areop1_365 arehosp1_365 comps_6m_bin revised_5y   dead90{	
	xi:glm `var' ib1.rimd_qui sex i.age_grpx  i.asa i.cBMI i.charlsongp i.year_cat if `var'!=. , fam(poisson) link(log) vce(robust)  nolog eform 
	local lab: variable label `var'   
	margins r.rimd_qui,  saving("`var'", replace) 
}

*************************************
*Combine graphs	 
foreach file in c_PROMS_hr_bin.dta  areop1_365.dta arehosp1_365.dta comps_6m_bin.dta revised_5y.dta dead90.dta{
use `file', clear
gen str outcome =  substr("`file'", 1, strlen("`file'") - 4)
save `file', replace
}

use dead90.dta, clear
append using revised_5y.dta 
append using comps_6m_bin.dta 
append using arehosp1_365.dta 
append using areop1_365.dta 
append using c_PROMS_hr_bin.dta
gen coef_rd=_margin*100
gen ci_lower_rd=_ci_lb*100
gen ci_upper_rd=_ci_ub*100
gen outcome3=""
replace outcome3="Mortality status at 90 days, N=448,184" if outcome=="dead90"
replace outcome3="Revised by 5 years, N=448,184" if outcome=="revised_5y"
replace outcome3="Complications by 6 months, N=448,184" if outcome=="comps_6m_bin"
replace outcome3="Rehospitalised by 1 year, N=448,184" if outcome=="arehosp1_365"
replace outcome3="Reoperated by 1 year, N=448,184" if outcome=="areop1_365"
replace outcome3="Oxford Hip Score MCID, N=200,522" if outcome=="c_PROMS_hr_bin"
replace outcome3="No MCID change in Oxford hip Score, N=200,522" if outcome3=="Oxford Hip Score MCID, N=200,522"	
gen imd_level_num=_m1
save "I:\rd.dta", replace
**************
use "I:\rr.dta", clear
drop outcome
rename outcome2 outcome 
merge 1:m  imd_level_num outcome using "I:\rd.dta"
gen order=.
replace order=1 if outcome=="dead90"
replace order=2 if outcome=="revised_5y"
replace order=3 if outcome=="comps_6m_bin"
replace order=4 if outcome=="arehosp1_365"
replace order=5 if outcome=="areop1_365"
replace order=6 if outcome=="c_PROMS_hr_bin"
replace coef_rd=0 if coef_rd==.
replace ci_lower_rd=0 if ci_lower_rd==.
replace ci_upper_rd=0 if ci_upper_rd==.
replace _m1=1 if _m1==.
lab define _m1 1 "Least deprived (Reference)" , add

sort order imd_level_num
metan  coef_rd ci_lower_rd ci_upper_rd,   nooverall nowt  nobox  by(outcome3) nosubgroup favours(% Better outcome  # % Worse outcome ) effect("Adjusted Risk Difference") lcols( _m1) xlabel(-2, 0,2,4) xlabel(, nogrid)  ylabel(, nogrid)   pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium))  graphregion(margin(0 0 0 0))plotregion(margin(0 0 0 0)) astext(55)  texts(110) name(RD,replace) 

metan  coef ci_lower ci_upper,  eform nooverall nowt  nobox  by(outcome3) nosubgroup favours(Better outcome  # Worse outcome ) effect("Adjusted Rate Ratio") lcols( imd_level_num) xlabel(0.8, 0.9, 1.0, 1.2, 1.4, 1.6, 1.8) xlabel(, nogrid) ylabel(, nogrid)    pointopt(msymbol(o)  msize(tiny))   ciopt( lcolor(black) lwidth(medium)) graphregion(margin(0 0 0 0)) plotregion(margin(0 0 0 0)) astext(40) texts(110)  name(RR,replace) 
graph combine RR RD , 


