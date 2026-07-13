/* cap input rows for the captured run */
options obs=100 nodate nonumber;

/* --- Sample input data for the check.sas QC extract ---
   check.sas pulls the CAR-T-naive safety-analysis subjects and their
   indication / LDH-max category out of the ADaM subject-level dataset via a
   PROC SQL filtered SELECT. It reads a study-specific Windows ADaM libname;
   this autoexec stands up a local `adam` library with an ADSL sample whose
   columns and flag values match what the WHERE clause filters on (including
   the exact "CAR T Naïve" value with the diaeresis). */
options dlcreatedir;
libname adam "./adam_lib";

/* adsl: subject-level analysis dataset */
data adam.adsl;
    length usubjid $20 indication $40 ldhmxcat $20 ashsaffl $1 cart_cht $40;
    usubjid="IMPT314-591-0201"; indication="DLBCL"; ldhmxcat="<= ULN";  ashsaffl="Y"; cart_cht="CAR T Naïve"; output;
    usubjid="IMPT314-591-0202"; indication="HGBL";  ldhmxcat="> ULN";   ashsaffl="Y"; cart_cht="CAR T Experienced"; output;
    usubjid="IMPT314-591-0203"; indication="PMBCL"; ldhmxcat="> 2x ULN"; ashsaffl="Y"; cart_cht="CAR T Naïve"; output;
    usubjid="IMPT314-591-0204"; indication="DLBCL"; ldhmxcat="<= ULN";  ashsaffl="N"; cart_cht="CAR T Naïve"; output;
    usubjid="IMPT314-591-0205"; indication="TFL";   ldhmxcat="> ULN";   ashsaffl="Y"; cart_cht="CAR T Naïve"; output;
run;
