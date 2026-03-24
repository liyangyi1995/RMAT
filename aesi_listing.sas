/*===============================================================================================================*
Program Name     : table_qc 
Program Path     : 
Program Language : SAS v9.4
_________________________________________________________________________________________________________________

Purpose          : QC AESI listing
_________________________________________________________________________________________________________________

Macro Parameters 
None
_________________________________________________________________________________________________________________

Program Flow     : 
_________________________________________________________________________________________________________________

Mod   Date        Name               Description
---   ---------   --------------     ----------------------------------------------------------------------------
1.0   2025-04-22  Yangyi Li        Initial version(DSCAR2_ELIG = "Refractory disease or relapse within one year of first line therapy (second line)")
      
*================================================================================================================*/

/*
Structure dictates that setup.sas will load all the necessary 
subroutines for libraries, etc. Note that m_init.sas (a subroutine)   
loads raw, SDTM, and ADaM as read-only, so it is safe.
S:\stprog\spstools\sasmacros\ contains most macros loaded by local routines.
*/ 
*%include "S:\stprog\lyl797\studies\lyl797101\analysis\_develop\utilities\setup.sas"; 

*libname datachk "S:\stprog\lyl797\studies\lyl797101\analysis\scratch\stats\data_check";

libname rawr "S:\stprog\lyl314\studies\lyl314101\analysis\_develop\data\raw" access = read;
libname tfldata "S:\stats\IMPT314-101\Yangyi's QC\RMAT2025\Result";

data ex1;
	set rawr.ex;
	keep subject EXDOSE EXSTDT_RAW;
	run;

proc sort;
	by subject;
	run;

data naive;
	set rawr.ds_elig; 
	if DSCAR_ELIG = "CAR T Naïve" or DSCAR2_ELIG = "CAR T Naïve after at least two or more prior lines of treatment";
	keep subject;
	run;

proc sort;
	by subject;
	run;

data ex;
	set ex1;
	if subject ne "591-0204";
	ecstdt = input(compress(EXSTDT_RAW),date9.);
    ecstdtc = put(ecstdt,yymmdd10.);
	keep subject trt trtn ecstdt ecstdtc;
	run;

data sat;
	set rawr.cm_therpst;
    satdt = input(compress(CMSTDT_RAW),date9.);
    satdtc = put(satdt,yymmdd10.);
    /*exstdtc=catx("T", put(exstdt,yymmdd10.),compress(ecsttim));
	exstdtm=input(exstdtc,E8601dt.);*/
	format satdt date9. /*exstdtm datetime15.*/;
	keep subject satdt satdtc /*exstdtm exstdtc*/;

proc sort;
	by subject satdt;
run;

data sat;
	set sat;
	by subject satdt;
	if first.subject;
run;

data ae;
	set rawr.ae;
	if AETERM_PT in ("Cytokine release syndrome" "Immune effector cell-associated neurotoxicity syndrome") or AETERM_SOC = "Infections and infestations";
	keep subject AETERM_PT AETERM_SOC AESEV;
	run;

proc sort;
	by subject;
	run;

data comb;
	merge ex naive(in=a) ae(in=b);
	by subject;
	if a and b;
	run;

data eot;
	set rawr.ds_eot;
	keep subject DSDECOD_EOT;
	run;

proc sort;
	by subject;
	run;

data leuka;
	set rawr.leuka;
	if LEUKASTAT = "Yes";
	keep subject;
	run;

proc sort;
	by subject;
	run;

data final;
	merge leuka(in=a) naive(in=b) eot;
	by subject;
	if a and b;
	run;










