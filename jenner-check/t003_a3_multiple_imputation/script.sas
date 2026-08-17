/* Adapted from A3_Create_Multiple_imputations.sas (dvdsb/Time.diagnosis.start.treatment.ColoRectalCancer)
   Original script reads the derived analysis dataset ny.X210706 (built from restricted
   Swedish national registry data, CRCBaSe, that cannot be shared per the study's ethics
   approval - individual patient-level data is never available outside the source
   institution). This bundle substitutes a small synthetic cohort with the same variable
   names/coding used by the original script's `keep` list for the imputation model, and
   keeps the PROC MI FCS specification (discrim/reg methods per variable, same CLASS
   list) unmodified other than a smaller NIMPUTE for a fast sample run. */

data X;
  input lopnr sex asa_class neoadj_ct neoadj_rt location surgery_hospital
        utbildning uicc_final bcntry ct cn cm pt_cat pn pm
        cci_weighted DispInkKE04_c BMIc year_c diagagec A2_konv A2_lapa lung
        Time_Diag_OP_c;
  datalines;
1 1 2 0 0 1 1 2 2 1 1 1 1 2 1 1 0 -0.05 0.3 -0.1 0 . 0 0 5
2 2 . 0 0 1 2 3 3 1 1 2 1 3 1 1 1 0.10 -0.2 0.4 0 . 1 0 12
3 1 3 1 . 2 1 2 . 1 1 1 1 2 1 1 2 -0.30 0.5 -0.2 1 1 1 0 3
4 2 2 0 0 1 3 1 2 2 2 1 1 1 1 1 0 . -0.1 0.2 0 . 0 1 8
5 1 . 1 0 2 1 3 4 1 2 2 1 3 1 1 3 0.20 0.4 -0.3 1 1 1 0 20
6 2 1 0 0 1 2 2 . 2 1 1 1 2 1 1 1 -0.10 -0.4 . 0 . 0 0 6
7 1 2 0 1 2 1 . 3 1 1 2 1 3 2 1 . 0.05 0.2 0.1 1 1 1 0 14
8 2 3 1 0 1 3 1 2 2 2 1 2 2 1 1 2 -0.20 . 0.3 0 . 0 0 9
9 1 2 0 0 2 1 2 4 . 2 2 1 3 1 1 0 0.15 0.1 -0.1 1 0 1 1 18
10 2 . 0 0 1 2 3 2 1 1 1 1 2 1 1 1 -0.05 -0.3 0.2 0 . 0 0 7
11 1 1 0 0 2 1 2 3 1 1 1 . 2 1 1 . . 0.3 -0.2 1 1 1 0 11
12 2 2 1 0 1 3 1 . 2 2 2 1 3 1 1 2 0.25 -0.1 0.4 0 . 0 1 5
13 1 3 0 0 2 1 3 4 1 2 2 2 3 2 1 0 -0.15 0.2 -0.3 1 1 1 0 16
14 2 2 0 1 1 2 2 2 1 1 1 1 2 1 1 1 0.05 . 0.1 0 . 0 0 4
15 1 . 0 0 2 1 2 3 1 1 2 1 2 1 1 3 -0.25 0.4 -0.4 1 0 1 0 22
16 2 1 1 0 1 3 1 2 2 2 1 1 1 1 1 0 0.10 -0.2 0.3 0 . 0 1 6
;
run;

proc sort data = X; by lopnr ;
run;
data X ; set X ;
if asa_class = 5 then asa_class = 4 ;
run;
proc sort data=X; by lopnr ;
run;

/* Multiple imputations */
data MP ; set X ;
keep lopnr sex asa_class neoadj_ct neoadj_rt
location surgery_hospital
utbildning uicc_final  bcntry
ct cn cm pt_cat pn pm
cci_weighted DispInkKE04_c
BMIc year_c diagagec A2_konv A2_lapa lung
Time_Diag_OP_c ;
run;
/* 5 imputations (source script uses 50; reduced for a fast sample run) */
proc mi data=MP seed=1347 nimpute=5 out=IMP noprint;
   class 	sex uicc_final asa_class
				neoadj_ct neoadj_rt bcntry
  										 	utbildning pt_cat
											a2_lapa lung ;
   fcs nbiter=10 discrim(sex/ classeffects=include)
   				discrim(uicc_final/ classeffects=include)
   				discrim(pt_cat/ classeffects=include)
				discrim(asa_class/classeffects=include)
   				discrim(neoadj_ct/classeffects=include)
				discrim(neoadj_rt/classeffects=include)
				discrim(bcntry/classeffects=include)
				discrim(utbildning/classeffects=include)
				discrim(a2_lapa/classeffects=include)
				discrim(lung/ classeffects=include)
				reg(BMIc)
				reg(diagagec)
				reg(cci_weighted)
				reg(DispInkKE04_c)
				reg(year_c)
				reg(Time_Diag_OP_c) ;
   	var lopnr sex asa_class neoadj_ct neoadj_rt
location surgery_hospital
utbildning uicc_final  bcntry
ct cn cm pt_cat pn pm
cci_weighted DispInkKE04_c
BMIc diagagec year_c a2_lapa
lung Time_Diag_OP_c ;
run;
proc sort data = IMP ;
by lopnr _imputation_ ; run;

proc print data=IMP(obs=20) noobs;
var _Imputation_ lopnr sex asa_class BMIc diagagec cci_weighted;
title "Multiple imputation sample (synthetic cohort, adapted from A3_Create_Multiple_imputations.sas)";
run;

proc means data=IMP n nmiss mean std maxdec=2;
class _Imputation_;
var BMIc diagagec cci_weighted DispInkKE04_c;
title "Post-imputation summary by imputation (confirms no missing values remain)";
run;
