/* cap input rows for the captured run */
options obs=100 nodate nonumber;

/* --- Sample input data for the custom.sas listings-check program ---
   custom.sas prepares a Grade-5 (death) safety cross-check by merging the
   eligibility cohort with death dates and fatal AEs via DATA-step merges,
   BY-group processing and subsetting IFs. It reads a study-specific Windows
   libname (rawr); this autoexec stands up a local `rawr` sample so the
   program's own logic runs unchanged, and redirects `tfldata` to a local
   library. Eligibility strings match the exact values the program filters on
   (including "CAR T Naïve" with the diaeresis). */
options dlcreatedir;
libname rawr    "./rawr_lib";
libname tfldata "./tfl_lib";

/* ds_elig: CAR-T eligibility */
data rawr.ds_elig;
    length subject $12 DSCAR_ELIG DSCAR2_ELIG $100;
    subject="591-0201"; DSCAR_ELIG="CAR T Naïve";  DSCAR2_ELIG=""; output;
    subject="591-0202"; DSCAR_ELIG="Other"; DSCAR2_ELIG="Refractory disease or relapse within one year of first line therapy (second line)"; output;
    subject="591-0203"; DSCAR_ELIG="Other"; DSCAR2_ELIG="CAR T Naïve after at least two or more prior lines of treatment"; output;
    subject="591-0205"; DSCAR_ELIG="CAR T Naïve";  DSCAR2_ELIG=""; output;
    subject="591-0206"; DSCAR_ELIG="Other"; DSCAR2_ELIG="Not eligible reason"; output;
run;

/* leuka: leukapheresis completion */
data rawr.leuka;
    length subject $12 LEUKAACT $20;
    subject="591-0201"; LEUKAACT="Completed"; output;
    subject="591-0202"; LEUKAACT="Completed"; output;
    subject="591-0203"; LEUKAACT="Completed"; output;
    subject="591-0205"; LEUKAACT="Completed"; output;
run;

/* dd: death dates (raw collection date text) */
data rawr.dd;
    length subject $12 DDDTCOL_RAW $12;
    subject="591-0202"; DDDTCOL_RAW="10MAR2024"; output;
    subject="591-0203"; DDDTCOL_RAW="22APR2024"; output;
run;

/* ae: adverse events (severity grade text) */
data rawr.ae;
    length subject $12 AETERM $40 AESEV $30;
    subject="591-0201"; AETERM="Pyrexia";     AESEV="Grade 2 - Moderate"; output;
    subject="591-0202"; AETERM="Sepsis";      AESEV="Grade 5 - Death";    output;
    subject="591-0203"; AETERM="Respiratory failure"; AESEV="Grade 5 - Death"; output;
    subject="591-0205"; AETERM="Neutropenia"; AESEV="Grade 3 - Severe";   output;
run;
