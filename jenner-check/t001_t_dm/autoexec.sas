/* cap input rows for the captured run */
options obs=100 nodate nonumber;

/* --- Sample input data for the t_dm demographics QC table ---
   The upstream program reads clinical raw datasets from a study-specific
   Windows libname (rawr) that is not portable. This autoexec stands up a
   local `rawr` library with a small, representative sample so the program's
   own reporting logic (PROC FORMAT / FREQ / MEANS / TRANSPOSE and the
   %md1/%md2 macros) runs unchanged. `tfldata` is redirected to WORK.
   Eligibility strings match the exact values the program filters on
   (including "CAR T Naïve" with the diaeresis). */
options dlcreatedir;
libname rawr    "./rawr_lib";
libname tfldata "./tfl_lib";

/* ds_elig: CAR-T eligibility -> 2L/3L cohort assignment */
data rawr.ds_elig;
    length subject $12 DSCAR_ELIG DSCAR2_ELIG $80;
    subject="591-0201"; DSCAR_ELIG="CAR T Naïve";  DSCAR2_ELIG=""; output;
    subject="591-0202"; DSCAR_ELIG="Other"; DSCAR2_ELIG="Refractory disease or relapse within one year of first line therapy (second line)"; output;
    subject="591-0203"; DSCAR_ELIG="Other"; DSCAR2_ELIG="CAR T Naïve after at least two or more prior lines of treatment"; output;
    subject="591-0205"; DSCAR_ELIG="CAR T Naïve";  DSCAR2_ELIG=""; output;
    subject="591-0206"; DSCAR_ELIG="Other"; DSCAR2_ELIG="Refractory disease or relapse within one year of first line therapy (second line)"; output;
    subject="591-0207"; DSCAR_ELIG="Other"; DSCAR2_ELIG="CAR T Naïve after at least two or more prior lines of treatment"; output;
run;

/* leuka: leukapheresis completion */
data rawr.leuka;
    length subject $12 LEUKAACT $20;
    subject="591-0201"; LEUKAACT="Completed"; output;
    subject="591-0202"; LEUKAACT="Completed"; output;
    subject="591-0203"; LEUKAACT="Completed"; output;
    subject="591-0205"; LEUKAACT="Completed"; output;
    subject="591-0206"; LEUKAACT="Completed"; output;
    subject="591-0207"; LEUKAACT="Completed"; output;
run;

/* ex: dosing (EXDOSE, EXSTDT_INT is a SAS datetime) */
data rawr.ex;
    length subject $12;
    format EXSTDT_INT datetime20.;
    subject="591-0201"; EXDOSE=100; EXSTDT_INT=1900000000; output;
    subject="591-0202"; EXDOSE=100; EXSTDT_INT=1900500000; output;
    subject="591-0203"; EXDOSE=100; EXSTDT_INT=1901000000; output;
    subject="591-0205"; EXDOSE=100; EXSTDT_INT=1901500000; output;
    subject="591-0206"; EXDOSE=100; EXSTDT_INT=1902000000; output;
    subject="591-0207"; EXDOSE=100; EXSTDT_INT=1902500000; output;
run;

/* dov: date-of-visit (screening folder) */
data rawr.dov;
    length subject $12 FolderName $20;
    format DOV_INT datetime20.;
    subject="591-0201"; FolderName="Screening"; DOV_INT=1890000000; output;
    subject="591-0202"; FolderName="Screening"; DOV_INT=1890500000; output;
    subject="591-0203"; FolderName="Screening"; DOV_INT=1891000000; output;
    subject="591-0205"; FolderName="Screening"; DOV_INT=1891500000; output;
    subject="591-0206"; FolderName="Screening"; DOV_INT=1892000000; output;
    subject="591-0207"; FolderName="Screening"; DOV_INT=1892500000; output;
run;

/* dm: demographics (birth datetime, sex, race flags, ethnicity) */
data rawr.dm;
    length subject $12 sex $10 ethnic $30;
    format BRTHDT_INT datetime20.;
    subject="591-0201"; BRTHDT_INT=-400000000; sex="Male";   RACEAMIND=0; RACEASIAN=0; RACEBLACK=0; RACEHAWPAC=0; RACEWHITE=1; ethnic="Not Hispanic or Latino"; output;
    subject="591-0202"; BRTHDT_INT=-500000000; sex="Female"; RACEAMIND=0; RACEASIAN=1; RACEBLACK=0; RACEHAWPAC=0; RACEWHITE=0; ethnic="Hispanic or Latino";     output;
    subject="591-0203"; BRTHDT_INT=-600000000; sex="Male";   RACEAMIND=0; RACEASIAN=0; RACEBLACK=1; RACEHAWPAC=0; RACEWHITE=0; ethnic="Not Hispanic or Latino"; output;
    subject="591-0205"; BRTHDT_INT=-700000000; sex="Female"; RACEAMIND=0; RACEASIAN=0; RACEBLACK=0; RACEHAWPAC=0; RACEWHITE=1; ethnic="Not Stated";             output;
    subject="591-0206"; BRTHDT_INT=-450000000; sex="Male";   RACEAMIND=0; RACEASIAN=0; RACEBLACK=0; RACEHAWPAC=0; RACEWHITE=1; ethnic="Not Hispanic or Latino"; output;
    subject="591-0207"; BRTHDT_INT=-550000000; sex="Female"; RACEAMIND=0; RACEASIAN=1; RACEBLACK=0; RACEHAWPAC=0; RACEWHITE=0; ethnic="Not Hispanic or Latino"; output;
run;

/* qs_ecog: ECOG performance status at screening */
data rawr.qs_ecog;
    length subject $12 FOLDER $8 QSSTAT_ECOG_STD $40;
    subject="591-0201"; FOLDER="SCR"; QSSTAT_ECOG_STD="0 - Fully active";       output;
    subject="591-0202"; FOLDER="SCR"; QSSTAT_ECOG_STD="1 - Restricted";         output;
    subject="591-0203"; FOLDER="SCR"; QSSTAT_ECOG_STD="2 - Ambulatory";         output;
    subject="591-0205"; FOLDER="SCR"; QSSTAT_ECOG_STD="0 - Fully active";       output;
    subject="591-0206"; FOLDER="SCR"; QSSTAT_ECOG_STD="1 - Restricted";         output;
    subject="591-0207"; FOLDER="SCR"; QSSTAT_ECOG_STD="1 - Restricted";         output;
run;

/* echo: cardiac LVEF */
data rawr.echo;
    length subject $12 CVSTAT $5;
    subject="591-0201"; CVSTAT="Yes"; CVORRES_LVEF=60; output;
    subject="591-0202"; CVSTAT="Yes"; CVORRES_LVEF=55; output;
    subject="591-0203"; CVSTAT="Yes"; CVORRES_LVEF=62; output;
    subject="591-0205"; CVSTAT="Yes"; CVORRES_LVEF=58; output;
    subject="591-0206"; CVSTAT="Yes"; CVORRES_LVEF=65; output;
    subject="591-0207"; CVSTAT="Yes"; CVORRES_LVEF=57; output;
run;
