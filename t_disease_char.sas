/*===============================================================================================================*
Program Name     : table_qc 
Program Path     : 
Program Language : SAS v9.4
_________________________________________________________________________________________________________________

Purpose          : QC314 RMAT Table 3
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

data naive;
	set rawr.ds_elig;
	if DSCAR_ELIG = "CAR T Naïve" or DSCAR2_ELIG = "Refractory disease or relapse within one year of first line therapy (second line)" or DSCAR2_ELIG = "CAR T Naïve after at least two or more prior lines of treatment";
	keep subject DSCAR_ELIG DSCAR2_ELIG;
	run;

proc sort;
	by subject;
	run;

data ex1;
	set naive;
	run;

data ex;
	set ex1;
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

data ex3;
	set rawr.ex;
	keep subject EXDOSE EXSTDT_INT;
	run;

proc sort;
	by subject;
	run;

data trt; 
	merge ex(in=b) ex3(in=a);
	by subject;
	if a and b and subject not in ("591-0204");
run;

data history;
	set rawr.mh_ca;
	length MHIPI MHBUL Term $100;
	if MHTYPE_CAID > '' then Term = MHTYPE_CAID;
	else Term = MHTERM_CA;

	if MHIPI_CASE = "0-1 - Low" then MHIPI = "<3";
	else if MHIPI_CASE = "2 - Low-intermediate" then MHIPI = "<3";
	else if MHIPI_CASE = "3 - High-intermediate" then MHIPI = ">=3";
	else if MHIPI_CASE = "4-5 - High" then MHIPI = ">=3";
	else if MHIPI_CASE = "Unknown" then MHIPI = "Unknown";
	else MHIPI = "Missing";

	if MHBUL_CASE = "Yes" and MHBULORRES_CASE = ">10 cm" then MHBUL = "Yes(>10 cm)";
	else if MHBUL_CASE = "Unknown" then MHBUL = "Unknown";
	else MHBUL = "No";

	keep subject Term MHSTAGE_CASE MHREL_CASE MHREF_CASE MHDT_CAID_INT MHIPI MHBUL MHDT_CAID_INT;
	run;

proc sort;
	by subject;
	run;

data ldh;
	set rawr.lb_ldh;
	if FolderName = "Day -5";
	keep subject FolderName LBORRES_LDH;
	run;

proc sort data=ldh;
    by subject descending LBORRES_LDH;
run;

data ldh_highest;
    set ldh;
    by subject;
    if FIRST.subject; 
run;

data ldh_ULN;
	set rawr.lab;
	if AnalyteName = "Lactate Dehydrogenase";
	keep subject LabHigh;
	run;

proc sort nodupkey;
	by subject;
	run;

data ldh_c;
	merge ldh_highest(in=a) ldh_ULN;
	by subject;
	if a;
	if LBORRES_LDH = . then result = "Missing";
	else if LBORRES_LDH > LabHigh then result = "> ULN";
	else if LBORRES_LDH <= LabHigh then result = "<= ULN";
	keep subject LBORRES_LDH result;
	run;

data number;
	set rawr.cm_therpre;
	keep subject CMTRTSET_E;
	run;
 
proc sort data=number out=sorted_number nodupkey;
    by subject CMTRTSET_E;
run;

proc sql;
    create table count_unique as
    select subject, count(CMTRTSET_E) as count
    from sorted_number
    group by subject;
quit;

data tlb;
    set rawr.tu_tlb;
    if tuldia_tlb = '' then tuldia_tlb = 0.5;
    if tusdia_tlb = '' then tusdia_tlb = 0.5;
    spd = tuldia_tlb * tusdia_tlb * 100;
    keep subject spd;
run;

proc summary data=tlb nway;
    class subject;
    var spd;
    output out=spd_summary (drop=_type_ _freq_) sum=spd;
run;

data all1;
	merge trt(in=a) history ldh_c count_unique spd_summary; 
	by subject;
	if a; *only get the safety analysis set;
	time_since_diagnosis = yrdif(datepart(MHDT_CAID_INT), datepart(EXSTDT_INT), 'ACTUAL'); 
run;

data all;
	set all1;
	length type $10;
	if MHREL_CASE = "Yes" then type = "Relapsed";
	else if MHREF_CASE = "Yes" then type = "Refractory";
	run;

data all;
	set all;
	output; 
	trt = "Total";
	trtn = 9;
	output;
run;

***** total # for each treatment abd each stagegrp;
proc freq data=all noprint ;
     table  trtn / out=tot(where=(trtn>.));
run ;

data _null_;
     set tot;
         call symput('tot'||strip(put(trtn,best.)),strip(put(count,best.)));
run ;
%put &tot1 &tot2 &tot9;

%macro md1(var=,dec1=,dec2=,dec3=);
proc sort data=all; by trtn;run;
proc means data=all noprint;
     var &var;
       by trtn;
     output out=&var n=n1 mean=mean1 std=std1 stderr=se1 median=median1 min=min1 max=max1 ;
run;

data &var ;
     set &var;
       by trtn;
     length nc meansdc medianc minc minc maxc   $20;
     nc        = compress(put(n1 ,3.));
     meanc   = compress(put(mean1 ,7.&dec1));
	 sdc = compress(put(std1 ,7.&dec3));
     medianc   = compress(put(median1 ,7.&dec1));
     minc   = compress(put(min1 ,7.&dec2));
	 maxc   = compress(put(max1 ,7.&dec2));
proc sort;
     by trtn;
run;

proc transpose data=&var out=t&var prefix=col;
     var nc meanc sdc medianc minc maxc ;
     id trtn;
run;
data t&var. ;
     set t&var;
     if _name_ = "nc"    then subseq = 1;
     if _name_ = "meanc" then subseq = 2;
	 if _name_ = "sdc" then subseq = 3;
     if _name_ = "medianc"  then subseq = 4;
	 if _name_ = "minc" then subseq = 5;
     if _name_ = "maxc"  then subseq = 6;

     length col_1 $80;
     if subseq = 1 then col_1 = 'N' ;
	 else if subseq = 2 then col_1 = 'Mean' ;
	 else if subseq = 3 then col_1 = 'SD' ;
     else if subseq = 4 then col_1 = 'Median' ;
	 else if subseq = 5 then col_1 = 'Min' ;
     else if subseq = 6 then col_1 = 'Max' ;
*proc print;
run;

%mend md1;
%md1 (var=time_since_diagnosis,dec1=2,dec2=1,dec3=3);
%md1 (var=LBORRES_LDH,dec1=1,dec2=0,dec3=2);
%md1 (var=count,dec1=1,dec2=0,dec3=2);
%md1 (var=spd,dec1=2,dec2=1,dec3=3);

proc sql;
create table sm1 as
select distinct count(distinct subject) as num1, trtn, trt, Term as cat,0 as ord
from all
group by trtn, Term
order by trtn, Term;

create table sm2 as
select distinct count(distinct subject) as num1, trtn, trt, type as cat, 1 as ord
from all 
group by trtn, type
order by trtn, type;

create table sm3 as
select distinct count(distinct subject) as num1, trtn, trt, MHSTAGE_CASE as cat, 2 as ord
from all where MHSTAGE_CASE > ''
group by trtn, MHSTAGE_CASE
order by trtn, MHSTAGE_CASE;

create table sm4 as
select distinct count(distinct subject) as num1, trtn, trt, MHIPI as cat, 3 as ord
from all where MHIPI > ''
group by trtn, MHIPI
order by trtn, MHIPI;

create table sm5 as
select distinct count(distinct subject) as num1, trtn, trt, MHBUL as cat, 4 as ord
from all where MHBUL > ''
group by trtn, MHBUL
order by trtn, MHBUL;

create table sm6 as
select distinct count(distinct subject) as num1, trtn, trt, result as cat, 5 as ord
from all 
group by trtn, result
order by trtn, result;
quit;

data final0;
	set sm:;
run;

proc sort;
	by trtn ;
run;

data final0;
	merge final0 tot;
	by trtn;
	length pct $200.;
	pct=put(num1, 4.)||" ("||strip(put(100*num1/count,6.1))||")";
run;

proc sort;
	by ord cat trtn;
run;

proc transpose data=final0 out=tfinal0 prefix=col;
   by ord cat;
   id trtn;
   var pct;
run;

proc format;
     value term
	   0='Diagnosis at Study Entry'
	   1='Disease Type'
       3='IPI Score at Study Entry'
       2='Stage at Study Entry'
       4='Bulky Disease'
       5='Lactate Dehydrogenase at Pre-LDC (U/L)'
	   6='Number of Prior Lines of Systemic Anti-Cancer Therapy'
	   7='Time since Initial Diagnosis'
	   8='spd'
       ;
run ;

data final;
     set tfinal0(in=a0)
         tLBORRES_LDH(in=a5)
		 tcount(in=a6)
		 ttime_since_diagnosis(in=a7)
		 tspd(in=a8);
     length col_1 $80 ;
       if a0 then do; seq=ord; col_1=cat; end;
       else if a5 then do; seq=5; end;
       else if a6 then seq=6;
	   else if a7 then do; seq=7; end;
	   else if a8 then do; seq=8; end;

stat = put(seq, term.);
rename 	   col1 = line2
		   col2 = line3
		   col9 = Total
		   col_1 = desc;
keep col1 col2 subseq stat col9 seq col_1;
run;
 
proc sort; by seq subseq;run ;

data tfldata.table3;
    retain stat desc line2 line3 total;
    set final;
	keep stat desc line2 line3 total;
run;

