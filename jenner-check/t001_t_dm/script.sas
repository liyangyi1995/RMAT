/*===============================================================================================================*
Program Name     : table_qc 
Program Path     : 
Program Language : SAS v9.4
_________________________________________________________________________________________________________________

Purpose          : QC314 RMAT Table 2
_________________________________________________________________________________________________________________

Macro Parameters
None
_________________________________________________________________________________________________________________

Program Flow     : 
_________________________________________________________________________________________________________________

Mod   Date        Name               Description
---   ---------   --------------     ----------------------------------------------------------------------------
1.0   2024-04-17  Yangyi Li        Initial version
      
*================================================================================================================*/

/*
Structure dictates that setup.sas will load all the necessary 
subroutines for libraries, etc. Note that m_init.sas (a subroutine)   
loads raw, SDTM, and ADaM as read-only, so it is safe.
S:\stprog\spstools\sasmacros\ contains most macros loaded by local routines.
*/

*%include "S:\stprog\lyl797\studies\lyl797101\analysis\_develop\utilities\setup.sas";

*libname datachk "S:\stprog\lyl797\studies\lyl797101\analysis\scratch\stats\data_check";

libname rawr    "./rawr_lib"; /* jenner-check: repointed from study path to sample data (see autoexec.sas) */
libname tfldata "./tfl_lib";  /* jenner-check: repointed from study path to a local output library */

proc format;
value agegr
	  0="n(missing)"
      1="<65"
      2="From 65 to 74"
	  3=">=75"
      ;	
value sex
	  0="n(missing)"
      1="Male"
      2="Female"
      ;
value race
	  0="n(missing)"
      1= 'American Indian or Alaska Native'
      2= 'Asian'
      3 = 'Black or African American'
      4 = 'Native Hawaiian or Other Pacific Islander'
      5 = 'White'
      6 = 'Other'
	  ;
value ethnic
	  0="n(missing)"
      1="Hispanic or Latino"
      2="Not Hispanic or Latino"
	  3="Not Stated"
	  4="Unknown"
      ;
value ecog
	  0="n(missing)"
      1= '0'
      2= '1'
      3 = '2'
      4 = '3'
      5 = '4'
      6 = '5'
	  ;	  
run;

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

data dov;
	set rawr.dov;
	if FolderName = "Screening";
	keep subject DOV_INT;
	run;

proc sort;
	by subject;
	run;

data demo1;
	set rawr.dm;
	run;

proc sort;
	by subject;
	run;

data demo;
	merge demo1 dov;
	by subject;
	BRTHDT_DATE = datepart(BRTHDT_INT);
    DOV_DATE = datepart(DOV_INT);
	age = floor(yrdif(BRTHDT_DATE, DOV_DATE, 'ACTUAL'));
	run;

data demo;
     set demo;
if age < 65 then agegrn = 1;
if 65 <= age <= 74  then agegrn = 2;
if age >= 75 then agegrn = 3;

if sex = "Male" then sexn= 1;
else if sex = "Female" then sexn= 2;

if RACEAMIND = 1 then racen= 1;
else if RACEASIAN = 1 then racen= 2;
else if RACEBLACK = 1 then racen= 3;
else if RACEHAWPAC = 1 then racen= 4;
else if RACEWHITE = 1 then racen= 5;
else racen = 6;
	  
if ethnic = "Hispanic or Latino" then ethnicn= 1;
else if ethnic = "Not Hispanic or Latino" then ethnicn= 2;
else if ethnic = "Not Stated" then ethnicn= 3;
else ethnicn= 4;

race = put(racen,race.);
agegr = put(agegrn,agegr.);
keep subject age agegr agegrn sex sexn race racen ethnic ethnicn;
run;

proc sort;
	by subject;
run;

data ecog;
	set rawr.qs_ecog;
	if FOLDER = "SCR";
    ecog_number = input(scan(QSSTAT_ECOG_STD, 1, ' -'), best.); ecog = scan(QSSTAT_ECOG_STD, 1, ' -');
    if missing(ecog_number) then do;
        ecog = "1";
        ecogn = 2;
    end;
    else do;
        if ecog_number = 0 then ecogn = 1;
        else if ecog_number = 1 then ecogn = 2;
        else if ecog_number = 2 then ecogn = 3;
        else if ecog_number = 3 then ecogn = 4;
        else if ecog_number = 4 then ecogn = 5;
        else if ecog_number = 5 then ecogn = 6;
    end;
    keep subject ecog ecogn;
run;

proc sort;
	by subject;
run;

data echo;
	set rawr.echo;
	if CVSTAT = "Yes";
	keep subject CVORRES_LVEF;
	run;

proc sort;
	by subject;
	run;

data all;
	merge trt(in=a) demo echo ecog; 
	by subject;
	if a; *only get the safety analysis set;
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
%md1 (var=age,dec1=2,dec2=1,dec3=3);
%md1 (var=CVORRES_LVEF,dec1=2,dec2=1,dec3=3);
*%md1 (var=bmibl,dec1=1,dec2=2);


%macro md2(var=,varc=);
**** count;
proc sort data=all; by trtn;run;
PROC FREQ data=all noprint;
     TABLES &var / out=&var ;
     by trtn;
     where &varc not in ('' '?');
run ;
data c&var;
     merge &var(in=a)
             tot(in=b rename=count=tot);
       by trtn;
       if a & b ;
       length col $20.;
       col=compress(put(count,3.))||' ('||compress(put(count/tot*100,4.2))||')';
proc sort;
     by &var;

proc transpose data= c&var out=t&var prefix=col;
     var col;
       id trtn;
       by &var;
run ;
data t&var;
     set t&var;
	 subseq=&var;
       %do i=1 %to 2;
           if col&i='' then col&i='  0';
       %end;
run ;
proc print ;
run;
%mend md2;
%md2 (var=agegrn,varc=agegr);
%md2 (var=sexn,varc=sex);
%md2 (var=racen,varc=race);
%md2 (var=ethnicn,varc=ethnic);
%md2 (var=ecogn,varc=ecog);

proc format;
     value term
	   0='Age (years)'
	   1='Age (group)'
       2='Sex'
       3='Race'
       4='Ethnicity'
       5='Ecog'
	   6='LVEF'
       ;
run ;

data final;
     set tagegrn(in=a1)
		 tage(in=a0)
         tsexn(in=a2)
         tracen(in=a3)
         tethnicn(in=a4)
		 tecogn(in=a5)
		 tCVORRES_LVEF(in=a6);
     length col_1 $80 ;
       if a0 then seq=0;
	   else if a1 then do; seq=1; col_1=put(agegrn, agegr.); end;
       else if a2 then do; seq=2; col_1=put(sexn, sex.); end;
       else if a3 then do; seq=3; col_1=put(racen, race.); end;
       else if a4 then do; seq=4; col_1=put(ethnicn, ethnic.); end;
       else if a5 then do; seq=5; col_1=put(ecogn, ecog.); end;
       else if a6 then seq=6;

stat = put(seq, term.);
rename 	   col1 = line2
		   col2 = line3
		   col9 = Total
		   col_1 = desc;
keep col1 col2 subseq stat col9 seq col_1;
run;
 
proc sort; by seq subseq;run ;

data tfldata.t_dm;
    retain stat desc line2 line3 total;
    set final;
	keep stat desc line2 line3 total;
run;

