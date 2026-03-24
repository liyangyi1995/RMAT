/*===============================================================================================================*
Program Name     : table_qc 
Program Path     : 
Program Language : SAS v9.4
_________________________________________________________________________________________________________________

Purpose          : QC IMP314 RMAT table 10.2
_________________________________________________________________________________________________________________

Macro Parameters 
None
_________________________________________________________________________________________________________________

Program Flow     : 
_________________________________________________________________________________________________________________

Mod   Date        Name               Description
---   ---------   --------------     ----------------------------------------------------------------------------
1.0   2025-04-17  Yangyi Li        Initial version
      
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

data teae;
	set rawr.ae;
	if AESER = "Yes";
	aestdt = input(compress(AESTDT_RAW),date9.);
	aestdtc = put(aestdt,yymmdd10.);
	grade = input(scan(AESEV_STD, 2, " "), best.);
	if AETERM > "" and AETERM_PT = "" then do;
	AETERM_PT = "Uncoded";
	AETERM_SOC = "Uncoded";
	end;
	keep subject AETERM_PT AETERM aestdt aestdtc grade;
run; 

proc sort data=teae;
	by subject AETERM_PT grade;
run;

proc sort data=teae out=teae0;
	by subject grade;
run;

data trt0;
	set teae0;
	by subject grade;
	if last.subject;
	trt_all = cats("Grade ",strip(put(grade,best.)));
	trtn_all= grade;
	keep subject trt_all trtn_all;
	run;
proc sort data=trt0;
	by subject;
run;

data trt;
	set teae;
	by subject AETERM_PT grade;
	if last.AETERM_PT;
	trt = cats("Grade ",strip(put(grade,best.)));
	trtn = grade;
	keep subject AETERM_PT trt trtn;
	run;

	proc sort;
	by subject AETERM_PT;
run;
proc sort data=teae;
	by subject AETERM_PT;
run;

data anal0;
merge  trt teae(in=a) ;
by subject AETERM_PT;
if a;
run;

data anal;
	merge ex(in=a) sat anal0(in=b) naive(in=c) trt0;
	by subject;
	if a and b and c;
	run;

data anal1;
    set anal;
    if satdt ne . then 
        min_date = min(ecstdt + 90, satdt);
    else 
        min_date = ecstdt + 90;
    if min_date >= aestdt >= ecstdt;
run;

data anal2;
	set anal1;
	output;
   trt_all="Total";
   trtn_all=9;
   output;
	run;

data anal3;
	set anal2;
	output;
   trt="Total";
   trtn=9;
   output;
	run;

proc sql noprint;

create table grade0 as
select distinct trtn_all, trt_all, count(distinct subject) as num, 0 as ord
from anal2 group by trt_all order by trt_all;

create table grade1 as
select distinct AETERM_PT, count(distinct subject) as grade1
from anal3 where trtn = 1 group by AETERM_PT order by AETERM_PT;

create table grade2 as
select distinct AETERM_PT, count(distinct subject) as grade2
from anal3 where trtn = 2 group by AETERM_PT order by AETERM_PT;

create table grade3 as
select distinct AETERM_PT, count(distinct subject) as grade3
from anal3 where trtn = 3 group by AETERM_PT order by AETERM_PT;

create table grade4 as
select distinct AETERM_PT, count(distinct subject) as grade4
from anal3 where trtn = 4 group by AETERM_PT order by AETERM_PT;

create table grade5 as
select distinct AETERM_PT, count(distinct subject) as grade5
from anal3 where trtn = 5 group by AETERM_PT order by AETERM_PT;

create table grade6 as
select distinct AETERM_PT, count(distinct subject) as total
from anal3 where trtn = 9 group by AETERM_PT order by AETERM_PT;
quit;
	
data final;
	merge grade1-grade6;
	by AETERM_PT;
	run;

proc transpose data = grade0 out=grade_;
var num;
id trt_all;
run;

data final1;
	set grade_ final;
	run;

proc sort;
	by descending total;
	run;

data tfldata.adr_3L;
     set final1;
run;













