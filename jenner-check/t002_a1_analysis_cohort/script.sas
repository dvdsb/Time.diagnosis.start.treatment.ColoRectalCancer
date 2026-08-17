/* Adapted from A1_analys_set_derivation.sas (dvdsb/Time.diagnosis.start.treatment.ColoRectalCancer)
   Original script reads Ea_scrcr from dat.Ea_scrcr_20210608, a Swedish colorectal cancer
   registry (SCRCR) extract living on a restricted VPN-only server (H:\Data\Original) that
   cannot be shared per the study's ethics approval (individual patient-level clinical
   records are never public per the README). This bundle substitutes a small synthetic
   registry table with the same columns/coding the original inclusion/exclusion logic
   expects, and keeps the derivation logic (I1/I2/E3/E4 flags, lopnr_cnter BY-group
   counter, and the FlowChart1..FlowFinal funnel) unmodified from the source script. */

data Ea_scrcr;
  input lopnr diagdate_scrcr :yymmdd10. proceduredate :yymmdd10.
        location procedure emergency_surgery curative_proc palliative cm procedure_type;
  format diagdate_scrcr proceduredate yymmdd10.;
  datalines;
1 2009-03-01 2009-03-15 1 1 1 1 0 0 3
2 2010-05-10 2010-05-20 2 1 1 1 0 0 3
3 2011-07-04 2011-08-10 1 1 2 1 0 0 3
4 2012-01-20 2012-02-01 2 1 1 0 0 0 3
5 2013-09-09 2013-09-25 1 1 1 1 0 2 3
6 2014-02-14 2014-02-28 3 1 1 1 0 0 3
7 2015-06-06 2015-06-20 1 1 1 1 1 0 3
8 2016-08-08 2016-08-22 2 1 1 1 0 0 1
9 2009-11-11 2009-11-30 1 1 2 0 0 0 3
10 2010-04-04 2010-04-18 2 1 1 1 0 0 3
11 2011-12-12 2011-12-28 1 1 1 1 0 0 2
12 2012-06-06 2012-06-20 2 1 1 1 0 0 3
13 2013-03-03 2013-03-17 1 1 1 1 0 0 3
14 2014-10-10 2014-10-24 2 1 1 1 0 0 3
15 2015-01-01 2015-01-15 1 1 1 1 0 0 3
16 2016-05-05 2016-05-19 2 1 1 1 0 0 3
17 2009-07-07 2009-07-21 1 1 1 1 0 0 3
18 2010-09-09 2010-09-23 2 1 1 1 0 0 4
19 2011-04-04 2011-04-18 1 1 1 1 0 0 3
20 2012-08-08 2012-08-22 2 1 1 1 0 0 3
;
run;

data Ea_scrcr2 ; set Ea_scrcr;
keep lopnr  diagdate_scrcr  proceduredate
		location /* 1:kolon, 2: rektum */
		procedure  /* 1=Yes, 0=No*/
	 emergency_surgery      /* 1: Planned, 2: Emergent*/
	 curative_proc     /*0=No, 1=Yes, 2=Unclear, 3=Unknown*/
	 palliative      /* 0=No, 1=Yes */
	cm
	procedure_type ;
run;
proc sort data=Ea_scrcr2; by lopnr diagdate_scrcr; run;
data Ea_scrcr3 ; set Ea_scrcr2;
by lopnr diagdate_scrcr;
/* If Emergency surgery = NO and Curative procedure not NO : Include
(this means that if there is elective surgery AND missing on curative intent, the patient will be included)
 If Emergency surgery = YES OR Curative procedure =  NO : Exclude */
if emergency_surgery = 1 & curative_proc ne 0 then I1= 1;
if emergency_surgery = 2 OR curative_proc = 0 then I1= 0;
	if location in (1, 2) then I2 = 1 ;
	if location ~in (1, 2) then I2 = 0 ;
		if	procedure_type in (1, 2, 4) then E3 = 1;
		if	procedure_type in (3, .) then E3 = 0;
			if cm = 2 then E4 = 1 ;
			if cm ne 2 then E4 = 0 ;
lopnr_cnter +1 ; if first.lopnr then lopnr_cnter=1;
keep lopnr diagdate_scrcr proceduredate
		I1 I2 E3 E4 lopnr_cnter location;
run;
proc sort; by lopnr diagdate_scrcr; run;

/*_____________________________________________________________________________________	*/
/* Inclusion criteria:
I1. -	Elective abdominal surgery with a curative intent in Sweden during 2008-2016.
I2. -	Colon cancer or rectal cancer.
Exclusion criteria:
E1. -	Emergency surgery
E3. -	Local tumour excision.
E4. -	Metastasized disease at diagnosis. */
data FlowChart1; set Ea_scrcr3 ;
run;
data FlowChart2; set FlowChart1;
if I2 = 1 ;
run;
data FlowChart3; set FlowChart2;
if I1 = 1 ;
run;
data FlowChart4; set FlowChart3;
if E4 = 0 ;
run;
data FlowChart5; set FlowChart4;
if E3 = 0 ;
run;
proc sort data = FlowChart5 nodupkey;
by lopnr  ; run;
data FlowFinal; set FlowChart5;
SET = 1 ;
year_ = year(diagdate_scrcr) ;
keep lopnr lopnr_cnter SET diagdate_scrcr year_ ;
run;

proc print data=FlowFinal noobs;
format diagdate_scrcr yymmdd10.;
title "Analysis-set derivation funnel result (synthetic sample, adapted from A1_analys_set_derivation.sas)";
run;

proc sql;
title "Row counts through the inclusion/exclusion funnel";
select 1 as ord, "Ea_scrcr" as step, count(*) as n from Ea_scrcr
union
select 2, "FlowChart2 (I2=1)", count(*) from FlowChart2
union
select 3, "FlowChart3 (I1=1)", count(*) from FlowChart3
union
select 4, "FlowChart4 (E4=0)", count(*) from FlowChart4
union
select 5, "FlowChart5 (E3=0)", count(*) from FlowChart5
union
select 6, "FlowFinal (deduped)", count(*) from FlowFinal
order by ord;
quit;
