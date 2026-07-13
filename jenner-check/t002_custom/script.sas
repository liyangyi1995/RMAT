/*===============================================================================================================*
Program Name     : table_qc 
Program Path     : 
Program Language : SAS v9.4
_________________________________________________________________________________________________________________

Purpose          : QC314 custom listings check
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

data death;
	set rawr.dd;
	keep subject DDDTCOL_RAW;
	run;

proc sort;
	by subject;
	run;

data death1;
	merge ex(in=a) death(in=b);
	by subject;
	if a and b;
	run;

data ae;
	set rawr.ae;
	if AESEV = "Grade 5 - Death";
	run;

proc sort;
	by subject;
	run;


	
