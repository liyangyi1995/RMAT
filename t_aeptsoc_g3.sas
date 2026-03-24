/*===============================================================================================================*
Program Name     : table_qc 
Program Path     : 
Program Language : SAS v9.4
_________________________________________________________________________________________________________________

Purpose          : QC ASH IMP314 Table 5
_________________________________________________________________________________________________________________

Macro Parameters 
None
_________________________________________________________________________________________________________________

Program Flow     : 
_________________________________________________________________________________________________________________

Mod   Date        Name               Description
---   ---------   --------------     ----------------------------------------------------------------------------
1.0   2025-03-04  Yangyi Li        Initial version
      
*================================================================================================================*/

/*
Structure dictates that setup.sas will load all the necessary 
subroutines for libraries, etc. Note that m_init.sas (a subroutine)   
loads raw, SDTM, and ADaM as read-only, so it is safe.
S:\stprog\spstools\sasmacros\ contains most macros loaded by local routines.
*/

*%include "S:\stprog\lyl797\studies\lyl797101\analysis\_develop\utilities\setup.sas";

*libname datachk "S:\stprog\lyl797\studies\lyl797101\analysis\scratch\stats\data_check";

libname rawr "S:\stprog\lyl314\studies\lyl314101\analysis\Lugano_2025\data\raw" access = read;
libname tfldata "S:\stats\IMPT314-101\Yangyi's QC\Lugano\Result";

data naive;
	set rawr.ds_elig;
	if DSCAR_ELIG = "CAR T Naïve" or DSCAR2_ELIG = "Refractory disease or relapse within one year of first line therapy (second line)" or DSCAR2_ELIG = "CAR T Naïve after at least two or more prior lines of treatment";
	keep subject DSCAR_ELIG DSCAR2_ELIG;
	run;

proc sort;
	by subject;
	run;

data ex;
	set naive;
	if DSCAR2_ELIG = "Refractory disease or relapse within one year of first line therapy (second line)" then do;
		trt = "2L"; trtn = 1;
	end;
	if DSCAR_ELIG = "CAR T Naïve" or DSCAR2_ELIG = "CAR T Naïve after at least two or more prior lines of treatment" then do;
		trt = "3L"; trtn = 2;
	end;
	if trt > '';
	keep subject trt trtn;
	run;

data leuka;
	set rawr.leuka;
	if LEUKAACT = "Completed";
	keep subject;
	run;

proc sort;
	by subject;
	run;

data ex1;
	set rawr.ex;
	ecstdt = input(compress(EXSTDT_RAW),date9.);
    ecstdtc = put(ecstdt,yymmdd10.);
	keep subject trt trtn ecstdt ecstdtc;
	run;

proc sort;
	by subject;
	run;

data trt; 
	merge ex(in=b) ex1(in=a);
	by subject;
	if a and b;
	if trt ne '' and subject ne "591-0204" and subject ne "591-0207";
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

data teae;
	set rawr.ae;
	aestdt = input(compress(AESTDT_RAW),date9.);
	aestdtc = put(aestdt,yymmdd10.);
	grade = input(scan(AESEV_STD, 2, " "), best.);
	if AETERM > "" and AETERM_PT = "" then do;
	AETERM_PT = "Uncoded";
	AETERM_SOC = "Uncoded";
	end;
	keep subject AETERM_PT AETERM aestdt aestdtc AETERM_SOC grade;
run; 

proc sort;
	by subject;
run;

data anal;
	merge trt(in=a) teae;
	by subject;
	if a;
run;

data anal;
	set anal;
	output;
	trt="Total";
	trtn=9;
	output;
run;

data anal1;
    set anal;
    if satdt ne . then 
        min_date = min(ecstdt + 90, satdt);
    else 
        min_date = ecstdt + 90;
    if min_date >= aestdt >= ecstdt;
run;


***** total # for each treatment abd each stagegrp;
proc sql noprint;
create table tot as
select distinct trt, trtn, count(distinct subject) as count
from anal where trtn >. group by trt order by trt;
quit;

data _null_;
     set tot;
         call symput('tot'||strip(put(trtn,best.)),strip(put(count,best.)));
run ;
%put &tot1 &tot2 &tot9;

proc sql noprint;
create table teae as
select distinct trt, trtn, count(distinct subject) as num, 1 as ord
from anal1 where trtn >. and AETERM >'' and grade >=3 group by trt order by trt;

create table aesoc as
select distinct trt, trtn, AETERM_SOC, count(distinct subject) as num, 2 as ord
from anal1 where trtn >. and AETERM >'' and grade >=3 group by trt, AETERM_SOC order by trt, AETERM_SOC;

create table aept as
select distinct trt, trtn, AETERM_SOC, AETERM_PT, count(distinct subject) as num, 2 as ord
from anal1 where trtn >. and AETERM >'' and grade >=3 group by trt, AETERM_PT order by trt, AETERM_PT;
quit;

data part1;
	set teae aesoc aept;
run;

proc sort data = part1;
	by trtn ord AETERM_SOC AETERM_PT;
run;

proc sort data = tot;
	by trtn;
run;

data part2;
	merge part1(in=a) tot;
	by trtn;
	if a;
	length pct $200.;
	pct=put(num, 4.)||" ("||strip(put(100*num/count,6.1))||")";
	run;
proc sort data=part2; by ord AETERM_SOC AETERM_PT trtn;run;

proc transpose data=part2 out=all;
	by ord AETERM_SOC AETERM_PT;
	var pct;
	id trt;
	run;
proc sort data=all; by AETERM_SOC AETERM_PT;run;

data ordsoc;
	set aesoc;
	if trtn=9;
	ordsocn=num;
	keep AETERM_SOC ordsocn;
run;
proc sort data=ordsoc; by AETERM_SOC ;run;

data all_t;
	merge all ordsoc;
	by AETERM_SOC;
	if ord=1 then ordsocn=999;
	ordpt = input(scan(total,1,"("),best.);
run;

proc sort;
	by descending ordsocn AETERM_SOC descending ordpt;
run;

data tfldata.table_aeptsoc_g3;
	 retain ord AETERM_PT total;
     set all_t;
run;













